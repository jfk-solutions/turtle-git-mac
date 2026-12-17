// SPDX-License-Identifier: MIT
// Independent Windows GDI+ interpolation and device-pixel phase observations.
#define GDIPVER 0x0110
#define NOMINMAX
#include <windows.h>
#include <gdiplus.h>
#include <filesystem>
#include <fstream>
#include <iostream>
#include <vector>
#include <string>
#include <stdexcept>
#include <iomanip>
using namespace Gdiplus;
namespace fs=std::filesystem;
constexpr int W=32,H=24;
using Bytes=std::vector<BYTE>;
static void ok(Status s,const char* what){if(s!=Ok)throw std::runtime_error(std::string(what)+" status="+std::to_string(s));}
static void write(const fs::path& p,const Bytes& b){std::ofstream f(p,std::ios::binary);f.write((const char*)b.data(),b.size());if(!f)throw std::runtime_error("write");}
static Bytes pixels(Bitmap& b){Bytes out;for(int y=0;y<H;y++)for(int x=0;x<W;x++){Color c;ok(b.GetPixel(x,y,&c),"GetPixel");out.insert(out.end(),{c.GetR(),c.GetG(),c.GetB(),c.GetA()});}return out;}
static Bytes replay(const fs::path& path,bool picture){
 Bitmap canvas(W,H,PixelFormat32bppARGB);ok(canvas.SetResolution(96,96),"replay DPI");
 {Graphics g(&canvas);ok(g.Clear(Color(0,0,0,0)),"replay Clear");ok(g.SetPageUnit(UnitPixel),"replay UnitPixel");ok(g.SetCompositingMode(CompositingModeSourceCopy),"replay SourceCopy");
  if(picture){Bitmap image(path.c_str(),FALSE);GUID format{};ok(image.GetRawFormat(&format),"Picture raw format");ok(image.GetLastStatus(),"Picture load after format");ok(g.SetInterpolationMode(InterpolationModeDefault),"Picture interpolation");ok(g.SetPixelOffsetMode(PixelOffsetModeHalf),"Picture offset");ImageAttributes attrs;ok(attrs.SetWrapMode(WrapModeTileFlipXY),"Picture wrap");ok(g.DrawImage(&image,Rect(0,0,W,H),0,0,W,H,UnitPixel,&attrs),"Picture draw");}
  else {Metafile image(path.c_str());ok(image.GetLastStatus(),"Metafile load");ok(g.DrawImage(&image,Rect(0,0,W,H),0,0,W,H,UnitPixel),"natural draw");}
 }return pixels(canvas);
}
static WORD u16(const Bytes& b,size_t p){if(p+2>b.size())throw std::runtime_error("wire bounds");return b[p]|WORD(b[p+1])<<8;}
static DWORD u32(const Bytes& b,size_t p){return u16(b,p)|DWORD(u16(b,p+2))<<16;}
static void records(const fs::path& file,const fs::path& output){
 std::ifstream input(file,std::ios::binary);Bytes b((std::istreambuf_iterator<char>(input)),{});std::ofstream o(output);o<<"[";bool first=true;
 for(size_t p=0;p+8<=b.size();){DWORD type=u32(b,p),size=u32(b,p+4);if(size<8||size>b.size()-p)throw std::runtime_error("EMF size");
  if(type==70&&size>=16&&u32(b,p+12)==0x2b464d45){size_t n=u32(b,p+8);if(n>size-12)throw std::runtime_error("comment size");for(size_t q=p+16;q+12<=p+12+n;){DWORD count=u32(b,q+4),data=u32(b,q+8);if(count<12||count>p+12+n-q||data>count-12)throw std::runtime_error("plus size");if(!first)o<<",";first=false;o<<"{\"type\":"<<u16(b,q)<<",\"flags\":"<<u16(b,q+2)<<",\"size\":"<<count<<",\"dataSize\":"<<data<<",\"bodyHex\":\"";for(size_t k=q+12;k<q+12+data;k++)o<<std::hex<<std::setw(2)<<std::setfill('0')<<unsigned(b[k]);o<<std::dec<<"\"}";q+=count;}}
  p+=size;
 }o<<"]";
}

