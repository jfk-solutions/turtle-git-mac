// SPDX-License-Identifier: GPL-2.0-or-later
import XCTest
import AppKit
import ImageIO
import CoreText
import Darwin
import CryptoKit
@testable import TurtleGitCore

final class MetafileImageTests: XCTestCase {
    private let fixtures = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("Fixtures/Metafile")
    private func data(_ name: String) throws -> Data { try Data(contentsOf: fixtures.appendingPathComponent(name)) }
    private func image(_ name: String) throws -> ComparisonImage { try XCTUnwrap(ComparisonImage(bytes: data(name)), "Could not render \(name)") }
    /// Natural EMF extents include GDI+'s final device pixel. Geometry oracles
    /// below retain their original top-left viewport; crop, never rescale it.
    private func interior(_ image:ComparisonImage,width:Int,height:Int,emf:Bool = true,name:String = "")throws->CGImage {
        let edge=emf ? 1:0
        XCTAssertEqual(image.pixels.width,width+edge,name)
        XCTAssertEqual(image.pixels.height,height+edge,name)
        return try XCTUnwrap(image.pixels.cropping(to:CGRect(x:0,y:0,width:width,height:height)),name)
    }
    /// Display-color oracle on an explicitly requested opaque white test surface.
    /// This matte belongs to the test, never to the decoded metafile pixels.
    private func displayRGBOnWhite(_ image: ComparisonImage, _ x: Int, _ y: Int) throws -> [CGFloat] {
        // NSBitmapImageRep.colorAt can return generic calibrated RGB despite an
        // sRGB CGImage profile; converting that NSColor changes pure magenta.
        // Normalize this explicitly matted display to a named sRGB byte buffer.
        let width = image.pixels.width, height = image.pixels.height
        XCTAssertTrue((0..<width).contains(x) && (0..<height).contains(y))
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        return try bytes.withUnsafeMutableBytes { storage in
            let space = try XCTUnwrap(CGColorSpace(name: CGColorSpace.sRGB))
            let context = try XCTUnwrap(CGContext(data: storage.baseAddress, width: width, height: height,
                bitsPerComponent: 8, bytesPerRow: width * 4, space: space,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue))
            context.setFillColor(CGColor(gray:1,alpha:1));context.fill(CGRect(x:0,y:0,width:width,height:height))
            context.draw(image.pixels, in: CGRect(x: 0, y: 0, width: width, height: height))
            let components = storage.bindMemory(to: UInt8.self), offset = (y * width + x) * 4
            let alpha = CGFloat(components[offset + 3]) / 255
            return (0..<3).map { alpha > 0 ? CGFloat(components[offset + $0]) / (255 * alpha) : 0 }
        }
    }
    /// Actual premultiplied RGBA, with no test matte or source-scene substitution.
    private func rawDecodedPixels(_ image:ComparisonImage)throws->PenPixels {
        let width=image.pixels.width,height=image.pixels.height
        var bytes=[UInt8](repeating:0,count:width*height*4)
        try bytes.withUnsafeMutableBytes {storage in
            let context=try XCTUnwrap(CGContext(data:storage.baseAddress,width:width,height:height,bitsPerComponent:8,bytesPerRow:width*4,space:try XCTUnwrap(CGColorSpace(name:CGColorSpace.sRGB)),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue|CGBitmapInfo.byteOrder32Big.rawValue))
            context.interpolationQuality = .none
            context.draw(image.pixels,in:CGRect(x:0,y:0,width:width,height:height))
        }
        return .init(width:width,height:height,bytes:bytes)
    }
    /// generate.py::raw_scene records a real whole-canvas opaque white FillRects
    /// before its bitmap. Verify that wire paint, rather than infer a backdrop
    /// from a filename or ask the renderer to manufacture an initial matte.
    private func assertRecordedWhiteBackground(_ image:ComparisonImage,name:String,_ x:Int,_ y:Int,file:StaticString=#filePath,line:UInt=#line)throws {
        let words:[UInt32]=[0x8000400a,36,24,0xffffffff,1,Float(0).bitPattern,Float(0).bitPattern,Float(96).bitPattern,Float(64).bitPattern]
        // EMF+ FillRects is 12 header bytes +24 payload bytes =36 bytes.
        let paint=Data(words.flatMap{value in (0..<4).map{UInt8(truncatingIfNeeded:value >> ($0*8))}})
        XCTAssertNotNil(try data(name).range(of:paint),"Fixture must actually record its white background",file:file,line:line)
        XCTAssertEqual(try rawDecodedPixels(image).pixel(x,y),[255,255,255,255],"Transparent bitmap samples preserve the recorded white paint",file:file,line:line)
    }
    private struct EmbeddedPaint {
        let x:Int,y:Int,width:Int,height:Int,pixels:CGImage,rgba:[UInt8]
        var diagnostic:String{"embeddedPNG=\(pixels.width)x\(pixels.height),deviceFrame=\(x),\(y),\(width),\(height),profile=\(String(describing:pixels.colorSpace?.name))"}
        func sample(_ deviceX:Int,_ deviceY:Int)throws->[CGFloat]{
            guard pixels.width==width,pixels.height==height else{throw NSError(domain:"Nonintrinsic source raster: \(diagnostic)",code:1)}
            let px=deviceX-x,py=deviceY-y
            guard (0..<width).contains(px),(0..<height).contains(py) else{throw NSError(domain:"Sample outside \(diagnostic)",code:1)}
            let offset=(py*width+px)*4,alpha=CGFloat(rgba[offset+3])/255
            return (0..<3).map{alpha>0 ? CGFloat(rgba[offset+$0])/(255*alpha):0}+[alpha]
        }
    }
    /// The final Picture consumer may rasterize the complete scene. Its original
    /// paint remains in an unrendered, explicitly marked subtree so source-pixel
    /// oracles stay independent of that final compositing/sampling boundary.
    private func sourceScene(_ bytes:Data)throws->XMLElement {
        let text=String(decoding:bytes,as:UTF8.self)
        guard text.range(of:"<!DOCTYPE",options:.caseInsensitive)==nil,
              text.range(of:"<!ENTITY",options:.caseInsensitive)==nil else {
            throw NSError(domain:"Unexpected entity declaration in helper SVG",code:1)
        }
        let document=try XMLDocument(data:bytes,options:[.nodeLoadExternalEntitiesNever])
        let root=try XCTUnwrap(document.rootElement())
        XCTAssertEqual(root.localName,"svg")
        func descendants(_ element:XMLElement)->[XMLElement] {
            [element]+(element.children ?? []).compactMap{$0 as? XMLElement}.flatMap{descendants($0)}
        }
        let elements=descendants(root)
        let sources=elements.filter{$0.attribute(forName:"id")?.stringValue=="turtle-picture-source-scene"}
        let outputs=elements.filter{$0.attribute(forName:"id")?.stringValue=="turtle-picture-output"}
        if sources.isEmpty && outputs.isEmpty {return root}
        XCTAssertEqual(sources.count,1,"Picture output must retain exactly one original source scene")
        XCTAssertEqual(outputs.count,1,"Picture output must have exactly one final raster")
        let source=try XCTUnwrap(sources.first),output=try XCTUnwrap(outputs.first)
        XCTAssertEqual(source.localName,"g")
        XCTAssertEqual((source.parent as? XMLElement)?.localName,"defs","Source scene must remain unrendered")
        XCTAssertTrue(source.parent?.parent === root,"Source metadata must belong to the outer Picture document")
        let scenes=(source.children ?? []).compactMap{$0 as? XMLElement}
        XCTAssertEqual(scenes.count,1,"Source metadata must preserve one complete original SVG subtree")
        let scene=try XCTUnwrap(scenes.first)
        XCTAssertEqual(scene.localName,"svg")
        XCTAssertFalse(descendants(scene).contains{$0 === output},"Final raster must not replace original paint metadata")
        let visible=(root.children ?? []).compactMap{$0 as? XMLElement}.filter{$0.localName != "defs"}
        XCTAssertEqual(visible.count,1,"Original metadata must not add a second visible paint")
        XCTAssertTrue(visible.first === output)
        XCTAssertEqual(output.localName,"image")
        for coordinate in ["x","y"] {XCTAssertEqual(Double(try XCTUnwrap(output.attribute(forName:coordinate)?.stringValue)),0)}
        let width=try XCTUnwrap(Double(try XCTUnwrap(root.attribute(forName:"width")?.stringValue)))
        let height=try XCTUnwrap(Double(try XCTUnwrap(root.attribute(forName:"height")?.stringValue)))
        XCTAssertEqual(Double(try XCTUnwrap(output.attribute(forName:"width")?.stringValue)),width)
        XCTAssertEqual(Double(try XCTUnwrap(output.attribute(forName:"height")?.stringValue)),height)
        let href=try XCTUnwrap(output.attribute(forName:"href")?.stringValue),prefix="data:image/png;base64,"
        XCTAssertTrue(href.hasPrefix(prefix))
        let png=try XCTUnwrap(Data(base64Encoded:String(href.dropFirst(prefix.count))))
        let decoded=try XCTUnwrap(CGImageSourceCreateWithData(png as CFData,nil))
        XCTAssertEqual(CGImageSourceGetCount(decoded),1)
        let image=try XCTUnwrap(CGImageSourceCreateImageAtIndex(decoded,0,nil))
        XCTAssertEqual(Double(image.width),width);XCTAssertEqual(Double(image.height),height)
        return scene
    }
    private enum EmbeddedPlane { case paint, coverage }
    /// Inspect explicit source-paint or geometry-mask planes without rendering
    /// their SVG. A mask's white PNG is independent coverage, never brush color.
    /// Device placement still comes from the unchanged image attributes.
    private func embeddedPaints(_ name:String,plane:EmbeddedPlane = .paint)throws->[EmbeddedPaint]{
        let scene=try sourceScene(XCTUnwrap(MetafileImageDecoder.convert(data(name))))
        func paints(_ element:XMLElement,coverage:Bool = false)->[XMLElement] {
            let coverage=coverage || element.localName=="mask"
            let selected=plane == .coverage ? coverage:!coverage
            return (element.localName=="image" && selected ? [element]:[])+(element.children ?? []).compactMap{$0 as? XMLElement}.flatMap{paints($0,coverage:coverage)}
        }
        return try paints(scene).map{element in
            func attribute(_ name:String)throws->String{
                try XCTUnwrap(element.attribute(forName:name)?.stringValue,"Missing \(name) in embedded paint")
            }
            let href=try XCTUnwrap(element.attribute(forName:"href")?.stringValue ?? element.attribute(forLocalName:"href",uri:"http://www.w3.org/1999/xlink")?.stringValue),prefix="data:image/png;base64,"
            XCTAssertTrue(href.hasPrefix(prefix));let png=try XCTUnwrap(Data(base64Encoded:String(href.dropFirst(prefix.count))))
            let imageSource=try XCTUnwrap(CGImageSourceCreateWithData(png as CFData,nil)),image=try XCTUnwrap(CGImageSourceCreateImageAtIndex(imageSource,0,nil))
            let x=Int(try XCTUnwrap(Double(attribute("x")))),y=Int(try XCTUnwrap(Double(attribute("y")))),width=Int(try XCTUnwrap(Double(attribute("width")))),height=Int(try XCTUnwrap(Double(attribute("height"))))
            XCTAssertEqual(image.width,width,"Embedded paint still depends on an assumed native backing scale")
            XCTAssertEqual(image.height,height,"Embedded paint still depends on an assumed native backing scale")
            var bytes=[UInt8](repeating:0,count:image.width*image.height*4)
            try bytes.withUnsafeMutableBytes{storage in
                let context=try XCTUnwrap(CGContext(data:storage.baseAddress,width:image.width,height:image.height,bitsPerComponent:8,bytesPerRow:image.width*4,space:try XCTUnwrap(CGColorSpace(name:CGColorSpace.sRGB)),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue|CGBitmapInfo.byteOrder32Big.rawValue))
                context.interpolationQuality = .none;context.draw(image,in:CGRect(x:0,y:0,width:image.width,height:image.height))
            }
            return EmbeddedPaint(x:x,y:y,width:width,height:height,pixels:image,rgba:bytes)
        }
    }
    private var bitmapQuad:[[Int]] {[[255,0,0,255],[0,255,0,255],[0,0,255,255],[255,255,255,255]]}
    /// Independent bilinear source oracle for original authored bitmap fixtures.
    /// The source tuples are literal generator texels, never renderer output.
    /// Matrix maps integer-centered source samples to device coordinates.
    @discardableResult private func ordinaryBitmapSamples(_ name:String,width:Int,height:Int,texels:[[Int]],matrix:[Double],points:[(Int,Int)],wrap:Int=4,clamp:[Int]=[0,0,0,0],white:Bool=false,compositedPaint:Bool=false)throws->ComparisonImage {
        XCTAssertEqual(texels.count,width*height)
        let value=try image(name),finalPixels=try rawDecodedPixels(value)
        // A recorded background can be an earlier full-canvas checkpoint.
        // The direct bitmap follows it; a texture is itself composited into the
        // final checkpoint. Never interpret the first PNG as intrinsic texels.
        let paint=try XCTUnwrap(embeddedPaints(name,plane:.paint).last,"Missing sampled bitmap plane for \(name)")
        let determinant=matrix[0]*matrix[3]-matrix[1]*matrix[2]
        XCTAssertNotEqual(determinant,0)
        func index(_ n:Int,_ length:Int,_ flip:Bool)->Int {
            let period=flip ? length*2:length,q=(n%period+period)%period
            return flip && q>=length ? period-1-q:q
        }
        func source(_ x:Int,_ y:Int)->[Int] {
            if (0..<width).contains(x),(0..<height).contains(y){return texels[y*width+x]}
            if wrap==4{return clamp}
            return texels[index(y,height,wrap==2 || wrap==3)*width+index(x,width,wrap==1 || wrap==3)]
        }
        for (x,y) in points {
            let dx=Double(x)-matrix[4],dy=Double(y)-matrix[5]
            let u=(matrix[3]*dx-matrix[2]*dy)/determinant,v=(-matrix[1]*dx+matrix[0]*dy)/determinant
            let sx=Int(floor(u)),sy=Int(floor(v)),fx=u-floor(u),fy=v-floor(v)
            let expected=(0..<4).map {channel -> Int in
                var sum=0.0
                for by in 0...1 {for bx in 0...1 {
                    let pixel=source(sx+bx,sy+by),associated=channel==3 ? pixel[3]:(pixel[channel]*pixel[3]+127)/255
                    sum += Double(associated)*(bx==0 ? 1-fx:fx)*(by==0 ? 1-fy:fy)
                }}
                return Int(sum.rounded())
            }
            let px=x-paint.x,py=y-paint.y
            XCTAssertTrue((0..<paint.width).contains(px) && (0..<paint.height).contains(py),"Original probe outside device ROI for \(name): \(x),\(y)")
            guard (0..<paint.width).contains(px),(0..<paint.height).contains(py) else{continue}
            let offset=(py*paint.width+px)*4,actual=Array(paint.rgba[offset..<(offset+4)]).map(Int.init)
            let paintExpected=compositedPaint ? expected.prefix(3).map{min(255,$0+255-expected[3])}+[255]:expected
            for channel in 0..<4 {XCTAssertEqual(actual[channel],paintExpected[channel],accuracy:2,"\(name) \(compositedPaint ? "composited texture" : "intrinsic bitmap") sample \(x),\(y): \(actual) expected \(paintExpected)")}
            let composited=finalPixels.pixel(x,y).map(Int.init)
            let displayed=white ? expected.prefix(3).map{min(255,$0+255-expected[3])}+[255]:expected
            for channel in 0..<4 {XCTAssertEqual(composited[channel],displayed[channel],accuracy:2,"\(name) final sample \(x),\(y)")}
        }
        return value
    }
    /// Original generate.py palettes/rows, including retained alpha and channel order.
    private func rawBitmapProfile(_ name:String)->(width:Int,height:Int,texels:[[Int]]) {
        let r=[255,0,0,255],g=[0,255,0,255],b=[0,0,255,255],w=[255,255,255,255],k=[0,0,0,255],y=[255,255,0,255],t=[0,0,0,0],half=[255,0,0,128]
        if name.hasPrefix("indexed1-"){return (9,2,[r,b,b,b,b,b,b,b,r,b,r,r,r,r,r,r,r,b])}
        if name.hasPrefix("indexed-alpha"){return (3,2,[half,g,t,t,g,half])}
        if name.hasPrefix("argb1555-"){return (3,2,[r,g,t,t,b,w])}
        if name.hasPrefix("argb32-") || name.hasPrefix("pargb32-"){return (3,2,[half,g,t,t,b,w])}
        if name.hasPrefix("rgb"){return (3,2,[r,g,b,w,k,y])}
        if name=="indexed-gray" {return (3,2,[[85,85,85,255],[170,170,170,255],w,w,[170,170,170,255],[85,85,85,255]])}
        return (3,2,[r,g,b,b,g,r])
    }
    private func rasterDiagnostic(_ image:ComparisonImage)->String{
        "finalCGImage=\(image.pixels.width)x\(image.pixels.height),profile=\(String(describing:image.pixels.colorSpace?.name)),bits=\(image.pixels.bitsPerComponent)/\(image.pixels.bitsPerPixel),alpha=\(image.pixels.alphaInfo.rawValue)"
    }
    private func embeddedRGBA(_ name:String,_ x:Int=0,_ y:Int=0)throws->[CGFloat] {
        let paint=try XCTUnwrap(embeddedPaints(name,plane:.paint).last,"No final intrinsic paint plane")
        XCTAssertTrue((0..<paint.width).contains(x) && (0..<paint.height).contains(y))
        let offset=(y*paint.width+x)*4,alpha=CGFloat(paint.rgba[offset+3])/255
        return (0..<3).map{alpha>0 ? CGFloat(paint.rgba[offset+$0])/(255*alpha):0}+[alpha]
    }
    private func halfAlphaRed(_ name:String)throws {
        let source=try XCTUnwrap(embeddedPaints(name,plane:.paint).last,"Missing intrinsic bitmap following its recorded background")
        let pixel=try source.sample(4,4)
        XCTAssertEqual(pixel[0],1,accuracy:1.0/255);XCTAssertEqual(pixel[1],0,accuracy:1.0/255);XCTAssertEqual(pixel[2],0,accuracy:1.0/255)
        XCTAssertEqual(pixel[3],CGFloat(128)/255,accuracy:1.0/255,"Raw decoder changed actual source alpha")
        // Source alpha is checked above before native display color handling.
        // Compare uniform interiors to an independent CSS source-over oracle:
        // AppKit/CoreSVG color handling does not produce literal sRGB0.5 for
        // red/128 over white on every display profile. This reference contains
        // no metafile, bitmap adapter or embedded PNG.
        let referenceBytes=Data("<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"96\" height=\"64\"><rect width=\"96\" height=\"64\" fill=\"white\"/><rect width=\"96\" height=\"64\" fill=\"red\" fill-opacity=\"0.5019607843137255\"/></svg>".utf8)
        let reference=try XCTUnwrap(ComparisonImage(bytes:referenceBytes)),expected=try displayRGBOnWhite(reference,44,44)
        let plateau=try image(name.replacingOccurrences(of:".emf",with:"-plateau.emf"))
        let plateauName=name.replacingOccurrences(of:".emf",with:"-plateau.emf")
        try assertRecordedWhiteBackground(plateau,name:plateauName,0,0)
        let actual=try rawDecodedPixels(plateau).pixel(44,44).map(Int.init)
        let referenceRaw=try rawDecodedPixels(reference).pixel(44,44).map(Int.init)
        XCTAssertEqual(actual[3],255,"The recorded opaque background remains under half-alpha bitmap paint")
        for channel in 0..<4 {XCTAssertLessThanOrEqual(abs(actual[channel]-referenceRaw[channel]),1,"Recorded white plus half-alpha bitmap must match independent CSS source-over") }
        let composite=try displayRGBOnWhite(plateau,44,44)
        XCTAssertGreaterThan(composite[0],0.95)
        for channel in 0..<3{XCTAssertEqual(composite[channel],expected[channel],accuracy:1.0/255,"Raw bitmap source-over differs from independent native CSS alpha")}
    }
    private func primary(_ image: ComparisonImage, _ channel: Int, _ x: Int, _ y: Int, file: StaticString = #filePath, line: UInt = #line) throws {
        let color = try displayRGBOnWhite(image,x,y)
        XCTAssertGreaterThan(color[channel],0.8,"Sample(\(x),\(y))=\(color); \(rasterDiagnostic(image))",file:file,line:line)
        for i in 0..<3 where i != channel { XCTAssertLessThan(color[i],0.25,"Sample(\(x),\(y))=\(color); \(rasterDiagnostic(image))",file:file,line:line) }
    }
    func testNativeSVGIntrinsicPixelGridAndOrientationDoNotDependOnBackingScale() throws {
        var rectangles=""
        for y in 0..<8{for x in 0..<8{let color=(x+y)%2==0 ? "#ff0000":"#0000ff";rectangles += "<rect x=\"\(x+4)\" y=\"\(y+4)\" width=\"1\" height=\"1\" fill=\"\(color)\"/>"}}
        let bytes=Data(("<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"24\" height=\"20\" viewBox=\"0 0 24 20\"><rect width=\"24\" height=\"20\" fill=\"white\"/>"+rectangles+"<rect x=\"17\" y=\"2\" width=\"4\" height=\"3\" fill=\"#00ff00\"/><rect x=\"17\" y=\"15\" width=\"4\" height=\"3\" fill=\"#ff00ff\"/></svg>").utf8)
        let value=try XCTUnwrap(ComparisonImage(bytes:bytes)),diagnostic=rasterDiagnostic(value)
        XCTAssertEqual(value.size,CGSize(width:24,height:20),diagnostic)
        for y in 0..<8{for x in 0..<8{
            let color=try displayRGBOnWhite(value,x+4,y+4),expected:[CGFloat]=(x+y)%2==0 ? [1,0,0]:[0,0,1]
            for channel in 0..<3{XCTAssertEqual(color[channel],expected[channel],accuracy:1.0/255,"SVG intrinsic cell(\(x),\(y)) blurred: \(diagnostic)")}
        }}
        let top=try displayRGBOnWhite(value,19,3),bottom=try displayRGBOnWhite(value,19,16)
        for channel in 0..<3{XCTAssertEqual(top[channel],[CGFloat(0),1,0][channel],accuracy:1.0/255,diagnostic);XCTAssertEqual(bottom[channel],[CGFloat(1),0,1][channel],accuracy:1.0/255,diagnostic)}
    }
    func testNativeSVGEmbeddedRasterRampUsesIntrinsicPixelCenters() throws {
        // Literal source samples isolate embedded-raster placement/filtering.
        // CoreSVG's own linearGradient color transfer is a separate contract:
        // the local backend does not match componentwise sRGB interpolation.
        let red:[UInt8]=[247,231,215,199,183,167,151,135,120,104,88,72,56,40,24,8]
        let rgba=Data((0..<8).flatMap{_ in red.flatMap{[$0,UInt8(0),255-$0,UInt8(255)]}})
        let space=try XCTUnwrap(CGColorSpace(name:CGColorSpace.sRGB)),provider=try XCTUnwrap(CGDataProvider(data:rgba as CFData))
        let source=try XCTUnwrap(CGImage(width:16,height:8,bitsPerComponent:8,bitsPerPixel:32,bytesPerRow:64,space:space,bitmapInfo:CGBitmapInfo(rawValue:CGImageAlphaInfo.last.rawValue|CGBitmapInfo.byteOrder32Big.rawValue),provider:provider,decode:nil,shouldInterpolate:false,intent:.defaultIntent))
        let png=NSMutableData(),destination=try XCTUnwrap(CGImageDestinationCreateWithData(png,"public.png" as CFString,1,nil))
        CGImageDestinationAddImage(destination,source,nil);XCTAssertTrue(CGImageDestinationFinalize(destination))
        let encoded=(png as Data).base64EncodedString()
        let bytes=Data("<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"16\" height=\"8\"><image x=\"0\" y=\"0\" width=\"16\" height=\"8\" href=\"data:image/png;base64,\(encoded)\"/></svg>".utf8)
        let value=try XCTUnwrap(ComparisonImage(bytes:bytes)),diagnostic=rasterDiagnostic(value)
        XCTAssertEqual(value.size,CGSize(width:16,height:8),diagnostic)
        for x in 0..<16{let color=try displayRGBOnWhite(value,x,4),t=CGFloat(2*x+1)/32
            XCTAssertEqual(color[0],1-t,accuracy:1.0/255,"Embedded sRGB raster pixel center \(x): \(diagnostic)")
            XCTAssertEqual(color[1],0,accuracy:1.0/255,diagnostic);XCTAssertEqual(color[2],t,accuracy:1.0/255,diagnostic)
        }
    }
    func testWMFAndEMFRenderCapturedVectorColorsAtIntrinsicSize() throws {
        for name in ["clip-vector.wmf","classic-vector.emf"] {
            let value = try image(name)
            let edge=name.hasSuffix(".emf") ? 1:0
            XCTAssertEqual(value.size,CGSize(width:96+edge,height:64+edge))
            try primary(value,0,12,12)
            if name.hasSuffix("wmf") {
                let outside = try displayRGBOnWhite(value,35,35)
                XCTAssertTrue(outside.allSatisfy { $0>0.9 },"WMF intersection clipping was ignored")
            } else { try primary(value,2,58,12) }
        }
    }
    func testFrameAndDeviceMetadataDetermineSizeAndDPI() throws {
        let physical = try image("physical-frame.emf")
        XCTAssertEqual(physical.size,CGSize(width:193,height:129))
        XCTAssertEqual(try XCTUnwrap(physical.dpiX),96,accuracy:0.1)
        XCTAssertEqual(try XCTUnwrap(physical.dpiY),96,accuracy:0.1)
        let wmf = try image("clip-144dpi.wmf")
        XCTAssertEqual(wmf.size,CGSize(width:96,height:64))
        XCTAssertEqual(try XCTUnwrap(wmf.dpiX),144,accuracy:0.1)
        XCTAssertEqual(try XCTUnwrap(wmf.dpiY),144,accuracy:0.1)
    }
    func testEMFPlusTransformsClipsAndIndexedRestoreRenderDifferentTargets() throws {
        let value = try image("plus-transform.emf")
        XCTAssertEqual(value.size,CGSize(width:97,height:65))
        try primary(value,0,20,12)
        try primary(value,2,58,12)
        let outside = try displayRGBOnWhite(value,34,12)
        XCTAssertTrue(outside.allSatisfy { $0>0.9 },"EMF+ transformed clip did not constrain red rectangle")
        // Native quality compositing can replace vector transforms and masks
        // with a checkpoint. Test their independent device-space effects.
        let pixels=try rawDecodedPixels(value)
        XCTAssertEqual(pixels.pixel(20,12),[255,0,0,255])
        XCTAssertEqual(pixels.pixel(58,12),[0,0,255,255])
        XCTAssertEqual(pixels.pixel(34,12),[0,0,0,0],"Transformed clip admitted an outside pixel")
    }
    func testGDIPlusAppendAndPrependUseDifferentNoncommutingOrder() throws {
        let value = try image("plus-matrix-order.emf")
        try primary(value,0,20,8)
        try primary(value,2,32,40)
        XCTAssertTrue(try displayRGBOnWhite(value,35,8).allSatisfy { $0>0.9 })
    }
    func testDualPlaybackChoosesPlusAndPermitsOnlyGetDCClassicInterval() throws {
        let value = try image("plus-dual-getdc.emf")
        try primary(value,0,12,12)
        try primary(value,2,58,12)
    }
    func testClassicAndPlusBitmapsDecodeOriginalChannelOrderAndKeepTextFace() throws {
        let classic=try image("classic-bitmap.emf")
        XCTAssertEqual(classic.size,CGSize(width:97,height:65))
        try primary(classic,0,16,16);try primary(classic,1,32,16);try primary(classic,2,16,32)
        let plus=try ordinaryBitmapSamples("plus-bitmap-text.emf",width:2,height:2,texels:bitmapQuad,matrix:[16,0,0,16,4,4],points:[(12,12),(28,12),(12,28),(4,4),(20,4),(4,20)])
        XCTAssertEqual(plus.size,CGSize(width:97,height:65))
        let svg = String(decoding: try XCTUnwrap(MetafileImageDecoder.convert(data("plus-bitmap-text.emf"))),as:UTF8.self)
        XCTAssertTrue(svg.contains("Helvetica"));XCTAssertTrue(svg.contains("TurtleGit"));XCTAssertTrue(svg.contains("data:image/png;base64,"))
    }
    func testPlusPathContainerAndContinuedObjectKeepCapturedGeometry() throws {
        let path = try image("plus-path-container.emf")
        try primary(path,0,40,12);try primary(path,2,10,44)
        try ordinaryBitmapSamples("plus-continued-bitmap.emf",width:2,height:2,texels:bitmapQuad,matrix:[16,0,0,16,4,4],points:[(12,12),(30,12),(4,4),(20,4),(4,20)])
    }
    func testCompressedPlusBitmapUsesSignatureDimensionsAndSourceCrop() throws {
        // Keep the original probe(24,16): source(1.5,.5) is a bilinear
        // green/white/transparent mix, not an integer-centered green texel.
        let name="plus-compressed-crop.emf"
        let value=try ordinaryBitmapSamples(name,width:2,height:2,texels:bitmapQuad,matrix:[32,0,0,16,-24,8],points:[(24,16),(8,8),(8,24)])
        let paints=try embeddedPaints(name,plane:.paint)
        XCTAssertEqual(paints.count,1,"Compressed crop contains exactly one direct bitmap and no recorded backdrop")
        let paint=try XCTUnwrap(paints.first)
        XCTAssertEqual(paint.x,8);XCTAssertEqual(paint.y,8);XCTAssertEqual(paint.width,32);XCTAssertEqual(paint.height,32)
        // The cropped red source column cannot leak beyond the selected source
        // rectangle, nor can resized intrinsic PNG geometry select another crop.
        let pixels=try rawDecodedPixels(value)
        XCTAssertEqual(pixels.pixel(7,16),[0,0,0,0]);XCTAssertEqual(pixels.pixel(40,16),[0,0,0,0])
    }
    func testLinearGradientPresetColorsComposeBrushAndWorldTransforms() throws {
        let value = try image("plus-gradient-transform.emf")
        XCTAssertEqual(value.size, CGSize(width: 97, height: 65))
        // Normalized horizontal-axis fractions through brush [0,48,-24,0,64,4]
        // then world Translate(8,4), independent of renderer-generated SVG.
        try primary(value, 0, 70, 10)
        try primary(value, 1, 60, 32)
        try primary(value, 2, 49, 54)
        XCTAssertTrue(try displayRGBOnWhite(value, 44, 30).allSatisfy { $0 > 0.9 }, "Brush/world transforms misplaced the painted rectangle")
        // Final snapshots prune unreferenced semantic gradient definitions.
        // Verify the actual paint pixels before native SVG display instead.
        let paints = try embeddedPaints("plus-gradient-transform.emf",plane:.paint)
        XCTAssertEqual(paints.count, 1)
        let paint = try XCTUnwrap(paints.first)
        for (channel, x, y) in [(0, 70, 10), (1, 60, 32), (2, 49, 54)] {
            let color = try paint.sample(x, y)
            XCTAssertGreaterThan(color[channel], 0.8, paint.diagnostic)
            for other in 0..<3 where other != channel { XCTAssertLessThan(color[other], 0.25, paint.diagnostic) }
            XCTAssertEqual(color[3], 1, accuracy: 1.0 / 255, paint.diagnostic)
        }
    }
    func testEllipticalPathGradientUsesBoundaryToCenterPresetOrderAndTransforms() throws {
        let value = try image("plus-gradient-radial.emf")
        // The boundary path is a four-Bezier ellipse (24x20 radii), not an
        // output-derived image. Brush/world translations align center(54.5,38.5)
        // with pixel(54,38); endpoint plateaus avoid testing near-stop blends.
        try primary(value, 0, 54, 38)
        try primary(value, 1, 66, 38)
        try primary(value, 2, 76, 38)
        XCTAssertTrue(try displayRGBOnWhite(value, 20, 20).allSatisfy { $0 > 0.9 })
        let paints = try embeddedPaints("plus-gradient-radial.emf")
        XCTAssertEqual(paints.count, 1)
        let paint = try XCTUnwrap(paints.first)
        for (channel, x, y) in [(0, 54, 38), (1, 66, 38), (2, 76, 38)] {
            let color = try paint.sample(x, y)
            XCTAssertGreaterThan(color[channel], 0.8, paint.diagnostic)
            for other in 0..<3 where other != channel { XCTAssertLessThan(color[other], 0.25, paint.diagnostic) }
            XCTAssertEqual(color[3], 1, accuracy: 1.0 / 255, paint.diagnostic)
        }
    }
    func testLinearGradientHorizontalBlendFactorsRetainPlateausAndMidpoint() throws {
        let value = try image("plus-gradient-blend.emf")
        try primary(value, 0, 16, 24)
        try primary(value, 2, 80, 24)
        let middle = try displayRGBOnWhite(value, 48, 24)
        XCTAssertGreaterThan(middle[0], 0.35); XCTAssertGreaterThan(middle[2], 0.35)
        XCTAssertLessThan(middle[1], 0.25)
        XCTAssertEqual(middle[0], middle[2], accuracy: 0.08)
    }
    func testLinearGradientTileAndFlipRetainDifferentStopOrders() throws {
        let paints=try embeddedPaints("plus-gradient-wrap.emf",plane:.paint)
        XCTAssertEqual(paints.count,1,"Ordinary gradient paints settle in one native checkpoint")
        if let paint=paints.last{
            // Independent Windows linear-gradient controls establish integer device
            // sampling. x24 is exactly period1 after world translation8:
            // Tile restarts at red; FlipX starts at the reflected blue endpoint.
            for (index,y) in [(0,20),(1,52)]{
                let raw=try paint.sample(24,y),expected:[CGFloat]=index==0 ? [1,0,0,1]:[0,0,1,1]
                for channel in 0..<4{XCTAssertEqual(raw[channel],expected[channel],accuracy:1.0/255,"Wrapped source pixel differs before native SVG: \(paint.diagnostic)")}
            }
        }
        let value = try image("plus-gradient-wrap.emf")
        // Each sample is at the second period boundary at the same normalized
        // horizontal position: Tile restarts red; TileFlipX reflects from blue.
        try primary(value, 0, 24, 20)
        try primary(value, 2, 24, 52)
        XCTAssertTrue(try displayRGBOnWhite(value, 92, 30).allSatisfy { $0 > 0.9 })
    }
    func testImageAttributesDefaultClampColorAndTileFlipPreserveOriginalPixels() throws {
        let matrix:[Double]=[16,0,0,16,8,8],probes=[(16,16),(32,16),(16,32),(8,8),(24,8),(8,24)]
        let plain=try ordinaryBitmapSamples("plus-image-attributes.emf",width:2,height:2,texels:bitmapQuad,matrix:matrix,points:probes)
        let ignored=try ordinaryBitmapSamples("plus-image-attributes-clamp-ignored.emf",width:2,height:2,texels:bitmapQuad,matrix:matrix,points:probes)
        for y in [16,32] {for x in [16,32] {XCTAssertEqual(try displayRGBOnWhite(ignored,x,y),try displayRGBOnWhite(plain,x,y),"GDI+ ignores SetWrapMode clamp BOOL")}}
        try ordinaryBitmapSamples("plus-image-clamp.emf",width:2,height:2,texels:bitmapQuad,matrix:[16,0,0,16,24,8],points:[(16,16),(64,16),(32,16),(48,16),(24,8),(40,8)],clamp:[255,0,255,255])
        // Two independent source mappings retain negative tiles and reflection.
        let paints=try embeddedPaints("plus-image-wrap.emf",plane:.paint)
        let finalWrapped=try rawDecodedPixels(image("plus-image-wrap.emf"))
        XCTAssertEqual(paints.count,2)
        for (wrap,origin) in [(0,8),(1,36)] {
            // Each scene has two paint planes; compare its selected source plane
            // directly, keeping all original x8+16n probes in both bands.
            let paint=paints[wrap]
            for column in 0..<6 {
                let u=Double(column)-1.5
                let ix=Int(floor(u)),fx=u-floor(u)
                func sourceX(_ n:Int)->Int {let q=(n%4+4)%4;return wrap==0 ? (n%2+2)%2:q<2 ? q:3-q}
                let left=sourceX(ix),right=sourceX(ix+1)
                var expected=[CGFloat]()
                for channel in 0..<3 {expected.append(CGFloat((Double(bitmapQuad[left][channel])+Double(bitmapQuad[2+left][channel]))*0.5*(1-fx)+(Double(bitmapQuad[right][channel])+Double(bitmapQuad[2+right][channel]))*0.5*fx)/255)}
                let actual=try paint.sample(8+16*column,origin+4)
                for channel in 0..<3{
                    XCTAssertEqual(actual[channel],expected[channel],accuracy:2.0/255)
                    XCTAssertEqual(Int(finalWrapped.pixel(8+16*column,origin+4)[channel]),Int((expected[channel]*255).rounded()),accuracy:2)
                }
                XCTAssertEqual(actual[3],1,accuracy:1.0/255)
                XCTAssertEqual(finalWrapped.pixel(8+16*column,origin+4)[3],255)
            }
        }
    }
    func testRelativeSigned7And15AndAbsoluteInt16ImagePointsUseActualFlags() throws {
        // P wins over C; signed7/15 deltas and separate world map yield a
        // horizontally mirrored(-32,16) source mapping, origin(84,12).
        try ordinaryBitmapSamples("plus-image-relative.emf",width:2,height:2,texels:bitmapQuad,matrix:[-32,0,0,16,84,12],points:[(68,20),(36,20),(68,36),(83,12),(52,12),(52,28)])
        let absolute=try ordinaryBitmapSamples("plus-image-int16.emf",width:2,height:2,texels:bitmapQuad,matrix:[32,0,0,16,8,12],points:[(24,20),(56,20),(24,36),(8,12),(40,12),(8,28)])
        XCTAssertTrue(try displayRGBOnWhite(absolute,88,52).allSatisfy{$0>0.9})
    }
    func testOpaquePenAndHalfAlphaBrushPreserveSeparateSVGOpacity() throws {
        let value = try image("plus-alpha-pen.emf")
        try primary(value, 0, 20, 8)
        let translucent = try displayRGBOnWhite(value, 20, 32)
        XCTAssertGreaterThan(translucent[0], 0.9)
        for channel in [1, 2] {
            XCTAssertGreaterThan(translucent[channel], 0.3)
            XCTAssertLessThan(translucent[channel], 0.85)
        }
        // Outline and brush are distinct paints even when their SVG spelling
        // is replaced by a native quality checkpoint. Inspect actual alpha,
        // not fill/fill-opacity attributes which are no longer public output.
        let pixels=try rawDecodedPixels(value)
        XCTAssertEqual(pixels.pixel(20,8),[255,0,0,255],"Opaque pen inherited the following brush alpha")
        let brush=pixels.pixel(20,32)
        XCTAssertLessThanOrEqual(abs(Int(brush[3])-128),1,"Inline ARGB brush lost half alpha")
        XCTAssertLessThanOrEqual(abs(Int(brush[0])-Int(brush[3])),1)
        XCTAssertEqual(brush[1],0);XCTAssertEqual(brush[2],0)

    }
    func testRegionBooleanTreesAndClipCombinesPaintIndependentTruthTables() throws {
        let samples = [16, 44, 68, 88]
        let operations: [(String, [Bool])] = [
            ("and", [false, true, false, false]), ("or", [true, true, true, false]),
            ("xor", [true, false, true, false]), ("exclude", [true, false, false, false]),
            ("complement", [false, false, true, false])
        ]
        func check(_ name: String, _ expected: [Bool]) throws {
            let value = try image(name)
            XCTAssertEqual(value.size, CGSize(width: 97, height: 65))
            for (x, painted) in zip(samples, expected) {
                if painted { try primary(value, 0, x, 24) }
                else { XCTAssertTrue(try displayRGBOnWhite(value, x, 24).allSatisfy { $0 > 0.9 }, "\(name) painted excluded x=\(x)") }
            }
        }
        for (name, expected) in operations { try check("plus-region-\(name).emf", expected) }
        try check("plus-region-clip-0.emf", [false, true, true, false])
        for (index, operation) in operations.enumerated() { try check("plus-region-clip-\(index + 1).emf", operation.1) }
    }
    func testRegionPathHoleInt16BoundaryInfiniteAndEmptyHaveActualGeometry() throws {
        let path = try image("plus-region-path.emf")
        try primary(path, 0, 12, 12); try primary(path, 0, 44, 28)
        XCTAssertTrue(try displayRGBOnWhite(path, 28, 28).allSatisfy { $0 > 0.9 }, "Even-odd region path lost its hole")
        try primary(path, 2, 64, 16)
        XCTAssertTrue(try displayRGBOnWhite(path, 84, 44).allSatisfy { $0 > 0.9 }, "Int16 triangular region became its bounding box")
        let leaves = try image("plus-region-infinite-empty.emf")
        try primary(leaves, 0, 12, 12); try primary(leaves, 0, 80, 48)
        XCTAssertTrue(try displayRGBOnWhite(leaves, 40, 24).allSatisfy { $0 > 0.9 }, "Infinite minus rectangle or Empty fill lost its semantics")
    }
    func testRegionClipCapturesDeviceTransformAndIndexedRestore() throws {
        let value = try image("plus-region-state.emf")
        try primary(value, 0, 20, 12)
        XCTAssertTrue(try displayRGBOnWhite(value, 44, 12).allSatisfy { $0 > 0.9 }, "World reset moved a captured region clip")
        try primary(value, 2, 68, 16)
        XCTAssertTrue(try displayRGBOnWhite(value, 6, 6).allSatisfy { $0 > 0.9 }, "Region clip lost its translated boundary")
    }
    func testHatchStylesRetainForegroundBackgroundAndNativeCellOrientation() throws {
        let paints=try embeddedPaints("plus-hatch-atlas.emf")
        XCTAssertEqual(paints.count,1,"Hatch paints settle in one ordered native checkpoint")
        if let paint=paints.last{
            for style in 0..<53{
                let left=2+10*(style%9),top=2+10*(style/9)
                var foreground=0,background=0
                for y in top..<(top+8){for x in left..<(left+8){
                    let raw=try paint.sample(x,y)
                    XCTAssertEqual(raw[1],0,accuracy:1.0/255,paint.diagnostic);XCTAssertEqual(raw[3],1,accuracy:1.0/255,paint.diagnostic)
                    XCTAssertEqual(raw[0]+raw[2],1,accuracy:1.0/255,"Hatch source mixed colors beyond foreground/background")
                    if raw[0]>0.8 && raw[2]<0.2{foreground+=1};if raw[2]>0.8 && raw[0]<0.2{background+=1}
                    if style==0{XCTAssertEqual(raw[0],y%8==0 ? 1:0,accuracy:1.0/255,"Horizontal source cell is not a device-pixel line")}
                    if style==1{XCTAssertEqual(raw[0],x%8==0 ? 1:0,accuracy:1.0/255,"Vertical source cell is not a device-pixel line")}
                }}
                XCTAssertGreaterThan(foreground,0,"Raw hatch\(style) lost foreground before SVG")
                XCTAssertGreaterThan(background,0,"Raw hatch\(style) lost background before SVG")
                if ![2,3,5].contains(style){XCTAssertEqual(foreground+background,64,"Raw hatch\(style) contains blended source cells")}
            }
        }
        let value = try image("plus-hatch-atlas.emf")
        for style in 0..<53 {
            let left = 2 + 10 * (style % 9), top = 2 + 10 * (style / 9)
            var red = 0, blue = 0
            for y in top..<(top + 8) {
                for x in left..<(left + 8) {
                    let color = try displayRGBOnWhite(value, x, y)
                    if color[0] > 0.8 && color[1] < 0.2 && color[2] < 0.2 { red += 1 }
                    if color[2] > 0.8 && color[1] < 0.2 && color[0] < 0.2 { blue += 1 }
                }
            }
            XCTAssertGreaterThan(red, 0, "Hatch style \(style) discarded its foreground; \(rasterDiagnostic(value))")
            XCTAssertGreaterThan(blue, 0, "Hatch style \(style) discarded its background; \(rasterDiagnostic(value))")
            if ![2, 3, 5].contains(style) {
                XCTAssertEqual(red + blue, 64, "Hatch style \(style) became a solid approximation or blended pattern; \(rasterDiagnostic(value))")
            } else {
                // The two diagonal hatch styles and DiagonalCross are specified
                // as antialiased; edge coverage may blend only the two colors.
                for y in top..<(top + 8) {
                    for x in left..<(left + 8) {
                        let color = try displayRGBOnWhite(value, x, y)
                        XCTAssertLessThan(color[1], 0.03)
                        XCTAssertEqual(color[0] + color[2], 1, accuracy: 0.04)
                    }
                }
            }
        }
        // MS-EMFPLUS describes horizontal/vertical line orientation, independent
        // of the backend's private serialized pattern representation.
        for delta in 0..<8 {
            let horizontal = try displayRGBOnWhite(value, 2, 2 + delta)
            let vertical = try displayRGBOnWhite(value, 12 + delta, 2)
            for step in 1..<8 {
                let h = try displayRGBOnWhite(value, 2 + step, 2 + delta), v = try displayRGBOnWhite(value, 12 + delta, 2 + step)
                for channel in 0..<3 {
                    XCTAssertEqual(h[channel], horizontal[channel], accuracy: 0.02)
                    XCTAssertEqual(v[channel], vertical[channel], accuracy: 0.02)
                }
            }
        }
    }
    func testHatchAlphaDeviceScaleRenderingOriginAndRestoreRemainIndependent() throws {
        let scaledPaints=try embeddedPaints("plus-hatch-alpha-world.emf",plane:.paint)
        XCTAssertEqual(scaledPaints.count,1,"Single hatch paint has one settled quality checkpoint")
        let scaledPaint=try XCTUnwrap(scaledPaints.first)
        for y in 10..<34{
            let raw=try scaledPaint.sample(20,y),repeatRaw=try scaledPaint.sample(20,y+8)
            for channel in 0..<4{XCTAssertEqual(raw[channel],repeatRaw[channel],accuracy:1.0/255,"Source device hatch period inherited world scale: \(scaledPaint.diagnostic)")}
            XCTAssertEqual(raw[3],CGFloat(128)/255,accuracy:1.0/255,"Hatch source alpha changed before SVG")
            XCTAssertEqual(raw[0],y%8==0 ? 1:0,accuracy:1.0/255);XCTAssertEqual(raw[1],0,accuracy:1.0/255);XCTAssertEqual(raw[2],y%8==0 ? 0:1,accuracy:1.0/255)
        }
        let origins=try embeddedPaints("plus-hatch-origin.emf",plane:.paint)
        XCTAssertEqual(origins.count,1,"Rendering-origin paints settle in one native checkpoint")
        if let paint=origins.last{for y in 8..<21{
            let baseline=try paint.sample(20,y),shifted=try paint.sample(60,y+3),restored=try paint.sample(20,y+32)
            for channel in 0..<4{XCTAssertEqual(baseline[channel],shifted[channel],accuracy:1.0/255,"Source rendering-origin phase changed before SVG");XCTAssertEqual(baseline[channel],restored[channel],accuracy:1.0/255,"Source restored rendering-origin phase changed before SVG")}
        }}
        let scaled = try image("plus-hatch-alpha-world.emf"),rawScaled=try rawDecodedPixels(scaled)
        var redRows = 0, blueRows = 0
        for y in 10..<34 {
            let raw=rawScaled.pixel(20,y).map(Int.init)
            XCTAssertLessThanOrEqual(abs(raw[3]-128),1,"Final hatch pixels retain source half alpha")
            XCTAssertEqual(raw[1],0);XCTAssertLessThanOrEqual(abs(raw[0]+raw[2]-raw[3]),2,"Half-alpha red/blue hatch must not acquire a white backdrop")
            let color = try displayRGBOnWhite(scaled, 20, y), repeated = try displayRGBOnWhite(scaled, 20, y + 8)
            for channel in 0..<3 { XCTAssertEqual(color[channel], repeated[channel], accuracy: 0.03, "World scale stretched the device hatch cell; \(rasterDiagnostic(scaled))") }
            XCTAssertGreaterThan(color[1], 0.35); XCTAssertLessThan(color[1], 0.7)
            if color[0] > 0.9 && color[2] < 0.7 { redRows += 1 }
            if color[2] > 0.9 && color[0] < 0.7 { blueRows += 1 }
        }
        XCTAssertGreaterThan(redRows, 0); XCTAssertGreaterThan(blueRows, 0)
        // Transparent foreground RGB must not contaminate an antialiased
        // diagonal edge. Over white, transparent red + covered opaque blue
        // yields identical red/green components and unchanged blue for every
        // coverage. This oracle follows source alpha algebra, not a cell table.
        let edge = try image("plus-hatch-alpha-edge.emf"),rawEdge=try rawDecodedPixels(image("plus-hatch-alpha-edge.emf"))
        var partialCoverage = 0
        for y in 12..<20 {
            for x in 12..<20 {
                let rawLeft=rawEdge.pixel(x,y).map(Int.init),rawRight=rawEdge.pixel(x+40,y).map(Int.init)
                XCTAssertEqual(rawLeft[0],0);XCTAssertEqual(rawLeft[1],0);XCTAssertLessThanOrEqual(abs(rawLeft[2]-rawLeft[3]),1,"Transparent red cannot contaminate the raw blue edge")
                XCTAssertEqual(rawRight[1],0);XCTAssertLessThanOrEqual(abs(rawRight[0]+rawRight[2]-rawRight[3]),2,"Raw hatch channels and alpha retain independent source coverage")
                XCTAssertLessThanOrEqual(rawRight[3],129,"Unequal source alphas must not become opaque")
                let clearForeground = try displayRGBOnWhite(edge, x, y)
                XCTAssertGreaterThan(clearForeground[2], 0.95)
                XCTAssertEqual(clearForeground[0], clearForeground[1], accuracy: 0.03, "Invisible red stained hatch antialias coverage")
                if clearForeground[0] > 0.05 && clearForeground[0] < 0.95 { partialCoverage += 1 }
                let unequal = try displayRGBOnWhite(edge, x + 40, y)
                // Foreground alpha128/255 and background alpha64/255. Their
                // source coverage weights sum to one; compositing both over
                // white therefore gives b+r-g=1, independently of coverage.
                XCTAssertEqual(unequal[2] + unequal[0] - unequal[1], 1, accuracy: 0.04)
                XCTAssertGreaterThan(unequal[0], 0.73)
                XCTAssertGreaterThan(unequal[1], 0.47); XCTAssertLessThan(unequal[1], 0.78)
            }
        }
        XCTAssertGreaterThan(partialCoverage, 0, "Diagonal hatch lost antialiased edge coverage")
        let origin = try image("plus-hatch-origin.emf")
        for y in 8..<21 {
            let baseline = try displayRGBOnWhite(origin, 20, y), shifted = try displayRGBOnWhite(origin, 60, y + 3), restored = try displayRGBOnWhite(origin, 20, y + 32)
            for channel in 0..<3 {
                XCTAssertEqual(baseline[channel], shifted[channel], accuracy: 0.03, "Rendering origin did not shift hatch device phase; \(rasterDiagnostic(origin))")
                XCTAssertEqual(baseline[channel], restored[channel], accuracy: 0.03, "Restore did not restore hatch rendering origin; \(rasterDiagnostic(origin))")
            }
        }
    }
    func testTextureWrapModesReflectBothAxesAcrossNegativeAndPositiveTiles() throws {
        for mode in 0..<4 {
            let value = try image("plus-texture-wrap-\(mode).emf")
            for y in [11, 27, 43] {
                for x in [3, 11, 19, 27, 35, 43, 51, 59, 67, 75, 83, 91] {
                    // Invert the independently specified8x brush matrix at pixel
                    // centers. Floor division, including negatives, determines
                    // tile parity; reflection reverses only the matching axis.
                    let sx = (Double(x) + 0.5 - 24) / 8, sy = (Double(y) + 0.5 - 24) / 8
                    let tileX = Int(floor(sx / 2)), tileY = Int(floor(sy / 2))
                    var column = Int(floor(sx)) - 2 * tileX, row = Int(floor(sy)) - 2 * tileY
                    if mode & 1 != 0 && abs(tileX % 2) == 1 { column = 1 - column }
                    if mode & 2 != 0 && abs(tileY % 2) == 1 { row = 1 - row }
                    if row == 1 && column == 1 { XCTAssertTrue(try displayRGBOnWhite(value, x, y).allSatisfy { $0 > 0.9 }) }
                    else { try primary(value, row == 0 ? column : 2, x, y) }
                }
            }
        }
        let corrected = try image("plus-texture-gamma.emf")
        try primary(corrected, 0, 27, 27); try primary(corrected, 1, 35, 27); try primary(corrected, 2, 27, 35)
        let clamped = try image("plus-texture-wrap-4.emf")
        try primary(clamped, 0, 27, 27); try primary(clamped, 1, 35, 27); try primary(clamped, 2, 27, 35)
        XCTAssertTrue(try displayRGBOnWhite(clamped, 11, 27).allSatisfy { $0 > 0.9 }, "Clamp repeated a negative texture tile")
        XCTAssertTrue(try displayRGBOnWhite(clamped, 43, 27).allSatisfy { $0 > 0.9 }, "Clamp repeated a positive texture tile")
    }
    func testTextureBrushWorldAndDoNotTransformMappingsKeepAlphaAndRegionFills() throws {
        let world = try image("plus-texture-world.emf"), device = try image("plus-texture-device.emf")
        // W*B maps source texel centers through(16,0,0,8,20,12),
        // whereas DoNotTransform keeps B=(8,0,0,8,8,8). Sample each
        // mapping near its actual source texel center, not at the red/green
        // transition. At x43 normal playback is green, device playback red;
        // their y centers differ because only normal playback includes W.
        try primary(world, 0, 27, 15); try primary(device, 1, 35, 11)
        try primary(world, 1, 43, 15); try primary(device, 0, 43, 11)
        XCTAssertTrue(try displayRGBOnWhite(world, 90, 15).allSatisfy { $0 > 0.9 }, "Texture escaped transformed fill geometry")
        let alpha = try image("plus-texture-alpha.emf"), color = try displayRGBOnWhite(alpha, 20, 20)
        XCTAssertGreaterThan(color[0], 0.9)
        for channel in [1, 2] { XCTAssertGreaterThan(color[channel], 0.35); XCTAssertLessThan(color[channel], 0.7) }
        let region = try image("plus-region-texture.emf")
        try primary(region, 0, 27, 27); try primary(region, 1, 35, 27); try primary(region, 2, 27, 35)
        XCTAssertTrue(try displayRGBOnWhite(region, 80, 50).allSatisfy { $0 > 0.9 }, "Texture region painted its bounding box")
        let hatch = try image("plus-region-hatch.emf")
        XCTAssertTrue(try displayRGBOnWhite(hatch, 28, 28).allSatisfy { $0 > 0.9 }, "Hatch FillRegion discarded its excluded hole")
        let samples = try (10..<18).map { try displayRGBOnWhite(hatch, 16, $0) }
        XCTAssertTrue(samples.contains { $0[0] > 0.8 && $0[2] < 0.2 })
        XCTAssertTrue(samples.contains { $0[2] > 0.8 && $0[0] < 0.2 })
    }
    func testRawIndexedBitOrderPaletteAlphaAndSignedPaddedRows() throws {
        for sign in ["positive","negative"] {
            for bits in [1,4,8] {
                let profile=rawBitmapProfile("indexed\(bits)-\(sign)")
                let old=bits==1 ? [(8,12),(16,12),(72,12),(8,28),(16,28)]:[(12,12),(28,12),(44,12),(12,28),(44,28)]
                let centers=bits==1 ? [(4,4),(12,4),(68,4),(4,20),(12,20)]:[(4,4),(20,4),(36,4),(4,20),(36,20)]
                try ordinaryBitmapSamples("plus-raw-indexed\(bits)-\(sign).emf",width:profile.width,height:profile.height,texels:profile.texels,matrix:[bits==1 ? 8:16,0,0,16,4,4],points:old+centers,white:true)
            }
        }
        for name in ["indexed-alpha","indexed-alpha-unflagged"] {
            let profile=rawBitmapProfile(name)
            let value=try ordinaryBitmapSamples("plus-raw-\(name).emf",width:3,height:2,texels:profile.texels,matrix:[16,0,0,16,4,4],points:[(12,12),(44,12),(4,4),(20,4),(36,4)],white:true)
            try halfAlphaRed("plus-raw-\(name).emf")
            try assertRecordedWhiteBackground(value,name:"plus-raw-\(name).emf",36,4)
        }
        let gray=rawBitmapProfile("indexed-gray")
        try ordinaryBitmapSamples("plus-raw-indexed-gray.emf",width:3,height:2,texels:gray.texels,matrix:[16,0,0,16,4,4],points:[(12,12),(4,4),(20,4),(36,4)],white:true)
        let halftone=rawBitmapProfile("indexed-halftone")
        try ordinaryBitmapSamples("plus-raw-indexed-halftone.emf",width:3,height:2,texels:halftone.texels,matrix:[16,0,0,16,4,4],points:[(12,12),(28,12),(44,12),(4,4),(20,4),(36,4)],white:true)
    }
    func testRaw16BitMasksAlphaAndRetained24And32BitFormats() throws {
        for sign in ["positive","negative"] {
            for format in ["rgb555","rgb565","rgb24","rgb32"] {
                let profile=rawBitmapProfile("\(format)-\(sign)")
                try ordinaryBitmapSamples("plus-raw-\(format)-\(sign).emf",width:3,height:2,texels:profile.texels,matrix:[16,0,0,16,4,4],points:[(12,12),(28,12),(44,12),(12,28),(28,28),(44,28),(4,4),(20,4),(36,4),(4,20),(20,20),(36,20)],white:true)
            }
            let profile=rawBitmapProfile("argb1555-\(sign)")
            let alpha=try ordinaryBitmapSamples("plus-raw-argb1555-\(sign).emf",width:3,height:2,texels:profile.texels,matrix:[16,0,0,16,4,4],points:[(12,12),(28,12),(28,28),(44,12),(12,28),(4,4),(20,4),(20,20),(36,4),(4,20)],white:true)
            for point in [(36,4),(4,20)] {try assertRecordedWhiteBackground(alpha,name:"plus-raw-argb1555-\(sign).emf",point.0,point.1)}
            for format in ["argb32","pargb32"] {
                let profile=rawBitmapProfile("\(format)-\(sign)")
                let retained=try ordinaryBitmapSamples("plus-raw-\(format)-\(sign).emf",width:3,height:2,texels:profile.texels,matrix:[16,0,0,16,4,4],points:[(12,12),(28,12),(28,28),(44,12),(4,4),(20,4),(20,20),(36,4)],white:true)
                try halfAlphaRed("plus-raw-\(format)-\(sign).emf")
                try assertRecordedWhiteBackground(retained,name:"plus-raw-\(format)-\(sign).emf",36,4)
            }
        }
        for (name,expected) in [("rgb555-mid",[24,90,206]),("rgb565-mid",[57,69,189])] {
            let actual=try displayRGBOnWhite(image("plus-raw-\(name).emf"),12,12)
            for channel in 0..<3{XCTAssertEqual(actual[channel],CGFloat(expected[channel])/255,accuracy:0.015,"16-bit channels were not expanded independently")}
        }
    }
    func testIndexedAnd16BitTextureBrushesMatchIndependentlyCheckedImageColors() throws {
        for name in ["indexed1-positive","indexed4-negative","indexed8-positive","rgb555-negative","rgb565-positive","argb1555-negative","indexed-alpha"] {
            let profile=rawBitmapProfile(name),sx=profile.width==9 ? 8.0:16.0
            let points=profile.width==9 ? [(8,12),(16,12),(72,12),(8,28),(16,28)]:[(12,12),(28,12),(44,12),(12,28),(28,28),(44,28)]
            // Ordinary image and texture have distinct captured sampling phases.
            // Require the same literal source colors through each actual map,
            // rather than forcing unequal device samples to look identical.
            try ordinaryBitmapSamples("plus-raw-\(name).emf",width:profile.width,height:profile.height,texels:profile.texels,matrix:[sx,0,0,16,4,4],points:points,white:true)
            let texture=try ordinaryBitmapSamples("plus-raw-texture-\(name).emf",width:profile.width,height:profile.height,texels:profile.texels,matrix:[sx,0,0,16,4+sx/2-0.5,11.5],points:points,white:true,compositedPaint:true)
            XCTAssertTrue(try displayRGBOnWhite(texture,80,48).allSatisfy{$0>0.95},"Clamp repeated raw image beyond its tile")
        }
    }
    func testMalformedIndexedPalettes16BitStridesAndRawSizesRefuseRendering() throws {
        let names=["palette-flags","palette-zero","palette-gray","palette-count","palette-truncated","palette-index","palette-index8","indexed-stride","indexed-unaligned-stride","indexed-truncated","indexed-trailing","rgb16-stride","rgb16-truncated","rgb16-min-stride","raw-size","texture-palette-flags","texture-palette-index8","texture-rgb16-truncated"]
        for suffix in names {
            let name="unsupported-raw-"+suffix+".emf",bytes=try data(name)
            XCTAssertThrowsError(try MetafileImageDecoder.convert(bytes),name)
            XCTAssertNil(ComparisonImage(bytes:bytes),name)
            XCTAssertEqual(try data(name),bytes,"Refused image changed source bytes")
        }
    }
    func testMalformedRegionAndPatternObjectsRefuseSuccessfulBlankOrApproximation() throws {
        for name in ["unsupported-region-work-budget.emf", "unsupported-region-brush-id.emf", "unsupported-region-path-flags.emf", "unsupported-region-count.emf", "unsupported-region-trailing.emf", "unsupported-region-path-length.emf", "unsupported-region-depth.emf", "unsupported-region-id.emf", "unsupported-region-clip-mode.emf", "unsupported-hatch-style.emf", "unsupported-texture-flags.emf", "unsupported-texture-wrap.emf", "unsupported-texture-truncated.emf", "unsupported-texture-image.emf"] {
            XCTAssertThrowsError(try MetafileImageDecoder.convert(data(name)), name)
            XCTAssertNil(ComparisonImage(bytes: try data(name)), name)
        }
    }
    func testHistoricalTextureTileBudgetUsesBoundedWrappedSampling() throws {
        let name="unsupported-texture-tile-budget.emf",source=try data(name)
        XCTAssertEqual(SHA256.hash(data:source).map{String(format:"%02x",$0)}.joined(),"003aede24432cfa122a74ddf167db09bea33de7f4a36298c6b17f52b80689c68")
        let rendered=try rawDecodedPixels(try image(name))
        XCTAssertEqual(rendered.width,97);XCTAssertEqual(rendered.height,65)
        // Independent original source bytes: generate.py's opaque LCG PNG.
        // The decoded Float32 .01 brush scale maps these interior centers to
        // (100*x+49.5,100*y+49.5). Rounding error is <1/4096 texel here,
        // so each bilinear sample has four exactly equal Q11 weights.
        let prefix=Data([2,16,192,219,2,0,0,0,2,0,0,0,0,0,0,0])
        let transform=try XCTUnwrap(source.range(of:prefix)).upperBound
        let bits=(0..<4).reduce(UInt32(0)){$0 | UInt32(source[transform+$1]) << UInt32($1*8)}
        let scale=Double(Float(bitPattern:bits))
        XCTAssertEqual(scale,0.009999999776482582)
        var noise=[UInt8](),state:UInt32=0x74757274
        for _ in 0..<(128*128) {
            for _ in 0..<3 {state=1664525 &* state &+ 1013904223;noise.append(UInt8(state>>24))}
        }
        for y in 1...4 {for x in 1...4 {
            let u=(Double(x)+0.5)/scale-0.5,v=(Double(y)+0.5)/scale-0.5
            XCTAssertLessThan(abs(u-floor(u)-0.5),1.0/4096);XCTAssertLessThan(abs(v-floor(v)-0.5),1.0/4096)
            let sx=Int(floor(u))%128,sy=Int(floor(v))%128
            var expected=[UInt8]()
            for channel in 0..<3 {
                var total=0
                for dy in 0...1 {for dx in 0...1 {total += Int(noise[(((sy+dy)%128)*128+(sx+dx)%128)*3+channel])}}
                expected.append(UInt8((total+2)/4))
            }
            expected.append(255)
            XCTAssertEqual(rendered.pixel(x,y),expected,"Wrapped noise texture at \(x),\(y)")
        }}
        XCTAssertEqual(try data(name),source,"Bounded sampling changed historical source bytes")
    }
    func testMalformedAndUnsupportedPaintingFailInsteadOfSuccessfulBlank() throws {
        for name in ["unsupported-region.emf", "unsupported-image-wrap.emf", "unsupported-image-attribute-type.emf", "unsupported-gradient-stops.emf", "unsupported-gradient-canonical-precision.emf"] {
            XCTAssertThrowsError(try MetafileImageDecoder.convert(data(name)),name)
            XCTAssertNil(ComparisonImage(bytes: try data(name)),name)
        }
        var truncated = try data("plus-transform.emf");truncated.removeLast()
        XCTAssertThrowsError(try MetafileImageDecoder.convert(truncated),"truncated plus-transform.emf")
        var malformed = try data("classic-vector.emf");malformed.replaceSubrange(92..<96,with:[0xff,0xff,0xff,0x7f])
        XCTAssertThrowsError(try MetafileImageDecoder.convert(malformed),"invalid classic-vector.emf record extent")
        XCTAssertNil(try MetafileImageDecoder.convert(Data("ordinary text".utf8)),"unrecognized ordinary text")
    }

