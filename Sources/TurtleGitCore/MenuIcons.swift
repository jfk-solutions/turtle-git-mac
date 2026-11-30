import AppKit
import ImageIO

/// Decode source ICO frames once per resource/logical size/presentation role.
/// Preserve raw overlay placement; only standalone glyphs are centered. Keep
/// each source bitmap density so AppKit can choose sharp Retina artwork.
private enum StatusIconArtwork {
    static let lock=NSLock()
    static var images:[String:NSImage]=[:]
    static func image(at url:URL,size:CGFloat,standalone:Bool)->NSImage? {
        guard size.isFinite,size>0 else{return nil}
        let key=url.absoluteString+"@"+String(Double(size))+(standalone ? ":standalone":":overlay")
        lock.lock();defer{lock.unlock()}
        if let cached=images[key] {return cached}
        guard let data=try? Data(contentsOf:url),data.count<=8*1024*1024 else{return nil}
        let frames=decodeFrames(data)
        let result=NSImage(size:NSSize(width:size,height:size))
        var densities:[Int:(bitmap:NSBitmapImageRep,depth:Int)]=[:]
        for frame in frames {
            if densities[frame.bitmap.pixelsWide].map({$0.depth>frame.depth}) != true {densities[frame.bitmap.pixelsWide]=frame}
        }
        for (bitmap,_) in densities.values {
            if !standalone {bitmap.size=result.size;result.addRepresentation(bitmap);continue}
            let width=bitmap.pixelsWide,height=bitmap.pixelsHigh
            var minX=width,minY=height,maxX = -1,maxY = -1
            for y in 0..<height {for x in 0..<width {
                if (bitmap.colorAt(x:x,y:y)?.alphaComponent ?? 0)>0 {
                    minX=min(minX,x);minY=min(minY,y);maxX=max(maxX,x);maxY=max(maxY,y)
                }
            }}
            guard maxX>=minX,maxY>=minY,let original=bitmap.cgImage,
                  let glyph=original.cropping(to:CGRect(x:CGFloat(minX),y:CGFloat(minY),width:CGFloat(maxX-minX+1),height:CGFloat(maxY-minY+1))) else{continue}
            let pixels=max(width,height)
            // Preserve the decoded frame's RGB profile instead of relabelling
            // its values as device RGB (which changes the original colors).
            let colorSpace=original.colorSpace.flatMap{$0.model == .rgb ? $0:nil} ?? CGColorSpace(name:CGColorSpace.sRGB)!
            guard let context=CGContext(data:nil,width:pixels,height:pixels,bitsPerComponent:8,bytesPerRow:0,
                                        space:colorSpace,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue) else{continue}
            // Uniform scaling preserves the source aspect ratio; a centered
            // transparent canvas replaces the shell overlay's lower-left anchor.
            let scale=CGFloat(pixels)/CGFloat(max(glyph.width,glyph.height))
            let target=CGSize(width:CGFloat(glyph.width)*scale,height:CGFloat(glyph.height)*scale)
            context.interpolationQuality = .high
            context.draw(glyph,in:CGRect(x:(CGFloat(pixels)-target.width)/2,y:(CGFloat(pixels)-target.height)/2,width:target.width,height:target.height))
            guard let rendered=context.makeImage() else{continue}
            let representation=NSBitmapImageRep(cgImage:rendered);representation.size=result.size
            result.addRepresentation(representation)
        }
        guard !result.representations.isEmpty else{return nil}
        result.isTemplate=false
        if images.count>=128 {images.removeAll()}
        images[key]=result;return result
    }
    /// Decode each exact ICO payload independently: ImageIO's frame order need
    /// not match the directory. Legacy DIB palettes reserve RGBQUAD's fourth
    /// byte; only the AND bitmap supplies transparency for <=24-bit BI_RGB.
    private static func decodeFrames(_ data:Data)->[(bitmap:NSBitmapImageRep,depth:Int)] {
        func u16(_ offset:Int)->Int {Int(data[offset]) | Int(data[offset+1])<<8}
        func u32(_ offset:Int)->Int {(0..<4).reduce(0){$0 | Int(data[offset+$1])<<($1*8)}}
        guard data.count>=6,u16(0)==0,u16(2)==1 else{return []}
        let count=u16(4);guard count>0,count<=256,6+count*16<=data.count else{return []}
        var frames:[(bitmap:NSBitmapImageRep,depth:Int)]=[]
        for index in 0..<count {
            let entry=6+index*16,length=u32(entry+8),offset=u32(entry+12)
            guard length>0,offset>=6+count*16,offset<=data.count,length<=data.count-offset else{continue}
            let payload=data.subdata(in:offset..<offset+length)
            var single=Data([0,0,1,0,1,0]);single.append(data.subdata(in:entry..<entry+12));single.append(contentsOf:[22,0,0,0]);single.append(payload)
            guard let source=CGImageSourceCreateWithData(single as CFData,nil),let decoded=CGImageSourceCreateImageAtIndex(source,0,nil) else{continue}
            var bitmap=NSBitmapImageRep(cgImage:decoded)
            // Keep source quality separate from the normalized RGBA storage:
            // an 8-bit palette frame must not replace real 32-bit artwork.
            let isPNG=payload.starts(with:[137,80,78,71])
            let depth=isPNG ? decoded.bitsPerPixel:(payload.count>=16 ? Int(payload[14]) | Int(payload[15])<<8:u16(entry+6))
            // PNG keeps its embedded profile. Header-40 BI_RGB encodes Windows
            // RGB values directly: do not round-trip them through NSColor's
            // generic RGB conversion. Preserve true 32-bit alpha verbatim.
            if payload.count>=40,payload[0]==40,payload[1]==0,payload[2]==0,payload[3]==0 {
                func p16(_ at:Int)->Int {Int(payload[at]) | Int(payload[at+1])<<8}
                func p32(_ at:Int)->Int {(0..<4).reduce(0){$0 | Int(payload[at+$1])<<($1*8)}}
                let bits=p16(14),width=p32(4),doubleHeight=p32(8)
                if [1,4,8,16,24,32].contains(bits),p32(16)==0,width>0,width<=256,doubleHeight>0,doubleHeight<=512,doubleHeight%2==0 {
                    let height=doubleHeight/2,palette=bits<=8 ? (p32(32)==0 ? 1<<bits:p32(32)):0
                    let xorStride=((width*bits+31)/32)*4,maskStride=((width+31)/32)*4
                    let maskOffset=40+palette*4+xorStride*height
                    guard width==decoded.width,height==decoded.height,palette<=256,maskOffset<=payload.count,
                          bits==32 || maskStride*height<=payload.count-maskOffset else{continue}
                    var bytes=[UInt8](repeating:0,count:width*height*4)
                    for y in 0..<height {for x in 0..<width {
                        let row=40+palette*4+(height-1-y)*xorStride
                        let destination=(y*width+x)*4
                        if bits<=8 {
                            let packed=payload[row+x*bits/8]
                            let paletteIndex=Int((packed >> (8-bits-(x*bits)%8)) & UInt8((1<<bits)-1))
                            guard paletteIndex<palette else{continue}
                            let color=40+paletteIndex*4
                            bytes[destination]=payload[color+2];bytes[destination+1]=payload[color+1];bytes[destination+2]=payload[color]
                        } else if bits==16 {
                            let packed=p16(row+x*2)
                            bytes[destination]=UInt8(((packed>>10)&31)*255/31)
                            bytes[destination+1]=UInt8(((packed>>5)&31)*255/31)
                            bytes[destination+2]=UInt8((packed&31)*255/31)
                        } else {
                            let color=row+x*(bits/8)
                            bytes[destination]=payload[color+2];bytes[destination+1]=payload[color+1];bytes[destination+2]=payload[color]
                        }
                        if bits==32 {bytes[destination+3]=payload[row+x*4+3]}
                        else {
                            let transparent=payload[maskOffset+(height-1-y)*maskStride+x/8] & (0x80 >> (x%8)) != 0
                            bytes[destination+3]=transparent ? 0:255
                        }
                    }}
                    guard let provider=CGDataProvider(data:Data(bytes) as CFData),let rgba=CGImage(width:width,height:height,bitsPerComponent:8,bitsPerPixel:32,bytesPerRow:width*4,space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGBitmapInfo(rawValue:CGImageAlphaInfo.last.rawValue),provider:provider,decode:nil,shouldInterpolate:false,intent:.defaultIntent) else{continue}
                    bitmap=NSBitmapImageRep(cgImage:rgba)
                }
            }
            frames.append((bitmap,depth))
        }
        return frames
    }

}

