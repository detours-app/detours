import Foundation

enum WindowsContentSearchScripts {
    static let dispatcher = script.utf16LittleEndianData.base64EncodedString()
    static let script = PowerShellChannel.standardStreams + "\n" + #"""
    function Read-Exact([int]$Count) {
        $buffer = [byte[]]::new($Count)
        $offset = 0
        while ($offset -lt $Count) {
            $read = $stdinStream.Read($buffer, $offset, $Count - $offset)
            if ($read -le 0) {
                if ($offset -eq 0) { return $null }
                throw "Unexpected end of Windows search request stream."
            }
            $offset += $read
        }
        return $buffer
    }

    function Write-Frame([string]$Json) {
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($Json)
        $len = [System.BitConverter]::GetBytes([uint32]$bytes.Length)
        if ([System.BitConverter]::IsLittleEndian) { [array]::Reverse($len) }
        $stdoutStream.Write($len, 0, 4)
        $stdoutStream.Write($bytes, 0, $bytes.Length)
        $stdoutStream.Flush()
    }

    $lengthBytes = Read-Exact 4
    if ($null -eq $lengthBytes) { return }
    if ([System.BitConverter]::IsLittleEndian) { [array]::Reverse($lengthBytes) }
    $length = [System.BitConverter]::ToUInt32($lengthBytes, 0)
    $payloadBytes = Read-Exact ([int]$length)
    $request = [System.Text.Encoding]::UTF8.GetString($payloadBytes) | ConvertFrom-Json
    Write-Frame (@{pid = $PID} | ConvertTo-Json -Compress)
    try {
        $stop = Join-Path $env:TEMP ("detours-search-" + $request.token)
        Get-ChildItem -LiteralPath $env:TEMP -Filter 'detours-search-*' -File | Where-Object {
            $_.Name -match '^detours-search-[0-9A-Fa-f-]{36}$' -and $_.LastWriteTime -lt (Get-Date).AddDays(-1)
        } | Remove-Item -ErrorAction SilentlyContinue
        Add-Type -TypeDefinition $request.source -ReferencedAssemblies System,System.Core,System.Xml,System.IO.Compression,System.Web.Extensions,System.Xml.Linq
        $search = [DetoursSearch]::Run($request.root,$request.query,$request.hidden,$stop)
        if ($search.NeedsReader()) {
            Write-Frame '{"needsReader":true}'
            $size = Read-Exact 4
            if ($null -eq $size) { return }
            if ([System.BitConverter]::IsLittleEndian) { [array]::Reverse($size) }
            $reader = Read-Exact ([System.BitConverter]::ToInt32($size,0))
            if ($null -eq $reader) { return }
            $search.SearchPDFs(([Text.Encoding]::UTF8.GetString($reader) | ConvertFrom-Json).folder)
        }
        Write-Frame '{"done":true}'
    } catch {
        Write-Frame '{"error":"Could not search this folder."}'
    }
    """#

    static let stop = #"""
    param($Arguments)
    [IO.File]::WriteAllText((Join-Path $env:TEMP ('detours-search-' + $Arguments.token)), '')
    $true
    """#

    private static let paths = #"""
    param($Arguments)
    $ErrorActionPreference = 'Stop'
    $base = Join-Path $env:USERPROFILE '.detours-tools'
    $folder = Join-Path $base ('poppler-26.12.0-0.4.12-' + $Arguments.exe.Substring(0,12) + '-' + $Arguments.zip.Substring(0,12))
    $stage = Join-Path $base ('stage-' + $Arguments.id)

    function Test-Reader {
        (Test-Path -LiteralPath "$folder\poppler-data\cMap\Adobe-Japan1\90ms-RKSJ-H" -PathType Leaf) -and
        (Test-Path -LiteralPath "$folder\pdftotext.exe" -PathType Leaf) -and
        ((Get-FileHash -LiteralPath "$folder\pdftotext.exe").Hash -eq $Arguments.exe)
    }

