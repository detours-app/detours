extension WindowsContentSearchScripts {
    static let office = #"""
        class Parts {
            ZipArchive zip;
            long total;
            HashSet<string> opened = new HashSet<string>();
            public Parts(ZipArchive input) {zip=input;}
            public bool Has(string name) {return zip.GetEntry(name)!=null;}
            public XmlReader Open(string name) {
                var entry=zip.GetEntry(name);
                if(entry==null) throw new IOException();
                if(opened.Add(name)) total+=entry.Length;
                if(entry.Length>67108864 || total>268435456) throw new Skip("tooLarge");
                return XmlReader.Create(entry.Open(),new XmlReaderSettings {
                    DtdProcessing=DtdProcessing.Prohibit,XmlResolver=null,CloseInput=true
                });
            }
            public XmlDocument Load(string name) {
                var doc=new XmlDocument {XmlResolver=null};
                using(var reader=Open(name)) doc.Load(reader);
                return doc;
            }
            public Dictionary<string,string> Targets(string part) {
                var map=new Dictionary<string,string>();
                var source=new Uri("http://package/"+part);
                var name=part==""?"_rels/.rels":new Uri(source,"_rels/"+Path.GetFileName(part)+".rels").AbsolutePath.TrimStart('/');
                if(!Has(name)) return map;
                foreach(XmlElement e in Nodes(Load(name),"Relationship")) {
                    if(e.GetAttribute("TargetMode")=="External") continue;
                    var target=Uri.UnescapeDataString(new Uri(source,e.GetAttribute("Target")).AbsolutePath.TrimStart('/'));
                    map[e.GetAttribute("Id")]=target;
                    if(e.GetAttribute("Type").EndsWith("/officeDocument")) map["main"]=target;
                }
                return map;
            }
        }
        static IEnumerable<XmlElement> Nodes(XmlNode parent,string local) {
            return parent.SelectNodes(".//*[local-name()='"+local+"']").Cast<XmlElement>();
        }
        static string Link(XmlElement e) {
            return e.Attributes.Cast<XmlAttribute>().First(a=>a.LocalName=="id" && a.Prefix!="").Value;
        }
        static bool Next(XmlReader reader) {
            if(!reader.Read()) return false;
            while(reader.NodeType==XmlNodeType.Element && reader.LocalName=="Fallback") {
                reader.Skip();
                if(reader.EOF) return false;
            }
            return true;
        }
        void Paragraphs(Parts parts,string name,string position,Action<string,string> emit) {
            var stack=new Stack<StringBuilder>();
            using(var r=parts.Open(name)) {
                while(Next(r)) {
                    if(r.NodeType==XmlNodeType.Element) {
                        if(r.LocalName=="p" && !r.IsEmptyElement) stack.Push(new StringBuilder());
                        if(stack.Count==0) continue;
                        if(r.LocalName=="br" || r.LocalName=="tab") stack.Peek().Append(' ');
                        if(r.LocalName=="t" && !r.IsEmptyElement) stack.Peek().Append(r.ReadString());
                    } else if(r.NodeType==XmlNodeType.EndElement && r.LocalName=="p") {
                        if(!Active()) return;
                        emit(stack.Pop().ToString(),position);
                    }
                }
            }
        }
        void Office(string path, Action<string,string> emit) {
            using(var input=File.OpenRead(path)) {
                byte[] header=new byte[8];
                input.Read(header,0,8);
                if(BitConverter.ToString(header)=="D0-CF-11-E0-A1-B1-1A-E1") throw new Skip("passwordProtected");
                input.Position=0;
                using(var zip=new ZipArchive(input,ZipArchiveMode.Read)) {
                    var parts=new Parts(zip);
                    var roots=parts.Targets("");
                    string main;
                    var type=Path.GetExtension(path).ToLowerInvariant();
                    if(!roots.TryGetValue("main",out main))
                        main=type==".docx"?"word/document.xml":type==".xlsx"?"xl/workbook.xml":"ppt/presentation.xml";
                    var doc=type==".docx"?null:parts.Load(main);
                    var targets=parts.Targets(main);
                    if(type==".docx") {
                        Paragraphs(parts,main,"",emit);
                        foreach(var entry in zip.Entries)
                            if(Regex.IsMatch(entry.FullName,@"^word/(header|footer|footnotes|endnotes|comments)\d*\.xml$"))
                                Paragraphs(parts,entry.FullName,"",emit);
                    } else if(type==".pptx") {
                        int index=0;
                        foreach(var slide in Nodes(doc,"sldId")) {
                            string file=targets[Link(slide)],pos="slide "+(++index);
                            Paragraphs(parts,file,pos,emit);
                            foreach(var note in parts.Targets(file).Values.Where(n=>n.Contains("/notesSlides/")))
                                Paragraphs(parts,note,pos,emit);
                        }
                        if(index==0) throw new IOException();
                    } else Sheets(parts,doc,targets,emit);
                }
            }
        }
        static bool DateFormat(int id,string code) {
            if((id>=14 && id<=22)||(id>=45 && id<=47)) return true;
            if(code==null) return false;
            bool quote=false,bracket=false,escape=false;
            foreach(char c in code.ToLowerInvariant()) {
                if(escape) {escape=false;continue;}
                if(c=='\\') escape=true;
                else if(c=='"') quote=!quote;
                else if(c=='[') bracket=true;
                else if(c==']') bracket=false;
                else if(!bracket && !quote && "ydhs".IndexOf(c)>=0) return true;
            }
            return false;
        }
        static string DateValue(string value,bool mac) {
            double serial;
            if(!Double.TryParse(value,NumberStyles.Float,CultureInfo.InvariantCulture,out serial) ||
               Double.IsNaN(serial) || serial<0 || serial>=(mac?2957004:2958466)) return value;
            var days=Math.Floor(serial);
            var seconds=Math.Round((serial-days)*86400,MidpointRounding.AwayFromZero);
            try {
                var date=(mac?new DateTime(1904,1,1):new DateTime(1899,12,30)).AddDays(days+(!mac && days<60?1:0)).AddSeconds(seconds);
                return date.ToString(seconds>0?"yyyy-MM-dd HH:mm:ss":"yyyy-MM-dd",CultureInfo.InvariantCulture);
            } catch(ArgumentOutOfRangeException) {return value;}
        }
        void Sheets(Parts parts,XmlDocument book,Dictionary<string,string> targets,Action<string,string> emit) {
            bool mac=Nodes(book,"workbookPr").Any(p=>new[]{"1","true"}.Contains(p.GetAttribute("date1904")));
            var shared=new List<string>();
            if(parts.Has("xl/sharedStrings.xml"))
                using(var r=parts.Open("xl/sharedStrings.xml")) {
                    var text=new StringBuilder();
                    while(Next(r)) {
                        if(r.NodeType==XmlNodeType.Element && r.LocalName=="si") {
                            if(!Active()) return;
                            text.Clear();
                            if(r.IsEmptyElement) shared.Add("");
                        } else if(r.NodeType==XmlNodeType.Element && r.LocalName=="t" && !r.IsEmptyElement) text.Append(r.ReadString());
                        else if(r.NodeType==XmlNodeType.EndElement && r.LocalName=="si") shared.Add(text.ToString());
                    }
                }
            var formats=new List<bool>();
            if(parts.Has("xl/styles.xml")) {
                var styles=parts.Load("xl/styles.xml");
                var codes=new Dictionary<string,string>();
                foreach(var f in Nodes(styles,"numFmt")) codes[f.GetAttribute("numFmtId")]=f.GetAttribute("formatCode");
                foreach(var list in Nodes(styles,"cellXfs")) foreach(var xf in Nodes(list,"xf")) {
                    var key=xf.GetAttribute("numFmtId");
                    string code; int id;
                    codes.TryGetValue(key,out code);
                    Int32.TryParse(key,out id);
                    formats.Add(DateFormat(id,code));
                }
            }
            foreach(var sheet in Nodes(book,"sheet")) {
                if(!new[]{"","visible"}.Contains(sheet.GetAttribute("state"))) continue;
                string target=targets[Link(sheet)];
                if(target.Contains("/chartsheets/")) continue;
                using(var r=parts.Open(target)) {
                    var cells=new List<string>();
                    var value=new StringBuilder();
                    var position="sheet "+sheet.GetAttribute("name");
                    string type="";
                    int style=0;
                    while(Next(r)) {
                        if(r.NodeType==XmlNodeType.Element) {
                            if(r.LocalName=="row") cells.Clear();
                            if(r.LocalName=="c") {
                                type=r.GetAttribute("t")??"";
                                Int32.TryParse(r.GetAttribute("s"),out style);
                                value.Clear();
                            }
                            if((r.LocalName=="t" || r.LocalName=="v") && !r.IsEmptyElement) value.Append(r.ReadString());
                        } else if(r.NodeType==XmlNodeType.EndElement) {
                            if(r.LocalName=="c") {
                                string text=value.ToString();
                                if(type=="s") text=shared[Int32.Parse(text)];
                                else if(type=="b") text=text=="1"?"TRUE":"FALSE";
                                else if((type==""||type=="n") && style>=0 && style<formats.Count && formats[style]) text=DateValue(text,mac);
                                cells.Add(text);
                            } else if(r.LocalName=="row") {
                                if(!Active()) return;
                                emit(String.Join(" ",cells),position);
                            }
                        }
                    }
                }
            }
        }
    """#
}
