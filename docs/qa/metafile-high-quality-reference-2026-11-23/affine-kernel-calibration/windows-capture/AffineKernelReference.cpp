// SPDX-License-Identifier: MIT
// Independent additive native GDI+ basis capture; no old cohort is rerendered.
#define wmain OriginalHighQualityMain
#include "HighQualityReference.cpp"
#undef wmain
constexpr int CW=64,CH=64;
struct Calibration {const char* atlas;const char* geometry;int mode,pixel;std::string name;};
static Bytes pixels64(Bitmap& bitmap){Bytes output;for(int y=0;y<CH;y++)for(int x=0;x<CW;x++){Color value;ok(bitmap.GetPixel(x,y,&value),"calibration readback");output.insert(output.end(),{value.GetR(),value.GetG(),value.GetB(),value.GetA()});}return output;}
struct Replay64 {Bytes rgba;UINT width,height;};
static Replay64 replay64(const fs::path& file,bool picture){
 Bitmap canvas(CW,CH,PixelFormat32bppARGB);ok(canvas.GetLastStatus(),"replay canvas");ok(canvas.SetResolution(96,96),"replay DPI");UINT width=0,height=0;
 {Graphics graphics(&canvas);ok(graphics.Clear(Color(0,0,0,0)),"replay Clear");ok(graphics.SetPageUnit(UnitPixel),"replay unit");ok(graphics.SetCompositingMode(CompositingModeSourceCopy),"replay SourceCopy");
  if(picture){Bitmap image(file.c_str(),FALSE);GUID format{};ok(image.GetRawFormat(&format),"Picture format");ok(image.GetLastStatus(),"Picture load");width=image.GetWidth();height=image.GetHeight();ok(graphics.SetInterpolationMode(InterpolationModeDefault),"Picture mode");ok(graphics.SetPixelOffsetMode(PixelOffsetModeHalf),"Picture offset");ImageAttributes attributes;ok(attributes.SetWrapMode(WrapModeTileFlipXY),"Picture wrap");ok(graphics.DrawImage(&image,Rect(0,0,CW,CH),0,0,CW,CH,UnitPixel,&attributes),"Picture draw");}
  else{Metafile image(file.c_str());ok(image.GetLastStatus(),"Metafile load");width=image.GetWidth();height=image.GetHeight();ok(graphics.DrawImage(&image,Rect(0,0,CW,CH),0,0,CW,CH,UnitPixel),"natural draw");}}
 return {pixels64(canvas),width,height};
}
static void calibrationScene(Graphics& graphics,const Calibration& test,std::ostream* metadata){
 ok(graphics.Clear(Color(0,0,0,0)),"scene Clear");ok(graphics.SetPageUnit(UnitPixel),"scene unit");ok(graphics.SetPageScale(1),"scene scale");ok(graphics.SetCompositingMode(CompositingModeSourceCopy),"scene SourceCopy");
 ok(graphics.SetPixelOffsetMode((PixelOffsetMode)test.pixel),"scene offset");ok(graphics.SetInterpolationMode((InterpolationMode)test.mode),"scene interpolation");
 bool affine=std::string(test.geometry)!="axis-integer";bool minify=std::string(test.geometry)=="minify-affine";
 float dx=minify?5.25f:4,dy=minify?6.5f:4,dw=minify?6.5f:32,dh=minify?5.5f:32;
 if(affine){Matrix world(1,.125f,.25f,1,-1,.5f);ok(graphics.SetTransform(&world),"scene world");}
 Bitmap image(16,16,PixelFormat32bppARGB);ok(image.GetLastStatus(),"source bitmap");ok(image.SetResolution(96,96),"source DPI");
 if(metadata)*metadata<<"{\"interpolation\":"<<int(graphics.GetInterpolationMode())<<",\"pixelOffset\":"<<int(graphics.GetPixelOffsetMode())<<",\"sourceDimensions\":[16,16],\"destination\":["<<dx<<","<<dy<<","<<dw<<","<<dh<<"],\"sourceRGBA\":[";
 for(int y=0;y<16;y++)for(int x=0;x<16;x++){
  Color value(255,67,139,211);std::string atlas=test.atlas;
  if(atlas=="impulse")value=Color(255,x==8&&y==8?255:0,x==8?255:0,y==8?255:0);
  else if(atlas=="step")value=Color(255,x>=8?255:0,y>=8?255:0,x+y>=16?255:0);
  ok(image.SetPixel(x,y,value),"source write");Color readback;ok(image.GetPixel(x,y,&readback),"source read");
  if(metadata){if(x||y)*metadata<<",";*metadata<<"["<<int(readback.GetR())<<","<<int(readback.GetG())<<","<<int(readback.GetB())<<","<<int(readback.GetA())<<"]";}
 }
 if(metadata)*metadata<<"]}";
 ok(graphics.DrawImage(&image,RectF(dx,dy,dw,dh),0,0,16,16,UnitPixel),"scene DrawImage");
}
static void captureCase(const fs::path& output,const char* atlas,const char* geometry,int pixel,std::ofstream& report,bool& first,int& count){
 std::string stem=std::string(atlas)+"-p"+std::to_string(pixel)+"-"+geometry;
 for(int mode:{6,7}){
  Calibration test{atlas,geometry,mode,pixel,stem+"-api"+std::to_string(mode)};if(!first)report<<",";first=false;
  report<<"{\"name\":\""<<test.name<<"\",\"kind\":\"api\",\"mode\":"<<mode<<",\"pixel\":"<<pixel<<",\"atlas\":\""<<atlas<<"\",\"geometry\":\""<<geometry<<"\",\"directState\":";
  Bitmap direct(CW,CH,PixelFormat32bppARGB);ok(direct.SetResolution(96,96),"direct DPI");{Graphics graphics(&direct);calibrationScene(graphics,test,&report);}write(output/(test.name+"-direct.rgba"),pixels64(direct));
  auto file=output/(test.name+".emf");Bitmap device(CW,CH,PixelFormat32bppARGB);ok(device.SetResolution(96,96),"device DPI");
  {Graphics reference(&device);HDC hdc=reference.GetHDC();{Metafile recording(file.c_str(),hdc,RectF(0,0,CW,CH),MetafileFrameUnitPixel,EmfTypeEmfPlusOnly,L"Independent affine high-quality calibration");ok(recording.GetLastStatus(),"recording");{Graphics graphics(&recording);report<<",\"recordedState\":";calibrationScene(graphics,test,&report);}}reference.ReleaseHDC(hdc);}
  records(file,output/(test.name+"-records.json"));auto natural=replay64(file,false),picture=replay64(file,true);write(output/(test.name+"-natural.rgba"),natural.rgba);write(output/(test.name+"-picture.rgba"),picture.rgba);
  report<<",\"naturalImageDimensions\":["<<natural.width<<","<<natural.height<<"],\"pictureImageDimensions\":["<<picture.width<<","<<picture.height<<"]}";count++;
 }
 auto seed=load(output/(stem+"-api7.emf"));
 for(int mode:{4,2}){
  auto bytes=seed;int propertyCount=patch(bytes,mode),changes=0;for(size_t i=0;i<bytes.size();i++)changes+=bytes[i]!=seed[i];if(changes!=1)throw std::runtime_error("exact raw property mutation");
  auto name=stem+"-raw"+std::to_string(mode);auto file=output/(name+".emf");write(file,bytes);records(file,output/(name+"-records.json"));auto natural=replay64(file,false),picture=replay64(file,true);write(output/(name+"-natural.rgba"),natural.rgba);write(output/(name+"-picture.rgba"),picture.rgba);
  report<<",{\"name\":\""<<name<<"\",\"kind\":\"raw\",\"mode\":"<<mode<<",\"source\":\""<<stem<<"-api7\",\"propertyCount\":"<<propertyCount<<",\"changedBytes\":"<<changes<<",\"naturalImageDimensions\":["<<natural.width<<","<<natural.height<<"],\"pictureImageDimensions\":["<<picture.width<<","<<picture.height<<"]}";count++;
 }
 report.flush();if(!report)throw std::runtime_error("capture report write");
}
int wmain(int argc,wchar_t**argv){ULONG_PTR token=0;int result=0;try{
 if(argc!=2)throw std::runtime_error("one output directory required");GdiplusStartupInput startup;startup.GdiplusVersion=2;ok(GdiplusStartup(&token,&startup,nullptr),"startup");{
 fs::path output(argv[1]);fs::create_directories(output);std::ofstream report(output/"affine-calibration-observations.json");report<<"{\"schema\":1,\"width\":64,\"height\":64,\"dpi\":96,\"sourceDimensions\":[16,16],\"impulseSource\":[8,8],\"requestedCaseCount\":64,\"cases\":[";bool first=true;int count=0;
 for(const char* atlas:{"impulse","step","constant"})for(const char* geometry:{"affine","minify-affine"})for(int pixel:{0,4})captureCase(output,atlas,geometry,pixel,report,first,count);
 for(const char* atlas:{"impulse","constant"})for(int pixel:{0,4})captureCase(output,atlas,"axis-integer",pixel,report,first,count);
 report<<"],\"completedCaseCount\":"<<count<<"}";report.close();if(!report||count!=64)throw std::runtime_error("incomplete cohort");std::cout<<"Captured64 additive affine-kernel and axis-edge controls; original captures untouched\n";}
 }catch(const std::exception& error){std::cerr<<error.what()<<"\n";result=1;}if(token)GdiplusShutdown(token);return result;}
