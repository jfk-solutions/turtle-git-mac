// SPDX-License-Identifier: GPL-2.0-or-later
import AppKit
import ScreenCaptureKit
import TurtleGitCore

@main struct AddRevertIdentitiesVerification {
    struct Failure:Error,CustomStringConvertible {let description:String}
    static func require(_ condition:Bool,_ message:String) throws {if !condition {throw Failure(description:message)}}
    @MainActor static func views(_ root:NSView?)->[NSView] {guard let root else {return []};return [root]+root.subviews.flatMap {views($0)}}
    @MainActor static func wait(_ window:NSWindow?,line:Int = #line,diagnostic:()->String={""},_ ready:()->Bool) async throws {
        var settled = 0
        for _ in 0..<2000 {try await Task.sleep(nanoseconds:10_000_000);window?.contentView?.layoutSubtreeIfNeeded();settled = ready() ? settled+1:0;if settled == 2 {return}}
        throw Failure(description:"Add/Revert identity wait at \(line): "+diagnostic())
    }
    @MainActor static func checkbox(_ table:NSTableView,row:Int,column:Int,path:String,verb:String,window:NSWindow?)->NSButton? {
        guard let window,window.isVisible,window.attachedSheet==nil,table.window === window,!table.isHiddenOrHasHiddenAncestor,table.numberOfRows>row,row>=0,column>=0,column<table.numberOfColumns else{return nil}
        table.scrollRowToVisible(row);table.layoutSubtreeIfNeeded()
        guard let cell=table.view(atColumn:column,row:row,makeIfNecessary:true) else{return nil}
        // reloadData may retire every previous row view. Reacquire the actual
        // native cell, including the two canonically equivalent raw identities.
        return views(cell).compactMap{$0 as? NSButton}.first {
            $0.window === window && !$0.isHiddenOrHasHiddenAncestor && $0.isEnabled && $0.target != nil && $0.action != nil &&
            $0.accessibilityLabel().map{GitReferenceName.equal($0,verb+" "+path)} == true
        }
    }
    @MainActor static func click(_ button:NSButton?,path:String,checked:Bool) throws {
        guard let button,button.state == (checked ? .on:.off) else {throw Failure(description:"Current checkbox not published for \(String(reflecting:path)); expectedChecked=\(checked),actual=\(String(reflecting:button?.state.rawValue))")}
        button.performClick(nil)
    }
    @MainActor static func dispatch(_ item:NSMenuItem)throws {
        guard let action=item.action else {throw Failure(description:"Captured menu action absent: "+item.title)}
        NSApp.sendAction(action,to:item.target,from:item)
    }
    @MainActor static func capture(_ window:NSWindow,prefix:String) async throws {
        guard let folder = ProcessInfo.processInfo.environment["TURTLEGIT_ADD_REVERT_IDENTITY_CAPTURE"] else {return}
        guard #available(macOS 14.4,*) else {throw Failure(description:"Owned capture unavailable")}
        window.alphaValue = 1;window.orderFront(nil);defer {window.alphaValue = 0}
        for (theme,name) in [(NSAppearance.Name.aqua,"light"),(.darkAqua,"dark")] {
            window.appearance = NSAppearance(named:theme);window.contentView?.layoutSubtreeIfNeeded();try await Task.sleep(nanoseconds:250_000_000)
            let content = try await SCShareableContent.currentProcess
            guard let owned = content.windows.first(where:{$0.windowID == CGWindowID(window.windowNumber)}) else {throw Failure(description:"Owned window unavailable")}
            let config = SCStreamConfiguration();config.width = Int(window.frame.width*2);config.height = Int(window.frame.height*2);config.showsCursor = false;config.ignoreShadowsSingleWindow = true;config.includeChildWindows = false
            let pixels = try await SCScreenshotManager.captureImage(contentFilter:SCContentFilter(desktopIndependentWindow:owned),configuration:config)
            guard let data = NSBitmapImageRep(cgImage:pixels).representation(using:.png,properties:[:]) else {throw Failure(description:"Image encoding failed")}
            try data.write(to:URL(fileURLWithPath:folder).appendingPathComponent(prefix+"-"+name+".png"))
        }
    }
    @MainActor static func main() async {
        NSApp.setActivationPolicy(.prohibited)
        do {try await verify();print("PASS Add/Revert identities: exact checked/highlighted paths, native checkbox bulk rules, captured menu epochs/focus, refresh/retirement and unchanged HEAD/index")}
        catch {fputs("Add/Revert identities failed: \(error)\n",stderr);exit(1)}
    }
    @MainActor static func verify() async throws {
        let root = URL(fileURLWithPath:CommandLine.arguments[1]),repo = GitRepository(root:root,executable:URL(fileURLWithPath:CommandLine.arguments[2]))
        _ = try await repo.run(["init","-b","main"])
        for (key,value) in [("user.name","Path Selection QA"),("user.email","qa@example.invalid"),("commit.gpgsign","false"),("core.hooksPath","/dev/null"),("core.precomposeunicode","true")] {_ = try await repo.run(["config",key,value])}
        let a = "café.txt",b = "cafe\u{301}.txt"
        let blob = try await repo.run(["hash-object","-w","--stdin"],input:Data("base\n".utf8)).text.trimmingCharacters(in:.newlines)
        _ = try await repo.run(["update-index","-z","--index-info"],input:Data([a,b].map {"100644 \(blob)\t\($0)\0"}.joined().utf8))
        _ = try await repo.commit(message:"paired index paths")
        try Data("working\n".utf8).write(to:root.appendingPathComponent(a))
        try FileManager.default.createDirectory(at:root.appendingPathComponent(".git/lfs"),withIntermediateDirectories:true)
        let head = try await repo.run(["rev-parse","HEAD"]).stdout,stage = try await repo.run(["ls-files","--stage","-z"]).stdout,workingBytes = try Data(contentsOf:root.appendingPathComponent(a))
        let suite = "TurtleGit.AddRevertIdentity."+UUID().uuidString,prefs = UserDefaults(suiteName:suite)!
        prefs.set(true,forKey:"RememberFileListPosition");defer {prefs.removePersistentDomain(forName:suite)}
        let add = AddWindowController(repository:repo,access:nil,defaults:prefs),model = add.model
        defer {add.close()};add.window!.alphaValue = 0;add.window!.orderFront(nil);model.setScope([a,b]);model.reload()
        try await wait(add.window) {!model.busy && model.entries.count == 2}
        guard let table = views(add.window?.contentView).compactMap({$0 as? NSTableView}).first,let coordinator = NativeListSelection.originalDelegate(of:table) as? AddFileTable.Coordinator,coordinator.model === model,coordinator.table === table else {throw Failure(description:"Native Add list unavailable")}
        try await wait(add.window) {table.numberOfRows == 2}
        func addIndex(_ path:String)throws->Int {guard let index=coordinator.rows.firstIndex(where:{GitReferenceName.equal($0.path,path)}) else {throw Failure(description:"Add raw path absent: \(String(reflecting:path)); rows=\(coordinator.rows.map{String(reflecting:$0.path)})")};return index}
        func addButton(_ path:String)->NSButton? {guard let index=try? addIndex(path) else{return nil};return checkbox(table,row:index,column:table.column(withIdentifier:.init("check")),path:path,verb:"Add",window:add.window)}
        model.checked = [];model.highlighted = []
        CommitFileInteraction.replaceSelection(in:table,with:IndexSet(integer:try addIndex(a)))
        try await wait(add.window) {model.highlighted.count == 1 && model.highlighted.contains(a) && (try? addIndex(a)).map{table.selectedRowIndexes == IndexSet(integer:$0)} == true && addButton(b)?.state == .off}
        try click(addButton(b),path:b,checked:model.checked.contains(b))
        try await wait(add.window) {model.checked.count == 1 && model.checked.contains(b) && !model.checked.contains(a)}
        try require(model.highlighted.contains(a),"Add checkbox moved highlighted alias")
        CommitFileInteraction.replaceSelection(in:table,with:IndexSet([try addIndex(a),try addIndex(b)]))
        try await wait(add.window,diagnostic:{"highlighted=\(model.highlighted),native=\(table.selectedRowIndexes),rows=\(coordinator.rows.map{String(reflecting:$0.path)}),mountedChecks=\(views(table).compactMap{$0 as? NSButton}.map{String(reflecting:$0.accessibilityLabel())})"}) {model.highlighted.count == 2 && table.selectedRowIndexes==IndexSet([a,b].compactMap{try? addIndex($0)}) && addButton(a)?.state == .off && addButton(b)?.state == .on}
        try click(addButton(a),path:a,checked:model.checked.contains(a));try await wait(add.window) {model.checked.count == 2 && addButton(b)?.state == .on}
        try click(addButton(b),path:b,checked:model.checked.contains(b));try await wait(add.window) {model.checked.isEmpty}
        CommitFileInteraction.replaceSelection(in:table,with:IndexSet(integer:try addIndex(b)))
        try await wait(add.window) {model.highlighted.count == 1 && model.highlighted.contains(b)}
        var logs:[String] = [];model.onLog = {logs.append($0)}
        guard let menu = table.menu else {throw Failure(description:"Native Add context menu unavailable")}
        coordinator.prepareContext(row:try addIndex(b),column:table.column(withIdentifier:.init("path")));coordinator.menuNeedsUpdate(menu)
        guard let logItem = menu.items.first(where:{$0.title == "Show log"}) else {throw Failure(description:"Published Add history item absent; menu=\(menu.items.map(\.title))")}
        try require(!logItem.isHidden && logItem.isEnabled,"Add history menu missing")
        try dispatch(logItem)
        try require(logs.count == 1 && GitReferenceName.equal(logs[0],b),"Add menu normalized target")
        try dispatch(logItem);try require(logs.count == 1,"Add menu dispatched twice")
        coordinator.menuNeedsUpdate(menu)
        model.highlighted = [a];model.selectionMark = a
        try dispatch(logItem)
        model.highlighted = [b];model.selectionMark = b
        try dispatch(logItem)
        try require(logs.count == 1,"Selection-away/return revived captured Add menu")
        // Exercise an actual enum-payload menu command through the captured native dispatcher.
        var lockTargets:[String] = []
        model.onLFSOperation = {paths,locked in if locked {lockTargets = paths};return false}
        coordinator.prepareContext(row:try addIndex(b),column:table.column(withIdentifier:.init("path")));coordinator.menuNeedsUpdate(menu)
        guard let lock = menu.items.first(where:{$0.representedObject as? LFSLockMenuAction == .lock}) else {throw Failure(description:"Captured LFS menu missing")}
        try require(lock.isEnabled && !lock.isHidden,"Captured LFS menu disabled")
        try dispatch(lock)
        try require(lockTargets.count == 1 && GitReferenceName.equal(lockTargets[0],b),"Captured menu lost enum payload or exact target")
        model.checked = [b];model.reload()
        try await wait(add.window) {!model.busy && model.checked.count == 1 && model.checked.contains(b) && model.highlighted.contains(b) && (try? addIndex(b)).map{table.selectedRowIndexes == IndexSet(integer:$0)} == true}
        try await capture(add.window!,prefix:"add-path-selection")
        coordinator.prepareContext(row:try addIndex(b),column:table.column(withIdentifier:.init("path")));coordinator.menuNeedsUpdate(menu)
        add.close();try dispatch(logItem)
        try require(logs.count == 1,"Retired Add dispatched a captured menu")
        let revert = RevertWindowController(repository:repo,access:nil,preferences:prefs),plan = revert.model
        defer {revert.close()};revert.window!.alphaValue = 0;revert.window!.orderFront(nil);plan.setScope(["."])
        try await wait(revert.window) {!plan.busy && !plan.fileListRefresh.hasPendingPosition && plan.entries.count == 2}
        guard let revertTable = views(revert.window?.contentView).compactMap({$0 as? NSTableView}).first else {throw Failure(description:"Revert native table unavailable")}
        func revertIndex(_ path:String)throws->Int {guard let index=plan.rows.firstIndex(where:{GitReferenceName.equal($0.path,path)}) else {throw Failure(description:"Revert raw path absent: \(String(reflecting:path)); rows=\(plan.rows.map{String(reflecting:$0.path)})")};return index}
        func revertButton(_ path:String)->NSButton? {guard let index=try? revertIndex(path) else{return nil};return checkbox(revertTable,row:index,column:0,path:path,verb:"Revert",window:revert.window)}
        try await wait(revert.window) {revertTable.numberOfRows == 2 && revertButton(b)?.isEnabled == true}
        plan.checked = [];plan.highlighted = []
        CommitFileInteraction.replaceSelection(in:revertTable,with:IndexSet(integer:try revertIndex(a)))
        try await wait(revert.window) {plan.highlighted.count == 1 && plan.highlighted.contains(a) && (try? revertIndex(a)).map{revertTable.selectedRowIndexes == IndexSet(integer:$0)} == true && revertButton(b)?.state == .off}
        try click(revertButton(b),path:b,checked:plan.checked.contains(b))
        try await wait(revert.window) {plan.checked.count == 1 && plan.checked.contains(b) && !plan.checked.contains(a)}
        try require(plan.highlighted.contains(a),"Revert checkbox moved highlighted alias")
        CommitFileInteraction.replaceSelection(in:revertTable,with:IndexSet([try revertIndex(a),try revertIndex(b)]))
        try await wait(revert.window) {plan.highlighted.count == 2 && revertTable.selectedRowIndexes==IndexSet([a,b].compactMap{try? revertIndex($0)}) && revertButton(a)?.state == .off && revertButton(b)?.state == .on}
        try click(revertButton(a),path:a,checked:plan.checked.contains(a));try await wait(revert.window) {plan.checked.count == 2 && revertButton(b)?.state == .on}
        try click(revertButton(b),path:b,checked:plan.checked.contains(b));try await wait(revert.window) {plan.checked.isEmpty}
        guard let probe = views(revert.window?.contentView).compactMap({$0 as? CommitFileInteraction.Probe}).first else {throw Failure(description:"Revert focus adapter missing")}
        probe.focusedPath?.wrappedValue = b
        let focusMenu = plan.commands.fileMenu(plan.highlighted,mark:b)
        probe.focusedPath?.wrappedValue = a
        var dispatched = false;plan.commands.withFileMenu(focusMenu) {dispatched = true}
        try require(!dispatched,"Canonical-only Revert focus change retained menu")
        CommitFileInteraction.replaceSelection(in:revertTable,with:IndexSet(integer:try revertIndex(b)))
        try await wait(revert.window) {plan.highlighted.count == 1 && plan.highlighted.contains(b)}
        let captured = plan.commands.fileMenu(plan.highlighted,mark:b)
        plan.commands.withFileMenu(captured) {dispatched = true};try require(dispatched,"Live Revert menu refused exact selection");dispatched = false
        plan.highlighted = [a];plan.commands.withFileMenu(captured) {dispatched = true};try require(!dispatched,"Revert canonical replacement retained menu")
        try await wait(revert.window) {(try? revertIndex(a)).map{revertTable.selectedRowIndexes == IndexSet(integer:$0)} == true}
        CommitFileInteraction.replaceSelection(in:revertTable,with:IndexSet(integer:try revertIndex(b)))
        try await wait(revert.window) {plan.highlighted.count == 1 && plan.highlighted.contains(b)}
        plan.checked = [b];plan.reload()
        try await wait(revert.window) {!plan.busy && !plan.fileListRefresh.hasPendingPosition && plan.checked.count == 1 && plan.checked.contains(b) && plan.highlighted.count == 1 && plan.highlighted.contains(b) && (try? revertIndex(b)).map{revertTable.selectedRowIndexes == IndexSet(integer:$0)} == true && revertButton(b)?.state == .on}
        try await capture(revert.window!,prefix:"revert-path-selection")
        guard let lateButton = revertButton(b) else {throw Failure(description:"Current Revert checkbox unavailable before retirement")}
        let late = plan.commands.fileMenu(plan.highlighted,mark:b),checked = plan.checked
        revert.close();plan.commands.withFileMenu(late) {dispatched = true};lateButton.performClick(nil)
        try require(!dispatched && plan.checked == checked,"Retired Revert callback changed captured selection")
        let finalHead = try await repo.run(["rev-parse","HEAD"]).stdout,finalStage = try await repo.run(["ls-files","--stage","-z"]).stdout
        try require(head == finalHead && stage == finalStage && Data(contentsOf:root.appendingPathComponent(a)) == workingBytes,"Native selection changed Git or working bytes")
    }
}