    func testRecordedImageInterpolationModesStateAndAffinePixels() throws {
        let directory=fixtures.appendingPathComponent("Interpolation")
        let manifest=try XCTUnwrap(JSONSerialization.jsonObject(with:Data(contentsOf:directory.appendingPathComponent("native-reference.json"))) as? [String:Any])
        let cases=try XCTUnwrap(manifest["cases"] as? [[String:Any]])
        XCTAssertEqual(cases.count,21,"Keep mode aliases, state, crop/wrap/clamp, affine, alpha, clip and SourceCopy controls")
        var decoded=[String:PenPixels]()
        for item in cases {
            let name=try XCTUnwrap(item["file"] as? String),url=directory.appendingPathComponent(name)
            let source=try Data(contentsOf:url),hash=SHA256.hash(data:source).map{String(format:"%02x",$0)}.joined()
            XCTAssertEqual(hash,item["sourceSHA256"] as? String,name)
            let pixels=try rawDecodedPixels(try XCTUnwrap(ComparisonImage(bytes:source),name))
            XCTAssertEqual(pixels.width,item["width"] as? Int,name);XCTAssertEqual(pixels.height,item["height"] as? Int,name)
            let samples=try XCTUnwrap(item["samples"] as? [[String:Any]],name)
            XCTAssertGreaterThanOrEqual(samples.count,4,"Independent samples missing for "+name)
            for sample in samples {
                let x=try XCTUnwrap(sample["x"] as? Int),y=try XCTUnwrap(sample["y"] as? Int)
                let expected=try XCTUnwrap(sample["rgba"] as? [Int]),tolerance=try XCTUnwrap(sample["tolerance"] as? Int)
                XCTAssertEqual(expected.count,4);XCTAssertLessThanOrEqual(tolerance,2)
                let actual=pixels.pixel(x,y)
                for channel in 0..<4 {XCTAssertLessThanOrEqual(abs(Int(actual[channel])-expected[channel]),tolerance,"\(name) at \(x),\(y), channel\(channel)")}
            }
            XCTAssertEqual(try Data(contentsOf:url),source,"Interpolation changed source document "+name)
            decoded[name]=pixels
        }
        let nearest=try XCTUnwrap(decoded["nearest.emf"]),bilinear=try XCTUnwrap(decoded["bilinear.emf"])
        XCTAssertNotEqual(nearest.bytes,bilinear.bytes,"Recorded modes must change actual pixels")
        XCTAssertEqual(try XCTUnwrap(decoded["bilinear-default.emf"]).bytes,bilinear.bytes)
        XCTAssertEqual(try XCTUnwrap(decoded["implicit-default.emf"]).bytes,bilinear.bytes)
        XCTAssertEqual(try XCTUnwrap(decoded["bilinear-low.emf"]).bytes,bilinear.bytes,"Native recorded LowQuality alias")
        XCTAssertEqual(try XCTUnwrap(decoded["nearest-reserved-flags.emf"]).bytes,nearest.bytes)
    }