    """#

    static let prepare = paths + #"""
    if (Test-Reader) {
        @{folder=$folder}
    } else {
        [IO.Directory]::CreateDirectory($stage) | Out-Null
        @{folder=$folder;stage=$stage}
    }
    """#

    static let discardStage = paths + #"""
    if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
    $true
    """#

    static let install = paths + #"""
    try {
        if ((Get-FileHash -LiteralPath "$stage\pdftotext.exe").Hash -ne $Arguments.exe -or
            (Get-FileHash -LiteralPath "$stage\poppler-data.zip").Hash -ne $Arguments.zip) { throw 'Reader verification failed' }
        Expand-Archive -LiteralPath "$stage\poppler-data.zip" -DestinationPath "$stage\poppler-data"
        [IO.File]::Delete("$stage\poppler-data.zip")
        if (!(Test-Reader)) {
            $previous = Join-Path $base ('incomplete-' + $Arguments.id)
            if (Test-Path -LiteralPath $folder) { [IO.Directory]::Move($folder,$previous) }
            try { [IO.Directory]::Move($stage,$folder) }
            catch {
                if (!(Test-Reader)) {
                    if ((Test-Path -LiteralPath $previous) -and !(Test-Path -LiteralPath $folder)) {
                        [IO.Directory]::Move($previous,$folder)
                    }
                    throw
                }
            }
        }
        $true
    } finally {
        if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
    }
    """#

    static let engine = #"""
    using System;
    using System.Collections.Generic;
    using System.Diagnostics;
    using System.IO;
    using System.IO.Compression;
    using System.Linq;
    using System.Text;
    using System.Text.RegularExpressions;
    using System.Xml;
    using System.Globalization;
    using System.Web.Script.Serialization;
    using System.Threading;
    using System.Threading.Tasks;

    public partial class DetoursSearch {
        string query, pdf, stop;
        bool hidden, limited;
        Stopwatch stopClock = Stopwatch.StartNew();
        int searched, matched;
        Stream output = Console.OpenStandardOutput();
        JavaScriptSerializer json = new JavaScriptSerializer();
        List<object> batch = new List<object>();
        object gate = new object();
        volatile bool cancelled;
        class Skip: Exception { public Skip(string reason):base(reason) {} }

        // Only Cloud Files reparse tags represent searchable entries. Reading
        // the directory record does not open the file or hydrate its contents.
        [System.Runtime.InteropServices.StructLayout(System.Runtime.InteropServices.LayoutKind.Explicit, Size=592)]
        struct FindData {
            [System.Runtime.InteropServices.FieldOffset(0)] public int attributes;
            [System.Runtime.InteropServices.FieldOffset(36)] public uint tag;
        }
        [System.Runtime.InteropServices.DllImport("kernel32.dll", ExactSpelling=true, CharSet=System.Runtime.InteropServices.CharSet.Unicode, SetLastError=true)]
        static extern IntPtr FindFirstFileW(string path, out FindData data);
        [System.Runtime.InteropServices.DllImport("kernel32.dll")]
        static extern bool FindClose(IntPtr handle);

        public static string CloudState(int attributes, uint tag) {
            if ((attributes & 0x400)!=0 && (tag & 0xFFFF0FFFu)!=0x9000001Au) return "link";
            return (attributes & 0x441000)!=0 ? "offline" : "local";
        }

        static string EntryState(string path, FileAttributes attributes) {
            if ((attributes & FileAttributes.ReparsePoint)==0) return CloudState((int)attributes,0);
            FindData data;
            IntPtr handle=FindFirstFileW(path,out data);
            if(handle==new IntPtr(-1)) throw new IOException();
            try { return CloudState(data.attributes,data.tag); }
            finally { FindClose(handle); }
        }

