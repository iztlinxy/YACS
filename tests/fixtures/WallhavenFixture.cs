using System;
using System.Collections.Generic;
using System.IO;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Imaging;
using System.Text;
using System.Web.Script.Serialization;

// Linked with the production source for tests/benchmarks, never shipped in the ZIP.
public static class WallhavenFixture
{
    public sealed class Measurement
    {
        public double ElapsedMs, CpuMs, PeakWorkingSetMiB, ObservedPeakPrivateMiB;
        public string Output, Error;
        public int ExitCode;
    }
    public static Measurement Measure(string file, string[] arguments)
    {
        StringBuilder command = new StringBuilder();
        foreach (string argument in arguments) command.Append(WallhavenClient.Quote(argument)).Append(' ');
        ProcessStartInfo start = new ProcessStartInfo(file, command.ToString()) {
            UseShellExecute = false, CreateNoWindow = true, RedirectStandardOutput = true, RedirectStandardError = true
        };
        using (Process process = new Process())
        {
            process.StartInfo = start;
            Stopwatch watch = Stopwatch.StartNew(); process.Start();
            var output = process.StandardOutput.ReadToEndAsync(); var error = process.StandardError.ReadToEndAsync();
            long working = 0, privateBytes = 0; double cpu = 0;
            do
            {
                try
                {
                    process.Refresh();
                    working = Math.Max(working, process.PeakWorkingSet64);
                    privateBytes = Math.Max(privateBytes, process.PrivateMemorySize64);
                    cpu = Math.Max(cpu, process.TotalProcessorTime.TotalMilliseconds);
                }
                catch (InvalidOperationException) { }
                catch (System.ComponentModel.Win32Exception) { }
                if (watch.ElapsedMilliseconds > 15000) { process.Kill(); process.WaitForExit(); throw new Exception("Benchmark process timed out."); }
            } while (!process.WaitForExit(2));
            watch.Stop();
            cpu = Math.Max(cpu, process.TotalProcessorTime.TotalMilliseconds);
            if (working == 0 || privateBytes == 0) throw new Exception("No process memory samples were captured.");
            return new Measurement { ElapsedMs = watch.Elapsed.TotalMilliseconds, CpuMs = cpu,
                PeakWorkingSetMiB = working / 1048576.0, ObservedPeakPrivateMiB = privateBytes / 1048576.0,
                Output = output.Result, Error = error.Result, ExitCode = process.ExitCode };
        }
    }
    private static readonly JavaScriptSerializer Json = new JavaScriptSerializer();
    private static readonly byte[] Png = Convert.FromBase64String("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGNwaDjwHwAFBAKAPJ4DgAAAAABJRU5ErkJggg==");
    private static readonly byte[] Jpeg = new byte[] { 255, 216, 255, 224, 0, 16, 74, 70, 73, 70 };
    private static Dictionary<string, object> Map(object value) { return (Dictionary<string, object>)Json.DeserializeObject(Json.Serialize(value)); }
    private static void Assert(bool value, string message) { if (!value) throw new Exception(message); }
    private static void Fails(Action action, string contains)
    {
        try { action(); } catch (Exception error) { Assert(error.Message.Contains(contains), "Unexpected failure: " + error.Message); return; }
        throw new Exception("Expected a failure: " + contains);
    }
    private static void TestCache(string folder, string current, WallhavenClient client)
    {
        string previews = Path.GetDirectoryName(current);
        string stale = Path.Combine(previews, ".wallhaven-abc123-0123456789abcdef.part");
        string active = Path.Combine(previews, ".wallhaven-abc124-0123456789abcdef.part");
        string custom = Path.Combine(previews, "wallhaven-abc123-1920x1080.png");
        foreach (string path in new[] { stale, active, custom }) File.WriteAllText(path, "keep");
        File.SetLastWriteTimeUtc(stale, DateTime.UtcNow.AddDays(-2));
        File.SetLastWriteTimeUtc(current, DateTime.UtcNow.AddDays(-3));
        var start = DateTime.UtcNow.AddHours(-1);
        for (int i = 0; i < 99; i++)
        {
            string path = Path.Combine(previews, "wallhaven-" + i.ToString("D6") + ".jpg");
            File.WriteAllBytes(path, new byte[1024]);
            File.SetLastWriteTimeUtc(path, start.AddSeconds(i));
        }
        client.Execute(new WallhavenOptions { Operation = "Download", Destination = previews, Id = "abc123" });
        Assert(Directory.GetFiles(previews, "*.jpg").Length == 63 && File.Exists(current), "Preview limit or current file changed.");
        Assert(!File.Exists(Path.Combine(previews, "wallhaven-000035.jpg")) &&
            File.Exists(Path.Combine(previews, "wallhaven-000036.jpg")), "Oldest previews were not evicted first.");
        Assert(!File.Exists(stale) && File.Exists(active) && File.Exists(custom), "Unsafe partial or crop cleanup.");

        string thumbs = Path.Combine(folder, @"YASB\data\IztliDots\wallhaven-thumbnails");
        Directory.CreateDirectory(thumbs);
        string latest = Path.Combine(thumbs, "abc123.jpg");
        for (int i = 0; i < 16; i++)
            using (var file = File.Create(Path.Combine(thumbs, i.ToString("D6") + ".jpg")))
                file.SetLength(2 * 1024 * 1024);
        client.Execute(new WallhavenOptions { Operation = "Thumbnail", Destination = thumbs, Id = "abc123" });
        Assert(Directory.GetFiles(thumbs).Length == 16 && File.Exists(latest), "Thumbnail byte budget failed.");
        Assert(File.Exists(current), "Thumbnail cleanup changed previews.");

        string outside = Path.Combine(folder, Path.GetFileName(stale));
        File.WriteAllText(outside, "private");
        File.SetLastWriteTimeUtc(outside, DateTime.UtcNow.AddDays(-2));
        WallhavenCache.Trim(Path.Combine(folder, "wallhaven-abc123.png"), false);
        Assert(File.Exists(outside), "Cache cleanup touched another directory.");
    }
    public static int Main(string[] args)
    {
        try
        {
            if (args[0] == "test") { Test(args[1]); return 0; }
            string folder = args[1], operation = args[2];
            WallhavenClient client = new WallhavenClient(delegate(string uri, string file, int seconds, long limit)
            {
                string source = uri.StartsWith("https://wallhaven.cc/api/v1/search?") ? "search.json"
                    : uri.StartsWith("https://wallhaven.cc/api/v1/w/") ? "detail.json"
                    : uri.StartsWith("https://w.wallhaven.cc/") ? "payload.bin" : "preview.jpg";
                File.Copy(Path.Combine(folder, source), file, true);
            });
            Console.WriteLine(Json.Serialize(client.Execute(new WallhavenOptions {
                Operation = operation, Id = "abc123", Query = "space & sky + \"blue\"", Resolution = "1920x1080",
                Categories = "100", Sorting = "relevance", Page = 2,
                Destination = Path.Combine(folder, operation == "Thumbnail" ? "cache" : "downloads")
            })));
            return 0;
        }
        catch (Exception error) { Console.Error.WriteLine(error); return 1; }
    }
    private static void Test(string folder)
    {
        var item = new Dictionary<string, object> {
            {"id", "abc123"}, {"purity", "sfw"}, {"file_type", "image/png"}, {"file_size", Png.Length},
            {"resolution", "1920x1080"}, {"path", "https://w.wallhaven.cc/full/ab/wallhaven-abc123.png"},
            {"thumbs", new { large = "https://th.wallhaven.cc/lg/ab/abc123.jpg" }}
        };
        object response = new { data = new object[] { item }, meta = new { current_page = 2, last_page = 4, total = 80 } };
        string requested = ""; int requests = 0, downloads = 0, status = 0; bool broken = false, offline = false;
        WallhavenClient client = new WallhavenClient(delegate(string uri, string file, int seconds, long limit)
        {
            requested = uri; requests++;
            if (status != 0) { Exception error = new IOException("HTTP failure"); error.Data["WallhavenStatus"] = status; throw error; }
            if (offline) throw new IOException("Check your connection");
            if (uri.StartsWith("https://th.wallhaven.cc/")) { File.WriteAllBytes(file, Jpeg); return; }
            if (uri.StartsWith("https://w.wallhaven.cc/"))
            {
                downloads++; Assert(seconds == 90 && limit == 50L * 1024 * 1024, "Wallpaper transfer limits changed.");
                File.WriteAllBytes(file, broken ? new byte[] { 1, 2, 3 } : Png); return;
            }
            File.WriteAllText(file, Json.Serialize(response));
        });
        var options = WallhavenOptions.Parse(new[] { "-Query", "space & sky + \"blue\"", "-Resolution", "1920x1080", "-Categories", "100", "-Sorting", "relevance", "-Page", "2" });
        var found = Map(client.Execute(options));
        Assert(((object[])found["items"]).Length == 1 && (int)found["page"] == 2 && (int)found["lastPage"] == 4, "Pagination changed.");
        Assert(requested.Contains("q=space%20%26%20sky%20%2B%20%22blue%22") && requested.Contains("purity=100") && requested.Contains("atleast=1920x1080"), "Filters were not encoded.");
        foreach (string bad in new[] { "https://example.com/image.jpg", "http://th.wallhaven.cc/image.jpg", "https://user@th.wallhaven.cc/image.jpg", "https://th.wallhaven.cc:444/image.jpg" })
        {
            item["thumbs"] = new { large = bad };
            Assert(((object[])Map(client.Execute(options))["items"]).Length == 0, "Unexpected image URL accepted.");
        }
        item["thumbs"] = new { large = "https://th.wallhaven.cc/lg/ab/abc123.jpg" };
        item["purity"] = "nsfw";
        Assert(((object[])Map(client.Execute(options))["items"]).Length == 0, "Non-SFW image accepted.");
        item["purity"] = "sfw";
        response = new { data = new object[0], meta = new { current_page = 1, last_page = 0, total = 0 } };
        Assert(((object[])Map(client.Execute(options))["items"]).Length == 0, "Empty search rejected.");
        response = new { data = new object[0] };
        Fails(delegate { client.Execute(options); }, "unreadable result");

        options.Operation = "Thumbnail"; options.Id = "abc123"; options.Destination = Path.Combine(folder, "Thumbnails");
        var preview = Map(client.Execute(options)); string previewPath = (string)preview["path"];
        Assert(File.Exists(previewPath) && !(bool)preview["cached"], "Preview not saved.");
        int previous = requests;
        Assert((bool)Map(client.Execute(options))["cached"] && requests == previous, "Cached preview used network.");
        File.WriteAllText(previewPath, "invalid");
        Assert(!(bool)Map(client.Execute(options))["cached"], "Invalid preview not repaired.");

        options.Operation = "Download"; options.Destination = Path.Combine(folder, "Wall papers [x]"); response = new { data = item };
        var saved = Map(client.Execute(options)); string savedPath = (string)saved["path"];
        Assert(File.Exists(savedPath) && !(bool)saved["cached"], "Wallpaper not saved.");
        Assert((bool)Map(client.Execute(options))["cached"] && downloads == 1, "Cached wallpaper downloaded twice.");
        File.WriteAllText(savedPath, "my file");
        Fails(delegate { client.Execute(options); }, "already exists");
        Assert(File.ReadAllText(savedPath) == "my file", "Existing file overwritten.");
        Environment.SetEnvironmentVariable("LOCALAPPDATA", folder);
        options.Operation = "RefreshPreview";
        Fails(delegate { client.Execute(options); }, "preview cache");
        Assert(File.ReadAllText(savedPath) == "my file", "Retry overwrote a user download.");
        options.Destination = Path.Combine(folder, @"YASB\data\IztliDots\wallhaven-previews");
        Directory.CreateDirectory(options.Destination);
        string cachePath = Path.Combine(options.Destination, "wallhaven-abc123.png");
        File.WriteAllText(cachePath, "damaged");
        broken = true;
        Fails(delegate { client.Execute(options); }, "incomplete");
        Assert(File.ReadAllText(cachePath) == "damaged", "Partial retry replaced the cache.");
        broken = false;
        Assert(!(bool)Map(client.Execute(options))["cached"] && File.ReadAllBytes(cachePath).Length == Png.Length,
            "Retry failed to repair cached preview.");
        TestCache(folder, cachePath, client);
        options.Operation = "Download";
        options.Destination = Path.GetDirectoryName(savedPath);
        options.Id = "def456"; item["id"] = options.Id; item["path"] = "https://w.wallhaven.cc/full/de/wallhaven-def456.png"; broken = true;
        Fails(delegate { client.Execute(options); }, "incomplete");
        Assert(!File.Exists(Path.Combine(options.Destination, "wallhaven-def456.png")) && Directory.GetFiles(options.Destination, "*.part").Length == 0, "Partial download published or leaked.");
        item["path"] = "https://example.com/image.png";
        Fails(delegate { client.Execute(options); }, "supported wallpaper");
        foreach (int code in new[] { 429, 403, 404, 500 })
        {
            status = code;
            try { client.Execute(options); throw new Exception("HTTP error ignored"); }
            catch (IOException error)
            {
                var failure = Map(WallhavenClient.Failure(error));
                Assert((int)failure["retryAfter"] == (code == 429 ? 60 : 0), "Rate-limit backoff changed.");
                Assert(((string)failure["error"]).Contains(code == 429 ? "limiting" : code == 403 ? "refused" : code == 404 ? "no longer" : "500"), "HTTP diagnostic lost.");
            }
        }
        status = 0; offline = true;
        Fails(delegate { client.Execute(options); }, "connection");
        Fails(delegate { WallhavenOptions.Parse(new[] { "-Id", "../abc" , "-Operation", "Thumbnail", "-Destination", folder }); }, "Choose");
        Fails(delegate { WallhavenOptions.Parse(new[] { "-Page", "0" }); }, "page");
        Fails(delegate { WallhavenOptions.Parse(new[] { "-Operation", "Search", "-Operation", "Download" }); }, "repeated");
        Fails(delegate { WallhavenOptions.Parse(new[] { "-Operation", "Download", "-Id", "abc123", "-Destination", folder, "-Width", "1920" }); }, "dimensions");
        Fails(delegate { WallhavenOptions.Parse(new[] { "-Operation", "Download", "-Id", "abc123", "-Destination", folder, "-Width", "8192", "-Height", "8192" }); }, "dimensions");
        Fails(delegate { WallhavenOptions.Parse(new[] { "-Width", "1920", "-Height", "1080" }); }, "dimensions");
        Fails(delegate { WallhavenOptions.Parse(new[] { "-CropX", "NaN" }); }, "position");
        Fails(delegate { WallhavenOptions.Parse(new[] { "-CropY", "1.1" }); }, "position");
        Fails(delegate { WallhavenOptions.Parse(new[] { "-Operation", "Download", "-Id", "abc123", "-Destination", folder, "-CropX", "0" }); }, "position");
        var positioned = WallhavenOptions.Parse(new[] { "-Operation", "Download", "-Id", "abc123", "-Destination", folder,
            "-Width", "40", "-Height", "40", "-CropX", "0.123456", "-CropY", "0.75" });
        Assert(positioned.CropX == 0.1235 && positioned.CropY == 0.75, "CLI crop coordinates did not retain normalized precision.");
        TestScale(folder);
        Assert(WallhavenClient.Quote("a\"b\\") == "\"a\\\"b\\\\\"", "Windows argument quoting changed.");
        Console.WriteLine("Compiled Wallhaven tests passed: filters, pagination, SFW/URL validation, cache, downloads, positioned scale/crop, preservation, partial cleanup and diagnostics.");
    }
    private static void TestScale(string folder)
    {
        foreach (bool portrait in new[] { false, true })
        {
            foreach (bool jpeg in new[] { false, true })
            {
                byte[] payload;
                using (Bitmap source = new Bitmap(portrait ? 60 : 120, portrait ? 120 : 60))
                using (Graphics graphics = Graphics.FromImage(source))
                using (MemoryStream buffer = new MemoryStream())
                {
                    graphics.Clear(Color.Blue);
                    graphics.FillRectangle(Brushes.Lime, 0, 0, portrait ? 60 : 30, portrait ? 30 : 60);
                    graphics.FillRectangle(Brushes.Red, portrait ? 0 : 30, portrait ? 30 : 0, 60, 60);
                    source.Save(buffer, jpeg ? ImageFormat.Jpeg : ImageFormat.Png);
                    payload = buffer.ToArray();
                }
                int downloads = 0;
                var client = new WallhavenClient(delegate(string uri, string file, int seconds, long limit)
                {
                    if (uri.StartsWith("https://w.wallhaven.cc/")) { downloads++; File.WriteAllBytes(file, payload); }
                    else File.WriteAllText(file, Json.Serialize(new { data = new { id = "abc123", purity = "sfw", file_type = jpeg ? "image/jpeg" : "image/png",
                        file_size = payload.Length, path = "https://w.wallhaven.cc/full/ab/wallhaven-abc123" + (jpeg ? ".jpg" : ".png") } }));
                });
                var options = WallhavenOptions.Parse(new[] { "-Operation", "Download", "-Id", "abc123", "-Destination",
                    Path.Combine(folder, "Crop-" + portrait + "-" + jpeg), "-Width", "40", "-Height", "40" });
                var saved = Map(client.Execute(options));
                string target = (string)saved["path"], original = Path.Combine(options.Destination, "wallhaven-abc123" + (jpeg ? ".jpg" : ".png"));
                using (Bitmap cropped = new Bitmap(target))
                {
                    Assert(cropped.Width == 40 && cropped.Height == 40, "Crop dimensions changed.");
                    foreach (Point point in new[] { new Point(5, 5), new Point(20, 20), new Point(34, 34) })
                    {
                        Color pixel = cropped.GetPixel(point.X, point.Y);
                        Assert(pixel.R > 220 && pixel.G < 35 && pixel.B < 35, "Crop did not preserve the centered region and aspect ratio.");
                    }
                }
                Assert(Convert.ToBase64String(File.ReadAllBytes(original)) == Convert.ToBase64String(payload), "Original image changed during crop.");
                Assert((bool)Map(client.Execute(options))["cached"] && downloads == 1, "Crop cache downloaded the image again.");
                if (portrait) options.CropY = 0; else options.CropX = 0;
                var leading = Map(client.Execute(options));
                Assert((string)leading["path"] != target, "Positioned crop reused the centered filename.");
                using (Bitmap moved = new Bitmap((string)leading["path"]))
                    Assert(moved.GetPixel(5, 5).G > 200, "Leading crop did not include the selected green region.");
                Assert((bool)Map(client.Execute(options))["cached"] && downloads == 1, "Positioned crop was not cached independently.");
                if (portrait) options.CropY = 1; else options.CropX = 1;
                using (Bitmap moved = new Bitmap((string)Map(client.Execute(options))["path"]))
                    Assert(moved.GetPixel(34, 34).B > 200, "Trailing crop did not include the selected blue region.");
                options.CropX = 0.5; options.CropY = 0.5;
                options.Width = 80; options.Height = 80;
                using (Bitmap upscaled = new Bitmap((string)Map(client.Execute(options))["path"]))
                    Assert(upscaled.Width == 80 && upscaled.Height == 80 && upscaled.GetPixel(40, 40).R > 220, "Upscaling failed.");
                options.Width = 40; options.Height = 40;
                File.WriteAllText(target, "my image");
                Fails(delegate { client.Execute(options); }, "already exists");
                Assert(File.ReadAllText(target) == "my image", "Existing crop overwritten.");
                Assert(Directory.GetFiles(options.Destination, "*.part").Length == 0, "Crop leaked a partial file.");
            }
        }
    }
}
