import AppKit
import TurtleGitCore

@main struct LogChangedFilesVerification {
    struct Failure:Error,CustomStringConvertible {let description:String}
    static func require(_ value:Bool,_ message:String) throws {if !value {throw Failure(description:message)}}
    @MainActor static func wait(line:UInt = #line,_ ready:()->Bool) async throws {for _ in 0..<2000 {if ready(){return};try await Task.sleep(nanoseconds:10_000_000)};throw Failure(description:"Log file pane timeout at line \(line)")}
    @MainActor static func views(_ view:NSView)->[NSView] {[view]+view.subviews.flatMap(views)}
    @MainActor static func main() async {do {try await verify()}catch {fputs("Log files failed: \(error)\n",stderr);exit(1)}}
    @MainActor static func verify() async throws {
        NSApp.setActivationPolicy(.prohibited)
        let root=URL(fileURLWithPath:CommandLine.arguments[1]),git=URL(fileURLWithPath:CommandLine.arguments[2]),repo=GitRepository(root:root,executable:git)
        _ = try await repo.run(["init","-b","main"])
        for (key,value) in [("user.name","Log Files QA"),("user.email","qa@example.invalid"),("commit.gpgsign","false"),("core.hooksPath","/dev/null")] {_ = try await repo.run(["config",key,value])}
        let shared=root.appendingPathComponent("shared.txt");try Data("base\n".utf8).write(to:shared);try await repo.stage(["shared.txt"]);_ = try await repo.commit(message:"base")
        _ = try await repo.run(["switch","-c","feature"])
        try Data("feature\n".utf8).write(to:shared)
        for name in ["file2.txt","file10.txt"] {try Data((name+"\n").utf8).write(to:root.appendingPathComponent(name))}
        try await repo.stage(["."]);_ = try await repo.commit(message:"feature files")
        _ = try await repo.run(["switch","main"]);try Data("main\n".utf8).write(to:shared);try await repo.stage(["shared.txt"]);_ = try await repo.commit(message:"main change")
        _ = try await repo.run(["merge","--no-ff","feature"],successfulExitCodes:0...1)
        try Data("combined\n".utf8).write(to:shared);try await repo.stage(["shared.txt"]);_ = try await repo.commit(message:"merge groups")
        let head=try await repo.run(["rev-parse","HEAD"]).stdout,index=try Data(contentsOf:root.appendingPathComponent(".git/index"))
        let suite="TurtleGit.LogFilePane."+UUID().uuidString,prefs=UserDefaults(suiteName:suite)!,clipboard=NSPasteboard.withUniqueName()
        defer {prefs.removePersistentDomain(forName:suite);clipboard.releaseGlobally()}
        prefs.set(false,forKey:"EnableLogCache");prefs.set(false,forKey:"EnableGravatar");prefs.set(false,forKey:"LogIncludeWorkingTreeChanges");prefs.set(true,forKey:"ShowAppContextMenuIcons")
        let controller=LogWindowController(repository:repo,access:nil,labelDefaults:prefs,savesColumnLayout:false,savesGeometry:false),model=controller.model
        defer {controller.close()};controller.window?.alphaValue=0;controller.window?.setFrameOrigin(.init(x:-24000,y:-24000));controller.showWindow(nil)
        (controller.window as? LogHistoryWindow)?.commandKeyWindow={[weak controller] in controller?.window}
        model.clipboard=clipboard;model.reload();try await wait {!model.busy && !model.entries.isEmpty};model.select([model.entries[0].hash])
        try await wait {model.fileGroups.count == 2 && model.files.count >= 3}
        controller.window?.contentView?.layoutSubtreeIfNeeded()
        try await wait {views(controller.window!.contentView!).compactMap{$0 as? LogChangedFileNativeTable}.contains{$0.numberOfRows==model.fileTableRows.count}}
        let table=views(controller.window!.contentView!).compactMap{$0 as? LogChangedFileNativeTable}.first!
        func nativeProjectionReady()->Bool {
            guard let coordinator=table.dataSource as? LogChangedFileReport.Coordinator,coordinator.model === model,
                NativeListSelection.originalDelegate(of:table) === coordinator,table.window === controller.window,
                table.numberOfRows==model.fileTableRows.count,
                let column=table.tableColumns.firstIndex(where:{$0.identifier.rawValue==StatusListColumn.path.rawValue}) else{return false}
            for (index,row) in model.fileTableRows.enumerated() {
                guard coordinator.tableView(table,isGroupRow:index)==(row.file==nil) else{return false}
                let expected=row.file.map{model.changedFileText($0,column:.path)} ?? row.header ?? ""
                let native=table.view(atColumn:column,row:index,makeIfNecessary:true)
                    ?? (row.file==nil ? coordinator.tableView(table,viewFor:nil,row:index):nil)
                let field=(native as? NSTableCellView)?.textField ?? native as? NSTextField
                // Exact source text remains in the path tooltip, including
                // literal newlines; duplicate paths retain their parent rows.
                guard field?.toolTip?.utf8.elementsEqual(expected.utf8)==true else{return false}
            }
            return table.ownerAvailable() && table.isEnabled
        }
        try await wait {nativeProjectionReady()}
        try require(table.tableColumns.count==5 && table.tableColumns.allSatisfy{StatusListColumn.defaultColumns.map(\.rawValue).contains($0.identifier.rawValue)},"Log file table semantic identity/columns missing")
        func headings()throws->[NSTextField] {
            let rows=model.fileTableRows
            return try rows.indices.filter{rows[$0].header != nil}.map{row in
                guard let view=table.delegate?.tableView?(table,viewFor:nil,row:row),
                      let field=(view as? NSTableCellView)?.textField ?? (view as? NSTextField) else{throw Failure(description:"Native parent header view missing")}
                try require(field.stringValue==rows[row].header && table.delegate?.tableView?(table,shouldSelectRow:row)==false,"Parent caption/selection identity differs")
                return field
            }
        }
        let actualHeaders=try headings();try require(actualHeaders.count==2 && actualHeaders.allSatisfy{abs($0.frame.width+6-table.bounds.width)<1 && $0.frame.width>table.tableColumns.first!.width},"Parent headings still constrained to Path column")
        let headerRow=model.fileTableRows.firstIndex{$0.header != nil}!,headerPoint=table.convert(NSPoint(x:10,y:table.rect(ofRow:headerRow).midY),to:nil)
        let headerEvent=NSEvent.mouseEvent(with:.rightMouseDown,location:headerPoint,modifierFlags:[],timestamp:0,windowNumber:controller.window!.windowNumber,context:nil,eventNumber:1,clickCount:1,pressure:1)!
        try require(table.menu(for:headerEvent)==nil,"Parent heading intercepted a file context menu")
        for (row,value) in model.fileTableRows.enumerated() where value.file != nil {
            table.selectRowIndexes(IndexSet(integer:row),byExtendingSelection:false)
            try await wait {model.selectedFiles==GitPathSet([value.rawID])}
        }
        let menu=table.headerView!.menu!;menu.delegate?.menuNeedsUpdate?(menu)
        try require(menu.items.map(\.title)==["Reset columns","","Extension","Status","Lines added","Lines removed"],"Header menu does not match source five-column mask")
        model.setChangedFileColumn(.removed,visible:false);try await wait {table.tableColumns.first {$0.headerCell.stringValue == "Lines removed"}?.isHidden == true}
        var order=model.changedFileColumns.order;order.removeAll {$0 == .status};order.insert(.status,at:0)
        _ = model.saveChangedFileLayout(order:order,widths:[.path:355]);try await wait {table.tableColumns.first?.headerCell.stringValue == "Status" && abs(table.tableColumns.first {$0.headerCell.stringValue == "Path"}!.width-355)<1}
        let reopened=LogWindowModel(repository:repo,access:nil,labelDefaults:prefs)
        try require(!reopened.changedFileColumns.visible.contains(.removed) && reopened.changedFileColumns.order.first == .status && reopened.changedFileColumns.widths[.path] == 355,"Layout did not persist in supplied private defaults")
        model.setChangedFileSort([LogChangedFileSort(column:.path)]);let rows=model.fileTableRows
        let names=rows.compactMap(\.file).filter {$0.parentIndex == 0}.map(\.path)
        try require(names.firstIndex(of:"file2.txt")! < names.firstIndex(of:"file10.txt")!,"Path sort lost numeric collation")
        let headers=rows.filter {$0.header != nil}.map(\.rawID);model.setChangedFileSort([LogChangedFileSort(column:.path,order:.reverse)])
        try require(model.fileTableRows.filter {$0.header != nil}.map(\.rawID) == headers,"Sort moved files across parent groups")
        let duplicateFiles=model.fileTableRows.compactMap(\.file).filter {$0.path == "shared.txt"}
        try require(duplicateFiles.count == 2 && duplicateFiles[0].id != duplicateFiles[1].id,"Parent-specific file identities collapsed")
        model.fileTableSelection.wrappedValue=Set(model.fileTableRows.map(\.id));try require(model.selectedFiles.count == model.files.count,"Group header was accepted as file selection")
        let ids=duplicateFiles.map(\.id);model.copyChangedFileIDs(ids,column:.path);try require(clipboard.string(forType:.string) == "shared.txt\r\nshared.txt","Duplicate parent rows or copy order lost")
        clipboard.clearContents();clipboard.setString("sentinel",forType:.string);model.copyChangedFileIDs(headers);try require(clipboard.string(forType:.string) == "sentinel","Header-only copy changed clipboard")
        let pathIndex=table.tableColumns.firstIndex {$0.headerCell.stringValue == "Path"}!
        guard let nativeHeader=table.headerView as? LogChangedFileHeader else{throw Failure(description:"Owned native divider handler missing")}
        try require(nativeHeader.fitDivider(atNativeIndex:pathIndex,useDefault:false),"Native divider content fit refused")
        try require(nativeHeader.fitDivider(atNativeIndex:pathIndex,useDefault:true),"Native Shift fit refused");try require(model.changedFileColumns.widths[.path] == nil,"Shift fit did not clear adjusted width")
        // Sort/selection/layout publication precedes the native representable
        // update. Admit one real key only after its exact source projection.
        try await wait {nativeProjectionReady()}
        // Inject native keys at the actual table; group slots must be skipped.
        // The prohibited private receiver cannot become the user's key app.
        // Exercise the actual table's key admission against its exact test owner.
        table.commandKeyWindow = { [weak window=controller.window] in window }
        try require(controller.window!.makeFirstResponder(table) && controller.window!.firstResponder === table,"Changed-file native focus was not admitted")
        model.focusedChangedFile=nil
        let home=NSEvent.keyEvent(with:.keyDown,location:.zero,modifierFlags:[],timestamp:0,windowNumber:controller.window!.windowNumber,context:nil,characters:"\u{f729}",charactersIgnoringModifiers:"\u{f729}",isARepeat:false,keyCode:115)!
        try require(table.ownsKeyboard(home),"Changed-file Home was not admitted by exact native owner")
        table.keyDown(with:home);try require(table.selectedRowIndexes==IndexSet(integer:1) && model.selectedFiles==GitPathSet([model.fileTableRows[1].rawID]) && model.focusedChangedFile==model.fileTableRows[1].rawID,"Home landed on a parent heading: row=\(table.selectedRow),selected=\(table.selectedRowIndexes),focus=\(String(reflecting:model.focusedChangedFile))")
        let end=NSEvent.keyEvent(with:.keyDown,location:.zero,modifierFlags:[],timestamp:0,windowNumber:controller.window!.windowNumber,context:nil,characters:"\u{f72b}",charactersIgnoringModifiers:"\u{f72b}",isARepeat:false,keyCode:119)!
        table.keyDown(with:end);try require(table.selectedRowIndexes==IndexSet(integer:table.numberOfRows-1) && model.focusedChangedFile==model.fileTableRows.last!.rawID,"End did not select/focus final file row")
        func navigationKey(_ code:UInt16,_ text:String,shift:Bool=false)->NSEvent {
            NSEvent.keyEvent(with:.keyDown,location:.zero,modifierFlags:shift ? [.shift]:[],timestamp:0,windowNumber:controller.window!.windowNumber,context:nil,characters:text,charactersIgnoringModifiers:text,isARepeat:false,keyCode:code)!
        }
        let fileIndexes=IndexSet(model.fileTableRows.indices.filter{model.fileTableRows[$0].file != nil})
        table.keyDown(with:navigationKey(115,"\u{f729}",shift:true))
        try require(table.selectedRowIndexes==fileIndexes && model.selectedFiles.count==fileIndexes.count && model.focusedChangedFile==model.fileTableRows[1].rawID,"Shift-Home lost endpoint range or selected a parent heading")
        await Task.yield();try await wait{nativeProjectionReady()}
        table.keyDown(with:navigationKey(119,"\u{f72b}",shift:true))
        try require(table.selectedRowIndexes==IndexSet(integer:table.numberOfRows-1) && model.focusedChangedFile==model.fileTableRows.last!.rawID,"Shift-End did not retain original range anchor across native repaint")
        table.keyDown(with:navigationKey(115,"\u{f729}",shift:true))
        let currentHeaderPoint=table.convert(NSPoint(x:10,y:table.rect(ofRow:headerRow).midY),to:nil)
        let currentHeaderEvent=NSEvent.mouseEvent(with:.rightMouseDown,location:currentHeaderPoint,modifierFlags:[],timestamp:0,windowNumber:controller.window!.windowNumber,context:nil,eventNumber:2,clickCount:1,pressure:1)!
        try require(table.menu(for:currentHeaderEvent)==nil,"Parent heading admitted a pointer menu during endpoint range")
        table.keyDown(with:navigationKey(119,"\u{f72b}",shift:true))
        try require(table.selectedRowIndexes==fileIndexes && model.focusedChangedFile==model.fileTableRows.last!.rawID,"Pointer menu refusal revived the preceding endpoint range anchor")
        table.keyDown(with:home)
        let nextFile=fileIndexes.dropFirst().first!
        table.keyDown(with:navigationKey(125,"\u{f701}"))
        try require(table.selectedRowIndexes==IndexSet(integer:nextFile) && model.focusedChangedFile==model.fileTableRows[nextFile].rawID,"Down did not skip parent headings/select next file")
        table.keyDown(with:end)
        let previousFile=fileIndexes.dropLast().last!
        table.keyDown(with:navigationKey(126,"\u{f700}"))
        try require(table.selectedRowIndexes==IndexSet(integer:previousFile) && model.focusedChangedFile==model.fileTableRows[previousFile].rawID,"Up did not skip parent headings/select previous file")
        let blockedSelection=table.selectedRowIndexes,blockedFocus=model.focusedChangedFile
        model.confirmingQuit=true;table.keyDown(with:home)
        try require(table.selectedRowIndexes==blockedSelection && model.focusedChangedFile==blockedFocus,"Blocked owner admitted endpoint navigation")
        model.confirmingQuit=false
        // Both reset decisions and retired late approval are owned by the model.
        var accepted=0;let before=model.changedFileColumns
        model.resetChangedFileColumns(choose:{false},accepted:{accepted += 1});try await wait {!model.resettingChangedFileColumns};try require(model.changedFileColumns == before && accepted == 0,"No reset changed layout")
        model.resetChangedFileColumns(choose:{true},accepted:{accepted += 1});try await wait {!model.resettingChangedFileColumns};try require(model.changedFileColumns == StatusListColumnSettings() && accepted == 1,"Yes reset did not restore source defaults")
        for appearance in [NSAppearance.Name.aqua,.darkAqua] {controller.window?.appearance=NSAppearance(named:appearance);controller.window?.contentView?.layoutSubtreeIfNeeded();try require(try headings().count==2,"Theme change lost headings")}
        var reply:((Bool)->Void)?;model.resetChangedFileColumns(choose:{await withCheckedContinuation {continuation in reply={continuation.resume(returning:$0)}}},accepted:{accepted += 1})
        try await wait {reply != nil};let saved=model.changedFileColumns;controller.close();reply?(true)
        try await wait {!model.changedFileColumnWorkPending}
        try require(model.changedFileColumns==saved && accepted==1 && table.dataSource==nil && nativeHeader.fitColumn==nil && !table.accessibilityPerformShowMenu(),"Retired reset or queued native presentation published")
        let closedSelection=model.selectedFiles,closedFocus=model.focusedChangedFile
        table.keyDown(with:home)
        try require(model.selectedFiles==closedSelection && model.focusedChangedFile==closedFocus,"Closed native report accepted a queued endpoint key")
        reopened.invalidate()
        let after=try await repo.run(["rev-parse","HEAD"]).stdout,afterIndex=try Data(contentsOf:root.appendingPathComponent(".git/index"));try require(after == head && afterIndex == index,"List-only workflow changed HEAD/index")
        print("Log changed files: full-width parent headers, exact parent IDs, numeric per-group sorting, native column mask/order/visibility/widths/reopen/fit/reset, injected Home/End, copy ordering/column/header refusal, light/dark and retired reset/overlay fencing passed. Private prefs/clipboard; owned Log closed; HEAD/index preserved.")
    }
}