    func testHistoricalImageTileBudgetUsesBoundedWrappedSampling() throws {
        let name="unsupported-image-tile-budget.emf",source=try data(name)
        XCTAssertEqual(SHA256.hash(data:source).map{String(format:"%02x",$0)}.joined(),"46b86164a30f47d16712bc56bc4b036303001590469d24a3c92274f8256b06cd")
        let rendered=try rawDecodedPixels(try image(name));XCTAssertEqual(rendered.width,97);XCTAssertEqual(rendered.height,65)
        // The original wire maps source(0,0,12800,12800) to device(0,0,96,64)
        // using Tile. At x=3n,y=m the independent mathematical source point is
        // exactly(400n,200m); no source bitmap is expanded to that virtual size.
        // Recreate only the authored 128x128 source's LCG, not the sampler.
        var noise=[UInt8](),state:UInt32=0x74757274
        for _ in 0..<(128*128) {for _ in 0..<3 {state=1664525 &* state &+ 1013904223;noise.append(UInt8(state>>24))}}
        for n in 1...4 {for y in 1...4 {
            let x=3*n,offset=((200*y)%128*128+(400*n)%128)*3
            let expected=Array(noise[offset..<offset+3])+[255],actual=rendered.pixel(x,y)
            for channel in 0..<4 {XCTAssertLessThanOrEqual(abs(Int(actual[channel])-Int(expected[channel])),1,"Bounded image Tile at \(x),\(y), channel\(channel)")}
        }}
        XCTAssertEqual(try data(name),source,"Interpolation changed historical source bytes")
    }

    func testMalformedAndUnsupportedRecordedImageInterpolationRefusesPartialPaint() throws {
        let directory=fixtures.appendingPathComponent("Interpolation")
        let manifest=try XCTUnwrap(JSONSerialization.jsonObject(with:Data(contentsOf:directory.appendingPathComponent("native-reference.json"))) as? [String:Any])
        let names=try XCTUnwrap(manifest["refused"] as? [String]);XCTAssertEqual(Set(names),Set(["refused-mode-8.emf","refused-mode-255.emf","refused-body.emf","refused-late-body.emf"]))
        for name in names {
            let url=directory.appendingPathComponent(name),source=try Data(contentsOf:url)
            XCTAssertThrowsError(try MetafileImageDecoder.convert(source),name)
            XCTAssertNil(ComparisonImage(bytes:source),"Unsupported interpolation returned earlier paint: "+name)
            XCTAssertEqual(try Data(contentsOf:url),source,name)
        }
    }
    func testRecordedImageInterpolationMatchesIndependentWindowsPictureRGBA() throws {
        let directory=fixtures.appendingPathComponent("Interpolation/Windows")
        let manifest=try XCTUnwrap(JSONSerialization.jsonObject(with:Data(contentsOf:directory.appendingPathComponent("manifest.json"))) as? [String:Any])
        let cases=try XCTUnwrap(manifest["cases"] as? [[String:Any]])
        let width=try XCTUnwrap(manifest["width"] as? Int),height=try XCTUnwrap(manifest["height"] as? Int)
        XCTAssertEqual(width,32);XCTAssertEqual(height,24);XCTAssertEqual(cases.count,304)
        func sha(_ data:Data)->String {SHA256.hash(data:data).map{String(format:"%02x",$0)}.joined()}
        for item in cases {
            let name=try XCTUnwrap(item["name"] as? String)
            let url=directory.appendingPathComponent(try XCTUnwrap(item["file"] as? String)),source=try Data(contentsOf:url)
            let reference=try Data(contentsOf:directory.appendingPathComponent(try XCTUnwrap(item["expectedPicture"] as? String)))
            XCTAssertEqual(sha(source),item["emf_sha256"] as? String,name);XCTAssertEqual(sha(reference),item["picture_sha256"] as? String,name)
            XCTAssertEqual(reference.count,width*height*4,name)
            let actual=try rawDecodedPixels(try XCTUnwrap(ComparisonImage(bytes:source),name))
            XCTAssertEqual(actual.width,width,name);XCTAssertEqual(actual.height,height,name)
            guard actual.width==width,actual.height==height,reference.count==actual.bytes.count else {continue}
            // ComparisonImage is the file-backed Picture consumer. Its stored
            // oracle remains separate from direct Metafile/Graphics playback.
            // Windows stores complete straight GetPixel RGBA. Normalize only
            // the comparison representation to our actual premultiplied sRGB
            // display buffer, without cropping, painting or changing references.
            var failures=0,first="",maximum=0
            for offset in stride(from:0,to:reference.count,by:4) {
                let alpha=Int(reference[offset+3])
                for channel in 0..<4 {
                    let expected=channel==3 ? alpha:(Int(reference[offset+channel])*alpha+127)/255
                    let difference=abs(Int(actual.bytes[offset+channel])-expected)
                    maximum=max(maximum,difference)
                    if difference>2 {
                        failures+=1
                        if first.isEmpty {first="pixel\(offset/4%width),\(offset/4/width) channel\(channel): \(actual.bytes[offset+channel]) expected\(expected)"}
                    }
                }
            }
            XCTAssertEqual(failures,0,"\(name): \(failures) channels differ, max\(maximum); first \(first)")
            XCTAssertEqual(try Data(contentsOf:url),source,"Native reference render changed original EMF "+name)
        }
    }
    func testHighQualityRecordedInterpolationMatchesIndependentWindowsPictureRGBA() throws {
        let directory=fixtures.appendingPathComponent("Interpolation/HighQuality")
        let manifest=try XCTUnwrap(JSONSerialization.jsonObject(with:Data(contentsOf:directory.appendingPathComponent("manifest.json"))) as? [String:Any])
        let cases=try XCTUnwrap(manifest["cases"] as? [[String:Any]])
        XCTAssertEqual(cases.count,manifest["completedCaseCount"] as? Int)
        XCTAssertEqual(cases.count,488,"Keep all480 successful native/raw scenes and8 original/control status receipts")
        XCTAssertEqual(cases.filter{($0["pictureStatus"] as? Int)==0}.count,480)
        var originalModes=Set<Int>()
        func sha(_ bytes:Data)->String {SHA256.hash(data:bytes).map{String(format:"%02x",$0)}.joined()}
        for item in cases {
            let name=try XCTUnwrap(item["name"] as? String),width=try XCTUnwrap(item["width"] as? Int),height=try XCTUnwrap(item["height"] as? Int)
            let url=directory.appendingPathComponent(try XCTUnwrap(item["file"] as? String)),source=try Data(contentsOf:url)
            XCTAssertEqual(sha(source),item["emf_sha256"] as? String,name)
            if let historical=item["historicalFixture"] as? String {
                XCTAssertEqual(source,try Data(contentsOf:directory.appendingPathComponent(historical)),"Keep the original formerly-refused valid-mode bytes")
                originalModes.insert(try XCTUnwrap(item["mode"] as? Int))
            }
            for consumer in ["Natural","Picture"] {
                let status=try XCTUnwrap(item[consumer.lowercased()+"Status"] as? Int)
                if status != 0 {XCTAssertNil(item["expected"+consumer],"Failed Windows playback has no pixel oracle");continue}
                let reference=try Data(contentsOf:directory.appendingPathComponent(try XCTUnwrap(item["expected"+consumer] as? String)))
                XCTAssertEqual(sha(reference),item[consumer.lowercased()+"_sha256"] as? String,name)
                XCTAssertEqual(reference.count,width*height*4,name)
            }
            guard try XCTUnwrap(item["pictureStatus"] as? Int)==0 else{continue}
            let reference=try Data(contentsOf:directory.appendingPathComponent(try XCTUnwrap(item["expectedPicture"] as? String)))
            let actual=try rawDecodedPixels(try XCTUnwrap(ComparisonImage(bytes:source),name))
            XCTAssertEqual(actual.width,width,name);XCTAssertEqual(actual.height,height,name)
            guard actual.width==width,actual.height==height,actual.bytes.count==reference.count else{continue}
            var failures=0,maximum=0,first=""
            for offset in stride(from:0,to:reference.count,by:4) {
                let alpha=Int(reference[offset+3])
                for channel in 0..<4 {
                    // Only normalize Windows straight RGBA to the inspection
                    // buffer's associated representation. No oracle is rendered,
                    // cropped, rescaled, matted or rewritten by TurtleGit.
                    let expected=channel==3 ? alpha:(Int(reference[offset+channel])*alpha+127)/255
                    let delta=abs(Int(actual.bytes[offset+channel])-expected)
                    maximum=max(maximum,delta)
                    if delta>2 {failures += 1;if first.isEmpty {first="pixel\(offset/4%width),\(offset/4/width) channel\(channel): \(actual.bytes[offset+channel]) expected\(expected)"}}
                }
            }
            XCTAssertEqual(failures,0,"\(name): \(failures) channels differ, max\(maximum); first \(first)")
            XCTAssertEqual(try Data(contentsOf:url),source,"High-quality interpolation rewrote original EMF: "+name)
        }
        XCTAssertEqual(originalModes,Set([2,4,6,7]),"Keep every original valid-enum input with its actual per-consumer Windows status")
        let authored=try XCTUnwrap(JSONSerialization.jsonObject(with:Data(contentsOf:fixtures.appendingPathComponent("Interpolation/native-reference.json"))) as? [String:Any])
        XCTAssertEqual(Set(try XCTUnwrap(authored["windowsRejectedInputs"] as? [String])),Set([2,4,6,7].map{"refused-mode-\($0).emf"}))
        // Neither native consumer produced pixels for these synthetic original
        // files or their mode0 controls. Their checked rejection statuses are
        // evidence, not an asserted Mac render-success or pixel policy.
    }
    func testImageEffectFlagWithoutSerializedEffectUsesNativeOrdinaryImageFallback() throws {
        // Historical filename retained byte-for-byte. Actual Windows playback
        // accepts E without a pending serialized effect and draws the source.
        let bytes=try data("unsupported-image-effect.emf")
        try ordinaryBitmapSamples("unsupported-image-effect.emf",width:2,height:2,texels:bitmapQuad,matrix:[16,0,0,16,8,8],points:[(16,16),(32,16),(16,32),(8,8),(24,8),(8,24)])
        XCTAssertEqual(try data("unsupported-image-effect.emf"),bytes)
    }
    func testLargeOffsetDistortedGradientUsesGeneralBoundaryAndTranslatedControl()throws {
        let names=["plus-gradient-large-offset-distorted.emf","plus-gradient-translated-distorted.emf","plus-gradient-translated-unshifted.emf"]
        let originals=try names.map{try data($0)}
        XCTAssertEqual(SHA256.hash(data:originals[0]).map{String(format:"%02x",$0)}.joined(),"dac9ffe587ce0ea4a0a007b1bc16bb515fa4f3f54f3136c2b54e482f51dd2a12","Former unsupported-gradient-precision bytes must remain exact")
        func pixels(_ value:ComparisonImage,_ name:String)throws->[UInt8] {
            let cropped=try interior(value,width:96,height:64,name:name)
            var bytes=[UInt8](repeating:0,count:96*64*4)
            try bytes.withUnsafeMutableBytes {storage in
                let context=try XCTUnwrap(CGContext(data:storage.baseAddress,width:96,height:64,bitsPerComponent:8,bytesPerRow:96*4,space:try XCTUnwrap(CGColorSpace(name:CGColorSpace.sRGB)),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue|CGBitmapInfo.byteOrder32Big.rawValue))
                context.interpolationQuality = .none;context.draw(cropped,in:CGRect(x:0,y:0,width:96,height:64))
            }
            return bytes
        }
        var rendered=[[UInt8]]()
        for (index,name) in names.enumerated() {
            let svg=String(decoding:try XCTUnwrap(MetafileImageDecoder.convert(originals[index]),name),as:UTF8.self)
            XCTAssertFalse(svg.contains("radialGradient"),"General cubic must not become an analytic ellipse: "+name)
            XCTAssertTrue(svg.contains("data:image/png;base64,"),"General boundary must retain its intrinsic raster: "+name)
            let value=try XCTUnwrap(ComparisonImage(bytes:originals[index]),name)
            rendered.append(try pixels(value,name))
            XCTAssertEqual(try data(name),originals[index],"Rendering changed source bytes: "+name)
        }
        let large=rendered[0],translated=rendered[1],unshifted=rendered[2]
        // The small control translates decoded Float32 coordinates and
        // conjugates the actual Float32 world matrix. Only its final translation
        // rounds again (below 0.000002 device pixels), permitting one byte of
        // color quantization, never a rescale or a different boundary.
        let translationDifference=zip(large,translated).map{abs(Int($0.0)-Int($0.1))}.max() ?? 0
        XCTAssertLessThanOrEqual(translationDifference,1,"Large coordinates changed the equivalent translated geometry/color")
        var red=0,blue=0,distortionDifference=0
        for pixel in 0..<(96*64) {
            let offset=pixel*4
            if Int(large[offset])>Int(large[offset+2])+32 {red += 1}
            if Int(large[offset+2])>Int(large[offset])+32 {blue += 1}
            for channel in 0..<3 {distortionDifference=max(distortionDifference,abs(Int(translated[offset+channel])-Int(unshifted[offset+channel])))}
        }
        XCTAssertGreaterThan(red,0,"Supported curve returned blank/no center color")
        XCTAssertGreaterThan(blue,0,"Supported curve lost surrounding color")
        XCTAssertGreaterThan(distortionDifference,2,"The authored control displacement was replaced by the unshifted ellipse-like boundary")
    }
    func testOutputRejectsExternalResourcesScriptsEntitiesAndOversizedDimensions() throws {
        for text in [
            "<svg xmlns=\"http://www.w3.org/2000/svg\"><script>alert(1)</script></svg>",
            "<svg xmlns=\"http://www.w3.org/2000/svg\"><image href=\"file:///etc/passwd\"/></svg>",
            "<!DOCTYPE svg [<!ENTITY x SYSTEM 'https://invalid.example/'>]><svg>&x;</svg>",
            "<svg xmlns=\"http://www.w3.org/2000/svg\"><rect style=\"fill:url(https://invalid.example/)\"/></svg>"
        ] { XCTAssertThrowsError(try MetafileImageDecoder.validateSVG(Data(text.utf8))) }
        var huge = try data("classic-vector.emf")
        // Enormous physical frame while device DPI remains valid.
        huge.replaceSubrange(32..<36,with:[0xff,0xff,0xff,0x7f])
        XCTAssertThrowsError(try MetafileImageDecoder.convert(huge))
    }
    private func stalledHelper(_ directory: URL) throws -> (URL,URL) {
        let helper=directory.appendingPathComponent("owned-helper"),marker=directory.appendingPathComponent("pids")
        let script="#!/bin/sh\n/bin/sleep 60 &\nchild=$!\nprintf '%s %s' \"$$\" \"$child\" > '\(marker.path)'\ntrap 'kill \"$child\" 2>/dev/null; wait \"$child\" 2>/dev/null; exit 143' TERM INT\nwait \"$child\"\n"
        try Data(script.utf8).write(to:helper);try FileManager.default.setAttributes([.posixPermissions:0o700],ofItemAtPath:helper.path)
        return(helper,marker)
    }
    private func assertReaped(_ marker: URL, file: StaticString = #filePath, line: UInt = #line) throws {
        let pids=try String(contentsOf:marker).split(separator:" ").compactMap {Int32($0)}
        XCTAssertEqual(pids.count,2,file:file,line:line)
        for pid in pids {let status=kill(pid,0),code=errno;XCTAssertEqual(status,-1,"Owned metafile helper survived",file:file,line:line);XCTAssertEqual(code,ESRCH,file:file,line:line)}
    }
    func testOwnedHelperCancellationAndDeadlineReapBothProcessGroupMembers() async throws {
        let directory=FileManager.default.temporaryDirectory.appendingPathComponent("TurtleGitMetafileTests-"+UUID().uuidString)
        try FileManager.default.createDirectory(at:directory,withIntermediateDirectories:true)
        defer {try? FileManager.default.removeItem(at:directory)}
        let bytes=try data("classic-vector.emf")
        let (helper,marker)=try stalledHelper(directory),token=OperationCancellation()
        let work=Task.detached {try MetafileImageDecoder.convert(bytes,executable:helper,cancellation:token)}
        for _ in 0..<500 where !FileManager.default.fileExists(atPath:marker.path) {try await Task.sleep(nanoseconds:10_000_000)}
        token.cancel()
        do {_ = try await work.value;XCTFail("Cancellation was accepted as an image")}catch {}
        try assertReaped(marker)
        try FileManager.default.removeItem(at:marker)
        XCTAssertThrowsError(try MetafileImageDecoder.convert(bytes,executable:helper,timeout:0.5)) {error in
            guard let failure=error as? MetafileImageFailure, case .timedOut = failure else {return XCTFail("Expected decoder deadline, got \(error)")}
        }
        try assertReaped(marker)
    }
    private struct TextInk {
        let width:Int,height:Int,points:Set<Int>
        var bounds:CGRect? {
            guard !points.isEmpty else{return nil}
            let xs=points.map{$0%width},ys=points.map{$0/width}
            return CGRect(x:xs.min()!,y:ys.min()!,width:xs.max()!-xs.min()!+1,height:ys.max()!-ys.min()!+1)
        }
        var normalized:Set<Int> {
            guard let bounds else{return []}
            return Set(points.map{($0/width-Int(bounds.minY))*width+$0%width-Int(bounds.minX)})
        }
        var columnRuns:[CGRect] {
            let columns=Set(points.map{$0%width}).sorted();var groups:[[Int]]=[]
            for x in columns{if let last=groups.last?.last,x==last+1{groups[groups.count-1].append(x)}else{groups.append([x])}}
            return groups.map{group in
                let values=points.filter{group.contains($0%width)},ys=values.map{$0/width}
                return CGRect(x:group.first!,y:ys.min()!,width:group.count,height:ys.max()!-ys.min()!+1)
            }
        }
    }
    /// Pixel geometry is measured from actual final output, independently of the
    /// CoreText layout bridge. No native glyph-path/bounds API is used as oracle.
    /// Glyph geometry is measured on an explicit white display surface, independently of file alpha.
    private func displayTextInkOnWhite(_ name:String,colored:Bool=false,prefix:String="plus-formatted-",inkThreshold:UInt8=128)throws->TextInk {
        let value=try image(prefix+name+".emf"),width=240,height=180
        let cropped=try interior(value,width:width,height:height,emf:prefix != "windows-formatted-",name:name)
        var bytes=[UInt8](repeating:0,count:width*height*4)
        try bytes.withUnsafeMutableBytes{storage in
            let context=try XCTUnwrap(CGContext(data:storage.baseAddress,width:width,height:height,bitsPerComponent:8,bytesPerRow:width*4,space:try XCTUnwrap(CGColorSpace(name:CGColorSpace.sRGB)),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue|CGBitmapInfo.byteOrder32Big.rawValue))
            context.setFillColor(CGColor(gray:1,alpha:1));context.fill(CGRect(x:0,y:0,width:width,height:height))
            context.interpolationQuality = .none;context.draw(cropped,in:CGRect(x:0,y:0,width:width,height:height))
        }
        let points=Set((0..<(width*height)).filter{let offset=$0*4;return bytes[offset+3]>128 && (colored ? bytes[offset+1]<inkThreshold : bytes[offset]<inkThreshold && bytes[offset+1]<inkThreshold && bytes[offset+2]<inkThreshold)})
        return TextInk(width:width,height:height,points:points)
    }
    func testFormattedTextTabsFirstOffsetAndTrackingHaveIndependentPixelGeometry()throws{
        let control=try displayTextInkOnWhite("tab-control"),tabs=try displayTextInkOnWhite("tabs"),offset=try displayTextInkOnWhite("tabs-offset")
        XCTAssertEqual(control.columnRuns.count,2);XCTAssertEqual(tabs.columnRuns.count,2);XCTAssertEqual(offset.columnRuns.count,2)
        guard control.columnRuns.count==2,tabs.columnRuns.count==2,offset.columnRuns.count==2 else{return}
        XCTAssertEqual(tabs.columnRuns[0].minX,control.columnRuns[0].minX,accuracy:1)
        XCTAssertEqual(offset.columnRuns[0].minX,tabs.columnRuns[0].minX,accuracy:1)
        XCTAssertGreaterThan(tabs.columnRuns[1].minX,control.columnRuns[1].minX+8,"Tab was drawn as a space/control glyph")
        XCTAssertEqual(offset.columnRuns[1].minX-tabs.columnRuns[1].minX,12,accuracy:1,"FirstTabOffset did not shift the first tab in page units")
        let continuation=try displayTextInkOnWhite("tabs-native-continuation").columnRuns
        XCTAssertEqual(continuation.count,4)
        if continuation.count==4 {
            XCTAssertEqual(continuation[1].minX-tabs.columnRuns[1].minX,12,accuracy:1)
            XCTAssertEqual(continuation[2].minX-continuation[1].minX,32,accuracy:1,"Native final-tab interval continuation changed phase")
            XCTAssertEqual(continuation[3].minX-continuation[2].minX,32,accuracy:1)
        }
        let baseline=try displayTextInkOnWhite("baseline"),tracked=try displayTextInkOnWhite("tracking")
        XCTAssertEqual(try displayTextInkOnWhite("ranges-metadata").points,baseline.points,"Character-range metadata changed DrawString paint")
        XCTAssertEqual(try displayTextInkOnWhite("lcid-bypass").points,baseline.points,"English LCID/BypassGDI changed the ordinary Latin glyph layout")
        XCTAssertGreaterThan(try XCTUnwrap(tracked.bounds).width,try XCTUnwrap(baseline.bounds).width*1.25)
        XCTAssertGreaterThan(tracked.points.count,Int(Double(baseline.points.count)*0.8));XCTAssertLessThan(tracked.points.count,Int(Double(baseline.points.count)*1.2),"Tracking scaled glyph shapes instead of their advances")
    }
    func testFormattedTextBidiVerticalAndLineAlignmentPaintPositionedOutlines()throws{
        let ltr=try displayTextInkOnWhite("ltr"),rtl=try displayTextInkOnWhite("rtl"),a=try XCTUnwrap(ltr.bounds),b=try XCTUnwrap(rtl.bounds)
        XCTAssertGreaterThan(b.minX,a.minX+80,"RTL near alignment did not use the right edge")
        XCTAssertEqual(a.width,b.width,accuracy:8);XCTAssertNotEqual(ltr.normalized,rtl.normalized,"Mixed Hebrew/numeric bidi order was not shaped")
        let horizontal=try XCTUnwrap(displayTextInkOnWhite("horizontal").bounds),vertical=try XCTUnwrap(displayTextInkOnWhite("vertical").bounds)
        XCTAssertGreaterThan(horizontal.width,horizontal.height*1.5);XCTAssertGreaterThan(vertical.height,vertical.width*1.5)
        // In image coordinates a clockwise turn maps (x,y) to (h-1-y,x).
        // Compare real ink, not only aspect ratio, to reject upright stacks,
        // mirrored glyphs and the double-rotation error of vertical run matrices.
        let hInk=try displayTextInkOnWhite("horizontal"),vInk=try displayTextInkOnWhite("vertical")
        let rotated=Set(hInk.normalized.map{point in (point%hInk.width)*hInk.width+Int(horizontal.height)-1-point/hInk.width})
        var overlap=0
        for point in vInk.normalized {
            let x=point%vInk.width,y=point/vInk.width
            if (-1...1).contains(where:{dy in (-1...1).contains(where:{dx in rotated.contains((y+dy)*vInk.width+x+dx)})}){overlap+=1}
        }
        XCTAssertGreaterThan(Double(overlap)/Double(max(1,vInk.points.count)),0.85,"Vertical Latin ink was mirrored or rotated twice")
        let near=try XCTUnwrap(displayTextInkOnWhite("line-near").bounds),center=try XCTUnwrap(displayTextInkOnWhite("line-center").bounds),far=try XCTUnwrap(displayTextInkOnWhite("line-far").bounds)
        XCTAssertGreaterThan(center.minY,near.minY+35);XCTAssertGreaterThan(far.minY,center.minY+35)
        XCTAssertEqual(near.width,center.width,accuracy:1);XCTAssertEqual(near.width,far.width,accuracy:1)
        let pointNear=try displayTextInkOnWhite("point-near"),pointCenter=try displayTextInkOnWhite("point-center"),pointFar=try displayTextInkOnWhite("point-far")
        let pn=try XCTUnwrap(pointNear.bounds),pc=try XCTUnwrap(pointCenter.bounds),pf=try XCTUnwrap(pointFar.bounds)
        func sameTranslatedInk(_ lhs:TextInk,_ rhs:TextInk)->Bool {
            let target=rhs.normalized
            let matched=lhs.normalized.filter{point in
                (-1...1).contains{dy in (-1...1).contains{dx in target.contains(point+dy*lhs.width+dx)}}
            }.count
            return Double(matched)/Double(max(1,lhs.points.count))>0.95
        }
        XCTAssertTrue(sameTranslatedInk(pointNear,pointCenter));XCTAssertTrue(sameTranslatedInk(pointNear,pointFar))
        // Advance width includes glyph side bearings, so the full center/far
        // displacement is compared to visible ink with a two-pixel allowance.
        XCTAssertEqual(pn.minX-pf.minX,pn.width,accuracy:2)
        XCTAssertEqual(pn.minX-pc.minX,(pn.minX-pf.minX)/2,accuracy:2)
        XCTAssertGreaterThan(pn.minY-pf.minY,pn.height)
        XCTAssertEqual(pn.minY-pc.minY,(pn.minY-pf.minY)/2,accuracy:2)
        XCTAssertEqual(pn.width,pc.width,accuracy:1);XCTAssertEqual(pn.width,pf.width,accuracy:1)
        XCTAssertEqual(pn.height,pc.height,accuracy:1);XCTAssertEqual(pn.height,pf.height,accuracy:1)
        let shortNearInk=try displayTextInkOnWhite("short-cross-near"),shortCenterInk=try displayTextInkOnWhite("short-cross-center"),shortFarInk=try displayTextInkOnWhite("short-cross-far")
        XCTAssertTrue(sameTranslatedInk(pointNear,shortNearInk));XCTAssertTrue(sameTranslatedInk(pointNear,shortCenterInk));XCTAssertTrue(sameTranslatedInk(pointNear,shortFarInk))
        let shortNear=try XCTUnwrap(shortNearInk.bounds),shortCenter=try XCTUnwrap(shortCenterInk.bounds),shortFar=try XCTUnwrap(shortFarInk.bounds)
        XCTAssertEqual(shortNear.minY-shortFar.minY,pn.minY-pf.minY-6,accuracy:2)
        XCTAssertEqual(shortNear.minY-shortCenter.minY,(shortNear.minY-shortFar.minY)/2,accuracy:2)
        XCTAssertGreaterThan(shortNear.minY-shortFar.minY,4,"Oversized cross-axis text incorrectly clamped negative alignment")
        XCTAssertEqual(shortNear.minX,shortCenter.minX,accuracy:1);XCTAssertEqual(shortNear.minX,shortFar.minX,accuracy:1)
        let svg=String(decoding:try XCTUnwrap(MetafileImageDecoder.convert(data("plus-formatted-rtl.emf"))),as:UTF8.self)
        XCTAssertTrue(svg.contains("אבג 123") && svg.contains("Helvetica"));XCTAssertTrue(svg.contains("<desc>"));XCTAssertFalse(svg.contains("<text"),"Formatted text still delegates painting/layout to the SVG text engine")
        XCTAssertTrue(svg.contains("<path"));XCTAssertFalse(try displayTextInkOnWhite("surrogate-pair").points.isEmpty)
        let supplementary=String(decoding:try XCTUnwrap(MetafileImageDecoder.convert(data("plus-formatted-surrogate-pair.emf"))),as:UTF8.self)
        XCTAssertTrue(supplementary.contains("A𝐀B"),"Valid supplementary-plane UTF16 was lost from semantic text")
        let missing=try displayTextInkOnWhite("no-fallback"),substituted=try displayTextInkOnWhite("surrogate-pair")
        XCTAssertFalse(missing.points.isEmpty,"NoFontFallback omitted the requested font's missing-glyph outline")
        XCTAssertNotEqual(missing.normalized,substituted.normalized,"NoFontFallback silently retained the supplementary fallback font")
    }
    func testFormattedTextWrappingClipLineLimitAndTrimmingRemainVisible()throws{
        let nowrap=try XCTUnwrap(displayTextInkOnWhite("nowrap").bounds),wrap=try XCTUnwrap(displayTextInkOnWhite("wrap").bounds)
        XCTAssertGreaterThan(wrap.height,nowrap.height*2);XCTAssertLessThanOrEqual(wrap.maxX,93)
        let clipped=try XCTUnwrap(displayTextInkOnWhite("clip").bounds),unclipped=try XCTUnwrap(displayTextInkOnWhite("no-clip").bounds)
        XCTAssertLessThanOrEqual(clipped.maxX,72);XCTAssertGreaterThan(unclipped.maxX,100,"NoClip discarded glyph overhang outside the layout rectangle")
        XCTAssertFalse(try displayTextInkOnWhite("partial-line").points.isEmpty);XCTAssertTrue(try displayTextInkOnWhite("line-limit").points.isEmpty,"LineLimit painted a partial first line")
        let ellipsis=try displayTextInkOnWhite("ellipsis"),runs=ellipsis.columnRuns
        XCTAssertGreaterThan(runs.count,3)
        if runs.count>=3{
            let dots=Array(runs.suffix(3));XCTAssertTrue(dots.allSatisfy{$0.height<=5 && $0.width<=5},"Trimming did not paint three visible ellipsis dots")
            XCTAssertEqual(dots[0].maxY,dots[2].maxY,accuracy:1);XCTAssertLessThanOrEqual(try XCTUnwrap(ellipsis.bounds).maxX,102)
        }
        let trimmed=try displayTextInkOnWhite("path-trim"),tail=try displayTextInkOnWhite("path-tail"),trimBounds=try XCTUnwrap(trimmed.bounds),tailBounds=try XCTUnwrap(tail.bounds)
        let tailWidth=Int(tailBounds.width),left=Int(trimBounds.maxX)-tailWidth,top=Int(trimBounds.minY)
        let suffix=Set(trimmed.points.filter{$0%trimmed.width>=left}.map{($0/trimmed.width-top)*trimmed.width+$0%trimmed.width-left})
        var best=0.0
        for dy in -2...2{for dx in -1...1{
            let shifted=Set(tail.normalized.map{$0+dy*tail.width+dx})
            best=max(best,Double(suffix.intersection(shifted).count)/Double(max(1,tail.points.count)))
        }}
        XCTAssertGreaterThan(best,0.8,"Path trimming lost the independently rendered filename suffix")
    }
    func testFormattedTextHotkeysAndFontDecorationsHaveActualPaintedStrokes()throws{
        let baseline=try displayTextInkOnWhite("decorations-control"),underline=try displayTextInkOnWhite("underline"),strike=try displayTextInkOnWhite("strikeout")
        XCTAssertGreaterThan(underline.points.count,baseline.points.count+10);XCTAssertGreaterThan(strike.points.count,baseline.points.count+10)
        XCTAssertGreaterThan(try XCTUnwrap(underline.bounds).maxY,try XCTUnwrap(baseline.bounds).maxY)
        let glyphs=baseline.columnRuns
        XCTAssertEqual(glyphs.count,4)
        if glyphs.count==4 {
            let spaceX=Int((glyphs[1].maxX+glyphs[2].minX)/2),bounds=try XCTUnwrap(baseline.bounds)
            XCTAssertFalse(baseline.points.contains{$0%baseline.width==spaceX})
            let strikeRows=strike.points.filter{$0%strike.width==spaceX}.map{$0/strike.width}
            XCTAssertFalse(strikeRows.isEmpty,"Strikeout omitted the visible bar across an actual space")
            XCTAssertTrue(strikeRows.allSatisfy{CGFloat($0)>=bounds.minY && CGFloat($0)<bounds.maxY},"Strikeout was painted outside the glyph body")
            XCTAssertTrue(underline.points.contains{$0%underline.width==spaceX && CGFloat($0/underline.width)>=bounds.maxY},"Underline omitted the visible bar beneath the space")
        }
        let plain=try displayTextInkOnWhite("hotkey-plain"),display=try displayTextInkOnWhite("hotkey-display"),show=try displayTextInkOnWhite("hotkey-show"),hide=try displayTextInkOnWhite("hotkey-hide"),literal=try displayTextInkOnWhite("hotkey-literal")
        XCTAssertEqual(hide.points,plain.points,"Hidden hotkey marker changed the displayed ABC glyphs")
        XCTAssertEqual(literal.points,display.points,"Escaped ampersand was not rendered literally")
        XCTAssertGreaterThan(show.points.count,plain.points.count+4,"Visible hotkey prefix omitted its underline")
        XCTAssertGreaterThan(try XCTUnwrap(display.bounds).width,try XCTUnwrap(plain.bounds).width+5)
    }
    func testFormattedTextOutlinesRetainBrushWorldTransformAndCapturedClip()throws{
        let base=try displayTextInkOnWhite("baseline"),translated=try displayTextInkOnWhite("translated"),clip=try displayTextInkOnWhite("translated-clip")
        let a=try XCTUnwrap(base.bounds),b=try XCTUnwrap(translated.bounds),c=try XCTUnwrap(clip.bounds)
        XCTAssertEqual(b.minX-a.minX,24,accuracy:1);XCTAssertEqual(b.minY-a.minY,36,accuracy:1)
        XCTAssertEqual(base.normalized,translated.normalized,"World translation reshaped the text")
        XCTAssertLessThanOrEqual(c.maxX,70);XCTAssertGreaterThan(clip.points.count,0)
        XCTAssertLessThan(c.width,b.width*0.7,"Text escaped the device clip captured before world translation")
        let gradient=try displayTextInkOnWhite("gradient",colored:true)
        XCTAssertGreaterThan(gradient.points.count,base.points.count*9/10,"Brush text lost its glyph interiors")
        XCTAssertEqual(try XCTUnwrap(gradient.bounds).width,a.width,accuracy:1)
        let value=try image("plus-formatted-gradient.emf")
        var red=0,blue=0
        // Probe independently selected dark glyph interiors. A clipped colored
        // rectangle would also color the counters/spaces and fail mask equality.
        XCTAssertEqual(gradient.points,base.points,"Gradient painted a text bounding box instead of glyph outlines")
        for point in gradient.points where point%gradient.width%3==0 && point/gradient.width%3==0 {
            let color=try displayRGBOnWhite(value,point%gradient.width,point/gradient.width)
            if color[0]>color[2]+0.25{red+=1};if color[2]>color[0]+0.25{blue+=1}
        }
        XCTAssertGreaterThan(red,8);XCTAssertGreaterThan(blue,8,"Glyph brush lost its independent gradient endpoint")
    }
    func testFormattedDigitModesPreserveMeasuredWindowsNumericPaint()throws{
        for (name,control) in [("thai-national","latin-control"),("thai-traditional","latin-control"),("arabic-national","latin-control"),("persian-traditional","latin-control"),("thai-none","latin-control"),("thai-user","latin-control"),("existing-unicode","existing-unicode-control"),("language-upper-bits","latin-control"),("unknown-language","latin-control")] {
            let painted=try displayTextInkOnWhite("digits-"+name),expected=try displayTextInkOnWhite("digits-"+control)
            XCTAssertGreaterThan(expected.points.count,100,control)
            XCTAssertEqual(painted.points,expected.points,name+" did not match independently encoded Unicode glyphs")
        }
        XCTAssertNotEqual(try displayTextInkOnWhite("digits-thai-traditional").points,try displayTextInkOnWhite("digits-thai-control").points,"Windows literal numeric playback was replaced by ICU native-digit rewriting")
        let original=try data("plus-formatted-digits-thai-traditional.emf")
        let svg=String(decoding:try XCTUnwrap(MetafileImageDecoder.convert(original)),as:UTF8.self)
        XCTAssertTrue(svg.contains("0123456789"),"Visual substitution overwrote original semantic text")
        XCTAssertFalse(svg.contains("<text"),"Digit paint bypassed vector glyph shaping")
        XCTAssertEqual(original,try data("plus-formatted-digits-thai-traditional.emf"))
    }
    func testFormattedDigitSubstitutionRetainsHotkeysVerticalWrappingAndBrushPaint()throws{
        for name in ["thai-hotkey","thai-vertical","thai-wrap","thai-gradient"] {
            let colored=name.hasSuffix("gradient")
            let painted=try displayTextInkOnWhite("digits-"+name,colored:colored),control=try displayTextInkOnWhite("digits-"+name+"-control",colored:colored)
            XCTAssertGreaterThan(control.points.count,30,name)
            XCTAssertEqual(painted.points,control.points,name+" changed shaped glyph geometry or hotkey decoration")
        }
        let gradient=try image("plus-formatted-digits-thai-gradient.emf"),control=try image("plus-formatted-digits-thai-gradient-control.emf")
        for y in stride(from:12,to:42,by:3) {for x in stride(from:12,to:145,by:3) {
            let actual=try displayRGBOnWhite(gradient,x,y),expected=try displayRGBOnWhite(control,x,y)
            for component in 0..<3 {XCTAssertEqual(actual[component],expected[component],accuracy:0.001,"Digit outlines changed gradient paint at \(x),\(y)")}
        }}
        XCTAssertGreaterThan(try XCTUnwrap(displayTextInkOnWhite("digits-thai-vertical").bounds).height,try XCTUnwrap(displayTextInkOnWhite("digits-thai-vertical").bounds).width)
        XCTAssertGreaterThan(try XCTUnwrap(displayTextInkOnWhite("digits-thai-wrap").bounds).height,30)
    }
    func testMalformedFormattedDigitMethodsAndLanguagesRefuseWholeImage()throws{
        for name in ["enumeration"] {
            let original=try data("unsupported-formatted-digits-"+name+".emf")
            XCTAssertThrowsError(try MetafileImageDecoder.convert(original),name)
            XCTAssertNil(ComparisonImage(bytes:original),name)
            XCTAssertEqual(original,try data("unsupported-formatted-digits-"+name+".emf"))
        }
    }
    // Fractional zero-advance stems are visible gray ink, not absent paint.
    func testFormattedControlsPaintZeroAdvanceOutlinesWithoutReplacingShapedText()throws{
        for name in ["lrm-alone","rlm-alone","zwj-alone","zwnj-alone"] {
            let hidden=try displayTextInkOnWhite("controls-"+name+"-hidden",inkThreshold:250),shown=try displayTextInkOnWhite("controls-"+name+"-display",inkThreshold:250)
            XCTAssertTrue(hidden.points.isEmpty,name)
            XCTAssertGreaterThan(shown.points.count,10,name)
            let bounds=try XCTUnwrap(shown.bounds)
            XCTAssertLessThan(bounds.width,10,name);XCTAssertGreaterThan(bounds.height,12,name)
        }
        for name in ["lrm-context","rlm-context"] {
            let hidden=try displayTextInkOnWhite("controls-"+name+"-hidden",inkThreshold:250),shown=try displayTextInkOnWhite("controls-"+name+"-display",inkThreshold:250)
            XCTAssertTrue(hidden.points.isSubset(of:shown.points),name+" moved or reshaped the original letters")
            let extra=shown.points.subtracting(hidden.points)
            XCTAssertGreaterThan(extra.count,10,name)
            XCTAssertLessThan(try XCTUnwrap(TextInk(width:shown.width,height:shown.height,points:extra).bounds).width,10,name+" changed more than the zero-advance marker")
        }
        for name in ["zwj-context","zwnj-context","arabic-zwj","arabic-zwnj","other-controls"] {
            XCTAssertEqual(try displayTextInkOnWhite("controls-"+name+"-display",inkThreshold:250).points,try displayTextInkOnWhite("controls-"+name+"-hidden",inkThreshold:250).points,name+" invented a visible glyph or changed joining")
        }
    }
    func testFormattedControlsRetainWrappingVerticalHotkeysAndExactTrimmedText()throws{
        for name in ["vertical","wrap","trim-kept","hotkey","path-trim"] {
            let hidden=try displayTextInkOnWhite("controls-"+name+"-hidden",inkThreshold:250),shown=try displayTextInkOnWhite("controls-"+name+"-display",inkThreshold:250)
            XCTAssertFalse(hidden.points.isEmpty,name)
            XCTAssertNotEqual(shown.points,hidden.points,name+" lost the retained control outline")
        }
        XCTAssertEqual(try displayTextInkOnWhite("controls-trim-removed-display",inkThreshold:250).points,try displayTextInkOnWhite("controls-trim-removed-hidden",inkThreshold:250).points,"A control removed by ellipsis trimming reappeared as paint")
        let colored=try displayTextInkOnWhite("controls-lrm-gradient-display",colored:true,inkThreshold:250),plain=try displayTextInkOnWhite("controls-lrm-alone-display",inkThreshold:250)
        XCTAssertEqual(colored.points,plain.points,"Control brush paint escaped its actual glyph outline")
        let gradient=try image("plus-formatted-controls-lrm-gradient-display.emf")
        var red=0,blue=0
        for point in colored.points {
            let c=try displayRGBOnWhite(gradient,point%colored.width,point/colored.width)
            if c[0]>c[2]+0.2 {red+=1};if c[2]>c[0]+0.2 {blue+=1}
        }
        XCTAssertGreaterThan(red,0);XCTAssertGreaterThan(blue,0,"Zero-advance marker lost its gradient endpoint")
        let original=try data("plus-formatted-controls-arabic-rlm-display.emf")
        let svg=String(decoding:try XCTUnwrap(MetafileImageDecoder.convert(original)),as:UTF8.self)
        XCTAssertTrue(svg.contains("س\u{200f}لام"),"Control display replaced the original semantic string")
        XCTAssertFalse(svg.contains("<text"));XCTAssertEqual(original,try data("plus-formatted-controls-arabic-rlm-display.emf"))
    }
    func testWindowsRecordedFormatControlsAcceptNativeLanguageStorageAndKeepZeroAdvance()throws{
        for control in ["lrm","rlm","zwj","zwnj"] {
            let shown=try displayTextInkOnWhite(control+"-alone-display",prefix:"windows-formatted-",inkThreshold:250),hidden=try displayTextInkOnWhite(control+"-alone-hidden",prefix:"windows-formatted-",inkThreshold:250)
            XCTAssertTrue(hidden.points.isEmpty,control);XCTAssertGreaterThan(shown.points.count,10,control)
            let embeddedShown=try displayTextInkOnWhite(control+"-latin-display",prefix:"windows-formatted-",inkThreshold:250),embeddedHidden=try displayTextInkOnWhite(control+"-latin-hidden",prefix:"windows-formatted-",inkThreshold:250)
            XCTAssertFalse(embeddedHidden.points.isEmpty,control)
            if ["lrm","rlm"].contains(control) {XCTAssertNotEqual(embeddedShown.points,embeddedHidden.points,control)}
            else {XCTAssertEqual(embeddedShown.points,embeddedHidden.points,control+" should stay invisible in the measured non-lone contexts")}
        }
    }
    func testWindowsRecordedDigitModesMatchLiteralNumericPaintInPlainAndArabicRTLText()throws{
        for language in ["thai","arabic","persian"] {for mode in ["national","traditional"] {for context in ["plain","arabic-rtl"] {
            let name=language+"-"+mode+"-"+context
            let painted=try displayTextInkOnWhite("digits-"+name,prefix:"windows-formatted-")
            let control=try displayTextInkOnWhite("digits-literal-ascii"+(context=="plain" ? "":"-arabic-rtl"),prefix:"windows-formatted-")
            XCTAssertGreaterThan(control.points.count,100,name)
            XCTAssertEqual(painted.points,control.points,"Native Windows-recorded digit mode changed numeric code points: "+name)
        }}}
    }
    func testMalformedFormattedTextFailsExplicitlyWithoutReplacementCharactersOrLayoutGuessing()throws{
        let names=["short","trailing","version","flags","align","line-align","substitution","reserved-control-flag","hotkey","first-tab-negative","first-tab-nan","leading-negative","trailing-infinite","tracking-negative","tracking-nan","trimming","tabs-negative-count","tabs-count","tabs-truncated","tab-negative","tab-zero","tab-infinite","ranges-negative-count","ranges-count","range-truncated","range-negative","range-overflow","surrogate-high","surrogate-low","surrogate-order","text-count","text-payload-budget"]
        for name in names{
            let original=try data("unsupported-formatted-"+name+".emf")
            XCTAssertThrowsError(try MetafileImageDecoder.convert(original),name);XCTAssertNil(ComparisonImage(bytes:original),name)
            XCTAssertEqual(try data("unsupported-formatted-"+name+".emf"),original)
        }
    }

