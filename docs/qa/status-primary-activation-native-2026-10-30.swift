// SPDX-License-Identifier: GPL-2.0-or-later
import AppKit
import ObjectiveC
import TurtleGitCore

private extension NSWindow {
    @objc func quietStatusPrimaryOrder(_ mode:NSWindow.OrderingMode,relativeTo number:Int) {alphaValue=0;setFrameOrigin(.init(x:-24000,y:-24000));quietStatusPrimaryOrder(mode,relativeTo:number)}
    @objc func quietStatusPrimarySheet(_ sheet:NSWindow,completionHandler:((NSApplication.ModalResponse)->Void)?) {sheet.alphaValue=0;sheet.setFrameOrigin(.init(x:-24000,y:-24000));quietStatusPrimarySheet(sheet,completionHandler:completionHandler)}
}
@MainActor @main struct StatusPrimaryActivationVerification {
    struct Failure:Error,CustomStringConvertible {let description:String}
    static func require(_ value:Bool,_ message:String,line:Int = #line)throws {if !value {throw Failure(description:"\(line): "+message)}}
    static func unwrap<T>(_ value:T?,_ message:String)throws->T {guard let value else{throw Failure(description:message)};return value}
    static func wait(_ message:String,_ predicate:()->Bool)async throws {for _ in 0..<2000 {if predicate(){return};try await Task.sleep(nanoseconds:10_000_000)};throw Failure(description:message)}
    static func views(_ root:NSView?)->[NSView] {guard let root else{return []};return [root]+root.subviews.flatMap{views($0)}}
    static func drained()->Bool {CommitWindowModel.activeReloads==0 && CommitWindowModel.activeCommitPreflights==0 && CommitWindowModel.activeFileOperations==0 && CommitWindowModel.activeMetadataOperations==0 && CommitWindowModel.activePreferenceOperations==0 && StatusWindowModel.activeOperations==0 && RevertWindowModel.activeOperations==0 && ResolveWindowModel.activeOperations==0 && FileListComparisonSession.activeOperations==0}
    @MainActor final class Context {
        let root:URL,git:URL,repository:GitRepository,prefs:UserDefaults,suite:String
        let conflict="conflict 雪.txt",other="other-conflict.txt",normal="ordinary.txt"
        var owners:[NSWindowController]=[],index=Data(),head=Data(),bytes:[String:Data]=[:]
        init()throws {
            root=URL(fileURLWithPath:CommandLine.arguments[1]);git=URL(fileURLWithPath:CommandLine.arguments[2]);repository=GitRepository(root:root,executable:git,libgit2Configuration:.init(enabled:false))
            suite="TurtleGit.StatusPrimary."+UUID().uuidString;prefs=try unwrap(UserDefaults(suiteName:suite),"No private defaults")
            for key in ["HintStagingMode","HintHierarchicalConfig","Commit.SkipCancelConfirmation","AddBeforeCommit"] {prefs.set(true,forKey:key)}
            for key in ["TurtleGit.Commit.GitGuiInterface","SelectFilesForCommit","UseLibgit2","EnableGravatar"] {prefs.set(false,forKey:key)}
        }
        func setup()async throws {
            _=try await repository.run(["init","-b","main"])
            for (key,value) in [("user.name","Primary QA"),("user.email","qa@example.invalid"),("commit.gpgsign","false"),("core.hooksPath","/dev/null")] {_=try await repository.run(["config",key,value])}
            for path in [conflict,other,normal] {try Data("base\n".utf8).write(to:root.appendingPathComponent(path))}
            try await repository.stage(["."]);_=try await repository.commit(message:"Primary fixture")
            let base=try await repository.run(["rev-parse","HEAD:"+normal]).text.trimmingCharacters(in:.whitespacesAndNewlines)
            let mine=try await repository.run(["hash-object","-w","--stdin"],input:Data("mine\n".utf8)).text.trimmingCharacters(in:.whitespacesAndNewlines)
            let theirs=try await repository.run(["hash-object","-w","--stdin"],input:Data("theirs\n".utf8)).text.trimmingCharacters(in:.whitespacesAndNewlines)
            var records=""
            for path in [conflict,other] {
                records += "0 "+String(repeating:"0",count:40)+"\t"+path+"\0"+"100644 \(base) 1\t\(path)\0"+"100644 \(mine) 2\t\(path)\0"+"100644 \(theirs) 3\t\(path)\0"
                try Data("<<<<<<< mine\nmine\n=======\ntheirs\n>>>>>>> theirs\n".utf8).write(to:root.appendingPathComponent(path))
            }
            _=try await repository.run(["update-index","-z","--index-info"],input:Data(records.utf8))
            try Data("ordinary work\n".utf8).write(to:root.appendingPathComponent(normal))
            head=try await repository.run(["rev-parse","HEAD"]).stdout
            for path in [conflict,other,normal] {bytes[path]=try Data(contentsOf:root.appendingPathComponent(path))}
        }
        func preserved()async throws {
            try require(try await repository.run(["rev-parse","HEAD"]).stdout==head,"Activation changed HEAD")
            try require(try Data(contentsOf:root.appendingPathComponent(".git/index"))==index,"Activation changed index")
            for(path,value)in bytes {try require(try Data(contentsOf:root.appendingPathComponent(path))==value,"Activation changed working bytes")}
        }
        func clean()async throws {
            owners.forEach{$0.close()}
            try await wait("Legacy primary owned windows/workers did not drain") {drained() && owners.allSatisfy{$0.window?.isVisible != true && $0.window?.attachedSheet==nil && $0.window?.sheetParent==nil}}
            prefs.removePersistentDomain(forName:suite)
        }
    }
    static var inputBoundaries:[String]=[]
    static func boundary(_ value:String) {inputBoundaries.append(value);if inputBoundaries.count>40{inputBoundaries.removeFirst()};print("STATUS INPUT: "+value);fflush(stdout)}
    static func currentReport(_ owner:NSWindowController,_ probe:StatusListPrimaryActionBridge.Probe)->Bool {
        guard probe.active,probe.window === owner.window,!probe.isHiddenOrHasHiddenAncestor,
              let table=try? table(owner),table.window === owner.window,table.numberOfRows==probe.rows.count else{return false}
        let expected:[String?],revision:UUID
        if let status=owner as? StatusWindowController {
            expected=status.model.tableRows.map{$0.row.entry?.id};revision=status.model.primaryActionRevision
        } else if let revert=owner as? RevertWindowController {
            expected=revert.model.rows.map{Optional($0.id)};revision=revert.model.commands.primaryActionRevision
        } else if let commit=owner as? CommitWindowController {
            // Group header holes belong to the native projection, not Git rows.
            return probe.revision==commit.model.fileReportRevision &&
                probe.rows.compactMap{$0}.map{Data($0.utf8)}==commit.model.displayedFileEntries.map{Data($0.path.utf8)}
        } else {return true}
        // Native selection retires model receipts synchronously. Await the
        // mounted report's exact generation as well as its path ordering before
        // another actual pointer/key gesture; a consumed stale event is not an
        // accepted model action.
        return probe.revision==revision && probe.rows.map{$0.map{Data($0.utf8)}}==expected.map{$0.map{Data($0.utf8)}}
    }
    static func inputState(_ owner:NSWindowController,_ probe:StatusListPrimaryActionBridge.Probe)->String {
        let table=try? table(owner)
        let revision:UUID?=(owner as? CommitWindowController)?.model.fileReportRevision ?? (owner as? StatusWindowController)?.model.primaryActionRevision ?? (owner as? RevertWindowController)?.model.commands.primaryActionRevision
        return "owner=\(type(of:owner)),probeRevision=\(probe.revision),modelRevision=\(String(describing:revision)),current=\(currentReport(owner,probe)),active=\(probe.active),rows=\(probe.rows.count),tableRows=\(table?.numberOfRows ?? -1),nativeSelection=\(String(describing:table?.selectedRowIndexes)),probeWindow=\(probe.window === owner.window),visible=\(owner.window?.isVisible==true),hidden=\(probe.isHiddenOrHasHiddenAncestor),sheet=\(owner.window?.attachedSheet != nil),modal=\(NSApp.modalWindow?.title ?? "none")"
    }
    static func bridge(_ owner:NSWindowController)async throws->StatusListPrimaryActionBridge.Probe {
        do {
            try await wait("Primary row bridge not mounted") {
                // Offscreen windows still need layout after their asynchronous
                // report snapshot replaces the initial loading presentation.
                owner.window?.contentView?.layoutSubtreeIfNeeded()
                return views(owner.window?.contentView).compactMap{$0 as? StatusListPrimaryActionBridge.Probe}.contains{$0.active && !$0.rows.isEmpty && currentReport(owner,$0)}
            }
        } catch {
            let probes=views(owner.window?.contentView).compactMap{$0 as? StatusListPrimaryActionBridge.Probe}
            let tables=views(owner.window?.contentView).compactMap{$0 as? NSTableView}
            let probeState=probes.map {"active=\($0.active),rows=\($0.rows),window=\($0.window != nil),revision=\($0.revision),current=\(currentReport(owner,$0))"}
            let tableState=tables.map {"rows=\($0.numberOfRows),hidden=\($0.isHiddenOrHasHiddenAncestor)"}
            print("PRIMARY MOUNT: owner=\(type(of:owner)) visible=\(owner.window?.isVisible == true) frame=\(String(describing:owner.window?.frame)) probes=\(probeState) tables=\(tableState)")
            throw error
        }
        return try unwrap(views(owner.window?.contentView).compactMap{$0 as? StatusListPrimaryActionBridge.Probe}.first{$0.active && !$0.rows.isEmpty && currentReport(owner,$0)},"No live primary bridge")
    }
    static func table(_ owner:NSWindowController,file:StaticString = #fileID,line:Int = #line)throws->NSTableView {
        let tables=views(owner.window?.contentView).compactMap{$0 as? NSTableView}
        return try unwrap(tables.first{$0.headerView != nil && $0.window === owner.window && !$0.isHiddenOrHasHiddenAncestor && $0.isEnabled},"No mounted enabled native source report at \(file):\(line),owner=\(type(of:owner)),tables=\(tables.map{"rows=\($0.numberOfRows),owner=\($0.window === owner.window),enabled=\($0.isEnabled),hidden=\($0.isHiddenOrHasHiddenAncestor),header=\($0.headerView != nil)"})")
    }
    static func nativeResolveReport(_ owner:NSWindowController,phase:String)async throws->(NSTableView,ConflictReportTable.Coordinator) {
        let resolve=try unwrap(owner as? ResolveWindowController,"Expected native Resolve owner")
        var accepted:(NSTableView,ConflictReportTable.Coordinator)?
        do {try await wait("Native Resolve report admission: "+phase) {
            owner.window?.contentView?.layoutSubtreeIfNeeded()
            guard let table=try? table(owner),let report=table.dataSource as? ConflictReportTable.Coordinator,
                  report.owner.enabled,table.numberOfRows==report.owner.rows.count,
                  report.owner.rows.map({Data($0.path.utf8)})==resolve.model.sortedReportEntries.map({Data($0.path.utf8)}) else{return false}
            accepted=(table,report);return true
        }}catch{
            let tables=views(owner.window?.contentView).compactMap{$0 as? NSTableView}.map{"rows=\($0.numberOfRows),owner=\($0.window === owner.window),enabled=\($0.isEnabled),hidden=\($0.isHiddenOrHasHiddenAncestor)"}
            boundary("Resolve admission failed phase=\(phase),canInteract=\(resolve.model.canInteract),busy=\(resolve.model.busy),expected=\(resolve.model.sortedReportEntries.map(\.path)),tables=\(tables)")
            throw error
        }
        return try unwrap(accepted,"Native Resolve admission lost report")
    }
    static func select(_ owner:NSWindowController,paths:[String],accepted:()->Bool)async throws {
        if owner is ResolveWindowController {
            let (table,report)=try await nativeResolveReport(owner,phase:"selection"),wanted=GitPathSet(paths)
            owner.window?.makeFirstResponder(table)
            CommitFileInteraction.replaceSelection(in:table,with:IndexSet(report.owner.rows.indices.filter{wanted.contains(report.owner.rows[$0].path)}))
            try await wait("Native Resolve multi-selection not projected"){owner.window?.contentView?.layoutSubtreeIfNeeded();return accepted() && report.owner.selection==wanted};return
        }
        let probe=try await bridge(owner),table=try table(owner),wanted=GitPathSet(paths)
        try await wait("Native rows not ready"){table.numberOfRows==probe.rows.count}
        owner.window?.makeFirstResponder(table)
        CommitFileInteraction.replaceSelection(in:table,with:IndexSet(probe.rows.indices.filter{probe.rows[$0].map{wanted.contains($0)} ?? false}))
        try await wait("Native multi-selection and current report receipt not projected"){owner.window?.contentView?.layoutSubtreeIfNeeded();return accepted() && views(owner.window?.contentView).compactMap{$0 as? StatusListPrimaryActionBridge.Probe}.contains{currentReport(owner,$0)}}
    }
    static func click(_ owner:NSWindowController,path:String,shift:Bool=false,column:Int?=nil)async throws {
        if owner is ResolveWindowController {try await nativeResolveClick(owner,path:path,shift:shift,column:column ?? 1);return}
        let probe=try await bridge(owner),table=try table(owner)
        let row=try unwrap(probe.rows.firstIndex(where:{candidate in candidate.map{GitReferenceName.equal($0,path)} ?? false}),"Clicked row absent")
        table.scrollRowToVisible(row);owner.window?.contentView?.layoutSubtreeIfNeeded()
        let col=column ?? probe.checkboxColumns
        table.scrollColumnToVisible(col);owner.window?.contentView?.layoutSubtreeIfNeeded()
        let cell=table.frameOfCell(atColumn:col,row:row).intersection(table.visibleRect)
        try require(!cell.isEmpty,"Native primary cell clipped before pointer dispatch; "+inputState(owner,probe))
        let point=table.convert(NSPoint(x:cell.midX,y:cell.midY),to:nil)
        try require(table.row(at:table.convert(point,from:nil))==row && table.column(at:table.convert(point,from:nil))==col,"Native primary pointer resolved another row/column; "+inputState(owner,probe))
        let event=try unwrap(NSEvent.mouseEvent(with:.leftMouseDown,location:point,modifierFlags:shift ? .shift:[],timestamp:ProcessInfo.processInfo.systemUptime,windowNumber:owner.window!.windowNumber,context:nil,eventNumber:1,clickCount:2,pressure:1),"No native double-click event")
        boundary("pointer begin path=\(String(reflecting:path)),row=\(row),column=\(col),shift=\(shift),"+inputState(owner,probe))
        let forward=probe.activate
        probe.activate={receipt in
            boundary("pointer forwarded paths=\(String(reflecting:receipt.paths)),mark=\(String(reflecting:receipt.path)),alternate=\(receipt.alternate),receiptRevision=\(receipt.revision),"+inputState(owner,probe))
            forward?(receipt)
        }
        defer{probe.activate=forward}
        let observed=probe.observe(event)
        boundary("pointer ended consumed=\(observed==nil),"+inputState(owner,probe))
        if col<probe.checkboxColumns {try require(observed === event,"Checkbox event was swallowed by row activation adapter")}
        else {try require(observed==nil,"Source default double-click was not consumed by actual row adapter")}
    }
    /// The native Resolve report replaced the earlier SwiftUI Probe. Exercise
    /// its real AppKit mouse tracker/target/action, using the same scoped
    /// offscreen key-state seam as the retained Log/Browser pointer fixtures.
    static func nativeResolveClick(_ owner:NSWindowController,path:String,shift:Bool,column:Int)async throws {
        let (table,report)=try await nativeResolveReport(owner,phase:"pointer")
        let row=try unwrap(report.owner.rows.firstIndex{GitReferenceName.equal($0.path,path)},"Native Resolve clicked row absent")
        let window=try unwrap(table.window,"Native Resolve window absent")
        table.scrollRowToVisible(row);table.scrollColumnToVisible(column);window.contentView?.layoutSubtreeIfNeeded()
        try require(window.makeFirstResponder(table),"Native Resolve report refused focus")
        let rectangle=table.frameOfCell(atColumn:column,row:row).intersection(table.visibleRect)
        try require(!rectangle.isEmpty,"Native Resolve clicked cell is clipped")
        let point=table.convert(NSPoint(x:rectangle.midX,y:rectangle.midY),to:nil),stamp=ProcessInfo.processInfo.systemUptime
        let down=try unwrap(NSEvent.mouseEvent(with:.leftMouseDown,location:point,modifierFlags:shift ? .shift:[],timestamp:stamp,windowNumber:window.windowNumber,context:nil,eventNumber:11,clickCount:2,pressure:1),"Native Resolve down absent")
        let up=try unwrap(NSEvent.mouseEvent(with:.leftMouseUp,location:point,modifierFlags:shift ? .shift:[],timestamp:stamp+0.01,windowNumber:window.windowNumber,context:nil,eventNumber:12,clickCount:2,pressure:0),"Native Resolve up absent")
        let selector=#selector(getter:NSWindow.isKeyWindow),method=try unwrap(class_getInstanceMethod(NSWindow.self,#selector(getter:NSWindow.isKeyWindow)),"Native key-state getter absent")
        let original=method_getImplementation(method)
        let injected:@convention(block)(NSWindow)->Bool={source in
            if source === window{return true}
            typealias Getter=@convention(c)(NSWindow,Selector)->Bool
            return unsafeBitCast(original,to:Getter.self)(source,selector)
        }
        let implementation=imp_implementationWithBlock(injected)
        class_replaceMethod(NSWindow.self,selector,implementation,method_getTypeEncoding(method))
        defer{class_replaceMethod(NSWindow.self,selector,original,method_getTypeEncoding(method));imp_removeBlock(implementation)}
        NSApp.postEvent(up,atStart:true)
        ComparisonToolInvocation.$alternate.withValue(shift){table.mouseDown(with:down)}
    }
    static func checkbox(_ owner:NSWindowController,path:String,value:()->Bool)async throws {
        if owner is ResolveWindowController {_ = try await nativeResolveReport(owner,phase:"checkbox")}
        let before=value()
        // Resolve's separate pointer assertion already exercised its real
        // checkbox column. Unlike Probe.observe, native mouse tracking can
        // toggle that control, so do not add another pointer mutation here.
        if !(owner is ResolveWindowController) {try await click(owner,path:path,column:0)}
        @MainActor func button()throws->NSButton {
            if owner is ResolveWindowController {
                let table=try Self.table(owner),report=try unwrap(table.dataSource as? ConflictReportTable.Coordinator,"Native Resolve checkbox coordinator missing")
                let row=try unwrap(report.owner.rows.firstIndex{GitReferenceName.equal($0.path,path)},"Native Resolve checkbox row absent")
                return try unwrap(views(table.view(atColumn:0,row:row,makeIfNecessary:true)).compactMap{$0 as? NSButton}.first,"Native Resolve checkbox missing")
            }
            let probe=try unwrap(views(owner.window?.contentView).compactMap{$0 as? StatusListPrimaryActionBridge.Probe}.first{currentReport(owner,$0)},"Checkbox bridge retired or stale")
            let row=try unwrap(probe.rows.firstIndex(where:{candidate in candidate.map{GitReferenceName.equal($0,path)} ?? false}),"Checkbox row missing")
            let table=try Self.table(owner)
            return try unwrap(views(table.view(atColumn:0,row:row,makeIfNecessary:true)).compactMap{$0 as? NSButton}.first,"No mounted native checkbox")
        }
        @MainActor func reflected()->Bool {
            owner.window?.contentView?.layoutSubtreeIfNeeded()
            guard let button=try? button(),button.state == (value() ? .on:.off) else{return false}
            guard owner is ResolveWindowController else{return true}
            guard let table=try? Self.table(owner),let report=table.dataSource as? ConflictReportTable.Coordinator,
                  let row=report.owner.rows.first(where:{GitReferenceName.equal($0.path,path)}) else{return false}
            // The action reads its coordinator snapshot, not just NSButton's
            // immediate visual toggle. Await SwiftUI's accepted projection
            // before sending the next genuine native control action.
            return row.checked==value()
        }
        try await wait("Native checkbox source projection not ready"){reflected()}
        try button().performClick(nil)
        try await wait("Native checkbox did not toggle"){value() != before}
        try await wait("Native checkbox presentation/source did not follow action"){reflected() && (try? button().state) == (before ? .off:.on)}
        try button().performClick(nil)
        try await wait("Native checkbox did not restore"){value() == before}
        try await wait("Native checkbox restored source/presentation did not settle"){reflected()}
    }
    static func verify(_ c:Context)async throws {
        let commit=CommitWindowController(repository:c.repository,access:nil,defaults:c.prefs);c.owners.append(commit);commit.showWindow(nil);commit.model.reload(paths:["."])
        try await wait("Commit not ready"){commit.model.fileListAvailable && !commit.model.busy && commit.model.commitIdentityPrepared && commit.model.changelistsLoaded && !commit.model.loadingFileMetadata && !commit.model.fileWorkPending && !commit.model.savingPreferences}
        var commitActions:[(String,[String],Bool)]=[]
        commit.model.onCompare={paths,_ in commitActions.append(("diff",paths,ComparisonToolInvocation.capture))}
        commit.model.onResolve={_,paths in commitActions.append(("edit",paths,ComparisonToolInvocation.capture))}
        try await select(commit,paths:[c.conflict,c.normal]){commit.model.selection==GitPathSet([c.conflict,c.normal])}
        let commitSelection=commit.model.selection
        c.index=try Data(contentsOf:c.root.appendingPathComponent(".git/index"))
        try await click(commit,path:c.conflict,shift:true)
        try require(commitActions.count==1 && commitActions[0].0=="edit" && commitActions[0].1==[c.conflict] && commitActions[0].2 && commit.model.selection==commitSelection,"Classic double-click did not isolate clicked conflict/Shift and retain highlight")
        try await click(commit,path:c.normal)
        try require(commitActions.count==2 && commitActions[1].0=="diff" && commitActions[1].1==[c.normal] && !commitActions[1].2 && commit.model.selection==commitSelection,"Classic ordinary double-click compared whole selection")
        try await click(commit,path:c.conflict,column:0);try require(commitActions.count==2,"Checkbox double-click launched file")
        try await checkbox(commit,path:c.normal){commit.model.checked.contains(c.normal)}
        try require(commitActions.count==2 && commit.model.selection==commitSelection,"Native checkbox action launched viewer or changed highlighted selection")
        let beforeSort=StatusListPrimaryActionReceipt(path:c.normal,revision:commit.model.fileReportRevision,alternate:false)
        commit.model.fileSortOrder=[CommitFileSort(column:.path,order:.reverse)]
        commit.model.activatePrimaryFile(beforeSort);try require(commitActions.count==2,"Classic sort retained old native row receipt")
        commit.model.fileSortOrder=[CommitFileSort(column:.path)]
        commit.model.changelists=GitChangelists(assignments:[c.normal:"Primary QA"])
        let grouped=try await bridge(commit)
        try await wait("Classic changelist group not mounted"){grouped.rows.contains{$0==nil}}
        let groupTable=try table(commit),groupRow=try unwrap(grouped.rows.firstIndex(where:{$0==nil}),"No actual group row")
        groupTable.scrollRowToVisible(groupRow)
        let groupCell=groupTable.frameOfCell(atColumn:1,row:groupRow),groupPoint=groupTable.convert(.init(x:groupCell.midX,y:groupCell.midY),to:nil)
        let groupEvent=try unwrap(NSEvent.mouseEvent(with:.leftMouseDown,location:groupPoint,modifierFlags:[],timestamp:ProcessInfo.processInfo.systemUptime,windowNumber:commit.window!.windowNumber,context:nil,eventNumber:2,clickCount:2,pressure:1),"No group event")
        try require(grouped.observe(groupEvent)==nil && commitActions.count==2,"Group row activated highlighted file")
        commit.model.changelists=GitChangelists()
        try await c.preserved()
        let oldCommit=StatusListPrimaryActionReceipt(path:c.normal,revision:commit.model.fileReportRevision,alternate:false)
        commit.model.reload(paths:["."]);try await wait("Commit reload not ready"){commit.model.fileListAvailable && !commit.model.busy && !commit.model.savingPreferences}
        commit.model.activatePrimaryFile(oldCommit);try require(commitActions.count==2,"Reload accepted stale clicked-row receipt")
        // Retain the historical focused-receipt compatibility oracle. Actual
        // native selected Return is covered by the connected November23 cohort.
        let keyboardRows=try await bridge(commit).rows
        let keyboard=try unwrap(StatusListPrimaryActionReceipt.focused([c.conflict,c.normal],focus:c.conflict,rows:keyboardRows,revision:commit.model.fileReportRevision),"No focused keyboard row")
        commit.model.activatePrimaryFile(keyboard);try require(commitActions.count==3 && commitActions.last!.1==[c.conflict],"Keyboard primary action lost focused conflict")
        commit.close();commit.model.activatePrimaryFile(keyboard);try require(commitActions.count==3,"Closed Commit accepted row activation")

        let status=StatusWindowController(repository:c.repository,access:nil,defaults:c.prefs);c.owners.append(status);status.showWindow(nil);status.model.reload()
        try await wait("Working Tree not ready"){!status.model.busy && status.model.hasStatusSnapshot}
        var statusActions:[(RepositoryAction,[String],Bool)]=[];status.model.onAction={action,paths in statusActions.append((action,paths,ComparisonToolInvocation.capture))}
        try await select(status,paths:[c.conflict,c.normal]){status.model.selection==GitPathSet([c.conflict,c.normal])}
        let statusSelection=status.model.selection
        c.index=try Data(contentsOf:c.root.appendingPathComponent(".git/index"))
        try await click(status,path:c.conflict,shift:true);try await click(status,path:c.normal)
        let statusDiagnostic="actions=\(String(reflecting:statusActions)),selection=\(String(reflecting:status.model.selection)),acceptedSelection=\(String(reflecting:statusSelection)),busy=\(status.model.busy),pending=\(status.model.primaryActivationPending),error=\(status.model.error ?? "none")"
        try require(statusActions.count==2,"Working Tree primary action count; "+statusDiagnostic)
        try require(statusActions[0].0 == .editConflict,"Working Tree conflict route; "+statusDiagnostic)
        try require(statusActions[0].1==[c.conflict],"Working Tree conflict path; "+statusDiagnostic)
        try require(statusActions[0].2,"Working Tree conflict Shift intent; "+statusDiagnostic)
        try require(statusActions[1].0 == .diff,"Working Tree ordinary route; "+statusDiagnostic)
        try require(statusActions[1].1==[c.normal],"Working Tree ordinary clicked path; "+statusDiagnostic)
        try require(status.model.selection==statusSelection,"Working Tree highlighted selection changed; "+statusDiagnostic)
        try await c.preserved()
        let oldStatus=StatusListPrimaryActionReceipt(path:c.normal,revision:status.model.primaryActionRevision,alternate:false)
        status.model.reload();try await wait("Working Tree reload not ready"){!status.model.busy && status.model.hasStatusSnapshot}
        status.model.activatePrimaryFile(oldStatus);try require(statusActions.count==2,"Working Tree accepted stale row")
        status.close();status.model.activatePrimaryFile(oldStatus);try require(statusActions.count==2,"Closed Working Tree activated")

        let revert=RevertWindowController(repository:c.repository,access:nil,preferences:c.prefs);c.owners.append(revert);revert.showWindow(nil);revert.model.setScope(["."])
        try await wait("Revert not ready"){revert.model.canInteract && revert.model.entries.count>=3}
        var revertActions:[(String,[String],Bool)]=[]
        revert.model.onAction={_,paths in revertActions.append(("edit",paths,ComparisonToolInvocation.capture))};revert.model.onCompare={paths in revertActions.append(("diff",paths,ComparisonToolInvocation.capture))}
        try await select(revert,paths:[c.conflict,c.normal]){revert.model.highlighted==GitPathSet([c.conflict,c.normal])}
        let revertSelection=revert.model.highlighted
        c.index=try Data(contentsOf:c.root.appendingPathComponent(".git/index"))
        try await click(revert,path:c.conflict,shift:true);try await click(revert,path:c.normal)
        let revertDiagnostic="actions=\(String(reflecting:revertActions)),highlighted=\(String(reflecting:revert.model.highlighted)),acceptedHighlight=\(String(reflecting:revertSelection)),revision=\(revert.model.commands.primaryActionRevision),canInteract=\(revert.model.canInteract),busy=\(revert.model.busy),commandsBusy=\(revert.model.commands.busy),pending=\(revert.model.commands.primaryActivationPending),error=\(revert.model.error ?? "none"),boundaries=\(inputBoundaries)"
        try require(revertActions.count==2,"Revert primary action count; "+revertDiagnostic)
        try require(revertActions[0].0=="edit","Revert conflict route; "+revertDiagnostic)
        try require(revertActions[0].1==[c.conflict],"Revert conflict clicked path; "+revertDiagnostic)
        try require(revertActions[0].2,"Revert conflict captured Shift intent; "+revertDiagnostic)
        try require(revertActions[1].0=="diff","Revert ordinary route; "+revertDiagnostic)
        try require(revertActions[1].1==[c.normal],"Revert ordinary clicked path; "+revertDiagnostic)
        try require(revert.model.highlighted==revertSelection,"Revert highlighted selection changed; "+revertDiagnostic)
        try await click(revert,path:c.normal,column:0);try require(revertActions.count==2,"Revert checkbox launched viewer")
        try await checkbox(revert,path:c.normal){revert.model.checked.contains(c.normal)}
        try require(revertActions.count==2,"Native Revert checkbox action launched viewer")
        try await c.preserved()
        revert.close()

        let resolve=ResolveWindowController(repository:c.repository,access:nil,paths:[c.conflict,c.other],preferences:c.prefs);c.owners.append(resolve);resolve.showWindow(nil)
        try await wait("Resolve not ready"){resolve.model.canInteract && resolve.model.entries.count==2}
        var resolveActions:[(String,Bool)]=[];resolve.model.onEdit={path in resolveActions.append((path,ComparisonToolInvocation.capture))}
        try await select(resolve,paths:[c.conflict,c.other]){resolve.model.selection==GitPathSet([c.conflict,c.other])}
        let resolveSelection=resolve.model.selection
        c.index=try Data(contentsOf:c.root.appendingPathComponent(".git/index"))
        try await click(resolve,path:c.other,shift:true)
        try require(resolveActions.count==1 && resolveActions[0].0==c.other && resolveActions[0].1 && resolve.model.selection==resolveSelection,"Resolve multi-selection did not edit only clicked conflict")
        try await click(resolve,path:c.conflict,column:0);try require(resolveActions.count==1,"Resolve checkbox launched editor")
        try await checkbox(resolve,path:c.conflict){resolve.model.checked.contains(c.conflict)}
        try require(resolveActions.count==1,"Native Resolve checkbox action launched editor")
        let oldResolve=StatusListPrimaryActionReceipt(path:c.conflict,revision:resolve.model.primaryActionRevision,alternate:false)
        resolve.close();resolve.model.activatePrimaryFile(oldResolve);try require(resolveActions.count==1,"Closed Resolve activated old row")
        try await wait("Source owners did not drain"){drained()}
        try await c.preserved()
    }
    static func main()async throws {
        NSApplication.shared.setActivationPolicy(.prohibited)
        let order=class_getInstanceMethod(NSWindow.self,#selector(NSWindow.order(_:relativeTo:)))!,quiet=class_getInstanceMethod(NSWindow.self,#selector(NSWindow.quietStatusPrimaryOrder(_:relativeTo:)))!
        let sheet=class_getInstanceMethod(NSWindow.self,#selector(NSWindow.beginSheet(_:completionHandler:)))!,quietSheet=class_getInstanceMethod(NSWindow.self,#selector(NSWindow.quietStatusPrimarySheet(_:completionHandler:)))!
        method_exchangeImplementations(order,quiet);method_exchangeImplementations(sheet,quietSheet)
        defer{method_exchangeImplementations(sheet,quietSheet);method_exchangeImplementations(order,quiet)}
        let c=try Context()
        do {
            let requested=ProcessInfo.processInfo.environment["TURTLEGIT_STATUS_PRIMARY_ONLY",default:""]
            let cohorts=Set(requested.isEmpty ? ["legacy","status","log","add-resolve","sync","replay"]:requested.split(separator:",").map(String.init))
            if cohorts.contains("legacy") {try await c.setup();try await verify(c)}
            try await c.clean()
            if cohorts.contains("status") {try await StatusPrimarySelectionVerification.verify(base:c.root,git:c.git)}
            if cohorts.contains("log") {try await LogWorkingRowAffordanceVerification.verify(base:c.root.appendingPathComponent("log-working-row-family",isDirectory:true),git:c.git)}
            if cohorts.contains("add-resolve") {try await AddResolvePrimaryVerification.verify(base:c.root.appendingPathComponent("add-resolve-family",isDirectory:true),git:c.git)}
            if cohorts.contains("sync") {try await SyncPrimaryActivationVerification.verify(base:c.root.appendingPathComponent("sync-primary-family",isDirectory:true),git:c.git)}
            if cohorts.contains("replay") {
                let forms:[Bool]
                switch ProcessInfo.processInfo.environment["TURTLEGIT_STATUS_PRIMARY_REPLAY_FORM"] {
                case nil:forms=[false,true]
                case "rebase":forms=[false]
                case "cherry-pick":forms=[true]
                default:throw Failure(description:"Unknown selected-activation replay form")
                }
                try await ReplayRecoveryPrimaryVerification.verify(base:c.root.appendingPathComponent("replay-recovery-family",isDirectory:true),git:c.git,cherryForms:forms)
            }
        }catch{
            let failure=error
            do {try await c.clean()}catch{throw Failure(description:"\(failure); owned primary cleanup: \(error)")}
            throw failure
        }
        try require(drained() && c.owners.allSatisfy{$0.window?.isVisible != true && $0.window?.attachedSheet==nil},"Primary activation left owned windows/workers")
        print("PASS: Source status primary activation, SwiftUI row bridge and native Resolve AppKit mouse tracker, multi-selection conflict intent, Shift capture, checkbox native-action roundtrip, group exclusion, stale/sorted/closed ownership and drain")
    }
}
