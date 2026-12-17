// SPDX-License-Identifier: MIT
// Independent original-input status witness. Existing480 pixels never re-rendered.
#define wmain OriginalHighQualityMain
#include "HighQualityReference.cpp"
#undef wmain
static int patchOriginal(Bytes& b){int changed=0;for(size_t p=0;p+8<=b.size();){auto n=u32(b,p+4);if(n<8||n>b.size()-p)throw std::runtime_error("EMF original bounds");if(u32(b,p)==70&&n>=16&&u32(b,p+12)==0x2b464d45){size_t end=p+12+u32(b,p+8);if(end>p+n)throw std::runtime_error("EMF original comment");for(size_t q=p+16;q+12<=end;){auto size=u32(b,q+4);if(size<12||size>end-q)throw std::runtime_error("EMF+ original bounds");if(u16(b,q)==0x4021){b[q+2]=0;changed++;}q+=size;}}p+=n;}if(changed!=1)throw std::runtime_error("Expected one original interpolation property");return changed;}
int wmain(int argc,wchar_t**argv){try{if(argc!=3)throw std::runtime_error("output and original-inputs required");GdiplusStartupInput input;input.GdiplusVersion=2;ULONG_PTR token=0;ok(GdiplusStartup(&token,&input,nullptr),"startup");{
 fs::path out(argv[1]),inputs(argv[2]);fs::create_directories(out);std::ofstream report(out/"original-observations.json");report<<"{\"schema\":1,\"width\":97,\"height\":65,\"cases\":[";bool first=true;int count=0;
 for(int mode:{2,4,6,7})for(bool control:{false,true}){
  std::string name="original-mode"+std::to_string(mode)+(control?"-control0":"");auto original=load(inputs/("refused-mode-"+std::to_string(mode)+".emf"));auto b=original;int properties=control?patchOriginal(b):0,diff=0;std::vector<size_t> offsets;for(size_t i=0;i<b.size();i++)if(b[i]!=original[i]){diff++;offsets.push_back(i);}
  auto emf=out/(name+".emf");write(emf,b);records(emf,out/(name+"-records.json"));if(!first)report<<",";first=false;
  report<<"{\"name\":\""<<name<<"\",\"kind\":\""<<(control?"original-mode0-control":"original-copy")<<"\",\"mode\":"<<(control?0:mode)<<",\"sourceMode\":"<<mode<<",\"width\":97,\"height\":65,\"originalFixture\":\"Tests/TurtleGitCoreTests/Fixtures/Metafile/Interpolation/refused-mode-"<<mode<<".emf\",\"propertyCount\":"<<properties<<",\"changedBytes\":"<<diff<<",\"changedOffsets\":[";for(size_t i=0;i<offsets.size();i++){if(i)report<<",";report<<offsets[i];}report<<"],\"consumers\":{";
  for(bool picture:{false,true}){if(picture)report<<",";report<<"\""<<(picture?"picture":"natural")<<"\":{";try{auto bytes=originalReplay(emf,picture,97,65);auto filename=name+(picture?"-picture.rgba":"-natural.rgba");write(out/filename,bytes);report<<"\"status\":\"success\",\"rgba\":\""<<filename<<"\"";}catch(const std::exception&e){report<<"\"status\":\"failure\",\"diagnostic\":\""<<e.what()<<"\"";}report<<"}";}report<<"}}";report.flush();count++;
 }report<<"],\"completedCaseCount\":"<<count<<"}";std::cout<<"Observed "<<count<<" original/mode0-control input statuses; existing480 not redrawn\n";
 }GdiplusShutdown(token);return 0;}catch(const std::exception&e){std::cerr<<e.what()<<"\n";return 1;}}