    /// Compare actual native SVG pixels on a fixed interior grid against an
    /// independent Boolean geometry oracle. No generated SVG path/mask is parsed.
    private func classicClip(_ name: String, _ expected: (Int, Int) -> Bool) throws {
        let value = try image("classic-clip-" + name + ".emf")
        let cropped=try interior(value,width:96,height:64,name:name)
        var rgba = [UInt8](repeating: 0, count: 96 * 64 * 4)
        try rgba.withUnsafeMutableBytes { storage in
            let space = try XCTUnwrap(CGColorSpace(name: CGColorSpace.sRGB))
            let context = try XCTUnwrap(CGContext(data: storage.baseAddress, width: 96, height: 64,
                bitsPerComponent: 8, bytesPerRow: 96 * 4, space: space,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue))
            context.interpolationQuality = .none
            context.draw(cropped, in: CGRect(x: 0, y: 0, width: 96, height: 64))
        }
        var wrong: [String] = []
        for y in stride(from: 2, to: 64, by: 4) {
            for x in stride(from: 2, to: 96, by: 4) {
                let at = (y * 96 + x) * 4
                let wantedRed = expected(x, y)
                let red = rgba[at] > 240 && rgba[at + 1] < 15 && rgba[at + 2] < 15 && rgba[at + 3] > 240
                let white = rgba[at] > 240 && rgba[at + 1] > 240 && rgba[at + 2] > 240 && rgba[at + 3] > 240
                if wantedRed ? !red : !white {
                    wrong.append("\(x),\(y): expected \(wantedRed ? "red" : "white"), got \(Array(rgba[at..<at+4]))")
                }
            }
        }
        XCTAssertTrue(wrong.isEmpty, "\(name): \(wrong.count) wrong native samples; \(wrong.prefix(12).joined(separator: "; ")); \(rasterDiagnostic(value))")
    }
    private func clipRect(_ rect: (Int, Int, Int, Int), _ x: Int, _ y: Int) -> Bool {
        x >= rect.0 && x < rect.2 && y >= rect.1 && y < rect.3
    }
    func testClassicClipRegionAndPathBooleanOperationsPaintActualGeometry() throws {
        func a(_ x: Int, _ y: Int) -> Bool { clipRect((8, 8, 56, 48), x, y) }
        func b(_ x: Int, _ y: Int) -> Bool { clipRect((32, 20, 80, 56), x, y) }
        for family in ["region", "path"] {
            try classicClip(family + "-and") { a($0, $1) && b($0, $1) }
            try classicClip(family + "-or") { a($0, $1) || b($0, $1) }
            try classicClip(family + "-xor") { a($0, $1) != b($0, $1) }
            try classicClip(family + "-diff") { a($0, $1) && !b($0, $1) }
            try classicClip(family + "-copy", b)
        }
        for operation in ["and", "copy"] { try classicClip("empty-" + operation) { _, _ in false } }
        for operation in ["or", "xor", "diff"] { try classicClip("empty-" + operation, a) }
        try classicClip("default-and", a)
        try classicClip("default-copy", a)
        try classicClip("default-or") { _, _ in true }
        for operation in ["xor", "diff"] { try classicClip("default-" + operation) { !a($0, $1) } }
        try classicClip("path-evenodd") { a($0, $1) && !self.clipRect((20, 20, 44, 36), $0, $1) }
        try classicClip("path-nonzero", a)
        try classicClip("control") { _, _ in true }
        try classicClip("null-reset") { _, _ in true }
        try classicClip("null-reset-mask") { _, _ in true }
        try classicClip("region-device", a)
        try classicClip("region-unknown-size", a)
        try classicClip("region-disjoint") { self.clipRect((8, 8, 24, 48), $0, $1) || self.clipRect((56, 8, 80, 48), $0, $1) }
        try classicClip("region-empty-rectangle") { _, _ in false }
        try classicClip("region-frame-origin") { self.clipRect((0, 4, 48, 44), $0, $1) }
    }
    func testClassicClipCapturesTransformsAndOffsetsOnlyLogicalVectors() throws {
        try classicClip("rect-intersect") { self.clipRect((32, 20, 56, 48), $0, $1) }
        try classicClip("rect-exclude") { self.clipRect((8, 8, 56, 48), $0, $1) && !self.clipRect((32, 20, 80, 56), $0, $1) }
        try classicClip("rect-exclude-default") { !self.clipRect((8, 8, 56, 48), $0, $1) }
        for name in ["rect-world", "path-world"] {
            try classicClip(name) { self.clipRect((18, 8, 50, 32), $0, $1) }
        }
        try classicClip("rect-map") { self.clipRect((12, 14, 44, 46), $0, $1) }
        try classicClip("offset-world") { self.clipRect((24, 4, 72, 44), $0, $1) }
        try classicClip("rect-shear") { x, y in
            y >= 8 && y < 40 && Double(x) >= 8 + Double(y) * 0.5 && Double(x) < 40 + Double(y) * 0.5
        }
        try classicClip("offset-mask") {
            self.clipRect((16, 8, 64, 48), $0, $1) != self.clipRect((40, 20, 88, 56), $0, $1)
        }
        for name in ["offset-offcanvas", "path-offcanvas-offset"] {
            try classicClip(name) { self.clipRect((8, 8, 40, 48), $0, $1) }
        }
        try classicClip("offset-none") { _, _ in true }
        try classicClip("offset-empty") { _, _ in false }
    }
    func testClassicMetaRegionsRemainSeparateAcrossSelectionResetAndRestore() throws {
        let a: (Int, Int) -> Bool = { self.clipRect((8, 8, 56, 48), $0, $1) }
        let intersection: (Int, Int) -> Bool = { self.clipRect((32, 20, 56, 48), $0, $1) }
        for name in ["meta-selected", "meta-repeated", "restore-meta-and-selection"] { try classicClip(name, intersection) }
        for name in ["meta-null-reset", "meta-offset-none", "meta-repeated-no-selection", "restore-negative-depth", "restore-offset", "restore-absolute-one"] { try classicClip(name, a) }
        try classicClip("meta-offset-selection") { a($0, $1) && self.clipRect((16, 12, 64, 48), $0, $1) }
        try classicClip("meta-empty") { _, _ in false }
        try classicClip("restore-before-meta") { _, _ in true }
        try classicClip("restore-absolute-two") { self.clipRect((32, 20, 80, 56), $0, $1) }
        for name in ["path-preserved-region", "path-preserved-meta"] { try classicClip(name, intersection) }
        try classicClip("path-preserved-offset") { self.clipRect((32, 20, 64, 48), $0, $1) }
    }
    func testClassicGetDCRetiresSelectedAndMetaClipsBeforeNextInterval() throws {
        for name in ["selected", "meta"] {
            let value = try image("classic-clip-getdc-" + name + ".emf")
            // First interval's A remains red outside B; B must paint green both
            // inside A and outside A in the independently acquired second DC.
            try primary(value, 0, 16, 12); try primary(value, 0, 48, 12)
            try primary(value, 1, 40, 32); try primary(value, 1, 72, 40)
            try primary(value, 1, 40, 52)
            for (x, y) in [(88, 60), (4, 4), (16, 52)] {
                XCTAssertTrue(try displayRGBOnWhite(value, x, y).allSatisfy { $0 > 0.9 }, "GetDC \(name) painted outside A/B at \(x),\(y)")
            }
        }
    }
    func testMalformedClassicClipsFailBeforeReturningSuccessfulPartialImages() throws {
        let names = ["region-size-small", "region-size-large", "region-mode-zero", "region-mode-six",
                     "region-header-size", "region-type", "region-count", "region-buffer-size", "region-reversed",
                     "region-truncated", "region-trailing", "null-mode-0", "null-mode-1", "null-mode-2",
                     "null-mode-3", "null-mode-4", "null-mode-6", "null-trailing", "region-short",
                     "path-mode-0", "path-mode-6", "path-missing", "path-short", "path-consumed",
                     "rect-short", "offset-short", "offset-domain-budget", "offset-domain-area-budget", "restore-unmatched", "restore-depth", "restore-absolute-missing"]
        for name in names {
            let original = try data("unsupported-classic-clip-" + name + ".emf")
            XCTAssertThrowsError(try MetafileImageDecoder.convert(original), name)
            XCTAssertEqual(try data("unsupported-classic-clip-" + name + ".emf"), original)
        }
        for name in ["region-count", "region-reversed", "path-consumed", "restore-depth"] {
            XCTAssertNil(ComparisonImage(bytes: try data("unsupported-classic-clip-" + name + ".emf")), name)
        }
    }

}

extension MetafileImageTests {
    private struct PenPixels {
        let width: Int, height: Int
        let bytes: [UInt8]
        func pixel(_ x: Int, _ y: Int) -> [UInt8] {
            let at = (y * width + x) * 4
            return Array(bytes[at..<(at + 4)])
        }
    }
    private func penPixels(_ name: String) throws -> PenPixels {
        try displayGeometryPixelsOnWhite("plus-pen-"+name+".emf")
    }
    /// Pen/path signed-distance oracles include an explicit white display backdrop.
    private func displayGeometryPixelsOnWhite(_ name:String) throws -> PenPixels {
        let value = try image(name)
        let width=96,height=64
        let cropped=try interior(value,width:width,height:height,emf:name.hasSuffix(".emf"),name:name)
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        try bytes.withUnsafeMutableBytes { storage in
            let context = try XCTUnwrap(CGContext(data: storage.baseAddress, width: width, height: height,
                bitsPerComponent: 8, bytesPerRow: width * 4,
                space: try XCTUnwrap(CGColorSpace(name: CGColorSpace.sRGB)),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue))
            context.interpolationQuality = .none
            context.setFillColor(CGColor(gray:1,alpha:1));context.fill(CGRect(x:0,y:0,width:width,height:height))
            context.draw(cropped, in: CGRect(x: 0, y: 0, width: width, height: height))
        }
        return .init(width: width, height: height, bytes: bytes)
    }
    /// Independent signed-distance primitives describe expected physical ink,
    /// rather than parsing the SVG or asking the implementation to stroke a path.
    private func penBox(_ x: Double, _ y: Double, _ l: Double, _ t: Double, _ r: Double, _ b: Double) -> Double {
        let dx = abs(x - (l + r) / 2) - (r - l) / 2
        let dy = abs(y - (t + b) / 2) - (b - t) / 2
        return hypot(max(0, dx), max(0, dy)) + min(0, max(dx, dy))
    }
    private func penPolygon(_ x: Double, _ y: Double, _ points: [(Double, Double)]) -> Double {
        var distance = Double.infinity, inside = false
        for index in points.indices {
            let a = points[index], b = points[(index + 1) % points.count]
            let dx = b.0 - a.0, dy = b.1 - a.1
            let u = min(1, max(0, ((x - a.0) * dx + (y - a.1) * dy) / (dx * dx + dy * dy)))
            distance = min(distance, hypot(x - a.0 - u * dx, y - a.1 - u * dy))
            if (a.1 > y) != (b.1 > y), x < a.0 + (y - a.1) * dx / dy { inside.toggle() }
        }
        return inside ? -distance : distance
    }
    private func penCap(_ x: Double, _ y: Double, at endpoint: Double, start: Bool, cap: Int, width: Double) -> Double {
        let h = width / 2, direction = start ? -1.0 : 1.0
        switch cap {
        case 0, 16: return .infinity
        case 1: return penBox(x, y, endpoint - h, -h, endpoint + h, h)
        case 2: return hypot(x - endpoint, y) - h
        case 3: return penPolygon(x, y, [(endpoint, -h), (endpoint, h), (endpoint + direction * h, 0)])
        // Anchor dimensions follow the independently inspected Wine GDI+
        // implementation policy; this is not a Windows pixel certification.
        case 17:
            let a = width / sqrt(2)
            return penBox(x, y, endpoint - a, -a, endpoint + a, a)
        case 18: return hypot(x - endpoint, y) - width
        case 19: return penPolygon(x, y, [(endpoint - width, 0), (endpoint, -width), (endpoint + width, 0), (endpoint, width)])
        case 20:
            let base = endpoint - direction * 2 * width, half = 2 * width / sqrt(3)
            return penPolygon(x, y, [(endpoint, 0), (base, -half), (base, half)])
        default: XCTFail("Unknown oracle cap"); return .infinity
        }
    }
    private func penSegment(_ x: Double, _ y: Double, from a: Double, to b: Double, width: Double,
                            start: Int = 0, end: Int = 0) -> Double {
        let left = a + (start == 20 ? width : 0), right = b - (end == 20 ? width : 0)
        return min(penBox(x, y, left, -width / 2, right, width / 2),
                   penCap(x, y, at: a, start: true, cap: start, width: width),
                   penCap(x, y, at: b, start: false, cap: end, width: width))
    }
    private func penAssert(_ name: String, distance: (Double, Double) -> Double, file: StaticString = #filePath, line: UInt = #line) throws {
        try assertInk(penPixels(name),name:name,distance:distance,file:file,line:line)
    }
    private func assertInk(_ value:PenPixels,name:String,distance:(Double,Double)->Double,file:StaticString=#filePath,line:UInt=#line) throws {
        var wrong: [String] = [], checked = 0, redSamples = 0
        // Ignore only the independently defined one-pixel antialias boundary.
        // Both ink interiors and the complete surrounding white canvas count.
        for y in 0..<value.height {
            for x in 0..<value.width {
                // These ordinary EMF+ pen/path fixtures omit PixelOffsetHalf.
                // The independent Windows quality capture establishes integer
                // sample centers for that default; retain the same signed
                // distances, complete canvas and one-pixel boundary margin.
                let d = distance(Double(x), Double(y))
                if abs(d) < 1 { continue }
                let p = value.pixel(x, y), red = p[0] > 240 && p[1] < 15 && p[2] < 15 && p[3] > 240
                let white = p[0] > 240 && p[1] > 240 && p[2] > 240 && p[3] > 240
                checked += 1; if d < 0 { redSamples += 1 }
                if d < 0 ? !red : !white { wrong.append("\(x),\(y): distance \(d), rgba \(p)") }
            }
        }
        XCTAssertGreaterThan(checked, 900, name, file: file, line: line)
        XCTAssertGreaterThan(redSamples, 3, name, file: file, line: line)
        XCTAssertTrue(wrong.isEmpty, "\(name): \(wrong.count) incorrect native samples; \(wrong.prefix(10).joined(separator: "; "))", file: file, line: line)
    }
    private func penSamePixels(_ name: String, _ control: String, file: StaticString = #filePath, line: UInt = #line) throws {
        let value = try penPixels(name), expected = try penPixels(control)
        XCTAssertEqual(value.bytes.count, expected.bytes.count, file: file, line: line)
        let wrong = zip(value.bytes, expected.bytes).filter { pair in abs(Int(pair.0) - Int(pair.1)) > 2 }.count
        XCTAssertEqual(wrong, 0, "\(name) differs from independent control \(control)", file: file, line: line)
    }

    func testDisplayGeometryMattesDoNotChangeActualPenAndTextAlpha()throws {
        let pen=try rawDecodedPixels(image("plus-pen-flat.emf"))
        XCTAssertEqual(pen.pixel(4,4),[0,0,0,0]);XCTAssertEqual(pen.pixel(48,32),[255,0,0,255])
        let explicitWhite=try rawDecodedPixels(image("plus-formatted-tab-control.emf"))
        XCTAssertEqual(explicitWhite.pixel(0,0),[255,255,255,255],"The fixture's recorded white FillRect remains an actual opaque paint")
        let text=try rawDecodedPixels(image("plus-bitmap-text.emf"))
        XCTAssertEqual(text.pixel(0,0),[0,0,0,0],"This fixture records no background paint")
        // Exclude the separately recorded bitmap at x4..<36. Only the original
        // text's supplied layout rectangle contributes to these glyph assertions.
        let glyphRegion=(8..<32).flatMap {y in (40..<94).map{x in (y*text.width+x)*4}}
        XCTAssertGreaterThan(glyphRegion.filter{text.bytes[$0+3]>0}.count,20,"Actual glyph ink must survive independently of the display matte")
        XCTAssertTrue(glyphRegion.contains{text.bytes[$0+3]>0 && text.bytes[$0+3]<255},"Raw text must preserve glyph-edge antialias alpha")
    }
    func testPenFlatDirectionalAndAsymmetricCapsPaintAnalyticalOutlines() throws {
        try penAssert("flat") { self.penBox($0, $1, 20, 28, 76, 36) }
        try penAssert("vertical") { self.penBox($0, $1, 44, 12, 52, 52) }
        let length = hypot(56.0, 32.0)
        try penAssert("diagonal") { x, y in
            let u = ((x - 20) * 56 + (y - 16) * 32) / length
            let v = (-(x - 20) * 32 + (y - 16) * 56) / length
            return self.penBox(u, v, 0, -4, length, 4)
        }
        try penAssert("asymmetric-caps") { self.penSegment($0 - 20, $1 - 32, from: 0, to: 56, width: 8, start: 1, end: 2) }
        try penAssert("round-triangle") { self.penSegment($0 - 20, $1 - 32, from: 0, to: 56, width: 8, start: 2, end: 3) }
        for (cap, label) in [(0, "flat"), (1, "square"), (2, "round"), (3, "triangle"), (16, "no-anchor"),
                             (17, "square-anchor"), (18, "round-anchor"), (19, "diamond-anchor"), (20, "arrow-anchor")] {
            try penAssert("end-" + label) { self.penSegment($0 - 20, $1 - 32, from: 0, to: 56, width: 8, end: cap) }
            try penAssert("start-" + label) { self.penSegment($0 - 20, $1 - 32, from: 0, to: 56, width: 8, start: cap) }
        }
        for name in ["path", "curve-range", "curve-range-compressed", "lines-compressed", "lines-relative"] {
            try penSamePixels(name, "flat")
        }
        try penSamePixels("lines-closed", "center")
        try penSamePixels("rect-compressed", "center")
        try penSamePixels("width-zero", "width-one")
    }

    func testPenCompoundBandsAndClosedInsetRetainDistinctGeometry() throws {
        for (name, bands, reversed) in [
            ("compound", [(0.0, 0.15), (0.25, 0.5), (0.7, 1.0)], false),
            ("compound-asymmetric", [(0.0, 0.2), (0.45, 0.75)], false),
            ("compound-reversed", [(0.0, 0.2), (0.45, 0.75)], true),
        ] {
            try penAssert(name) { x, y in
                let normal = reversed ? 32 - y : y - 32
                return bands.map { self.penBox(x, normal, 20, ($0.0 - 0.5) * 20, 76, ($0.1 - 0.5) * 20) }.min()!
            }
        }
        try penAssert("center") { x, y in
            max(self.penBox(x, y, 16, 12, 80, 52), -self.penBox(x, y, 24, 20, 72, 44))
        }
        try penAssert("inset") { x, y in
            max(self.penBox(x, y, 20, 16, 76, 48), -self.penBox(x, y, 28, 24, 68, 40))
        }
        try penAssert("compound-closed") { x, y in
            min(max(self.penBox(x, y, 12, 8, 84, 56), -self.penBox(x, y, 16, 12, 80, 52)),
                max(self.penBox(x, y, 24, 20, 72, 44), -self.penBox(x, y, 28, 24, 68, 40)))
        }
        try penSamePixels("open-inset", "flat")
        let dashed = try image("plus-pen-inset-dash.emf")
        for (x, y) in [(32, 20), (64, 20), (56, 44), (28, 44), (24, 24)] { try primary(dashed, 0, x, y) }
        for (x, y) in [(48, 20), (40, 44), (24, 36), (12, 20), (48, 32)] {
            XCTAssertTrue(try displayRGBOnWhite(dashed, x, y).allSatisfy { $0 > 0.95 }, "Inset dash gap at \(x),\(y) was scaled with the doubled outline")
        }
        let offset = try image("plus-pen-inset-dash-offset.emf")
        try primary(offset, 0, 28, 20); try primary(offset, 0, 56, 20)
        XCTAssertTrue(try displayRGBOnWhite(offset, 40, 20).allSatisfy { $0 > 0.95 }, "Inset dash phase must use original pen width")
    }

    func testPenLinearTransformIgnoresTranslationAndRespectsCapturedWorldClip() throws {
        try penAssert("transform") { self.penBox($0, $1, 20, 20, 76, 44) }
        try penSamePixels("transform-translation", "transform")
        try penAssert("transform-shear") { x, y in
            self.penBox((x - 20) - (y - 32), y - 32, 0, -4, 56, 4)
        }
        try penAssert("transform-caps") { x, y in
            self.penSegment((x - 20) / 2, (y - 32) / 3, from: 0, to: 28, width: 8, start: 1, end: 2)
        }
        try penAssert("world-clip") { self.penBox($0, $1, 24, 20, 76, 44) }
        try penSamePixels("unit-world-page", "flat")
        try penSamePixels("unit-point-page", "flat")
        try penAssert("unit-pixel-page") { self.penBox($0, $1, 20, 29, 76, 35) }
        try penAssert("unit-inch-page") { self.penBox($0, $1, 20, 20, 76, 44) }
        try penSamePixels("hairline-world", "width-one")
    }

    private func penDash(_ x: Double, _ y: Double, pattern: [Double], offset: Double = 0,
                         dashCap: Int = 0, start: Int = 0, end: Int = 0) -> Double {
        let values = (pattern.count % 2 == 0 ? pattern : pattern + pattern).map { $0 * 4 }
        let period = values.reduce(0, +), phase = offset * 4
        var distance = Double.infinity
        for repeatIndex in -2...8 {
            var position = Double(repeatIndex) * period - phase
            for index in values.indices {
                let next = position + values[index]
                if index % 2 == 0 {
                    let a = max(0, position), b = min(56, next)
                    if b > a {
                        distance = min(distance, penSegment(x - 20, y - 32, from: a, to: b, width: 4,
                            start: a == 0 ? start : dashCap, end: b == 56 ? end : dashCap))
                    }
                }
                position = next
            }
        }
        return distance
    }
    func testPenDashPatternsOffsetsAndIndependentDashCapsHaveActualGaps() throws {
        try penAssert("style-solid") { self.penBox($0, $1, 20, 30, 76, 34) }
        for (name, pattern) in [("dash", [3.0, 1]), ("dot", [1.0, 1]), ("dash-dot", [3.0, 1, 1, 1]), ("dash-dot-dot", [3.0, 1, 1, 1, 1, 1])] {
            try penAssert("style-" + name) { self.penDash($0, $1, pattern: pattern) }
        }
        try penAssert("dash-offset") { self.penDash($0, $1, pattern: [3, 1], offset: 1) }
        try penAssert("dash-negative-offset") { self.penDash($0, $1, pattern: [3, 1], offset: -1) }
        try penAssert("dash-custom") { self.penDash($0, $1, pattern: [2, 1]) }
        try penAssert("dash-odd") { self.penDash($0, $1, pattern: [2, 1, 1]) }
        try penAssert("dash-round") { self.penDash($0, $1, pattern: [3, 1], dashCap: 2) }
        try penAssert("dash-triangle") { self.penDash($0, $1, pattern: [3, 1], dashCap: 3) }
        try penAssert("dash-round-line-caps") { self.penDash($0, $1, pattern: [3, 1], dashCap: 2, start: 1, end: 3) }
    }