/// AppKit 27 hides command images automatically unless visibility is explicit.
/// Use the public Objective-C accessor dynamically so older build SDKs remain
/// supported. Image producers still own the user's icon preference and artwork.
public enum MenuImageVisibility {
    public static func apply(to menu: NSMenu) {
        for item in menu.items {
            apply(to: item)
            if let submenu = item.submenu { apply(to: submenu) }
        }
    }
    public static func apply(to item: NSMenuItem) {
        guard item.image != nil else { return }
        if #available(macOS 27.0, *) {
            let key = "preferredImageVisibility"
            guard item.responds(to: NSSelectorFromString(key)),
                  item.responds(to: NSSelectorFromString("setPreferredImageVisibility:")) else { return }
            // NSMenuItemImageVisibilityVisible is 1 in the public AppKit API.
            if (item.value(forKey: key) as? NSNumber)?.intValue != 1 {
                item.setValue(NSNumber(value: 1), forKey: key)
            }
        }
    }
}

public enum MenuPresentationSettings {
    public static func applicationContextIcons(defaults: UserDefaults = .standard) -> Bool {
        (defaults.object(forKey: "ShowAppContextMenuIcons") as? NSNumber)?.boolValue ?? true
    }
}

/// Pinned upstream command artwork and the custom TurtleGit application mascot.
/// Ribbon BMP alpha is decoded explicitly; ICO retains
/// its multiple sizes and alpha masks. AppKit
/// chooses a representation for the display scale. Monochrome Log, Help and
/// cherry-pick glyphs use template tinting to remain visible in both appearances.
public enum MenuIcon: String, CaseIterable {
    static func overlayImage(filename: String, set: String, size: CGFloat) -> NSImage? {
        #if SWIFT_PACKAGE
        let bundle = Bundle.main.resourceURL.flatMap { Bundle(url: $0.appendingPathComponent("TurtleGitMac_TurtleGitCore.bundle")) } ?? Bundle.module
        #else
        let bundle = Bundle(for: IconResourceBundle.self)
        #endif
        guard let url = bundle.url(forResource: filename, withExtension: "ico", subdirectory: "Icons/OverlaySets/" + set) else { return nil }
        return StatusIconArtwork.image(at:url,size:size,standalone:false)
    }
    case imageFitWidths = "fitwidths", imageFitHeights = "fitheights"
    case imagePrevious = "player_rew", imageNext = "player_fwd", imagePlay = "player_start", imageStop = "player_stop"
    case imageBlend = "blend"
    case imageOverlay = "overlap", imageLink = "link", imageFit = "fitinwindow", imageOriginal = "origsize"
    case imageZoomIn = "zoomin", imageZoomOut = "zoomout", imageInfo = "imginfo", imageVertical = "vertical", imageAlphaToggle = "alphatoggle"
    case completionFile = "file", completionSnippet = "snippet", completionCode = "code", completionSpelling = "spell"
    case certificate = "certcheck"
    case turtle = "TurtleGitApplication", status = "menushowchanged", commit = "menucommit", log = "menulog"
    case blame = "TurtleGitBlame"
    case blameOpen = "blame-toolbar-open", blamePrevious = "blame-toolbar-previous", blameNext = "blame-toolbar-next", blameCopy = "blame-toolbar-copy"
    case daemon = "menudaemon"
    case revisionGraph = "menurevisiongraph", showBranches = "showbranches"
    case historyFind = "filteredit"
    case bisect = "menubisect", bisectReset = "menubisectreset", bisectGood = "thumb_up", bisectBad = "thumb_down"
    case combine = "menucombine"
    case patch = "menupatch", sendMail = "menusendmail"
    case repositoryBrowser = "menurepobrowse", executableOverlay = "executableovl", symlinkOverlay = "symlinkovl", externalOverlay = "externalovl"
    case repositoryBackdrop = "RepoBrowserBackground", addBackdrop = "AddBackground", revertBackdrop = "RevertBackground", resolveBackdrop = "ResolveBackground"
    case statusBackdrop = "CFMBackground"
    case lockBackdrop = "LockBackground", unlockBackdrop = "UnlockBackground", updateBackdrop = "UpdateBackground"
    case compare = "menucompare", unifiedDiff = "menudiff", pull = "pull1", push = "Push", fetch = "menuupdate"
    case branch = "menucopy", tag = "tag", checkout = "menuswitch", merge = "menumerge", mergeAbort = "menumergeabort", rebase = "menurebase"
    case rebasePick = "menupick", rebaseSkip = "menuskip", rebaseEdit = "menuedit", rebaseSquash = "menusquash", reverse = "switch"
    case stash = "menushelve", stashPop = "menuunshelve", clone = "menucheckout", initialize = "menucreaterepos"
    case graphBar = "graph-bar", graphStackedBar = "graph-bar-stacked", graphLine = "graph-line", graphStackedLine = "graph-line-stacked", graphPie = "graph-pie"
    case clean = "menucleanup", sync = "menusync", synchronize = "menurelocate"
    case lfs = "menulfs"
    case add = "menuadd", revert = "menurevert", reset = "reset", cherryPick = "cherry-pick", copy = "copy"
    case help = "menuhelp", settings = "menusettings", about = "menuabout", saveAs = "saveas"
    case settingsHooks = "hook"
    case settingsIssueTracker = "bugtraq"
    case settingsGeneral = "general", settingsDialogs = "dialogs", settingsGit = "gitconfig", settingsRemote = "gitremote"
    case settingsCredential = "gitcredential"
    case settingsNetwork = "proxy"
    case settingsOverlays = "Overlays"
    case settingsContextMenu = "misc"
    case skipWorktreeOverlay = "status-skip-worktree", assumeUnchangedOverlay = "status-assume-unchanged"
    case settingsSavedData = "saveddata", settingsUnifiedDiff = "TortoiseUDiff", settingsColors = "lookandfeel"
    case open = "open", explore = "explorer", export = "menuexport", editor = "notepad"
    case rename = "menurename"
    case remove = "menudelete"
    case lock = "menulock", unlock = "menuunlock"
    case ignore = "menuignore"
    case restore = "restore", restoreOverlay = "restoreovl"
    case resolve = "menuresolve", editConflict = "menuconflict"
    case mergeOpen = "Open", mergePreviousDifference = "UpGreen", mergeNextDifference = "DownGreen"
    case mergeWrap = "WrapLines", mergeCollapse = "Collapse", mergeWhitespace = "TabSpace", mergeOnePane = "OneWayDiff", mergeSwitch = "Switch"
    case mergeSave = "Save", mergeSaveAs = "SaveAs", mergeResolved = "Check"
    case refresh = "refresh"
    case mergeReload = "Refresh"
    case mergeEndingCR = "LineEndingCR", mergeEndingLF = "LineEndingLF", mergeEndingCRLF = "LineEndingCRLF"
    case mergeMarked = "linemarked", mergeMoved = "moved"
    case mergeLineAdded = "lineadded", mergeLineRemoved = "lineremoved"
    case mergeLineConflict = "lineconflicted", mergeLineIgnored = "lineconflictedignored"
    case mergeLineEdited = "lineedited", mergeLineEqual = "lineequal", mergeLineWhitespace = "linewhitespace"
    case mergePaste = "Paste"
    case mergeUndo = "Undo", mergeRedo = "Redo", mergeFind = "Search"
    case mergePreviousConflict = "UpRed", mergeNextConflict = "DownRed"
    case mergeInline = "InlineDiff", mergeInlineWord = "InlineDiffWord"
    case mergePreviousInline = "OrangeDotLeft", mergeNextInline = "OrangeDotRight"
    case mergeUseMine = "UseMine", mergeUseTheirs = "UseTheirs"
    case mergeMineThenTheirs = "UseMineTheirs", mergeTheirsThenMine = "UseTheirsMine"
    case jumpUp = "jumpup", jumpDown = "jumpdown"
    case actionModified = "actionmodified", actionAdded = "actionadded", actionDeleted = "actiondeleted"
    case actionReplaced = "actionreplaced", actionConflicted = "actionconflicted", actionFetching = "actionfetching", actionError = "actionerror"
    case normal = "status-normal", modified = "status-modified", added = "status-added", deleted = "status-deleted"
    case conflicted = "status-conflict", ignored = "status-ignored", untracked = "status-unversioned"
    public func image(size: CGFloat = 16) -> NSImage? {
        // IDR_TORTOISE_GIT_BLAME_MAINFRAME_256: five 16×15 source tiles.
        // About uses TurtleGit branding; the other four retain their exact artwork.
        let blameTiles: [MenuIcon: Int] = [.blameOpen:0, .blamePrevious:1, .blameNext:2, .blameCopy:3]
        if let tile = blameTiles[self] {
            guard let image = ColorKeyIconStrip.image(resource: "blame-toolbar256", tile: tile, size: 16, height: 15, colorKey: [192,192,192]) else { return nil }
            image.size = NSSize(width: size, height: size * 15 / 16)
            return image
        }
        #if SWIFT_PACKAGE
        let bundle = Bundle.main.resourceURL.flatMap { Bundle(url: $0.appendingPathComponent("TurtleGitMac_TurtleGitCore.bundle")) } ?? Bundle.module
        #else
        let bundle = Bundle(for: IconResourceBundle.self)
        #endif
        // These source ICOs are lower-left shell overlay badges. File lists use
        // them alone: trim the transparent overlay canvas and center the original
        // colored glyph. Finder's overlayImage and intentional composites stay raw.
        if [.normal, .modified, .added, .deleted, .conflicted, .ignored, .untracked].contains(self) {
            guard let url=bundle.url(forResource:rawValue,withExtension:"ico",subdirectory:"Icons") else{return nil}
            return StatusIconArtwork.image(at:url,size:size,standalone:true)
        }
        let ribbon: Set<MenuIcon> = [.mergeSwitch, .mergeOpen, .mergePreviousDifference, .mergeNextDifference, .mergeWrap, .mergeCollapse, .mergeWhitespace, .mergeOnePane, .mergeInline, .mergeInlineWord, .mergePreviousInline, .mergeNextInline, .mergePaste,.mergeReload, .mergeSave, .mergeSaveAs, .mergeResolved, .mergeUndo, .mergeRedo, .mergeFind, .mergePreviousConflict, .mergeNextConflict, .mergeUseMine, .mergeUseTheirs, .mergeMineThenTheirs, .mergeTheirsThenMine]
        let isRibbon = ribbon.contains(self)
        guard let url = bundle.url(forResource: rawValue, withExtension: [.turtle,.blame].contains(self) ? "png" : (isRibbon ? "bmp" : "ico"), subdirectory: "Icons"),
              let image = isRibbon ? Self.ribbonImage(at: url) : NSImage(contentsOf: url) else { return nil }
        image.size = NSSize(width: size, height: size); image.isTemplate = [.cherryPick, .log, .help, .settingsHooks].contains(self)
        return image
    }
    public func contextImage(size: CGFloat = 16, defaults: UserDefaults = .standard) -> NSImage? {
        MenuPresentationSettings.applicationContextIcons(defaults: defaults) ? image(size: size) : nil
    }
    public static func originalImage(resource: String, size: CGFloat = 16) -> NSImage? {
        #if SWIFT_PACKAGE
        let bundle = Bundle.main.resourceURL.flatMap { Bundle(url: $0.appendingPathComponent("TurtleGitMac_TurtleGitCore.bundle")) } ?? Bundle.module
        #else
        let bundle = Bundle(for: IconResourceBundle.self)
        #endif
        if resource == "TortoiseSmall" || resource == MenuIcon.turtle.rawValue { return MenuIcon.turtle.image(size: size) }
        if resource == "TortoiseGitBlame" || resource == MenuIcon.blame.rawValue { return MenuIcon.blame.image(size: size) }
        // The upstream shell RC requests Tag.ico but the tracked filename is
        // tag.ico. Preserve that Windows resource spelling without duplicating
        // files that cannot coexist on a case-insensitive macOS volume.
        guard let url = bundle.url(forResource: resource, withExtension: "ico", subdirectory: "Icons")
            ?? bundle.url(forResource: resource.lowercased(), withExtension: "ico", subdirectory: "Icons"), let image = NSImage(contentsOf: url) else { return nil }
        image.size = NSSize(width: size, height: size)
        image.isTemplate = ["menulog", "menuhelp"].contains(resource)
        return image
    }
    /// The upstream ribbon uses BI_RGB 32-bit BMPs with straight BGRA alpha.
    /// AppKit treats their fourth byte as padding, rendering transparent areas black.
    /// Decode that original alpha explicitly without modifying the bundled artwork.
    private static func ribbonImage(at url: URL) -> NSImage? {
        guard let data = try? Data(contentsOf: url), data.count >= 54, data[0] == 0x42, data[1] == 0x4d else { return nil }
        func u32(_ offset: Int) -> UInt32 {
            (0..<4).reduce(0) { $0 | (UInt32(data[offset + $1]) << ($1 * 8)) }
        }
        let width = Int(Int32(bitPattern: u32(18))), signedHeight = Int(Int32(bitPattern: u32(22)))
        guard u32(14) >= 40, width > 0, width <= 4096, signedHeight != 0, abs(signedHeight) <= 4096,
              data[26] == 1, data[27] == 0, data[28] == 32, data[29] == 0, u32(30) == 0 else { return nil }
        let height = abs(signedHeight), offset = Int(u32(10)), stride = width * 4
        guard offset >= 54, offset <= data.count, stride * height <= data.count - offset,
              let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bitmapFormat: .alphaNonpremultiplied, bytesPerRow: stride, bitsPerPixel: 32),
              let destination = bitmap.bitmapData else { return nil }
        for y in 0..<height {
            let sourceRow = offset + (signedHeight > 0 ? height - y - 1 : y) * stride
            for x in 0..<width {
                let source = sourceRow + x * 4, target = y * stride + x * 4
                destination[target] = data[source + 2]; destination[target + 1] = data[source + 1]
                destination[target + 2] = data[source]; destination[target + 3] = data[source + 3]
            }
        }
        let image = NSImage(size: NSSize(width: width, height: height)); image.addRepresentation(bitmap)
        return image
    }
}
/// Tiles in the original IDR_REVGRAPHBAR resource, in toolbar command order.
/// The unused zoom-combo placeholder occupies tile 6 in the upstream strip.
public enum RevisionGraphToolbarIcon: Int, CaseIterable {
    case zoomIn = 0, zoomOut, zoom100, fitHeight, fitWidth, fitGraph
    case filter = 7, overview, find

