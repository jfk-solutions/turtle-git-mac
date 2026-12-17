// Copyright (C) TurtleGit contributors. Licensed under GPL-2.0-or-later.
import Foundation

extension SpatialImageSampling {
    /// This cache belongs to one immutable source/draw. Its source-address and
    /// quantized-v receipt also prevent accidental reuse across ROI/wrap changes.
    /// Eviction only changes cost: it never changes a sample's arithmetic.
    struct CubicRowCache {
        static let maximumColumns=131072 // Four taps for each bounded destination column.
        fileprivate var source:CubicSourceKey?
        fileprivate var verticalCoordinate:Int?
        fileprivate var columns:[Int:CubicAssociatedPixel]=[:]
        init() {}
        mutating func beginRow() {
            columns.removeAll(keepingCapacity:true)
            verticalCoordinate=nil
        }
    }

    /// Conservative scalar-work bound without assuming any cache hits. Wide
    /// Affine v can change at every pixel. Axis-aligned callers may separately
    /// charge a proven bound on distinct source columns for each destination row.
    static let cubicMaximumWorkPerPixel=384

    fileprivate struct CubicSourceKey:Equatable {
        let address:UInt
        let width:Int,height:Int,originX:Int,originY:Int,logicalWidth:Int,logicalHeight:Int,wrap:Int
        let clamp:UInt32
    }
    fileprivate struct CubicAssociatedPixel {
        let red:Int,green:Int,blue:Int,alpha:Int
    }
    private struct CubicWeights {
        let first:Int,second:Int,third:Int,fourth:Int
        subscript(_ index:Int)->Int {
            switch index {case 0:return first;case 1:return second;case 2:return third;default:return fourth}
        }
    }
    /// Catmull-Rom(-.5) at the64 measured phase bins. Denominator524288 is
    /// 2*64^3, so these coefficients retain the exact polynomial without
    /// floating coefficient rounding or an epsilon at a negative sum.
    private static let cubicWeights:[CubicWeights]=(0..<64).map {p in
        let square=p*p,cube=square*p
        return CubicWeights(first:-4096*p+128*square-cube,
                            second:524288-320*square+3*cube,
                            third:4096*p+256*square-3*cube,
                            fourth:-64*square+cube)
    }
    private static func cubicCoordinate(_ value:Double)->(whole:Int,phase:Int) {
        let whole=floor(value)
        return (Int(whole),max(0,min(63,Int(floor((value-whole)*64)))))
    }
    private static func cubicByte(_ sum:Int)->Int {
        // Swift's signed right shift rounds toward negative infinity, matching
        // the measured floor at BOTH separable byte boundaries.
        max(0,min(255,sum>>19))
    }

    /// Callers validate the source buffer/dimensions and finite bounded inverse
    /// coordinates before sampling, as for the other SpatialImageSampling
    /// kernels. u/v are source pixel centers after ROI origin/pixel-phase offset.
    static func cubicSample(_ input:UnsafeRawBufferPointer,width:Int,height:Int,
                            u:Double,v:Double,originX:Int=0,originY:Int=0,
                            logicalWidth:Int=0,logicalHeight:Int=0,wrap:Int=4,clamp:UInt32=0)->(UInt8,UInt8,UInt8,UInt8) {
        var cache=CubicRowCache()
        return cubicSample(input,width:width,height:height,u:u,v:v,originX:originX,originY:originY,
                           logicalWidth:logicalWidth,logicalHeight:logicalHeight,wrap:wrap,clamp:clamp,cache:&cache)
    }

    static func cubicSample(_ input:UnsafeRawBufferPointer,width:Int,height:Int,
                            u:Double,v:Double,originX:Int=0,originY:Int=0,
                            logicalWidth:Int=0,logicalHeight:Int=0,wrap:Int=4,clamp:UInt32=0,
                            cache:inout CubicRowCache)->(UInt8,UInt8,UInt8,UInt8) {
        let x=cubicCoordinate(u),y=cubicCoordinate(v),wx=cubicWeights[x.phase],wy=cubicWeights[y.phase]
        let source=CubicSourceKey(address:UInt(bitPattern:input.baseAddress),width:width,height:height,
                                  originX:originX,originY:originY,logicalWidth:logicalWidth,logicalHeight:logicalHeight,wrap:wrap,clamp:clamp)
        let verticalCoordinate=y.whole*64+y.phase
        if cache.source != source || cache.verticalCoordinate != verticalCoordinate {
            cache.source=source;cache.verticalCoordinate=verticalCoordinate;cache.columns.removeAll(keepingCapacity:true)
        }
        var red=0,green=0,blue=0,alpha=0
        for column in 0..<4 where wx[column] != 0 {
            let sourceX=x.whole+column-1
            let vertical:CubicAssociatedPixel
            if let retained=cache.columns[sourceX] {vertical=retained}
            else {
                var r=0,g=0,b=0,a=0
                for row in 0..<4 where wy[row] != 0 {
                    let sourceY=y.whole+row-1,weight=wy[row]
                    // pixel performs the measured nearest source association
                    // before filtering, including wrapped/clamped ROI access.
                    r+=pixel(input,width:width,height:height,x:sourceX,y:sourceY,channel:0,premultiplied:false,
                             originX:originX,originY:originY,logicalWidth:logicalWidth,logicalHeight:logicalHeight,wrap:wrap,clamp:clamp,associatedClamp:true)*weight
                    g+=pixel(input,width:width,height:height,x:sourceX,y:sourceY,channel:1,premultiplied:false,
                             originX:originX,originY:originY,logicalWidth:logicalWidth,logicalHeight:logicalHeight,wrap:wrap,clamp:clamp,associatedClamp:true)*weight
                    b+=pixel(input,width:width,height:height,x:sourceX,y:sourceY,channel:2,premultiplied:false,
                             originX:originX,originY:originY,logicalWidth:logicalWidth,logicalHeight:logicalHeight,wrap:wrap,clamp:clamp,associatedClamp:true)*weight
                    a+=pixel(input,width:width,height:height,x:sourceX,y:sourceY,channel:3,premultiplied:false,
                             originX:originX,originY:originY,logicalWidth:logicalWidth,logicalHeight:logicalHeight,wrap:wrap,clamp:clamp,associatedClamp:true)*weight
                }
                let associatedAlpha=cubicByte(a)
                vertical=CubicAssociatedPixel(red:min(associatedAlpha,cubicByte(r)),green:min(associatedAlpha,cubicByte(g)),
                                              blue:min(associatedAlpha,cubicByte(b)),alpha:associatedAlpha)
                if cache.columns.count>=CubicRowCache.maximumColumns {cache.columns.removeAll(keepingCapacity:true)}
                cache.columns[sourceX]=vertical
            }
            let weight=wx[column]
            red+=vertical.red*weight;green+=vertical.green*weight;blue+=vertical.blue*weight;alpha+=vertical.alpha*weight
        }
        let associatedAlpha=cubicByte(alpha)
        return (straight(min(associatedAlpha,cubicByte(red)),associatedAlpha),
                straight(min(associatedAlpha,cubicByte(green)),associatedAlpha),
                straight(min(associatedAlpha,cubicByte(blue)),associatedAlpha),UInt8(associatedAlpha))
    }
}