    private func penJoin(_ x: Double, _ y: Double, kind: String) -> Double {
        let a = (24.0, 48.0), b = (48.0, 12.0), c = (72.0, 48.0)
        let length = hypot(24.0, 36.0), nx = 36 / length * 4, ny = 24 / length * 4
        let left = [(a.0 - nx, a.1 - ny), (b.0 - nx, b.1 - ny), (b.0 + nx, b.1 + ny), (a.0 + nx, a.1 + ny)]
        let right = [(b.0 + nx, b.1 - ny), (c.0 + nx, c.1 - ny), (c.0 - nx, c.1 + ny), (b.0 - nx, b.1 + ny)]
        let bodies = min(penPolygon(x, y, left), penPolygon(x, y, right))
        if kind == "round" { return min(bodies, hypot(x - b.0, y - b.1) - 4) }
        let outerLeft = (b.0 - nx, b.1 - ny), outerRight = (b.0 + nx, b.1 - ny)
        if kind == "bevel" || kind == "miter-clipped" { return min(bodies, penPolygon(x, y, [outerLeft, b, outerRight])) }
        let extent = 4 * length / 24
        let tip = (48.0, 12 - extent)
        if kind == "miter-limited" {
            // MS LineJoinMiter clips from the INNER intersection, using the
            // full pen width. LineJoinMiterClipped instead falls back to bevel.
            let limitY = 12 + extent - 1.6 * 8
            let u = (limitY - outerLeft.1) / (tip.1 - outerLeft.1)
            let first = (outerLeft.0 + u * (tip.0 - outerLeft.0), limitY)
            let second = (outerRight.0 + u * (tip.0 - outerRight.0), limitY)
            return min(bodies, penPolygon(x, y, [outerLeft, first, second, outerRight]))
        }
        return min(bodies, penPolygon(x, y, [outerLeft, tip, outerRight]))
    }
    func testPenMiterClippingUsesInnerCornerAndDiffersFromBevelInBothWindings() throws {
        for name in ["miter", "miter-limited", "bevel", "round", "miter-clipped"] {
            try penAssert("join-" + name) { self.penJoin($0, $1, kind: name) }
            try penAssert("join-" + name + "-reversed") { self.penJoin($0, $1, kind: name) }
        }
        let clipped = try penPixels("join-miter-limited"), bevel = try penPixels("join-miter-clipped")
        XCTAssertLessThan(clipped.pixel(48, 8)[1], 15)
        XCTAssertGreaterThan(bevel.pixel(48, 8)[1], 240)
    }

    func testPenCurvesAndBrushesShareNativeOutlinePaintingWithoutStateLeaks() throws {
        let ellipse = try image("plus-pen-ellipse.emf"), arc = try image("plus-pen-arc.emf"), bezier = try image("plus-pen-bezier.emf")
        for value in [ellipse, arc] {
            try primary(value, 0, 48, 52)
            XCTAssertTrue(try displayRGBOnWhite(value, 48, 32).allSatisfy { $0 > 0.95 })
        }
        try primary(ellipse, 0, 48, 12)
        XCTAssertTrue(try displayRGBOnWhite(arc, 48, 12).allSatisfy { $0 > 0.95 })
        for (x, y) in [(34, 25), (48, 32), (62, 38)] { try primary(bezier, 0, x, y) }
        XCTAssertTrue(try displayRGBOnWhite(bezier, 48, 4).allSatisfy { $0 > 0.95 })
        let backtrack = try image("plus-pen-bezier-backtrack.emf")
        try primary(backtrack, 0, 34, 32); try primary(backtrack, 0, 62, 32)
        for x in [20, 76] { XCTAssertTrue(try displayRGBOnWhite(backtrack, x, 32).allSatisfy { $0 > 0.95 }) }
        try penSamePixels("ellipse-compressed", "ellipse")
        try penSamePixels("bezier-compressed", "bezier")
        try penSamePixels("closed-curve-relative", "closed-curve-control")
        try penSamePixels("closed-curve-relative-c", "closed-curve-control")
        let closed = try image("plus-pen-closed-curve-relative.emf")
        for (x, y) in [(48, 16), (62, 32), (34, 32)] { try primary(closed, 0, x, y) }
        XCTAssertTrue(try displayRGBOnWhite(closed, 48, 28).allSatisfy { $0 > 0.95 })
        for brush in ["hatch", "gradient", "texture"] { try penSamePixels(brush, brush + "-control") }
        let gradient = try image("plus-pen-gradient.emf")
        let red = try displayRGBOnWhite(gradient, 20, 32), blue = try displayRGBOnWhite(gradient, 75, 32)
        XCTAssertGreaterThan(red[0], red[2] + 0.6); XCTAssertGreaterThan(blue[2], blue[0] + 0.6)
        let texture = try image("plus-pen-texture.emf")
        try primary(texture, 0, 24, 28); try primary(texture, 1, 40, 28); try primary(texture, 2, 24, 36)
        let ownership = try image("plus-pen-brush-ownership.emf")
        try primary(ownership, 2, 48, 32); try primary(ownership, 1, 48, 48)
        let ownershipPixels = try penPixels("brush-ownership")
        var hatchRed = 0, hatchBlue = 0
        for y in 12..<20 { for x in 24..<72 {
            let p = ownershipPixels.pixel(x, y)
            if p[0] > 240 && p[1] < 15 && p[2] < 15 { hatchRed += 1 }
            if p[2] > 240 && p[0] < 15 && p[1] < 15 { hatchBlue += 1 }
        } }
        XCTAssertGreaterThan(hatchRed, 10); XCTAssertGreaterThan(hatchBlue, 10)
    }

    func testMalformedPenObjectsFailWithoutPublishingSuccessfulPartialImages() throws {
        let names = ["version", "type", "flags", "unit", "brush-version", "brush-type", "width-negative", "width-nan", "width-infinite",
                     "truncated-header", "truncated-brush", "trailing-brush", "legacy-unversioned-brush", "transform-truncated", "transform-singular", "transform-nan",
                     "start-cap", "end-cap", "join", "miter-nan", "miter-negative", "dash-style", "dash-cap", "dash-offset", "dash-custom-missing",
                     "dash-pattern-empty", "dash-pattern-negative", "dash-pattern-zero", "dash-pattern-nan", "dash-pattern-count", "dash-pattern-truncated", "alignment",
                     "compound-single", "compound-odd", "compound-descending", "compound-duplicate", "compound-negative", "compound-above-one", "compound-nan", "compound-count", "compound-truncated",
                     "inset-compound", "inset-triangle-dash", "custom-start-cap", "custom-end-cap", "hatch-style", "texture-image", "closed-curve-two-points", "curve-offset", "curve-segment-count", "curve-zero-segments", "curve-negative-tension", "lines-one-point", "lines-truncated", "lines-relative-truncated"]
        for name in names {
            let original = try data("unsupported-pen-" + name + ".emf")
            XCTAssertThrowsError(try MetafileImageDecoder.convert(original), name)
            XCTAssertEqual(try data("unsupported-pen-" + name + ".emf"), original)
        }
        for name in ["brush-version", "legacy-unversioned-brush", "transform-singular", "compound-odd", "inset-compound"] {
            XCTAssertNil(ComparisonImage(bytes: try data("unsupported-pen-" + name + ".emf")), name)
        }
    }
}

extension MetafileImageTests {
    private func compressedPixels(_ name:String) throws -> PenPixels {try displayGeometryPixelsOnWhite("plus-compressed-path-"+name+".emf")}
    private func compressedSame(_ name:String,_ control:String,file:StaticString=#filePath,line:UInt=#line) throws {
        let value=try compressedPixels(name),expected=try compressedPixels(control)
        XCTAssertEqual(value.width,expected.width,file:file,line:line);XCTAssertEqual(value.height,expected.height,file:file,line:line)
        let wrong=zip(value.bytes,expected.bytes).filter{abs(Int($0.0)-Int($0.1))>2}.count
        XCTAssertEqual(wrong,0,"\(name) differs from independent float coordinate control \(control)",file:file,line:line)
    }
    func testCompressedPathsPreserveAlternateFillSubpathsAndPointMetadata() throws {
        for encoding in ["float","short","relative","relative-c"] {
            let name="fill-"+encoding
            try assertInk(compressedPixels(name),name:name) {x,y in max(self.penBox(x,y,8,8,88,56),-self.penBox(x,y,24,20,72,44))}
            if encoding != "float" {try compressedSame(name,"fill-float")}
        }
        for encoding in ["float","relative"] {try compressedSame("metadata-"+encoding,"fill-float")}
    }
    func testCompressedPathsSignedIntegerLimitsAndRLE63BoundaryRetainEveryPoint() throws {
        for name in ["integer-limits","long-runs"] {
            try compressedSame(name+"-relative",name+"-float")
            try assertInk(compressedPixels(name+"-relative"),name:name) {self.penBox($0,$1,8,12,72,52)}
        }
        try compressedSame("integer7-boundary-relative","integer7-boundary-float")
        try assertInk(compressedPixels("integer7-boundary-relative"),name:"signed7-boundaries") {self.penBox($0,$1,8,8,71.5,39.75)}
    }
    func testCompressedPathsStrokeCubicTriplesSubpathsAndExplicitClose() throws {
        for encoding in ["float","short","relative","relative-c"] {
            if encoding != "float" {try compressedSame("stroke-"+encoding,"stroke-float")}
            let value=try compressedPixels("stroke-"+encoding)
            // Cubic t=.5 gives (28,18), independent of the decoder/outline.
            for(x,y) in [(28,18),(8,46),(48,46),(76,48)] {let p=value.pixel(x,y);XCTAssertGreaterThan(p[0],240);XCTAssertLessThan(p[1],15)}
            for(x,y) in [(28,40),(28,48),(56,48)] {let p=value.pixel(x,y);XCTAssertGreaterThan(p[1],240)}
        }
        try compressedSame("cubic-metadata-relative","cubic-metadata-float")
        let closed=try compressedPixels("cubic-metadata-relative")
        XCTAssertGreaterThan(closed.pixel(28,48)[0],240);XCTAssertLessThan(closed.pixel(28,48)[1],15,"Close belongs to the cubic endpoint and closes its figure")
    }
    func testCompressedPathsRegionAndDeviceCapturedClipUseActualBoundaries() throws {
        for encoding in ["float","short","relative","relative-c"] {
            try compressedSame("region-"+encoding,"fill-float")
            try compressedSame("clip-"+encoding,"clip-float")
            try assertInk(compressedPixels("clip-"+encoding),name:"captured-clip-"+encoding) {self.penBox($0,$1,16,12,80,52)}
        }
    }
    func testCompressedPathsEmbeddedCapsUseSamePhysicalEndpointGeometry() throws {
        for encoding in ["float","short","relative","relative-c"] {
            try compressedSame("cap-"+encoding,"cap-float")
            try assertInk(compressedPixels("cap-"+encoding),name:"custom-cap-"+encoding) {min(self.penBox($0,$1,20,30,76,34),self.penBox($0,$1,76,24,88,40))}
        }
    }
    func testCompressedPathsExistingEllipseGradientSubsetKeepsItsOwnPaintAndTransform() throws {
        for encoding in ["float","short","relative","relative-c"] {
            try compressedSame("gradient-"+encoding,"gradient-float")
            let value=try compressedPixels("gradient-"+encoding)
            XCTAssertGreaterThan(value.pixel(48,32)[0],240);XCTAssertLessThan(value.pixel(48,32)[2],15)
            XCTAssertGreaterThan(value.pixel(66,32)[2],240);XCTAssertLessThan(value.pixel(66,32)[0],15)
            XCTAssertGreaterThan(value.pixel(8,8)[1],240)
        }
    }
    func testMalformedCompressedPathsRefuseAllSharedConsumersAndAggregateBudgets() throws {
        let names=try FileManager.default.contentsOfDirectory(atPath:fixtures.path).filter{$0.hasPrefix("unsupported-compressed-path-") && $0.hasSuffix(".emf")}.sorted()
        XCTAssertEqual(names.count,41,"Keep every independently framed refusal fixture enrolled")
        let budgetDiagnostics=["unsupported-compressed-path-aggregate-points.emf":"aggregate decoded path point limit",
                               "unsupported-compressed-path-relative-coordinate-budget.emf":"path coordinate budget exceeded"]
        for name in names {
            let original=try data(name)
            XCTAssertThrowsError(try MetafileImageDecoder.convert(original),name) {error in
                if let expected=budgetDiagnostics[name] {
                    guard let failure=error as? MetafileImageFailure,case .failed(let diagnostic)=failure else {
                        return XCTFail("\(name) must reach the explicit decoder budget, not fail through a deadline/runtime/output error: \(error)")
                    }
                    XCTAssertTrue(diagnostic.contains(expected),"\(name): expected explicit budget diagnostic '\(expected)', got '\(diagnostic)'")
                }
            }
            XCTAssertEqual(try data(name),original)
        }
        for suffix in ["relative-truncated","region-rle-overrun","cap-relative-truncated","gradient-relative-truncated"] {
            XCTAssertNil(ComparisonImage(bytes:try data("unsupported-compressed-path-"+suffix+".emf")),suffix)
        }
    }
}

extension MetafileImageTests {
    func testCustomPenCapsUseIndependentFillStrokeWindingAndEndpointGeometry() throws {
        func body(_ x:Double,_ y:Double)->Double {penBox(x,y,20,30,76,34)}
        try penAssert("custom-fill") {min(body($0,$1),self.penBox($0,$1,76,24,88,40))}
        try penAssert("custom-start") {min(body($0,$1),self.penBox($0,$1,8,24,20,40))}
        try penAssert("custom-reversed") {min(body($0,$1),self.penBox($0,$1,8,24,20,40))}
        try penAssert("custom-both-ends") {x,y in min(body(x,y),self.penBox(x,y,76,24,88,40),self.penPolygon(x,y,[(32,24),(20,32),(32,40)]))}
        try penAssert("custom-vertical") {min(self.penBox($0,$1,46,12,50,40),self.penBox($0,$1,40,40,56,52))}
        let length=hypot(40.0,24.0)
        try penAssert("custom-diagonal") {x,y in
            let u=((x-20)*40+(y-16)*24)/length,v=(-(x-20)*24+(y-16)*40)/length
            return min(self.penBox(u,v,0,-2,length,2),self.penBox(u,v,length,-8,length+12,8))
        }
        try penAssert("custom-stroke") {x,y in
            let ring=max(self.penBox(x,y,62,22,82,42),-self.penBox(x,y,66,26,78,38))
            return min(body(x,y),ring)
        }
        try penSamePixels("custom-both-paths","custom-stroke")
        try penAssert("custom-winding") {min(body($0,$1),self.penBox($0,$1,76,20,92,44))}
        try penAssert("custom-winding-hole-shaft") {x,y in
            let cap=max(self.penBox(x,y,64,20,80,44),-self.penBox(x,y,68,28,76,36))
            return min(body(x,y),cap)
        }
        let curve=try penPixels("custom-curve")
        XCTAssertGreaterThan(curve.pixel(82,32)[0],240);XCTAssertLessThan(curve.pixel(82,32)[1],15)
        XCTAssertGreaterThan(curve.pixel(90,32)[1],240)
        for encoded in ["short","relative","relative-c","rle","padding","hotspot-ignored"] {try penSamePixels("custom-"+encoded,"custom-fill")}
    }
    func testCustomPenCapInsetWidthScaleEmptyGeometryAndCompoundDashEnds() throws {
        try penAssert("custom-width-scale") {min(self.penBox($0,$1,20,30,76,34),self.penBox($0,$1,76,16,100,48))}
        for (name,end) in [("inset",68.0),("negative-inset",84.0)] {
            try penAssert("custom-"+name) {x,y in
                let ring=max(self.penBox(x,y,62,22,82,42),-self.penBox(x,y,66,26,78,38))
                return min(self.penBox(x,y,20,30,end,34),ring)
            }
        }
        for name in ["empty-path","scale-zero","inactive"] {try penAssert("custom-"+name) {self.penBox($0,$1,20,30,76,34)}}
        try penAssert("custom-base-round") {min(self.penBox($0,$1,20,30,76,34),hypot($0-76,$1-32)-2)}
        try penAssert("custom-compound") {x,y in min(self.penBox(x,y,20,28,76,30),self.penBox(x,y,20,34,76,36),self.penBox(x,y,76,16,100,48))}
        try penAssert("custom-dash") {min(self.penDash($0,$1,pattern:[3,1],dashCap:2),self.penBox($0,$1,76,24,88,40))}
        try penAssert("custom-short-line") {self.penBox($0,$1,44,24,56,40)}
        try penAssert("custom-multiple-figures") {x,y in min(self.penBox(x,y,12,14,48,18),self.penBox(x,y,48,8,60,24),self.penBox(x,y,12,46,48,50),self.penBox(x,y,48,40,60,56))}
        try penSamePixels("custom-open-inset","custom-fill")
        try penAssert("custom-closed") {max(self.penBox($0,$1,18,14,78,50),-self.penBox($0,$1,22,18,74,46))}
        try penAssert("custom-closed-inset") {max(self.penBox($0,$1,20,16,76,48),-self.penBox($0,$1,24,20,72,44))}
        try penSamePixels("custom-object","flat")
    }
    func testCustomArrowCapsHaveDistinctFilledNotchDiamondAndOutlineGeometry() throws {
        let neck=76.0-4*4/3
        for (name,middle) in [("filled",0.0),("notch",2.0),("diamond",-2.0)] {
            try penAssert("custom-arrow-"+name) {x,y in min(self.penBox(x,y,20,30,neck,34),self.penPolygon(x,y,[(60,38),(76,32),(60,26),(60+4*middle,32)]))}
        }
        try penAssert("custom-arrow-scaled") {min(self.penBox($0,$1,20,30,neck,34),self.penPolygon($0,$1,[(44,44),(76,32),(44,20)]))}
        try penAssert("custom-arrow-invisible") {self.penBox($0,$1,20,30,neck,34)}
        for name in ["zero-width","zero-height"] {try penAssert("custom-arrow-"+name) {self.penBox($0,$1,20,30,76,34)}}
        try penAssert("custom-arrow-start") {min(self.penBox($0,$1,20+4*4/3,30,76,34),self.penPolygon($0,$1,[(36,26),(20,32),(36,38)]))}
        try penAssert("custom-arrow-asymmetric") {x,y in min(self.penBox(x,y,20,30,neck,34),self.penBox(x,y,8,24,20,40),self.penPolygon(x,y,[(60,38),(76,32),(60,26)]))}
        try penSamePixels("custom-arrow-outline-middle","custom-arrow-outline")
        try penSamePixels("custom-arrow-hotspot-ignored","custom-arrow-filled")
        try penSamePixels("custom-curve-relative","custom-curve")
        let filled=try penPixels("custom-arrow-filled"),outline=try penPixels("custom-arrow-outline")
        // The V's width-four miter reaches x=76+2*sqrt(1+0.375²)/0.375.
        // Pixel (77,32) lies wholly inside that outline and beyond the filled
        // arrow tip x=76; (79,32) crosses its antialiased sloping boundary.
        XCTAssertGreaterThan(outline.pixel(77,32)[0],240);XCTAssertLessThan(outline.pixel(77,32)[1],15)
        XCTAssertGreaterThan(filled.pixel(77,32)[1],240)
        func antialiased(_ input:Data)throws->Data {
            var bytes=[UInt8](input)
            func word(_ offset:Int)throws->UInt32 {
                guard offset>=0,offset<=bytes.count-4 else{throw NSError(domain:"Custom style EMF word bounds",code:1)}
                return (0..<4).reduce(UInt32(0)){$0 | UInt32(bytes[offset+$1]) << UInt32($1*8)}
            }
            guard bytes.count>=88,try word(0)==1,try word(4)>=88,try word(40)==0x464d4520,try word(48)==UInt32(bytes.count) else{throw NSError(domain:"Custom style EMF header",code:1)}
            let declaredCount=try word(52)
            var offset=0,recordCount=0,insertion:Int?,comment:Int?,commentSize=0,commentDataSize=0,sawEOF=false
            while offset<bytes.count {
                let type=try word(offset),size=Int(try word(offset+4))
                guard size>=8,size%4==0,size<=bytes.count-offset,!sawEOF else{throw NSError(domain:"Custom style EMF record framing",code:1)}
                recordCount+=1
                if type==70 {
                    guard size>=16 else{throw NSError(domain:"Custom style comment header",code:1)}
                    let dataSize=Int(try word(offset+8))
                    guard dataSize>=4,dataSize<=size-12 else{throw NSError(domain:"Custom style comment bounds",code:1)}
                    if try word(offset+12)==0x2b464d45 {
                        guard comment==nil else{throw NSError(domain:"Custom style multiple EMF+ streams",code:1)}
                        comment=offset;commentSize=size;commentDataSize=dataSize
                        var plus=offset+16,plusCount=0
                        let end=offset+12+dataSize
                        while plus<end {
                            guard end-plus>=12 else{throw NSError(domain:"Custom style EMF+ header bounds",code:1)}
                            let kind=Int(bytes[plus]) | Int(bytes[plus+1])<<8,length=Int(try word(plus+4)),body=Int(try word(plus+8))
                            guard length>=12,length%4==0,length<=end-plus,body<=length-12 else{throw NSError(domain:"Custom style EMF+ record framing",code:1)}
                            if kind==0x4001 {
                                guard plusCount==0,insertion==nil,body>=16 else{throw NSError(domain:"Custom style duplicate/misplaced EMF+ header",code:1)}
                                insertion=plus+length
                            }
                            plus+=length;plusCount+=1
                        }
                        guard plus==end,plusCount>=2 else{throw NSError(domain:"Custom style incomplete EMF+ stream",code:1)}
                    }
                }
                if type==14 {sawEOF=true}
                offset+=size
            }
            guard offset==bytes.count,sawEOF,recordCount==Int(declaredCount),let insertion,let comment else{throw NSError(domain:"Custom style incomplete EMF envelope",code:1)}
            // Add one zero-body SetAntiAliasMode(mode5,AA=true) after the
            // checked EMF+ Header. Outer EMF record count is unchanged.
            let record:[UInt8]=[0x1e,0x40,11,0,12,0,0,0,0,0,0,0]
            func put(_ offset:Int,_ value:Int)throws {
                guard offset>=0,offset<=bytes.count-4,value>=0,value<=Int(UInt32.max) else{throw NSError(domain:"Custom style EMF length overflow",code:1)}
                for i in 0..<4 {bytes[offset+i]=UInt8(truncatingIfNeeded:UInt32(value)>>UInt32(i*8))}
            }
            try put(48,bytes.count+record.count);try put(comment+4,commentSize+record.count);try put(comment+8,commentDataSize+record.count)
            bytes.insert(contentsOf:record,at:insertion)
            return Data(bytes)
        }
        var styled=[PenPixels]()
        for style in 0..<4 {
            let name="plus-pen-custom-stroke-style-\(style).emf",original=try data(name)
            let normal=try penPixels("custom-stroke-style-"+String(style))
            XCTAssertTrue(stride(from:0,to:normal.bytes.count,by:4).contains{normal.bytes[$0]>240 && normal.bytes[$0+1]<15 && normal.bytes[$0+2]<15},"Default custom style\(style) lost actual ink")
            let derived=try antialiased(original)
            let decoded=try XCTUnwrap(ComparisonImage(bytes:derived),"Explicit AA custom style\(style) refused")
            styled.append(try rawDecodedPixels(decoded))
            XCTAssertEqual(try data(name),original,"AA derivative changed original custom-cap fixture")
        }
        // Distinct vector caps can share the same integer-center aliased cells.
        // Explicit AA8x8 preserves all three original adjacent-style inequalities
        // while observing the geometry between those lattice points.
        for index in 1..<styled.count {XCTAssertFalse(styled[index].bytes==styled[index-1].bytes,"Custom local cap/join style pair\(index-1)/\(index) was ignored under explicit AA8x8")}
        // At endpoint(64,40), radius2, sample(62.25,39.75) is inside the
        // round cap but outside the triangle: tangent+abs(normal)>radius.
        // It is also outside the shaft(y30...34) and on the pixel62,40 AA grid.
        let dx=62.25-64,dy=39.75-40,length=sqrt(13.0)
        let tangent=(-3*dx+2*dy)/length,normal=(-2*dx-3*dy)/length
        XCTAssertLessThan(hypot(dx,dy),2);XCTAssertGreaterThan(tangent+abs(normal),2)
        XCTAssertGreaterThan(39.75,34)
        XCTAssertGreaterThan(styled[2].pixel(62,40)[3],styled[3].pixel(62,40)[3],"Round cap must cover more of the independently identified AA cell than triangle cap")
    }
    func testCustomPenCapsRespectPenWorldClipAndEmbeddedBrushPainting() throws {
        try penAssert("custom-transform") {x,y in
            let local=x-0.5*y
            return min(self.penBox(local,y,4,30,60,34),self.penBox(local,y,60,24,72,40))/2
        }
        try penSamePixels("custom-transform-translation","custom-transform")
        try penAssert("custom-world-clip") {x,y in max(min(self.penBox(x,y,24,30,80,34),self.penBox(x,y,80,24,92,40)),self.penBox(x,y,12,12,84,52))}
        for brush in ["hatch","gradient","texture"] {try penSamePixels("custom-"+brush,"custom-"+brush+"-control")}
    }
    func testMalformedCustomPenCapsRefuseCompleteConversionWithoutMutatingInput() throws {
        let names=["version","type","flags","base-cap","stroke-start","stroke-end","join","path-length-negative","path-length-large","path-version","path-count","path-flags",
            "inset-nan","miter-nan","miter-zero","scale-negative","scale-infinite","path-coordinate","truncated","trailing","path-trailing",
            "path-first-line","path-cubic-count","path-cubic-close","path-type-reserved","path-relative-truncated","path-rle-zero","path-rle-overrun","path-rle-marker","path-rle-bezier-kind","path-rle-reserved-flag",
            "arrow-fill-state","arrow-negative-width","arrow-negative-height","arrow-middle-nan","arrow-scale-negative","overlong-inset","object-type","object-truncated"]
        for name in names {
            let filename="unsupported-pen-custom-"+name+".emf",original=try data(filename)
            XCTAssertThrowsError(try MetafileImageDecoder.convert(original),name)
            XCTAssertEqual(try data(filename),original)
        }
        for name in ["path-cubic-count","path-rle-overrun","overlong-inset","object-truncated"] {XCTAssertNil(ComparisonImage(bytes:try data("unsupported-pen-custom-"+name+".emf")),name)}
    }
    /// Positioned-glyph geometry shares the explicit white display policy.
    private func displayPositionedInkOnWhite(_ bytes:Data)throws->TextInk {
        let rendered=try XCTUnwrap(ComparisonImage(bytes:bytes)),width=96,height=64
        let cropped=try interior(rendered,width:width,height:height)
        var rgba=[UInt8](repeating:0,count:width*height*4)
        try rgba.withUnsafeMutableBytes { storage in
            let context=try XCTUnwrap(CGContext(data:storage.baseAddress,width:width,height:height,bitsPerComponent:8,bytesPerRow:width*4,space:try XCTUnwrap(CGColorSpace(name:CGColorSpace.sRGB)),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue|CGBitmapInfo.byteOrder32Big.rawValue))
            context.setFillColor(CGColor(gray:1,alpha:1));context.fill(CGRect(x:0,y:0,width:width,height:height))
            context.draw(cropped,in:CGRect(x:0,y:0,width:width,height:height))
        }
        return TextInk(width:width,height:height,points:Set((0..<width*height).filter{let p=$0*4;return rgba[p+3]>128 && rgba[p]<128 && rgba[p+1]<128 && rgba[p+2]<128}))
    }
    private func displayPositionedInkOnWhite(_ name:String)throws->TextInk {try displayPositionedInkOnWhite(data(name+".emf"))}
    /// Resolve actual installed cmap IDs, then change only the wire's glyph-mode
    /// bit and UInt16 values. Positions, font, brush and framing remain original.
    private func positionedRawGlyphCopy(_ original:Data)throws->Data {
        var bytes=original
        func u32(_ p:Int)throws->Int {try XCTUnwrap(p>=0 && p+4<=bytes.count ? (0..<4).reduce(0){$0|Int(bytes[p+$1])<<($1*8)}:nil)}
        func put32(_ value:Int,_ p:Int){for k in 0..<4{bytes[p+k]=UInt8(truncatingIfNeeded:value>>(k*8))}}
        func replace(_ p:Int,_ count:Int)throws {
            XCTAssertGreaterThan(count,0);XCTAssertLessThan(count,1024)
            let chars=try (0..<count).map { index -> UniChar in let q=p+index*2;return try XCTUnwrap(q+2<=bytes.count ? UInt16(bytes[q])|UInt16(bytes[q+1])<<8:nil) }
            let font=CTFontCreateWithName("Helvetica" as CFString,18,nil)
            var glyphs=[CGGlyph](repeating:0,count:count)
            let mapped=chars.withUnsafeBufferPointer{characters in glyphs.withUnsafeMutableBufferPointer{output in CTFontGetGlyphsForCharacters(font,characters.baseAddress!,output.baseAddress!,count)}}
            XCTAssertTrue(mapped)
            for (index,glyph) in glyphs.enumerated(){XCTAssertGreaterThan(glyph,0);let q=p+index*2;bytes[q]=UInt8(truncatingIfNeeded:glyph);bytes[q+1]=UInt8(truncatingIfNeeded:glyph>>8)}
        }
        var cursor=88,found=false
        while cursor+8<=bytes.count {
            let type=try u32(cursor),size=try u32(cursor+4);guard size>=8,cursor+size<=bytes.count else{throw NSError(domain:"Positioned fixture framing",code:1)}
            if type==84 {let body=cursor+8,count=try u32(body+36),offset=try u32(body+40);try replace(cursor+offset,count);put32(try u32(body+44)|0x10,body+44);found=true}
            if type==108 {
                let body=cursor+8,count=try u32(body+8),options=try u32(body+12)
                XCTAssertEqual(options & 0x200,0,"Runtime glyph conversion needs UTF16 compact text")
                try replace(body+28+(options & 0x100 == 0 ? 16:0),count)
                put32(options|0x10,body+12);found=true
            }
            if type==70,cursor+16<=bytes.count,bytes.subdata(in:cursor+12..<cursor+16)==Data("EMF+".utf8) {
                var item=cursor+16
                while item+12<=cursor+size {
                    let kind=Int(bytes[item])|Int(bytes[item+1])<<8,length=try u32(item+4)
                    guard length>=12,item+length<=cursor+size else{throw NSError(domain:"Positioned plus fixture framing",code:1)}
                    if kind==0x4036 {let body=item+12,count=try u32(body+12);try replace(body+16,count);put32((try u32(body+4)) & ~1,body+4);found=true}
                    item+=length
                }
            }
            cursor+=size
        }
        XCTAssertTrue(found);XCTAssertNotEqual(bytes,original);return bytes
    }
    func testPositionedDriverUnicodeAndRuntimeRawGlyphsMatchClassicExplicitDx()throws {
        let original=try data("plus-driver-positioned.emf"),driver=try displayPositionedInkOnWhite(original),classic=try displayPositionedInkOnWhite("classic-positioned-dx")
        XCTAssertEqual(driver.points,classic.points);XCTAssertEqual(driver.columnRuns.count,3)
        if driver.columnRuns.count==3 {XCTAssertEqual(driver.columnRuns[1].minX-driver.columnRuns[0].minX,28);XCTAssertEqual(driver.columnRuns[2].minX-driver.columnRuns[1].minX,28)}
        XCTAssertEqual(try displayPositionedInkOnWhite(positionedRawGlyphCopy(original)).points,driver.points)
        let classicBytes=try data("classic-positioned-dx.emf")
        XCTAssertEqual(try displayPositionedInkOnWhite(positionedRawGlyphCopy(classicBytes)).points,classic.points)
        XCTAssertEqual(try data("plus-driver-positioned.emf"),original);XCTAssertEqual(try data("classic-positioned-dx.emf"),classicBytes)
    }
    func testPositionedTextFullCanvasBackgroundControlsPreserveOriginalWiresAndGlyphs()throws {
        func pixels(_ bytes:Data)throws->[UInt8] {
            let source=try XCTUnwrap(ComparisonImage(bytes:bytes)).pixels
            XCTAssertEqual(source.width,97);XCTAssertEqual(source.height,65)
            var result=[UInt8](repeating:0,count:97*65*4)
            let rendered=result.withUnsafeMutableBytes {storage->Bool in
                guard let context=CGContext(data:storage.baseAddress,width:97,height:65,bitsPerComponent:8,bytesPerRow:97*4,space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue|CGBitmapInfo.byteOrder32Big.rawValue) else{return false}
                context.interpolationQuality = .none;context.draw(source,in:CGRect(x:0,y:0,width:97,height:65));return true
            }
            XCTAssertTrue(rendered);return result
        }
        func words(_ values:[UInt32])->Data {Data(values.flatMap{value in (0..<4).map{UInt8(truncatingIfNeeded:value>>($0*8))}})}
        let originalPaint=words([0xffffffff,1,0,0,Float(96).bitPattern,Float(64).bitPattern])
        for (driver,classic) in [("plus-driver-positioned","classic-positioned-dx"),("plus-driver-compatible-dx","classic-positioned-compatible-dx")] {
            let original=try data(driver+".emf"),control=try data(classic+".emf"),derived=try data(driver+"-full-background.emf")
            let paint=try XCTUnwrap(original.range(of:originalPaint))
            XCTAssertNil(original.range(of:originalPaint,in:paint.upperBound..<original.count),"Derivative must identify exactly one explicit initial white paint")
            var expected=original
            expected.replaceSubrange((paint.upperBound-8)..<paint.upperBound,with:words([Float(97).bitPattern,Float(65).bitPattern]))
            XCTAssertEqual(derived,expected,"Only the initial FillRects width/height may change; header, glyphs, cmap flags, origins and graphics mapping must remain exact")
            XCTAssertEqual(zip(original,derived).filter{pair in pair.0 != pair.1}.count,2)
            let a=try pixels(original),b=try pixels(control),matched=try pixels(derived)
            var differences=0
            for y in 0..<65 {for x in 0..<97 {
                let p=(y*97+x)*4,originalPixel=Array(a[p..<(p+4)]),controlPixel=Array(b[p..<(p+4)])
                if x==96 || y==64 {
                    XCTAssertEqual(originalPixel,[0,0,0,0]);XCTAssertEqual(controlPixel,[255,255,255,255]);differences += 1
                } else {XCTAssertEqual(originalPixel,controlPixel,"Original glyph/content pixel differs at \(x),\(y)")}
            }}
            XCTAssertEqual(differences,161)
            XCTAssertEqual(matched,b,"Matched explicit background controls must match every97x65 RGBA pixel without crop, matte or tolerance")
            if driver=="plus-driver-positioned" {
                XCTAssertEqual(try pixels(positionedRawGlyphCopy(original)),a)
                XCTAssertEqual(try pixels(positionedRawGlyphCopy(control)),b)
            }
            XCTAssertEqual(try data(driver+".emf"),original);XCTAssertEqual(try data(classic+".emf"),control)
        }
    }
    func testPositionedDriverRealizedAdvanceAndVerticalUseActualFontMetrics()throws {
        let natural=try displayPositionedInkOnWhite("plus-driver-natural"),unused=try displayPositionedInkOnWhite("plus-driver-natural-unused")
        XCTAssertEqual(natural.points,unused.points,"Unused realized-position slots must not affect paint")
        let font=CTFontCreateWithName("Helvetica" as CFString,18,nil);var character=UniChar(72),glyph=CGGlyph(),advance=CGSize.zero
        XCTAssertTrue(CTFontGetGlyphsForCharacters(font,&character,&glyph,1));CTFontGetAdvancesForGlyphs(font,.horizontal,&glyph,&advance,1)
        XCTAssertEqual(natural.columnRuns.count,3)
        if natural.columnRuns.count==3 {for index in 1...2{XCTAssertEqual(natural.columnRuns[index].minX-natural.columnRuns[index-1].minX,advance.width,accuracy:1)}}
        XCTAssertEqual(try displayPositionedInkOnWhite("classic-positioned-natural").points,natural.points)
        let horizontal=try displayPositionedInkOnWhite("plus-driver-single"),vertical=try displayPositionedInkOnWhite("plus-driver-vertical-single")
        let clockwise=Set(horizontal.points.map{point -> Int in let x=point%96,y=point/96;return (28+x-32)*96+32-(y-28)})
        let matched=vertical.points.filter{point in (-1...1).contains{dy in (-1...1).contains{dx in clockwise.contains(point+dy*96+dx)}}}.count
        XCTAssertGreaterThan(vertical.points.count,20);XCTAssertGreaterThan(Double(matched)/Double(max(1,vertical.points.count)),0.9)
        let verticalNatural=try displayPositionedInkOnWhite("plus-driver-vertical-natural"),bounds=try XCTUnwrap(verticalNatural.bounds)
        XCTAssertGreaterThan(bounds.height,bounds.width*1.5,"Vertical realized advances must follow the rotated font direction")
    }
    func testPositionedVerticalDriverMatrixPrecedesVerticalOrientation()throws {
        let original=try displayPositionedInkOnWhite("plus-driver-single"),transformed=try displayPositionedInkOnWhite("plus-driver-vertical-matrix")
        // Independent noncommuting M then clockwise V, about the supplied
        // alphabetic origin. Reversing the order makes a wide short H instead.
        let expected=Set(original.points.map{point -> Int in
            let u=Double(point%96-32),v=Double(point/96-28)
            let x=Int((32-v).rounded()),y=Int((28+2*u+0.25*v).rounded());return y*96+x
        })
        let covered=transformed.points.filter{point in (-2...2).contains{dy in (-2...2).contains{dx in expected.contains(point+dy*96+dx)}}}.count
        let bounds=try XCTUnwrap(transformed.bounds)
        XCTAssertGreaterThan(bounds.height,bounds.width*1.5)
        XCTAssertGreaterThan(Double(covered)/Double(max(1,transformed.points.count)),0.85,"Driver matrix and vertical orientation were applied in reversed order")
    }
    func testPositionedGlyphMatricesAndWorldClipsPreserveSuppliedOrigins()throws {
        let baseline=try displayPositionedInkOnWhite("plus-driver-positioned")
        XCTAssertEqual(try displayPositionedInkOnWhite("plus-driver-translated").points,baseline.points,"Driver matrix translation is unused, not a second origin transform")
        XCTAssertEqual(try displayPositionedInkOnWhite("plus-driver-fractional").points,try displayPositionedInkOnWhite("plus-driver-limit-subpixel").points,"Subpixel raster hint must not quantize the outline's supplied origins")
        let translated=Set(baseline.points.map{$0+12*96+4})
        XCTAssertEqual(try displayPositionedInkOnWhite("plus-driver-world").points,translated)
        XCTAssertEqual(try displayPositionedInkOnWhite("classic-positioned-world").points,translated)
        let clipped=try displayPositionedInkOnWhite("plus-driver-clipped"),expected=Set(baseline.points.filter{$0%96<48})
        XCTAssertEqual(clipped.points,expected);XCTAssertEqual(try displayPositionedInkOnWhite("classic-positioned-clipped").points,expected)
        let matrix=try displayPositionedInkOnWhite("plus-driver-linear-matrix")
        XCTAssertNotEqual(matrix.points,baseline.points);XCTAssertEqual(matrix.columnRuns.count,3)
        if matrix.columnRuns.count==3 {XCTAssertEqual(matrix.columnRuns[1].minX-matrix.columnRuns[0].minX,28,accuracy:1);XCTAssertEqual(matrix.columnRuns[2].minX-matrix.columnRuns[1].minX,28,accuracy:1)}
        for name in ["plus-driver-state","classic-positioned-state"] {let pixel=try displayRGBOnWhite(image(name+".emf"),84,52);XCTAssertLessThan(pixel[0],0.05);XCTAssertGreaterThan(pixel[2],0.95,"Restored state retained text clip")}
    }
    func testClassicPositionedPdyAlignmentUpdateCPAndOpaqueRects()throws {
        let baseline=try displayPositionedInkOnWhite("classic-positioned-dx")
        XCTAssertEqual(try displayPositionedInkOnWhite("classic-positioned-path").points,baseline.points,"BeginPath must accumulate glyph outlines until FillPath")
        for name in ["center","right"] {XCTAssertEqual(try displayPositionedInkOnWhite("classic-positioned-"+name).points,baseline.points,name)}
        XCTAssertEqual(try displayPositionedInkOnWhite("classic-positioned-pdy").points,try displayPositionedInkOnWhite("plus-driver-pdy-control").points,"PDY positive deltas must move up in source font coordinates")
        XCTAssertEqual(try displayPositionedInkOnWhite("classic-positioned-updatecp").points,try displayPositionedInkOnWhite("classic-positioned-updatecp-control").points)
        for direction in ["right","center"] {XCTAssertEqual(try displayPositionedInkOnWhite("classic-positioned-updatecp-"+direction).points,try displayPositionedInkOnWhite("classic-positioned-updatecp-"+direction+"-control").points,direction)}
        let opaque=try image("classic-positioned-opaque.emf"),empty=try image("classic-positioned-empty-opaque.emf")
        for image in [opaque,empty] {let interior=try displayRGBOnWhite(image,6,6),outside=try displayRGBOnWhite(image,2,2);XCTAssertLessThan(interior[0],0.05);XCTAssertGreaterThan(interior[1],0.95);XCTAssertGreaterThan(outside[0],0.95);XCTAssertGreaterThan(outside[1],0.95)}
        XCTAssertEqual(try displayPositionedInkOnWhite("classic-positioned-empty-opaque").points.count,0)
        XCTAssertGreaterThan(try displayPositionedInkOnWhite("classic-positioned-opaque").points.count,50)
    }
    func testClassicPositionedCompatibleInkAndAdvancesHaveIndependentMappings()throws {
        for name in ["dx","natural","reflect-dx","reflect-natural","yreflect"] {
            XCTAssertEqual(try displayPositionedInkOnWhite("classic-positioned-compatible-"+name).points,try displayPositionedInkOnWhite("plus-driver-compatible-"+name).points,name)
        }
        let explicit=try displayPositionedInkOnWhite("classic-positioned-compatible-dx"),natural=try displayPositionedInkOnWhite("classic-positioned-compatible-natural")
        XCTAssertEqual(explicit.columnRuns.count,2);XCTAssertEqual(natural.columnRuns.count,2)
        if explicit.columnRuns.count==2,natural.columnRuns.count==2 {
            XCTAssertEqual(explicit.columnRuns[1].minX-explicit.columnRuns[0].minX,40)
            let font=CTFontCreateWithName("Helvetica" as CFString,18,nil);var character=UniChar(72),glyph=CGGlyph(),advance=CGSize.zero
            XCTAssertTrue(CTFontGetGlyphsForCharacters(font,&character,&glyph,1));CTFontGetAdvancesForGlyphs(font,.horizontal,&glyph,&advance,1)
            XCTAssertEqual(natural.columnRuns[1].minX-natural.columnRuns[0].minX,advance.width,accuracy:1,"Compatible natural advances were stretched by world.m11")
            XCTAssertEqual(explicit.columnRuns[0].width,natural.columnRuns[0].width,accuracy:1,"Compatible glyph ink was horizontally stretched")
        }
        XCTAssertEqual(try displayPositionedInkOnWhite("classic-positioned-compatible-scale-metadata").points,explicit.points,"exScale/eyScale conversion metadata must not repeat the captured DC mapping")
    }
    func testClassicPositionedCellHeightAndAverageWidthUseActualFontMetrics()throws {
        let normal=try XCTUnwrap(displayPositionedInkOnWhite("classic-positioned-em-height").bounds),cell=try XCTUnwrap(displayPositionedInkOnWhite("classic-positioned-cell-height").bounds)
        let font=CTFontCreateWithName("Arial" as CFString,18,nil),scale=18/(CTFontGetAscent(font)+CTFontGetDescent(font))
        XCTAssertEqual(cell.height,normal.height*scale,accuracy:2);XCTAssertLessThan(cell.height,normal.height)
        let small=try XCTUnwrap(displayPositionedInkOnWhite("classic-positioned-width10").bounds),large=try XCTUnwrap(displayPositionedInkOnWhite("classic-positioned-width20").bounds)
        XCTAssertEqual(large.width,small.width*2,accuracy:2);XCTAssertEqual(large.height,small.height,accuracy:1)
        let a=try displayPositionedInkOnWhite("classic-positioned-width10-natural"),b=try displayPositionedInkOnWhite("classic-positioned-width20-natural")
        XCTAssertEqual(a.columnRuns.count,3);XCTAssertEqual(b.columnRuns.count,3)
        if a.columnRuns.count==3,b.columnRuns.count==3 {XCTAssertEqual(b.columnRuns[1].minX-b.columnRuns[0].minX,2*(a.columnRuns[1].minX-a.columnRuns[0].minX),accuracy:2)}
        XCTAssertGreaterThan(try displayPositionedInkOnWhite("plus-driver-cmap-fallback").points.count,50,"Unicode cmap path may use native font substitution")
    }
    func testPositionedTextBrushesAndMalformedRecordsKeepOriginalBytes()throws {
        let normal=try image("plus-driver-positioned.emf"),gradient=try image("plus-driver-gradient.emf"),hatch=try image("plus-driver-hatch.emf")
        var red=0,blue=0,pattern=0
        for y in 10..<30 {for x in 6..<80 {let a=try displayRGBOnWhite(gradient,x,y),b=try displayRGBOnWhite(hatch,x,y),n=try displayRGBOnWhite(normal,x,y);if a[0]>0.2 && a[2]<0.3 && a[1]<0.5{red+=1};if a[2]>0.2 && a[0]<0.3 && a[1]<0.5{blue+=1};if n[0]<0.5 && (b[0]>0.5 || b[2]>0.5){pattern+=1}}}
        XCTAssertGreaterThan(red,5);XCTAssertGreaterThan(blue,5);XCTAssertGreaterThan(pattern,20)
        let names=try FileManager.default.contentsOfDirectory(at:fixtures,includingPropertiesForKeys:nil).filter{$0.lastPathComponent.hasPrefix("unsupported-positioned-text-")}
        XCTAssertGreaterThanOrEqual(names.count,15)
        let budgetDiagnostics=["unsupported-positioned-text-driver-per-call-budget.emf":"positioned text unit limit",
                               "unsupported-positioned-text-driver-aggregate-budget.emf":"aggregate positioned text unit limit"]
        for url in names {
            let bytes=try Data(contentsOf:url)
            XCTAssertThrowsError(try MetafileImageDecoder.convert(bytes),url.lastPathComponent) { error in
                if let expected=budgetDiagnostics[url.lastPathComponent] {
                    guard let failure=error as? MetafileImageFailure,case .failed(let diagnostic)=failure else {
                        return XCTFail("\(url.lastPathComponent) must reach explicit positioned budget, not deadline/runtime/output failure: \(error)")
                    }
                    XCTAssertTrue(diagnostic.contains(expected),"\(url.lastPathComponent): expected '\(expected)', got '\(diagnostic)'")
                }
            }
            XCTAssertEqual(try Data(contentsOf:url),bytes)
        }
    }

}

