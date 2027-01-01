using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Globalization;
using System.IO;
using System.Text;
using System.Text.RegularExpressions;
using System.Web.Script.Serialization;

// Only the two application-owned directories participate in automatic cleanup.
internal static class WallhavenCache
{
    public static bool IsManaged(string folder, bool thumbnail)
    {
        string local = Environment.GetEnvironmentVariable("LOCALAPPDATA");
        if (String.IsNullOrEmpty(local)) return false;
        string expected = Path.Combine(local, @"YASB\data\IztliDots",
            thumbnail ? "wallhaven-thumbnails" : "wallhaven-previews");
        if (!String.Equals(folder, expected, StringComparison.OrdinalIgnoreCase)) return false;
        for (var dir = new DirectoryInfo(folder); dir != null; dir = dir.Parent)
            if (dir.Exists && (dir.Attributes & FileAttributes.ReparsePoint) != 0) return false;
        return true;
    }

    public static void Trim(string current, bool thumbnail)
    {
        // A locked file or concurrent eviction must not fail a successful request.
        try
        {
            string folder = Path.GetDirectoryName(current);
            if (!IsManaged(folder, thumbnail)) return;
            var image = new Regex(thumbnail ? @"\A[a-z0-9]{6}\.jpg\z" : @"\Awallhaven-[a-z0-9]{6}\.(jpg|png)\z");
            var part = new Regex(@"\A\." + (thumbnail ? "" : "wallhaven-") + @"[a-z0-9]{6}-[a-f0-9]{16}\.part\z");
            var expired = DateTime.UtcNow.AddDays(-1);
            var candidates = new List<FileInfo>();
            long bytes = 0, limit = (thumbnail ? 32L : 256L) * 1024 * 1024;
            int count = 0, maxCount = thumbnail ? 256 : 64;
            foreach (var file in new DirectoryInfo(folder).EnumerateFiles())
            {
                if ((file.Attributes & FileAttributes.ReparsePoint) != 0) continue;
                if (part.IsMatch(file.Name) && file.LastWriteTimeUtc < expired) TryDelete(file);
                if (!image.IsMatch(file.Name)) continue;
                bytes += file.Length;
                count++;
                if (!String.Equals(file.FullName, current, StringComparison.OrdinalIgnoreCase))
                    candidates.Add(file);
            }
            if (bytes <= limit && count <= maxCount) return;
            candidates.Sort((a, b) => a.LastWriteTimeUtc.CompareTo(b.LastWriteTimeUtc));
            foreach (var file in candidates)
            {
                if (bytes <= limit && count <= maxCount) break;
                long length = file.Length;
                if (!TryDelete(file)) continue;
                bytes -= length;
                count--;
            }
        }
        catch (IOException) { }
        catch (UnauthorizedAccessException) { }
    }

    private static bool TryDelete(FileInfo file)
    {
        try { file.Delete(); return true; }
        catch (IOException) { return false; }
        catch (UnauthorizedAccessException) { return false; }
    }
}