    public func image() -> NSImage? { ColorKeyIconStrip.image(resource: "revgraphbar", tile: rawValue, size: 20) }
}

/// Original IDB_BITMAP_REFTYPE tiles used by CFindDlg, including its white mask.
public enum ReferenceTypeIcon: Int, CaseIterable {
    case tag = 0, localBranch, remoteBranch
    public init?(referenceName: String) {
        if referenceName.hasPrefix("refs/tags/") { self = .tag }
        else if referenceName.hasPrefix("refs/heads/") { self = .localBranch }
        else if referenceName.hasPrefix("refs/remotes/") { self = .remoteBranch }
        else { return nil }
    }
    public func image() -> NSImage? { ColorKeyIconStrip.image(resource: "reftype", tile: rawValue, size: 16, colorKey: [255, 255, 255]) }
}

private enum ColorKeyIconStrip {
    static func image(resource: String, tile: Int, size: Int, height: Int? = nil, colorKey: [UInt8]? = nil) -> NSImage? {
        #if SWIFT_PACKAGE
        let bundle = Bundle.main.resourceURL.flatMap { Bundle(url: $0.appendingPathComponent("TurtleGitMac_TurtleGitCore.bundle")) } ?? Bundle.module
        #else
        let bundle = Bundle(for: IconResourceBundle.self)
        #endif
        guard let url = bundle.url(forResource: resource, withExtension: "bmp", subdirectory: "Icons"),
              let data = try? Data(contentsOf: url), data.count >= 54, data[0] == 0x42, data[1] == 0x4d else { return nil }
        func u32(_ offset: Int) -> UInt32 {
            (0..<4).reduce(0) { $0 | (UInt32(data[offset + $1]) << ($1 * 8)) }
        }
        let width = Int(Int32(bitPattern: u32(18))), signedHeight = Int(Int32(bitPattern: u32(22)))
        let height = height ?? size
        guard u32(14) >= 40, width > 0, width <= 4096, height > 0, signedHeight == height,
              data[26] == 1, data[27] == 0, data[28] == 24, data[29] == 0, u32(30) == 0,
              tile >= 0, (tile + 1) * size <= width else { return nil }
        let offset = Int(u32(10)), stride = (width * 3 + 3) & ~3
        guard offset >= 54, offset <= data.count, stride * height <= data.count - offset,
              let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: height, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bitmapFormat: .alphaNonpremultiplied, bytesPerRow: size * 4, bitsPerPixel: 32),
              let pixels = bitmap.bitmapData else { return nil }
        // CImageList::Add uses the first BMP pixel as its exact RGB color key.
        let mask = colorKey ?? Array(data[offset..<offset + 3])
        guard mask.count == 3 else { return nil }
        for y in 0..<height {
            for x in 0..<size {
                let source = offset + (height - y - 1) * stride + (tile * size + x) * 3
                let target = y * size * 4 + x * 4
                pixels[target] = data[source + 2]; pixels[target + 1] = data[source + 1]; pixels[target + 2] = data[source]
                pixels[target + 3] = data[source] == mask[0] && data[source + 1] == mask[1] && data[source + 2] == mask[2] ? 0 : 255
            }
        }
        let image = NSImage(size: NSSize(width: size, height: height)); image.addRepresentation(bitmap)
        image.isTemplate = false
        return image
    }
}