extension MetafileImageTests {
    private func booleanPixels(_ name:String)throws->PenPixels {
        try booleanPixels(image(name),name:name)
    }
    private func booleanPixels(_ value:ComparisonImage,name:String)throws->PenPixels {
        let width=64,height=64
        let cropped=try interior(value,width:width,height:height,emf:name.hasSuffix(".emf"),name:name)
        var bytes=[UInt8](repeating:0,count:width*height*4)
        try bytes.withUnsafeMutableBytes {storage in
            let context=try XCTUnwrap(CGContext(data:storage.baseAddress,width:width,height:height,bitsPerComponent:8,bytesPerRow:width*4,space:try XCTUnwrap(CGColorSpace(name:CGColorSpace.sRGB)),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue|CGBitmapInfo.byteOrder32Big.rawValue))
            context.interpolationQuality = .none;context.draw(cropped,in:CGRect(x:0,y:0,width:width,height:height))
        }
        return .init(width:width,height:height,bytes:bytes)
    }
    private func booleanGray(_ pixels:PenPixels,_ x:Int,_ y:Int,_ expected:Int,_ message:String,file:StaticString = #filePath,line:UInt = #line) {
        let actual=pixels.pixel(x,y)
        for channel in 0..<3 {XCTAssertEqual(Double(actual[channel]),Double(expected),accuracy:1,"\(message) sample(\(x),\(y))=\(actual)",file:file,line:line)}
        XCTAssertEqual(actual[3],255,"\(message): Boolean DC/covered interior must remain opaque",file:file,line:line)
    }
    /// Explicitly unpainted samples distinguish file-backed WMF alpha from the
    /// separately observed classic EMF initial opaque device surface. Painted
    /// white brush/pattern pixels must continue to use booleanGray(...,255).
    private func booleanUnpainted(_ pixels:PenPixels,_ x:Int,_ y:Int,wmf:Bool,_ message:String,file:StaticString=#filePath,line:UInt=#line) {
        if wmf {XCTAssertEqual(pixels.pixel(x,y),[0,0,0,0],message,file:file,line:line)}
        else {booleanGray(pixels,x,y,255,message,file:file,line:line)}
    }
    func testClassicBooleanROP2AllSixteenBrushAndPenTruthTables()throws {
        // P=11001100,D=10101010 enumerates all four P/D input combinations
        // twice. Hence each operation's specified truth nibble repeats twice;
        // no implementation Boolean-expression table is copied into this oracle.
        for name in ["classic-rop2-matrix.emf","wmf-rop2-matrix.wmf"] {
            let value=try booleanPixels(name)
            for operation in 1...16 {
                let expected=(operation-1)*17,x=(operation-1)*4+2
                booleanGray(value,x,10,expected,"\(name) brush ROP2=\(operation)")
                booleanGray(value,x,32,expected,"\(name) pen ROP2=\(operation)")
            }
            booleanGray(value,2,50,170,name+" untouched destination")
        }
    }
    func testClassicBooleanROP3All256TruthTablesForEachEMFBitmapRecord()throws {
        for kind in ["bitblt","stretchblt","stretchdibits"] {
            let name="classic-rop3-matrix-"+kind+".emf",value=try booleanPixels(name)
            // The source data itself encodes all eight independent truth rows:
            // P=11110000,S=11001100,D=10101010. The byte is its own oracle.
            for truth in 0..<256 {booleanGray(value,(truth%16)*4+2,(truth/16)*4+2,truth,"\(kind) ROP3=\(truth)")}
        }
    }
    func testClassicBooleanROP3All256TruthTablesForEachWMFDIBRecord()throws {
        for kind in ["dibbitblt","dibstretchblt","stretchdib"] {
            let name="wmf-rop3-matrix-"+kind+".wmf",value=try booleanPixels(name)
            for truth in 0..<256 {booleanGray(value,(truth%16)*4+2,(truth/16)*4+2,truth,"\(kind) ROP3=\(truth)")}
        }
    }
    func testClassicBooleanSourceIndependentOmittedBitmapsAndIrrelevantNullPatterns()throws {
        let independent=[0x00,0x05,0x0a,0x0f,0x50,0x55,0x5a,0x5f,0xa0,0xa5,0xaa,0xaf,0xf0,0xf5,0xfa,0xff]
        for name in ["wmf-rop3-patblt.wmf"]+["bitblt","stretchblt","stretchdibits"].map({"classic-rop3-no-source-"+$0+".emf"}) {
            let value=try booleanPixels(name)
            for(index,expected)in independent.enumerated(){booleanGray(value,(index%4)*16+8,(index/4)*16+8,expected,name)}
        }
        for kind in ["bitblt","stretchblt"] {
            let value=try booleanPixels("classic-rop3-no-source-transform-"+kind+".emf")
            booleanGray(value,24,16,240,kind+" PATCOPY ignores unused zero XformSrc")
            booleanGray(value,24,44,85,kind+" DSTINVERT ignores unused skew XformSrc")
            booleanGray(value,60,60,170,kind+" unused source metadata preserves outside D")
        }
        for kind in ["bitblt","stretchblt","stretchdibits"] {
            let value=try booleanPixels("classic-rop3-null-pattern-"+kind+".emf")
            booleanGray(value,24,24,204,kind+" source copy must ignore absent P")
            booleanGray(value,48,48,170,kind+" source copy must retain outside D")
        }
    }
    func testClassicBooleanWMFWithoutBitmapReservedWordFormsHaveAll16PatternDestinationFunctions()throws {
        let independent=[0x00,0x05,0x0a,0x0f,0x50,0x55,0x5a,0x5f,0xa0,0xa5,0xaa,0xaf,0xf0,0xf5,0xfa,0xff]
        for kind in ["bitblt","stretchblt","dibbitblt","dibstretchblt"] {
            let value=try booleanPixels("wmf-rop3-without-bitmap-"+kind+".wmf")
            for(index,expected)in independent.enumerated(){booleanGray(value,(index%4)*16+8,(index/4)*16+8,expected,"Without Bitmap \(kind), ignored nonzero ReservedWORD")}
        }
    }
    func testClassicBooleanOpaqueWhiteBackdropAndProgressiveClippedDestination()throws {
        func assertUntouched(_ value:PenPixels,_ name:String) {
            if name.hasSuffix(".wmf") {
                // These synthetic PATBLT fixtures never paint this point.
                // Retained Windows full-frame WMFs establish transparent
                // unpainted output, distinct from the white RGB operand used
                // by Boolean reads below. These two wires are not themselves
                // independently captured Windows full-frame references.
                XCTAssertEqual(value.pixel(60,60),[0,0,0,0],name+" untouched WMF retains transparent output")
            } else {
                booleanGray(value,60,60,255,name+" outside retained opaque white")
            }
        }
        for name in ["classic-rop3-white-backdrop.emf","wmf-rop3-white-backdrop.wmf"] {
            let value=try booleanPixels(name)
            booleanGray(value,24,24,0,name+" inverts white DC to black")
            assertUntouched(value,name)
        }
        for(name,once)in[("classic-rop3-successive.emf",240),("wmf-rop3-successive.wmf",0)] {
            let value=try booleanPixels(name)
            booleanGray(value,12,12,once,name+" one operation")
            booleanGray(value,20,20,once,name+" clipped second operation must not paint here")
            booleanGray(value,30,30,255,name+" second XOR/invert restores previous destination")
            booleanGray(value,52,12,255,name+" RestoreDC removes captured middle clip")
            assertUntouched(value,name)
        }
    }
    func testClassicBooleanROP2ClipTransformAndSavedStateRemainDeviceCorrect()throws {
        for name in ["classic-rop2-state.emf","wmf-rop2-state.wmf"] {
            let value=try booleanPixels(name)
            booleanGray(value,16,16,102,name+" XOR within captured device clip")
            booleanGray(value,4,4,170,name+" outside captured clip")
            booleanGray(value,40,16,204,name+" restored CopyPen and mapping")
            booleanGray(value,52,40,170,name+" final NOP preserves destination")
        }
    }
    func testClassicBooleanPatternBrushOriginRestoreAndWorldScaleUseDevicePhase()throws {
        let value=try booleanPixels("classic-rop3-pattern-state.emf")
        for y in 2..<14 {for x in 2..<22 {
            let expected=(x+y)%2==0 ? 0:255
            booleanGray(value,x,y,expected,"pattern original phase")
            booleanGray(value,x,y+24,expected,"RestoreDC restores pattern phase")
            booleanGray(value,x+32,y+24,expected,"world scale must not stretch device pattern")
        }}
        // Origin(1,0) shifts the checker, and XOR with the white destination
        // reverses it again. Combined result equals the original phase here.
        for y in 2..<14 {for x in 34..<54 {booleanGray(value,x,y,(x+y)%2==0 ? 0:255,"shifted P xor white D under saved clip")}}
        booleanGray(value,28,8,255,"pattern clipping left")
        booleanGray(value,60,8,255,"pattern clipping right")
    }
    func testClassicBooleanCoverageIsIndependentOfAntialiasedOperandColor()throws {
        let actual=try booleanPixels("classic-rop2-coverage.emf")
        let reference=try XCTUnwrap(ComparisonImage(bytes:Data("<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\"><rect width=\"64\" height=\"64\" fill=\"white\"/><rect x=\"8.5\" y=\"8.5\" width=\"24\" height=\"24\" fill=\"black\"/></svg>".utf8)))
        let expected=try booleanPixels(reference,name:"independent native SVG coverage")
        for(x,y)in[(8,16),(32,16),(16,8),(16,32),(8,8),(32,32),(16,16),(4,4)] {
            let a=actual.pixel(x,y),b=expected.pixel(x,y)
            for channel in 0..<4{XCTAssertEqual(Double(a[channel]),Double(b[channel]),accuracy:1,"Boolean coverage differs from independent fractional rectangle at \(x),\(y): \(a) vs \(b)")}
        }
    }
    func testClassicBooleanSourceCropMirrorAndPositiveScaleUseSourceWorldCoordinates()throws {
        let value=try image("classic-rop3-source-transform.emf")
        try primary(value,1,20,16);try primary(value,2,44,16)
        try primary(value,2,20,44);try primary(value,1,44,44)
        let scaled=try image("classic-rop3-source-scale.emf")
        try primary(scaled,1,20,16);try primary(scaled,2,44,16)
        for name in ["classic-rop3-source-bottom-up.emf","wmf-rop3-source-bottom-up.wmf"] {
            let bottom=try image(name)
            try primary(bottom,2,32,20)
            let yellow=try displayRGBOnWhite(bottom,32,44)
            XCTAssertGreaterThan(yellow[0],0.8,name);XCTAssertGreaterThan(yellow[1],0.8,name);XCTAssertLessThan(yellow[2],0.25,name)
        }
    }
    func testPreviouslyUnsupportedROP2XorPaintsAgainstOpaqueWhiteDC()throws {
        let value=try image("unsupported-rop.emf")
        let cyan=try displayRGBOnWhite(value,12,12),yellow=try displayRGBOnWhite(value,58,12)
        for channel in 0..<3 {
            XCTAssertEqual(cyan[channel],[CGFloat(0),1,1][channel],accuracy:1.0/255)
            XCTAssertEqual(yellow[channel],[CGFloat(1),1,0][channel],accuracy:1.0/255)
        }
    }
    func testMalformedClassicBooleanRecordsAndUnrepresentableOperandsRefuseExplicitly()throws {
        // Historical filenames retain their bytes; newly measured32bpp and
        // source-omitted WMF playback now have explicit positive coverage.
        let accepted:Set<String>=["unsupported-raster-device-bitblt.wmf","unsupported-raster-device-stretchblt.wmf","unsupported-raster-wmf-without-bitmap-source-bitblt.wmf","unsupported-raster-wmf-without-bitmap-source-stretchblt.wmf"]
        let names=try FileManager.default.contentsOfDirectory(atPath:fixtures.path).filter{$0.hasPrefix("unsupported-raster-") && !accepted.contains($0)}.sorted()
        XCTAssertEqual(names.count,32,"Enroll every independently framed Boolean refusal")
        for name in names {
            let original=try data(name)
            XCTAssertThrowsError(try MetafileImageDecoder.convert(original),name) {error in
                if name=="unsupported-raster-device-pixel-budget.emf" {
                    guard let failure=error as? MetafileImageFailure,case .failed(let diagnostic)=failure else{return XCTFail("Boolean pixel budget must fail explicitly, not by timeout/runtime/output: \(error)")}
                    let lower=diagnostic.lowercased()
                    XCTAssertTrue(lower.contains("raster") && (lower.contains("budget") || lower.contains("limit")),"Missing explicit native raster budget diagnostic: \(diagnostic)")
                }
            }
            XCTAssertEqual(try data(name),original)
        }
        // Shared image consumers must propagate refusal rather than expose an
        // approximate successful image. Representative failures cover each input.
        for name in ["unsupported-raster-required-source-bitblt.emf","unsupported-raster-required-pattern-stretchdibits.emf","unsupported-raster-patblt-source.wmf","unsupported-raster-source-transform.emf"] {XCTAssertNil(ComparisonImage(bytes:try data(name)),name)}
    }
}

extension MetafileImageTests {
    private func transferRGB(_ pixels:PenPixels,_ x:Int,_ y:Int,_ expected:[Int],_ message:String,file:StaticString = #filePath,line:UInt = #line) {
        let actual=pixels.pixel(x,y)
        for channel in 0..<3 {XCTAssertEqual(Double(actual[channel]),Double(expected[channel]),accuracy:1,"\(message) pixel(\(x),\(y))=\(actual)",file:file,line:line)}
        XCTAssertEqual(actual[3],255,message,file:file,line:line)
    }
    func testClassicMaskBltAllForegroundAndBackgroundTruthBytes()throws {
        // Literal P=F0,S=CC,D=AA enumerate the three-input truth table in
        // their eight bit positions. A masked foreground n must return n;
        // the opposite selector independently returns its complemented table.
        let name="classic-maskblt-matrix.emf",before=try data(name)
        let started=ProcessInfo.processInfo.systemUptime
        let pixels:PenPixels
        do {
            // Decode once with the ordinary deadline. Keep the real failure
            // visible instead of ComparisonImage's intentionally failable API.
            let helper=ProcessInfo.processInfo.environment["TURTLEGIT_GROUP_METAFILE_HELPER"].map { URL(fileURLWithPath:$0) }
            let svg=try XCTUnwrap(MetafileImageDecoder.convert(before,executable:helper),"Expected metafile output for "+name)
            let rendered=try XCTUnwrap(ComparisonImage(bytes:svg),"Could not rasterize decoded "+name)
            pixels=try booleanPixels(rendered,name:name)
        } catch {
            XCTFail("\(name) decoder failed after \(ProcessInfo.processInfo.systemUptime-started)s: \(error)")
            throw error
        }
        for n in 0..<256 {
            booleanGray(pixels,(n%16)*4+1,(n/16)*4+2,n,"ROP4 foreground \(n)")
            booleanGray(pixels,(n%16)*4+3,(n/16)*4+2,255-n,"ROP4 background \(255-n)")
        }
        XCTAssertEqual(try data(name),before)
    }
    func testClassicMaskSelectorsOffsetsAndUnusedOperands()throws {
        for name in ["classic-maskblt-copy.emf","classic-maskblt-swapped-palette.emf","classic-maskblt-unused-mask-palette.emf"] {
            let pixels=try booleanPixels(name)
            transferRGB(pixels,16,16,[255,0,0],name+" mask bit 1")
            transferRGB(pixels,32,16,[0,0,255],name+" mask bit 0")
            transferRGB(pixels,4,4,[0,0,255],name+" outside")
        }
        // renderToSvg initializes the GDI canvas to opaque white before any
        // record. Absence of a painted base does not make this route transparent.
        let defaultDC=try booleanPixels("classic-maskblt-default-destination.emf")
        transferRGB(defaultDC,16,16,[255,0,0],"Mask foreground paints the initial white DC")
        XCTAssertEqual(defaultDC.pixel(32,16),[255,255,255,255],"DSTCOPY preserves exact initial white DC RGBA")
        XCTAssertEqual(defaultDC.pixel(4,4),[255,255,255,255],"Outside coverage preserves initial white DC RGBA")
        let nilMask=try booleanPixels("classic-maskblt-no-mask.emf")
        booleanGray(nilMask,16,16,85,"No mask ignores source-dependent background and unused NaN source transform")
        booleanGray(nilMask,4,4,170,"No mask outside destination")
        let noSource=try booleanPixels("classic-maskblt-no-source.emf")
        booleanGray(noSource,16,16,240,"Foreground uses selected pattern without a source")
        booleanGray(noSource,32,16,85,"Background inverts destination without a source")
        let cropEdge=try booleanPixels("classic-maskblt-crop-edge.emf")
        transferRGB(cropEdge,12,12,[255,0,0],"Selected crop interior is red")
        let boundary=cropEdge.pixel(16,12)
        XCTAssertEqual(boundary[1],0,"Antialiased destination edge must not sample green one past the selected source crop")
        XCTAssertGreaterThan(boundary[0],0,"Fractional destination edge must contain selected red source coverage")
        XCTAssertGreaterThan(boundary[2],0,"Fractional destination edge retains uncovered blue destination")
        let offset=try booleanPixels("classic-maskblt-offset.emf")
        transferRGB(offset,12,16,[255,0,0],"Mask offset retains selected bits")
        transferRGB(offset,20,16,[0,0,255],"Mask offset moves the bit transition")
    }
    func testClassicPlgBltRepeatingMaskParallelogramClipAndMirroring()throws {
        let shear=try booleanPixels("classic-plgblt-mask-shear.emf")
        transferRGB(shear,14,24,[255,0,0],"Skewed repeating mask foreground")
        transferRGB(shear,18,25,[0,0,255],"Skewed repeating mask destination preservation")
        transferRGB(shear,34,28,[0,0,255],"Destination clip excludes source ink")
        transferRGB(shear,52,12,[0,255,0],"RestoreDC releases the clip for the next masked transfer")
        let mirrored=try booleanPixels("classic-plgblt-mask-mirror.emf")
        transferRGB(mirrored,40,16,[255,0,0],"Mirrored parallelogram maps source-left to destination-right")
        transferRGB(mirrored,24,16,[0,0,255],"Mirrored mask preserves the opposite side")
        let noMask=try booleanPixels("classic-plgblt-no-mask.emf")
        transferRGB(noMask,16,16,[255,0,0],"Optional mask absent copies source")
        transferRGB(noMask,4,4,[0,0,255],"Optional mask absent still bounds destination")
    }
    func testClassicTransparentBltRGBIndexedAndBottomUpCroppedSources()throws {
        for name in ["classic-transparentblt-key.emf","classic-transparentblt-indexed.emf","classic-transparentblt-crop-bottom-up.emf"] {
            let before=try data(name),pixels=try booleanPixels(name)
            transferRGB(pixels,16,16,[0,0,255],name+" exact red color key preserves blue destination")
            transferRGB(pixels,32,16,[0,255,0],name+" non-key green is copied")
            transferRGB(pixels,4,4,[0,0,255],name+" source crop/world translation remain bounded")
            XCTAssertEqual(try data(name),before)
        }
        let bottom=try booleanPixels("classic-transparentblt-crop-bottom-up.emf")
        transferRGB(bottom,32,32,[255,255,0],"Bottom-up crop retains the distinct lower source row")
    }
    func testClassicAlphaBlendPixelConstantCombinedZeroAndIgnoredFlags()throws {
        let cases:[(String,[Int])]=[("classic-alphablend-pixel.emf",[128,0,127]),("classic-alphablend-constant.emf",[128,0,127]),("classic-alphablend-both.emf",[64,0,191]),("classic-alphablend-zero.emf",[0,0,255]),("classic-alphablend-ignored-flags.emf",[255,0,0])]
        for(name,expected)in cases {
            let before=try data(name),pixels=try booleanPixels(name)
            transferRGB(pixels,16,16,expected,name+" specified alpha equation")
            transferRGB(pixels,4,4,[0,0,255],name+" outside remains unchanged")
            XCTAssertEqual(try data(name),before)
        }
    }
    func testClassicTransferMalformedDIBMasksBlendAndGeometryRefuseWholeImage()throws {
        let names=try FileManager.default.contentsOfDirectory(atPath:fixtures.path).filter{$0.hasPrefix("unsupported-transfer-")}.sorted()
        XCTAssertEqual(names.count,18,"Enroll each independently framed transfer refusal")
        for name in names {
            let before=try data(name)
            XCTAssertThrowsError(try MetafileImageDecoder.convert(before),name)
            XCTAssertNil(ComparisonImage(bytes:before),name+" must not expose earlier/later painted partial success")
            XCTAssertEqual(try data(name),before)
        }
    }
}