public sealed class WallhavenOptions
{
    public string Operation = "Search", Query = "", Resolution = "", Categories = "111", Sorting = "date_added", Id = "", Destination = "";
    public int Page = 1, Width = 0, Height = 0;
    public double CropX = 0.5, CropY = 0.5;
    public static WallhavenOptions Parse(string[] args)
    {
        WallhavenOptions value = new WallhavenOptions();
        HashSet<string> keys = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
        for (int i = 0; i < args.Length; i += 2)
        {
            if (i + 1 == args.Length || !keys.Add(args[i])) throw new ArgumentException("Missing or repeated Wallhaven argument.");
            string text = args[i + 1];
            switch (args[i].ToLowerInvariant())
            {
                case "-operation": value.Operation = text; break;
                case "-query": value.Query = text; break;
                case "-resolution": value.Resolution = text; break;
                case "-categories": value.Categories = text; break;
                case "-sorting": value.Sorting = text; break;
                case "-page": if (!Int32.TryParse(text, out value.Page)) throw new ArgumentException("Invalid Wallhaven page."); break;
                case "-id": value.Id = text; break;
                case "-destination": value.Destination = text; break;
                case "-width": if (!Int32.TryParse(text, out value.Width)) throw new ArgumentException("Invalid crop width."); break;
                case "-height": if (!Int32.TryParse(text, out value.Height)) throw new ArgumentException("Invalid crop height."); break;
                case "-cropx": if (!Double.TryParse(text, NumberStyles.Float, CultureInfo.InvariantCulture, out value.CropX)) throw new ArgumentException("Invalid crop position."); break;
                case "-cropy": if (!Double.TryParse(text, NumberStyles.Float, CultureInfo.InvariantCulture, out value.CropY)) throw new ArgumentException("Invalid crop position."); break;
                default: throw new ArgumentException("Unknown Wallhaven argument: " + args[i]);
            }
        }
        value.Validate();
        return value;
    }
    public void Validate()
    {
        if (Operation != "Search" && Operation != "Download" && Operation != "Thumbnail" && Operation != "RefreshPreview")
            throw new ArgumentException("Invalid Wallhaven operation.");
        if (Operation == "RefreshPreview")
        {
            if (!WallhavenCache.IsManaged(Path.GetFullPath(Destination), false))
                throw new ArgumentException("Refresh is limited to the preview cache.");
        }
        if (Resolution != "" && Resolution != "1920x1080" && Resolution != "2560x1440" && Resolution != "3840x2160") throw new ArgumentException("Invalid Wallhaven resolution.");
        if (Categories != "111" && Categories != "100" && Categories != "010" && Categories != "001") throw new ArgumentException("Invalid Wallhaven category.");
        if (Sorting != "date_added" && Sorting != "relevance" && Sorting != "toplist" && Sorting != "random") throw new ArgumentException("Invalid Wallhaven sorting.");
        if (Page < 1 || Page > 10000) throw new ArgumentException("Invalid Wallhaven page.");
        if ((Width != 0 || Height != 0) && (Operation != "Download" || Width < 1 || Height < 1 || Width > 8192 || Height > 8192 || (long)Width * Height > 40000000))
            throw new ArgumentException("Choose crop dimensions from 1 to 8192 pixels, up to 40 megapixels.");
        if (Double.IsNaN(CropX) || Double.IsNaN(CropY) || CropX < 0 || CropX > 1 || CropY < 0 || CropY > 1 ||
            ((CropX != 0.5 || CropY != 0.5) && (Operation != "Download" || Width == 0)))
            throw new ArgumentException("Choose a crop position between 0 and 1 for a scaled download.");
        CropX = Math.Round(CropX, 4, MidpointRounding.AwayFromZero);
        CropY = Math.Round(CropY, 4, MidpointRounding.AwayFromZero);
        if (Operation != "Search" && (!Regex.IsMatch(Id, @"\A[a-z0-9]{6}\z") || String.IsNullOrWhiteSpace(Destination)))
            throw new ArgumentException("Choose a wallpaper and a download folder.");
    }
}

public sealed class WallhavenClient
{
    // Injection is only a library seam for deterministic tests; the executable
    // always uses Windows curl. No fixture or URL override is exposed by its CLI.
    public delegate void Transfer(string uri, string file, int timeoutSeconds, long maximumBytes);
    private readonly Transfer transfer;
    static WallhavenClient()
    {
        AppContext.SetSwitch("Switch.System.IO.UseLegacyPathHandling", false);
        AppContext.SetSwitch("Switch.System.IO.BlockLongPaths", false);
    }
    private const long ImageLimit = 50L * 1024 * 1024, PreviewLimit = 2L * 1024 * 1024;
    public WallhavenClient() : this(NativeTransfer) { }
    public WallhavenClient(Transfer transfer) { this.transfer = transfer; }
    private static JavaScriptSerializer Json { get { return new JavaScriptSerializer { MaxJsonLength = 2 * 1024 * 1024 }; } }

