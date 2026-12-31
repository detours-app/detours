extension WindowsContentSearchScripts {
    static let readers = #"""
        bool Text(string path, Func<string,string,int,int> scan) {
            using(var file=File.Open(path,FileMode.Open,FileAccess.Read,FileShare.ReadWrite|FileShare.Delete)) {
                var data=new byte[1048580];
                int size=file.Read(data,0,1048576), index=0;
                var utf=new UTF8Encoding(false,true);
                Encoding encoding=utf;
                if(size>=2 && data[0]==255 && data[1]==254) {encoding=Encoding.Unicode;index=2;}
                else if(size>=2 && data[0]==254 && data[1]==255) {encoding=Encoding.BigEndianUnicode;index=2;}
                else if(size>=3 && data[0]==239 && data[1]==187 && data[2]==191) index=3;
                else if(Array.IndexOf(data,(byte)0,0,Math.Min(size,8192))>=0) return false;
                string pending="";
                int row=1;
                while(size>0 && Active()) {
                    int end=size;
                    if(file.Position<file.Length) {
                        if(encoding==utf) {
                            int last=size-1;
                            while(last>size-4 && last>0 && (data[last]&192)==128) last--;
                            if(data[last]>=192) end=last;
                        } else {
                            if((end-index)%2==1) end--;
                            if(end>=2 && char.IsHighSurrogate(encoding.GetChars(data,end-2,2)[0])) end-=2;
                        }
                    }
                    string block;
                    try { block=encoding.GetString(data,index,end-index); }
                    catch(DecoderFallbackException) { block=Encoding.GetEncoding(1252).GetString(data,index,end-index); }
                    var lines=(pending+block).Split('\n');
                    for(int j=0;j<lines.Length-1;j++) scan(lines[j].TrimEnd('\r'),"line "+row++,int.MaxValue);
                    pending=lines[lines.Length-1].Normalize();
                    if(pending.Length>1048576+query.Length) {
                        int split=pending.Length-query.Length-30;
                        if(char.IsLowSurrogate(pending[split])) split--;
                        pending=pending.Substring(scan(pending,"line "+row,split));
                    }
                    Array.Copy(data,end,data,0,size-end);
                    size-=end;
                    size+=file.Read(data,size,1048576);
                    index=0;
                }
                if(Active()) scan(pending,"line "+row,int.MaxValue);
                return true;
            }
        }
        void PDF(string path, Action<string,string> emit) {
            if(String.IsNullOrEmpty(pdf)) throw new Skip("pdfReaderUnavailable");
            var info=new ProcessStartInfo(Path.Combine(pdf,"pdftotext.exe"),"-enc UTF-8 \""+path+"\" -") {
                UseShellExecute=false,CreateNoWindow=true,RedirectStandardOutput=true,
                RedirectStandardError=true,StandardOutputEncoding=Encoding.UTF8
            };
            info.EnvironmentVariables["DETOURS_POPPLER_DATA"]=Path.Combine(pdf,"poppler-data");
            using(var process=new Process {StartInfo=info}) {
                try { if(!process.Start()) throw new Skip("pdfReaderUnavailable"); }
                catch { throw new Skip("pdfReaderUnavailable"); }
                var error=process.StandardError.ReadToEndAsync();
                var result=process.StandardOutput.ReadToEndAsync();
                while(!process.WaitForExit(100)) {
                    if(!Active()) { process.Kill(); return; }
                }
                if(process.ExitCode!=0) throw new Skip(error.Result.IndexOf("password",StringComparison.OrdinalIgnoreCase)>=0?"passwordProtected":"unreadable");
                if(String.IsNullOrWhiteSpace(result.Result)) throw new Skip("noText");
                int number=1;
                foreach(var page in result.Result.Split('\f')) emit(page,"page "+number++);
            }
        }
    """#
}