extension MetafileImageTests {
    func testClassicExtendedPenCustomOddCosmeticAndBuiltInDashPixels() throws {
        let custom=try booleanPixels("classic-extpen-custom.emf")
        for x in [10,22,34,46] {transferRGB(custom,x,16,[255,0,0],"Geometric logical custom dash")}
        for x in [18,30,42,54] {booleanGray(custom,x,16,255,"Custom dash gap")}
        let mixedZero=try booleanPixels("classic-extpen-mixed-zero.emf")
        for x in 10..<54 {transferRGB(mixedZero,x,16,[255,0,0],"A mixed-zero user dash retains its nonzero on lengths and zero gaps")}
        let zeroRound=try booleanPixels("classic-extpen-zero-on-round.emf"),zeroFlat=try booleanPixels("classic-extpen-zero-on-flat.emf")
        // Nonzero gap advances a zero-length on segment. Round caps paint real
        // dots at those positions; flat caps have no area and paint nothing.
        for x in [8,12,16,20,24,28,32,36,40,44,48,52] {transferRGB(zeroRound,x,32,[255,0,0],"Round cap retains zero-length user dash dot")}
        XCTAssertGreaterThan(zeroRound.pixel(10,30)[1],100,"Zero-length round dots must retain curved inter-dot gaps rather than a solid wide line")
        for y in 28..<36 {for x in 10..<54 {booleanGray(zeroFlat,x,y,255,"Flat zero-length on segments have no painted area")}}
        let odd=try booleanPixels("classic-extpen-odd.emf")
        for x in [10,20,31,38,48] {transferRGB(odd,x,16,[255,0,0],"Odd dash sequence alternates across wrap")}
        for x in [18,25,35,44,53] {booleanGray(odd,x,16,255,"Odd dash inverted gap")}
        let cosmetic=try booleanPixels("classic-extpen-cosmetic-scale.emf")
        let deviceReference=try XCTUnwrap(ComparisonImage(bytes:Data("<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\"><rect width=\"64\" height=\"64\" fill=\"white\"/><path d=\"M8.5 32.5H56.5\" stroke=\"red\" stroke-width=\"1\" stroke-dasharray=\"8 4\"/></svg>".utf8)))
        let expected=try booleanPixels(deviceReference,name:"independent device-pen reference")
        for y in 30...34 {for x in 8..<56 {for c in 0..<4 {XCTAssertEqual(Double(cosmetic.pixel(x,y)[c]),Double(expected.pixel(x,y)[c]),accuracy:1,"Cosmetic width/dashes must remain device-sized under world scale at \(x),\(y)")}}}
        for x in [18,30,42,54] {booleanGray(cosmetic,x,32,255,"Cosmetic device gap")}
        booleanGray(cosmetic,12,35,255,"Cosmetic width does not scale")
        let hairline=try booleanPixels("classic-extpen-width-zero-scale.emf")
        for x in 10..<54 {transferRGB(hairline,x,32,[255,0,0],"Zero-width geometric pen is a device hairline under world scale");booleanGray(hairline,x,31,255,"Device hairline upper neighbor");booleanGray(hairline,x,33,255,"Device hairline lower neighbor")}
        XCTAssertEqual(try booleanPixels("classic-extpen-cosmetic-known-cap-join.emf").bytes,try booleanPixels("classic-extpen-cosmetic.emf").bytes,"Known cap/join encodings are ignored for cosmetic pens")
        let alternate=try booleanPixels("classic-extpen-alternate.emf")
        let row=(10..<54).map{alternate.pixel($0,16)[1]<200}
        XCTAssertGreaterThan(zip(row,row.dropFirst()).filter{$0.0 != $0.1}.count,30,"ALTERNATE must paint alternating device pixels")
        // Literal source coordinates at axis-aligned and 45-degree device
        // paths give an independent pixel oracle without duplicating a general
        // line rasterizer or assuming Windows-exact arbitrary-angle stepping.
        let vertical=try booleanPixels("classic-extpen-alternate-vertical.emf"),diagonal=try booleanPixels("classic-extpen-alternate-diagonal.emf")
        for n in 10..<54 {
            if n%2==0 {transferRGB(vertical,16,n,[255,0,0],"Vertical alternating device pixel");transferRGB(diagonal,n,n,[255,0,0],"Diagonal alternating device pixel")}
            else {booleanGray(vertical,16,n,255,"Vertical alternate gap");booleanGray(diagonal,n,n,255,"Diagonal alternate gap")}
            booleanGray(vertical,15,n,255,"Vertical device pen remains one pixel wide")
            booleanGray(diagonal,n,n+1,255,"Diagonal device pen does not antialias into adjacent cells")
        }
        let joined=try booleanPixels("classic-extpen-alternate-polyline.emf")
        transferRGB(joined,12,16,[255,0,0],"Joined polyline initial leg phase")
        booleanGray(joined,13,16,255,"Joined corner consumes one shared device position")
        for y in 17..<39 {if y%2==1 {transferRGB(joined,13,y,[255,0,0],"ALTERNATE phase continues through polyline corner")}else{booleanGray(joined,13,y,255,"Joined polyline alternate gap")}}
        let clipped=try booleanPixels("classic-extpen-alternate-transform-clip.emf")
        for x in 10..<54 {
            if (16..<40).contains(x) && x%2==0 {transferRGB(clipped,x,32,[255,0,0],"Transformed alternate remains device-spaced inside DC clip")}else{booleanGray(clipped,x,32,255,"Clip does not restart phase or paint outside coverage")}
            booleanGray(clipped,x,33,255,"Transformed alternate device width stays one pixel")
        }
        for name in ["dash","dot","dashdot","dashdotdot"] {
            let pixels=try booleanPixels("classic-extpen-"+name+".emf")
            let ink=(8..<56).filter{pixels.pixel($0,16)[1]<128}.count
            XCTAssertGreaterThan(ink,4,name);XCTAssertLessThan(ink,46,name+" must retain real gaps")
        }
    }
    func testClassicExtendedPenCapsJoinsAndInsideFramePaintActualBounds() throws {
        let flat=try booleanPixels("classic-extpen-cap-flat.emf"),round=try booleanPixels("classic-extpen-cap-round.emf"),square=try booleanPixels("classic-extpen-cap-square.emf")
        booleanGray(flat,13,32,255,"Flat cap has no endpoint extension")
        transferRGB(round,13,32,[255,0,0],"Round cap extends endpoint")
        transferRGB(square,13,32,[255,0,0],"Square cap extends endpoint")
        booleanGray(round,12,28,255,"Round cap excludes square corner")
        transferRGB(square,12,28,[255,0,0],"Square cap includes corner")
        let dashSquare=try booleanPixels("classic-extpen-dashcap-square.emf"),dashFlat=try booleanPixels("classic-extpen-dashcap-flat.emf"),dashRound=try booleanPixels("classic-extpen-dashcap-round.emf")
        // Width8 gives a radius4 cap at (24,32). The entire pixel (27,28)
        // lies outside that disk (nearest corner distance sqrt(18)>4), while
        // its whole area remains inside the square cap. These are stable
        // geometric interiors/exteriors rather than antialias edge guesses.
        transferRGB(dashSquare,27,28,[255,0,0],"Square cap applies to each custom dash corner")
        booleanGray(dashFlat,25,32,255,"Flat custom dash does not extend into gap")
        booleanGray(dashRound,27,28,255,"Round custom dash excludes complete square corner pixel")
        booleanGray(dashSquare,32,32,255,"Square custom dash retains remaining gap")
        // Pixel(27,29) crosses the circle: one corner has distance sqrt(13)<4,
        // another distance5>4. Require actual partial coverage, with exact
        // opaque red/white compositing channels. Different native curve
        // flatteners need not assign the same 8-bit area to this edge cell.
        let edge=dashRound.pixel(27,29)
        XCTAssertEqual(edge[0],255);XCTAssertEqual(edge[3],255)
        XCTAssertEqual(edge[1],edge[2]);XCTAssertGreaterThan(edge[1],0);XCTAssertLessThan(edge[1],255)
        let miter=try booleanPixels("classic-extpen-join-miter.emf"),bevel=try booleanPixels("classic-extpen-join-bevel.emf"),rounded=try booleanPixels("classic-extpen-join-round.emf")
        func tipInk(_ p:PenPixels)->Int {(7..<16).reduce(0){sum,y in sum+(27..<37).filter{p.pixel($0,y)[1]<128}.count}}
        let floatHigh=try booleanPixels("classic-extpen-miter-float-high.emf"),uintHigh=try booleanPixels("classic-extpen-miter-uint-high.emf"),floatLow=try booleanPixels("classic-extpen-miter-float-low.emf")
        XCTAssertEqual(floatHigh.bytes,uintHigh.bytes,"Windows FLOAT and normative UINT miter records must paint equivalent high-limit joins")
        XCTAssertEqual(try booleanPixels("classic-extpen-miter-restored.emf").bytes,uintHigh.bytes,"RestoreDC must restore actual miter limit before the extended pen outline")
        XCTAssertGreaterThan(tipInk(floatHigh),tipInk(floatLow),"Actual SETMITERLIMIT low FLOAT cuts the miter tip to a bevel")
        XCTAssertGreaterThan(tipInk(miter),tipInk(rounded),"Miter join retains extended tip")
        XCTAssertGreaterThan(tipInk(rounded),tipInk(bevel),"Round and bevel joins paint distinct actual outlines")
        for kind in ["rectangle","ellipse","roundrect"] {
            let pixels=try booleanPixels("classic-extpen-inside-"+kind+".emf")
            transferRGB(pixels,14,32,[255,0,0],"InsideFrame stroke remains inside "+kind)
            booleanGray(pixels,9,32,255,"InsideFrame must not escape original bounds "+kind)
            booleanGray(pixels,32,32,255,"InsideFrame hollow center "+kind)
        }
        let open=try booleanPixels("classic-extpen-inside-open.emf")
        transferRGB(open,32,29,[255,0,0],"InsideFrame open line remains centered")
        transferRGB(open,32,34,[255,0,0],"InsideFrame open line lower half")
    }
    func testClassicExtendedPenHatchDIBBrushesStateClipAndROP2() throws {
        var patterns=Set<Data>()
        for hatch in 0..<6 {
            let p=try booleanPixels("classic-extpen-hatch-\(hatch).emf")
            var red=0,white=0,signature=[UInt8]()
            for y in 27..<37 {for x in 12..<52 {let pixel=p.pixel(x,y);signature.append(pixel[1]);if pixel[0]>240 && pixel[1]<15 {red+=1};if pixel[1]>240 {white+=1}}}
            XCTAssertGreaterThan(red,8,"Hatch \(hatch) actual stroke ink");XCTAssertGreaterThan(white,8,"Hatch \(hatch) actual gaps")
            patterns.insert(Data(signature))
        }
        XCTAssertEqual(patterns.count,6,"Six classic hatch stroke styles must remain distinct")
        let nullBrush=try booleanPixels("classic-extpen-null-brush.emf")
        for y in 26..<38 {for x in 8..<56 {booleanGray(nullBrush,x,y,255,"Valid geometric solid pen with NULL brush paints no ink")}}
        let dib=try booleanPixels("classic-extpen-dib.emf")
        var red=0,blue=0
        for y in 28..<36 {for x in 12..<52 {let p=dib.pixel(x,y);if p[0]>240 && p[2]<15 {red+=1};if p[2]>240 && p[0]<15 {blue+=1}}}
        XCTAssertGreaterThan(red,80);XCTAssertGreaterThan(blue,80,"DIB pen brush must retain both source colors and ignored offset gap")
        let state=try booleanPixels("classic-extpen-state.emf")
        transferRGB(state,20,16,[255,0,0],"Transformed pen inside saved clip")
        booleanGray(state,40,16,255,"Saved clip bounds remain active")
        transferRGB(state,40,48,[255,0,0],"RestoreDC restores selected extended pen and clip/world state")
        let rop=try booleanPixels("classic-extpen-rop2.emf")
        booleanGray(rop,32,32,0,"Extended pen participates in R2_XORPEN white XOR white")
        booleanGray(rop,32,40,255,"ROP2 does not paint outside stroke coverage")
    }
    func testClassicExtendedPenMalformedArraysDIBOffsetsAndStylesRefuseWholeImage() throws {
        let names=try FileManager.default.contentsOfDirectory(atPath:fixtures.path).filter{$0.hasPrefix("unsupported-extpen-")}.sorted()
        XCTAssertEqual(names.count,21,"Each independently framed extended pen refusal remains enrolled")
        for name in names {
            let before=try data(name)
            XCTAssertThrowsError(try MetafileImageDecoder.convert(before),name)
            XCTAssertNil(ComparisonImage(bytes:before),name+" must refuse the complete image including earlier valid paint")
            XCTAssertEqual(try data(name),before,"Extended pen conversion must never modify source bytes")
        }
    }
}

extension MetafileImageTests {
    func testClassicRegionFillPaintInvertExplicitBrushAndWMFObjectLifetime() throws {
        for prefix in ["classic-region-","wmf-classic-region-"] {
            let fill=try booleanPixels(prefix+"fill-preserve."+(prefix.hasPrefix("wmf") ? "wmf":"emf"))
            transferRGB(fill,20,16,[255,0,0],"FillRgn uses explicit brush")
            transferRGB(fill,50,2,[0,0,255],"FillRgn must preserve selected current brush")
            booleanUnpainted(fill,40,16,wmf:prefix.hasPrefix("wmf"),"L-region excludes notch")
            let paint=try booleanPixels(prefix+"paint-current."+(prefix.hasPrefix("wmf") ? "wmf":"emf"))
            transferRGB(paint,20,16,[0,0,255],"PaintRgn uses selected brush")
            let inverse=try booleanPixels(prefix+"invert."+(prefix.hasPrefix("wmf") ? "wmf":"emf"))
            transferRGB(inverse,20,16,[0,255,255],"InvertRgn complements actual red destination")
            transferRGB(inverse,40,16,[255,0,0],"InvertRgn excludes points outside region")
        }
        let empty=try booleanPixels("classic-region-empty.emf")
        for y in stride(from:4,to:64,by:8) {for x in stride(from:4,to:64,by:8) {booleanGray(empty,x,y,255,"Empty classic regions paint no pixels")}}
        let reused=try booleanPixels("wmf-classic-region-slot-reuse.wmf")
        transferRGB(reused,20,16,[255,0,0],"WMF first-free region object participates in fill")
        transferRGB(reused,44,2,[0,255,0],"DeleteObject releases region slot for next brush")
        let copiedClip=try booleanPixels("wmf-classic-region-select-clip-copy-device.wmf")
        transferRGB(copiedClip,16,16,[0,255,0],"Selected region clip copies geometry before object deletion/reuse")
        booleanUnpainted(copiedClip,32,16,wmf:true,"Selected region clip uses initial device mapping, not current scaled DC")
        booleanUnpainted(copiedClip,4,4,wmf:true,"Copied clip remains bounded after region object reuse")
        let mappedRegion=try booleanPixels("wmf-classic-region-select-clip-transformed-region.wmf")
        transferRGB(mappedRegion,16,16,[255,0,0],"Transformed FillRegion paints inside fixed selected device clip")
        transferRGB(mappedRegion,9,16,[0,0,255],"Transformed FrameRegion retains fixed selected clip and X inner border")
        transferRGB(mappedRegion,16,9,[0,0,255],"Transformed FrameRegion logical Y border scales independently")
        booleanUnpainted(mappedRegion,32,32,wmf:true,"Region transform must not transform selected device clip a second time")
        booleanUnpainted(mappedRegion,4,4,wmf:true,"Mapped region cannot escape selected device clip")
        let mappedBitmap=try booleanPixels("wmf-classic-region-select-clip-transformed-bitmap.wmf")
        transferRGB(mappedBitmap,12,12,[255,0,0],"Transformed bitmap coverage paints within initial selected device clip")
        booleanUnpainted(mappedBitmap,32,32,wmf:true,"Raster transfer must not transform selected device clip a second time")
        booleanUnpainted(mappedBitmap,4,4,wmf:true,"Transformed bitmap cannot escape device clip")
        let emptyClip=try booleanPixels("wmf-classic-region-select-empty.wmf")
        XCTAssertTrue(emptyClip.bytes.allSatisfy{$0==0},"A valid empty selected WMF region clips all attempted painting and preserves unpainted alpha")
        let opaqueEmpty=try booleanPixels("classic-region-empty.emf")
        XCTAssertTrue(opaqueEmpty.bytes.allSatisfy{$0==255},"Classic EMF empty-region playback retains its opaque initial surface")
        let combinedClip=try booleanPixels("wmf-classic-region-select-combined-restore.wmf")
        transferRGB(combinedClip,12,12,[255,0,0],"Selected initial-device clip survives current logical mapping and intersection")
        transferRGB(combinedClip,36,36,[255,0,0],"Restored clip retains intersected region interior")
        transferRGB(combinedClip,20,20,[0,0,255],"Restored selected clip retains current-mapped excluded hole")
        transferRGB(combinedClip,44,12,[0,0,255],"Restored clip retains current-mapped intersection limit")
        transferRGB(combinedClip,4,4,[0,0,255],"Save/Restore restores selected boundary after NULL reset")
        let resetClip=try booleanPixels("wmf-classic-region-select-clip-null.wmf")
        transferRGB(resetClip,4,4,[255,0,0],"WMF SelectClipRegion zero restores default clip")
        transferRGB(resetClip,40,40,[255,0,0],"NULL reset removes selected region restriction")
        let restoredClip=try booleanPixels("wmf-classic-region-select-clip-restored.wmf")
        transferRGB(restoredClip,16,16,[255,0,0],"RestoreDC restores copied selected clip after original region deletion")
        transferRGB(restoredClip,32,16,[0,0,255],"Restored clip preserves destination outside copied geometry")
        transferRGB(restoredClip,4,4,[0,0,255],"Saved clip survives intervening NULL reset")
        let zeroIndex=try booleanPixels("wmf-classic-region-zero-index.wmf")
        transferRGB(zeroIndex,20,16,[255,0,0],"Region object slot zero remains valid for FillRegion")
        booleanUnpainted(zeroIndex,40,16,wmf:true,"Region zero is not NULL for FillRegion")
        let negative=try booleanPixels("wmf-classic-region-negative.wmf")
        transferRGB(negative,4,4,[255,0,0],"WMF region scan coordinates preserve signed playback semantics")
        booleanUnpainted(negative,20,4,wmf:true,"Signed region does not wrap into a large unsigned rectangle")
    }
    func testClassicRegionFrameUsesAnisotropicUnionInteriorWithoutBandSeams() throws {
        for ext in ["emf","wmf"] {
            let prefix=ext=="emf" ? "classic-region-frame-":"wmf-classic-region-frame-"
            let union=try booleanPixels(prefix+"union."+ext)
            transferRGB(union,9,32,[255,0,0],"Frame logical X thickness")
            booleanUnpainted(union,12,32,wmf:ext=="wmf","Frame is not stroke-centered or width doubled")
            transferRGB(union,20,10,[255,0,0],"Frame logical Y thickness differs from X")
            booleanUnpainted(union,20,14,wmf:ext=="wmf","Frame Y inner boundary")
            booleanUnpainted(union,20,24,wmf:ext=="wmf","Adjacent region bands must not leave a per-rectangle seam")
            // Explicit macOS rectangular union-boundary strip policy. Exact
            // Windows corner rasterization is not specified by FrameRgn.
            transferRGB(union,30,28,[255,0,0],"Concave anisotropic boundary-strip corner remains inside union")
            booleanUnpainted(union,27,30,wmf:ext=="wmf","Concave frame stops beyond both strip extents")
            transferRGB(union,30,20,[255,0,0],"Frame follows concave union edge")
            booleanUnpainted(union,35,20,wmf:ext=="wmf","Frame stays inside union")
            let hole=try booleanPixels(prefix+"hole."+ext)
            transferRGB(hole,14,32,[255,0,0],"Frame includes inside hole boundary")
            booleanUnpainted(hole,11,32,wmf:ext=="wmf","Hole frame retains interior strip")
            booleanUnpainted(hole,32,32,wmf:ext=="wmf","Frame never fills hole")
            let islands=try booleanPixels(prefix+"islands."+ext)
            transferRGB(islands,9,16,[255,0,0],"First disconnected frame island")
            transferRGB(islands,41,48,[255,0,0],"Second disconnected frame island")
            booleanUnpainted(islands,32,32,wmf:ext=="wmf","Frame never bridges disconnected regions")
        }
        XCTAssertEqual(try booleanPixels("classic-region-frame-negative.emf").bytes,try booleanPixels("classic-region-frame-union.emf").bytes,"Frame negative widths use absolute logical extents")
        let zero=try booleanPixels("classic-region-frame-zero.emf"),zeroX=try booleanPixels("classic-region-frame-zero-x.emf"),zeroY=try booleanPixels("classic-region-frame-zero-y.emf")
        XCTAssertEqual(zero.bytes,try booleanPixels("classic-region-empty.emf").bytes,"Both-zero frame has no area")
        transferRGB(zeroX,32,10,[255,0,0],"Zero-X frame retains horizontal inner borders")
        booleanGray(zeroX,9,32,255,"Zero-X frame has no vertical inner borders")
        transferRGB(zeroY,9,32,[255,0,0],"Zero-Y frame retains vertical inner borders")
        booleanGray(zeroY,32,10,255,"Zero-Y frame has no horizontal inner borders")
        let state=try booleanPixels("classic-region-transform-restore.emf")
        transferRGB(state,20,16,[255,0,0],"Region applies world transform inside saved clip")
        booleanGray(state,40,16,255,"Region retains effective DC clip")
        transferRGB(state,48,48,[0,0,255],"RestoreDC restores clip/world/current brush")
        let rop=try booleanPixels("classic-region-frame-rop2.emf")
        transferRGB(rop,9,20,[0,255,255],"FrameRgn uses actual R2_XORPEN destination")
        booleanGray(rop,20,20,255,"ROP2 frame leaves eroded union interior unchanged")
    }
    func testClassicFloodUsesDestinationConnectivityModesClipPatternsAndSavedState() throws {
        for name in ["classic-flood-surface.emf","classic-flood-border.emf","wmf-classic-flood-surface.wmf","wmf-classic-flood-border.wmf","wmf-classic-flood-legacy-border.wmf"] {
            let pixels=try booleanPixels(name)
            transferRGB(pixels,16,16,[255,0,0],"Flood paints connected seed component")
            if name.hasSuffix(".wmf") {
                transferRGB(pixels,40,16,[255,0,0],"Recorded PS_NULL wall endpoint gaps connect the right component")
                transferRGB(pixels,4,4,[255,0,0],"Recorded PS_NULL enclosure gaps connect the outside component")
            } else {
                booleanGray(pixels,40,16,255,"Closed EMF wall prevents crossing")
                booleanGray(pixels,4,4,255,"Closed EMF enclosure prevents escape")
            }
            transferRGB(pixels,8,16,[0,0,0],"Flood preserves border destination")
            transferRGB(pixels,22,22,name.contains("surface") ? [0,0,255]:[255,0,0],"Surface matches seed color; border traverses non-border colors")
        }
        for suffix in ["surface-mismatch","border-seed","outside","invalid-color","clipped","hollow"] {
            let p=try booleanPixels("classic-flood-noop-"+suffix+".emf")
            booleanGray(p,16,16,255,"Unfillable seed is successful no-op")
            transferRGB(p,22,22,[0,0,255],"No-op preserves destination island")
        }
        for name in ["classic-flood-clip.emf","wmf-classic-flood-clip.wmf"] {
            let p=try booleanPixels(name)
            transferRGB(p,16,16,[255,0,0],"Flood uses effective clip as connectivity boundary")
            booleanUnpainted(p,7,16,wmf:name.hasSuffix(".wmf"),"Flood does not escape left clip")
            booleanUnpainted(p,24,16,wmf:name.hasSuffix(".wmf"),"Flood does not escape right clip")
        }
        for name in ["classic-flood-hatch.emf","wmf-classic-flood-hatch.wmf"] {
            let p=try booleanPixels(name);var red=0,white=0
            for y in 12..<50 {for x in 12..<28 {let c=p.pixel(x,y);if c[0]>240 && c[1]<15 {red+=1};if c[0]>240 && c[1]>240 && c[2]>240 {white+=1}}}
            XCTAssertGreaterThan(red,30,"Flood applies selected hatch over complete captured component")
            XCTAssertGreaterThan(white,30,"Pattern gaps remain actual holes")
            transferRGB(p,22,22,[0,0,255],"Surface flood preserves nonmatching island beneath pattern")
            if name.hasSuffix(".wmf") {transferRGB(p,40,16,[255,0,0],"Cross-hatch ink follows the recorded open wall connectivity")}
            else {booleanGray(p,40,16,255,"Patterned flood does not cross the sealed EMF wall")}
        }
        let blended=try booleanPixels("classic-flood-alpha-destination.emf")
        transferRGB(blended,16,16,[0,0,255],"Flood compares actual alpha-composited destination RGB over white DC")
        booleanGray(blended,7,16,255,"Alpha-derived flood component cannot escape into unpainted white backdrop")
        booleanGray(blended,26,16,255,"Alpha-derived destination component remains bounded")
        let diagonal=try booleanPixels("classic-flood-four-connected.emf")
        transferRGB(diagonal,10,10,[255,0,0],"Seed component contains its single pixel")
        booleanGray(diagonal,11,11,255,"Flood uses four-neighbor connectivity, not diagonal adjacency")
        transferRGB(diagonal,9,10,[0,0,0],"Flood preserves surrounding nonmatching pixels")
        let xor=try booleanPixels("classic-flood-rop2.emf")
        booleanGray(xor,16,16,0,"Flood participates in R2_XORPEN")
        booleanGray(xor,32,16,255,"Flood ROP2 leaves pixels outside clip unchanged")
        let state=try booleanPixels("classic-flood-transform-restore.emf")
        transferRGB(state,16,16,[255,0,0],"Flood seed uses current transform")
        booleanGray(state,30,16,255,"Transformed flood remains clipped")
        transferRGB(state,48,48,[0,0,255],"Flood preserves current brush and restores saved DC state")
    }
    func testClassicRegionFloodMalformedRecordsRefuseCompleteImageWithoutSourceChanges() throws {
        let names=try FileManager.default.contentsOfDirectory(atPath:fixtures.path).filter{$0.hasPrefix("unsupported-classic-region-") || $0.hasPrefix("unsupported-wmf-classic-region-")}.sorted()
        XCTAssertEqual(names.count,23,"Each region/scan/object/flood refusal remains independently enrolled")
        for name in names {
            let bytes=try data(name)
            XCTAssertThrowsError(try MetafileImageDecoder.convert(bytes),name)
            XCTAssertNil(ComparisonImage(bytes:bytes),name+" cannot return earlier valid paint")
            XCTAssertEqual(try data(name),bytes,"Region/flood playback must preserve original input")
        }
    }
}

extension MetafileImageTests {
    func testClassicPatternBrushMonochromeBitOrderRowsPaddingAndIgnoredFields()throws {
        for name in ["wmf-classic-patternbrush-mono.wmf","classic-monobrush-dynamic.emf","classic-monobrush-bottom-up.emf","classic-monobrush-black-white.emf"] {
            let before=try data(name),value=try booleanPixels(name)
            transferRGB(value,8,8,[0,0,255],name+" bit1 uses current background")
            transferRGB(value,9,8,[255,0,0],name+" bit0 uses current text even transparent background mode")
            transferRGB(value,8,9,[255,0,0],name+" top-down display row1")
            transferRGB(value,9,9,[0,0,255],name+" asymmetric next row proves row orientation")
            transferRGB(value,16,8,[0,0,255],name+" tile repeats width, excluding padding")
            XCTAssertEqual(try data(name),before,"Playback never modifies original metafile bytes")
        }
        let wide=try booleanPixels("wmf-classic-patternbrush-wide.wmf")
        transferRGB(wide,16,8,[0,0,255],"17px DDB uses third data byte before WORD padding")
        transferRGB(wide,17,8,[0,0,255],"17px DDB wraps after last actual bit")
        transferRGB(wide,18,8,[255,0,0],"DDB padding does not widen the tile")
        transferRGB(wide,17,9,[255,0,0],"DDB second row is top-down, with its own WORD stride")
    }
    func testClassicPatternBrushPalettesLiveColorsSaveRestoreAndObjectReuse()throws {
        let fixed=try booleanPixels("classic-monobrush-colored.emf")
        transferRGB(fixed,8,8,[255,0,0],"Arbitrary RGB bitmap palette remains fixed on a color DC")
        transferRGB(fixed,9,8,[0,255,0],"RGBQUAD entry0 remains supplied green")
        let dib=try booleanPixels("classic-patternbrush-dib-fixed.emf")
        booleanGray(dib,8,8,255,"EMR94 black-white DIB retains fixed white entry1")
        booleanGray(dib,9,8,0,"EMR94 does not adopt EMR93 mono conversion")
        for name in ["classic-monobrush-state.emf","wmf-classic-patternbrush-state.wmf"] {
            let value=try booleanPixels(name)
            for y in [8,40] {transferRGB(value,8,y,[0,0,255],name+" restored original background");transferRGB(value,9,y,[255,0,0],name+" restored original text")}
            transferRGB(value,8,24,[255,255,0],name+" live background after SaveDC")
            transferRGB(value,9,24,[0,255,0],name+" live text after SaveDC")
            transferRGB(value,8,56,[0,255,0],name+" unselected object delete/reuse selects new solid brush")
        }
        let palette=try booleanPixels("classic-monobrush-palette-select.emf")
        for y in [8,40] {transferRGB(palette,8,y,[255,0,0],"Palette entry1 restored");transferRGB(palette,9,y,[0,255,0],"Palette entry0 restored")}
        transferRGB(palette,8,24,[255,255,0],"WORD palette index1 resolves against later selected paletteB")
        transferRGB(palette,9,24,[0,255,255],"WORD palette index0 uses PALETTEENTRY RGB byte order")
        let edited=try booleanPixels("classic-patternbrush-palette-select.emf")
        transferRGB(edited,8,8,[255,0,0],"EMR94 selected before palette receives later palette entry1")
        transferRGB(edited,9,8,[0,255,0],"EMR94 receives PALETTEENTRY RGB entry0")
        transferRGB(edited,8,24,[255,255,0],"EMR50 palette mutation is reflected when brush reselected")
        transferRGB(edited,9,24,[0,255,255],"EMR50 updated palette entry0 has independent RGB wire bytes")
        let wmfPalette=try booleanPixels("wmf-classic-patternbrush-palette-select.wmf")
        for y in [8,40] {transferRGB(wmfPalette,8,y,[255,0,0],"WMF selected palette restored");transferRGB(wmfPalette,9,y,[0,255,0],"WMF palette entry0 restored")}
        transferRGB(wmfPalette,8,24,[255,255,0],"WMF compatible two-WORD SelectPalette uses later B entry1")
        transferRGB(wmfPalette,9,24,[0,255,255],"WMF normative single-WORD SelectPalette uses correct RGB entries")
        transferRGB(wmfPalette,8,56,[255,0,255],"WMF palette resize/set makes newly indexed entry2 available")
        transferRGB(wmfPalette,9,56,[0,0,255],"WMF set-entry RGB wire order updates selected palette entry0")
        let flood=try booleanPixels("classic-monobrush-palette-flood.emf")
        transferRGB(flood,8,8,[255,0,0],"Flood COLORREF palette index and selected brush palette share correct RGB")
        transferRGB(flood,9,8,[0,255,0],"Flood pattern entry0 remains green")
        transferRGB(flood,40,8,[0,255,0],"Palette flood preserves destination outside effective clip")
    }
    func testClassicPatternBrushTransformsClipFillStrokeBooleanRegionAndFloodConsumers()throws {
        let transform=try booleanPixels("classic-monobrush-clip-origin.emf")
        transferRGB(transform,9,9,[0,0,255],"Device brush origin is preserved under scaled logical painting")
        transferRGB(transform,10,9,[255,0,0],"World scaling does not enlarge device bitmap brush tile")
        booleanGray(transform,40,16,255,"Effective clip bounds bitmap brush painting")
        transferRGB(transform,41,41,[0,0,255],"RestoreDC restores logical transform/clip while retaining saved brush origin")
        let clipped=try booleanPixels("wmf-classic-patternbrush-clip.wmf")
        booleanUnpainted(clipped,4,8,wmf:true,"WMF device clip remains outside paint")
        transferRGB(clipped,8,8,[0,0,255],"WMF clip preserves native brush tile phase")
        let text=try booleanPixels("classic-monobrush-opaque-path.emf")
        transferRGB(text,8,8,[0,0,255],"Empty ETO_OPAQUE uses solid explicit background color")
        transferRGB(text,9,8,[0,0,255],"Opaque text background is not selected bitmap brush pattern")
        booleanGray(text,9,24,255,"Opaque rectangle remains bounded")
        transferRGB(text,8,40,[0,0,255],"Following FillPath restores mono background bit")
        transferRGB(text,9,40,[255,0,0],"Following FillPath restores selected live mono text bit")
        let stroke=try booleanPixels("classic-monobrush-fill-stroke.emf")
        transferRGB(stroke,8,20,[0,255,0],"Selected pen strokes independently of bitmap brush fill")
        transferRGB(stroke,16,20,[0,0,255],"Bitmap brush still fills closed stroked figure")
        for name in ["classic-monobrush-rop2.emf","wmf-classic-patternbrush-rop2.wmf","wmf-classic-patternbrush-patblt.wmf"] {
            let value=try booleanPixels(name)
            transferRGB(value,8,8,[255,255,0],name+" blue XOR opaque white")
            transferRGB(value,9,8,[0,255,255],name+" red XOR opaque white")
            booleanUnpainted(value,4,4,wmf:name.hasSuffix(".wmf"),name+" Boolean paint retains outside destination")
        }
        for name in ["classic-monobrush-region.emf","wmf-classic-patternbrush-region.wmf","classic-monobrush-flood.emf","wmf-classic-patternbrush-flood.wmf"] {
            let value=try booleanPixels(name)
            transferRGB(value,8,8,[0,0,255],name+" shared region/flood pattern bit1")
            transferRGB(value,9,8,[255,0,0],name+" shared region/flood pattern bit0")
            booleanUnpainted(value,4,4,wmf:name.hasSuffix(".wmf"),name+" preserves outside region/component")
        }
    }
    func testClassicPatternBrushMalformedOffsetsBitmap16AndResourceBoundsRefuseWholeImage()throws {
        let names=try FileManager.default.contentsOfDirectory(atPath:fixtures.path).filter{$0.hasPrefix("unsupported-classic-patternbrush-")}.sorted()
        XCTAssertEqual(names.count,19,"Every independently framed bitmap brush refusal remains enrolled")
        for name in names {
            let before=try data(name)
            XCTAssertThrowsError(try MetafileImageDecoder.convert(before),name)
            XCTAssertNil(ComparisonImage(bytes:before),name+" cannot return earlier valid brush painting")
            XCTAssertEqual(try data(name),before,"Unsupported conversion retains exact original bytes")
        }
    }
}

