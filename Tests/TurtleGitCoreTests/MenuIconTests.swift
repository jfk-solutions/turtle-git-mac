import XCTest
import AppKit
import ImageIO
@testable import TurtleGitCore

final class MenuIconTests: XCTestCase {
    private func renderedRGBA(_ image:NSImage,pixels:Int) throws -> NSBitmapImageRep {
        let context=try XCTUnwrap(CGContext(data:nil,width:pixels,height:pixels,bitsPerComponent:8,bytesPerRow:0,space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue))
        NSGraphicsContext.saveGraphicsState();defer{NSGraphicsContext.restoreGraphicsState()}
        NSGraphicsContext.current=NSGraphicsContext(cgContext:context,flipped:false)
        image.draw(in:NSRect(x:0,y:0,width:CGFloat(pixels),height:CGFloat(pixels)),from:.zero,operation:.copy,fraction:1,respectFlipped:false,hints:[.interpolation:NSImageInterpolation.none])
        return NSBitmapImageRep(cgImage:try XCTUnwrap(context.makeImage()))
    }
    private func visiblePixels(_ bitmap:NSBitmapImageRep) throws -> (bounds:NSRect,mean:[Double],count:Int) {
        var minX=bitmap.pixelsWide,minY=bitmap.pixelsHigh,maxX = -1,maxY = -1
        var sums=[Double](repeating:0,count:3),weight=0.0,count=0
        for y in 0..<bitmap.pixelsHigh {for x in 0..<bitmap.pixelsWide {
            // These pixels were rendered into explicit sRGB. NSColor's
            // usingColorSpace applies a second generic-RGB transfer on this
            // SDK; read their already-encoded components without conversion.
            let color=try XCTUnwrap(bitmap.colorAt(x:x,y:y))
            let alpha=Double(color.alphaComponent)
            if alpha>0 {count += 1;minX=min(minX,x);minY=min(minY,y);maxX=max(maxX,x);maxY=max(maxY,y)}
            for (index,value) in [color.redComponent,color.greenComponent,color.blueComponent].enumerated() {sums[index] += Double(value)*alpha}
            weight += alpha
        }}
        XCTAssertGreaterThan(weight,0,"\(bitmap.pixelsWide)×\(bitmap.pixelsHigh) actual rendered frame")
        if weight==0 {return (.zero,[0,0,0],0)}
        return (NSRect(x:CGFloat(minX),y:CGFloat(minY),width:CGFloat(maxX-minX+1),height:CGFloat(maxY-minY+1)),sums.map{$0/max(weight,1)},count)
    }
    private func originalStatusPixels(_ url:URL) throws -> [Int:(bounds:NSRect,mean:[Double],count:Int)] {
        let data=try Data(contentsOf:url)
        func u16(_ at:Int)->Int {Int(data[at]) | Int(data[at+1])<<8}
        func u32(_ at:Int)->Int {(0..<4).reduce(0){$0 | Int(data[at+$1])<<($1*8)}}
        var facts:[Int:(bounds:NSRect,mean:[Double],count:Int)]=[:]
        for index in 0..<u16(4) {
            let entry=6+index*16,length=u32(entry+8),offset=u32(entry+12)
            let payload=data.subdata(in:offset..<offset+length)
            if payload.starts(with:[137,80,78,71]) {
                let source=try XCTUnwrap(CGImageSourceCreateWithData(payload as CFData,nil))
                let image=try XCTUnwrap(CGImageSourceCreateImageAtIndex(source,0,nil))
                facts[image.width]=try visiblePixels(NSBitmapImageRep(cgImage:image));continue
            }
            // The pinned seven status assets provide real 32-bit DIB artwork
            // at 16/32/48. Read its literal straight BGRA + alpha independently
            // of ImageIO's reordered alternate palette representations.
            guard u16(entry+6)==32,payload.count>=40 else{continue}
            let width=u32(offset+4),height=u32(offset+8)/2,header=u32(offset)
            var sums=[Double](repeating:0,count:3),weight=0.0,count=0
            var minX=width,minY=height,maxX = -1,maxY = -1
            for y in 0..<height {for x in 0..<width {
                let pixel=offset+header+((height-1-y)*width+x)*4
                let alpha=Double(data[pixel+3])/255
                if alpha>0 {count += 1;minX=min(minX,x);minY=min(minY,y);maxX=max(maxX,x);maxY=max(maxY,y)}
                for (channel,component) in [data[pixel+2],data[pixel+1],data[pixel]].enumerated() {sums[channel] += Double(component)/255*alpha}
                weight += alpha
            }}
            XCTAssertGreaterThan(weight,0,url.lastPathComponent)
            facts[width]=(NSRect(x:CGFloat(minX),y:CGFloat(minY),width:CGFloat(maxX-minX+1),height:CGFloat(maxY-minY+1)),sums.map{$0/weight},count)
        }
        return facts
    }
    func testStandaloneFileStatusesFillCenteredCanvasWithoutChangingSourceColorsOrRetinaDensities() throws {
        for state in FileState.allCases {
            let icon=state.icon,raw=try XCTUnwrap(MenuIcon.originalImage(resource:icon.rawValue))
            let root=URL(fileURLWithPath:#filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            let url=root.appendingPathComponent("Sources/TurtleGitCore/Resources/Icons/"+icon.rawValue+".ico")
            let sourceFacts=try originalStatusPixels(url)
            XCTAssertFalse(raw.representations.isEmpty)
            XCTAssertTrue(Set(sourceFacts.keys).isSuperset(of:[16,32,48,256]),state.rawValue)
            for size in [CGFloat(16),CGFloat(32)] {
                let standalone=try XCTUnwrap(icon.image(size:size))
                XCTAssertEqual(standalone.size,NSSize(width:size,height:size));XCTAssertFalse(standalone.isTemplate)
                XCTAssertTrue(standalone === icon.image(size:size),"Rows reuse decoded artwork")
                let reps=standalone.representations.compactMap{$0 as? NSBitmapImageRep}
                XCTAssertTrue(Set(reps.map(\.pixelsWide)).isSuperset(of:[16,32]),"\(state.rawValue) size\(size): keep real standard and Retina source pixels")
                for rep in reps {
                    let before=try XCTUnwrap(sourceFacts[rep.pixelsWide]),after=try visiblePixels(renderedRGBA(standalone,pixels:rep.pixelsWide))
                    let context="\(state.rawValue) size\(size) frame\(rep.pixelsWide),source=original32bitDIB/PNG,renderedProfile=\(String(describing:rep.cgImage?.colorSpace))"
                    XCTAssertLessThan(before.bounds.width,CGFloat(rep.pixelsWide)*0.8,"\(context): source overlay bounds")
                    XCTAssertEqual(after.bounds.midX,CGFloat(rep.pixelsWide)/2,accuracy:1,context)
                    XCTAssertEqual(after.bounds.midY,CGFloat(rep.pixelsHigh)/2,accuracy:1,context)
                    XCTAssertGreaterThanOrEqual(max(after.bounds.width,after.bounds.height),CGFloat(rep.pixelsWide)-1,context)
                    XCTAssertEqual(after.bounds.width/after.bounds.height,before.bounds.width/before.bounds.height,accuracy:0.12,"\(state.rawValue) size\(size) frame\(rep.pixelsWide): uniform scale preserves glyph shape")
                    for channel in 0..<3 {XCTAssertEqual(after.mean[channel],before.mean[channel],accuracy:0.08,"\(state.rawValue) size\(size) frame\(rep.pixelsWide) channel\(channel): preserve original colored artwork")}
                }
            }
        }
    }
    func testRawFinderAndIntentionalCompositeArtworkKeepsOriginalOverlayAnchor() throws {
        // The shell-owned placement remains unchanged; only standalone FileState
        // rendering is normalized. Check actual alpha geometry, not filenames.
        let expectedAdded:[Int:(Int,NSRect)]=[16:(33,NSRect(x:1,y:8,width:7,height:7)),32:(125,NSRect(x:1,y:16,width:15,height:15)),48:(245,NSRect(x:1,y:26,width:21,height:21))]
        let added=try XCTUnwrap(FinderOverlayBadge.added.image(set:.win10))
        for pixels in [16,32,48] {
            let bitmap=try renderedRGBA(added,pixels:pixels),actual=try visiblePixels(bitmap),expected=try XCTUnwrap(expectedAdded[pixels])
            XCTAssertEqual(actual.count,expected.0,"Win10 Added \(pixels): original AND=0 pixel count; no opaque black canvas")
            XCTAssertEqual(actual.bounds,expected.1,"Win10 Added \(pixels): preserve raw shell anchor")
            if pixels==16 {
                var originalGreen=0
                for y in 0..<16 {for x in 0..<16 {
                    let color=try XCTUnwrap(bitmap.colorAt(x:x,y:y))
                    if color.alphaComponent>0.99 && abs(color.redComponent)<0.002 && abs(color.greenComponent-212.0/255)<0.002 && abs(color.blueComponent)<0.002 {originalGreen += 1}
                }}
                XCTAssertEqual(originalGreen,9,"Preserve original 8-bit palette's green; reserved RGBQUAD byte is not alpha")
            }
        }
        for badge in FinderOverlayBadge.allCases where badge != .added {
            let raw=try XCTUnwrap(badge.image(set:.win10))
            let bounds=try visiblePixels(renderedRGBA(raw,pixels:16)).bounds
            XCTAssertLessThan(bounds.width,16*0.8,"\(badge)")
            XCTAssertLessThan(bounds.midX,8,"\(badge)")
            XCTAssertGreaterThan(bounds.midY,8,"\(badge)")
        }
        for icon in [MenuIcon.skipWorktreeOverlay,.assumeUnchangedOverlay,.restoreOverlay,.executableOverlay,.symlinkOverlay] {
            let actual=try XCTUnwrap(icon.image()),raw=try XCTUnwrap(MenuIcon.originalImage(resource:icon.rawValue))
            let actualReps=actual.representations.compactMap{$0 as? NSBitmapImageRep},rawReps=raw.representations.compactMap{$0 as? NSBitmapImageRep}
            XCTAssertEqual(actualReps.count,rawReps.count)
            for (left,right) in zip(actualReps,rawReps) {
                XCTAssertEqual(left.pixelsWide,right.pixelsWide);XCTAssertEqual(left.pixelsHigh,right.pixelsHigh)
                XCTAssertEqual(left.representation(using:.png,properties:[:]),right.representation(using:.png,properties:[:]))
            }
        }
    }
    func testBlameToolbarTilesPreserveOriginalRectangularPixelsAndMask() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let path = "Sources/TurtleGitCore/Resources/Icons/blame-toolbar256.bmp"
        let data = try Data(contentsOf: root.appendingPathComponent(path))
        XCTAssertEqual(data.count, 3654) // Original 80×15 BGR; 240-byte rows, offset 54.
        let upstream = root.appendingPathComponent(".upstream/TortoiseGit/src/Resources/blameres/Toolbar256.bmp")
        if FileManager.default.fileExists(atPath:upstream.path) { XCTAssertEqual(data,try Data(contentsOf:upstream)) }
        for (icon,tile) in [(MenuIcon.blameOpen,0),(.blamePrevious,1),(.blameNext,2),(.blameCopy,3)] {
            let image=try XCTUnwrap(icon.image()), large=try XCTUnwrap(icon.image(size:32))
            XCTAssertEqual(image.size,NSSize(width:16,height:15));XCTAssertEqual(large.size,NSSize(width:32,height:30))
            XCTAssertFalse(image.isTemplate)
            let bitmap=try XCTUnwrap(image.representations.first as? NSBitmapImageRep), pixels=try XCTUnwrap(bitmap.bitmapData)
            XCTAssertEqual(bitmap.pixelsWide,16);XCTAssertEqual(bitmap.pixelsHigh,15)
            var transparent=0,opaque=0
            for y in 0..<15 {for x in 0..<16 {
                let source=54+(14-y)*240+(tile*16+x)*3,target=y*bitmap.bytesPerRow+x*4
                XCTAssertEqual(pixels[target],data[source+2]);XCTAssertEqual(pixels[target+1],data[source+1]);XCTAssertEqual(pixels[target+2],data[source])
                let masked=data[source]==192 && data[source+1]==192 && data[source+2]==192
                XCTAssertEqual(pixels[target+3],masked ? 0:255)
                if masked {transparent += 1}else{opaque += 1}
            }}
            XCTAssertGreaterThan(transparent,0);XCTAssertGreaterThan(opaque,0)
        }
    }
    func testFindReferenceTilesPreserveOriginalPixelsAndWhiteMask() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let data = try Data(contentsOf: root.appendingPathComponent("Sources/TurtleGitCore/Resources/Icons/reftype.bmp"))
        XCTAssertEqual(data.count, 3126) // 64x16 BGR, 192-byte bottom-up rows.
        for (icon, index, name) in [(ReferenceTypeIcon.tag, 0, "refs/tags/v1"), (.localBranch, 1, "refs/heads/main"), (.remoteBranch, 2, "refs/remotes/origin/main")] {
            XCTAssertEqual(ReferenceTypeIcon(referenceName: name), icon)
            let image = try XCTUnwrap(icon.image()); XCTAssertFalse(image.isTemplate)
            XCTAssertEqual(image.size, NSSize(width: 16, height: 16))
            let bitmap = try XCTUnwrap(image.representations.first as? NSBitmapImageRep), pixels = try XCTUnwrap(bitmap.bitmapData)
            var opaque = 0, transparent = 0
            for y in 0..<16 { for x in 0..<16 {
                let source = 54 + (15 - y) * 192 + (index * 16 + x) * 3, target = y * bitmap.bytesPerRow + x * 4
                XCTAssertEqual(pixels[target], data[source + 2]); XCTAssertEqual(pixels[target + 1], data[source + 1]); XCTAssertEqual(pixels[target + 2], data[source])
                let white = data[source] == 255 && data[source + 1] == 255 && data[source + 2] == 255
                XCTAssertEqual(pixels[target + 3], white ? 0 : 255)
                if white { transparent += 1 } else { opaque += 1 }
            } }
            XCTAssertGreaterThan(opaque, 0); XCTAssertGreaterThan(transparent, 0)
        }
        XCTAssertNil(ReferenceTypeIcon(referenceName: "refs/stash")); XCTAssertNil(ReferenceTypeIcon(referenceName: "refs/custom/other"))
    }
    func testRevisionGraphToolbarPreservesSourceTilesAndColorKey() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let data = try Data(contentsOf: root.appendingPathComponent("Sources/TurtleGitCore/Resources/Icons/revgraphbar.bmp"))
        // Independent oracle for the pinned resource: 460x20 BGR, bottom-up,
        // 1380-byte rows, pixel offset 54, gray RGB(192,192,192) color key.
        let tiles: [(RevisionGraphToolbarIcon, Int)] = [(.zoomIn, 0), (.zoomOut, 1), (.zoom100, 2), (.fitHeight, 3), (.fitWidth, 4), (.fitGraph, 5), (.filter, 7), (.overview, 8), (.find, 9)]
        XCTAssertEqual(data.count, 27654)
        for (icon, tile) in tiles {
            let image = try XCTUnwrap(icon.image())
            XCTAssertEqual(image.size, NSSize(width: 20, height: 20)); XCTAssertFalse(image.isTemplate)
            let bitmap = try XCTUnwrap(image.representations.first as? NSBitmapImageRep)
            let pixels = try XCTUnwrap(bitmap.bitmapData)
            var opaque = 0, transparent = 0
            for y in 0..<20 {
                for x in 0..<20 {
                    let source = 54 + (19 - y) * 1380 + (tile * 20 + x) * 3
                    let target = y * bitmap.bytesPerRow + x * 4
                    XCTAssertEqual(pixels[target], data[source + 2]); XCTAssertEqual(pixels[target + 1], data[source + 1]); XCTAssertEqual(pixels[target + 2], data[source])
                    let masked = data[source] == 192 && data[source + 1] == 192 && data[source + 2] == 192
                    XCTAssertEqual(pixels[target + 3], masked ? 0 : 255)
                    if masked { transparent += 1 } else { opaque += 1 }
                }
            }
            XCTAssertGreaterThan(transparent, 0); XCTAssertGreaterThan(opaque, 0)
        }
    }
    func testAllBundledUpstreamIconsDecodeAtMenuAndRetinaSizes() throws {
        for icon in MenuIcon.allCases {
            guard let image = icon.image() else { XCTFail("Missing or unreadable icon: \(icon.rawValue)"); continue }
            let isBlameTile:Bool = [.blameOpen,.blamePrevious,.blameNext,.blameCopy].contains(icon)
            XCTAssertEqual(image.size, NSSize(width: 16, height: isBlameTile ? 15:16))
            XCTAssertEqual(image.isTemplate, [.cherryPick, .log, .help, .settingsHooks].contains(icon), "Preserve colors; tint the monochrome glyphs: \(icon.rawValue)")
            XCTAssertFalse(image.representations.isEmpty)
            // Ask AppKit for actual pixels rather than accepting an ICO file that
            // exists but cannot render its Windows alpha mask on macOS.
            let rect = NSRect(x: 0, y: 0, width: 16, height: 16)
            var proposed = rect
            XCTAssertNotNil(image.cgImage(forProposedRect: &proposed, context: nil, hints: nil), icon.rawValue)
        }
        let backdrop = try XCTUnwrap(MenuIcon.repositoryBackdrop.image(size: 128))
        var backdropRect = NSRect(x: 0, y: 0, width: 128, height: 128)
        let backdropPixels = NSBitmapImageRep(cgImage: try XCTUnwrap(backdrop.cgImage(forProposedRect: &backdropRect, context: nil, hints: nil)))
        XCTAssertTrue(backdropPixels.hasAlpha)
        XCTAssertLessThan(try XCTUnwrap(backdropPixels.colorAt(x: 0, y: 0)).alphaComponent, 0.01, "Watermark corners must preserve the list background")
        XCTAssertEqual(try XCTUnwrap(backdropPixels.colorAt(x: backdropPixels.pixelsWide / 2, y: backdropPixels.pixelsHigh / 2)).alphaComponent, 128.0 / 255.0, accuracy: 1.0 / 255.0, "Preserve the original watermark's translucent center")
        // BI_RGB ribbon bitmaps carry real alpha despite AppKit's default BMP
        // decoder discarding it. Their empty corners must remain transparent.
        for icon in [MenuIcon.mergeSwitch, .mergeOpen, .mergePreviousDifference, .mergeNextDifference, .mergeWrap, .mergeCollapse, .mergeWhitespace, .mergeOnePane, .mergePaste, .mergeReload, .mergeSave, .mergeSaveAs, .mergeResolved, .mergeUndo, .mergeRedo, .mergeFind, .mergePreviousConflict, .mergeNextConflict, .mergeUseMine, .mergeUseTheirs, .mergeMineThenTheirs, .mergeTheirsThenMine] {
            guard let image = icon.image(), let bitmap = image.representations.first as? NSBitmapImageRep else { XCTFail("Missing ribbon bitmap: \(icon)"); continue }
            XCTAssertTrue(bitmap.hasAlpha, icon.rawValue)
            XCTAssertLessThan(bitmap.colorAt(x: 0, y: 0)?.alphaComponent ?? 1, 0.01, icon.rawValue)
            XCTAssertTrue((0..<bitmap.pixelsHigh).contains { y in (0..<bitmap.pixelsWide).contains { x in (bitmap.colorAt(x: x, y: y)?.alphaComponent ?? 0) > 0.9 } }, icon.rawValue)
        }
        // Upstream Apply and Pop share the unshelve artwork.
        XCTAssertEqual(RepositoryAction.stashApply.icon, RepositoryAction.stashPop.icon)
        XCTAssertEqual(RepositoryAction.stashList.icon, RepositoryAction.log.icon)
        XCTAssertEqual(RepositoryAction.reflog.icon, RepositoryAction.log.icon)
        XCTAssertEqual(RepositoryAction.remove.icon, RepositoryAction.removeKeep.icon)
        for action in [RepositoryAction.ignoreMask, .ignoreDelete, .ignoreDeleteMask] { XCTAssertEqual(action.icon, RepositoryAction.ignore.icon) }
        for action in [RepositoryAction.resolveCurrent, .resolveMine, .resolveTheirs] { XCTAssertEqual(action.icon, RepositoryAction.resolve.icon) }
        XCTAssertEqual(RepositoryAction.submoduleUpdate.icon, RepositoryAction.fetch.icon)
        XCTAssertEqual(RepositoryAction.diffLater.icon, RepositoryAction.diff.icon)
        XCTAssertEqual(RepositoryAction.clearComparisonMark.icon, RepositoryAction.diff.icon)
        XCTAssertEqual(RepositoryAction.worktreeCreate.icon, RepositoryAction.branch.icon)
        XCTAssertEqual(RepositoryAction.worktreeList.icon, RepositoryAction.branch.icon)
        // The pinned shell MenuInfo.cpp assigns IDI_BISECT to both Start and Skip.
        XCTAssertEqual(RepositoryAction.bisectStart.icon, RepositoryAction.bisect.icon)
        XCTAssertEqual(RepositoryAction.bisectSkip.icon, RepositoryAction.bisect.icon)
        XCTAssertEqual(RepositoryAction.requestPull.icon, RepositoryAction.formatPatch.icon)
        XCTAssertEqual(RepositoryAction.referenceBrowser.icon, RepositoryAction.repositoryBrowser.icon)
        XCTAssertEqual(RepositoryAction.submoduleAdd.icon, RepositoryAction.add.icon)
        XCTAssertEqual(RepositoryAction.submoduleSync.icon, .sync)
        // The source deliberately reuses these icons for the newly ported routes.
        XCTAssertEqual(RepositoryAction.svnDCommit.icon, RepositoryAction.commit.icon)
        XCTAssertEqual(RepositoryAction.svnRebase.icon, RepositoryAction.rebase.icon)
        XCTAssertEqual(RepositoryAction.svnFetch.icon, RepositoryAction.fetch.icon)
        XCTAssertEqual(RepositoryAction.svnIgnore.icon, RepositoryAction.ignore.icon)
        XCTAssertEqual(RepositoryAction.reviewPatch.icon, RepositoryAction.importPatch.icon)
        XCTAssertEqual(RepositoryAction.move.icon, RepositoryAction.rename.icon)
        XCTAssertEqual(RepositoryAction.pasteMove.icon, RepositoryAction.rename.icon)
        XCTAssertEqual(RepositoryAction.transferFiles.icon, RepositoryAction.rename.icon)
        XCTAssertEqual(RepositoryAction.pasteCopy.icon, .copy)
        XCTAssertEqual(RepositoryAction.commitIsOnRefs.icon, .showBranches)
        XCTAssertEqual(RepositoryAction.cat.icon, .export)
        XCTAssertEqual(RepositoryAction.showCompare.icon, .compare)
        // The native diagnostic command reuses the source Inaccessible entry's
        // IDI_CLEANUP artwork (MenuInfo.cpp29–30), rather than adding an asset.
        XCTAssertEqual(RepositoryAction.inaccessible.icon,RepositoryAction.clean.icon)
        XCTAssertEqual(RepositoryAction.inaccessible.icon.rawValue,"menucleanup")
        let distinctActions = RepositoryAction.allCases.filter { ![.inaccessible, .updateCheck, .autotextTest, .introduction, .dropMove, .dropCopyAdd, .firstStartWizard, .cat, .showCompare, .move, .pasteMove, .transferFiles, .svnDCommit, .svnRebase, .svnFetch, .svnIgnore, .reviewPatch, .lfsLocks, .lfsLock, .lfsUnlock, .previousDiff, .logSubmodule, .referenceBrowser, .submoduleAdd, .requestPull, .bisectStart, .bisectSkip, .worktreeCreate, .worktreeList, .diffLater, .clearComparisonMark, .submoduleUpdate, .stashApply, .stashList, .reflog, .removeKeep, .ignoreMask, .ignoreDelete, .ignoreDeleteMask, .resolveCurrent, .resolveMine, .resolveTheirs].contains($0) }
        XCTAssertEqual(Set(distinctActions.map { $0.icon.rawValue }).count, distinctActions.count)
    }
}