struct Case {int mode,pixel;bool alpha;std::string scene,name,atlas;};
static void scene(Graphics& g,const Case& c,std::ostream* state){
 ok(g.Clear(c.scene=="over"?Color(123,31,73,119):Color(0,0,0,0)),"Clear");
 ok(g.SetPageUnit(UnitPixel),"unit");ok(g.SetCompositingMode(c.scene=="over"?CompositingModeSourceOver:CompositingModeSourceCopy),"composition");
 ok(g.SetPixelOffsetMode((PixelOffsetMode)c.pixel),"pixel");ok(g.SetInterpolationMode((InterpolationMode)c.mode),"interpolation");
 if(c.scene=="state"){auto saved=g.Save();ok(g.SetInterpolationMode(InterpolationModeNearestNeighbor),"temporary nearest");ok(g.TranslateTransform(9,3),"temporary transform");ok(g.Restore(saved),"restore");}
 const int n=c.atlas=="opaque"||c.atlas=="alpha"?8:16;Bitmap atlas(n,n,PixelFormat32bppARGB);ok(atlas.SetResolution(96,96),"source DPI");
 if(state)*state<<"{\"interpolation\":"<<int(g.GetInterpolationMode())<<",\"pixelOffset\":"<<int(g.GetPixelOffsetMode())<<",\"sourceRGBA\":[";
 for(int y=0;y<n;y++)for(int x=0;x<n;x++){
  BYTE a=c.alpha?BYTE((x*53+y*97+7)&255):255;Color value(a,BYTE((x*71+y*29+37)&255),BYTE((x*19+y*83+91)&255),BYTE((x*127+y*11+143)&255));
  if(c.atlas=="impulse")value=Color(255,x==8&&y==8?255:0,x==8?255:0,y==8?255:0);
  if(c.atlas=="step")value=Color(255,x>=8?255:0,y>=8?255:0,x+y>=16?255:0);
  if(c.atlas=="constant")value=Color(255,67,139,211);
  ok(atlas.SetPixel(x,y,value),"source pixel");Color actual;ok(atlas.GetPixel(x,y,&actual),"source readback");
  if(state){if(x||y)*state<<",";*state<<"["<<int(actual.GetR())<<","<<int(actual.GetG())<<","<<int(actual.GetB())<<","<<int(actual.GetA())<<"]";}
 }
 if(state)*state<<"]}";
 float dx=4,dy=4,dw=16,dh=16,sx=0,sy=0,sw=float(n),sh=float(n);
 if(c.scene=="minify"||c.scene=="minify-affine"||c.scene=="effect-minify"){dw=3.25f;dh=2.75f;dx=5.25f;dy=6.5f;}
 if(c.scene.rfind("cal-",0)==0){dx=3;dy=2;dw=24;dh=20;if(c.scene=="cal-quarter"){dx+=.25f;dy+=.25f;}if(c.scene=="cal-half"){dx+=.5f;dy+=.5f;}if(c.scene=="cal-shrink"){dw=4;dh=4;}}
 if(c.scene=="offset"){dx+=.25f;dy+=.75f;}
 if(c.scene=="affine"||c.scene=="minify-affine"){Matrix m(1,.125f,.25f,1,-1,.5f);ok(g.SetTransform(&m),"affine");}
 if(c.scene=="crop"){sx=1.25f;sy=.75f;sw=5.5f;sh=6.25f;}
 ImageAttributes attrs;ImageAttributes* attributes=nullptr;
 if(c.scene=="wrap"||c.scene=="clamp"){sx=-1.25f;sy=-.75f;sw=10.5f;sh=9.5f;ok(attrs.SetWrapMode(c.scene=="wrap"?WrapModeTileFlipXY:WrapModeClamp,Color(137,11,89,203),TRUE),"wrap");attributes=&attrs;}
 if(c.scene=="effect"||c.scene=="effect-minify"){
  ColorMatrix matrix={};matrix.m[0][2]=1;matrix.m[1][0]=.5f;matrix.m[2][1]=1;matrix.m[3][3]=.75f;matrix.m[4][0]=.125f;matrix.m[4][4]=1;
  ColorMatrixEffect effect;ok(effect.SetParameters(&matrix),"effect parameters");RectF source(sx,sy,sw,sh);Matrix placement(dw/sw,0,0,dh/sh,dx-sx*dw/sw,dy-sy*dh/sh);
  ok(g.DrawImage(&atlas,&source,&placement,&effect,attributes,UnitPixel),"effect DrawImage");
 }else ok(g.DrawImage(&atlas,RectF(dx,dy,dw,dh),sx,sy,sw,sh,UnitPixel,attributes),"DrawImage");
}
static Bytes load(const fs::path& p){std::ifstream f(p,std::ios::binary);return Bytes((std::istreambuf_iterator<char>(f)),{});}
static int patch(Bytes& b,int mode){int changed=0;for(size_t p=0;p+8<=b.size();){auto size=u32(b,p+4);if(size<8||size>b.size()-p)throw std::runtime_error("patch EMF bounds");if(u32(b,p)==70&&size>=16&&u32(b,p+12)==0x2b464d45){size_t end=p+12+u32(b,p+8);if(end>p+size)throw std::runtime_error("patch comment");for(size_t q=p+16;q+12<=end;){auto n=u32(b,q+4);if(n<12||n>end-q)throw std::runtime_error("patch plus bounds");if(u16(b,q)==0x4021&&(u16(b,q+2)&255)==7){b[q+2]=BYTE(mode);changed++;}q+=n;}}p+=size;}if(changed!=1)throw std::runtime_error("expected one raw7 property");return changed;}
static Bytes originalReplay(const fs::path& path,bool picture,int width,int height){
 Bitmap canvas(width,height,PixelFormat32bppARGB);ok(canvas.SetResolution(96,96),"original DPI");{
 Graphics g(&canvas);ok(g.Clear(Color(0,0,0,0)),"original clear");ok(g.SetPageUnit(UnitPixel),"original unit");ok(g.SetCompositingMode(CompositingModeSourceCopy),"original composition");
 if(picture){Bitmap image(path.c_str(),FALSE);GUID format{};ok(image.GetRawFormat(&format),"original Picture format");ok(image.GetLastStatus(),"original Picture load");ok(g.SetInterpolationMode(InterpolationModeDefault),"original Picture interpolation");ok(g.SetPixelOffsetMode(PixelOffsetModeHalf),"original Picture offset");ImageAttributes attributes;ok(attributes.SetWrapMode(WrapModeTileFlipXY),"original wrap");ok(g.DrawImage(&image,Rect(0,0,width,height),0,0,width,height,UnitPixel,&attributes),"original Picture draw");}
 else{Metafile image(path.c_str());ok(image.GetLastStatus(),"original load");ok(g.DrawImage(&image,Rect(0,0,width,height),0,0,width,height,UnitPixel),"original natural draw");}}
 Bytes b;for(int y=0;y<height;y++)for(int x=0;x<width;x++){Color c;ok(canvas.GetPixel(x,y,&c),"original pixel");b.insert(b.end(),{c.GetR(),c.GetG(),c.GetB(),c.GetA()});}return b;}
