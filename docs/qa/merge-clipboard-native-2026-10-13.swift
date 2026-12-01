import AppKit
import TurtleGitCore

@main struct MergeClipboardVerification {
    struct Failure: Error, CustomStringConvertible { let description: String }
    static func require(_ value: Bool, _ message: @autoclosure () -> String) throws { if !value { throw Failure(description: message()) } }
    @MainActor static func wait(_ ready: () -> Bool) async throws {
        for _ in 0..<1000 { if ready() { return }; try await Task.sleep(nanoseconds: 10_000_000) }
        throw Failure(description: "Clipboard native UI did not settle")
    }
    @MainActor static func descendants(_ view: NSView) -> [NSView] { [view] + view.subviews.flatMap(descendants) }
    @MainActor static func invoke(_ item: NSMenuItem) throws {
        guard item.isEnabled, let action = item.action else { throw Failure(description: "Disabled/missing " + item.title) }
        try require(NSApp.sendAction(action, to: item.target, from: item), "Action did not dispatch: " + item.title + " target=" + String(describing: item.target))
    }
    @MainActor static func main() async { do { try await verify() } catch { fputs("Merge clipboard failed: \(error)\n", stderr); exit(1) } }
    @MainActor static func verify() async throws {
        NSApplication.shared.setActivationPolicy(.prohibited)
        let root = URL(fileURLWithPath: CommandLine.arguments[1]), repo = GitRepository(root: root, executable: URL(fileURLWithPath: CommandLine.arguments[2]))
        let suite = "TurtleGit.MergeClipboard.QA." + UUID().uuidString, prefs = UserDefaults(suiteName: suite)!
        defer { prefs.removePersistentDomain(forName: suite) }
        prefs.set(true, forKey: "TurtleGitMerge.UseUTF8")
        prefs.set(false, forKey: "TurtleGitMerge.OnePane")
        let board = NSPasteboard(name: .init(suite)); defer { board.releaseGlobally() }
        _ = try await repo.run(["init", "-b", "main"])
        for (key, value) in [("user.name", "Clipboard QA"), ("user.email", "clipboard@example.invalid"), ("core.hooksPath", "/dev/null"), ("commit.gpgsign", "false")] { _ = try await repo.run(["config", key, value]) }
        let file = root.appendingPathComponent("conflict.txt")
        try Data("head\nold\ntail\n".utf8).write(to: file); try await repo.stage(["conflict.txt"]); _ = try await repo.commit(message: "Base")
        _ = try await repo.run(["switch", "-c", "side"])
        try Data("head\ntheirs 雪\ntail\n".utf8).write(to: file); try await repo.stage(["conflict.txt"]); _ = try await repo.commit(message: "Theirs")
        _ = try await repo.run(["switch", "main"])
        try Data("head\nmine 🦎\ntail\n".utf8).write(to: file); try await repo.stage(["conflict.txt"]); _ = try await repo.commit(message: "Mine")
        _ = try await repo.run(["merge", "--no-ff", "side"], successfulExitCodes: 0...1)
        let head = try await repo.run(["rev-parse", "HEAD"]).stdout, index = try Data(contentsOf: root.appendingPathComponent(".git/index")), bytes = try Data(contentsOf: file)
        let owner = TextConflictWindowController(repository: repo, access: nil, path: "conflict.txt", preferences: prefs)
        defer { owner.close() }
        owner.window!.contentView!.layoutSubtreeIfNeeded()
        do { try await wait {
            owner.window!.contentView!.layoutSubtreeIfNeeded()
            return owner.model.document != nil && !owner.model.busy && descendants(owner.window!.contentView!).compactMap { $0 as? NSTextView }.filter { $0 is MergeContextMenuProviding }.count == 3
        } } catch {
            throw Failure(description: "Three-pane load: busy=\(owner.model.busy), document=\(owner.model.document != nil), error=\(owner.model.error ?? "none"), views=\(descendants(owner.window!.contentView!).compactMap { $0 as? NSTextView }.count)")
        }
        print("Three-pane loaded:", owner.model.busy, owner.model.error ?? "no error")
        let views = descendants(owner.window!.contentView!).compactMap { $0 as? NSTextView }.filter { $0 is MergeContextMenuProviding }
        try require(views.count == 3, "Three merge panes missing")
        for view in views where !view.isEditable {
            let protocolView = view as! MergeContextMenuProviding
            let needle = view.string.contains("mine 🦎") ? "mine 🦎" : "theirs 雪"
            let location = (view.string as NSString).range(of: needle).location
            try require(location != NSNotFound, "Source needle missing")
            view.setSelectedRange(NSRange(location: location, length: 0))
            (view as! MergeBlockSelecting).selectContextBlock(at:location)
            try require(owner.window!.firstResponder === view,"Source context retained another pane's focus")
            let menu = protocolView.mergeContextMenu(defaults: prefs, pasteboard: board)
            let copy = menu.items.first { $0.title == "Copy" }!
            try invoke(copy)
            try require(board.string(forType: .string)?.contains(needle) == true, "Block-only source Copy omitted changed text")
            try require(!menu.items.contains { $0.title == "Cut" || $0.title == "Paste" }, "Read-only source offers mutation")
            view.setSelectedRange(NSRange(location: location, length: (needle as NSString).length))
            try invoke(protocolView.mergeContextMenu(defaults: prefs, pasteboard: board).items.first { $0.title == "Copy" }!)
            try require(board.string(forType: .string) == needle, "Selected source Copy differs")
        }
        func resultReadiness()->String {
            let current=descendants(owner.window!.contentView!).compactMap{$0 as? NSTextView}.filter{$0 is MergeContextMenuProviding}
            return "nativeReady=\(owner.model.nativeEditorReady) mutations=\(owner.model.sourceMutationsAllowed) busy=\(owner.model.busy) preparing=\(owner.model.preparing) quit=\(owner.model.confirmingQuit) sheet=\(owner.window?.attachedSheet != nil) views="+current.prefix(6).map {
                "window=\($0.window === owner.window),hidden=\($0.isHiddenOrHasHiddenAncestor),documentView=\($0.enclosingScrollView?.documentView === $0),editable=\($0.isEditable),rowsReady=\(($0 as? MergeContextMenuProviding)?.mergeSourceRowsReady == true),history=\(($0 as? MergeResultHistoryProviding)?.historyAllowed == true),selection=\(NSStringFromRange($0.selectedRange())),utf16=\($0.string.utf16.count)"
            }.joined(separator:"; ")
        }
        func currentResult()->NSTextView? {
            guard owner.model.nativeEditorReady,owner.model.sourceMutationsAllowed else{return nil}
            return descendants(owner.window!.contentView!).compactMap{$0 as? NSTextView}.first {
                $0.window === owner.window && !$0.isHiddenOrHasHiddenAncestor && $0.enclosingScrollView?.documentView === $0 &&
                    ($0 as? MergeContextMenuProviding)?.mergeSourceRowsReady == true && ($0 as? MergeResultHistoryProviding)?.historyAllowed == true
            }
        }
        do {try await wait {owner.window?.contentView?.layoutSubtreeIfNeeded();return currentResult() != nil}}
        catch {throw Failure(description:"Current result editor was not ready for Cut: \(resultReadiness()); \(error)")}
        // An unresolved result need not contain either source's conflict text.
        // Use the real conflict choice before testing selection-based editing.
        let unresolved=owner.model.result
        try require(!owner.model.blocks.isEmpty,"Private merge omitted the conflict to prepare for Cut")
        owner.model.continueResolving()
        try await wait {owner.model.canChooseConflict}
        owner.model.choose(.mine)
        do {try await wait {owner.window?.contentView?.layoutSubtreeIfNeeded();return currentResult()?.string.contains("mine 🦎") == true}}
        catch {throw Failure(description:"Mine conflict choice did not prepare current result for Cut: \(resultReadiness()); \(error)")}
        try require(owner.model.result != unresolved && Data(owner.model.result.utf8)==Data("head\nmine 🦎\ntail\n".utf8),"Mine conflict choice did not retain exact private source text")
        guard let merged=currentResult(),let mergedProtocol=merged as? MergeContextMenuProviding else {throw Failure(description:"Current result editor disappeared before Cut: \(resultReadiness())")}
        let original = owner.model.result
        let range = (merged.string as NSString).range(of: "mine 🦎")
        try require(range.location != NSNotFound,"Current result omitted Unicode Cut text: \(resultReadiness())")
        merged.setSelectedRange(range)
        try require(merged.selectedRange()==range,"Current result changed requested Unicode Cut selection: requested=\(NSStringFromRange(range)); \(resultReadiness())")
        guard let cut = mergedProtocol.mergeContextMenu(defaults: prefs, pasteboard: board).items.first(where: { $0.title == "Cut" }) else {throw Failure(description:"Current result Cut missing: \(resultReadiness())")}
        try require(cut.isEnabled,"Current result Cut disabled: \(resultReadiness())")
        try invoke(cut); try await wait { owner.model.result != original }
        try require(board.string(forType: .string) == "mine 🦎", "Cut used a different pasteboard")
        merged.undoManager!.undo(); try await wait { owner.model.result == original }
        merged.setSelectedRange(NSRange(location: 0, length: 0)); board.clearContents(); board.setString("insert\r\n", forType: .string)
        let paste = mergedProtocol.mergeContextMenu(defaults: prefs, pasteboard: board).items.first { $0.title == "Paste" }!
        owner.model.busy = true
        NSApp.sendAction(paste.action!, to: paste.target, from: paste)
        try require(owner.model.result == original, "Stale Paste mutated busy editor")
        owner.model.busy = false
        try await wait { merged.isEditable }
        try invoke(paste); try await wait { owner.model.result.hasPrefix("insert\n") }
        merged.undoManager!.undo(); try await wait { owner.model.result == original }
        owner.close(); board.clearContents(); board.setString("sentinel", forType: .string)
        NSApp.sendAction(cut.action!, to: cut.target, from: cut)
        try require(board.string(forType: .string) == "sentinel", "Retired Cut changed private clipboard")
        // Two-pane comparison copies normalized visible text, including removed
        // rows in a combined view, and Cut with only a block does not delete it.
        let a = root.appendingPathComponent("left.txt"), b = root.appendingPathComponent("right.txt")
        try Data("head\r\nold 🦎\r\ntail\r\n".utf8).write(to: a)
        try Data("head\r\nnew 雪\r\ntail\r\n".utf8).write(to: b)
        let comparison = FileComparisonWindowController(comparison: try WorkingFileComparison(base: a, destination: b), permissions: [], preferences: prefs)
        defer { comparison.close() }
        let comparisonWindow = comparison.window!
        let comparisonContent = comparisonWindow.contentView!
        func installedComparisonPanes() -> [MergePaneInputTextView] {
            comparisonContent.layoutSubtreeIfNeeded()
            return descendants(comparisonContent).compactMap { $0 as? MergePaneInputTextView }.filter {
                $0 is ComparisonContextMenuProviding && $0.window === comparisonWindow &&
                    !$0.isHiddenOrHasHiddenAncestor && $0.enclosingScrollView?.documentView === $0
            }
        }
        func comparisonPane(for needle: String, onePane: Bool) async throws -> MergePaneInputTextView {
            var current: MergePaneInputTextView?
            do {
                try await wait {
                    let panes = installedComparisonPanes()
                    guard comparison.model.onePaneActive == onePane, comparison.model.alignment != nil,
                          panes.count == (onePane ? 1 : 2) else { return false }
                    current = panes.first { $0.paneInputAllowed && $0.string.contains(needle) }
                    return current != nil
                }
            } catch {
                throw Failure(description: "Comparison input unavailable for \(needle): onePane=\(comparison.model.onePaneActive), busy=\(comparison.model.busy), filtering=\(comparison.model.filtering), panes=\(installedComparisonPanes().count), error=\(comparison.model.error ?? "none")")
            }
            guard let current else { throw Failure(description: "Comparison input disappeared for \(needle)") }
            return current
        }
        func blockCopyMenu(in pane: MergePaneInputTextView, for needle: String) throws -> NSMenu {
            let range = (pane.string as NSString).range(of: needle)
            let selector = pane as! MergeBlockSelecting
            pane.setSelectedRange(NSRange(location: range.location, length: 0))
            selector.selectContextBlock(at: range.location)
            try require(comparisonWindow.firstResponder === pane, "Comparison context retained another pane's focus for \(needle)")
            try require(pane.selectedRange().length == 0 &&
                        selector.mergeSelectedBlockRange.map { NSIntersectionRange($0, range) == range } == true,
                        "Comparison did not install a block-only selection for \(needle)")
            let menu = (pane as! ComparisonContextMenuProviding).comparisonContextMenu(defaults: prefs, pasteboard: board)
            guard let copy = menu.items.first(where: { $0.title == "Copy" }) else {
                throw Failure(description: "Comparison contextual Copy missing for \(needle)")
            }
            try require(copy.isEnabled, "Comparison contextual Copy disabled for \(needle)")
            try invoke(copy)
            return menu
        }
        for needle in ["old 🦎", "new 雪"] {
            let pane = try await comparisonPane(for: needle, onePane: false)
            let text = pane.string
            let menu = try blockCopyMenu(in: pane, for: needle)
            try require(board.string(forType: .string)?.contains(needle) == true && board.string(forType: .string)?.contains("\r") == false, "Two-pane block Copy lost text/endings")
            if let item = menu.items.first(where: { $0.title == "Cut" }), item.isEnabled {
                try invoke(item); try require(pane.string == text, "Block-only Cut deleted comparison text")
            }
        }
        try await wait { !comparison.model.busy && !comparison.model.filtering && !comparison.model.confirmingQuit }
        comparison.model.switchPaneMode(true)
        let combined = try await comparisonPane(for: "old 🦎", onePane: true)
        _ = try blockCopyMenu(in: combined, for: "old 🦎")
        let copied = board.string(forType: .string) ?? ""
        try require(copied.contains("old 🦎") && !copied.contains("new 雪") && !copied.hasSuffix("\n"), "One-pane context block crossed Removed/Added states or included a synthetic final break")
        let after = try await repo.run(["rev-parse", "HEAD"]).stdout
        try require(after == head && (try Data(contentsOf: root.appendingPathComponent(".git/index"))) == index && (try Data(contentsOf: file)) == bytes, "Clipboard operations changed repository state")
        print("Merge clipboard: source/block/text Copy, normalized endings, private-board Cut/Paste, Undo, busy and retired refusal, two-pane block-only Cut and exact repository preservation passed. Owned windows closed.")
    }
}
