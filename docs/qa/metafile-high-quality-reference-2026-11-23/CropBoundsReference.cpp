// SPDX-License-Identifier: MIT
// Additive native Windows witness. Does not rerender the original480 cases.
#define wmain OriginalHighQualityMain
#include "HighQualityReference.cpp"
#undef wmain

struct CropCase {const char* name;float sx,sy,sw,sh;bool transpose;};
static const CropCase crops[]={{"low-y",1.25f,.25f,5.5f,4.25f,false},
 {"high-y",1.25f,2.25f,5.5f,4.25f,false},
 {"transpose-low-y",.25f,1.25f,4.25f,5.5f,true}};

static void cropScene(Graphics& graphics,const CropCase& crop,int pixel,bool alpha,std::ostream* state){
 ok(graphics.Clear(Color(0,0,0,0)),"crop Clear");
 ok(graphics.SetPageUnit(UnitPixel),"crop page unit");
 ok(graphics.SetPageScale(1),"crop page scale");
 ok(graphics.SetCompositingMode(CompositingModeSourceCopy),"crop composition");
 ok(graphics.SetPixelOffsetMode((PixelOffsetMode)pixel),"crop pixel offset");
 ok(graphics.SetInterpolationMode(InterpolationModeHighQualityBicubic),"crop interpolation");
 Bitmap source(8,8,PixelFormat32bppARGB);ok(source.GetLastStatus(),"crop source");
 ok(source.SetResolution(96,96),"crop source DPI");
 if(state)*state<<"{\"interpolation\":"<<int(graphics.GetInterpolationMode())<<",\"pixelOffset\":"<<int(graphics.GetPixelOffsetMode())<<",\"sourceRGBA\":[";
 for(int y=0;y<8;y++)for(int x=0;x<8;x++){
  int u=crop.transpose?y:x,v=crop.transpose?x:y;
  Color value(alpha?BYTE((u*53+v*97+7)&255):255,BYTE((u*71+v*29+37)&255),BYTE((u*19+v*83+91)&255),BYTE((u*127+v*11+143)&255));
  ok(source.SetPixel(x,y,value),"crop source pixel");Color actual;ok(source.GetPixel(x,y,&actual),"crop source readback");
  if(state){if(x||y)*state<<",";*state<<"["<<int(actual.GetR())<<","<<int(actual.GetG())<<","<<int(actual.GetB())<<","<<int(actual.GetA())<<"]";}
 }
 if(state)*state<<"]}";
 ok(graphics.DrawImage(&source,RectF(4,4,16,16),crop.sx,crop.sy,crop.sw,crop.sh,UnitPixel),"crop DrawImage");
}

int wmain(int argc,wchar_t**argv){
 ULONG_PTR token=0;int result=0;
 try{
  if(argc!=2)throw std::runtime_error("one output directory required");
  GdiplusStartupInput startup;startup.GdiplusVersion=2;ok(GdiplusStartup(&token,&startup,nullptr),"crop startup");
  {fs::path out(argv[1]);fs::create_directories(out);
   std::ofstream report(out/"crop-observations.json");report<<"{\"schema\":1,\"width\":32,\"height\":24,\"dpi\":96,\"requestedCaseCount\":36,\"cases\":[";
   bool first=true;int count=0;
   for(const auto& crop:crops)for(int pixel:{0,4})for(bool alpha:{false,true}){
    std::string stem=std::string(alpha?"alpha":"opaque")+"-p"+std::to_string(pixel)+"-"+crop.name,name=stem+"-api7";
    if(!first)report<<",";first=false;
    report<<"{\"name\":\""<<name<<"\",\"kind\":\"api\",\"mode\":7,\"pixel\":"<<pixel<<",\"alpha\":"<<(alpha?"true":"false")<<",\"scene\":\""<<crop.name<<"\",\"sourceRect\":["<<crop.sx<<","<<crop.sy<<","<<crop.sw<<","<<crop.sh<<"],\"transposeSource\":"<<(crop.transpose?"true":"false")<<",\"directState\":";
    Bitmap direct(W,H,PixelFormat32bppARGB);ok(direct.SetResolution(96,96),"crop direct DPI");
    {Graphics graphics(&direct);cropScene(graphics,crop,pixel,alpha,&report);}write(out/(name+"-direct.rgba"),pixels(direct));
    auto emf=out/(name+".emf");Bitmap device(W,H,PixelFormat32bppARGB);ok(device.SetResolution(96,96),"crop device DPI");
    {Graphics reference(&device);HDC hdc=reference.GetHDC();{
      Metafile recording(emf.c_str(),hdc,RectF(0,0,W,H),MetafileFrameUnitPixel,EmfTypeEmfPlusOnly,L"Independent high-quality source bounds");ok(recording.GetLastStatus(),"crop recording");
      {Graphics graphics(&recording);report<<",\"recordedState\":";cropScene(graphics,crop,pixel,alpha,&report);}
     }reference.ReleaseHDC(hdc);}
    records(emf,out/(name+"-records.json"));write(out/(name+"-natural.rgba"),replay(emf,false));write(out/(name+"-picture.rgba"),replay(emf,true));report<<"}";count++;
    const auto seed=load(emf);
    for(int mode:{2,7}){
     auto bytes=seed;int properties=patch(bytes,mode),different=0;
     for(size_t i=0;i<bytes.size();i++)if(bytes[i]!=seed[i])different++;
     if(different!=(mode==7?0:1))throw std::runtime_error("crop exact single property change");
     auto rawName=stem+"-raw"+std::to_string(mode);auto raw=out/(rawName+".emf");
     write(raw,bytes);records(raw,out/(rawName+"-records.json"));
     write(out/(rawName+"-natural.rgba"),replay(raw,false));write(out/(rawName+"-picture.rgba"),replay(raw,true));
     report<<",{\"name\":\""<<rawName<<"\",\"kind\":\"raw\",\"mode\":"<<mode<<",\"source\":\""<<name<<"\",\"propertyCount\":"<<properties<<",\"changedBytes\":"<<different<<"}";count++;
    }
    report.flush();if(!report)throw std::runtime_error("crop report write");
   }
   report<<"],\"completedCaseCount\":"<<count<<"}";report.close();
   if(!report||count!=36)throw std::runtime_error("crop incomplete output");
   std::cout<<"Captured exactly36 additive crop-bound API/raw observations; original480 not rerendered\n";
  }
 }catch(const std::exception& error){std::cerr<<error.what()<<"\n";result=1;}
 if(token)GdiplusShutdown(token);return result;
}
