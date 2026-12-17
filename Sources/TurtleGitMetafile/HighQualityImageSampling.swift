// Copyright (C) TurtleGit contributors. Licensed under GPL-2.0-or-later.
import Foundation

extension SpatialImageSampling {
    /// Per-draw horizontal passes for axis-aligned placement. Retain only the
    /// current vertical footprint; a large enlargement must not repeat every
    /// source tap for every destination pixel or retain a whole virtual image.
    struct QualityRowCache {
        fileprivate var rows:[Int:[Int:SIMD4<Double>]]=[:]
        fileprivate var horizontalTaps:[Int:[(Int,Double)]]=[:]
        fileprivate var verticalTaps:[(Int,Double)]=[]
        fileprivate var verticalCoordinate:Int?
        fileprivate mutating func beginRow(_ v:Double,kernel:QualityKernel) {
            let coordinate=Int(floor(v*256+0.5))
            guard coordinate != verticalCoordinate else {return}
            verticalTaps=kernel.taps(v,scale:kernel.scaleY)
            let needed=Set(verticalTaps.map{$0.0})
            rows=rows.filter{needed.contains($0.key)}
            verticalCoordinate=coordinate
        }
    }
    /// Image-space prefilter. Unlike the final Picture rectangle copy, these
    /// recorded kernels integrate a source pixel's area before shrinking.
    struct QualityKernel {
        let cubic:Bool
        let scaleX:Double
        let scaleY:Double

        private func primitive(_ distance:Double)->Double {
            let x=abs(distance),sign=distance<0 ? -1.0:1.0
            if !cubic {return sign*(x<1 ? x-x*x/2:0.5)}
            // Integral of Keys' a=-1 cubic, including its negative outer lobes.
            if x<1 {return sign*(x*x*x*x/4-2*x*x*x/3+x)}
            if x>=2 {return sign*0.5}
            func outer(_ q:Double)->Double {-q*q*q*q/4+5*q*q*q/3-4*q*q+4*q}
            return sign*(7.0/12+outer(x)-outer(1))
        }
        func taps(_ coordinate:Double,scale:Double)->[(Int,Double)] {
            // Coordinates and coefficients have distinct recorded boundaries.
            let q=floor(coordinate*256+0.5)/256
            let radius=(cubic ? 2.0:1.0)*scale+0.5
            let first=Int(ceil(q-radius)),last=Int(floor(q+radius))
            if last<first {return []}
            return (first...last).compactMap { index in
                let distance=q-Double(index)
                let w=primitive((distance+0.5)/scale)-primitive((distance-0.5)/scale)
                let quantized=floor(w*65536+0.5)/65536
                return quantized==0 ? nil:(index,quantized)
            }
        }
        var maximumXTaps:Int {Int(ceil((cubic ? 4:2)*scaleX+2))}
        var maximumYTaps:Int {Int(ceil((cubic ? 4:2)*scaleY+2))}
    }

    static func qualitySample(_ input:UnsafeRawBufferPointer,width:Int,height:Int,
                              u:Double,v:Double,kernel:QualityKernel,
                              originX:Int,originY:Int,logicalWidth:Int,logicalHeight:Int,
                              wrap:Int,clamp:UInt32,sourceRows:Range<Int>?,
                              useCache:Bool,cache:inout QualityRowCache)->(UInt8,UInt8,UInt8,UInt8) {
        let coordinate=Int(floor(u*256+0.5))
        let xs:[(Int,Double)],ys:[(Int,Double)]
        if useCache {
            cache.beginRow(v,kernel:kernel)
            if let retained=cache.horizontalTaps[coordinate] {xs=retained}
            else {
                xs=kernel.taps(u,scale:kernel.scaleX)
                cache.horizontalTaps[coordinate]=xs
            }
            ys=cache.verticalTaps
        } else {
            xs=kernel.taps(u,scale:kernel.scaleX);ys=kernel.taps(v,scale:kernel.scaleY)
        }
        var channels=SIMD4<Double>(repeating:0)
        for (y,wy) in ys {
            let row:SIMD4<Double>
            if useCache,let retained=cache.rows[y]?[coordinate] {row=retained}
            else {
                var prepared=SIMD4<Double>(repeating:0)
                var preparedY=y
                if !(0..<height).contains(y),wrap<4 {
                    preparedY=reflected(y+originY,logicalHeight,wrap==2 || wrap==3)-originY
                }
                // The recorded High profile clips prepared source rows. Tiling
                // addresses that source first; clamp-color samples remain separate.
                let retained=sourceRows.map { !(0..<height).contains(preparedY) || $0.contains(preparedY) } ?? true
                if retained {
                    for (x,wx) in xs {
                        for c in 0..<4 {
                            prepared[c]+=Double(pixel(input,width:width,height:height,x:x,y:y,channel:c,premultiplied:false,
                                                 originX:originX,originY:originY,logicalWidth:logicalWidth,logicalHeight:logicalHeight,
                                                 wrap:wrap,clamp:clamp,associatedClamp:true))*wx
                        }
                    }
                }
                for c in 0..<4 {prepared[c]=max(0,min(255,prepared[c]))}
                for c in 0..<3 {prepared[c]=min(prepared[3],prepared[c])}
                // The positive tent has a byte boundary between its two passes;
                // the signed cubic retains fractional intermediate components.
                if !kernel.cubic {for c in 0..<4 {prepared[c]=floor(prepared[c]+0.5)}}
                if useCache {cache.rows[y,default:[:]][coordinate]=prepared}
                row=prepared
            }
            for c in 0..<4 {channels[c]+=row[c]*wy}
        }
        let alpha=max(0,min(255,Int(floor(channels[3]+0.5))))
        func channel(_ c:Int)->UInt8 {
            straight(max(0,min(alpha,Int(floor(channels[c]+0.5)))),alpha)
        }
        return (channel(0),channel(1),channel(2),UInt8(alpha))
    }
}
