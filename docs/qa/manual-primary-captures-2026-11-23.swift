// SPDX-License-Identifier: GPL-2.0-or-later
import AppKit
import CoreGraphics
import Darwin
import ScreenCaptureKit
import TurtleGitCore

/// Deliberate, brief visual captures of normal native windows, one at a time.
/// No runtime window adaptation or view-bitmap approximation is used.
@main struct CurrentPrimaryWindowCapture {
    @MainActor static var owners:[NSWindowController]=[]
    struct Failure:Error,CustomStringConvertible{let description:String}
    @MainActor static func wait(line:UInt = #line,_ ready:()->Bool)async throws {
        for _ in 0..<2500{if ready(){return};try await Task.sleep(nanoseconds:10_000_000)}
        throw Failure(description:"Current primary capture timeout at line \(line)")
    }
    @MainActor static func contained(_ window:NSWindow,on screen:NSScreen)throws {
        guard screen.visibleFrame.contains(window.frame) else{throw Failure(description:"Owned visual capture exceeds screen: frame=\(window.frame), visibleFrame=\(screen.visibleFrame)")}
    }
    @MainActor static func soleVisible(_ window:NSWindow)throws {
        let visible=NSApp.windows.filter(\.isVisible)
        guard visible.count==1,visible.first === window,window.attachedSheet==nil else{throw Failure(description:"Visual capture requires exactly one owned visible native window")}
    }
    @MainActor static func prepare(_ window:NSWindow)async throws {
        // Mount actual SwiftUI onAppear consumers without presenting to the user.
        window.alphaValue=0;window.setFrameOrigin(.init(x:-24000,y:-24000))
        window.orderFront(nil);window.contentView?.layoutSubtreeIfNeeded()
        try await Task.sleep(nanoseconds:50_000_000)
    }
    @MainActor static func png(_ window:NSWindow,_ file:URL)async throws {
        guard #available(macOS 14.4,*)else{throw Failure(description:"ScreenCaptureKit compositor capture unavailable")}
        // NSScreen.main follows focus; the first screen is the primary display.
        // Match the compositor display by its actual display ID, not focus.
        guard let screen=NSScreen.screens.first,
              let displayNumber=screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else{throw Failure(description:"Primary visual-capture screen unavailable")}
        let primaryID=displayNumber.uint32Value
        window.alphaValue=0;window.contentView?.layoutSubtreeIfNeeded()
        let area=screen.visibleFrame,size=window.frame.size
        guard size.width<=area.width,size.height<=area.height else{throw Failure(description:"Native capture frame does not fit the deliberate visual-acceptance screen")}
        window.setFrameOrigin(.init(x:area.midX-size.width/2,y:area.midY-size.height/2));try contained(window,on:screen)
        window.alphaValue=1;window.orderFront(nil)
        defer{window.orderOut(nil);window.alphaValue=0}
        try contained(window,on:screen);try soleVisible(window)
        window.contentView?.layoutSubtreeIfNeeded();window.displayIfNeeded()
        try await Task.sleep(nanoseconds:600_000_000)
        try contained(window,on:screen);try soleVisible(window)
        var selected:SCWindow?,lastDisplayDiagnostic=""
        // Only settle compositor metadata. There is exactly one capture call,
        // no image retry or repositioning of another process's windows.
        for _ in 0..<40 {
            let available=try await SCShareableContent.currentProcess
            let owned=available.windows.first(where:{$0.windowID==CGWindowID(window.windowNumber)})
            let display=available.displays.first(where:{$0.displayID==primaryID})
            let screens=NSScreen.screens.map{"id=\(($0.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value ?? 0),frame=\(NSStringFromRect($0.frame)),visible=\(NSStringFromRect($0.visibleFrame))"}
            lastDisplayDiagnostic="file=\(file.lastPathComponent),primary=\(primaryID),screens=\(screens),appKitWindow=\(NSStringFromRect(window.frame)),scWindow=\(owned.map{NSStringFromRect($0.frame)} ?? "missing"),scDisplays=\(available.displays.map{"\($0.displayID):\(NSStringFromRect($0.frame))"})"
            if let owned,let display,display.frame.contains(owned.frame),
               (NSScreen.screens.first?.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value==primaryID {
                selected=owned;break
            }
            try contained(window,on:screen);try soleVisible(window)
            try await Task.sleep(nanoseconds:25_000_000)
        }
        print("CAPTURE_DISPLAY \(lastDisplayDiagnostic)");fflush(stdout)
        guard let owned=selected else{throw Failure(description:"Own compositor window is not contained by the available primary display: "+lastDisplayDiagnostic)}
        try contained(window,on:screen);try soleVisible(window)
        let settings=SCStreamConfiguration();settings.width=Int(window.frame.width*2);settings.height=Int(window.frame.height*2)
        settings.showsCursor=false;settings.ignoreShadowsSingleWindow=true;settings.includeChildWindows=false
        let image=try await SCScreenshotManager.captureImage(contentFilter:SCContentFilter(desktopIndependentWindow:owned),configuration:settings)
        guard let data=NSBitmapImageRep(cgImage:image).representation(using:.png,properties:[:])else{throw Failure(description:"Actual native PNG encoding unavailable")}
        try data.write(to:file)
        print("CAPTURE \(file.lastPathComponent) \(image.width)x\(image.height) windowID=\(window.windowNumber) frame=\(window.frame.width)x\(window.frame.height) deliberate-visible-one-owner");fflush(stdout)
    }
    @MainActor static func conflictGeometry(_ window:NSWindow,paths:[String])async throws {
        func descendants(_ view:NSView)->[NSView] {[view]+view.subviews.flatMap(descendants)}
        try await wait {
            window.contentView?.layoutSubtreeIfNeeded()
            guard let content=window.contentView,let table=descendants(content).compactMap({$0 as? ConflictReportNativeTable}).first,
                  table.window === window,table.numberOfRows==paths.count,let column=table.tableColumns.firstIndex(where:{$0.identifier.rawValue=="Path"}) else{return false}
            return (0..<paths.count).allSatisfy {row in
                guard let field=(table.view(atColumn:column,row:row,makeIfNecessary:true) as? NSTableCellView)?.textField else{return false}
                return Data(field.stringValue.utf8)==Data(paths[row].utf8)
            }
        }
        window.contentView?.layoutSubtreeIfNeeded()
        guard let content=window.contentView,
              let table=descendants(content).compactMap({$0 as? ConflictReportNativeTable}).first,
              let index=table.tableColumns.firstIndex(where:{$0.identifier.rawValue=="Path"})
        else{throw Failure(description:"Actual conflict report/path column missing")}
        let clip=table.enclosingScrollView?.contentView.bounds ?? .zero
        print("CONFLICT_GEOMETRY rows=\(table.numberOfRows) expected=\(paths.count) visible=\(table.visibleRect) clip=\(clip) frame=\(table.frame) header=\(String(describing:table.headerView?.frame)) widths=\(table.tableColumns.map{($0.identifier.rawValue,$0.width,$0.isHidden)})");fflush(stdout)
        guard table.numberOfRows==paths.count else{throw Failure(description:"Native conflict row count differs from accepted model")}
        guard table.tableColumns[index].width>=160 else{throw Failure(description:"Native Path width collapsed before screenshot")}
        var nativePaths:[String]=[]
        for row in 0..<table.numberOfRows {
            guard let cell=table.view(atColumn:index,row:row,makeIfNecessary:true) as? NSTableCellView,
                  let field=cell.textField else{throw Failure(description:"Native conflict path cell missing")}
            nativePaths.append(field.stringValue)
        }
        guard nativePaths.map({Data($0.utf8)})==paths.map({Data($0.utf8)}) else{throw Failure(description:"Native conflict paths differ from sorted accepted paths")}
        if table.numberOfRows>0 {
            let first=table.rect(ofRow:0),visible=table.visibleRect
            print("CONFLICT_FIRST row=\(first) intersection=\(first.intersection(visible)) paths=\(nativePaths)");fflush(stdout)
            guard visible.minY<=first.minY+0.5,visible.maxY>=first.maxY else{throw Failure(description:"Initial conflict viewport clips first accepted row")}
        }
    }
    @MainActor static func drained()->Bool {
        CommitWindowModel.activeReloads==0 && CommitWindowModel.activeFileOperations==0 && CommitWindowModel.activePreferenceOperations==0 && CommitWindowModel.activeMetadataOperations==0 && CommitWindowModel.activeIssueProviderOperations==0 && CommitWindowModel.activeCommitPreflights==0 && PatchWindowModel.activeOperations==0 && PatchDocumentSession.activeOperations==0 && LogDocumentOpenSession.activeRequests==0 && LogWindowModel.activeHistoryLoads==0 && LogWindowModel.activeFileOpenReads==0 && LogWindowModel.activeActionReads==0 && LogWindowModel.activeReferenceReads==0 && LogWindowModel.activeChangedFileColumnQuestions==0 && ResolveWindowModel.activeOperations==0 && ResolveWindowController.activeReleases==0 && SynchronizationWindowController.activeInlineReleases==0 && StatusWindowModel.activeOperations==0
    }
    @MainActor static func closeOwned(_ owner:NSWindowController)throws {
        if let owner=owner as? CommitWindowController {if owner.model.messageFocusAvailable {owner.close()}}
        else if let owner=owner as? LogWindowController {if !owner.model.isInvalidated {owner.close()}}
        else if let owner=owner as? ResolveWindowController {if !owner.retired {owner.close()}}
        else if let owner=owner as? SynchronizationWindowController {if !owner.model.closed {owner.close()}}
        else {throw Failure(description:"Unrecognized capture controller; refuse generic window close")}
    }
    @MainActor static func descendants(_ view:NSView)->[NSView] {[view]+view.subviews.flatMap(descendants)}
    @MainActor static func commitProjection(_ owner:CommitWindowController)->Bool {
        guard let window=owner.window,let content=window.contentView else{return false}
        content.layoutSubtreeIfNeeded()
        let model=owner.model,probes=descendants(content).compactMap{$0 as? CommitFileInteraction.Probe}
        let keys=model.gitGuiInterface ? ["unstaged","staged"]:["checkbox"]
        var tables=Set<ObjectIdentifier>()
        for key in keys {
            guard let table=model.fileListTable(key:key),table.window === window,tables.insert(ObjectIdentifier(table)).inserted,
                  let probe=probes.first(where:{$0.nativeTable === table}),probe.window === window,probe.nativeColumnLayoutReady,
                  probe.contentRevision==model.fileReportRevision,table.numberOfRows==probe.rows.count else{return false}
            let expected=model.gitGuiInterface ? model.guiFileListSnapshot(staged:key=="staged").entries:model.displayedFileEntries
            guard probe.rows.compactMap(\.entry).map({Data($0.path.utf8)})==expected.map({Data($0.path.utf8)}) else{return false}
        }
        return true
    }
    @MainActor static func logProjection(_ owner:LogWindowController)->Bool {
        guard let window=owner.window,let content=window.contentView else{return false};content.layoutSubtreeIfNeeded()
        guard let table=descendants(content).compactMap({$0 as? LogChangedFileNativeTable}).first,
              table.window === window,table.numberOfRows==owner.model.fileTableRows.count,
              let column=table.tableColumns.firstIndex(where:{$0.identifier.rawValue==StatusListColumn.path.rawValue}) else{return false}
        for (index,row) in owner.model.fileTableRows.enumerated() {
            guard let file=row.file else{continue}
            guard let cell=table.view(atColumn:column,row:index,makeIfNecessary:true) as? NSTableCellView,
                  cell.textField?.stringValue==owner.model.changedFileText(file,column:.path) else{return false}
        }
        return true
    }
    @MainActor static func clean()async throws {
        let retained=owners;owners=[]
        for owner in retained {try closeOwned(owner)}
        try await wait{drained()}
        try await wait{retained.allSatisfy{$0.window?.isVisible != true && $0.window?.attachedSheet==nil && $0.window?.sheetParent==nil}}
        guard NSApp.windows.allSatisfy({!$0.isVisible && $0.attachedSheet==nil && $0.sheetParent==nil})else{throw Failure(description:"Owned capture window/sheet leaked")}
        print("CLEANUP \(retained.count) known primary owners retired once; no visible windows/sheets; actual workers drained");fflush(stdout)
        withExtendedLifetime(retained){}
    }
    @MainActor static func main()async {
        do{try await run();try await clean();print("Captured current primary cohort; owned cleanup complete");fflush(stdout)}
        catch{try? await clean();fputs("Current primary capture failed: \(error)\n",stderr);fflush(stderr);exit(1)}
    }
    @MainActor static func requireUnlockedSession()throws {
        guard let session=CGSessionCopyCurrentDictionary() as? [String:Any] else{throw Failure(description:"Screenshots are waiting for an available, unlocked macOS desktop session; no demo repository or window was created.")}
        let locked=session["CGSSessionScreenIsLocked"] as? NSNumber
        print("CAPTURE_SESSION available=true screenLocked=\(locked.map{String($0.boolValue)} ?? "unknown")");fflush(stdout)
        if locked?.boolValue==true {throw Failure(description:"Screenshots are waiting for the macOS screen to be unlocked; no demo repository or window was created.")}
    }
    @MainActor static func run()async throws {
        NSApp.setActivationPolicy(.accessory)
        print("RECEIVER pid=\(getpid())");fflush(stdout)
        try requireUnlockedSession()
        let fixture=URL(fileURLWithPath:CommandLine.arguments[1],isDirectory:true).standardizedFileURL,root=fixture.appendingPathComponent("Harbor"),git=URL(fileURLWithPath:CommandLine.arguments[2])
        try FileManager.default.createDirectory(at:root,withIntermediateDirectories:true)
        let repo=GitRepository(root:root,executable:git),output=URL(fileURLWithPath:ProcessInfo.processInfo.environment["TURTLEGIT_PREVIEW_CAPTURE_DIR"] ?? "build/qa/manual-commit-captures-2026-11-23")
        try FileManager.default.createDirectory(at:output,withIntermediateDirectories:true)
        _ = try await repo.run(["init","-b","main"])
        for (key,value) in [("user.name","TurtleGit Team"),("user.email","demo@example.invalid"),("commit.gpgsign","false"),("core.hooksPath","/dev/null"),("tgit.commitstagingsupport","false"),("tgit.showpatch","false"),("bugtraq.label","Issue number:"),("bugtraq.message","Issue: %BUGID%")] {_ = try await repo.run(["config",key,value])}
        for folder in ["Sources","Tests"] {try FileManager.default.createDirectory(at:root.appendingPathComponent(folder),withIntermediateDirectories:true)}
        let initial:[String:String]=["README.md":"# Harbor\n\nA native Git client example.\n","Sources/Repository.swift":"struct Repository {\n    var name = \"Harbor\"\n}\n","Sources/Colors.swift":"enum Colors {\n    static let status = \"blue\"\n}\n","Tests/RepositoryTests.swift":"func testRepository() {\n    // Sample test\n}\n",".gitignore":"*.ignored\n"]
        for (path,text) in initial {try Data(text.utf8).write(to:root.appendingPathComponent(path))};try await repo.stage(["."]);_ = try await repo.commit(message:"Create the Harbor project")
        _ = try await repo.run(["switch","-c","feature/status-badges"])
        try Data("struct BadgePalette {\n    let modified = \"blue\"\n    let added = \"purple\"\n}\n".utf8).write(to:root.appendingPathComponent("Sources/BadgePalette.swift"));try await repo.stage(["."]);_ = try await repo.commit(message:"Add colorful status badges")
        _ = try await repo.run(["switch","main"]);try Data("# Harbor\n\nA native Git client example.\n\nInspect history with its compact commit graph.\n".utf8).write(to:root.appendingPathComponent("README.md"));try await repo.stage(["README.md"]);_ = try await repo.commit(message:"Describe the history view")
        _ = try await repo.run(["merge","--no-ff","feature/status-badges","-m","Merge native status badges\n\nKeep familiar colors and original icons in native macOS dialogs."])
        _ = try await repo.run(["tag","v1.0"])
        try Data("# Harbor\n\nA native Git client example.\n\nInspect history with its compact commit graph.\n\nKeep the familiar Commit workflow on macOS.\n".utf8).write(to:root.appendingPathComponent("README.md"));try await repo.stage(["README.md"])
        try Data("# Harbor\n\nA native Git client example.\n\nInspect history with its compact commit graph.\n\nKeep the familiar Commit workflow on macOS.\nShow original status icons in Finder.\n".utf8).write(to:root.appendingPathComponent("README.md"))
        try Data("struct Repository {\n    var name = \"Harbor\"\n    var showsStatus = true\n}\n".utf8).write(to:root.appendingPathComponent("Sources/Repository.swift"))
        try FileManager.default.removeItem(at:root.appendingPathComponent("Tests/RepositoryTests.swift"))
        try Data("struct StatusBadge {\n    let title: String\n}\n".utf8).write(to:root.appendingPathComponent("Sources/StatusBadge.swift"))
        try Data("Private ignored example\n".utf8).write(to:root.appendingPathComponent("sample.ignored"))
        _ = try await repo.assignChangelist(paths:["Sources/Repository.swift"],name:"Native dialogs")
        _ = try await repo.assignChangelist(paths:["Tests/RepositoryTests.swift"],name:"ignore-on-commit")
        // Private remote-tracking refs create meaningful outgoing history without network access.
        _ = try await repo.run(["remote","add","origin",root.path])
        let remoteTip=try await repo.run(["rev-parse","HEAD~1"]).text.trimmingCharacters(in:.whitespacesAndNewlines)
        _ = try await repo.run(["update-ref","refs/remotes/origin/main",remoteTip])
        _ = try await repo.run(["config","branch.main.remote","origin"])
        _ = try await repo.run(["config","branch.main.merge","refs/heads/main"])
        let conflictRoot=fixture.appendingPathComponent("Harbor-conflicts")
        try FileManager.default.createDirectory(at:conflictRoot,withIntermediateDirectories:true)
        let conflicts=GitRepository(root:conflictRoot,executable:git)
        _ = try await conflicts.run(["init","-b","main"])
        for (key,value) in [("user.name","TurtleGit Team"),("user.email","demo@example.invalid"),("commit.gpgsign","false"),("core.hooksPath","/dev/null")] {_ = try await conflicts.run(["config",key,value])}
        let conflictPaths=["README.md","Repository.swift","Palette.swift"]
        for path in conflictPaths {try Data("Native repository example\n".utf8).write(to:conflictRoot.appendingPathComponent(path))}
        try await conflicts.stage(["."]);_ = try await conflicts.commit(message:"Create conflict demonstration")
        _ = try await conflicts.run(["switch","-c","feature/badges"])
        for path in conflictPaths {try Data("Incoming status badges\n".utf8).write(to:conflictRoot.appendingPathComponent(path))}
        try await conflicts.stage(["."]);_ = try await conflicts.commit(message:"Add incoming badge changes")
        _ = try await conflicts.run(["switch","main"])
        for path in conflictPaths {try Data("Local native status badges\n".utf8).write(to:conflictRoot.appendingPathComponent(path))}
        try await conflicts.stage(["."]);_ = try await conflicts.commit(message:"Improve local badge presentation")
        _ = try await conflicts.run(["merge","feature/badges"],successfulExitCodes:0...1)
        guard try await conflicts.conflicts().count==conflictPaths.count else{throw Failure(description:"Private merge did not create all screenshot conflicts")}
        let conflictHead=try await conflicts.run(["rev-parse","HEAD"]).stdout
        let conflictStatus=try await conflicts.run(["status","--porcelain=v1","-z"]).stdout
        let conflictIndex=try Data(contentsOf:conflictRoot.appendingPathComponent(".git/index"))
        let conflictConfig=try Data(contentsOf:conflictRoot.appendingPathComponent(".git/config"))
        let conflictContents=try conflictPaths.map{try Data(contentsOf:conflictRoot.appendingPathComponent($0))}
        let head=try await repo.run(["rev-parse","HEAD"]).stdout,index=try await repo.run(["write-tree"]).stdout,status=try await repo.run(["status","--porcelain=v1","-z"]).stdout
        let indexBytes=try Data(contentsOf:root.appendingPathComponent(".git/index")),configBytes=try Data(contentsOf:root.appendingPathComponent(".git/config"))
        let suite="TurtleGit.PrimaryCaptures."+UUID().uuidString,prefs=UserDefaults(suiteName:suite)!
        defer {prefs.removePersistentDomain(forName:suite)}
        prefs.set(false,forKey:"EnableLogCache");prefs.set(false,forKey:"EnableGravatar");prefs.set(true,forKey:"ShowAppContextMenuIcons");prefs.set(12,forKey:"LogFontSize");prefs.set("Menlo",forKey:"LogFontName")
        prefs.set(false,forKey:"LogIncludeWorkingTreeChanges");prefs.set(false,forKey:"RelativeTimes");prefs.set(true,forKey:"UseSystemLocaleForDates")
        prefs.set(0,forKey:"CommitShowUnversionedFilesHint");prefs.set(false,forKey:"TurtleGit.Commit.GitGuiInterface")
        prefs.set(1,forKey:"DialogTitles");prefs.set(false,forKey:"UseLibgit2");prefs.set(false,forKey:"Autocompletion");prefs.set(false,forKey:"Gravatar")
        prefs.set(true,forKey:"HintStagingMode");prefs.set(true,forKey:"HintHierarchicalConfig")
        prefs.set(true,forKey:"Commit.SkipCancelConfirmation")
        try NativeIssueAssociations.save([NativeIssueAssociation(path:root.path,parameters:#"{"linkText":"Choose issues…","messageTemplate":"Issue: %BUGID%","requireIssue":false,"issues":[{"id":"42","summary":"Improve native repository status"}]}"#)],to:prefs)

        let captureStamp=ProcessInfo.processInfo.environment["TURTLEGIT_PREVIEW_CAPTURE_STAMP"] ?? "2026-11-23"
        let scenes=Set((ProcessInfo.processInfo.environment["TURTLEGIT_CAPTURE_SCENES"] ?? "commit-classic,commit-staging,log,resolve,sync-history,sync-conflicts").split(separator:",").map(String.init))
        for (appearance,theme) in [(NSAppearance.Name.aqua,"light"),(.darkAqua,"dark")] {
            for (gui,kind) in [(false,"commit-classic"),(true,"commit-staging")] {
                guard scenes.contains(kind) else{continue}
                prefs.set(gui,forKey:"TurtleGit.Commit.GitGuiInterface")
                let owner=CommitWindowController(repository:repo,access:nil,defaults:prefs);owners.append(owner)
                guard let window=owner.window else{throw Failure(description:"Actual Commit window missing")}
                window.alphaValue=0
                window.appearance=NSAppearance(named:appearance)
                window.setContentSize(.init(width:1160,height:840));try await prepare(window)
                owner.model.confirmCancel={$0(true)};owner.model.reload()
                try await wait{!owner.model.busy && owner.model.hasHead && owner.model.gitGuiInterface==gui && owner.model.nativeIssueProvider != nil && !owner.model.inputsBlocked && commitProjection(owner)}
                owner.model.message="Improve repository status display\n\nKeep familiar colors and original icons in native Mac dialogs."
                owner.model.issueID="42"
                owner.model.checked=["README.md","Sources/Repository.swift"]
                owner.model.setFormOption(.authorDate,value:true,receipt:owner.model.formReceipt)
                try await wait{!owner.model.loadingAuthorDate && !owner.model.inputsBlocked && commitProjection(owner)}
                owner.model.authorDate=Date(timeIntervalSince1970:1793266200)
                if gui {
                    owner.model.selectGuiFiles(["Sources/Repository.swift"],staged:false)
                    try await wait{commitProjection(owner) && owner.model.guiStaged==false && owner.model.selection==["Sources/Repository.swift"] && owner.model.guiPatch != nil && owner.model.guiPatch?.busy==false && owner.model.guiPatch?.document.files.isEmpty==false}
                }
                owner.model.supersedeFocusIntent()
                try await png(window,output.appendingPathComponent("mac-"+kind+"-"+theme+"-"+captureStamp+".png"))
                try closeOwned(owner);try await wait{!owner.canReuse && owner.window?.isVisible != true && drained()}
            }
            if scenes.contains("log") {
            let log=LogWindowController(repository:repo,access:nil,labelDefaults:prefs,savesColumnLayout:false,savesGeometry:false)
            owners.append(log);log.window!.alphaValue=0;log.window!.appearance=NSAppearance(named:appearance)
            log.window!.setContentSize(.init(width:1120,height:790));try await prepare(log.window!);log.model.reload()
            try await wait{!log.model.busy && !log.model.entries.isEmpty}
            guard let merge=log.model.entries.first(where:{$0.parents.count==2})else{throw Failure(description:"Private Log merge missing")}
            log.model.select([merge.hash]);try await wait{!log.model.busy && log.model.fileGroups.count==2}
            log.model.setChangedFileColumn(.removed,visible:true)
            try await wait{logProjection(log)}
            try await png(log.window!,output.appendingPathComponent("mac-log-"+theme+"-"+captureStamp+".png"));try closeOwned(log);try await wait{drained()}

            }
            if scenes.contains("resolve") {
            let resolve=ResolveWindowController(repository:conflicts,access:nil,paths:[],preferences:prefs)
            owners.append(resolve);resolve.window!.alphaValue=0;resolve.window!.appearance=NSAppearance(named:appearance)
            resolve.window!.setContentSize(.init(width:900,height:510));try await prepare(resolve.window!);resolve.model.load()
            try await wait{!resolve.model.busy && resolve.model.entries.count==conflictPaths.count}
            resolve.model.selection=[conflictPaths[0]];resolve.model.focusedFilePath=conflictPaths[0]
            try await conflictGeometry(resolve.window!,paths:resolve.model.sortedReportEntries.map(\.path))
            try await png(resolve.window!,output.appendingPathComponent("mac-resolve-"+theme+"-"+captureStamp+".png"));try closeOwned(resolve);try await wait{drained()}

            }
            if scenes.contains("sync-history") {
            let sync=SynchronizationWindowController(repository:repo,access:nil,preferences:prefs)
            owners.append(sync);sync.window!.alphaValue=0;sync.window!.appearance=NSAppearance(named:appearance)
            sync.window!.setContentSize(.init(width:1050,height:660));try await prepare(sync.window!);sync.model.reload(selectTracking:true,initial:true)
            try await wait{!sync.model.busy && !(sync.model.outgoing?.commits.isEmpty ?? true)}
            try await png(sync.window!,output.appendingPathComponent("mac-sync-history-"+theme+"-"+captureStamp+".png"));try closeOwned(sync);try await wait{drained()}

            }
            if scenes.contains("sync-conflicts") {
            let conflictSync=SynchronizationWindowController(repository:conflicts,access:nil,preferences:prefs)
            owners.append(conflictSync);conflictSync.window!.alphaValue=0;conflictSync.window!.appearance=NSAppearance(named:appearance)
            conflictSync.window!.setContentSize(.init(width:1050,height:660));try await prepare(conflictSync.window!);try await wait{!conflictSync.model.busy};conflictSync.model.tab=6
            let actions=conflictSync.model.conflictFileActions;actions.requestReload()
            try await wait{!conflictSync.model.busy && !actions.busy && actions.files.count==conflictPaths.count && !actions.fileListRefresh.hasPendingPosition}
            guard actions.sortedRows.count==conflictPaths.count else{throw Failure(description:"Sync filter lost accepted conflict paths")}
            actions.selection=[conflictPaths[0]]
            try await conflictGeometry(conflictSync.window!,paths:actions.sortedRows.map(\.path))
            try await png(conflictSync.window!,output.appendingPathComponent("mac-sync-conflicts-"+theme+"-"+captureStamp+".png"));try closeOwned(conflictSync);try await wait{drained()}
            }
        }
        guard try await conflicts.run(["rev-parse","HEAD"]).stdout==conflictHead,
              try await conflicts.run(["status","--porcelain=v1","-z"]).stdout==conflictStatus,
              try Data(contentsOf:conflictRoot.appendingPathComponent(".git/index"))==conflictIndex,
              try Data(contentsOf:conflictRoot.appendingPathComponent(".git/config"))==conflictConfig,
              try conflictPaths.map({try Data(contentsOf:conflictRoot.appendingPathComponent($0))})==conflictContents
        else{throw Failure(description:"Capture changed paused merge HEAD/index/config/working contents")}
        let afterHead=try await repo.run(["rev-parse","HEAD"]).stdout,afterIndex=try await repo.run(["write-tree"]).stdout,afterStatus=try await repo.run(["status","--porcelain=v1","-z"]).stdout
        guard head==afterHead,index==afterIndex,status==afterStatus,try Data(contentsOf:root.appendingPathComponent(".git/index"))==indexBytes,try Data(contentsOf:root.appendingPathComponent(".git/config"))==configBytes else{throw Failure(description:"Capture changed private HEAD/index/config/working status")}
        print("CAPTURE baseline HEAD/index tree/raw index/config/working status preserved; no Commit/stage/apply/save actions");fflush(stdout)
    }
}
