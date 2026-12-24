using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.IO.Compression;
using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;
using System.Web.Script.Serialization;
using System.Threading;

// The short monitored process launches the compiled worker outside the install.
// The public transaction is also exercised without stopping the real desktop.
public static class UpdaterHost
{
    private static JavaScriptSerializer Json { get { return new JavaScriptSerializer(); } }
    private static string Root = "";
    private static string Tag = "";
    private static string ResultPath = "";
    private static readonly Stopwatch Clock = Stopwatch.StartNew();
    private static readonly object StatusLock = new object();
    private static string CurrentState = "", CurrentMessage = "";
    private static bool CheckOnly, VerifyDownload;
    static UpdaterHost()
    {
        AppContext.SetSwitch("Switch.System.IO.UseLegacyPathHandling", false);
        AppContext.SetSwitch("Switch.System.IO.BlockLongPaths", false);
    }

    public static int Main(string[] args)
    {
        if (args.Length == 1 && args[0] == "--probe")
        {
            Console.WriteLine("{\"ready\":true}");
            return 0;
        }
        bool worker = false;
        try
        {
            for (int i = 0; i < args.Length; i++)
            {
                if (args[i] == "--worker") { worker = true; continue; }
                if (args[i] == "--check") { CheckOnly = true; continue; }
                if (args[i] == "--verify-download") { VerifyDownload = true; continue; }
                if (i + 1 >= args.Length) throw new ArgumentException("Missing updater argument.");
                string key = args[i], value = args[++i];
                if (key == "--root") Root = Path.GetFullPath(value).TrimEnd('\\', '/');
                else if (key == "--tag") Tag = value;
                else if (key == "--result") ResultPath = Path.GetFullPath(value);
                else throw new ArgumentException("Unknown updater argument: " + key);
            }
            if (String.IsNullOrEmpty(ResultPath))
                ResultPath = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "YASB", "data", "IztliDots", "update-result.json");
            if (CheckOnly && VerifyDownload) throw new ArgumentException("Choose either a local check or download verification.");
            if (!Regex.IsMatch(Tag, @"\Av(?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*)(?:-beta\.[1-9][0-9]*)?\z"))
                throw new ArgumentException("Invalid YACS release tag.");
            if (!Directory.Exists(Root) || !File.Exists(Path.Combine(Root, ".yacs-package.json")))
                throw new IOException("Use an extracted YACS release ZIP to update this installation.");
            if (Directory.Exists(Path.Combine(Root, ".git")) || File.Exists(Path.Combine(Root, ".git")))
                throw new IOException("Update a Git checkout with Git.");
            if (worker) RunWorker();
            else LaunchWorker();
            return 0;
        }
        catch (Exception error)
        {
            try { WriteStatus("failed", error.Message); AppendLog(error.ToString()); } catch { }
            if (!worker) Console.WriteLine(Json.Serialize(new { error = error.Message }));
            return worker ? 1 : 0;
        }
    }

    private static void LaunchWorker()
    {
        string cache = Path.Combine(Path.GetDirectoryName(ResultPath), "update-host");
        Directory.CreateDirectory(cache);
        string self = typeof(UpdaterHost).Assembly.Location;
        byte[] binary = File.ReadAllBytes(self);
        string digest;
        using (SHA256 hash = SHA256.Create()) digest = BitConverter.ToString(hash.ComputeHash(binary)).Replace("-", "").ToLowerInvariant();
        string executable = Path.Combine(cache, "host-" + digest.Substring(0, 16) + ".exe");
        if (!File.Exists(executable)) File.Copy(self, executable);
        else
        {
            using (SHA256 hash = SHA256.Create())
                if (BitConverter.ToString(hash.ComputeHash(File.ReadAllBytes(executable))).Replace("-", "").ToLowerInvariant() != digest)
                    throw new IOException("The cached update host did not match its source.");
        }
        WriteStatus("running", "Starting the YACS updater…");
        ProcessStartInfo start = Hidden(executable);
        start.Arguments = "--worker --root " + Quote(Root) + " --tag " + Quote(Tag) + " --result " + Quote(ResultPath) + (CheckOnly ? " --check" : "") + (VerifyDownload ? " --verify-download" : "");
        // Separate pipes keep the worker from inheriting YASB's monitored pipe.
        start.RedirectStandardOutput = true;
        start.RedirectStandardError = true;
        using (Process process = Process.Start(start))
        {
            if (process == null) throw new IOException("Windows did not start the update worker.");
            AppendLog("Worker started. launchMs=" + Clock.ElapsedMilliseconds + "; pid=" + process.Id);
            Console.WriteLine(Json.Serialize(new { started = true, pid = process.Id, launchMs = Clock.ElapsedMilliseconds }));
        }
    }

    private static void RunWorker()
    {
        ReadInventory(Root);
        GetFiles(Root);
        if (CheckOnly) { WriteStatus("success", "The compiled updater is ready."); return; }
        bool locked = false, stopped = false, restartYasb = false, restartGlaze = false;
        InstallResult installed = null;
        string yasbc = "", glaze = "", zip = Path.Combine(Path.GetTempPath(), "yacs-" + Guid.NewGuid().ToString("N") + ".zip");
        int session = Process.GetCurrentProcess().SessionId;
        Mutex mutex = new Mutex(false, "Local\\YACS-ZIP-Update");
        Timer heartbeat = null;
        try
        {
            try { locked = mutex.WaitOne(0); } catch (AbandonedMutexException) { locked = true; }
            if (!locked) throw new IOException("Another YACS update is already running.");
            AppendLog("Compiled worker started.");
            WriteStatus("running", "Downloading the YACS update…");
            heartbeat = new Timer(delegate(object unused)
            {
                lock (StatusLock)
                {
                    if (CurrentState == "running") try { WriteStatus(CurrentState, CurrentMessage); } catch { }
                }
            }, null, 1000, 1000);
            string name = "YACS-" + Tag + ".zip";
            string url = "https://github.com/iztlinxy/YACS/releases/download/" + Tag + "/" + name;
            Stopwatch download = Stopwatch.StartNew();
            Download(url + ".sha256", zip + ".sha256", 30);
            Download(url, zip, 120);
            string[] expected = Regex.Split(File.ReadAllText(zip + ".sha256").Trim(), @"\s+", RegexOptions.None);
            if (expected.Length != 2 || expected[1] != name || !String.Equals(HashFile(zip), expected[0], StringComparison.OrdinalIgnoreCase))
                throw new IOException("The downloaded YACS ZIP does not match its SHA-256 checksum.");
            long downloadMs = download.ElapsedMilliseconds;
            WriteStatus("running", "Verifying and preparing the YACS update…");
            if (VerifyDownload)
            {
                InstallResult verified = VerifyPackage(Root, zip, Tag.Substring(1));
                AppendLog("Verified: downloadMs=" + downloadMs + "; verifyMs=" + verified.VerifyMs + "; totalMs=" + Clock.ElapsedMilliseconds);
                WriteStatus("success", "YACS " + Tag + " download and package verified. Installation left in place.");
                return;
            }
            installed = Install(Root, zip, Tag.Substring(1), delegate
            {
                restartYasb = DesktopRunning("yasb", session);
                restartGlaze = DesktopRunning("glazewm", session);
                if (restartYasb) yasbc = FindTool("yasbc.exe");
                if (restartGlaze) glaze = FindTool("glazewm.exe");
                stopped = true;
                WriteStatus("running", "Stopping the desktop to apply the update…");
                if (restartYasb) StopDesktop("yasb", yasbc, "stop", session);
                if (restartGlaze) StopDesktop("glazewm", glaze, "command wm-exit", session);
                WriteStatus("running", "Applying the YACS files…");
            });
            WriteStatus("running", "Restarting the desktop…");
            AppendLog("Files applied: downloadMs=" + downloadMs + "; verifyMs=" + installed.VerifyMs + "; stopMs=" + installed.StopMs +
                "; mergeMs=" + installed.MergeMs + "; replaceMs=" + installed.ReplaceMs + "; installMs=" + installed.TotalMs);
        }
        catch (Exception error) { WriteStatus("failed", error.Message); AppendLog(error.ToString()); }
        finally
        {
            try
            {
                Stopwatch restart = Stopwatch.StartNew();
                List<string> restartErrors = new List<string>();
                if (stopped)
                {
                    try { if (restartYasb && !DesktopRunning("yasb", session)) StartDesktop(yasbc, "start"); }
                    catch (Exception error) { restartErrors.Add(error.Message); }
                    try { if (restartGlaze && !DesktopRunning("glazewm", session)) StartDesktop(glaze, "start --config " + Quote(Path.Combine(Root, "glazewm", "config.yaml"))); }
                    catch (Exception error) { restartErrors.Add(error.Message); }
                }
                if (restartErrors.Count > 0) throw new IOException(String.Join(" ", restartErrors));
                if (installed != null)
                {
                    AppendLog("Completed: restartMs=" + restart.ElapsedMilliseconds + "; totalMs=" + Clock.ElapsedMilliseconds);
                    WriteStatus("success", "YACS " + Tag + " is installed. Backup saved to " + installed.Backup);
                }
            }
            catch (Exception error) { WriteStatus("failed", "Could not restart the desktop. " + error.Message); AppendLog(error.ToString()); }
            finally
            {
                if (heartbeat != null) heartbeat.Dispose();
                if (File.Exists(zip)) File.Delete(zip);
                if (File.Exists(zip + ".sha256")) File.Delete(zip + ".sha256");
                if (locked) mutex.ReleaseMutex();
                mutex.Dispose();
            }
        }
    }

    public sealed class InstallResult
    {
        public string Backup;
        public long VerifyMs, StopMs, MergeMs, ReplaceMs, TotalMs;
    }
    private sealed class Inventory
    {
        public string Version;
        public Dictionary<string, string> Files = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
    }
    private static void AssertRelative(string name)
    {
        if (String.IsNullOrEmpty(name) || Regex.IsMatch(name, "[\\\\:\"<>|?*\\x00-\\x1f]")) throw new IOException("Invalid YACS package path: " + name);
        foreach (string part in name.Split('/'))
            if (part.Length == 0 || part.EndsWith(".") || part.EndsWith(" ") || Regex.IsMatch(part, @"\A(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(?:\.|$)", RegexOptions.IgnoreCase))
                throw new IOException("Invalid YACS package path: " + name);
    }
    private static Inventory ReadInventory(string folder)
    {
        Dictionary<string, object> manifest = Json.Deserialize<Dictionary<string, object>>(File.ReadAllText(Path.Combine(folder, ".yacs-package.json")));
        Dictionary<string, object> version = Json.Deserialize<Dictionary<string, object>>(File.ReadAllText(Path.Combine(folder, "version.json")));
        if (!manifest.ContainsKey("format") || Convert.ToInt32(manifest["format"]) != 1 || !manifest.ContainsKey("version") || !manifest.ContainsKey("files") ||
            !version.ContainsKey("name") || (string)version["name"] != "YACS" || !version.ContainsKey("version") ||
            !Object.Equals(version["version"], manifest["version"]) || !(manifest["version"] is string) ||
            !Regex.IsMatch((string)manifest["version"], @"\A(?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*)(?:-beta\.[1-9][0-9]*)?\z"))
            throw new IOException("Invalid YACS package manifest.");
        Inventory inventory = new Inventory { Version = (string)manifest["version"] };
        Dictionary<string, object> files = manifest["files"] as Dictionary<string, object>;
        if (files == null) throw new IOException("Invalid YACS package file inventory.");
        foreach (KeyValuePair<string, object> file in files)
        {
            AssertRelative(file.Key);
            if (String.Equals(file.Key, ".yacs-package.json", StringComparison.OrdinalIgnoreCase) || inventory.Files.ContainsKey(file.Key) || !(file.Value is string) || !Regex.IsMatch((string)file.Value, @"\A[a-fA-F0-9]{64}\z"))
                throw new IOException("Invalid YACS package file inventory.");
            inventory.Files.Add(file.Key, (string)file.Value);
        }
        foreach (string required in new string[] { "version.json", "yasb/config.yaml", "glazewm/config.yaml", "Scripts/Update-Yacs.ps1" })
            if (!inventory.Files.ContainsKey(required)) throw new IOException("Missing " + required + " in the YACS inventory.");
        return inventory;
    }
    private static List<string> GetFiles(string folder)
    {
        if ((File.GetAttributes(folder) & FileAttributes.ReparsePoint) != 0) throw new IOException("YACS cannot update linked paths: " + folder);
        List<string> files = new List<string>();
        foreach (string entry in Directory.GetFileSystemEntries(folder))
        {
            FileAttributes attributes = File.GetAttributes(entry);
            if ((attributes & FileAttributes.ReparsePoint) != 0) throw new IOException("YACS cannot update linked paths: " + entry);
            if ((attributes & FileAttributes.Directory) != 0) files.AddRange(GetFiles(entry));
            else files.Add(entry);
        }
        return files;
    }
    private static string HashFile(string path)
    {
        using (SHA256 hash = SHA256.Create())
        using (FileStream stream = File.OpenRead(path)) return BitConverter.ToString(hash.ComputeHash(stream)).Replace("-", "");
    }
    public static InstallResult Install(string folder, string package, string expectedVersion, Action beforeReplace)
    {
        return ApplyPackage(folder, package, expectedVersion, beforeReplace, false);
    }
    public static InstallResult VerifyPackage(string folder, string package, string expectedVersion)
    {
        return ApplyPackage(folder, package, expectedVersion, null, true);
    }
    private static InstallResult ApplyPackage(string folder, string package, string expectedVersion, Action beforeReplace, bool verifyOnly)
    {
        Stopwatch total = Stopwatch.StartNew(), phase = Stopwatch.StartNew();
        InstallResult result = new InstallResult();
        folder = Path.GetFullPath(folder).TrimEnd('\\', '/');
        string parent = Path.GetDirectoryName(folder);
        if (String.IsNullOrEmpty(parent) || Directory.Exists(Path.Combine(folder, ".git")) || File.Exists(Path.Combine(folder, ".git"))) throw new IOException("Update a Git checkout with Git.");
        Inventory baseline = ReadInventory(folder);
        if (!verifyOnly && baseline.Version == expectedVersion) throw new IOException("This version of YACS is already installed.");
        GetFiles(folder);
        string stage = Path.Combine(parent, ".yacs-stage-" + Path.GetRandomFileName().Replace(".", ""));
        string backup = Path.Combine(parent, "YACS-backup-" + baseline.Version + "-" + Guid.NewGuid().ToString("N").Substring(0, 8));
        try
        {
            Dictionary<string, bool> paths = new Dictionary<string, bool>(StringComparer.OrdinalIgnoreCase);
            using (ZipArchive archive = ZipFile.OpenRead(package))
            {
                long bytes = 0;
                foreach (ZipArchiveEntry entry in archive.Entries)
                {
                    AssertRelative(entry.FullName);
                    if (paths.ContainsKey(entry.FullName)) throw new IOException("The YACS ZIP contains duplicate file paths.");
                    paths.Add(entry.FullName, true);
                    bytes += entry.Length;
                    if (bytes > 1073741824 || paths.Count > 10000) throw new IOException("The YACS ZIP is too large.");
                }
                foreach (ZipArchiveEntry entry in archive.Entries)
                {
                    string target = Path.GetFullPath(Path.Combine(stage, entry.FullName));
                    if (!target.StartsWith(stage + Path.DirectorySeparatorChar, StringComparison.OrdinalIgnoreCase)) throw new IOException("Invalid YACS package path.");
                    Directory.CreateDirectory(Path.GetDirectoryName(target));
                    entry.ExtractToFile(target);
                }
            }
            Inventory incoming = ReadInventory(stage);
            if (incoming.Version != expectedVersion || paths.Count != incoming.Files.Count + 1) throw new IOException("The YACS ZIP does not match its release or inventory.");
            foreach (KeyValuePair<string, string> file in incoming.Files)
                if (!paths.ContainsKey(file.Key) || !String.Equals(HashFile(Path.Combine(stage, file.Key)), file.Value, StringComparison.OrdinalIgnoreCase))
                    throw new IOException("YACS package file failed verification: " + file.Key);
            result.VerifyMs = phase.ElapsedMilliseconds;
            if (verifyOnly) { result.TotalMs = total.ElapsedMilliseconds; return result; }
            phase.Restart();
            if (beforeReplace != null) beforeReplace();
            result.StopMs = phase.ElapsedMilliseconds;
            phase.Restart();
            foreach (string file in GetFiles(folder))
            {
                string name = file.Substring(folder.Length + 1).Replace('\\', '/');
                if (String.Equals(name, ".yacs-package.json", StringComparison.OrdinalIgnoreCase) || String.Equals(name, "version.json", StringComparison.OrdinalIgnoreCase)) continue;
                string oldHash;
                if (baseline.Files.TryGetValue(name, out oldHash) && String.Equals(HashFile(file), oldHash, StringComparison.OrdinalIgnoreCase)) continue;
                string target = Path.Combine(stage, name);
                Directory.CreateDirectory(Path.GetDirectoryName(target));
                File.Copy(file, target, true);
            }
            result.MergeMs = phase.ElapsedMilliseconds;
            phase.Restart();
            Directory.Move(folder, backup);
            try { Directory.Move(stage, folder); }
            catch { Directory.Move(backup, folder); throw; }
            result.Backup = backup;
            result.ReplaceMs = phase.ElapsedMilliseconds;
            result.TotalMs = total.ElapsedMilliseconds;
            return result;
        }
        finally
        {
            if (Directory.Exists(stage))
            {
                if (!String.Equals(Path.GetDirectoryName(stage), parent, StringComparison.OrdinalIgnoreCase) || !Regex.IsMatch(Path.GetFileName(stage), @"\A\.yacs-stage-[a-z0-9]{11}\z"))
                    throw new IOException("Unexpected YACS staging folder.");
                GetFiles(stage);
                Directory.Delete(stage, true);
            }
        }
    }
    private static void Download(string url, string path, int seconds)
    {
        string curl = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.System), "curl.exe");
        string args = "--ipv4 --silent --show-error --location --proto =https --proto-redir =https --connect-timeout 10 --max-time " + seconds +
            " --max-filesize 268435456 --output " + Quote(path) + " --write-out " + Quote("%{http_code}") + " -- " + Quote(url);
        ProcessResult result = RunTool(curl, args, (seconds + 5) * 1000);
        if (result.Code != 0 || result.Output.Trim() != "200") throw new IOException("Could not download the YACS update (curl " + result.Code + ", HTTP " + result.Output.Trim() + "). " + result.Error.Trim());
    }
    private sealed class ProcessResult { public int Code; public string Output, Error; }
    private static ProcessResult RunTool(string tool, string args, int timeout)
    {
        ProcessStartInfo start = Hidden(tool);
        start.Arguments = args;
        start.RedirectStandardOutput = true;
        start.RedirectStandardError = true;
        using (Process process = new Process())
        {
            StringBuilder output = new StringBuilder(), errors = new StringBuilder();
            process.StartInfo = start;
            process.OutputDataReceived += delegate(object sender, DataReceivedEventArgs line) { if (line.Data != null) lock (output) { if (output.Length < 12000) output.AppendLine(line.Data); } };
            process.ErrorDataReceived += delegate(object sender, DataReceivedEventArgs line) { if (line.Data != null) lock (errors) { if (errors.Length < 12000) errors.AppendLine(line.Data); } };
            process.Start();
            process.BeginOutputReadLine(); process.BeginErrorReadLine();
            if (!process.WaitForExit(timeout)) { process.Kill(); process.WaitForExit(); throw new IOException("The command did not finish in time: " + Path.GetFileName(tool)); }
            process.WaitForExit();
            return new ProcessResult { Code = process.ExitCode, Output = output.ToString(), Error = errors.ToString() };
        }
    }
    private static bool DesktopRunning(string name, int session)
    {
        bool found = false;
        foreach (Process process in Process.GetProcessesByName(name))
            using (process) { if (process.SessionId != session) throw new IOException(name + " is running in another Windows session."); else found = true; }
        return found;
    }
    private static string FindTool(string name)
    {
        foreach (string directory in (Environment.GetEnvironmentVariable("PATH") ?? "").Split(Path.PathSeparator))
        {
            string path = Path.Combine(directory.Trim('"'), name);
            if (File.Exists(path)) return path;
        }
        throw new FileNotFoundException("Could not find the desktop command: " + name);
    }
    private static void StopDesktop(string name, string tool, string args, int session)
    {
        ProcessResult stopped = RunTool(tool, args, 15000);
        if (stopped.Code != 0) throw new IOException("Could not stop " + name + ": " + stopped.Error.Trim());
        Stopwatch watch = Stopwatch.StartNew();
        while (DesktopRunning(name, session)) { if (watch.ElapsedMilliseconds > 15000) throw new IOException(name + " did not exit. YACS files were left in place."); Thread.Sleep(100); }
    }
    private static void StartDesktop(string tool, string args)
    {
        // glazewm start can remain alive for the desktop session. Do not wait
        // for its exit or leave it attached to the updater's redirected pipe.
        ProcessStartInfo start = Hidden(tool);
        start.Arguments = args;
        start.EnvironmentVariables["YASB_CONFIG_HOME"] = Path.Combine(Root, "yasb");
        start.EnvironmentVariables["GLAZEWM_CONFIG_PATH"] = Path.Combine(Root, "glazewm", "config.yaml");
        using (Process process = Process.Start(start))
        {
            if (process == null || (process.WaitForExit(500) && process.ExitCode != 0))
                throw new IOException("Could not start " + Path.GetFileName(tool) + ".");
        }
    }

    private static ProcessStartInfo Hidden(string file)
    {
        return new ProcessStartInfo(file) { UseShellExecute = false, CreateNoWindow = true, WindowStyle = ProcessWindowStyle.Hidden, WorkingDirectory = Path.GetTempPath() };
    }

    private static string Quote(string value)
    {
        StringBuilder quoted = new StringBuilder("\"");
        int slashes = 0;
        foreach (char character in value)
        {
            if (character == '\\') { slashes++; continue; }
            quoted.Append('\\', character == '"' ? slashes * 2 + 1 : slashes);
            quoted.Append(character);
            slashes = 0;
        }
        quoted.Append('\\', slashes * 2);
        return quoted.Append('"').ToString();
    }

    private static void WriteStatus(string state, string message)
    {
        lock (StatusLock)
        {
            CurrentState = state;
            CurrentMessage = message;
            Directory.CreateDirectory(Path.GetDirectoryName(ResultPath));
            long time = (long)(DateTime.UtcNow - new DateTime(1970, 1, 1)).TotalMilliseconds;
            string json = Json.Serialize(new { root = Root, tag = Tag, state = state, message = message, time = time });
            string temporary = Path.Combine(Path.GetDirectoryName(ResultPath), "s-" + Guid.NewGuid().ToString("N").Substring(0, 16) + ".tmp");
            try
            {
                File.WriteAllText(temporary, json, new UTF8Encoding(false));
                if (File.Exists(ResultPath)) File.Replace(temporary, ResultPath, null);
                else File.Move(temporary, ResultPath);
            }
            finally { if (File.Exists(temporary)) File.Delete(temporary); }
        }
    }

    private static void AppendLog(string message)
    {
        Directory.CreateDirectory(Path.GetDirectoryName(ResultPath));
        File.AppendAllText(Path.Combine(Path.GetDirectoryName(ResultPath), "update-launch.log"), DateTime.UtcNow.ToString("o") + " " + message + Environment.NewLine, new UTF8Encoding(false));
    }
}