extension MetafileImageTests {
    private func classicTextPixels(_ name:String)throws->[UInt8] {
        let rendered=try image(name+".emf"),width=97,height=65
        XCTAssertEqual(rendered.pixels.width,width,name);XCTAssertEqual(rendered.pixels.height,height,name)
        var bytes=[UInt8](repeating:0,count:width*height*4)
        try bytes.withUnsafeMutableBytes {storage in
            let context=try XCTUnwrap(CGContext(data:storage.baseAddress,width:width,height:height,bitsPerComponent:8,bytesPerRow:width*4,space:try XCTUnwrap(CGColorSpace(name:CGColorSpace.sRGB)),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue|CGBitmapInfo.byteOrder32Big.rawValue))
            context.draw(rendered.pixels,in:CGRect(x:0,y:0,width:width,height:height))
        }
        return bytes
    }
    func testClassicTextRecordCompactAndBatchedPaintMatchIndependentWideRecords()throws {
        let controls=try FileManager.default.contentsOfDirectory(atPath:fixtures.path).filter{$0.hasPrefix("classic-text-") && $0.hasSuffix("-control.emf")}.sorted()
        XCTAssertEqual(controls.count,72)
        for filename in controls {
            let control=String(filename.dropLast(4)),name=String(control.dropLast("-control".count)),original=try data(name+".emf")
            XCTAssertEqual(try classicTextPixels(name),try classicTextPixels(control),name)
            XCTAssertEqual(try data(name+".emf"),original,"Rendering must preserve original wire bytes")
        }
    }
    func testClassicTextRecordRealInkClipBackgroundAndCurrentPosition()throws {
        let natural=try displayPositionedInkOnWhite("classic-text-compact-wide"),low=try displayPositionedInkOnWhite("classic-text-compact-low-unicode")
        XCTAssertGreaterThan(natural.points.count,40);XCTAssertGreaterThan(low.points.count,20)
        let compactBytes=try data("classic-text-compact-wide.emf")
        XCTAssertEqual(try displayPositionedInkOnWhite(positionedRawGlyphCopy(compactBytes)).points,natural.points,"Compact UTF16 glyph mode must use actual selected cmap IDs")
        var compressedGlyphs=try positionedRawGlyphCopy(compactBytes)
        func word(_ offset:Int)->Int {(0..<4).reduce(0){$0|Int(compressedGlyphs[offset+$1])<<($1*8)}}
        var cursor=88,foundCompact=false
        while cursor+8<=compressedGlyphs.count {
            let type=word(cursor),size=word(cursor+4)
            guard size>=8,cursor+size<=compressedGlyphs.count else {throw NSError(domain:"Compact glyph framing",code:1)}
            if type==108 {
                XCTAssertEqual(word(cursor+16),2)
                let start=cursor+36,first=Int(compressedGlyphs[start])|Int(compressedGlyphs[start+1])<<8,second=Int(compressedGlyphs[start+2])|Int(compressedGlyphs[start+3])<<8
                XCTAssertLessThan(first,256);XCTAssertLessThan(second,256)
                compressedGlyphs[start]=UInt8(truncatingIfNeeded:first);compressedGlyphs[start+1]=UInt8(truncatingIfNeeded:second)
                compressedGlyphs[start+2]=0;compressedGlyphs[start+3]=0
                compressedGlyphs[cursor+21] |= 2;foundCompact=true
            }
            cursor+=size
        }
        XCTAssertTrue(foundCompact)
        XCTAssertEqual(try displayPositionedInkOnWhite(compressedGlyphs).points,natural.points,"Low-byte compact glyph IDs must match full UInt16 IDs without ANSI decoding")
        let clip=try displayPositionedInkOnWhite("classic-text-compact-clip")
        XCTAssertFalse(clip.points.isEmpty);XCTAssertTrue(clip.points.allSatisfy{$0%96<24})
        for name in ["compact-opaque","compact-empty-opaque"] {
            let value=try image("classic-text-"+name+".emf"),inside=try displayRGBOnWhite(value,6,6),outside=try displayRGBOnWhite(value,2,2)
            XCTAssertLessThan(inside[0],0.05);XCTAssertGreaterThan(inside[1],0.95);XCTAssertGreaterThan(outside[0],0.95)
        }
        XCTAssertTrue(try displayPositionedInkOnWhite("classic-text-compact-empty-opaque").points.isEmpty)
        for name in ["poly-wide-dx","poly-ansi-dx"] {
            let ink=try displayPositionedInkOnWhite("classic-text-"+name)
            XCTAssertEqual(ink.columnRuns.count,3)
            if ink.columnRuns.count==3 {XCTAssertEqual(ink.columnRuns[1].minX-ink.columnRuns[0].minX,28);XCTAssertEqual(ink.columnRuns[2].minX-ink.columnRuns[1].minX,28)}
        }
        for name in ["compact-updatecp","poly-wide-updatecp","poly-ansi-updatecp"] {
            let ink=try displayPositionedInkOnWhite("classic-text-"+name)
            XCTAssertEqual(ink.columnRuns.count,2)
            XCTAssertLessThan(try XCTUnwrap(ink.bounds).minX,20,"UPDATECP must ignore the record's distant reference point")
        }
        XCTAssertNotEqual(try displayPositionedInkOnWhite("classic-text-compact-world").points,natural.points)
        XCTAssertTrue(try displayPositionedInkOnWhite("classic-text-poly-zero").points.isEmpty)
        for kind in ["ansi","wide"] {
            let ink=try displayPositionedInkOnWhite("classic-text-poly-"+kind+"-offdx-zero-updatecp")
            XCTAssertEqual(ink.columnRuns.count,1,"First glyph is outside the canvas; record Type advance must place the second inside")
            let bounds=try XCTUnwrap(ink.bounds)
            XCTAssertGreaterThan(bounds.minX,5);XCTAssertLessThan(bounds.minX,20,"offDx zero must consume source-header DX, not natural advance")
        }
        for family in ["compact","poly"] {
            XCTAssertGreaterThan(try displayPositionedInkOnWhite("classic-text-"+family+"-path").points.count,20,"Path text must retain actual glyph outlines until FillPath")
            let marker=try displayRGBOnWhite(image("classic-text-"+family+"-restore.emf"),84,52)
            XCTAssertLessThan(marker[0],0.05);XCTAssertGreaterThan(marker[1],0.95,"Restored DC must release the text clip")
        }
    }
    func testClassicTextRecordMalformedArraysEncodingAndSharedBudgetsRefusePreservingBytes()throws {
        let names=try FileManager.default.contentsOfDirectory(atPath:fixtures.path).filter{$0.hasPrefix("unsupported-classic-text-") && $0.hasSuffix(".emf")}.sorted()
        XCTAssertEqual(names.count,40)
        for filename in names {
            let original=try data(filename)
            XCTAssertThrowsError(try MetafileImageDecoder.convert(original),filename) {error in
                if filename.contains("aggregate-budget") {
                    guard let failure=error as? MetafileImageFailure,case .failed(let diagnostic)=failure else{return XCTFail("Expected explicit shared text budget refusal, got \(error)")}
                    XCTAssertTrue(diagnostic.contains("aggregate") && diagnostic.contains("text"),diagnostic)
                }
            }
            XCTAssertEqual(try data(filename),original)
        }
        for filename in ["poly-no-rect","poly-second-string-after-record","ext-ansi-glyph","poly-ansi-default-high"] {
            XCTAssertNil(ComparisonImage(bytes:try data("unsupported-classic-text-"+filename+".emf")),filename)
        }
    }
}

extension MetafileImageTests {
    private func wmfTextPixels(_ filename:String)throws->[UInt8] {
        let rendered=try image(filename),width=96,height=64
        let source=try interior(rendered,width:width,height:height,emf:filename.hasSuffix(".emf"),name:filename)
        var bytes=[UInt8](repeating:0,count:width*height*4)
        try bytes.withUnsafeMutableBytes {storage in
            let context=try XCTUnwrap(CGContext(data:storage.baseAddress,width:width,height:height,bitsPerComponent:8,bytesPerRow:width*4,space:try XCTUnwrap(CGColorSpace(name:CGColorSpace.sRGB)),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue|CGBitmapInfo.byteOrder32Big.rawValue))
            context.draw(source,in:CGRect(x:0,y:0,width:width,height:height))
        }
        return bytes
    }
    private func wmfTextInk(_ name:String)throws->TextInk {
        let bytes=try wmfTextPixels(name)
        return TextInk(width:96,height:64,points:Set((0..<96*64).filter{let p=$0*4;return bytes[p+3]>128 && bytes[p]<128 && bytes[p+1]<128 && bytes[p+2]<128}))
    }
    func testWMFTextFamilyOutlinedPaintMatchesIndependentUnicodeEMFControls()throws {
        let controls=try FileManager.default.contentsOfDirectory(atPath:fixtures.path).filter{$0.hasPrefix("wmf-text-") && $0.hasSuffix("-control.emf")}.sorted()
        XCTAssertEqual(controls.count,62)
        for control in controls {
            let name=String(control.dropLast("-control.emf".count)),embedded=name.contains("embedded-"),filename=name+(embedded ? ".emf":".wmf")
            let original=try data(filename),originalControl=try data(control)
            // Preserve/decode captured WMF source, including its transparent
            // PS_NULL border. Text paint equality uses a separately named wire
            // with an explicit matching background, never an opaque test matte.
            _ = try image(filename)
            let matched=embedded ? filename:name+"-full-background.wmf",matchedBytes=try data(matched)
            XCTAssertEqual(try wmfTextPixels(matched),try wmfTextPixels(control),matched)
            XCTAssertEqual(try data(filename),original,"WMF rendering must preserve original bytes")
            XCTAssertEqual(try data(control),originalControl,"Unicode control bytes changed")
            XCTAssertEqual(try data(matched),matchedBytes,"Full-background derivative bytes changed")
        }
    }
    func testWMFTextFamilyFullBackgroundDerivativesPreserveWireRecordsAndOriginalTransparentEdges()throws {
        let controls=try FileManager.default.contentsOfDirectory(atPath:fixtures.path).filter{$0.hasPrefix("wmf-text-") && $0.hasSuffix("-control.emf")}.sorted()
        let rectangle=Data([7,0,0,0,0x1b,0x04,64,0,96,0,0,0,0,0])
        let patcopy=Data([9,0,0,0,0x1d,0x06,0x21,0,0xf0,0,64,0,96,0,0,0,0,0])
        var count=0
        for control in controls {
            let name=String(control.dropLast("-control.emf".count))
            if name.contains("embedded-") {continue}
            let original=try data(name+".wmf"),derived=try data(name+"-full-background.wmf")
            let range=try XCTUnwrap(original.range(of:rectangle),name)
            var expected=original;expected.replaceSubrange(range,with:patcopy)
            let words=UInt32((expected.count-22)/2)
            for index in 0..<4 {expected[28+index]=UInt8(truncatingIfNeeded:words >> (index*8))}
            XCTAssertEqual(derived,expected,"Only initial background-paint record and WMF file wordcount may change: "+name)
            count+=1
        }
        XCTAssertEqual(count,60)
        let name="wmf-text-textout-odd",source=try wmfTextPixels(name+".wmf"),matched=try wmfTextPixels(name+"-full-background.wmf")
        XCTAssertEqual(SHA256.hash(data:try data(name+".wmf")).map{String(format:"%02x",$0)}.joined(),"b0ac839cd7aa18f464ae8ccb71a43a5c8f847276e011e3d616ccd0521a3d303f")
        XCTAssertEqual(SHA256.hash(data:try data(name+"-control.emf")).map{String(format:"%02x",$0)}.joined(),"3871a090638fe80c6eeeffb5a940cb5a89dffef9f1e8f2c5d3fedb89862c34a8")
        for y in 0..<64 {for x in 0..<96 {
            let offset=(y*96+x)*4
            if x==95 || y==63 {
                // CGContext byte rows are normalized exactly as the established
                // text oracle; captured source keeps its final row/column clear.
                XCTAssertEqual(Array(source[offset..<offset+4]),[0,0,0,0],"Original transparent GDI rectangle edge")
                XCTAssertEqual(Array(matched[offset..<offset+4]),[255,255,255,255],"Explicit PATCOPY must paint the complete96x64 background")
            } else {XCTAssertEqual(Array(source[offset..<offset+4]),Array(matched[offset..<offset+4]),"Background correction must not change any interior/text pixel")}
        }}
    }
    func testWMFTextFamilyRealInkSpacingClipBackgroundFontAndSavedState()throws {
        let normal=try wmfTextInk("wmf-text-ext-even.wmf")
        XCTAssertGreaterThan(normal.points.count,40)
        XCTAssertEqual(try wmfTextInk("wmf-text-textout-even.wmf").points,normal.points)
        let explicit=try wmfTextInk("wmf-text-ext-dx.wmf")
        XCTAssertEqual(explicit.columnRuns.count,3)
        if explicit.columnRuns.count==3 {XCTAssertEqual(explicit.columnRuns[1].minX-explicit.columnRuns[0].minX,28);XCTAssertEqual(explicit.columnRuns[2].minX-explicit.columnRuns[1].minX,28)}
        let clipped=try wmfTextInk("wmf-text-ext-clip.wmf")
        XCTAssertFalse(clipped.points.isEmpty);XCTAssertTrue(clipped.points.allSatisfy{$0%96<24})
        let cp=try wmfTextInk("wmf-text-ext-updatecp-dx.wmf")
        XCTAssertEqual(cp.columnRuns.count,2);XCTAssertLessThan(try XCTUnwrap(cp.bounds).minX,20)
        for name in ["ext-opaque","ext-empty-opaque"] {
            let value=try image("wmf-text-"+name+".wmf"),inside=try displayRGBOnWhite(value,6,6),outside=try displayRGBOnWhite(value,2,2)
            XCTAssertLessThan(inside[0],0.05);XCTAssertGreaterThan(inside[1],0.95);XCTAssertGreaterThan(outside[0],0.95)
        }
        XCTAssertTrue(try wmfTextInk("wmf-text-ext-empty-opaque.wmf").points.isEmpty)
        let restore=try wmfTextInk("wmf-text-restore.wmf")
        XCTAssertTrue(restore.points.contains{$0%96>60 && $0/96>35},"RestoreDC must restore black text and release the earlier clip")
        XCTAssertGreaterThan(try wmfTextInk("wmf-text-font-decorated.wmf").points.count,40)
        XCTAssertNotEqual(try wmfTextInk("wmf-text-translated.wmf").points,try wmfTextInk("wmf-text-ext-dx.wmf").points)
        XCTAssertGreaterThan(try wmfTextInk("wmf-text-embedded-affine.emf").points.count,30,"Embedded text may not disappear or be mapped twice")
        let justificationBase=try wmfTextInk("wmf-text-justify-natural-base.wmf"),justified=try wmfTextInk("wmf-text-justify-natural-positive.wmf")
        XCTAssertEqual(justificationBase.columnRuns.count,3);XCTAssertEqual(justified.columnRuns.count,3)
        if justificationBase.columnRuns.count==3,justified.columnRuns.count==3 {
            XCTAssertEqual(justified.columnRuns[0].minX,justificationBase.columnRuns[0].minX)
            XCTAssertEqual(justified.columnRuns[2].minX-justificationBase.columnRuns[2].minX,11,"Break justification must distribute the total over spaces")
            let firstBreak=justified.columnRuns[1].minX-justificationBase.columnRuns[1].minX
            XCTAssertTrue(firstBreak==5 || firstBreak==6,"An eleven-pixel total over two spaces must distribute its remainder without losing it")
        }
        let spaced=try wmfTextInk("wmf-text-ext-odd.wmf")
        XCTAssertEqual(spaced.columnRuns.count,3)
        if spaced.columnRuns.count==3 {
            for (label,extra) in [("positive",5),("negative",-5)] {
                let expected=Set(spaced.points.map{point -> Int in
                    let x=point%96,index=spaced.columnRuns.firstIndex{$0.minX<=CGFloat(x) && CGFloat(x)<$0.maxX} ?? 0
                    return point+index*extra
                })
                XCTAssertEqual(try wmfTextInk("wmf-text-extra-natural-"+label+".wmf").points,expected,"Signed natural character extra must shift each later glyph without changing its outline")
            }
        }
    }
    func testWMFTextFamilyMalformedFramingEncodingAndSharedBudgetRefuseWholeImage()throws {
        let names=try FileManager.default.contentsOfDirectory(atPath:fixtures.path).filter{$0.hasPrefix("unsupported-wmf-text-") && $0.hasSuffix(".wmf")}.sorted()
        XCTAssertEqual(names.count,29)
        for filename in names {
            let original=try data(filename)
            XCTAssertThrowsError(try MetafileImageDecoder.convert(original),filename) {error in
                if filename.contains("aggregate-budget") {
                    guard let failure=error as? MetafileImageFailure,case .failed(let diagnostic)=failure else{return XCTFail("Expected explicit shared WMF text budget, got \(error)")}
                    XCTAssertTrue(diagnostic.contains("aggregate") && diagnostic.contains("text"),diagnostic)
                }
            }
            XCTAssertEqual(try data(filename),original)
        }
        for name in ["textout-short","ext-short-dx","dbcs-128-lead","symbol-ascii"] {XCTAssertNil(ComparisonImage(bytes:try data("unsupported-wmf-text-"+name+".wmf")),name)}
    }
}

extension MetafileImageTests {
    func testWMFTextFamilyUsesActualNativeFallbackGlyphOutlinesAndRepeatedOrigins()throws {
        for (name,text) in [("128","あ"),("johab","가")] {
            let base=CTFontCreateWithName("Helvetica" as CFString,18,nil),string=text as NSString
            let fallback=CTFontCreateForString(base,text as CFString,CFRange(location:0,length:string.length))
            var character=UniChar(string.character(at:0)),glyph=CGGlyph(),missing=CGGlyph()
            XCTAssertTrue(CTFontGetGlyphsForCharacters(fallback,&character,&glyph,1));XCTAssertGreaterThan(glyph,0)
            _=CTFontGetGlyphsForCharacters(base,&character,&missing,1)
            XCTAssertEqual(missing,0,"Fixture must exercise a scalar absent from the selected Helvetica cmap")
            let nativePath=try XCTUnwrap(CTFontCreatePathForGlyph(fallback,glyph,nil))
            var transform=CGAffineTransform(a:1,b:0,c:0,d:-1,tx:8,ty:28)
            let placed=try XCTUnwrap(nativePath.copy(using:&transform))
            var bytes=[UInt8](repeating:0,count:96*64*4)
            try bytes.withUnsafeMutableBytes {storage in
                let context=try XCTUnwrap(CGContext(data:storage.baseAddress,width:96,height:64,bitsPerComponent:8,bytesPerRow:96*4,space:try XCTUnwrap(CGColorSpace(name:CGColorSpace.sRGB)),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue|CGBitmapInfo.byteOrder32Big.rawValue))
                // `placed` uses the metafile's top-left pixel coordinates.
                // A direct Quartz path uses bottom-left user coordinates; flip
                // the canvas to match wmfTextPixels' normalized CGImage rows.
                context.translateBy(x:0,y:64);context.scaleBy(x:1,y:-1)
                context.setFillColor(CGColor(gray:0,alpha:1));context.addPath(placed);context.fillPath()
            }
            let expected=TextInk(width:96,height:64,points:Set((0..<96*64).filter{bytes[$0*4+3]>128}))
            let actual=try wmfTextInk("wmf-text-dbcs-single-"+name+".wmf")
            XCTAssertGreaterThan(actual.points.count,30)
            let a=try XCTUnwrap(actual.bounds),e=try XCTUnwrap(expected.bounds)
            XCTAssertEqual(a.minX,e.minX,accuracy:1);XCTAssertEqual(a.minY,e.minY,accuracy:1)
            XCTAssertEqual(a.width,e.width,accuracy:1);XCTAssertEqual(a.height,e.height,accuracy:1)
            let matched=actual.points.filter{point in (-1...1).contains{dy in (-1...1).contains{dx in expected.points.contains(point+dy*96+dx)}}}.count
            XCTAssertGreaterThan(Double(matched)/Double(actual.points.count),0.9,"Must paint the actual fallback scalar outline, not .notdef")
        }
        let single=try wmfTextInk("wmf-text-dbcs-single-128.wmf"),repeated=try wmfTextInk("wmf-text-dbcs-repeat-128.wmf")
        let expected=single.points.union(single.points.map{$0+28}).union(single.points.map{$0+56})
        XCTAssertEqual(repeated.points,expected,"Repeated fallback scalars must retain actual glyph ink and independent supplied origins")
    }
}

extension MetafileImageTests {
    private func bitmap16Pixels(_ filename:String)throws->[UInt8] {
        let rendered=try image(filename),width=64,height=64
        let source=try interior(rendered,width:width,height:height,emf:filename.hasSuffix(".emf"),name:filename)
        var bytes=[UInt8](repeating:0,count:width*height*4)
        try bytes.withUnsafeMutableBytes {storage in
            let context=try XCTUnwrap(CGContext(data:storage.baseAddress,width:width,height:height,bitsPerComponent:8,bytesPerRow:width*4,space:try XCTUnwrap(CGColorSpace(name:CGColorSpace.sRGB)),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue|CGBitmapInfo.byteOrder32Big.rawValue))
            context.draw(source,in:CGRect(x:0,y:0,width:width,height:height))
        }
        return bytes
    }
    func testWMFBitmap16FamilyPaintMatchesIndependentDIBSourceControls()throws {
        let controls=try FileManager.default.contentsOfDirectory(atPath:fixtures.path).filter{$0.hasPrefix("wmf-bitmap16-") && ($0.hasSuffix("-control.wmf") || $0.hasSuffix("-control.emf"))}.sorted()
        XCTAssertEqual(controls.count,67)
        for control in controls {
            let ext=control.hasSuffix(".emf") ? ".emf":".wmf",name=String(control.dropLast(("-control"+ext).count)),filename=name+ext,original=try data(filename)
            if filename == "wmf-bitmap16-halftone-integer-box.wmf" {
                // Replace the obsolete box-average DIB expectation with the
                // complete actual Windows frame captured from this same wire.
                let referenceURL=fixtures.appendingPathComponent("Bitmap16Halftone/windows-signed-geometry-2026-10-30.json")
                let reference=try XCTUnwrap(try JSONSerialization.jsonObject(with:Data(contentsOf:referenceURL)) as? [String:Any])
                let cases=try XCTUnwrap(reference["cases"] as? [[String:Any]])
                let entry=try XCTUnwrap(cases.first { $0["id"] as? String == "integer-box" })
                let measuredWire=try XCTUnwrap(Data(base64Encoded:try XCTUnwrap(entry["wireBase64"] as? String)))
                let expected=try XCTUnwrap(Data(base64Encoded:try XCTUnwrap(entry["expectedRGBABase64"] as? String)))
                XCTAssertEqual(original,measuredWire)
                XCTAssertEqual(entry["frame"] as? [Int],[64,64])
                XCTAssertEqual(entry["sampleRect"] as? [Int],[0,0,64,64])
                XCTAssertEqual(Data(try bitmap16Pixels(filename)),expected,"Same-wire Windows HALFTONE full-frame oracle")
                XCTAssertEqual(try bitmap16Pixels(control).count,64*64*4)
            } else {
                XCTAssertEqual(try bitmap16Pixels(filename),try bitmap16Pixels(control),filename)
            }
            XCTAssertEqual(try data(filename),original,"Bitmap16 rendering preserves original serialized bytes")
        }
    }
    func testWMFBitmap16FamilyBitOrderTopRowWordPaddingLiveColorsAndROPTruth()throws {
        func pixel(_ name:String,_ x:Int,_ y:Int)throws->[UInt8] {let bytes=try bitmap16Pixels("wmf-bitmap16-"+name+".wmf"),p=(y*64+x)*4;return Array(bytes[p..<p+3])}
        XCTAssertEqual(try pixel("bitblt-native",8,8),[0,0,255],"Leading MSB=1 uses live background blue")
        XCTAssertEqual(try pixel("bitblt-native",9,8),[255,0,0],"Next bit=0 uses live text red")
        XCTAssertEqual(try pixel("bitblt-native",8,9),[255,0,0],"Bitmap16 begins with the source's top row")
        XCTAssertEqual(try pixel("bitblt-native",9,9),[0,0,255])
        XCTAssertEqual(try pixel("bitblt-native",10,10),[0,0,255])
        XCTAssertEqual(try pixel("bitblt-native",7,7),[170,170,170])
        XCTAssertEqual(try pixel("word-padding17",40,8),[0,0,255],"The seventeenth valid bit survives WORD padding")
        XCTAssertEqual(try pixel("word-padding17",40,12),[255,0,0])
        XCTAssertEqual(try pixel("word-padding17",42,8),[170,170,170],"Unused low bits and trailing WORD padding cannot add pixels")
        XCTAssertEqual(try pixel("live-colors",8,28),[255,255,0])
        XCTAssertEqual(try pixel("live-colors",12,28),[0,255,0])
        XCTAssertEqual(try pixel("clip",8,8),[170,170,170])
        XCTAssertEqual(try pixel("clip",12,10),[255,0,0])
        XCTAssertEqual(try pixel("save-restore",8,28),[0,0,255],"RestoreDC restores source colors and releases the temporary clip")
        let source=[0,0,255],pattern=[119,204,51],destination=[170,170,170]
        for op in [0x33,0x66,0x88,0xee,0x44,0xbb,0xf0,0xc0,0x96] {
            let expected=(0..<3).map {channel -> UInt8 in
                var result=0
                for bit in 0..<8 {
                    let index=((pattern[channel]>>bit)&1)*4+((source[channel]>>bit)&1)*2+((destination[channel]>>bit)&1)
                    result|=((op>>index)&1)<<bit
                }
                return UInt8(result)
            }
            XCTAssertEqual(try pixel("rop-"+String(format:"%02x",op),8,8),expected,"Actual ternary ROP must use source, selected brush and prior destination")
        }
        XCTAssertEqual(try pixel("source-independent-color24-bitblt",8,8),[119,204,51],"Unused device color storage must not prevent source-independent drawing")
        for (x,color) in [(8,[255,0,0]),(12,[0,255,0]),(16,[0,0,255])] {
            XCTAssertEqual(try pixel("bgrx32-stretch",x,8),color.map{UInt8($0)},"BGRX source ignores arbitrary X bytes")
        }
        for kind in ["bitblt","stretchblt"] {
            XCTAssertEqual(try pixel("self-"+kind+"-copy",28,20),[255,0,0])
            XCTAssertEqual(try pixel("self-"+kind+"-copy",36,20),[0,255,0])
            XCTAssertEqual(try pixel("self-"+kind+"-copy",28,24),[0,0,255])
            XCTAssertEqual(try pixel("self-"+kind+"-copy",36,24),[255,255,0])
            XCTAssertEqual(try pixel("self-"+kind+"-mapped",28,20),[255,0,0])
            XCTAssertEqual(try pixel("self-"+kind+"-mapped",36,24),[255,255,0],"Logical source and destination map into a frozen device-pixel snapshot exactly once")
            XCTAssertEqual(try pixel("self-"+kind+"-overlap",12,5),[255,0,0])
            XCTAssertEqual(try pixel("self-"+kind+"-overlap",20,5),[0,255,0],"Overlapping self-copy samples a frozen preceding destination")
            XCTAssertEqual(try pixel("self-"+kind+"-clip",28,20),[170,170,170])
            XCTAssertEqual(try pixel("self-"+kind+"-clip",32,22),[255,0,0])
            XCTAssertEqual(try pixel("self-"+kind+"-rop-66",28,20),[85,170,170])
            XCTAssertEqual(try pixel("self-"+kind+"-negative-width",28,20),[255,0,0],"Matching negative source/destination extents cancel mirroring")
            XCTAssertEqual(try pixel("self-"+kind+"-negative-height",36,24),[255,255,0])
            XCTAssertEqual(try pixel("self-"+kind+"-outside-preserve",28,20),[0,255,255],"Invalid source pixels preserve the preceding cyan destination")
            XCTAssertEqual(try pixel("self-"+kind+"-outside-preserve",29,20),[0,255,255])
            XCTAssertEqual(try pixel("self-"+kind+"-outside-preserve",30,20),[170,170,170])
            XCTAssertEqual(try pixel("self-"+kind+"-outside-preserve",34,20),[255,0,0])
        }
        let embedded=try bitmap16Pixels("wmf-bitmap16-embedded-affine.emf")
        XCTAssertGreaterThan((0..<64*64).filter{let p=$0*4;return embedded[p]>200 && embedded[p+1]<40 && embedded[p+2]<40}.count,20,"Affine embedded Bitmap16 must contain real source red ink")
    }
    func testWMFBitmap16FamilyMalformedDeviceFormatsAndAggregateBudgetsRefuseWholeImage()throws {
        let names=try FileManager.default.contentsOfDirectory(atPath:fixtures.path).filter{$0.hasPrefix("unsupported-wmf-bitmap16-") && $0.hasSuffix(".wmf")}.sorted()
        XCTAssertEqual(names.count,34)
        for filename in names {
            let original=try data(filename)
            XCTAssertThrowsError(try MetafileImageDecoder.convert(original),filename) {error in
                if filename.contains("aggregate-budget") {
                    guard let failure=error as? MetafileImageFailure,case .failed(let diagnostic)=failure else{return XCTFail("Expected explicit Bitmap16 aggregate budget, got \(error)")}
                    XCTAssertTrue(diagnostic.contains("aggregate") && diagnostic.contains("bitmap"),diagnostic)
                }
            }
            XCTAssertEqual(try data(filename),original)
        }
        for name in ["bits-short","depth24","source-independent-short-color24","planes"] {XCTAssertNil(ComparisonImage(bytes:try data("unsupported-wmf-bitmap16-"+name+".wmf")),name)}
    }
}


extension MetafileImageTests {
    func testWMFBitmap16FamilyPromotesMeasuredLegacyDeviceAndSourceOmittedRecordsWithoutChangingBytes()throws {
        for kind in ["bitblt","stretchblt"] {
            let filename="unsupported-raster-device-"+kind+".wmf",original=try data(filename),pixels=try bitmap16Pixels(filename),p=(2*64+2)*4
            XCTAssertEqual(Array(pixels[p..<p+3]),[204,204,204],"Historical complete32bpp BGRX source now paints its recorded RGB")
            XCTAssertEqual(try data(filename),original)
        }
        for kind in ["bitblt","stretchblt"] {
            let filename="unsupported-raster-wmf-without-bitmap-source-"+kind+".wmf",original=try data(filename),pixels=try bitmap16Pixels(filename)
            var expected=[UInt8]();expected.reserveCapacity(64*64*4)
            for y in 0..<64 {for x in 0..<64 {
                let copied=kind=="bitblt" && (8..<24).contains(x) && (8..<24).contains(y)
                expected.append(contentsOf:copied ? [255,255,255,255]:[0,0,0,0])
            }}
            XCTAssertEqual(pixels,expected,"Empty prior WMF DC copies white only into a nonempty destination; zero-source stretch is a transparent no-op")
            let control=try bitmap16Pixels("classic-gdi-empty-prior-"+kind+"-white-patcopy-control.wmf")
            XCTAssertTrue(control.allSatisfy{$0==255},"An explicit whole-canvas white PATCOPY remains opaque even for zero-source no-op")
            XCTAssertEqual(try data(filename),original)
        }
    }
}


extension MetafileImageTests {
    func testWMFBitmap16FamilyMeasuredShrinkModesAndWindowsHalftoneControl()throws {
        // Raw Bitmap16 hand-final-color32-modeN-phase0, Windows reference
        // run40385962693: native DIRECT, GDI and GDI+ agree on these six pixels.
        let windows:[Int:[[[Int]]]]=[
            1:[[[0,0,0],[0,0,0],[0,0,0]],[[0,0,0],[128,0,0],[128,0,128]]],
            2:[[[127,63,63],[127,255,127],[127,223,255]],[[255,127,255],[255,255,255],[255,255,255]]],
            3:[[[64,50,56],[97,179,113],[119,9,151]],[[170,64,130],[203,193,187],[225,23,225]]]]
        for mode in [1,2,3] {
            let pixels=try bitmap16Pixels("wmf-bitmap16-shrink-mode"+String(mode)+".wmf")
            for y in 0..<2 {for x in 0..<3 {let p=((8+y)*64+8+x)*4
                XCTAssertEqual(Array(pixels[p..<p+3]),windows[mode]![y][x].map{UInt8($0)},"AND/OR/nearest shrink must match actual raw Bitmap16 target samples")
            }}
        }
        // Mode4 is measured on the original captured wire, including its
        // intrinsic frame/background. Never transplant a Windows crop onto an
        // approximation fixture or generate an expectation from our sampler.
        let referenceURL=fixtures.appendingPathComponent("Bitmap16Halftone/windows-basis-2026-10-30.json")
        let document=try XCTUnwrap(try JSONSerialization.jsonObject(with:Data(contentsOf:referenceURL)) as? [String:Any])
        let control=try XCTUnwrap(document["continuityControl"] as? [String:Any])
        let wire=try XCTUnwrap(Data(base64Encoded:try XCTUnwrap(control["wireBase64"] as? String)))
        let expected=try XCTUnwrap(Data(base64Encoded:try XCTUnwrap(control["expectedRGBABase64"] as? String)))
        let rendered=try XCTUnwrap(ComparisonImage(bytes:wire))
        XCTAssertEqual(rendered.pixels.width,240);XCTAssertEqual(rendered.pixels.height,160)
        var rgba=Data(count:240*160*4)
        try rgba.withUnsafeMutableBytes { storage in
            let context=try XCTUnwrap(CGContext(data:storage.baseAddress,width:240,height:160,bitsPerComponent:8,bytesPerRow:240*4,space:try XCTUnwrap(CGColorSpace(name:CGColorSpace.sRGB)),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue|CGBitmapInfo.byteOrder32Big.rawValue))
            context.interpolationQuality = .none
            context.draw(rendered.pixels,in:CGRect(x:0,y:0,width:240,height:160))
        }
        var measured=Data()
        for y in 8..<10 {let p=(y*240+8)*4;measured.append(rgba[p..<p+12])}
        XCTAssertEqual(expected,Data([19,25,20,255,52,176,76,255,83,62,131,255,152,43,112,255,184,194,168,255,216,80,223,255]),"Retained Windows continuity measurement changed")
        XCTAssertEqual(measured,expected,"HALFTONE must match actual Windows RGBA exactly")
    }
}