int wmain(int argc,wchar_t**argv){try{
 if(argc!=3)throw std::runtime_error("output required");GdiplusStartupInput startup;startup.GdiplusVersion=2;ULONG_PTR token=0;ok(GdiplusStartup(&token,&startup,nullptr),"startup");{
 fs::path out(argv[1]);fs::create_directories(out);std::ofstream report(out/"observations.json");report<<"{\"schema\":1,\"width\":32,\"height\":24,\"dpi\":96,\"nativeRoles\":{\"compare\":\"alpha-p0-integer-api6\",\"replacement\":\"alpha-p4-affine-api7\",\"conflictBase\":\"original-mode2\",\"conflictTheirs\":\"alpha-p0-effect-api7\",\"conflictMine\":\"alpha-p4-state-api6\"},\"cases\":[";bool first=true;int count=0;
 for(const char* atlasName:{"opaque","alpha","impulse","step","constant"})for(int pixel:{0,4})for(const char* sceneName:{"integer","offset","affine","crop","minify","minify-affine","wrap","clamp","over","state","effect","effect-minify","cal-enlarge","cal-quarter","cal-half","cal-shrink"}){
  bool alpha=std::string(atlasName)=="alpha",calibration=std::string(atlasName)!="opaque"&&!alpha;
  if(calibration!=(std::string(sceneName).rfind("cal-",0)==0)||(calibration&&pixel==4))continue;
  std::string stem=std::string(atlasName)+"-p"+std::to_string(pixel)+"-"+sceneName;
  for(int mode:{2,4,6,7}){
   Case c{mode,pixel,alpha,sceneName,stem+"-api"+std::to_string(mode),atlasName};if(!first)report<<",";first=false;
   report<<"{\"name\":\""<<c.name<<"\",\"kind\":\"api\",\"mode\":"<<mode<<",\"pixel\":"<<pixel<<",\"alpha\":"<<(alpha?"true":"false")<<",\"scene\":\""<<sceneName<<"\",\"directState\":";
   Bitmap direct(W,H,PixelFormat32bppARGB);ok(direct.SetResolution(96,96),"direct DPI");{Graphics g(&direct);scene(g,c,&report);}write(out/(c.name+"-direct.rgba"),pixels(direct));
   auto emf=out/(c.name+".emf");Bitmap device(W,H,PixelFormat32bppARGB);ok(device.SetResolution(96,96),"device DPI");{Graphics reference(&device);HDC hdc=reference.GetHDC();{Metafile recording(emf.c_str(),hdc,RectF(0,0,W,H),MetafileFrameUnitPixel,EmfTypeEmfPlusOnly,L"Independent high quality interpolation");ok(recording.GetLastStatus(),"record");{Graphics g(&recording);report<<",\"recordedState\":";scene(g,c,&report);}}ok(reference.ReleaseHDC(hdc),"release HDC");}
   records(emf,out/(c.name+"-records.json"));write(out/(c.name+"-natural.rgba"),replay(emf,false));write(out/(c.name+"-picture.rgba"),replay(emf,true));report<<"}";count++;
  }
  auto seed=load(out/(stem+"-api7.emf"));for(int mode:{2,4,6,7}){
   auto b=seed;int properties=patch(b,mode),diff=0;for(size_t i=0;i<b.size();i++)if(b[i]!=seed[i])diff++;
   std::string name=stem+"-raw"+std::to_string(mode);auto emf=out/(name+".emf");write(emf,b);records(emf,out/(name+"-records.json"));write(out/(name+"-natural.rgba"),replay(emf,false));write(out/(name+"-picture.rgba"),replay(emf,true));
   report<<",{\"name\":\""<<name<<"\",\"kind\":\"raw\",\"mode\":"<<mode<<",\"source\":\""<<stem<<"-api7\",\"propertyCount\":"<<properties<<",\"changedBytes\":"<<diff<<"}";count++;
  }report.flush();
 }
 for(int mode:{2,4,6,7}){std::string name="original-mode"+std::to_string(mode);auto input=fs::path(argv[2])/("refused-mode-"+std::to_string(mode)+".emf"),emf=out/(name+".emf");write(emf,load(input));records(emf,out/(name+"-records.json"));write(out/(name+"-natural.rgba"),originalReplay(emf,false,97,65));write(out/(name+"-picture.rgba"),originalReplay(emf,true,97,65));report<<",{\"name\":\""<<name<<"\",\"kind\":\"original-copy\",\"mode\":"<<mode<<",\"originalFixture\":\"Tests/TurtleGitCoreTests/Fixtures/Metafile/Interpolation/refused-mode-"<<mode<<".emf\",\"width\":97,\"height\":65}";count++;}
 report<<"],\"completedCaseCount\":"<<count<<"}";std::cout<<"Captured "<<count<<" API/raw cases\n";}
 GdiplusShutdown(token);return 0;
 }catch(const std::exception&e){std::cerr<<e.what()<<"\n";return 1;}}