    public static int Main(string[] args)
    {
        Console.OutputEncoding = new UTF8Encoding(false);
        try { Console.WriteLine(Json.Serialize(new WallhavenClient().Execute(WallhavenOptions.Parse(args)))); }
        catch (Exception error) { Console.WriteLine(Json.Serialize(Failure(error))); }
        return 0; // Service failures have the same JSON contract as the legacy script.
    }
    public object Execute(WallhavenOptions options)
    {
        options.Validate();
        if (options.Operation == "Thumbnail") return SaveThumbnail(options);
        if (options.Operation == "Download" || options.Operation == "RefreshPreview") return SaveWallpaper(options);
        return Search(options);
    }
    public static object Failure(Exception error)
    {
        int status = error.Data.Contains("WallhavenStatus") ? Convert.ToInt32(error.Data["WallhavenStatus"]) : 0;
        string message = status == 429 ? "Wallhaven is limiting requests. Wait a minute and try again."
            : status == 404 ? "This wallpaper is no longer available on Wallhaven."
            : status == 403 ? "Wallhaven refused the connection. Try again later."
            : status >= 300 ? "Wallhaven returned HTTP " + status + ". Try again later." : error.Message;
        return new { error = message, retryAfter = status == 429 ? 60 : 0 };
    }
    private static Dictionary<string, object> Map(object value) { return value as Dictionary<string, object>; }
    private static object Get(object value, string key)
    {
        Dictionary<string, object> map = Map(value); object result;
        return map != null && map.TryGetValue(key, out result) ? result : null;
    }
    private static string Text(object value, string key) { return Get(value, key) as string ?? ""; }
    private static long Number(object value, string key, long fallback)
    {
        object raw = Get(value, key); long result;
        return raw != null && Int64.TryParse(Convert.ToString(raw, CultureInfo.InvariantCulture), NumberStyles.Integer, CultureInfo.InvariantCulture, out result) ? result : fallback;
    }
    private static bool ValidUrl(string value, string host)
    {
        Uri uri;
        return Uri.TryCreate(value, UriKind.Absolute, out uri) && uri.Scheme == "https" && uri.Host == host && uri.IsDefaultPort && uri.UserInfo == "";
    }
    private object ReadJson(string uri)
    {
        string file = Path.GetTempFileName();
        try
        {
            transfer(uri, file, 25, PreviewLimit);
            try { return Json.DeserializeObject(File.ReadAllText(file)); }
            catch (ArgumentException) { throw new IOException("Wallhaven returned an unreadable response. Try again."); }
            catch (InvalidOperationException) { throw new IOException("Wallhaven returned an unreadable response. Try again."); }
        }
        finally { File.Delete(file); }
    }
    private object Search(WallhavenOptions options)
    {
        string uri = "https://wallhaven.cc/api/v1/search?purity=100&categories=" + options.Categories + "&sorting=" + options.Sorting +
            "&order=desc&page=" + options.Page + "&q=" + Uri.EscapeDataString(options.Query.Trim());
        if (options.Resolution != "") uri += "&atleast=" + options.Resolution;
        object response = ReadJson(uri), meta = Get(response, "meta");
        object[] data = Get(response, "data") as object[];
        long page = Number(meta, "current_page", -1), last = Number(meta, "last_page", -1), total = Number(meta, "total", 0);
        if (data == null || page < 1 || page > 10000 || last < 0 || last > Int32.MaxValue || total < 0 || total > Int32.MaxValue)
            throw new IOException("Wallhaven returned an unreadable result list.");
        List<object> items = new List<object>(data.Length);
        foreach (object item in data)
        {
            string id = Text(item, "id"), preview = Text(Get(item, "thumbs"), "large"), type = Text(item, "file_type");
            if (!Regex.IsMatch(id, @"\A[a-z0-9]{6}\z") || Text(item, "purity") != "sfw" || !ValidUrl(preview, "th.wallhaven.cc") ||
                !ValidUrl(Text(item, "path"), "w.wallhaven.cc") || (type != "image/jpeg" && type != "image/png")) continue;
            items.Add(new { id = id, thumbnail = preview, resolution = Text(item, "resolution"), size = Number(item, "file_size", 0), url = "https://wallhaven.cc/w/" + id });
        }
        long pageSize = Number(meta, "per_page", 24);
        if (pageSize < 4 || pageSize > 100 || pageSize % 4 != 0) throw new IOException("Wallhaven returned an unreadable page size.");
        return new { items = items, page = (int)page, lastPage = (int)Math.Max(1, last), total = (int)total, pageSize = (int)pageSize };
    }
    private static bool ValidFile(string path, long size, bool png)
    {
        if (!File.Exists(path) || new FileInfo(path).Length != size) return false;
        using (FileStream file = File.OpenRead(path))
        {
            byte[] header = new byte[8];
            if (file.Read(header, 0, header.Length) != header.Length) return false;
            if (!png) return header[0] == 255 && header[1] == 216 && header[2] == 255;
            return BitConverter.ToString(header) == "89-50-4E-47-0D-0A-1A-0A";
        }
    }
    private static string Folder(string destination)
    {
        string folder = Path.GetFullPath(Environment.ExpandEnvironmentVariables(destination));
        Directory.CreateDirectory(folder);
        return folder;
    }
    private object SaveWallpaper(WallhavenOptions options)
    {
        object item = Get(ReadJson("https://wallhaven.cc/api/v1/w/" + options.Id), "data");
        string type = Text(item, "file_type"), uri = Text(item, "path");
        long size = Number(item, "file_size", -1);
        if (Text(item, "id") != options.Id || Text(item, "purity") != "sfw" || !ValidUrl(uri, "w.wallhaven.cc") ||
            (type != "image/jpeg" && type != "image/png") || size <= 0 || size > ImageLimit)
            throw new IOException("Wallhaven did not provide a supported wallpaper (JPG/PNG, up to 50 MB).");
        bool png = type == "image/png";
        string folder = Folder(options.Destination), target = Path.Combine(folder, "wallhaven-" + options.Id + (png ? ".png" : ".jpg"));
        bool refresh = options.Operation == "RefreshPreview";
        bool cached = !refresh && File.Exists(target);
        if (cached)
        {
            if (!ValidFile(target, size, png)) throw new IOException("A different or incomplete file already exists at the download path. Rename it and try again.");
        }
        else
        {
            string temporary = Path.Combine(folder, ".wallhaven-" + options.Id + "-" + Guid.NewGuid().ToString("N").Substring(0, 16) + ".part");
            try
            {
                transfer(uri, temporary, 90, ImageLimit);
                if (!ValidFile(temporary, size, png)) throw new IOException("The wallpaper download was incomplete or was not an image. Try again.");
                // Only explicit preview retries may replace an existing cache entry.
                if (refresh && File.Exists(target)) File.Replace(temporary, target, null);
                else File.Move(temporary, target);
            }
            finally { if (File.Exists(temporary)) File.Delete(temporary); }
        }
        if (options.Width > 0) return ScaleWallpaper(options, target);
        WallhavenCache.Trim(target, false);
        return new { path = target, id = options.Id, cached = cached };
    }
    private static object ScaleWallpaper(WallhavenOptions options, string original)
    {
        string position = options.CropX == 0.5 && options.CropY == 0.5 ? "" : "-x" + options.CropX.ToString("0.####", CultureInfo.InvariantCulture)
            + "-y" + options.CropY.ToString("0.####", CultureInfo.InvariantCulture);
        string target = Path.Combine(Path.GetDirectoryName(original), "wallhaven-" + options.Id + "-" + options.Width + "x" + options.Height + position + ".png");
        if (File.Exists(target))
        {
            try
            {
                using (Image image = Image.FromFile(target))
                    if (image.Width == options.Width && image.Height == options.Height && image.RawFormat.Guid == ImageFormat.Png.Guid)
                        return new { path = target, id = options.Id, cached = true };
            }
            catch (ArgumentException) { }
            catch (OutOfMemoryException) { } // GDI+ also uses this for invalid image data.
            throw new IOException("A different or incomplete file already exists at the crop path. Rename it and try again.");
        }
        string temporary = target + "." + Guid.NewGuid().ToString("N").Substring(0, 16) + ".part";
        try
        {
            using (Image source = Image.FromFile(original))
            {
                if ((long)source.Width * source.Height > 100000000) throw new IOException("This wallpaper is too large to scale safely.");
                double scale = Math.Max(options.Width / (double)source.Width, options.Height / (double)source.Height);
                float cropWidth = (float)(options.Width / scale), cropHeight = (float)(options.Height / scale);
                using (Bitmap result = new Bitmap(options.Width, options.Height, PixelFormat.Format32bppArgb))
                using (Graphics graphics = Graphics.FromImage(result))
                using (ImageAttributes attributes = new ImageAttributes())
                {
                    graphics.CompositingMode = CompositingMode.SourceCopy;
                    graphics.CompositingQuality = CompositingQuality.HighQuality;
                    graphics.InterpolationMode = InterpolationMode.HighQualityBicubic;
                    graphics.PixelOffsetMode = PixelOffsetMode.HighQuality;
                    attributes.SetWrapMode(WrapMode.TileFlipXY);
                    graphics.DrawImage(source, new Rectangle(0, 0, options.Width, options.Height),
                        (float)((source.Width - cropWidth) * options.CropX), (float)((source.Height - cropHeight) * options.CropY), cropWidth, cropHeight, GraphicsUnit.Pixel, attributes);
                    result.Save(temporary, ImageFormat.Png);
                }
            }
            File.Move(temporary, target);
            return new { path = target, id = options.Id, cached = false };
        }
        catch (ArgumentException) { throw new IOException("The wallpaper could not be scaled. The original has been kept."); }
        catch (OutOfMemoryException) { throw new IOException("The wallpaper could not be decoded or scaled. The original has been kept."); }
        finally { if (File.Exists(temporary)) File.Delete(temporary); }
    }
    private object SaveThumbnail(WallhavenOptions options)
    {
        string folder = Folder(options.Destination), target = Path.Combine(folder, options.Id + ".jpg");
        if (File.Exists(target))
        {
            long size = new FileInfo(target).Length;
            if (size <= PreviewLimit && ValidFile(target, size, false))
            {
                WallhavenCache.Trim(target, true);
                return new { path = target, id = options.Id, cached = true };
            }
            File.Delete(target);
        }
        string temporary = Path.Combine(folder, "." + options.Id + "-" + Guid.NewGuid().ToString("N").Substring(0, 16) + ".part");
        try
        {
            transfer("https://th.wallhaven.cc/lg/" + options.Id.Substring(0, 2) + "/" + options.Id + ".jpg", temporary, 15, PreviewLimit);
            long size = new FileInfo(temporary).Length;
            if (size > PreviewLimit || !ValidFile(temporary, size, false)) throw new IOException("The wallpaper preview was not a complete image.");
            File.Move(temporary, target);
            WallhavenCache.Trim(target, true);
            return new { path = target, id = options.Id, cached = false };
        }
        finally { if (File.Exists(temporary)) File.Delete(temporary); }
    }
    public static string Quote(string value)
    {
        StringBuilder quoted = new StringBuilder("\""); int slashes = 0;
        foreach (char character in value)
        {
            if (character == '\\') { slashes++; continue; }
            quoted.Append('\\', character == '"' ? slashes * 2 + 1 : slashes); quoted.Append(character); slashes = 0;
        }
        return quoted.Append('\\', slashes * 2).Append('"').ToString();
    }
    private static void NativeTransfer(string uri, string file, int seconds, long maximum)
    {
        ProcessStartInfo start = new ProcessStartInfo(Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.System), "curl.exe"));
        start.UseShellExecute = false; start.CreateNoWindow = true;
        start.RedirectStandardOutput = true; start.RedirectStandardError = true;
        // Preserve the IPv4 fix and normal HTTPS certificate verification.
        start.Arguments = "--ipv4 --silent --show-error --proto =https --connect-timeout 8 --max-time " + seconds +
            " --max-filesize " + maximum + " --user-agent YACS-Wallhaven --output " + Quote(file) + " --write-out " + Quote("%{http_code}") + " -- " + Quote(uri);
        using (Process process = Process.Start(start))
        {
            var output = process.StandardOutput.ReadToEndAsync();
            var errors = process.StandardError.ReadToEndAsync();
            if (!process.WaitForExit((seconds + 2) * 1000)) { process.Kill(); process.WaitForExit(); throw new IOException("Wallhaven did not respond in time. Try again."); }
            string statusText = output.Result.Trim(); errors.Wait(); int status;
            if (!Int32.TryParse(statusText, out status)) status = 0;
            if (process.ExitCode == 0 && status == 200) return;
            string message;
            switch (process.ExitCode)
            {
                case 5: message = "Windows could not resolve the network proxy."; break;
                case 6: message = "Windows could not resolve Wallhaven. Check your DNS connection and try again."; break;
                case 7: message = "Could not connect to Wallhaven over IPv4. Check your connection and try again."; break;
                case 28: message = "Wallhaven did not respond in time. Try again."; break;
                case 35: message = "Windows could not establish an HTTPS connection to Wallhaven."; break;
                case 60: message = "Windows could not verify Wallhaven's HTTPS certificate."; break;
                case 63: message = "The image exceeds the download size limit."; break;
                default: message = "Could not reach Wallhaven. Check your connection and try again."; break;
            }
            IOException failure = new IOException(message);
            // An HTTP status from a partial/stalled transfer must not mask the transport error.
            failure.Data["WallhavenStatus"] = process.ExitCode == 0 ? status : 0;
            throw failure;
        }
    }
}
