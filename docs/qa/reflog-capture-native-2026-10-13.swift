import AppKit
import TurtleGitCore

@main struct RefLogCapture {
    struct Failure:Error,CustomStringConvertible { let description:String }
    @MainActor static func wait(_ ready:()->Bool) async throws { for _ in 0..<1000 { if ready() { return }; try await Task.sleep(nanoseconds:10_000_000) }; throw Failure(description:"RefLog capture did not settle") }
    @MainActor static func table(_ view:NSView)->ReferenceLogTableView? { (view as? ReferenceLogTableView) ?? view.subviews.compactMap(table).first }
    @MainActor static func capture(_ window:NSWindow,to path:URL) async throws {
        guard let view = window.contentView else { throw Failure(description: "Own content view missing") }
        view.layoutSubtreeIfNeeded(); window.displayIfNeeded()
        try await Task.sleep(nanoseconds:250_000_000)
        guard let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { throw Failure(description: "Native view bitmap unavailable") }
        view.cacheDisplay(in: view.bounds, to: bitmap)
        guard let png = bitmap.representation(using:.png,properties:[:]) else { throw Failure(description:"PNG content render failed") }
        try png.write(to:path,options:.atomic)
    }

    @MainActor static func main() async { do { try await run() } catch { fputs("RefLog capture failed: \(error)\n",stderr); exit(1) } }
    @MainActor static func run() async throws {
        NSApplication.shared.setActivationPolicy(.regular)
        let root=URL(fileURLWithPath:CommandLine.arguments[1]),repo=GitRepository(root:root,executable:URL(fileURLWithPath:CommandLine.arguments[2]))
        let output=URL(fileURLWithPath:FileManager.default.currentDirectoryPath).appendingPathComponent("build/qa/reflog-captures-2026-10-13")
        try FileManager.default.createDirectory(at:output,withIntermediateDirectories:true)
        let suite="TurtleGit.RefLogCapture."+UUID().uuidString,prefs=UserDefaults(suiteName:suite)!
        defer { prefs.removePersistentDomain(forName:suite) }
        prefs.set(false,forKey:"UseSystemLocaleForDates");prefs.set(false,forKey:"RelativeTimes");prefs.set("Menlo",forKey:"LogFontName");prefs.set(12,forKey:"LogFontSize")
        _ = try await repo.run(["init","-b","main"])
        for (key,value) in [("user.name","TurtleGit documentation"),("user.email","docs@example.invalid"),("commit.gpgsign","false"),("core.hooksPath","/dev/null")] { _ = try await repo.run(["config",key,value]) }
        let file=root.appendingPathComponent("README.txt")
        for (index,message) in ["Create TurtleGit demo repository","Add native Finder integration","Port RefLog actions and saved columns","Share the note editor and patch workflow"].enumerated() {
            try Data((message+"\n").utf8).write(to:file);try await repo.stage(["README.txt"])
            _ = try await repo.run(["commit","-m",message],environmentOverrides:["GIT_AUTHOR_DATE":"2026-10-12T\(String(format:"%02d",9+index)):15:00+0200","GIT_COMMITTER_DATE":"2026-10-12T\(String(format:"%02d",9+index)):15:00+0200"])
        }
        let owner=ReferenceLogWindowController(repository:repo,access:nil,reference:"HEAD",preferences:prefs);defer { owner.close() }
        owner.model.onLog={_ in};owner.model.onBrowseRepository={_ in};owner.model.onCreateReference={_,_ in};owner.model.onExport={_ in};owner.model.onCompare={_,_ in};owner.model.onCheckout={_ in};owner.model.onReset={_ in};owner.model.onFormatPatch={_ in};owner.model.onMergeRevision={_ in};owner.model.onRebaseRevision={_ in};owner.model.onCherryPick={_ in};owner.model.onRevertRevisions={_,_ in}
        owner.window!.title="TurtleGit Demo – RefLog – TurtleGit for Mac";owner.showWindow(nil);owner.window!.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps:true);owner.model.reload()
        try await wait { owner.window!.contentView!.layoutSubtreeIfNeeded(); return !owner.model.busy && table(owner.window!.contentView!)?.numberOfRows==4 }
        let native=table(owner.window!.contentView!)!;native.selectRowIndexes(IndexSet(integer:1),byExtendingSelection:false)
        for (name,appearance) in [("light",NSAppearance.Name.aqua),("dark",.darkAqua)] {
            owner.window!.appearance=NSAppearance(named:appearance)
            try await capture(owner.window!,to:output.appendingPathComponent("reflog-native-"+name+".png"))
            owner.model.performOperation(.editNotes,ids:owner.model.selection);try await wait { owner.noteEditor != nil }
            let editor=owner.noteEditor!;editor.window!.appearance=NSAppearance(named:appearance)
            editor.editor.string="RefLog opens the shared native note editor.\n\nNotes stay attached to this revision when another row is selected.";editor.textDidChange(Notification(name:NSText.didChangeNotification))
            try await capture(editor.window!,to:output.appendingPathComponent("reflog-notes-"+name+".png"))
            editor.cancel();try await wait { owner.noteEditor==nil && owner.window!.attachedSheet==nil }
        }
        print("Rendered four current-process RefLog/native note content views to",output.path,". Private preferences/repository; note drafts cancelled; owned window closed.")
    }
}