private final class IconResourceBundle: NSObject {}

extension RepositoryAction {
    public var icon: MenuIcon {
        switch self {
        case .lfs: return .lfs
        case .lfsLocks: return .repositoryBrowser
        case .lfsLock: return .lock
        case .lfsUnlock: return .unlock
        case .svnDCommit: return .commit
        case .svnRebase: return .rebase
        case .svnFetch: return .fetch
        case .svnIgnore: return .ignore
        case .reviewPatch: return .patch
        case .sendMail: return .sendMail
        case .synchronize: return .synchronize
        case .blame: return .blame
        case .previousDiff: return .compare
        case .logSubmodule: return .log
        case .properties: return .settingsGit
        case .updateCheck: return .fetch
        case .autotextTest: return .settingsDialogs
        case .introduction: return .help
        case .settings: return .settings
        case .registerRepository: return .turtle
        case .help: return .help
        case .about, .firstStartWizard: return .about
        case .status: return .status
        case .commit: return .commit
        case .add, .submoduleAdd, .dropCopyAdd: return .add
        case .revert: return .revert
        case .clean, .inaccessible: return .clean
        case .log, .stashList, .reflog: return .log
        case .daemon: return .daemon
        case .revisionGraph: return .revisionGraph
        case .referenceBrowser, .repositoryBrowser: return .repositoryBrowser
        case .commitIsOnRefs: return .showBranches
        case .bisect, .bisectStart, .bisectSkip: return .bisect
        case .bisectGood: return .bisectGood
        case .bisectBad: return .bisectBad
        case .bisectReset: return .bisectReset
        case .export, .cat: return .export
        case .formatPatch, .requestPull: return .unifiedDiff
        case .importPatch: return .patch
        case .diff, .showCompare, .diffLater, .clearComparisonMark: return .compare
        case .pull: return .pull
        case .push: return .push
        case .submoduleSync: return .sync
        case .fetch, .submoduleUpdate: return .fetch
        case .branch, .worktreeCreate, .worktreeList: return .branch
        case .tag: return .tag
        case .switchBranch: return .checkout
        case .merge: return .merge
        case .mergeAbort: return .mergeAbort
        case .rebase: return .rebase
        case .stash: return .stash
        case .stashApply, .stashPop: return .stashPop
        case .clone: return .clone
        case .initialize: return .initialize
        case .rename, .move, .pasteMove, .dropMove, .transferFiles: return .rename
        case .pasteCopy: return .copy
        case .remove, .removeKeep: return .remove
        case .ignore, .ignoreMask, .ignoreDelete, .ignoreDeleteMask: return .ignore
        case .resolve, .resolveCurrent, .resolveMine, .resolveTheirs: return .resolve
        case .editConflict: return .editConflict
        case .reset: return .reset
        }
    }
}

extension FileState {
    public var icon: MenuIcon {
        switch self {
        case .normal: return .normal
        case .modified: return .modified
        case .added: return .added
        case .deleted: return .deleted
        case .untracked: return .untracked
        case .ignored: return .ignored
        case .conflicted: return .conflicted
        }
    }
}