        List<string> documents = new List<string>();
        public static DetoursSearch Run(string root, string phrase, bool show, string marker) {
            var search = new DetoursSearch {query=phrase.Trim().Normalize(),hidden=show,stop=marker};

            root = root.StartsWith(@"\\") ? @"\\?\UNC\"+root.Substring(2) : @"\\?\"+root;
            if (!Directory.Exists(root)) throw new IOException();
            if(File.Exists(marker)) { File.Delete(marker); search.cancelled=true; return search; }
            var work = new System.Collections.Concurrent.BlockingCollection<string>();
            Action consume = delegate {
                foreach (var path in work.GetConsumingEnumerable()) {
                    if (!search.Active()) break;
                    search.Read(path,true);
                }
            };
            var tasks = new [] { Task.Run(consume), Task.Run(consume) };
            try { search.Walk(root,work,true); }
            finally {
                work.CompleteAdding();
                while (!Task.WaitAll(tasks,100)) search.Active();
            }
            if (!search.cancelled) search.Flush();
            return search;
        }
        public bool NeedsReader() { return documents.Count > 0 && !limited && !cancelled; }
        public void SearchPDFs(string reader) {
            pdf = reader;
            Parallel.ForEach(documents, new ParallelOptions { MaxDegreeOfParallelism = 2 }, (path, state) => {
                if (!Active()) state.Stop();
                else Read(path,true);
            });
            if (!cancelled) Flush();
        }
        void Flush() {
            lock(gate) {
                batch.Add(new {searched,limited});
                var bytes = Encoding.UTF8.GetBytes(json.Serialize(new {events=batch}));
                var size = BitConverter.GetBytes(System.Net.IPAddress.HostToNetworkOrder(bytes.Length));
                output.Write(size,0,4);
                output.Write(bytes,0,bytes.Length);
                output.Flush();
                batch.Clear();
            }
        }
        bool Active() {
            lock(gate) {
                if (cancelled || limited) return false;
                if(stopClock.ElapsedMilliseconds < 400) return true;
                stopClock.Restart();
                if (File.Exists(stop)) { File.Delete(stop); cancelled=true; return false; }
                Flush();
                return true;
            }
        }
        void Report(object hit, string reason) {
            lock(gate) {
                if (limited || cancelled) return;
                if (reason != null) batch.Add(new {reason,searched,limited});
                else {
                    searched++;
                    if (hit != null) {
                        batch.Add(new {match=hit,searched,limited});
                        limited = ++matched >= 1000;
                    }
                }
                if ((hit != null && matched == 1) || batch.Count >= 49) Flush();
            }
        }
        void Walk(string root, System.Collections.Concurrent.BlockingCollection<string> work, bool top) {
            try {
                foreach (string path in Directory.EnumerateFileSystemEntries(root)) {
                    if (!Active()) return;
                    try {
                        var name=Path.GetFileName(path);
                        var attr=File.GetAttributes(path);
                        if (name==".git" || name=="node_modules") continue;
                        if (!hidden && (name.StartsWith(".") || (attr & FileAttributes.Hidden)!=0)) continue;
                        var ext=Path.GetExtension(name).ToLowerInvariant();
                        string state=EntryState(path,attr);
                        if (state=="link") continue;
                        if (state=="offline") { Report(null,"notDownloaded"); continue; }
                        if ((attr & FileAttributes.Directory)!=0) {
                            if (!new[]{".app",".framework",".bundle",".photoslibrary",".sparsebundle"}.Contains(ext)) Walk(path,work,false);
                        } else if (ext==".pdf") documents.Add(path);
                        else if (new[]{".docx",".xlsx",".pptx"}.Contains(ext)) work.Add(path);
                        else Read(path,false);
                    } catch { Report(null,"unreadable"); }
                }
            } catch { if (top) throw; Report(null,"unreadable"); }
        }
        void Read(string path, bool doc) {
            try {
                int count=0;
                string snippet="",position="";
                int start=0,length=0;
                string needle=doc ? Regex.Replace(query,@"\s+"," ") : query;
                Func<string,string,int,int> scan = (line,pos,boundary) => {
                    line = (doc ? Regex.Replace(line,@"\s+"," ") : line).Normalize();
                    int cursor=0;
                    while(cursor<line.Length) {
                        int i=line.IndexOf(needle,cursor,StringComparison.OrdinalIgnoreCase);
                        if (i<0 || i>=boundary) break;
                        if (count++==0) {
                            position=pos;
                            int left=Math.Max(0,i-30);
                            if (left>0 && char.IsLowSurrogate(line[left])) left--;
                            string head=line.Substring(left,i-left).TrimStart();
                            if (left>0) head="…"+head;
                            start=head.Length;
                            int n=Math.Min(200-start,line.Length-i);
                            bool more=i+n<line.Length;
                            if(more) n--;
                            if(n>0 && char.IsHighSurrogate(line[i+n-1])) n--;
                            length=Math.Min(needle.Length,n);
                            snippet=head+line.Substring(i,n)+(more?"…":"");
                        }
                        cursor=i+needle.Length;
                    }
                    return Math.Max(cursor,boundary);
                };
                if(doc) {
                    Action<string,string> part=(text,pos)=>scan(text,pos,int.MaxValue);
                    if(Path.GetExtension(path).ToLowerInvariant()==".pdf") PDF(path,part);
                    else Office(path,part);
                } else if(!Text(path,scan)) return;
                string remote="/"+path.Substring(4).Replace('\\','/');
                Report(count==0 ? null : new {path=Convert.ToBase64String(Encoding.UTF8.GetBytes(remote)),count,position,snippet,start,length},null);
            } catch(Skip e) { Report(null,e.Message); }
              catch { Report(null,"unreadable"); }
        }
    """# + "\n" + readers + "\n" + office + "\n}"
}
