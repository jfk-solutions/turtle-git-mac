import AppKit
import SwiftUI
import Combine
import TurtleGitCore
@testable import TurtleGitMac

@MainActor func settle(_ model: RebaseWindowModel, file: StaticString = #fileID, line: UInt = #line) async throws {
    let clock = ContinuousClock()
    let deadline = clock.now + .seconds(30)
    while model.busy && clock.now < deadline { try await Task.sleep(nanoseconds: 10_000_000) }
    guard !model.busy else {
        let progress = "\(model.logicalProgressCompleted)/\(model.logicalProgressTotal)"
        let message = "Native replay timed out at \(file):\(line) (tab \(model.tab), progress \(progress), confirmation \(model.confirmation != nil), conflict recovery \(model.fileRecovery))."
        FileHandle.standardError.write(Data((message + "\n").utf8))
        throw NSError(domain: "TurtleGit.Native.Replay", code: 1, userInfo: [NSLocalizedDescriptionKey: message])
    }
    precondition(model.error == nil, model.error ?? "")
}
@MainActor func findTable(_ view: NSView) -> NSTableView? {
    if let table = view as? NSTableView { return table }
    return view.subviews.compactMap { findTable($0) }.first
}
@MainActor func findRebaseProbe(_ view: NSView) -> RebaseListInteraction.Probe? {
    if let probe = view as? RebaseListInteraction.Probe { return probe }
    return view.subviews.compactMap { findRebaseProbe($0) }.first
}
@MainActor func settleCommit(_ model: CommitWindowModel) async throws {
    let deadline = Date().addingTimeInterval(30)
    while model.busy && Date() < deadline { try await Task.sleep(nanoseconds: 10_000_000) }
    precondition(!model.busy && model.error == nil, model.error ?? "Commit timed out")
}
@MainActor func verifyNativeSplit(_ repo: GitRepository, editor: URL?) async throws {
    _ = try await repo.run(["checkout", "-b", "native-split-source"])
    for name in ["native-split-left.txt", "native-split-right.txt"] { try Data(name.utf8).write(to: repo.root.appendingPathComponent(name)) }
    try await repo.stage(["native-split-left.txt", "native-split-right.txt"]); _ = try await repo.commit(message: "Native split source")
    let source = try await repo.rebaseCommit("HEAD")
    try Data("future\n".utf8).write(to: repo.root.appendingPathComponent("native-split-future.txt")); try await repo.stage(["native-split-future.txt"]); _ = try await repo.commit(message: "Native split future")
    let future = try await repo.rebaseCommit("HEAD"); _ = try await repo.run(["checkout", "target"])
    let parent = RebaseWindowModel(repository: repo, access: nil); parent.editorExecutable = editor
    parent.load(cherryPick: [future.hash, source.hash]); try await settle(parent)
    parent.setAction(.edit, ids: [source.hash]); parent.request("start"); try await settle(parent)
    precondition(parent.state?.stoppedAction == .edit && parent.canSplit && parent.tab == 1)
    let editHost = NSHostingView(rootView: RebaseDialog(model: parent)); editHost.frame = NSRect(x: 0, y: 0, width: 1040, height: 720); editHost.layoutSubtreeIfNeeded()
    precondition(editHost.fittingSize.width > 0)
    var children: [CommitWindowModel] = []
    func install(_ owner: RebaseWindowModel) {
        owner.chooseAnotherSplit = { false }
        owner.showSplitSelection = { [weak owner] split, text in
            guard let owner else { return }
            let child = CommitWindowModel(repository: repo, access: nil); children.append(child)
            var committed = false
            child.onCommitted = { _ in committed = true }
            child.close = { [weak owner] in owner?.splitSelectionClosed(committed: committed) }
            child.confirmCancel = { choose in choose(true) }
            child.loadReplaySplit(split, message: text)
        }
    }
    install(parent); parent.splitCommit = true; parent.request("continue"); try await settle(parent)
    precondition(parent.selectingSplit && !parent.canSplit && children.count == 1)
    let first = children[0]; try await settleCommit(first)
    precondition(first.replaySplit?.parts == 0 && first.amend && first.amendToParent && first.showWholeProject)
    precondition(Set(first.entries.map(\.path)).isSuperset(of: ["native-split-left.txt", "native-split-right.txt"]))
    let firstHost = NSHostingView(rootView: CommitDialog(model: first)); firstHost.frame = NSRect(x: 0, y: 0, width: 1000, height: 760); firstHost.layoutSubtreeIfNeeded(); precondition(firstHost.fittingSize.width > 0)
    first.stagingEnabled = false; first.checked = ["native-split-left.txt"]; first.message = "Native split left"
    precondition(first.canCommit); first.commit(.push); precondition(!first.busy) // Post actions blocked in this mode.
    first.commit(); try await settleCommit(first); try await settle(parent)
    precondition(children.count == 2 && parent.selectingSplit && parent.state?.split?.parts == 1)
    let second = children[1]; try await settleCommit(second); precondition(!second.amend && second.replaySplit?.parts == 1)
    second.cancel()
    let deadline = Date().addingTimeInterval(30)
    while parent.selectingSplit && Date() < deadline { try await Task.sleep(nanoseconds: 10_000_000) }
    try await settle(parent); precondition(!parent.selectingSplit && parent.active && parent.state?.split?.parts == 1)
    let reopened = RebaseWindowModel(repository: repo, access: nil); reopened.editorExecutable = editor; install(reopened)
    reopened.load(); try await settle(reopened); precondition(reopened.splitCommit && reopened.isCherryPick && reopened.canSplit)
    reopened.request("continue"); try await settle(reopened); precondition(children.count == 3)
    let resumed = children[2]; try await settleCommit(resumed); precondition(!resumed.amend && resumed.replaySplit?.parts == 1)
    resumed.stagingEnabled = false; resumed.checked = ["native-split-right.txt"]; resumed.message = "Native split right"; precondition(resumed.canCommit)
    resumed.commit(); try await settleCommit(resumed); try await settle(reopened)
    precondition(reopened.finished && !reopened.active && !reopened.selectingSplit)
    let log = try await repo.run(["log", "-3", "--format=%s"]).text
    precondition(log == "Native split future\nNative split right\nNative split left\n")
    print("Actual native Split: multiline Edit host, first parent-based full Commit selection, post-action guard, automatic remaining-part dialog, Cancel/reopened normal part, metadata identity and final Continue/future replay passed. Sheets and answers injected; no displayed gestures.")
}
@MainActor func verifyNativeRecoveryFiles(_ repo: GitRepository, editor: URL?) async throws {
    func recoveryReady(_ owner:RebaseWindowModel,_ phase:String,allowError:Bool=false) async throws {
        let deadline=Date().addingTimeInterval(30)
        while (owner.busy || owner.revisionFiles.busy || owner.pendingBatchWorkers>0 || RebaseWindowModel.activePreparationReads>0 || RebaseWindowModel.activeReplayOperations>0) && Date()<deadline {
            try await Task.sleep(nanoseconds:10_000_000)
        }
        precondition(!owner.busy && !owner.revisionFiles.busy && owner.pendingBatchWorkers==0 && RebaseWindowModel.activePreparationReads==0 && RebaseWindowModel.activeReplayOperations==0,
            "Recovery phase did not drain: \(phase),busy=\(owner.busy),files=\(owner.revisionFiles.busy),workers=\(owner.pendingBatchWorkers),reads=\(RebaseWindowModel.activePreparationReads),replays=\(RebaseWindowModel.activeReplayOperations),split=\(owner.selectingSplit),error=\(String(describing:owner.error))")
        if !allowError {precondition(owner.error==nil,"Recovery phase failed: \(phase): \(owner.error ?? "none")")}
    }
    let path = "native recovery 雪\n.txt", clean = "native-recovery-clean.txt"
    try Data("base-recovery\n".utf8).write(to: repo.root.appendingPathComponent(path)); try await repo.stage([path]); _ = try await repo.commit(message: "recovery base")
    let base = try await repo.rebaseCommit("HEAD")
    _ = try await repo.run(["checkout", "-b", "native-recovery-source"])
    try Data("from-replay\n".utf8).write(to: repo.root.appendingPathComponent(path)); try Data("clean replay\n".utf8).write(to: repo.root.appendingPathComponent(clean))
    try await repo.stage([path, clean]); _ = try await repo.commit(message: "recovery source")
    let source = try await repo.rebaseCommit("HEAD")
    _ = try await repo.run(["checkout", "target"])
    try Data("from-onto\n".utf8).write(to: repo.root.appendingPathComponent(path)); try await repo.stage([path]); _ = try await repo.commit(message: "recovery onto")
    let destination = try await repo.rebaseCommit("HEAD")
    let model = RebaseWindowModel(repository: repo, access: nil); model.editorExecutable = editor
    defer{model.retire()}
    model.load(cherryPick: [source.hash]); try await recoveryReady(model,"initial load")
    precondition(model.canStart);model.setAction(.edit, ids: [source.hash]);model.request("start")
    let deadline = Date().addingTimeInterval(30)
    while model.busy && Date() < deadline { try await Task.sleep(nanoseconds: 10_000_000) }
    try await recoveryReady(model,"stopped conflict",allowError:true)
    precondition(!model.busy && model.error != nil && model.fileRecovery && model.tab == 0 && !model.canSplit)
    model.error = nil
    precondition(model.primaryActionTitle == "Commit")
    precondition(model.conflicts.map(\.path) == [path] && Set(model.conflictRows.map(\.path)) == [path, clean])
    let host = NSHostingView(rootView: RebaseConflictFiles(model: model)); host.frame = NSRect(x: 0, y: 0, width: 1000, height: 300); host.layoutSubtreeIfNeeded()
    guard let table = findTable(host) else { fatalError("Actual Conflict Files table unavailable") }
    precondition(table.numberOfRows == 2 && table.tableColumns.count == 6)
    // A single regular stage-1 entry now hands off its real typed document,
    // rather than the aggregate legacy patch used for multiple conflicts.
    let conflict=model.conflicts[0],stageBase=conflict.stages.first{$0.number==1}!
    let compareHead=try await repo.run(["rev-parse","HEAD"]).stdout
    let compareIndex=try Data(contentsOf:repo.root.appendingPathComponent(".git/index"))
    let compareWorking=try Data(contentsOf:repo.root.appendingPathComponent(path))
    var baseComparisons:[ConflictBaseComparison]=[],baseChoices:[Bool]=[]
    model.onConflictBaseComparison={baseComparisons.append($0);baseChoices.append(ComparisonToolInvocation.capture)}
    ComparisonToolInvocation.$alternate.withValue(true){model.compareConflicts([path])}
    try await recoveryReady(model,"typed stage-1 comparison")
    precondition(baseComparisons.count==1 && baseChoices==[true] && model.conflictPatch==nil && ComparisonToolInvocation.alternate==nil)
    let prepared=baseComparisons[0]
    precondition(prepared.entry==conflict && prepared.snapshot.root.path.utf8.elementsEqual(repo.root.path.utf8) && prepared.snapshot.files.map(\.path)==[path])
    precondition(prepared.document.base.bytes==Data("base-recovery\n".utf8) && prepared.document.base.revision == .revision(stageBase.object) && prepared.document.base.mode==stageBase.mode)
    precondition(prepared.document.destination.bytes==compareWorking && prepared.document.destination.revision == .workingTree && prepared.document.destination.path.utf8.elementsEqual(path.utf8))
    let comparedHead=try await repo.run(["rev-parse","HEAD"]).stdout
    let comparedIndex=try Data(contentsOf:repo.root.appendingPathComponent(".git/index")),comparedWorking=try Data(contentsOf:repo.root.appendingPathComponent(path))
    precondition(comparedHead==compareHead && comparedIndex==compareIndex && comparedWorking==compareWorking)
    var edited: [String] = [], editDeliveries=0, resolutionDeliveries:[RepositoryAction]=[], resolve: ResolveWindowModel?
    defer{resolve?.invalidate()}
    model.onConflictAction = { [weak model] action, paths in
        guard let model else{return}
        if action == .editConflict { editDeliveries += 1;edited = paths; return }
        resolutionDeliveries.append(action)
        precondition(paths==[path] && action == .resolveTheirs,"Conflict resolution lost captured command/path")
        let receiver = ResolveWindowModel(repository: repo, access: nil, paths: paths, quick: action.resolveChoice,preferences:model.columnPreferences); resolve = receiver
        receiver.confirm = { [weak receiver] choice, entries in DispatchQueue.main.async { receiver?.apply(entries, using: choice) } }
        receiver.onChanged = { [weak model] _ in model?.refreshState() }; receiver.load()
    }
    model.conflictAction(.editConflict, ids: [path]);try await recoveryReady(model,"captured single Edit delivery")
    precondition(edited == [path] && editDeliveries==1 && resolutionDeliveries.isEmpty)
    edited = []; model.conflictAction(.editConflict, ids: [path, clean]);try await recoveryReady(model,"refused multi-row Edit")
    precondition(edited.isEmpty && editDeliveries==1 && resolutionDeliveries.isEmpty)
    model.conflictAction(.resolveTheirs, ids: [path])
    let resolvedDeadline = Date().addingTimeInterval(30)
    while (resolve==nil || !model.conflicts.isEmpty || model.busy || resolve?.busy == true || ResolveWindowModel.activeOperations>0) && Date() < resolvedDeadline { try await Task.sleep(nanoseconds: 10_000_000) }
    try await recoveryReady(model,"resolved refresh")
    precondition(resolutionDeliveries==[.resolveTheirs] && resolve != nil && ResolveWindowModel.activeOperations==0 && resolve?.busy==false && resolve?.error == nil && model.error == nil && model.conflicts.isEmpty && model.fileRecovery && !model.canSplit)
    precondition(Set(model.conflictRows.map(\.path)) == [path, clean])
    let resolvedText = try String(contentsOf: repo.root.appendingPathComponent(path), encoding: .utf8); precondition(resolvedText == "from-replay\n")
    let reopened = RebaseWindowModel(repository: repo, access: nil);defer{reopened.retire()}; reopened.editorExecutable = editor; reopened.load(); try await recoveryReady(reopened,"resolved reopen")
    precondition(reopened.fileRecovery && !reopened.canSplit && Set(reopened.conflictRows.map(\.path)) == [path, clean])
    precondition(reopened.checkedConflicts == [path, clean])
    var children: [CommitWindowModel] = []
    func installRecovery(_ owner: RebaseWindowModel) {
        owner.showSplitSelection = { [weak owner] continuation, text in
            guard let owner else { return }
            let child = CommitWindowModel(repository: repo, access: nil); children.append(child)
            var committed = false
            child.onCommitted = { _ in committed = true }
            child.close = { [weak owner] in owner?.splitSelectionClosed(committed: committed) }
            child.confirmCancel = { answer in answer(true) }; child.loadReplaySplit(continuation, message: text)
        }
    }
    installRecovery(reopened); reopened.checkedConflicts = [path]
    let oldHintPreference = UserDefaults.standard.object(forKey: "CommitMessageContainsConflictHint")
    defer { if let oldHintPreference { UserDefaults.standard.set(oldHintPreference, forKey: "CommitMessageContainsConflictHint") } else { UserDefaults.standard.removeObject(forKey: "CommitMessageContainsConflictHint") } }
    UserDefaults.standard.set(false, forKey: "CommitMessageContainsConflictHint")
    reopened.amendMessage = "Native checked recovery\n\n# Conflicts:\n#\tfile\n"
    var hints = 0; reopened.confirmConflictHints = { hints += 1; return false }
    let beforeHints = try await repo.rebaseCommit("HEAD"), beforeHintIndex = try await repo.run(["ls-files", "--stage", "-z"]).stdout
    precondition(reopened.canContinueReplay);reopened.request("continue"); try await recoveryReady(reopened,"declined raw conflict hints")
    let afterHints = try await repo.rebaseCommit("HEAD"); precondition(hints == 1 && afterHints.hash == beforeHints.hash && children.isEmpty && reopened.tab == 0)
    precondition(reopened.amendMessage=="Native checked recovery\n\n# Conflicts:\n#\tfile\n" && reopened.fileRecovery && !reopened.selectingSplit)
    let afterHintIndex = try await repo.run(["ls-files", "--stage", "-z"]).stdout; precondition(afterHintIndex == beforeHintIndex)
    reopened.confirmConflictHints = { hints += 1; return true }
    precondition(reopened.canContinueReplay);reopened.request("continue"); try await recoveryReady(reopened,"approved checked recovery")
    precondition(hints == 2)
    let opening = Date().addingTimeInterval(30)
    while children.isEmpty && Date() < opening { try await Task.sleep(nanoseconds: 10_000_000) }
    precondition(children.count == 1 && reopened.selectingSplit)
    let partial = try await repo.rebaseCommit("HEAD"), partialFiles = try await repo.files(in: partial)
    precondition(partial.subject == "Native checked recovery" && partial.message.contains("# Conflicts:") && partialFiles.map(\.path) == [path])
    let first = children[0]; try await settleCommit(first)
    precondition(first.amend && !first.amendToParent && first.replaySplit?.conflictRecovery == true)
    first.cancel(); try await recoveryReady(reopened,"cancelled recovery amendment")
    let restored = RebaseWindowModel(repository: repo, access: nil); restored.editorExecutable = editor; installRecovery(restored)
    defer{restored.retire()}
    restored.load(); try await recoveryReady(restored,"reopened amendment"); precondition(restored.state?.split?.conflictRecovery == true)
    precondition(restored.canContinueReplay);restored.request("continue"); try await recoveryReady(restored,"reopened amendment child")
    let nextOpening = Date().addingTimeInterval(30)
    while children.count < 2 && Date() < nextOpening { try await Task.sleep(nanoseconds: 10_000_000) }
    precondition(children.count == 2); let next = children[1]; try await settleCommit(next)
    next.stagingEnabled = false; next.checked = [clean]; next.message = "Native complete recovery"; next.commit()
    try await settleCommit(next); try await recoveryReady(restored,"completed amendment child")
    let closing = Date().addingTimeInterval(30)
    while restored.selectingSplit && Date() < closing { try await Task.sleep(nanoseconds: 10_000_000) }
    try await recoveryReady(restored,"applied Edit review"); precondition(restored.active && restored.state?.isEditPause == true && restored.tab == 1)
    let beforeSplitCancel = try await repo.rebaseCommit("HEAD"), beforeSplitIndex = try await repo.run(["ls-files", "--stage", "-z"]).stdout
    restored.splitCommit = true;precondition(restored.canContinueReplay);restored.request("continue"); try await recoveryReady(restored,"unstarted Split child")
    precondition(children.count == 3 && restored.selectingSplit)
    let cancelledSplit = children[2]; try await settleCommit(cancelledSplit)
    precondition(cancelledSplit.amendToParent && cancelledSplit.replaySplit?.parts == 0 && cancelledSplit.replaySplit?.conflictRecoveryReturn != nil)
    cancelledSplit.cancel(); try await recoveryReady(restored,"cancelled unstarted Split")
    let afterSplitCancel = try await repo.rebaseCommit("HEAD"), afterSplitIndex = try await repo.run(["ls-files", "--stage", "-z"]).stdout
    precondition(afterSplitCancel.hash == beforeSplitCancel.hash && afterSplitIndex == beforeSplitIndex && restored.state?.isEditPause == true)
    let afterCancel = RebaseWindowModel(repository: repo, access: nil);defer{afterCancel.retire()}; afterCancel.editorExecutable = editor; afterCancel.load(); try await recoveryReady(afterCancel,"reopened cancelled Split")
    precondition(afterCancel.state?.split?.conflictRecovery == true && afterCancel.state?.isEditPause == true && afterCancel.canSplit && !afterCancel.splitCommit)
    afterCancel.amendMessage = "Native recovery Edit approved";precondition(afterCancel.canContinueReplay);afterCancel.request("continue"); try await recoveryReady(afterCancel,"final Edit approval")
    precondition(afterCancel.finished && !afterCancel.active && !afterCancel.fileRecovery)
    let complete = try await repo.rebaseCommit("HEAD"), completeFiles = try await repo.files(in: complete)
    precondition(complete.parents == partial.parents && Set(completeFiles.map(\.path)) == [path, clean] && complete.subject == "Native recovery Edit approved")
    let preserved = try await repo.rebaseCommit(destination.hash); precondition(preserved.subject == "recovery onto")
    let ancestor = try await repo.run(["merge-base", "--is-ancestor", base.hash, "HEAD"]); precondition(ancestor.exitCode == 0)
    precondition(RebaseWindowModel.activePreparationReads==0 && RebaseWindowModel.activeReplayOperations==0 && ResolveWindowModel.activeOperations==0)
    print("Actual Conflict Files: six-column checkbox native table with conflicted/clean rows, typed stage-1 base/working byte comparison with captured tool and unchanged HEAD/index/worktree, single Edit route, actual quick Resolve replayed-side semantics and refresh, resolved-row retention/reopening, Split blocked before application checked-file commit, unchecked retention, amendment sheet Cancel/reopening, applied Edit approval and final Continue passed. Conflict-hint Abort retains Files phase, draft, HEAD/index and child selection; Ignore continues. Applied conflict Edit survives unstarted Split Cancel with unchanged HEAD/index and reopened multiline approval. Sheets/editor/confirmation routing injected; owned model/read lifetimes drained.")
}
@MainActor func verifyNativeSquashConflict(_ repo: GitRepository, editor: URL?) async throws {
    func receipt(_ value:RebaseWindowModel)->String {
        "busy=\(value.busy),revisionBusy=\(value.revisionFiles.busy),pending=\(value.pendingBatchWorkers),canStart=\(value.canStart),canContinue=\(value.canContinueReplay),active=\(value.active),finished=\(value.finished),tab=\(value.tab),stopped=\(String(reflecting:value.state?.stoppedEntryID)),action=\(String(reflecting:value.state?.stoppedAction)),squash=\(String(reflecting:value.state?.squashMessage)),error=\(String(reflecting:value.error))"
    }
    func ready(_ value:RebaseWindowModel,_ action:String,_ phase:String) async throws {
        let deadline=Date().addingTimeInterval(30)
        func admitted()->Bool { !value.busy && !value.revisionFiles.busy && value.pendingBatchWorkers==0 && (action == "edit" ? value.editable:action == "start" ? value.canStart:value.canContinueReplay) }
        while !admitted() && Date()<deadline {try await Task.sleep(nanoseconds:10_000_000)}
        precondition(admitted(),"\(phase) admission: "+receipt(value))
    }
    func request(_ value:RebaseWindowModel,_ action:String,_ phase:String) async throws {
        try await ready(value,action,phase);value.request(action)
        precondition(value.busy,"\(phase) request refused: "+receipt(value))
    }
    let preference = UserDefaults.standard.object(forKey: "SquashDate")
    defer { if let preference { UserDefaults.standard.set(preference, forKey: "SquashDate") } else { UserDefaults.standard.removeObject(forKey: "SquashDate") } }
    for policy in [RebaseSquashDate.first, .latest, .current] {
        let tag = String(policy.rawValue), path = "squash conflict 雪 " + tag + "\n.txt", firstPath = "squash-first-" + tag + ".txt"
        try Data("base group\n".utf8).write(to: repo.root.appendingPathComponent(path)); try await repo.stage([path]); _ = try await repo.commit(message: "squash conflict base " + tag)
        _ = try await repo.run(["checkout", "-b", "native-squash-conflict-" + tag])
        try Data("first file\n".utf8).write(to: repo.root.appendingPathComponent(firstPath)); try await repo.stage([firstPath])
        _ = try await repo.run(["commit", "--author", "First Conflict <first@example.test>", "-m", "First conflict group\n\n# literal first"], environmentOverrides: ["GIT_AUTHOR_DATE": "2001-02-03T04:05:06+02:00"])
        let first = try await repo.rebaseCommit("HEAD")
        try Data("source conflict\n".utf8).write(to: repo.root.appendingPathComponent(path)); try await repo.stage([path])
        _ = try await repo.run(["commit", "--author", "Last Conflict <last@example.test>", "-m", "Last conflict group\n\n# literal last"], environmentOverrides: ["GIT_AUTHOR_DATE": "2002-03-04T05:06:07-03:00"])
        let last = try await repo.rebaseCommit("HEAD")
        _ = try await repo.run(["checkout", "target"])
        try Data("destination conflict\n".utf8).write(to: repo.root.appendingPathComponent(path)); try await repo.stage([path]); _ = try await repo.commit(message: "squash destination " + tag)
        let destination = try await repo.rebaseCommit("HEAD")
        UserDefaults.standard.set(policy.rawValue, forKey: "SquashDate")
        let model = RebaseWindowModel(repository: repo, access: nil); model.editorExecutable = editor; model.confirmConflictHints = { true }
        model.load(cherryPick: [last.hash, first.hash]); try await settle(model);try await ready(model,"edit","Conflict Squash plan")
        model.setAction(.squash, ids: [last.hash]);precondition(model.plan?.entries.map(\.action)==[.pick,.squash],"Conflict Squash action refused: "+receipt(model))
        try await request(model,"start","Conflict Squash start")
        let deadline = Date().addingTimeInterval(30)
        while model.busy && Date() < deadline { try await Task.sleep(nanoseconds: 10_000_000) }
        precondition(!model.busy && model.error != nil && model.state?.stoppedAction == .squash && model.fileRecovery && !model.canSplit && model.primaryActionTitle == "Continue")
        precondition(Set(model.conflictRows.map(\.path)) == [path, firstPath] && !model.supportsConflictSelection)
        model.error = nil
        let conflictHost = NSHostingView(rootView: RebaseDialog(model: model)); conflictHost.frame = NSRect(x: 0, y: 0, width: 1040, height: 720); conflictHost.layoutSubtreeIfNeeded(); precondition(conflictHost.fittingSize.width > 0)
        try Data("resolved group\n".utf8).write(to: repo.root.appendingPathComponent(path)); try await repo.stage([path])
        let recovered = RebaseWindowModel(repository: repo, access: nil); recovered.editorExecutable = editor; recovered.confirmConflictHints = { true }; recovered.load(); try await settle(recovered)
        precondition(recovered.primaryActionTitle == "Continue" && Set(recovered.conflictRows.map(\.path)) == [path, firstPath])
        try await request(recovered,"continue","Reopened conflict Squash Continue"); try await settle(recovered)
        precondition(recovered.state?.squashMessage != nil && recovered.tab == 1 && recovered.primaryActionTitle == "Commit")
        precondition(recovered.amendMessage.contains("First conflict group") && recovered.amendMessage.contains("Last conflict group") && recovered.amendMessage.contains("# literal first") && recovered.amendMessage.contains("# literal last"))
        let approval = RebaseWindowModel(repository: repo, access: nil); approval.editorExecutable = editor; approval.confirmConflictHints = { true }; approval.load(); try await settle(approval)
        precondition(approval.primaryActionTitle == "Commit" && approval.state?.squashMessage?.datePolicy == policy)
        let host = NSHostingView(rootView: RebaseDialog(model: approval)); host.frame = NSRect(x: 0, y: 0, width: 1040, height: 720); host.layoutSubtreeIfNeeded(); precondition(host.fittingSize.width > 0)
        let before = Date().addingTimeInterval(-2), approved = "Native resolved group " + tag + "\n\nUnicode 雪\n# retained approval\n"
        approval.amendMessage = approved; try await request(approval,"continue","Conflict Squash approval"); try await settle(approval)
        precondition(approval.finished && approval.primaryActionTitle == "Done","Conflict Squash approval outcome: "+receipt(approval))
        let combined = try await repo.rebaseCommit("HEAD")
        precondition(combined.parents == [destination.hash] && combined.author == first.author && combined.email == first.email && combined.message == approved)
        if policy == .first { precondition(combined.date == first.date) }
        else if policy == .latest { precondition(combined.date == last.date) }
        else { precondition(ISO8601DateFormatter().date(from: combined.date)! >= before) }
        let paths = try await repo.files(in: combined); precondition(Set(paths.map(\.path)) == [path, firstPath])
    }
    print("Actual native Squash conflict: whole-group file list, Unicode/newline path, Continue/Commit/Done captions, staged resolution and repeated reopening, multiline/literal-comment approval, first author and first/latest/current dates passed. Hidden hosted views; prompt answers injected.")
}
@MainActor func verifyNativeEmptySquash(_ repo: GitRepository, editor: URL?, repeatedConflicts: Bool = false) async throws {
    func receipt(_ value:RebaseWindowModel)->String {
        "busy=\(value.busy),revisionBusy=\(value.revisionFiles.busy),pending=\(value.pendingBatchWorkers),canStart=\(value.canStart),canContinue=\(value.canContinueReplay),active=\(value.active),finished=\(value.finished),tab=\(value.tab),stopped=\(String(reflecting:value.state?.stoppedEntryID)),action=\(String(reflecting:value.state?.stoppedAction)),squash=\(String(reflecting:value.state?.squashMessage)),error=\(String(reflecting:value.error))"
    }
    func ready(_ value:RebaseWindowModel,_ action:String,_ phase:String) async throws {
        let deadline=Date().addingTimeInterval(30)
        func admitted()->Bool { !value.busy && !value.revisionFiles.busy && value.pendingBatchWorkers==0 && (action == "edit" ? value.editable:action == "start" ? value.canStart:value.canContinueReplay) }
        while !admitted() && Date()<deadline {try await Task.sleep(nanoseconds:10_000_000)}
        precondition(admitted(),"\(phase) admission: "+receipt(value))
    }
    func request(_ value:RebaseWindowModel,_ action:String,_ phase:String) async throws {
        try await ready(value,action,phase);value.request(action)
        precondition(value.busy,"\(phase) request refused: "+receipt(value))
    }
    _ = try await repo.run(["config", "rebase.updateRefs", "true"])
    let preference = UserDefaults.standard.object(forKey: "SquashDate")
    defer { if let preference { UserDefaults.standard.set(preference, forKey: "SquashDate") } else { UserDefaults.standard.removeObject(forKey: "SquashDate") } }
    for (variant, choice) in [("commit", RebaseEmptyChoice.commit), ("skip", .skip), ("cancel", .cancel)] {
        let name = (repeatedConflicts ? "repeated-" : "") + variant
        let path = "empty squash 雪 " + name + "\n.txt", firstPath = "empty-first-" + name + ".txt", futurePath = "empty-future-" + name + ".txt"
        try Data("base empty\n".utf8).write(to: repo.root.appendingPathComponent(path)); try await repo.stage([path]); _ = try await repo.commit(message: "empty base " + name)
        _ = try await repo.run(["checkout", "-b", "native-empty-squash-" + name])
        try Data("first empty group\n".utf8).write(to: repo.root.appendingPathComponent(firstPath)); try await repo.stage([firstPath])
        _ = try await repo.run(["commit", "--author", "Empty First <first@example.test>", "-m", "First empty group"], environmentOverrides: ["GIT_AUTHOR_DATE": "2001-02-03T04:05:06+02:00"])
        let first = try await repo.rebaseCommit("HEAD")
        if !repeatedConflicts { _ = try await repo.run(["rm", "--", firstPath]) }; try Data("source empty conflict\n".utf8).write(to: repo.root.appendingPathComponent(path)); try await repo.stage([path])
        _ = try await repo.run(["commit", "--author", "Empty Last <last@example.test>", "-m", "Last empty group"], environmentOverrides: ["GIT_AUTHOR_DATE": "2002-03-04T05:06:07-03:00"])
        let middle = try await repo.rebaseCommit("HEAD")
        var last = middle
        if repeatedConflicts {
            _ = try await repo.run(["rm", "--", firstPath]); try Data("third source conflict\n".utf8).write(to: repo.root.appendingPathComponent(path)); try await repo.stage([path])
            _ = try await repo.run(["commit", "--author", "Third Conflict <third@example.test>", "-m", "Third empty group\n\n# literal third"], environmentOverrides: ["GIT_AUTHOR_DATE": "2003-04-05T06:07:08+05:30"])
            last = try await repo.rebaseCommit("HEAD")
        }
        try Data("future after group\n".utf8).write(to: repo.root.appendingPathComponent(futurePath)); try await repo.stage([futurePath]); _ = try await repo.commit(message: "Future after " + name)
        let future = try await repo.rebaseCommit("HEAD"); _ = try await repo.run(["checkout", "target"])
        try Data("destination empty conflict\n".utf8).write(to: repo.root.appendingPathComponent(path)); try await repo.stage([path]); _ = try await repo.commit(message: "empty destination " + name)
        let destination = try await repo.rebaseCommit("HEAD")
        UserDefaults.standard.set(1, forKey: "SquashDate")
        let model = RebaseWindowModel(repository: repo, access: nil); model.editorExecutable = editor; model.confirmConflictHints = { true }
        model.load(cherryPick: repeatedConflicts ? [future.hash, last.hash, middle.hash, first.hash] : [future.hash, last.hash, first.hash]); try await settle(model);try await ready(model,"edit","Empty Squash plan "+name)
        model.setAction(.squash, ids: repeatedConflicts ? [middle.hash, last.hash] : [last.hash])
        precondition(model.plan?.entries.map(\.action)==(repeatedConflicts ? [.pick,.squash,.squash,.pick]:[.pick,.squash,.pick]),"Empty Squash actions refused: "+receipt(model))
        try await request(model,"start","Empty Squash start "+name)
        let deadline = Date().addingTimeInterval(30)
        while model.busy && Date() < deadline { try await Task.sleep(nanoseconds: 10_000_000) }
        precondition(!model.busy && model.error != nil && model.state?.stoppedAction == .squash); model.error = nil
        try Data("destination empty conflict\n".utf8).write(to: repo.root.appendingPathComponent(path)); try await repo.stage([path]);try await ready(model,"continue","Empty Squash refresh "+name); model.refreshState(); try await settle(model)
        try await request(model,"continue","Empty Squash resolution "+name)
        if repeatedConflicts {
            let secondDeadline = Date().addingTimeInterval(30)
            while model.busy && Date() < secondDeadline { try await Task.sleep(nanoseconds: 10_000_000) }
            precondition(!model.busy && model.error != nil)
            precondition(model.state?.squashMessage == nil && model.state?.stoppedEntryID == last.hash && model.state?.conflicts == [path] && model.primaryActionTitle == "Continue" && !model.canSplit)
            model.error = nil
            let second = RebaseWindowModel(repository: repo, access: nil); second.editorExecutable = editor; second.confirmConflictHints = { true }; second.load(); try await settle(second)
            precondition(second.state?.stoppedEntryID == last.hash && second.fileRecovery && !second.supportsConflictSelection)
            try Data("destination empty conflict\n".utf8).write(to: repo.root.appendingPathComponent(path)); try await repo.stage([path]);try await ready(second,"continue","Repeated Empty Squash refresh "+name); second.refreshState(); try await settle(second)
            try await request(second,"continue","Repeated Empty Squash resolution "+name); try await settle(second); precondition(second.state?.squashMessage != nil && second.primaryActionTitle == "Commit")
        } else { try await settle(model); precondition(model.state?.squashMessage != nil && model.primaryActionTitle == "Commit") }
        let approval = RebaseWindowModel(repository: repo, access: nil); approval.editorExecutable = editor; approval.confirmConflictHints = { true }; approval.load(); try await settle(approval)
        if repeatedConflicts {
            for text in ["First empty group", "Last empty group", "Third empty group", "# literal third"] { precondition(approval.amendMessage.contains(text)) }
            precondition(approval.state?.squashMessage?.latestDate == last.date)
        }
        let lock = repo.root.appendingPathComponent(".git/index.lock")
        defer { try? FileManager.default.removeItem(at: lock) }
        var prompts = 0; approval.chooseEmptyResult = {
            prompts += 1
            if choice == .skip { try! Data().write(to: lock) }
            return choice
        }
        let before = try await repo.rebaseCommit("HEAD"), index = try await repo.run(["ls-files", "--stage", "-z"]).stdout
        approval.amendMessage = "Native approved empty " + name; try await request(approval,"continue","Empty Squash approval "+name); try await settle(approval)
        precondition(prompts == 1,"Empty Squash decision count "+name+": prompts=\(prompts),"+receipt(approval))
        if choice == .cancel {
            let after = try await repo.rebaseCommit("HEAD"), currentIndex = try await repo.run(["ls-files", "--stage", "-z"]).stdout
            precondition(approval.active && approval.tab == 1 && approval.amendMessage == "Native approved empty " + name && after.hash == before.hash && currentIndex == index)
            approval.chooseEmptyResult = { prompts += 1; return .commit }; try await request(approval,"continue","Cancelled Empty Squash Commit "+name); try await settle(approval); precondition(prompts == 2)
        }
        var completed = approval
        if choice == .skip {
            precondition(approval.active && approval.state?.squashMessage?.skipBaseHead == destination.hash && approval.primaryActionTitle == "Continue" && !approval.canSplit)
            try FileManager.default.removeItem(at: lock)
            let retry = RebaseWindowModel(repository: repo, access: nil); retry.editorExecutable = editor; retry.load(); try await settle(retry)
            precondition(retry.primaryActionTitle == "Continue" && retry.state?.squashMessage?.skipBaseHead == destination.hash)
            retry.chooseEmptyResult = { preconditionFailure("Approved Skip must not ask again") }
            try await request(retry,"continue","Persisted Empty Squash Skip "+name); try await settle(retry); completed = retry
        }
        precondition(completed.finished && !completed.active,"Empty Squash outcome "+name+": "+receipt(completed))
        let head = try await repo.rebaseCommit("HEAD"), parent = try await repo.rebaseCommit("HEAD^")
        precondition(head.subject == "Future after " + name)
        if choice == .skip { precondition(head.parents == [destination.hash]) }
        else {
            let files = try await repo.files(in: parent)
            precondition(files.isEmpty && parent.parents == [destination.hash] && parent.subject == "Native approved empty " + name && parent.author == first.author && parent.date == last.date)
        }
        precondition(!FileManager.default.fileExists(atPath: repo.root.appendingPathComponent(firstPath).path))
        let source = try await repo.rebaseCommit("native-empty-squash-" + name); precondition(source.hash == future.hash, "Cherry Pick must not update source branches")
    }
    _ = try await repo.run(["config", "--unset", "rebase.updateRefs"])
    print((repeatedConflicts ? "Actual native repeated Squash conflicts: two conflict stops/reopening, retained middle message and final date; " : "Actual native empty Squash groups: ") + "reopened Commit/Skip/Cancel choices, Cancel retains message/HEAD/index, Commit keeps message-only group with first author/latest date, Skip drops entire group, index-lock failure reopens and retries approved Skip without another prompt, future replay follows the correct parent. Answers injected.")
}
@MainActor func verifyNativeSquashReferenceUpdates(_ repo: GitRepository, editor: URL?) async throws {
    let help = try await repo.run(["rebase", "-h"], successfulExitCodes: 0...129).text
    guard help.contains("update-refs") else { print("Native Rebase reference updates: Git runtime does not advertise update-refs; feature check skipped."); return }
    let preference = UserDefaults.standard.object(forKey: "SquashDate")
    defer { if let preference { UserDefaults.standard.set(preference, forKey: "SquashDate") } else { UserDefaults.standard.removeObject(forKey: "SquashDate") } }
    UserDefaults.standard.set(1, forKey: "SquashDate")
    for (name, choice) in [("commit", RebaseEmptyChoice.commit), ("skip", .skip)] {
        let stem = "native-reference-" + name, path = stem + " 雪\n.txt", firstPath = stem + "-first.txt", prefixPath = stem + "-prefix.txt", futurePath = stem + "-future.txt"
        try Data("reference base\n".utf8).write(to: repo.root.appendingPathComponent(path)); try await repo.stage([path]); _ = try await repo.commit(message: stem + " base")
        _ = try await repo.run(["checkout", "-b", stem])
        try Data("prefix\n".utf8).write(to: repo.root.appendingPathComponent(prefixPath)); try await repo.stage([prefixPath]); _ = try await repo.commit(message: stem + " prefix")
        _ = try await repo.run(["branch", stem + "-prefix-ref", "HEAD"])
        try Data("first\n".utf8).write(to: repo.root.appendingPathComponent(firstPath)); try await repo.stage([firstPath]); _ = try await repo.run(["commit", "--author", "Reference First <first@example.test>", "-m", stem + " first"], environmentOverrides: ["GIT_AUTHOR_DATE": "2001-02-03T04:05:06+02:00"])
        let first = try await repo.rebaseCommit("HEAD"); _ = try await repo.run(["branch", stem + "-first-ref", first.hash])
        _ = try await repo.run(["rm", "--", firstPath]); try Data("source reference\n".utf8).write(to: repo.root.appendingPathComponent(path)); try await repo.stage([path])
        _ = try await repo.run(["commit", "--author", "Reference Last <last@example.test>", "-m", stem + " last"], environmentOverrides: ["GIT_AUTHOR_DATE": "2002-03-04T05:06:07-03:00"])
        let last = try await repo.rebaseCommit("HEAD"); _ = try await repo.run(["branch", stem + "-last-ref", last.hash])
        try Data("future\n".utf8).write(to: repo.root.appendingPathComponent(futurePath)); try await repo.stage([futurePath]); _ = try await repo.commit(message: stem + " future")
        _ = try await repo.run(["branch", stem + "-future-ref", "HEAD"]); _ = try await repo.run(["checkout", "target"])
        try Data("destination reference\n".utf8).write(to: repo.root.appendingPathComponent(path)); try await repo.stage([path]); _ = try await repo.commit(message: stem + " destination")
        let destination = try await repo.rebaseCommit("HEAD"); _ = try await repo.run(["checkout", stem]); _ = try await repo.run(["config", "rebase.updateRefs", "true"]); _ = try await repo.run(["config", "rebase.abbreviateCommands", choice == .skip ? "true" : "false"])
        let model = RebaseWindowModel(repository: repo, access: nil); defer {model.retire()}; model.editorExecutable = editor; model.confirmConflictHints = { true }; model.load(upstream: "target"); try await settle(model)
        model.setAction(.squash, ids: [last.hash]); model.request("start"); precondition(model.confirmation != nil && model.pendingConfirmation != nil)
        model.answerConfirmation(model.pendingConfirmation!, proceed: true)
        let deadline = Date().addingTimeInterval(30)
        while model.busy && Date() < deadline { try await Task.sleep(nanoseconds: 10_000_000) }
        precondition(!model.busy && model.error != nil && model.state?.currentStep == 3 && model.state?.total == 4 && model.state?.stoppedEntryID == last.hash); model.error = nil
        try Data("destination reference\n".utf8).write(to: repo.root.appendingPathComponent(path)); try await repo.stage([path]); model.refreshState(); try await settle(model)
        model.request("continue"); try await settle(model); precondition(model.state?.squashMessage?.latestDate == last.date)
        let reopened = RebaseWindowModel(repository: repo, access: nil); defer {reopened.retire()}; reopened.editorExecutable = editor; reopened.confirmConflictHints = { true }; reopened.load(); try await settle(reopened)
        precondition(reopened.primaryActionTitle == "Commit" && reopened.state?.currentStep == 3)
        let host = NSHostingView(rootView: RebaseDialog(model: reopened)); host.frame = NSRect(x: 0, y: 0, width: 1040, height: 720); host.layoutSubtreeIfNeeded(); precondition(host.fittingSize.width > 0)
        reopened.amendMessage = stem + " approved"; reopened.chooseEmptyResult = { choice }; reopened.request("continue"); try await settle(reopened); precondition(reopened.finished)
        let prefix = try await repo.rebaseCommit(stem + "-prefix-ref"), groupFirst = try await repo.rebaseCommit(stem + "-first-ref"), groupLast = try await repo.rebaseCommit(stem + "-last-ref"), future = try await repo.rebaseCommit(stem + "-future-ref"), head = try await repo.rebaseCommit("HEAD")
        precondition(prefix.parents == [destination.hash] && groupFirst.hash == groupLast.hash && future.hash == head.hash && future.parents == [groupLast.hash])
        if choice == .skip { precondition(groupLast.hash == prefix.hash) }
        else { precondition(groupLast.parents == [prefix.hash] && groupLast.author == first.author && groupLast.date == last.date) }
        _ = try await repo.run(["config", "--unset", "rebase.updateRefs"]); _ = try await repo.run(["config", "--unset", "rebase.abbreviateCommands"]); _ = try await repo.run(["checkout", "target"])
    }
    print("Actual native Rebase reference updates: prefix/group/future branch refs preserved through custom plan, correct commit-step identity despite update-ref commands, reopened empty-group Commit/Skip and first author/latest date passed. Prompts injected.")
}
@MainActor func verifyNativeRepeatedAndOmittedReferences(_ repo: GitRepository, editor: URL?) async throws {
    let help = try await repo.run(["rebase", "-h"], successfulExitCodes: 0...129).text
    guard help.contains("update-refs") else { print("Native repeated/omitted references: Git runtime lacks update-refs; feature check skipped."); return }
    _ = try await repo.run(["checkout", "-b", "native-repeat-reference-source"])
    let firstPath = "native-reference-original 雪\n.txt", secondPath = "native-reference-second.txt"
    try Data("first reference\n".utf8).write(to: repo.root.appendingPathComponent(firstPath)); try await repo.stage([firstPath]); _ = try await repo.commit(message: "Native original first")
    let first = try await repo.rebaseCommit("HEAD"); _ = try await repo.run(["branch", "native-repeat-first-ref", first.hash])
    try Data("second reference\n".utf8).write(to: repo.root.appendingPathComponent(secondPath)); try await repo.stage([secondPath]); _ = try await repo.commit(message: "Native original second")
    let second = try await repo.rebaseCommit("HEAD"); _ = try await repo.run(["branch", "native-repeat-second-ref", second.hash]); _ = try await repo.run(["config", "rebase.updateRefs", "true"])
    let model = RebaseWindowModel(repository: repo, access: nil); defer {model.retire()}; model.editorExecutable = editor; model.load(upstream: "target"); try await settle(model)
    model.addCommits([first.hash]); try await settle(model)
    let duplicate = first.hash + ":1"; precondition(Set(model.entries.map(\.id)) == [first.hash, second.hash, duplicate])
    model.setAction(.skip, ids: [duplicate]); model.selection = [duplicate]; model.move(up: false, toEnd: true)
    model.setAction(.edit, ids: [first.hash]); model.selection = [first.hash]; model.move(up: true, toEnd: true)
    precondition(model.plan?.entries.map(\.id) == [duplicate, second.hash, first.hash])
    model.request("start"); precondition(model.confirmation != nil && model.pendingConfirmation != nil)
    model.answerConfirmation(model.pendingConfirmation!, proceed: true); try await settle(model)
    precondition(model.state?.isEditPause == true && model.state?.currentStep == 3 && model.state?.stoppedEntryID == first.hash)
    let reopened = RebaseWindowModel(repository: repo, access: nil); defer {reopened.retire()}; reopened.editorExecutable = editor; reopened.load(); try await settle(reopened)
    precondition(reopened.selection == [first.hash] && reopened.state?.stoppedEntryID == first.hash)
    reopened.amendMessage = "Native approved original occurrence"; reopened.request("continue"); try await settle(reopened); precondition(reopened.finished)
    let head = try await repo.rebaseCommit("HEAD"), parent = try await repo.rebaseCommit("HEAD^"), firstRef = try await repo.rebaseCommit("native-repeat-first-ref"), secondRef = try await repo.rebaseCommit("native-repeat-second-ref")
    precondition(firstRef.hash == head.hash && secondRef.hash == parent.hash && head.subject == "Native approved original occurrence" && parent.subject == "Native original second")
    _ = try await repo.run(["config", "--unset", "rebase.updateRefs"]); _ = try await repo.run(["checkout", "target"])
    let equivalentPath = "native-equivalent-reference.txt", retainedPath = "native-retained-reference.txt"
    _ = try await repo.run(["checkout", "-b", "native-omitted-reference-source"])
    try Data("equivalent native\n".utf8).write(to: repo.root.appendingPathComponent(equivalentPath)); try await repo.stage([equivalentPath]); _ = try await repo.commit(message: "Native source equivalent")
    let equivalent = try await repo.rebaseCommit("HEAD"); _ = try await repo.run(["branch", "native-equivalent-ref", equivalent.hash])
    try Data("retained native\n".utf8).write(to: repo.root.appendingPathComponent(retainedPath)); try await repo.stage([retainedPath]); _ = try await repo.commit(message: "Native retained source")
    let retained = try await repo.rebaseCommit("HEAD"); _ = try await repo.run(["branch", "native-retained-ref", retained.hash]); _ = try await repo.run(["checkout", "target"])
    _ = try await repo.run(["cherry-pick", "--no-commit", equivalent.hash]); _ = try await repo.commit(message: "Native upstream equivalent identity")
    let destination = try await repo.rebaseCommit("HEAD"); _ = try await repo.run(["checkout", "native-omitted-reference-source"]); _ = try await repo.run(["config", "rebase.updateRefs", "true"])
    let omitted = RebaseWindowModel(repository: repo, access: nil); defer {omitted.retire()}; omitted.editorExecutable = editor; omitted.load(upstream: "target"); try await settle(omitted)
    precondition(omitted.plan?.entries.first?.action == .skip); omitted.setAction(.edit, ids: [retained.hash]); omitted.request("start"); precondition(omitted.confirmation != nil && omitted.pendingConfirmation != nil)
    omitted.answerConfirmation(omitted.pendingConfirmation!, proceed: true); try await settle(omitted)
    precondition(omitted.state?.isEditPause == true && omitted.state?.currentStep == 2 && omitted.state?.stoppedEntryID == retained.hash && omitted.output.contains("skipped previously applied commit"))
    let approval = RebaseWindowModel(repository: repo, access: nil); defer {approval.retire()}; approval.editorExecutable = editor; approval.load(); try await settle(approval); approval.amendMessage = "Native approved retained source"; approval.request("continue"); try await settle(approval); precondition(approval.finished)
    let completed = try await repo.rebaseCommit("HEAD"), omittedRef = try await repo.rebaseCommit("native-equivalent-ref"), retainedRef = try await repo.rebaseCommit("native-retained-ref")
    precondition(completed.parents == [destination.hash] && retainedRef.hash == completed.hash && omittedRef.hash == equivalent.hash)
    _ = try await repo.run(["config", "--unset", "rebase.updateRefs"]); _ = try await repo.run(["checkout", "target"])
    print("Actual native repeated/omitted references: Add duplicate IDs, Skip and end moves, original occurrence Edit/reopening, original ref associations, omitted patch-equivalent ref unchanged and retained ref updated passed. Prompts injected.")
}
@MainActor func verifyLogIntegration(_ repo: GitRepository, revisions: [LogEntry], editor: URL) async throws {
    let log = LogWindowModel(repository: repo, access: nil); log.entries = revisions; log.graph = CommitGraph.layout(revisions); log.selected = [revisions[0].hash]; log.currentBranch = "target"
    defer {log.invalidate()}
    log.bare = try await repo.isBare(); log.currentBranch = try await repo.branch()
    var merges: [String] = [], rebases: [String] = []
    log.onMergeRevision = { merges.append($0) }; log.onRebaseRevision = { rebases.append($0) }
    func wait() async throws {
        let deadline = Date().addingTimeInterval(30)
        while log.busy && Date() < deadline { try await Task.sleep(nanoseconds: 10_000_000) }
        precondition(!log.busy)
    }
    let head = try await repo.rebaseCommit("HEAD"), index = try await repo.run(["ls-files", "--stage", "-z"]).stdout
    _ = try await repo.run(["tag", "integration-tag", revisions[0].hash])
    var historyOptions = HistoryOptions(); historyOptions.allBranches = true
    let referenceRows = try await repo.history(options: historyOptions)
    log.entries[0].references = referenceRows.first { $0.hash == revisions[0].hash }!.references.sorted { $0.name.hasPrefix("refs/tags/") && !$1.name.hasPrefix("refs/tags/") }
    let host = NSHostingView(rootView: RevisionTable(model: log)); host.frame = NSRect(x: 0, y: 0, width: 1040, height: 300); host.layoutSubtreeIfNeeded()
    guard let table = findTable(host), let coordinator = table.delegate as? RevisionTable.Coordinator, let menu = table.menu else { fatalError("Integration menu unavailable") }
    coordinator.menuNeedsUpdate(menu)
    for title in [log.integrationTitle(.merge), log.integrationTitle(.rebase)] { guard let item = menu.items.first(where: { $0.title == title }) else { fatalError("Missing integration menu: \(title), available=\(log.integrationAvailable), bare=\(log.bare)") }; precondition(item.isEnabled && item.image != nil) }
    var exports: [String] = []
    log.onExportRevision = { exports.append($0) }; coordinator.menuNeedsUpdate(menu)
    guard let exportItem = menu.items.first(where: { $0.title == "Export this version…" }) else { fatalError("Export menu missing") }
    precondition(exportItem.isEnabled && exportItem.image != nil)
    coordinator.exportRevision(); precondition(exports == ["refs/tags/integration-tag"])
    log.busy = true; coordinator.exportRevision(); precondition(exports.count == 1); log.busy = false
    let exportModel = ExportWindowModel(repository: repo, access: nil)
    func settleExport() async throws {
        let deadline = Date().addingTimeInterval(30)
        while exportModel.busy && Date() < deadline { try await Task.sleep(nanoseconds: 10_000_000) }
        precondition(!exportModel.busy && exportModel.error == nil)
    }
    exportModel.load(revision: exports[0]); try await settleExport()
    precondition(exportModel.target == .tag && exportModel.revision == exports[0] && exportModel.wholeProject)
    let archive = repo.root.appendingPathComponent("native-export.zip")
    exportModel.destination = archive.path; exportModel.export(); try await settleExport()
    precondition(exportModel.exported == archive && FileManager.default.fileExists(atPath: archive.path))
    let originalArchive = try Data(contentsOf: archive)
    exportModel.confirmOverwrite = { _ in false }; exportModel.export(); try await settleExport()
    let keptArchive = try Data(contentsOf: archive)
    precondition(exportModel.exported == nil && keptArchive == originalArchive)
    exportModel.load(revision: revisions.last!.hash); try await settleExport(); precondition(exportModel.target == .commit)
    exportModel.confirmOverwrite = { _ in true }; exportModel.export(); try await settleExport()
    precondition(exportModel.exported == archive)
    try FileManager.default.removeItem(at: archive)
    let archiveIndex = try await repo.run(["ls-files", "--stage", "-z"]).stdout
    precondition(archiveIndex == index)
    precondition(ExportWindowModel.directoryScope(root: repo.root, paths: ["."]) == "")
    precondition(ExportWindowModel.directoryScope(root: repo.root, paths: []) == "")
    precondition(ExportWindowModel.directoryScope(root: repo.root, paths: ["missing"]) == "")
    let scopeDirectory = "native-export-directory 雪"
    try FileManager.default.createDirectory(at: repo.root.appendingPathComponent(scopeDirectory), withIntermediateDirectories: false)
    precondition(ExportWindowModel.directoryScope(root: repo.root, paths: [scopeDirectory]) == scopeDirectory)
    precondition(ExportWindowModel.directoryScope(root: repo.root, paths: [scopeDirectory, "."]) == "")
    try FileManager.default.removeItem(at: repo.root.appendingPathComponent(scopeDirectory))
    let controller = ExportWindowController(repository: repo, access: nil, revision: "HEAD"); defer {controller.close()}; controller.window?.alphaValue = 0
    let controllerDeadline = Date().addingTimeInterval(30)
    while controller.model.busy && Date() < controllerDeadline { try await Task.sleep(nanoseconds: 10_000_000) }
    precondition(!controller.model.busy && controller.model.error == nil && controller.model.target == .head)
    guard let exportWindow = controller.window else { fatalError("Export window missing") }
    exportWindow.contentView?.layoutSubtreeIfNeeded()
    precondition(!exportWindow.isVisible && !controller.activeOperation && controller.windowShouldClose(exportWindow))
    controller.model.busy = true; precondition(controller.activeOperation && !controller.windowShouldClose(exportWindow)); controller.model.busy = false
    controller.model.load(revision: "refs/heads/main")
    let branchDeadline = Date().addingTimeInterval(30)
    while controller.model.busy && Date() < branchDeadline { try await Task.sleep(nanoseconds: 10_000_000) }
    precondition(!controller.model.busy && controller.model.error == nil && controller.model.target == .branch)
    var exportClosed = false; controller.onClosed = { exportClosed = true }; controller.close()
    // onClosed intentionally follows the real child/picker/native detach drain.
    let exportCloseDeadline = Date().addingTimeInterval(30)
    while (!exportClosed || controller.hasPendingWork || exportWindow.sheetParent != nil || exportWindow.attachedSheet != nil) && Date() < exportCloseDeadline { try await Task.sleep(nanoseconds:10_000_000) }
    precondition(exportClosed && !controller.hasPendingWork && exportWindow.sheetParent == nil && exportWindow.attachedSheet == nil && !exportWindow.isVisible, "Export close did not drain its exact native owner")
    print("Native Export controller: hidden real dialog, HEAD/Branch presets, root/subdirectory scope normalization, busy-close guard and owned-window cleanup passed.")
    print("Native Log Export icon/handoff, tag/hash presets, ZIP creation and overwrite Cancel/Replace passed.")
    coordinator.mergeRevision(); try await wait(); precondition(log.error == nil && merges == ["refs/tags/integration-tag"])
    coordinator.rebaseRevision(); try await wait(); precondition(log.error == nil && rebases == ["main"])
    let mergeModel = MergeWindowModel(repository: repo, access: nil); mergeModel.load(revision: merges[0])
    let mergeDeadline = Date().addingTimeInterval(30); while mergeModel.busy && Date() < mergeDeadline { try await Task.sleep(nanoseconds: 10_000_000) }
    precondition(!mergeModel.busy && mergeModel.error == nil && mergeModel.target == .tag && mergeModel.revision == merges[0])
    for (preset, target) in [("refs/heads/main", CheckoutTarget.branch), (revisions.last!.hash, .commit)] {
        mergeModel.load(revision: preset)
        let deadline = Date().addingTimeInterval(30); while mergeModel.busy && Date() < deadline { try await Task.sleep(nanoseconds: 10_000_000) }
        precondition(!mergeModel.busy && mergeModel.error == nil && mergeModel.target == target && mergeModel.revision == preset)
    }

    let staleMergeCount=merges.count,capturedReferences=log.entries[0].references.map(\.name)
    _ = try await repo.run(["update-ref", "refs/tags/integration-tag", revisions.last!.hash])
    coordinator.mergeRevision(); try await wait()
    precondition(merges.count==staleMergeCount && log.error?.contains("reference changed")==true,"Moved captured Merge reference silently selected another label/hash")
    precondition(log.entries[0].references.map(\.name)==capturedReferences,"Ref validation silently replaced the displayed reference snapshot")
    // A fresh request can use a different preferred reference only after the
    // displayed row has refreshed, matching source first-reference precedence.
    let refreshedReferences=try await repo.history(options:historyOptions)
    guard let refreshedEntry=refreshedReferences.first(where:{$0.hash==revisions[0].hash}) else {preconditionFailure("Refreshed Merge row disappeared")}
    precondition(refreshedEntry.references.first?.name=="refs/heads/main" && !refreshedEntry.references.contains(where:{$0.name=="refs/tags/integration-tag"}))
    log.entries[0].references=refreshedEntry.references;coordinator.menuNeedsUpdate(menu)
    coordinator.mergeRevision();try await wait()
    precondition(log.error==nil && merges.count==staleMergeCount+1 && merges.last=="refs/heads/main","Refreshed Merge did not use its fresh preferred reference")
    // Unlabelled entries still use their captured commit hash directly.
    log.selected = [revisions.last!.hash];precondition(log.revision?.references.isEmpty==true)
    log.requestIntegration(.merge);try await wait();precondition(log.error==nil && merges.last==revisions.last!.hash)
    log.requestIntegration(.rebase); try await wait(); precondition(rebases.last == revisions.last!.hash)
    log.selected = [revisions[0].hash, revisions[2].hash]; precondition(!log.integrationAvailable)
    log.selected = [revisions[0].hash]; log.entries[0].isHead = true; precondition(!log.integrationAvailable); log.entries[0].isHead = false
    log.bare = true; precondition(!log.canIntegrate(.merge)); log.bare = false
    log.mergeActive = true; precondition(!log.canIntegrate(.rebase)); log.mergeActive = false
    _ = try await repo.run(["update-ref", "refs/stash", revisions[0].hash])
    let stashRows = try await repo.history(options: historyOptions)
    log.entries[0].references = stashRows.first { $0.hash == revisions[0].hash }!.references
    precondition(!log.integrationAvailable); log.entries[0].references = []
    _ = try await repo.run(["update-ref", "-d", "refs/stash"])
    let count = merges.count; log.requestIntegration(.merge); log.selected = [revisions[2].hash]; try await wait(); precondition(merges.count == count)
    log.selected = [head.hash]; log.requestIntegration(.merge); try await wait(); precondition(log.error?.contains("already HEAD") == true && merges.count == count); log.error = nil
    _ = try await repo.run(["merge", "--no-commit", "--no-ff", "side"])
    log.selected = [revisions[0].hash]; log.requestIntegration(.rebase); try await wait(); precondition(log.error?.contains("active Merge or Rebase") == true); log.error = nil
    _ = try await repo.run(["merge", "--abort"])
    var plan = try await repo.cherryPickPlan(revisions: [revisions[2].hash]); plan.entries[0].action = .edit
    let paused = try await repo.startRebase(plan, editorExecutable: editor, fromLog: true); precondition(paused.state.active)
    log.requestIntegration(.merge); try await wait(); precondition(log.error?.contains("active Merge or Rebase") == true); log.error = nil
    let recovered = RebaseWindowModel(repository: repo, access: nil); recovered.load(); try await settle(recovered)
    precondition(!recovered.completionFromLog) // Cherry Pick origin is deliberately not a normal Log Rebase.
    _ = try await repo.abortRebase()
    var settings = RebaseOptions(); settings.branch = "target"; settings.upstream = "side"
    var normal = try await repo.rebasePlan(settings); precondition(!normal.entries.isEmpty, "Normal Log-origin fixture has no replay entries"); normal.entries[0].action = .edit
    let logPause = try await repo.startRebase(normal, editorExecutable: editor, fromLog: true); precondition(logPause.state.active)
    let logOrigin = RebaseWindowModel(repository: repo, access: nil); logOrigin.editorExecutable = editor; logOrigin.load(); try await settle(logOrigin)
    precondition(logOrigin.completionFromLog && !logOrigin.completionAfterFetch)
    logOrigin.execute("continue"); try await settle(logOrigin)
    precondition(logOrigin.finished && logOrigin.completedSuccessfully && logOrigin.completionActions.isEmpty)
    _ = try await repo.run(["reset", "--hard", head.hash])
    let after = try await repo.rebaseCommit("HEAD"), afterIndex = try await repo.run(["ls-files", "--stage", "-z"]).stdout
    precondition(after.hash == head.hash && afterIndex == index)
    _ = try await repo.run(["tag", "-d", "integration-tag"])
    print("Actual native Log integration: original menu titles/icons/selectors, Merge/tag and Rebase/local-branch presets, moved-ref refusal/refreshed first-reference Merge and unlabelled hash fallback, native Merge model preset, stale/multiple/HEAD/stash/bare/busy-state guards, fresh active Merge/Rebase rejection and unchanged HEAD/index passed. Handoffs injected.")
}

@MainActor func verifyNativeRebaseMenus(_ repo: GitRepository, editor: URL?, revisions: [LogEntry]) async throws {
    let model = RebaseWindowModel(repository: repo, access: nil); defer {model.retire()}; model.editorExecutable = editor; model.load(cherryPick: revisions.map(\.hash)); try await settle(model)
    let log = model.revisionMenuLog, one = Set([revisions[0].hash]), pair = Set([revisions[1].hash, revisions[2].hash])
    let board = NSPasteboard(name: .init("org.turtlegit.qa.rebase." + UUID().uuidString)); log.clipboard = board; defer { board.releaseGlobally() }
    var compared: [(ComparisonRevision, ComparisonRevision)] = [], routed: [String] = [], patch: FormatPatchPreset?, diff: Data?, alternate = false, noteChanged = false
    log.onCompare = { compared.append(($0, $1)) }; model.onShowRevisionLog = { routed.append("log " + $0) }; log.onBrowseRepository = { routed.append("browse " + $0) }
    log.onCreateReference = { routed.append(($0 ? "tag " : "branch ") + $1) }; log.onPush = { routed.append("push " + $0) }; log.onFormatPatch = { patch = $0 }
    log.onUnifiedDiff = { diff = $0; alternate = $1 }; log.onRevisionChanged = { _ in noteChanged = true }
    for command in RebaseRevisionCommand.allCases { precondition(command.icon.contextImage() != nil) }
    let excluded = ["Reset current branch to this…", "Switch/Checkout to this…", "Revert change by this commit", "Cherry Pick this commit…"]
    precondition(!RebaseRevisionCommand.allCases.contains { excluded.contains($0.rawValue) })
    let host = NSHostingView(rootView: RebaseDialog(model: model)); host.frame = NSRect(x: 0, y: 0, width: 1040, height: 720); host.layoutSubtreeIfNeeded(); precondition(host.fittingSize.width > 0)
    @MainActor func menuReady(_ phase:String, for owner:RebaseWindowModel? = nil) async throws {
        let target=owner ?? model
        let deadline=Date().addingTimeInterval(30)
        while (!target.revisionMenuAvailable || target.loadingColumnMetadata || target.pendingBatchWorkers>0) && Date()<deadline {try await Task.sleep(nanoseconds:10_000_000)}
        precondition(target.revisionMenuAvailable && !target.loadingColumnMetadata && target.pendingBatchWorkers==0,
            "Rebase menu admission did not settle: phase=\(phase), busy=\(target.busy), columns=\(target.loadingColumnMetadata), workers=\(target.pendingBatchWorkers), error=\(target.error ?? "none")")
    }
    try await menuReady("initial reference catalog")
    let pushRow = model.revisionHistoryCommit(revisions[0])
    precondition(pushRow.hash == revisions[0].hash)
    let initialBranch=pushRow.references.first {$0.kind == .localBranch}
    let initialTag=pushRow.references.first {$0.kind == .tag || $0.kind == .annotatedTag}
    let initialLabel=initialBranch?.name ?? initialTag?.name
    let ordinaryPushVisible=initialLabel != nil
    let initialPushTarget=initialLabel.map {$0.hasSuffix("^{}") ? String($0.dropLast(3)):$0} ?? pushRow.hash
    // GitLogListBase2207: ordinary Push requires a local branch/tag label;
    // only the extended menu exposes an otherwise unlabelled commit hash.
    for command in [RebaseRevisionCommand.log, .browse, .branch, .tag] { model.performRevisionMenu(command, ids: one) }
    let beforeOrdinaryPush=routed
    precondition(model.canPerformRevisionMenu(.push,ids:one)==ordinaryPushVisible && model.canPerformRevisionMenu(.push,ids:one,extended:true))
    if ordinaryPushVisible { model.performRevisionMenu(.push,ids:one) }
    else {
        model.performRevisionMenu(.push,ids:one)
        precondition(routed==beforeOrdinaryPush,"Ordinary unlabelled Push bypassed visibility")
        model.performRevisionMenu(.push,ids:one,alternate:true)
    }
    let expectedRoutes = ["log ", "browse ", "branch ", "tag "].map { $0 + pushRow.hash } + ["push "+initialPushTarget]
    precondition(routed.count == expectedRoutes.count && zip(routed,expectedRoutes).allSatisfy { pair in pair.0.utf8.elementsEqual(pair.1.utf8) }, "Rebase row handoff order/targets changed: expected=\(expectedRoutes), actual=\(routed)")
    // Create only uniquely named private labels, reload the real owned catalog,
    // and independently assert the pinned branch-before-tag-before-hash order
    // (GitLogListAction ID_PUSH965). No target helper computes these expectations.
    let pushSuffix="native-menu-雪-"+UUID().uuidString
    let privateBranch="refs/heads/"+pushSuffix,privateTag="refs/tags/"+pushSuffix
    let beforePushRefs=try await repo.run(["for-each-ref","--format=%(refname) %(objectname)"]).stdout
    let beforePushHead=try await repo.run(["rev-parse","HEAD"]).stdout
    let beforePushIndex=try await repo.run(["ls-files","--stage","-z"]).stdout
    // An existing history row can legitimately be labelled main. Author a new
    // unreachable commit object instead; commit-tree changes no ref or index.
    let pushParent=String(decoding:beforePushHead,as:UTF8.self).trimmingCharacters(in:.newlines)
    let pushHash=try await repo.run(["commit-tree",pushParent+"^{tree}","-p",pushParent],input:Data((pushSuffix+"\n").utf8)).text.trimmingCharacters(in:.newlines)
    precondition(pushHash != pushParent && !pushHash.isEmpty)
    let pushModel=RebaseWindowModel(repository:repo,access:nil);defer{pushModel.retire()}
    pushModel.editorExecutable=editor;pushModel.load(cherryPick:[pushHash]);try await settle(pushModel)
    try await menuReady("dedicated Push object catalog",for:pushModel)
    precondition(pushModel.entries.count==1 && pushModel.entries[0].commit.hash.utf8.elementsEqual(pushHash.utf8))
    let pushIDs=Set([pushModel.entries[0].id])
    pushModel.selection=pushIDs;try await menuReady("captured unlabelled popup",for:pushModel)
    precondition(pushModel.revisionHistoryCommit(pushModel.entries[0].commit).references.isEmpty,"New private commit unexpectedly acquired a reference")
    var pushDeliveries:[String]=[];pushModel.revisionMenuLog.onPush={pushDeliveries.append($0)}
    precondition(!pushModel.canPerformRevisionMenu(.push,ids:pushIDs) && pushModel.canPerformRevisionMenu(.push,ids:pushIDs,extended:true))
    pushModel.performRevisionMenu(.push,ids:pushIDs);precondition(pushDeliveries.isEmpty)
    pushModel.performRevisionMenu(.push,ids:pushIDs,alternate:true)
    precondition(pushDeliveries.count==1 && pushDeliveries[0].utf8.elementsEqual(pushHash.utf8),"Extended unlabelled private Push lost exact commit hash")
    let oldPushPopup=pushModel.captureRevisionMenu(pushIDs)!
    @MainActor func refreshPushLabels(_ expected:[String],_ phase:String) async throws {
        pushModel.refreshRevisionHistoryContext();try await menuReady(phase,for:pushModel)
        let actual=pushModel.revisionHistoryCommit(pushModel.entries[0].commit).references.map(\.name)
        let order: (String,String)->Bool = {$0.utf8.lexicographicallyPrecedes($1.utf8)}
        precondition(actual.map{Data($0.utf8)}.sorted(by:{$0.lexicographicallyPrecedes($1)}) == expected.sorted(by:order).map{Data($0.utf8)},
            "Private Push catalog mismatch: phase=\(phase), expected=\(expected), actual=\(actual)")
    }
    do {
        let absent=String(repeating:"0",count:pushHash.count)
        _ = try await repo.run(["update-ref",privateTag,pushHash,absent])
        _ = try await repo.run(["update-ref",privateBranch,pushHash,absent])
        try await refreshPushLabels([privateBranch,privateTag],"branch and tag labels")
        precondition(!oldPushPopup(),"A retained unlabelled popup survived a real reference-catalog replacement")
        let branchCount=pushDeliveries.count,freshPush=pushModel.captureRevisionMenu(pushIDs)!
        precondition(pushModel.canPerformRevisionMenu(.push,ids:pushIDs) && freshPush() && !freshPush())
        pushModel.performRevisionMenu(.push,ids:pushIDs)
        precondition(pushDeliveries.count==branchCount+1 && pushDeliveries.last!.utf8.elementsEqual(privateBranch.utf8),"Ordinary labelled Push lost exact branch priority")
        _ = try await repo.run(["update-ref","-d",privateBranch,pushHash])
        try await refreshPushLabels([privateTag],"tag-only label")
        let tagCount=pushDeliveries.count
        precondition(pushModel.canPerformRevisionMenu(.push,ids:pushIDs))
        pushModel.performRevisionMenu(.push,ids:pushIDs)
        precondition(pushDeliveries.count==tagCount+1 && pushDeliveries.last!.utf8.elementsEqual(privateTag.utf8),"Ordinary labelled Push lost exact tag fallback")
        _ = try await repo.run(["update-ref","-d",privateTag,pushHash])
        try await refreshPushLabels([],"private label removal")
        let hashCount=pushDeliveries.count
        precondition(!pushModel.canPerformRevisionMenu(.push,ids:pushIDs) && pushModel.canPerformRevisionMenu(.push,ids:pushIDs,extended:true))
        pushModel.performRevisionMenu(.push,ids:pushIDs);precondition(pushDeliveries.count==hashCount)
        pushModel.performRevisionMenu(.push,ids:pushIDs,alternate:true)
        precondition(pushDeliveries.count==hashCount+1 && pushDeliveries.last!.utf8.elementsEqual(pushHash.utf8),"Extended Push lost exact unlabelled hash fallback")
        let expectedPushDeliveries=[pushHash,privateBranch,privateTag,pushHash]
        precondition(pushDeliveries.count==expectedPushDeliveries.count && zip(pushDeliveries,expectedPushDeliveries).allSatisfy {pair in pair.0.utf8.elementsEqual(pair.1.utf8)},"Controlled Push callback order/literal targets changed")
    } catch {
        _ = try? await repo.run(["update-ref","-d",privateBranch,pushHash])
        _ = try? await repo.run(["update-ref","-d",privateTag,pushHash])
        throw error
    }
    let afterPushRefs=try await repo.run(["for-each-ref","--format=%(refname) %(objectname)"]).stdout
    let afterPushHead=try await repo.run(["rev-parse","HEAD"]).stdout
    let afterPushIndex=try await repo.run(["ls-files","--stage","-z"]).stdout
    precondition(afterPushRefs==beforePushRefs && afterPushHead==beforePushHead && afterPushIndex==beforePushIndex,"Push fixture labels/callbacks changed refs/HEAD/index after exact cleanup")
    model.performRevisionMenu(.compare, ids: one); precondition(compared.last?.0 == .revision(revisions[0].parents[0]) && compared.last?.1 == .revision(revisions[0].hash))
    model.performRevisionMenu(.workingTree, ids: one); precondition(compared.last?.0 == .revision(revisions[0].hash) && compared.last?.1 == .workingTree)
    model.performRevisionMenu(.compare, ids: pair); precondition(compared.last?.0 == .revision(revisions[2].hash) && compared.last?.1 == .revision(revisions[1].hash))
    precondition(!model.canPerformRevisionMenu(.workingTree, ids: pair) && !model.canPerformRevisionMenu(.branch, ids: pair))
    log.bare = true; precondition(!model.canPerformRevisionMenu(.workingTree, ids: one)); log.bare = false
    let root = revisions.last!, rootID = Set([root.hash])
    model.performRevisionMenu(.compare, ids: rootID); precondition(compared.last?.0 == .emptyTree && compared.last?.1 == .revision(root.hash))
    model.performRevisionMenu(.unified, ids: rootID, alternate: true)
    let diffDeadline = Date().addingTimeInterval(30)
    while log.busy && Date() < diffDeadline { try await Task.sleep(nanoseconds: 10_000_000) }
    precondition(!log.busy && log.error == nil && alternate && String(decoding: diff!, as: UTF8.self).contains("base.txt"))
    for (command, expected) in [(RebaseRevisionCommand.hashes, root.hash), (.authors, root.author + " <" + root.email + ">"), (.authorNames, root.author), (.authorEmails, root.email), (.subjects, root.subject), (.messages, root.message)] {
        model.performRevisionMenu(command, ids: rootID); precondition(board.string(forType: .string) == expected)
    }
    model.performRevisionMenu(.details, ids: rootID)
    let clipboardDeadline = Date().addingTimeInterval(30)
    while log.copyingDetails && Date() < clipboardDeadline { try await Task.sleep(nanoseconds: 10_000_000) }
    precondition(!log.copyingDetails && log.error == nil && board.string(forType: .string)!.contains("base.txt"))
    let before = try await repo.rebaseCommit("HEAD"), index = try await repo.run(["ls-files", "--stage", "-z"]).stdout
    model.performRevisionMenu(.notes, ids: rootID)
    let noteDeadline = Date().addingTimeInterval(30)
    while log.loadingNote && Date() < noteDeadline { try await Task.sleep(nanoseconds: 10_000_000) }
    precondition(!log.loadingNote && log.error == nil && log.noteRequest != nil)
    log.noteText = "Native Rebase menu note 雪"; log.saveNote()
    let saveDeadline = Date().addingTimeInterval(30)
    while (log.savingNote || !noteChanged) && Date() < saveDeadline { try await Task.sleep(nanoseconds: 10_000_000) }
    let stored = try await repo.editableCommitNote(revision: root.hash), after = try await repo.rebaseCommit("HEAD"), afterIndex = try await repo.run(["ls-files", "--stage", "-z"]).stdout
    precondition(log.noteError == nil && log.noteRequest == nil && noteChanged && stored.text.contains("Native Rebase menu note 雪") && after.hash == before.hash && afterIndex == index)
    for exact in ["\n # literal note 雪  \n\n", ""] {
        _ = try await repo.saveCommitNote(stored, text: exact)
        let reloaded = try await repo.editableCommitNote(revision: root.hash)
        precondition(reloaded.text == exact)
    }
    let routeCount = routed.count; model.busy = true; model.performRevisionMenu(.branch, ids: one); precondition(routed.count == routeCount); model.busy = false
    model.performRevisionMenu(.branch, ids: ["missing-row"]); precondition(routed.count == routeCount)
    log.busy = true; precondition(!model.canPerformRevisionMenu(.hashes, ids: one)); log.busy = false
    let noncontiguous = Set([revisions[0].hash, revisions[2].hash, revisions[3].hash]); precondition(model.revisionMenuPatchPreset(noncontiguous) == nil)
    let contiguous = Set(revisions.prefix(3).map(\.hash)); model.performRevisionMenu(.patch, ids: contiguous)
    precondition(patch?.selection == .range(from: revisions[2].hash + "~1", to: revisions[0].hash))
    model.addCommits([root.hash]); try await settle(model)
    let duplicate = Set([root.hash, root.hash + ":1"]); precondition(model.revisionMenuRows(duplicate).count == 2)
    model.performRevisionMenu(.compare, ids: duplicate); precondition(compared.last?.0 == .revision(root.hash) && compared.last?.1 == .revision(root.hash))
    model.performRevisionMenu(.hashes, ids: duplicate); precondition(board.string(forType: .string) == root.hash + "\n" + root.hash)
    _ = try await repo.run(["checkout", "main"]); _ = try await repo.run(["commit", "--allow-empty", "-m", "Native menu active Edit"])
    let edit = try await repo.rebaseCommit("HEAD"); _ = try await repo.run(["checkout", "target"])
    let active = RebaseWindowModel(repository: repo, access: nil); defer {active.retire()}; active.editorExecutable = editor; active.load(cherryPick: [edit.hash]); try await settle(active); active.setAction(.edit, ids: [edit.hash]); active.request("start"); try await settle(active)
    active.revisionMenuLog.onCompare = { compared.append(($0, $1)) }
    precondition(active.active && !active.editable && active.canPerformRevisionMenu(.compare, ids: [edit.hash]))
    active.performRevisionMenu(.compare, ids: [edit.hash]); precondition(compared.last?.1 == .revision(edit.hash)); active.execute("abort"); try await settle(active)
    let progress = RebaseWindowModel(repository: repo, access: nil); defer {progress.retire()}; progress.editorExecutable = editor
    progress.load(cherryPick: [edit.hash]); try await settle(progress)
    progress.addCommits([edit.hash, edit.hash]); try await settle(progress)
    let progressIDs = progress.plan!.entries.map(\.id)
    progress.setAction(.skip, ids: [progressIDs[1]]); progress.setAction(.edit, ids: [progressIDs[2]])
    progress.request("start"); try await settle(progress)
    precondition(progress.active && progress.replayRows.map(\.id) == progressIDs)
    precondition(progress.replayRows.map(\.progress) == [.completed, .completed, .current])
    precondition(progress.replayRows.map(\.action) == [.pick, .skip, .edit])
    let reopened = RebaseWindowModel(repository: repo, access: nil); reopened.editorExecutable = editor
    reopened.load(); try await settle(reopened)
    precondition(reopened.entries.map(\.id) == progressIDs.reversed().map { $0 })
    precondition(reopened.replayRows.map(\.progress) == [.completed, .completed, .current])
    precondition(reopened.replayRows.map { reopened.entryNumber($0) } == [1, 2, 3])
    reopened.revisionMenuLog.clipboard = board; reopened.performRevisionMenu(.hashes, ids: [progressIDs[0]])
    precondition(board.string(forType: .string) == edit.hash)
    let progressHost = NSHostingView(rootView: RebaseDialog(model: reopened)); progressHost.frame = NSRect(x: 0, y: 0, width: 1040, height: 720)
    precondition(progressHost.fittingSize.width > 0)
    reopened.execute("continue"); try await settle(reopened)
    precondition(reopened.finished && !reopened.active && reopened.entries.count == 3)
    precondition(reopened.replayRows.allSatisfy { $0.progress == .completed })
    let skipLast = RebaseWindowModel(repository: repo, access: nil); defer {skipLast.retire()}; skipLast.editorExecutable = editor
    skipLast.load(cherryPick: [edit.hash]); try await settle(skipLast); skipLast.setAction(.edit, ids: [edit.hash])
    skipLast.execute("start"); try await settle(skipLast); precondition(skipLast.active)
    skipLast.execute("skip"); try await settle(skipLast)
    precondition(skipLast.finished && skipLast.entries.count == 1 && skipLast.entries[0].action == .skip && skipLast.entries[0].progress == .completed)
    let completed = RebaseWindowModel(repository: repo, access: nil); defer {completed.retire()}; completed.editorExecutable = editor
    var completionRoutes: [String] = [], completionClosed = 0, mailPreset: FormatPatchPreset?
    completed.close = { completionClosed += 1 }
    completed.onCompletedLog = { completionRoutes.append("log") }
    completed.onCompletedPush = { completionRoutes.append("push:" + $0) }
    completed.onCompletedMail = { mailPreset = $0; completionRoutes.append("mail") }
    completed.load(upstream: "main"); try await settle(completed)
    precondition(completed.completionActions.isEmpty && !completed.canPerformCompletionAction(.log))
    completed.execute("start"); try await settle(completed)
    precondition(completed.finished && completed.completedSuccessfully && completed.completionActions == [.log, .restart])
    let completionHead = try await repo.rebaseCommit("HEAD"), completionIndex = try await repo.run(["ls-files", "--stage", "-z"]).stdout
    completed.performCompletionAction(.log); precondition(completionRoutes == ["log"] && completionClosed == 1)
    completed.completionAfterFetch = true
    precondition(completed.completionActions == [.log, .push, .mail, .rebase])
    completed.busy = true; completed.performCompletionAction(.push); precondition(completionRoutes.count == 1); completed.busy = false
    completed.performCompletionAction(.push); precondition(completionRoutes.last == "push:HEAD" && completionClosed == 2)
    completed.performCompletionAction(.mail); precondition(completionRoutes.last == "mail" && completionClosed == 3)
    precondition(mailPreset?.selection == .range(from: completed.options.upstream, to: completed.options.branch))
    let patchController = FormatPatchWindowController(repository: repo, access: nil, preset: mailPreset, sendMail: true)
    defer {patchController.close()}; patchController.window?.alphaValue = 0
    precondition(patchController.model.sendMail && patchController.model.mode == .from)
    let patchDeadline = Date().addingTimeInterval(30)
    while patchController.model.busy && Date() < patchDeadline { try await Task.sleep(nanoseconds: 10_000_000) }
    patchController.close()
    let completionAfter = try await repo.rebaseCommit("HEAD"), completionAfterIndex = try await repo.run(["ls-files", "--stage", "-z"]).stdout
    precondition(completionAfter.hash == completionHead.hash && completionAfterIndex == completionIndex)
    for action in RebaseCompletionAction.allCases { precondition(action.icon.contextImage() != nil) }
    completed.completedSuccessfully = false; completed.performCompletionAction(.mail); precondition(completionRoutes.count == 3 && completed.completionActions.isEmpty)
    completed.completedSuccessfully = true; completed.performCompletionAction(.rebase); try await settle(completed)
    precondition(!completed.finished && !completed.completedSuccessfully && completed.options.upstream == "main")
    completed.finished = true; completed.completedSuccessfully = true; completed.completionAfterFetch = false
    completed.performCompletionAction(.restart); try await settle(completed)
    precondition(!completed.finished && !completed.completedSuccessfully)
    precondition(skipLast.completionActions.isEmpty) // Cherry Pick does not add upstream's Rebase-only buttons.
    _ = try await repo.run(["commit", "--allow-empty", "-m", "Native completion context recovery"])
    let contextCommit = try await repo.rebaseCommit("HEAD")
    let contextModel = RebaseWindowModel(repository: repo, access: nil); defer {contextModel.retire()}; contextModel.editorExecutable = editor
    @MainActor func contextReceipt(_ target:RebaseWindowModel)->String {
        let phase="active=\(target.active), finished=\(target.finished), success=\(target.completedSuccessfully), busy=\(target.busy), workers=\(target.pendingBatchWorkers), error=\(target.error ?? "none")"
        let flags="afterFetch=\(target.completionAfterFetch), autoStart=\(target.completionAutoStart), ontoEnabled=\(target.ontoEnabled), force=\(target.options.force)"
        let targets="branch=\(target.options.branch), upstream=\(target.options.upstream), onto=\(target.options.onto), stopped=\(target.state?.stoppedEntryID ?? "none")"
        return [phase,flags,targets,"session=\(String(describing:target.state?.session))"].joined(separator:"; ")
    }
    contextModel.load(upstream: "main"); try await settle(contextModel)
    contextModel.ontoEnabled = true; contextModel.options.onto = "main"; contextModel.options.force = true; contextModel.reloadPlan(); try await settle(contextModel)
    let contextPlanDeadline = Date().addingTimeInterval(30)
    while contextModel.plan == nil && Date() < contextPlanDeadline { try await Task.sleep(nanoseconds: 10_000_000) }
    precondition(contextModel.plan != nil && contextModel.canStart, contextModel.error ?? "Context fixture plan did not load")
    try await menuReady("context plan before accepted intent",for:contextModel)
    contextModel.setAction(.edit, ids: [contextCommit.hash]); let originalOptions = contextModel.options
    // load(autoStart:false) deliberately leaves the plan editable and resets
    // that invocation flag. Capture the intended after-Fetch session only after
    // the final load/plan setup, without triggering a premature automatic Start.
    contextModel.completionAfterFetch = true; contextModel.completionAutoStart = true
    precondition(!contextModel.active && contextModel.canStart && contextModel.plan?.entries.first(where:{$0.id==contextCommit.hash})?.action == .edit,
        "Context Edit plan was not accepted before Start: "+contextReceipt(contextModel))
    contextModel.execute("start"); try await settle(contextModel)
    precondition(contextModel.active && contextModel.state?.isEditPause == true && contextModel.state?.stoppedEntryID == contextCommit.hash,
        "Context Start did not retain the exact Edit occurrence: "+contextReceipt(contextModel))
    guard let acceptedContext=contextModel.state?.session else {preconditionFailure("Context session metadata missing: "+contextReceipt(contextModel))}
    precondition(acceptedContext.afterFetch && acceptedContext.autoStart && acceptedContext.branch == originalOptions.branch && acceptedContext.upstream == "main" && acceptedContext.onto == "main" && acceptedContext.force,
        "Accepted context metadata differs from submitted flags/options: "+contextReceipt(contextModel))
    precondition(acceptedContext.preserveMerges == originalOptions.preserveMerges && acceptedContext.addCherryPickedFrom == originalOptions.addCherryPickedFrom)
    let restored = RebaseWindowModel(repository: GitRepository(root: repo.root, executable: repo.executable), access: nil); defer {restored.retire()}; restored.editorExecutable = editor
    var restoredCloses=0;restored.close={restoredCloses += 1}
    restored.load(); try await settle(restored)
    try await menuReady("reopened captured session",for:restored)
    precondition(restored.active && restored.completionAfterFetch && restored.completionAutoStart && restored.ontoEnabled && restored.options.force,
        "Reopened context flags differ: "+contextReceipt(restored))
    precondition(restored.options.branch == originalOptions.branch && restored.options.upstream == "main" && restored.options.onto == "main",
        "Reopened context targets differ: "+contextReceipt(restored))
    precondition(restored.state?.isEditPause == true && restored.state?.stoppedEntryID == contextCommit.hash && restoredCloses==0,
        "Reopened context lost the accepted Edit or closed prematurely: "+contextReceipt(restored))
    restored.execute("continue"); try await settle(restored)
    try await menuReady("automatic context completion",for:restored)
    precondition(restored.finished && restored.completedSuccessfully && restored.completionActions == [.log, .push, .mail, .rebase] && restoredCloses==1,
        "Restored auto-start session did not complete/close exactly once: "+contextReceipt(restored))
    restored.performCompletionAction(.rebase); try await settle(restored)
    try await menuReady("Rebase completion handoff",for:restored)
    precondition(restored.options.upstream == "main" && restored.completionAfterFetch && restored.completionAutoStart && !restored.finished && restoredCloses==1,
        "Rebase completion lost its exact refreshed context/owner: "+contextReceipt(restored))
    print("Actual native session context: after-Fetch/auto-start, branch/upstream/onto, reopened Edit, successful completion commands and restarted chooser recovered from Git metadata passed.")
    print("Actual native Rebase completion: successful direct/after-Fetch commands, busy/unsuccessful/Cherry Pick guards, Log/Push/mail range handoffs, close ordering, mail-enabled native Format Patch controller, unchanged HEAD/index and restart/reset passed. Hidden views/windows; no mail sent.")
    print("Actual native replay rows: completed/current/pending occurrences, Pick/Skip/Edit actions, reopened ordering/numbering, completed-row clipboard inspection and finished retained list passed. Hidden hosted view.")
    print("Actual native Rebase row commands: original icons/allowed command policy, single/root/merge/two/duplicate revision comparisons, unified diff data and alternate handoff, Log/Browse/Branch/Tag/Push/Format Patch handoffs, isolated clipboard recipes/details, notes save/refresh without HEAD/index changes, busy/stale/bare guards, active Edit inspection and Abort passed. Hidden views; dialog/viewer handoffs injected.")
}
@MainActor func verifyListInteraction(_ repo: GitRepository, revisions: [String]) async throws {
    let model = RebaseWindowModel(repository: repo, access: nil)
    defer {model.retire()}
    model.load(cherryPick: revisions); try await settle(model)
    let original = model.entries.map(\.id), snapshot = model.plan!
    precondition(original.count == 4)
    model.selection = [original[1], original[2]]; model.move(up: true)
    precondition(model.entries.map(\.id) == [original[1], original[2], original[0], original[3]])
    model.move(up: false); precondition(model.entries.map(\.id) == original)
    model.selection = [original[0], original[2]]; model.move(up: false)
    precondition(model.entries.map(\.id) == [original[1], original[0], original[3], original[2]])
    model.move(up: true); precondition(model.entries.map(\.id) == original)
    model.selection = [original[0], original[2]]; model.move(up: true)
    precondition(model.entries.map(\.id) == original) // Boundary blocks the entire move.
    model.selection = [original[1], original[3]]; model.move(up: true, toEnd: true)
    precondition(model.entries.map(\.id) == [original[1], original[3], original[0], original[2]])
    model.move(up: false, toEnd: true)
    precondition(model.entries.map(\.id) == [original[0], original[2], original[1], original[3]])
    precondition(model.selection == [original[1], original[3]])
    model.plan = snapshot; model.selection = Set(original)
    model.cycleActions(); precondition(model.entries.allSatisfy { $0.action == .skip })
    model.cycleActions(); precondition(model.entries.allSatisfy { $0.action == .edit })
    model.cycleActions(); precondition(model.entries.dropLast().allSatisfy { $0.action == .squash } && model.entries.last?.action == .pick)
    model.cycleActions(); precondition(model.entries.dropLast().allSatisfy { $0.action == .pick } && model.entries.last?.action == .skip)
    model.plan = snapshot; model.selection = []
    let host = NSHostingView(rootView: RebaseDialog(model: model))
    let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1040, height: 720), styleMask: [.titled], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false; window.contentView = host
    defer { window.close() }
    host.layoutSubtreeIfNeeded()
    guard let table = findTable(host), let probe = findRebaseProbe(host) else { fatalError("Actual Rebase list/probe unavailable") }
    precondition(window.makeFirstResponder(table))
    table.selectRowIndexes(IndexSet([1, 2]), byExtendingSelection: false)
    func event(_ key: String, flags: NSEvent.ModifierFlags = [], number: Int? = nil) -> NSEvent {
        NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: flags, timestamp: 0, windowNumber: number ?? window.windowNumber, context: nil, characters: key, charactersIgnoringModifiers: key, isARepeat: false, keyCode: 0)!
    }
    precondition(probe.observe(event("s")) == nil)
    precondition(model.entries[1].action == .skip && model.entries[2].action == .skip && model.entries[0].action == .pick)
    precondition(probe.observe(event(" ")) == nil && model.entries[1].action == .edit)
    precondition(probe.observe(event("q")) == nil && model.entries[1].action == .squash)
    precondition(probe.observe(event("e")) == nil && model.entries[1].action == .edit)
    precondition(probe.observe(event("p")) == nil && model.entries[1].action == .pick)
    precondition(probe.observe(event("u", flags: .shift)) == nil)
    precondition(model.entries.map(\.id) == [original[1], original[2], original[0], original[3]])
    try await Task.sleep(nanoseconds: 100_000_000); host.layoutSubtreeIfNeeded()
    precondition(table.selectedRowIndexes == IndexSet([0, 1]) && model.selection == [original[1], original[2]])
    for flags: NSEvent.ModifierFlags in [.command, .control, .option] { precondition(probe.observe(event("s", flags: flags)) != nil) }
    precondition(probe.observe(event("s", number: 0)) != nil)
    precondition(probe.observe(event("z")) != nil)
    model.busy = true; precondition(probe.observe(event("s")) != nil); model.busy = false
    // Pinned RebaseDlg::SetControlEnable keeps choosing-mode action menu
    // bits, Up/Down and drag enabled with Preserve; only Add is disabled.
    // Exercise a real Preserve Rebase load, not an impossible Preserve+Cherry
    // Pick flag combination or a blanket keyboard refusal left from early porting.
    let unchangedHead=try await repo.run(["rev-parse","HEAD"]).stdout
    let unchangedIndex=try Data(contentsOf:repo.root.appendingPathComponent(".git/index"))
    model.load(upstream:revisions.last!,preserveMerges:true,force:true);try await settle(model)
    // Choose the captured merge tip through the ordinary branch-plan input;
    // the focused receiver starts on target, which has only one replay commit.
    // Force is an actual supported Rebase input: an ancestor upstream otherwise
    // makes this up-to-date branch hide its replay rows (model.entries).
    model.chooseBranch(revisions[0]);try await settle(model)
    var preserveTable:NSTableView?,preserveProbe:RebaseListInteraction.Probe?
    let preserveDeadline=Date().addingTimeInterval(30)
    repeat {
        host.layoutSubtreeIfNeeded();preserveTable=findTable(host);preserveProbe=findRebaseProbe(host)
        if model.editable && !model.loadingPlan && preserveTable?.numberOfRows == model.entries.count && preserveProbe?.model === model {break}
        try await Task.sleep(nanoseconds:10_000_000)
    } while Date()<preserveDeadline
    guard let preserveTable,let preserveProbe,model.editable,!model.loadingPlan,model.options.preserveMerges,model.options.force,!model.isCherryPick,
          preserveTable.numberOfRows == model.entries.count,model.entries.count>2 else {
        throw NSError(domain:"NativePreserveList",code:1,userInfo:[NSLocalizedDescriptionKey:"Preserve list not ready: entries=\(model.entries.count),nativeRows=\(String(describing:preserveTable?.numberOfRows)),editable=\(model.editable),loading=\(model.loadingPlan),preserve=\(model.options.preserveMerges),cherryPick=\(model.isCherryPick),error=\(String(describing:model.error))"])
    }
    precondition(window.makeFirstResponder(preserveTable))
    let preserveRows=Array(model.entries.indices.filter {$0 != model.entries.count-1 && model.entries[$0].commit.parents.count == 1}.prefix(2))
    precondition(!preserveRows.isEmpty && model.entries.contains{$0.commit.parents.count>1},"Preserve fixture needs a merge and an ordinary pending row")
    preserveTable.selectRowIndexes(IndexSet(preserveRows),byExtendingSelection:false)
    let preserveIDs=Set(preserveRows.map {model.entries[$0].id})
    func preserveAction(_ key:String,_ action:RebaseAction) {
        precondition(preserveProbe.observe(event(key)) == nil)
        precondition(model.selection==preserveIDs && model.entries.filter{preserveIDs.contains($0.id)}.allSatisfy{$0.action==action})
    }
    preserveAction("s",.skip);preserveAction("e",.edit);preserveAction("p",.pick)
    preserveAction(" ",.skip);preserveAction("q",.squash);preserveAction("p",.pick)
    precondition(!model.canAdd && model.canDragRows)
    let beforePreserveMove=model.entries.map(\.id)
    let moveUp=model.canMove(up:true,toEnd:true)
    precondition(model.canMove(up:moveUp,toEnd:true))
    precondition(preserveProbe.observe(event(moveUp ? "u":"d",flags:.shift)) == nil)
    let selectedPreserve=beforePreserveMove.filter{preserveIDs.contains($0)},otherPreserve=beforePreserveMove.filter{!preserveIDs.contains($0)}
    precondition(model.entries.map(\.id)==(moveUp ? selectedPreserve+otherPreserve:otherPreserve+selectedPreserve) && model.selection==preserveIDs)
    for flags:NSEvent.ModifierFlags in [.command,.control,.option] {precondition(preserveProbe.observe(event("s",flags:flags)) != nil)}
    precondition(preserveProbe.observe(event("s",number:0)) != nil)
    model.busy=true;precondition(preserveProbe.observe(event("s")) != nil);model.busy=false
    let preserveHead=try await repo.run(["rev-parse","HEAD"]).stdout,preserveIndex=try Data(contentsOf:repo.root.appendingPathComponent(".git/index"))
    precondition(preserveHead==unchangedHead && preserveIndex==unchangedIndex)
    let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 100, height: 25)); host.addSubview(field)
    precondition(window.makeFirstResponder(field)); precondition(preserveProbe.observe(event("s")) != nil)
    precondition(!window.isVisible)
    print("Actual Rebase list interaction: contiguous/noncontiguous moves, boundary no-op, stable end moves, selection IDs, action cycles, P/S/Q/E/Space/Shift-U, table focus and modifier/window/busy guards; actual Preserve Rebase load retains actions, movement and drag while disabling Add, with unchanged HEAD/index passed. Events injected; no displayed keyboard acceptance.")
}
@MainActor func verifyNativeLogRevertFlags(executable: URL) async throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent("turtlegit-log-flags-" + UUID().uuidString)
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: root) }
    let repo = GitRepository(root: root, executable: executable), path = "tracked 雪\n.txt"
    _ = try await repo.run(["init", "--initial-branch=main"])
    _ = try await repo.run(["config", "user.name", "Native QA"]); _ = try await repo.run(["config", "user.email", "native@example.invalid"])
    _ = try await repo.run(["config", "commit.gpgSign", "false"])
    try Data("base\n".utf8).write(to: root.appendingPathComponent(path))
    try Data("other\n".utf8).write(to: root.appendingPathComponent("other"))
    try await repo.stage([path, "other"]); _ = try await repo.commit(message: "base")
    let initial = try await repo.run(["rev-parse", "HEAD"]).text.trimmingCharacters(in: .newlines)
    _ = try await repo.run(["update-index", "--add", "--cacheinfo", "160000," + initial + ",module"])
    _ = try await repo.commit(message: "gitlink")
    let head = try await repo.run(["rev-parse", "HEAD"]).stdout
    try Data("working\n".utf8).write(to: root.appendingPathComponent(path))
    try Data("untracked\n".utf8).write(to: root.appendingPathComponent("untracked"))
    let preferencesName="TurtleGit-log-revert-flags-"+UUID().uuidString
    let preferences=UserDefaults(suiteName:preferencesName)!
    defer{preferences.removePersistentDomain(forName:preferencesName)}
    preferences.set(true,forKey:"RevertWithRecycleBin");preferences.set(false,forKey:"RevertRenamedFilesWithRecycleBin")
    var log = LogWindowModel(repository: repo, access: nil,labelDefaults:preferences); defer { log.invalidate() }
    let clipboard=NSPasteboard(name:.init("TurtleGit-log-flags-copy-"+UUID().uuidString))
    log.clipboard=clipboard
    defer { clipboard.releaseGlobally() }
    func until(_ condition: () -> Bool) async throws {
        let deadline = Date().addingTimeInterval(30)
        while !condition() && Date() < deadline { try await Task.sleep(nanoseconds: 10_000_000) }
        precondition(condition())
    }
    func refresh() async throws { log.reload(); try await until { !log.busy }; log.select([""]) }
    log.showUnversionedFiles = true; try await refresh()
    let index = try Data(contentsOf: root.appendingPathComponent(".git/index"))
    var revertRows:[StatusEntry]=[],revertPolicy:WorkingFileRevertPolicy?,revertQuestion:Bool?,revertCompletion:((Bool)->Void)?
    var changes=0
    func attachConsumers(_ model:LogWindowModel) {
        // Commit eligibility still needs its independent root consumer; direct
        // Revert retains its own captured-selection callback on each owner.
        model.onWorkingFiles={action,_ in precondition(action == .commit)}
        model.onWorkingRevert={rows,policy,needsQuestion,done in
            revertRows=rows;revertPolicy=policy;revertQuestion=needsQuestion;revertCompletion=done
            return{done(false)}
        }
        model.onRevisionChanged={_ in changes += 1}
    }
    attachConsumers(log)
    precondition(log.canWorkingFlag(.skipWorktree, ids: [path]) && log.canWorkingFlag(.assumeUnchanged, ids: [path]) && !log.canWorkingFlag(.clear, ids: [path]))
    precondition(!log.canWorkingFlag(.skipWorktree, ids: ["untracked"]))
    log.confirmWorkingFlags = { _ in false }; log.setWorkingFlag(.assumeUnchanged, ids: [path]); try await until { !log.busy }
    let declinedIndex = try Data(contentsOf: root.appendingPathComponent(".git/index")); precondition(declinedIndex == index && changes == 0)
    log.confirmWorkingFlags = { _ in true }
    log.setWorkingFlag(.assumeUnchanged, ids: [path]); try await until { !log.busy && log.workingIndexFiles.contains { $0.id == path && $0.assumeUnchanged } }
    precondition(log.files.contains { $0.path == path && log.fileStatus($0) == "Assume unchanged" } && !log.canWorkingFiles(.commit, ids: [path]) && log.canWorkingFlag(.clear, ids: [path]))
    let copyIndex = try Data(contentsOf: root.appendingPathComponent(".git/index"))
    log.copyFiles([path], information: .all)
    precondition(log.clipboard.string(forType: .string) == "Path\tExtension\tStatus\tLines added\tLines removed\n" + path + "\t.txt\tAssume unchanged\t–\t–\n")
    let copiedIndex = try Data(contentsOf: root.appendingPathComponent(".git/index"))
    precondition(copiedIndex == copyIndex && changes == 1)
    let copied = log.clipboard.string(forType: .string)
    log.busy = true; precondition(!log.canCopyFiles([path])); log.copyFiles([path], information: .names); log.busy = false
    precondition(log.clipboard.string(forType: .string) == copied)
    log.setWorkingFlag(.skipWorktree, ids: [path]); try await until { !log.busy && log.workingIndexFiles.contains { $0.id == path && $0.assumeUnchanged && $0.skipWorktree } }
    log.setWorkingFlag(.clear, ids: [path]); try await until { !log.busy && log.workingIndexFiles.contains { $0.id == path && !$0.assumeUnchanged && !$0.skipWorktree } }
    precondition(changes == 3 && log.canWorkingFiles(.commit, ids: [path]))
    let staged = try await repo.run(["show", ":" + path]).stdout
    let working = try Data(contentsOf: root.appendingPathComponent(path))
    precondition(staged == Data("base\n".utf8) && working == Data("working\n".utf8))
    // An independently flagged path invalidates the cached Skip menu.
    try await repo.setIndexFlags(.skipWorktree, paths: [path])
    log.setWorkingFlag(.skipWorktree, ids: [path]); try await until { !log.busy }; precondition(log.error != nil && changes == 3)
    log.error = nil; try await repo.setIndexFlags(.clear, paths: [path]); try await refresh()
    var gate: CheckedContinuation<Bool, Never>?
    log.confirmWorkingFlags = { _ in await withCheckedContinuation { gate = $0 } }
    log.setWorkingFlag(.assumeUnchanged, ids: [path]); try await until { gate != nil }
    log.select([String(decoding: head, as: UTF8.self).trimmingCharacters(in: .newlines)])
    gate?.resume(returning: true); gate = nil; try await until { !log.busy }; precondition(changes == 3)
    try await refresh(); log.setWorkingFlag(.assumeUnchanged, ids: [path]); try await until { gate != nil }
    log.invalidate(); gate?.resume(returning: true); gate = nil; try await until { !log.busy }; precondition(changes == 3 && log.isInvalidated)
    let closedClipboard = log.clipboard.string(forType: .string)
    precondition(!log.canCopyFiles([path])); log.copyFiles([path], information: .relativePaths)
    precondition(log.clipboard.string(forType: .string) == closedClipboard)
    // Retirement is permanent. Keep that owner for refusal assertions; the
    // remaining live gitlink/Revert checks need a freshly loaded successor.
    let retiredLog=log
    let retiredFiles=retiredLog.files
    retiredLog.reload();retiredLog.select([""])
    precondition(retiredLog.isInvalidated && !retiredLog.busy && retiredLog.files==retiredFiles && !retiredLog.canCopyFiles([path]))
    log=LogWindowModel(repository:repo,access:nil,labelDefaults:preferences)
    log.clipboard=clipboard;log.showUnversionedFiles=true;attachConsumers(log)
    try await repo.setIndexFlags(.skipWorktree, paths: ["module"]); try await refresh()
    precondition(!log.isInvalidated && log.selectedWorkingTree && retiredLog.isInvalidated && retiredLog.clipboard.string(forType:.string)==closedClipboard)
    precondition(log.files.contains { $0.path == "module" && $0.isSubmodule && log.fileStatus($0) == "Skip-worktree" })
    log.confirmWorkingFlags = { _ in true }; log.setWorkingFlag(.clear, ids: ["module"])
    try await until { !log.busy && log.workingIndexFiles.contains { $0.id == "module" && !$0.skipWorktree } }
    let directIndex=try Data(contentsOf:root.appendingPathComponent(".git/index")),directWork=try Data(contentsOf:root.appendingPathComponent(path)),directUnknown=try Data(contentsOf:root.appendingPathComponent("untracked"))
    let directReaders=LogWindowModel.activeWorkingCommandReads
    log.selectedFiles=[path,"untracked"];log.focusedChangedFile=path
    let expectedRevertPaths=log.fileTableRows.compactMap(\.file).filter{GitPathSet([path,"untracked"]).contains($0.id)}.map(\.path)
    log.requestWorkingFiles(.revert, ids: [path, "untracked"]);try await until{revertCompletion != nil}
    let revertPaths=revertRows.map(\.path)
    precondition(revertPaths == expectedRevertPaths && GitPathSet(revertPaths)==GitPathSet([path,"untracked"]) && revertRows.count==2)
    precondition(revertRows.contains{GitReferenceName.equal($0.path,path) && [$0.index,$0.worktree].contains("M")} && revertRows.contains{$0.path=="untracked" && $0.state == .untracked})
    precondition(revertPolicy == .init(recycle:true,recycleRenamedFiles:false) && revertQuestion == true && log.busy && LogWindowModel.activeWorkingCommandReads==directReaders+1)
    let finishDirect=revertCompletion;revertCompletion=nil;finishDirect?(false)
    try await until{!log.busy && LogWindowModel.activeWorkingCommandReads==directReaders}
    let directIndexAfter=try Data(contentsOf:root.appendingPathComponent(".git/index")),directWorkAfter=try Data(contentsOf:root.appendingPathComponent(path)),directUnknownAfter=try Data(contentsOf:root.appendingPathComponent("untracked"))
    precondition(directIndexAfter==directIndex && directWorkAfter==directWork && directUnknownAfter==directUnknown)
    // The independent shell planning dialog intentionally offers only eligible
    // versioned rows; it must not be inserted into the direct list callback.
    let chooser = RevertWindowModel(repository: repo, access: nil,preferences:preferences); chooser.setScope(revertPaths)
    try await until { !chooser.busy }; precondition(chooser.checked == [path])
    let progress = RevertProgressWindowModel(repository: repo, access: nil, entries: chooser.entries.filter { chooser.checked.contains($0.path) }, amend: false, againstHead: false, autoCloseSuccess: false,preferences:preferences)
    defer { for file in progress.trashedFiles { try? FileManager.default.removeItem(at: file) } }
    var completed = false; progress.onFinished = { _, ok in precondition(ok); completed = true; log.requestRepositoryRefresh() }
    progress.start(); try await until { completed && !log.busy && !log.files.contains { $0.path == path } }
    let restored = try Data(contentsOf: root.appendingPathComponent(path)), finalHead = try await repo.run(["rev-parse", "HEAD"]).stdout
    let unrelated = try Data(contentsOf: root.appendingPathComponent("untracked")), other = try Data(contentsOf: root.appendingPathComponent("other"))
    precondition(restored == Data("base\n".utf8) && finalHead == head && unrelated == Data("untracked\n".utf8) && other == Data("other\n".utf8))
    print("Native Log Revert/index flags: decline preserves index; actual assume/skip/clear cycles retain rows/status and Commit guard, unchanged blobs/work, fresh stale-menu refusal, confirmation selection/invalidation guards, permanently retired owner refusal and fresh successor flagged gitlink type, typed direct Revert captures the complete mixed selection/policy/question and holds its source until completion, declined direct request preserves bytes/index, independent scoped Revert chooser and actual progress restore only its checked path, refresh Log and preserve HEAD/untracked/other files passed. Confirmations/root callbacks injected; owned Trash files removed; no windows shown.")
}

@MainActor func verifyNativeLogSubmodule(executable: URL) async throws {
    let base = FileManager.default.temporaryDirectory.appendingPathComponent("turtlegit-log-submodule-" + UUID().uuidString)
    let root = base.appendingPathComponent("parent"), origin = base.appendingPathComponent("origin")
    for url in [root, origin] { try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true) }
    defer { try? FileManager.default.removeItem(at: base) }
    let repo = GitRepository(root: root, executable: executable), source = GitRepository(root: origin, executable: executable)
    // Preserve the selected logical runtime URL, as the app does. Finalized
    // App Store bundles relocate code while their Git/bin/git alias retains
    // the sibling shell helpers and templates used by submodule operations.
    precondition(repo.executable == executable && source.executable == executable, "Log submodule changed its selected engine")
    let runtime = executable.deletingLastPathComponent().deletingLastPathComponent()
    if runtime.lastPathComponent == "Git" {
        let expected = runtime.appendingPathComponent("libexec/git-core")
        precondition(GitRuntime.environment(executable: executable)["GIT_EXEC_PATH"] == expected.path, "Bundled Log submodule lost its logical helper environment")
        let actual = try await repo.run(["--exec-path"]).text.trimmingCharacters(in: .newlines)
        precondition(URL(fileURLWithPath: actual).resolvingSymlinksInPath() == expected.resolvingSymlinksInPath(), "Bundled Git did not receive its selected helper path")
        precondition(FileManager.default.isExecutableFile(atPath: expected.appendingPathComponent("git-submodule").path), "Selected bundled Git has no submodule helper")
        print("Log submodule selected runtime: \(executable.path); helper path: \(actual)")
    }
    for repository in [repo, source] {
        _ = try await repository.run(["init", "--initial-branch=main"])
        _ = try await repository.run(["config", "user.name", "Native QA"]); _ = try await repository.run(["config", "user.email", "native@example.invalid"])
        _ = try await repository.run(["config", "commit.gpgSign", "false"])
    }
    try Data("first\n".utf8).write(to: origin.appendingPathComponent("file")); try await source.stage(["file"]); _ = try await source.commit(message: "child first")
    let first = try await source.run(["rev-parse", "HEAD"]).text.trimmingCharacters(in: .newlines)
    let path = "module 雪 [*]", checkout = root.appendingPathComponent(path)
    _ = try await repo.run(["-c", "protocol.file.allow=always", "submodule", "add", "--", origin.path, path]); _ = try await repo.commit(message: "add child")
    let added = try await repo.run(["rev-parse", "HEAD"]).text.trimmingCharacters(in: .newlines)
    let child = GitRepository(root: checkout, executable: executable)
    let indexLocation = try await child.run(["rev-parse", "--git-path", "index"]).text.trimmingCharacters(in: .newlines)
    let childIndexURL = indexLocation.hasPrefix("/") ? URL(fileURLWithPath: indexLocation) : checkout.appendingPathComponent(indexLocation)
    _ = try await child.run(["config", "user.name", "Native QA"]); _ = try await child.run(["config", "user.email", "native@example.invalid"]); _ = try await child.run(["config", "commit.gpgSign", "false"])
    try Data("second\n".utf8).write(to: checkout.appendingPathComponent("file")); try await child.stage(["file"]); _ = try await child.commit(message: "child second")
    let second = try await child.run(["rev-parse", "HEAD"]).text.trimmingCharacters(in: .newlines)
    try await repo.stage([path]); _ = try await repo.commit(message: "advance child")
    let advanced = try await repo.run(["rev-parse", "HEAD"]).text.trimmingCharacters(in: .newlines)
    let preference = UserDefaults.standard.object(forKey: "LogSubmoduleShowRevision")
    defer { if let preference { UserDefaults.standard.set(preference, forKey: "LogSubmoduleShowRevision") } else { UserDefaults.standard.removeObject(forKey: "LogSubmoduleShowRevision") } }
    UserDefaults.standard.removeObject(forKey: "LogSubmoduleShowRevision")
    let log = LogWindowModel(repository: repo, access: nil); defer { log.invalidate() }
    func until(_ condition: () -> Bool, line: UInt = #line) async throws {
        let deadline = Date().addingTimeInterval(30)
        while !condition() && Date() < deadline { try await Task.sleep(nanoseconds: 10_000_000) }
        precondition(condition(), "Submodule fixture timeout at \(line): \(log.error ?? "none")")
    }
    var requests: [(URL, String?)] = [], parentLogs: [(String, String?)] = []
    log.onSubmoduleFileLog = { requests.append(($0, $1)) }; log.onFileLog = { parentLogs.append(($0, $1)) }
    log.reload(); try await until { !log.busy }; log.select([added]); try await until { log.files.contains { $0.path == path } }
    let parentIndex = try Data(contentsOf: root.appendingPathComponent(".git/index")), childIndex = try Data(contentsOf: childIndexURL)
    log.fileLog([path]); precondition(parentLogs.last?.0 == path && parentLogs.last?.1 == added)
    log.showSubmoduleFileLog([path]); try await until { !log.busy }
    precondition(requests.last?.0.path == checkout.path && requests.last?.1 == first, "Submodule request=\(String(describing: requests.last)), expected=\(checkout.path) @ \(first), error=\(log.error ?? "none")")
    let childLog = LogWindowModel(repository: child, access: nil); defer { childLog.invalidate() }
    childLog.endRevision = requests.last!.1; childLog.reload(); try await until { !childLog.busy }
    precondition(childLog.entries.contains { $0.hash == first } && !childLog.entries.contains { $0.hash == second })
    UserDefaults.standard.set(false, forKey: "LogSubmoduleShowRevision")
    log.showSubmoduleFileLog([path]); try await until { !log.busy }; precondition(requests.last?.1 == nil)
    UserDefaults.standard.removeObject(forKey: "LogSubmoduleShowRevision")
    let initialParentAfter = try Data(contentsOf: root.appendingPathComponent(".git/index")), initialChildAfter = try Data(contentsOf: childIndexURL)
    precondition(initialParentAfter == parentIndex && initialChildAfter == childIndex)
    // Working-row history follows child HEAD, independently of the staged gitlink.
    try Data("third\n".utf8).write(to: checkout.appendingPathComponent("file")); try await child.stage(["file"]); _ = try await child.commit(message: "child third")
    log.reload(); try await until { !log.busy }; log.select([""])
    precondition(log.canShowSubmoduleFileLog([path]))
    log.showSubmoduleFileLog([path]); try await until { !log.busy }; precondition(requests.last?.0.path == checkout.path && requests.last?.1 == nil)
    // A deleted historical gitlink can still show a retained child's general history.
    _ = try await repo.run(["rm", "--cached", "--", path]); _ = try await repo.commit(message: "delete gitlink, retain child")
    let deleted = try await repo.run(["rev-parse", "HEAD"]).text.trimmingCharacters(in: .newlines)
    log.reload(); try await until { !log.busy }; log.select([deleted]); try await until { log.files.contains { $0.path == path && $0.action.hasPrefix("D") } }
    log.showSubmoduleFileLog([path]); try await until { !log.busy }; precondition(requests.last?.1 == nil)
    // An unavailable historical hash refuses a pinned Log, while the preference can choose general history.
    let unavailable = String(repeating: "a", count: 40)
    _ = try await repo.run(["update-index", "--add", "--cacheinfo", "160000," + unavailable + "," + path]); _ = try await repo.commit(message: "unavailable gitlink")
    let missing = try await repo.run(["rev-parse", "HEAD"]).text.trimmingCharacters(in: .newlines)
    log.reload(); try await until { !log.busy }; log.select([missing]); try await until { log.files.contains { $0.path == path } }
    let count = requests.count
    log.error = nil; log.showSubmoduleFileLog([path]); try await until { !log.busy }
    precondition(log.error != nil && requests.count == count,"Unavailable child pin escaped Log: error=\(log.error ?? "none"), requests=\(requests.count), expected=\(count)")
    // Changed Files shares the same parent gitlink reader but owns its child
    // handoff independently. An existing parent gitlink is not proof that the
    // referenced object exists (or is a commit) in the initialized child.
    let changed = RevisionComparisonWindowModel(repository:repo,access:nil,from:.revision(deleted),to:.revision(missing),preferences:.standard)
    defer { changed.invalidate() }
    var comparedRequests:[(URL,String?)]=[]
    changed.onSubmoduleLog = { comparedRequests.append(($0,$1)) }
    changed.load(); try await until { !changed.busy && RevisionComparisonWindowModel.activeFileOperations == 0 }
    precondition(changed.error == nil && changed.visibleFiles.contains { $0.path == path && $0.isSubmodule })
    changed.logSubmodules([path]); try await until { !changed.busy && RevisionComparisonWindowModel.activeFileOperations == 0 }
    precondition(changed.error != nil && comparedRequests.isEmpty,"Changed Files dispatched unavailable child pin: \(changed.error ?? "none")")
    UserDefaults.standard.set(false, forKey: "LogSubmoduleShowRevision")
    log.error = nil; log.showSubmoduleFileLog([path]); try await until { !log.busy }; precondition(requests.count == count + 1 && requests.last?.1 == nil)
    changed.error = nil; changed.logSubmodules([path]); try await until { !changed.busy && RevisionComparisonWindowModel.activeFileOperations == 0 }
    precondition(changed.error == nil && comparedRequests.count == 1 && comparedRequests.last?.0.path == checkout.path && comparedRequests.last?.1 == nil,"Changed Files general child history failed after pin refusal: \(changed.error ?? "none")")
    // Uninitialized checkout is never fetched/initialized implicitly.
    let admin = checkout.appendingPathComponent(".git"), savedAdmin = checkout.appendingPathComponent(".git.saved")
    try FileManager.default.moveItem(at: admin, to: savedAdmin)
    log.error = nil; log.showSubmoduleFileLog([path]); try await until { !log.busy }; precondition(log.error != nil && requests.count == count + 1)
    try FileManager.default.moveItem(at: savedAdmin, to: admin)
    log.error = nil; log.busy = true; precondition(!log.canShowSubmoduleFileLog([path])); log.busy = false
    log.bare = true; precondition(!log.canShowSubmoduleFileLog([path])); log.bare = false
    precondition(!log.canShowSubmoduleFileLog([path, ".gitmodules"]))
    log.showSubmoduleFileLog([path]); log.select([advanced]); try await until { !log.busy }; precondition(requests.count == count + 1 && log.error == nil)
    try await until { log.files.contains { $0.path == path } }
    log.showSubmoduleFileLog([path]); log.invalidate()
    // A retired model does not republish presentation busy state. Wait for the
    // captured read itself, rather than treating its last UI state as a lease.
    try await until { !log.fileNavigationReadPending && LogWindowModel.activeFileOpenReads == 0 }
    precondition(log.isInvalidated && log.error == nil && requests.count == count + 1,"Retired submodule read published a late result or failed to drain")
    // Compare indexes around a readonly request, after the fixture's intentional commits.
    let stableParentIndex = try Data(contentsOf: root.appendingPathComponent(".git/index")), stableChildIndex = try Data(contentsOf: childIndexURL)
    let readOnly = LogWindowModel(repository: repo, access: nil); defer { readOnly.invalidate() }
    readOnly.onSubmoduleFileLog = { _, _ in }; readOnly.reload(); try await until { !readOnly.busy }; readOnly.select([added]); try await until { readOnly.files.contains { $0.path == path } }
    readOnly.showSubmoduleFileLog([path]); try await until { !readOnly.busy }
    let afterParentIndex = try Data(contentsOf: root.appendingPathComponent(".git/index")), afterChildIndex = try Data(contentsOf: childIndexURL)
    precondition(stableParentIndex == afterParentIndex && stableChildIndex == afterChildIndex)
    print("Native Log submodule history: parent path Log stays in superproject, recorded historical child hash and actual child range, preference-disabled/working/deleted general history, literal gitlink path, unavailable revision/uninitialized checkout refusal, busy/bare/multi/stale/closed guards and exact indexes preserved passed. Root callback injected; no network or windows shown.")
}

@MainActor func verifyNativeLogDelete(executable: URL) async throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent("turtlegit-log-delete-" + UUID().uuidString)
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: root) }
    let repo = GitRepository(root: root, executable: executable)
    _ = try await repo.run(["init", "--initial-branch=main"])
    _ = try await repo.run(["config", "user.name", "Native QA"]); _ = try await repo.run(["config", "user.email", "native@example.invalid"])
    _ = try await repo.run(["config", "commit.gpgSign", "false"])
    for path in ["tracked", "missing", "untouched"] { try Data((path + " base\n").utf8).write(to: root.appendingPathComponent(path)) }
    try await repo.stage(["tracked", "missing", "untouched"]); _ = try await repo.commit(message: "base")
    let head = try await repo.run(["rev-parse", "HEAD"]).stdout
    try Data("unrelated staged\n".utf8).write(to: root.appendingPathComponent("untouched")); try await repo.stage(["untouched"])
    try Data("modified tracked\n".utf8).write(to: root.appendingPathComponent("tracked"))
    try FileManager.default.removeItem(at: root.appendingPathComponent("missing"))
    let trashPath = "0-new [雪]*.txt", bytes = Data([0xff, 10])
    try bytes.write(to: root.appendingPathComponent(trashPath))
    let log = LogWindowModel(repository: repo, access: nil); defer { log.invalidate() }
    func until(_ condition: () -> Bool, line: UInt = #line) async throws {
        let deadline = Date().addingTimeInterval(30)
        while !condition() && Date() < deadline { try await Task.sleep(nanoseconds: 10_000_000) }
        precondition(condition(), "Delete fixture timeout at \(line): error=\(log.error ?? "none"), files=\(log.files.map(\.path)), removedIndex=\(log.workingDeleteResult?.removedIndexPaths ?? [])")
    }
    var ownedTrash: [URL] = []; defer { for url in ownedTrash { try? FileManager.default.removeItem(at: url) } }
    var confirmations: [(Int, Bool)] = [], changes = 0
    log.onRevisionChanged = { _ in changes += 1 }
    log.confirmWorkingDelete = { count, permanent in confirmations.append((count, permanent)); return false }
    log.showUnversionedFiles = true; log.reload(); try await until { !log.busy }; log.select([""])
    precondition(log.canDeleteWorkingFiles([trashPath], keyboard: true) && log.canDeleteWorkingFiles(["missing"]) && !log.canDeleteWorkingFiles(["missing"], keyboard: true) && !log.canDeleteWorkingFiles(["tracked"]))
    let index = try Data(contentsOf: root.appendingPathComponent(".git/index"))
    log.deleteWorkingFiles([trashPath]); try await until { !log.busy }
    let declinedIndex = try Data(contentsOf: root.appendingPathComponent(".git/index"))
    precondition(confirmations.count == 1 && declinedIndex == index && FileManager.default.fileExists(atPath: root.appendingPathComponent(trashPath).path) && changes == 0)
    log.confirmWorkingDelete = { count, permanent in confirmations.append((count, permanent)); return true }
    log.deleteWorkingFiles([trashPath], keyboard: true); try await until { !log.busy && !log.files.contains { $0.path == trashPath } }
    ownedTrash += log.workingDeleteTrash
    let trash = try Data(contentsOf: log.workingDeleteTrash[0]); precondition(trash == bytes && log.workingDeleteResult?.removedIndexPaths.isEmpty == true && changes == 1)
    log.deleteWorkingFiles(["missing"]); try await until { !log.busy && log.workingDeleteResult?.removedIndexPaths == ["missing"] }
    precondition(log.workingDeleteTrash.isEmpty && changes == 2)
    // Shift deletes the full selection, including tracked index entries, like upstream.
    let permanentPath = "0-permanent.txt"
    try Data("permanent\n".utf8).write(to: root.appendingPathComponent(permanentPath))
    log.reload(); try await until { !log.busy }; log.select([""])
    log.fileTableSelection.wrappedValue = Set((["tracked"]).map(GitPathRowIdentity.encode))
    log.fileTableSelection.wrappedValue = Set((["tracked", permanentPath]).map(GitPathRowIdentity.encode))
    precondition(log.fileSelectionMark == permanentPath && log.canDeleteWorkingFiles([permanentPath, "tracked"]))
    log.deleteWorkingFiles([permanentPath, "tracked"], permanently: true)
    try await until { !log.busy && log.workingDeleteResult?.removedIndexPaths == ["tracked"] }
    precondition(confirmations.last?.0 == 2 && confirmations.last?.1 == true && log.workingDeleteTrash.isEmpty && changes == 3)
    precondition(!FileManager.default.fileExists(atPath: root.appendingPathComponent(permanentPath).path) && !FileManager.default.fileExists(atPath: root.appendingPathComponent("tracked").path))
    let finalHead = try await repo.run(["rev-parse", "HEAD"]).stdout
    let unrelatedIndex = try await repo.run(["show", ":untouched"]).stdout
    let unrelatedWork = try Data(contentsOf: root.appendingPathComponent("untouched"))
    precondition(finalHead == head && unrelatedIndex == Data("unrelated staged\n".utf8) && unrelatedWork == unrelatedIndex)
    // Fresh Core status rejects an untracked row staged while its confirmation is held.
    let stale = "0-stale.txt"; try Data("stale\n".utf8).write(to: root.appendingPathComponent(stale))
    log.reload(); try await until { !log.busy }; log.select([""])
    var gate: CheckedContinuation<Bool, Never>?
    log.confirmWorkingDelete = { _, _ in await withCheckedContinuation { gate = $0 } }
    log.deleteWorkingFiles([stale]); try await until { gate != nil }
    try await repo.stage([stale]); let stagedIndex = try Data(contentsOf: root.appendingPathComponent(".git/index"))
    gate?.resume(returning: true); gate = nil; try await until { !log.busy }
    let refusedIndex = try Data(contentsOf: root.appendingPathComponent(".git/index"))
    precondition(log.error != nil && refusedIndex == stagedIndex && FileManager.default.fileExists(atPath: root.appendingPathComponent(stale).path) && changes == 3)
    _ = try await repo.run(["reset", "--", stale]); log.reload(); try await until { !log.busy }; log.select([""])
    log.error = nil; log.deleteWorkingFiles([stale]); try await until { gate != nil }
    log.select([String(decoding: head, as: UTF8.self).trimmingCharacters(in: .newlines)]); gate?.resume(returning: true); gate = nil
    try await until { !log.busy }; precondition(changes == 3 && log.error == nil)
    log.select([""]); log.deleteWorkingFiles([stale]); try await until { gate != nil }
    log.selectedFiles = [stale]; gate?.resume(returning: true); gate = nil
    try await until { !log.busy }; precondition(changes == 3)
    log.select([""]); log.bare = true; precondition(!log.canDeleteWorkingFiles([stale])); log.bare = false
    log.deleteWorkingFiles([stale]); try await until { gate != nil }; log.invalidate(); gate?.resume(returning: true); gate = nil
    try await until { !log.busy }; precondition(changes == 3 && FileManager.default.fileExists(atPath: root.appendingPathComponent(stale).path))
    print("Native Log Delete: declined confirmation preserves exact index/work, real keyboard Trash preserves raw bytes, missing-file exact index removal, Shift mixed tracked/untracked deletion, unchanged HEAD/unrelated index/work, held stale-stage/selection/close and bare guards passed. Confirmations and completion callback injected; owned Trash cleanup deferred; no windows shown.")
}

@MainActor func verifyNativeLogIgnore(executable: URL) async throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent("turtlegit-log-ignore-" + UUID().uuidString)
    try FileManager.default.createDirectory(at: root.appendingPathComponent("folder"), withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: root) }
    let repo = GitRepository(root: root, executable: executable)
    _ = try await repo.run(["init", "--initial-branch=main"])
    _ = try await repo.run(["config", "user.name", "Native QA"]); _ = try await repo.run(["config", "user.email", "native@example.invalid"])
    _ = try await repo.run(["config", "commit.gpgSign", "false"])
    try Data("tracked\n".utf8).write(to: root.appendingPathComponent("tracked"))
    try Data("deleted\n".utf8).write(to: root.appendingPathComponent("gone.txt"))
    try await repo.stage(["tracked", "gone.txt"]); _ = try await repo.commit(message: "base")
    _ = try await repo.run(["rm", "--", "gone.txt"]); _ = try await repo.commit(message: "delete")
    let head = try await repo.run(["rev-parse", "HEAD"]).stdout
    let index = try await repo.run(["ls-files", "--stage", "-z"]).stdout
    let path = "folder/new [雪]*.txt"
    let bytes = Data("untracked\n".utf8)
    try bytes.write(to: root.appendingPathComponent(path))
    try Data("working\n".utf8).write(to: root.appendingPathComponent("tracked"))
    let log = LogWindowModel(repository: repo, access: nil); defer { log.invalidate() }
    func until(_ condition: () -> Bool) async throws {
        let deadline = Date().addingTimeInterval(30)
        while !condition() && Date() < deadline { try await Task.sleep(nanoseconds: 10_000_000) }
        precondition(condition())
    }
    var requests: [(RepositoryAction, [String])] = []
    log.onIgnoreFiles = { requests.append(($0, $1)) }
    log.showUnversionedFiles = true; log.reload(); try await until { !log.busy }; log.select([""])
    precondition(log.canIgnoreFiles([path]) && !log.canIgnoreFiles(["tracked"]))
    log.requestIgnoreFiles([path]); try await until { !log.busy }
    precondition(requests.last?.0 == .ignore && requests.last?.1 == [path])
    log.requestIgnoreFiles([path], mask: true); try await until { !log.busy }
    precondition(requests.last?.0 == .ignoreMask && requests.last?.1 == [path])
    log.requestIgnoreFiles([path], folder: true); try await until { !log.busy }
    precondition(requests.last?.0 == .ignore && requests.last?.1 == ["folder"])
    let count = requests.count
    log.busy = true; log.requestIgnoreFiles([path]); log.busy = false
    log.bare = true; log.requestIgnoreFiles([path]); log.bare = false
    log.requestIgnoreFiles([path]); log.selected = [String(decoding: head, as: UTF8.self).trimmingCharacters(in: .newlines)]
    try await until { !log.busy }; precondition(requests.count == count)
    log.select([""]); try await repo.stage([path])
    log.error = nil; log.requestIgnoreFiles([path]); try await until { !log.busy }
    precondition(requests.count == count && log.error != nil)
    _ = try await repo.run(["reset", "--", path])
    // A deleted historical row remains eligible even though its path is absent on disk.
    log.select([String(decoding: head, as: UTF8.self).trimmingCharacters(in: .newlines)]); try await until { !log.busy && log.files.contains { $0.path == "gone.txt" } }
    precondition(log.canIgnoreFiles(["gone.txt"]))
    log.requestIgnoreFiles(["gone.txt"]); try await until { !log.busy }
    precondition(requests.last?.1 == ["gone.txt"])
    let ignore = IgnoreWindowModel(repository: repo, access: nil, options: try IgnoreOptions(paths: [path]))
    var applied = false
    ignore.onRulesWritten = { _ in applied = true; log.requestRepositoryRefresh() }
    ignore.apply(); try await until { applied && !log.busy }
    let rules = try String(contentsOf: root.appendingPathComponent(".gitignore"), encoding: .utf8)
    precondition(rules.contains("/folder/new \\[雪\\]\\*.txt".replacingOccurrences(of: "new ", with: "new\\ ")))
    log.select([""]); try await until { !log.busy }
    precondition(!log.files.contains { $0.path == path })
    let finalHead = try await repo.run(["rev-parse", "HEAD"]).stdout
    let stagedTracked = try await repo.run(["show", ":tracked"]).stdout
    let finalWork = try Data(contentsOf: root.appendingPathComponent(path))
    let trackedWork = try Data(contentsOf: root.appendingPathComponent("tracked"))
    precondition(finalHead == head && stagedTracked == Data("tracked\n".utf8) && finalWork == bytes && trackedWork == Data("working\n".utf8))
    // Status/refresh is readonly; rule writing must not change the index.
    let finalIndex = try await repo.run(["ls-files", "--stage", "-z"]).stdout
    precondition(finalIndex == index)
    log.select([String(decoding: head, as: UTF8.self).trimmingCharacters(in: .newlines)]); try await until { !log.busy && log.files.contains { $0.path == "gone.txt" } }
    let finalCount = requests.count
    log.requestIgnoreFiles(["gone.txt"]); log.invalidate(); try await until { !log.busy }
    precondition(requests.count == finalCount)
    print("Native Log Ignore: name/mask/folder and deleted historical path handoffs, real Ignore model literal rules, refreshed untracked visibility, unchanged HEAD/index/work bytes, busy/bare/selection/invalidation and stale staged-file refusal passed. Root and completion callbacks injected; no windows shown.")
}

@MainActor func verifyNativeLogAddModes(executable: URL) async throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent("turtlegit-log-add-modes-" + UUID().uuidString)
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: root) }
    let repo = GitRepository(root: root, executable: executable)
    _ = try await repo.run(["init", "--initial-branch=main"])
    _ = try await repo.run(["config", "user.name", "Native QA"]); _ = try await repo.run(["config", "user.email", "native@example.invalid"])
    _ = try await repo.run(["config", "commit.gpgSign", "false"])
    for path in ["tracked", "unrelated"] { try Data("base\n".utf8).write(to: root.appendingPathComponent(path)) }
    try await repo.stage(["tracked", "unrelated"]); _ = try await repo.commit(message: "base")
    let head = try await repo.run(["rev-parse", "HEAD"]).stdout
    try Data("unrelated staged\n".utf8).write(to: root.appendingPathComponent("unrelated")); try await repo.stage(["unrelated"])
    let unrelated = try await repo.run(["ls-files", "--stage", "-z", "--", "unrelated"]).stdout
    try Data("tracked working\n".utf8).write(to: root.appendingPathComponent("tracked")); try FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: root.appendingPathComponent("tracked").path)
    let executablePath = "new :(glob)* 雪\n.sh", linkPath = "link target.txt", executableBytes = Data([0xff, 10]), linkBytes = Data("target file\n".utf8)
    for (path, bytes) in [(executablePath, executableBytes), (linkPath, linkBytes)] { try bytes.write(to: root.appendingPathComponent(path)); try FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: root.appendingPathComponent(path).path) }
    let log = LogWindowModel(repository: repo, access: nil); defer { log.invalidate() }
    func until(_ condition: () -> Bool, line: UInt = #line) async throws {
        let deadline = Date().addingTimeInterval(30)
        while !condition() && Date() < deadline { try await Task.sleep(nanoseconds: 10_000_000) }
        precondition(condition(), "Add modes fixture timeout at \(line): \(log.error ?? "none")")
    }
    var requests: [([String], WorkingFileAddMode)] = []
    log.onWorkingAdd = { requests.append(($0, $1)) }
    log.showUnversionedFiles = true; log.reload(); try await until { !log.busy }; log.select([""])
    log.fileTableSelection.wrappedValue = Set((["tracked"]).map(GitPathRowIdentity.encode)); precondition(!log.canWorkingAdd(["tracked", executablePath], mode: .executable))
    log.fileTableSelection.wrappedValue = Set((["tracked", executablePath]).map(GitPathRowIdentity.encode))
    precondition(log.canWorkingAdd(["tracked", executablePath], mode: .executable))
    // The native report dispatches selected files in visible path-sort order,
    // independently of the order used to construct the selected ID set.
    let selectedAddOrder = [executablePath, "tracked"]
    precondition(log.fileTableRows.compactMap(\.file).filter { ["tracked", executablePath].contains($0.id) }.map(\.path) == selectedAddOrder)
    log.requestWorkingAdd(["tracked", executablePath], mode: .executable); try await until { !log.busy }
    precondition(requests.last?.1 == .executable && requests.last?.0 == selectedAddOrder)
    let progress = AddProgressWindowModel(repository: repo, access: nil, paths: requests.last!.0, mode: requests.last!.1)
    progress.onFinished = { _, ok in precondition(ok); log.requestRepositoryRefresh() }
    await progress.run(); try await until { !log.busy && log.files.contains { $0.path == executablePath && $0.action != "?" } }
    for path in ["tracked", executablePath] {
        let index = try await repo.run(["ls-files", "--stage", "-z", "--", path]).text
        precondition(index.hasPrefix("100755 "))
        let type = try FileManager.default.attributesOfItem(atPath: root.appendingPathComponent(path).path)
        precondition(type[.type] as? FileAttributeType == .typeRegular && type[.posixPermissions] as? Int == 0o644)
    }
    let executableBlob = try await repo.run(["show", ":" + executablePath]).stdout; precondition(executableBlob == executableBytes)
    log.requestWorkingAdd([linkPath], mode: .symlink); try await until { !log.busy }
    precondition(requests.last?.1 == .symlink && requests.last?.0 == [linkPath])
    let beforeFailure = try Data(contentsOf: root.appendingPathComponent(".git/index"))
    let lock = root.appendingPathComponent(".git/index.lock"); try Data("held\n".utf8).write(to: lock)
    let failed = AddProgressWindowModel(repository: repo, access: nil, paths: [linkPath], mode: .symlink)
    await failed.run(); let failedIndex = try Data(contentsOf: root.appendingPathComponent(".git/index"))
    precondition(!failed.success && failedIndex == beforeFailure)
    try FileManager.default.removeItem(at: lock)
    let cancelled = AddProgressWindowModel(repository: repo, access: nil, paths: [linkPath], mode: .symlink)
    cancelled.cancel(); await cancelled.run(); let cancelledIndex = try Data(contentsOf: root.appendingPathComponent(".git/index"))
    precondition(cancelled.cancelled && !cancelled.success && cancelledIndex == beforeFailure)
    let link = AddProgressWindowModel(repository: repo, access: nil, paths: [linkPath], mode: .symlink)
    link.onFinished = { _, ok in precondition(ok); log.requestRepositoryRefresh() }
    await link.run(); try await until { !log.busy && log.files.contains { $0.path == linkPath && $0.action != "?" } }
    let linkIndex = try await repo.run(["ls-files", "--stage", "-z", "--", linkPath]).text, linkBlob = try await repo.run(["show", ":" + linkPath]).stdout
    let linkType = try FileManager.default.attributesOfItem(atPath: root.appendingPathComponent(linkPath).path)
    let linkWork = try Data(contentsOf: root.appendingPathComponent(linkPath))
    precondition(linkIndex.hasPrefix("120000 ") && linkBlob == linkBytes && linkWork == linkBytes && linkType[.type] as? FileAttributeType == .typeRegular && linkType[.posixPermissions] as? Int == 0o644)
    // A marked folder permits normal direct progress but not Shift mode variants.
    let nested = root.appendingPathComponent("nested"); try FileManager.default.createDirectory(at: nested, withIntermediateDirectories: true)
    let nestedRepo = GitRepository(root: nested, executable: executable)
    _ = try await nestedRepo.run(["init", "--initial-branch=main"]); _ = try await nestedRepo.run(["config", "user.name", "Native QA"]); _ = try await nestedRepo.run(["config", "user.email", "native@example.invalid"]); _ = try await nestedRepo.run(["config", "commit.gpgSign", "false"])
    try Data("nested\n".utf8).write(to: nested.appendingPathComponent("file")); try await nestedRepo.stage(["file"]); _ = try await nestedRepo.commit(message: "nested")
    log.reload(); try await until { !log.busy }; log.select([""])
    let folder = log.files.first { $0.path.hasPrefix("nested") }!.id
    precondition(log.canWorkingAdd([folder]) && !log.canWorkingAdd([folder], mode: .executable) && !log.canWorkingAdd([folder], mode: .symlink))
    log.requestWorkingAdd([folder]); try await until { !log.busy }; precondition(requests.last?.1 == .normal && requests.last?.0 == [folder])
    let folderProgress = AddProgressWindowModel(repository: repo, access: nil, paths: [folder])
    await folderProgress.run(); precondition(folderProgress.success)
    let folderIndex = try await repo.run(["ls-files", "--stage", "-z", "--", "nested"]).text; precondition(folderIndex.hasPrefix("160000 "))
    let finalUnrelated = try await repo.run(["ls-files", "--stage", "-z", "--", "unrelated"]).stdout, finalHead = try await repo.run(["rev-parse", "HEAD"]).stdout
    precondition(finalUnrelated == unrelated && finalHead == head)
    let stale = "stale.txt"; try Data("stale\n".utf8).write(to: root.appendingPathComponent(stale))
    log.reload(); try await until { !log.busy }; log.select([""])
    let count = requests.count
    log.busy = true; precondition(!log.canWorkingAdd([stale], mode: .executable)); log.busy = false
    log.bare = true; precondition(!log.canWorkingAdd([stale], mode: .executable)); log.bare = false
    try await repo.stage([stale]); log.error = nil; log.requestWorkingAdd([stale], mode: .executable); try await until { !log.busy }
    precondition(requests.count == count && log.error != nil)
    _ = try await repo.run(["reset", "--", stale]); log.reload(); try await until { !log.busy }; log.select([""])
    log.error = nil; log.requestWorkingAdd([stale], mode: .symlink); log.selectedFiles = [stale]; try await until { !log.busy }; precondition(requests.count == count && log.error == nil)
    log.select([""]); log.requestWorkingAdd([stale], mode: .symlink); log.invalidate(); try await until { !log.busy }; precondition(requests.count == count)
    print("Native Log Add modes: last-added selection mark, literal mixed executable and symlink direct progress use real 100755/120000 index modes and raw blobs without chmod/disk links, normal folder progress stages gitlink, lock/cancel exact-index preservation, unrelated staged/HEAD preservation, busy/bare/stale-stage/file-selection/closed guards passed. Root callbacks injected; Shift events/post-action menus not activated; no windows shown.")
}

@MainActor func verifyNativeLogPatchPreview(executable: URL) async throws {
    let savedWidth = UserDefaults.standard.object(forKey: "PartialPatchWindowWidth")
    defer {
        if let savedWidth { UserDefaults.standard.set(savedWidth, forKey: "PartialPatchWindowWidth") }
        else { UserDefaults.standard.removeObject(forKey: "PartialPatchWindowWidth") }
    }
    let root = FileManager.default.temporaryDirectory.appendingPathComponent("turtlegit-log-preview-" + UUID().uuidString)
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true); defer { try? FileManager.default.removeItem(at: root) }
    let repo = GitRepository(root: root, executable: executable)
    _ = try await repo.run(["init", "--initial-branch=main"])
    _ = try await repo.run(["config", "user.name", "Native QA"]); _ = try await repo.run(["config", "user.email", "native@example.invalid"]); _ = try await repo.run(["config", "commit.gpgsign", "false"])
    let path = "preview :(glob)* 雪\n.txt"
    for file in [path, "other"] { try Data("base\n".utf8).write(to: root.appendingPathComponent(file)) }
    try await repo.stage([path, "other"]); _ = try await repo.commit(message: "preview base")
    let base = try await repo.run(["rev-parse", "HEAD"]).text.trimmingCharacters(in: .newlines)
    for file in [path, "other"] { try Data("changed\n".utf8).write(to: root.appendingPathComponent(file)) }
    try await repo.stage([path, "other"]); _ = try await repo.commit(message: "preview changed")
    let head = try await repo.run(["rev-parse", "HEAD"]).stdout, index = try Data(contentsOf: root.appendingPathComponent(".git/index"))
    let model = LogWindowModel(repository: repo, access: nil, selecting: true); defer { model.invalidate() }
    func until(_ condition: () -> Bool) async throws {
        let deadline = Date().addingTimeInterval(30)
        while !condition() && Date() < deadline { try await Task.sleep(nanoseconds: 10_000_000) }
        precondition(condition(), model.error ?? model.patchPreviewError ?? "Preview timeout")
    }
    var displayed: [Data] = []; model.onPatchPreviewContent = { displayed.append($0) }
    model.reload(); try await until { !model.busy && model.files.count == 2 }
    precondition(!model.patchPreviewVisible)
    model.setPatchPreview(true); try await until { !model.busy && !model.patchPreviewLoading && model.patchPreviewVisible }
    precondition(model.patchPreviewError == nil && String(decoding: model.patchPreviewData, as: UTF8.self).contains("files changed"))
    let revision = model.revision!, selected = model.files.first { $0.path == path }!
    model.fileTableSelection.wrappedValue = Set(([selected.id]).map(GitPathRowIdentity.encode)); try await until { !model.patchPreviewLoading }
    let expected = try await repo.logPatchPreviewData(revision, files: [selected]); precondition(model.patchPreviewData == expected)
    model.select([revision.hash, base]); precondition(model.patchPreviewData.isEmpty && !model.patchPreviewLoading)
    model.select([base]); try await until { !model.patchPreviewLoading }; precondition(model.patchPreviewData.isEmpty)
    model.select([revision.hash]); try await until { model.files.count == 2 && !model.patchPreviewLoading }
    var held: CheckedContinuation<Data, Error>?
    model.readPatchPreview = { _, _, _ in try await withCheckedThrowingContinuation { held = $0 } }
    model.refreshPatchPreview(); try await until { held != nil }
    model.readPatchPreview = nil; model.fileTableSelection.wrappedValue = Set(([selected.id]).map(GitPathRowIdentity.encode))
    held!.resume(returning: Data("stale preview".utf8)); held = nil
    try await until { !model.patchPreviewLoading && model.patchPreviewData == expected }
    precondition(!displayed.contains(Data("stale preview".utf8)))
    model.setPatchPreview(false); try await until { !model.busy && !model.patchPreviewVisible }
    model.setPatchPreview(true); try await until { !model.busy && !model.patchPreviewLoading }
    let reopened = LogWindowController(repository: repo, access: nil)
    defer { reopened.window?.performClose(nil) }
    try await until { !reopened.model.busy && reopened.patchPreviewWindow != nil && !reopened.model.patchPreviewLoading }
    let child = reopened.patchPreviewWindow!
    precondition(reopened.window?.isVisible == false && child.window?.isVisible == false && child.model.readOnly && !child.model.refreshAvailable)
    precondition(child.model.exportDocument.bytes == reopened.model.patchPreviewData && !child.model.canApplyLines && !child.model.canApplyHunks)
    let bounds = NSRect(x: 0, y: 0, width: 2400, height: 1400), placementParent = NSRect(x: 500, y: 100, width: 1100, height: 900)
    let right = LogPatchPlacement.initial(parent: placementParent, width: 600, screens: [bounds])
    precondition(right.minX == placementParent.maxX + 8 && right.minY == placementParent.minY && right.height == placementParent.height)
    let edgeParent = NSRect(x: 1300, y: 100, width: 1000, height: 900)
    let left = LogPatchPlacement.initial(parent: edgeParent, width: 600, screens: [bounds])
    precondition(left.maxX == edgeParent.minX - 8)
    let smallScreen = NSRect(x: 0, y: 0, width: 1000, height: 650)
    precondition(smallScreen.contains(LogPatchPlacement.initial(parent: NSRect(x: 0, y: 0, width: 1000, height: 700), width: 600, screens: [smallScreen])))
    let negative = NSRect(x: -2400, y: 0, width: 2400, height: 1400)
    precondition(negative.contains(LogPatchPlacement.initial(parent: NSRect(x: -1600, y: 100, width: 1100, height: 900), width: 600, screens: [negative])))
    var near = right; near.origin.x += 3
    precondition(LogPatchPlacement.snap(preview: near, parent: placementParent) == right)
    near.origin.x += 3; precondition(LogPatchPlacement.snap(preview: near, parent: placementParent) == nil)
    let parentWindow = reopened.window!, previewWindow = child.window!
    let oldParent = parentWindow.frame
    previewWindow.setFrame(NSRect(x: oldParent.maxX + 8, y: oldParent.minY, width: 600, height: oldParent.height), display: false)
    let seededPreview = previewWindow.frame
    var movedParent = oldParent; movedParent.origin.x += 40; movedParent.origin.y += 20; movedParent.size.height += 80
    parentWindow.setFrame(movedParent, display: false)
    reopened.windowDidMove(Notification(name: NSWindow.didMoveNotification, object: parentWindow))
    reopened.windowDidResize(Notification(name: NSWindow.didResizeNotification, object: parentWindow))
    precondition(abs(previewWindow.frame.minX - parentWindow.frame.maxX - 8) < 1 && abs(previewWindow.frame.height - parentWindow.frame.height) < 1, "Dock follow: old parent \(oldParent), seed \(seededPreview), actual parent \(parentWindow.frame), preview \(previewWindow.frame)")
    let dockedParent = parentWindow.frame
    var detached = previewWindow.frame; detached.origin.x += 120
    previewWindow.setFrame(detached, display: false)
    var nextParent = dockedParent; nextParent.origin.x += 30
    parentWindow.setFrame(nextParent, display: false); reopened.windowDidMove(Notification(name: NSWindow.didMoveNotification, object: parentWindow))
    precondition(previewWindow.frame == detached, "Dragged-away preview must not follow parent")
    var leftDocked = previewWindow.frame; leftDocked.origin.x = parentWindow.frame.minX - leftDocked.width - 8 + 3
    previewWindow.setFrame(leftDocked, display: false); child.windowDidMove(Notification(name: NSWindow.didMoveNotification, object: previewWindow))
    precondition(abs(previewWindow.frame.maxX - parentWindow.frame.minX + 8) < 1)
    var leftMove = parentWindow.frame; leftMove.origin.x += 20
    parentWindow.setFrame(leftMove, display: false); reopened.windowDidMove(Notification(name: NSWindow.didMoveNotification, object: parentWindow))
    precondition(abs(previewWindow.frame.maxX - parentWindow.frame.minX + 8) < 1)
    precondition(!parentWindow.isVisible && !previewWindow.isVisible)
    reopened.model.busy = true; child.window?.performClose(nil); reopened.model.busy = false
    precondition(reopened.patchPreviewWindow == nil && !reopened.model.patchPreviewVisible)
    try await until { !reopened.model.patchPreferenceSaving }
    let lock = root.appendingPathComponent(".git/config.lock"), lockBytes = Data("owned preference lock\n".utf8)
    try lockBytes.write(to: lock); defer { try? FileManager.default.removeItem(at: lock) }
    let config = try Data(contentsOf: root.appendingPathComponent(".git/config"))
    let locked = LogWindowController(repository: repo, access: nil); defer { locked.window?.performClose(nil) }
    try await until { !locked.model.busy }
    locked.model.select([revision.hash]); try await until { locked.model.files.count == 2 }
    locked.model.setPatchPreview(true)
    precondition(locked.model.patchPreviewVisible && locked.patchPreviewWindow != nil && !locked.model.busy)
    try await until { !locked.model.patchPreferenceSaving && !locked.model.patchPreviewLoading }
    precondition(locked.model.patchPreferenceError != nil && locked.model.patchPreviewError == nil && !locked.model.patchPreviewData.isEmpty)
    precondition(locked.patchPreviewWindow!.model.exportDocument.bytes == locked.model.patchPreviewData)
    locked.model.setPatchPreview(false)
    precondition(!locked.model.patchPreviewVisible && locked.patchPreviewWindow == nil && !locked.model.busy)
    try await until { !locked.model.patchPreferenceSaving }
    precondition(locked.model.patchPreferenceError != nil)
    let lockedConfig = try Data(contentsOf: root.appendingPathComponent(".git/config")), retainedLock = try Data(contentsOf: lock)
    precondition(lockedConfig == config && retainedLock == lockBytes)
    try FileManager.default.removeItem(at: lock)
    locked.model.setPatchPreview(true); locked.model.setPatchPreview(false); locked.model.setPatchPreview(true)
    precondition(locked.model.patchPreviewVisible && !locked.model.busy)
    try await until { !locked.model.patchPreferenceSaving && !locked.model.patchPreviewLoading }
    let remembered = try await repo.run(["config", "--bool", "--get", "tgit.logshowpatch"]).text.trimmingCharacters(in: .newlines)
    precondition(remembered == "true" && locked.model.patchPreferenceError == nil)
    locked.model.setPatchPreview(false); try await until { !locked.model.patchPreferenceSaving }
    model.readPatchPreview = { _, _, _ in try await withCheckedThrowingContinuation { held = $0 } }
    model.refreshPatchPreview(); try await until { held != nil }
    model.invalidate(); held!.resume(returning: Data("closed preview".utf8)); held = nil
    try await Task.sleep(nanoseconds: 100_000_000)
    precondition(!model.patchPreviewLoading && !displayed.contains(Data("closed preview".utf8)))
    let afterHead = try await repo.run(["rev-parse", "HEAD"]).stdout, afterIndex = try Data(contentsOf: root.appendingPathComponent(".git/index"))
    let setting = try await repo.run(["config", "--bool", "--get", "tgit.logshowpatch"]).text.trimmingCharacters(in: .newlines)
    precondition(afterHead == head && afterIndex == index && setting == "false")
    let workBytes = try Data(contentsOf: root.appendingPathComponent(path)); precondition(workBytes == Data("changed\n".utf8))
    print("Native Log Patch: real hidden right/left docking, move/resize, drag-away and sticky snap, screen bounds and negative monitor coordinate placement, real config-lock failure preserves usable open/close preview and exact config/owned lock, ordered rapid preference writes and recovery, whole/stat and selected literal file bytes, multi/root clearing, selection-stale and closed read refusal, repo setting and reopening, actual hidden read-only child window/content with applying disabled, child close during busy Log and owned cleanup, exact HEAD/index/work preservation passed. Displayed alignment/gestures pending.")
}

@MainActor func verifyNativeLogUnrelatedPaths(executable: URL) async throws {
    let savedAppearance = NSApp.appearance
    NSApp.appearance = NSAppearance(named: .aqua)
    defer { NSApp.appearance = savedAppearance }
    let root = FileManager.default.temporaryDirectory.appendingPathComponent("turtlegit-log-path-view-" + UUID().uuidString)
    try FileManager.default.createDirectory(at: root.appendingPathComponent("folder"), withIntermediateDirectories: true)
    try FileManager.default.createDirectory(at: root.appendingPathComponent("folder-extra"), withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: root) }
    let repo = GitRepository(root: root, executable: executable)
    _ = try await repo.run(["init", "--initial-branch=main"])
    _ = try await repo.run(["config", "user.name", "Native QA"]); _ = try await repo.run(["config", "user.email", "native@example.invalid"]); _ = try await repo.run(["config", "commit.gpgsign", "false"])
    let renameBytes = Data((0..<30).map { "rename line \($0)\n" }.joined().utf8)
    for path in ["folder/file", "folder-extra/file", "unrelated"] { try Data("base\n".utf8).write(to: root.appendingPathComponent(path)) }
    try renameBytes.write(to: root.appendingPathComponent("folder/old :(glob)* 雪\n"))
    try await repo.stage(["folder", "folder-extra", "unrelated"]); _ = try await repo.commit(message: "view base")
    for path in ["folder/file", "folder-extra/file", "unrelated"] { try Data("changed\n".utf8).write(to: root.appendingPathComponent(path)) }
    _ = try await repo.run(["mv", "--", "folder/old :(glob)* 雪\n", "renamed-outside"])
    try await repo.stage(["folder", "folder-extra", "unrelated"]); _ = try await repo.commit(message: "view all paths")
    let index = try Data(contentsOf: root.appendingPathComponent(".git/index")), head = try await repo.run(["rev-parse", "HEAD"]).stdout
    let suite = "TurtleGit.LogPathView.QA." + UUID().uuidString
    let defaults = UserDefaults(suiteName: suite)!
    defer { defaults.removePersistentDomain(forName: suite) }
    let model = LogWindowModel(repository: repo, access: nil, selecting: true, labelDefaults: defaults); defer { model.invalidate() }
    func until(_ condition: () -> Bool) async throws {
        let deadline = Date().addingTimeInterval(30)
        while !condition() && Date() < deadline { try await Task.sleep(nanoseconds: 10_000_000) }
        precondition(condition(), model.error ?? "Path View timeout")
    }
    model.setPathScope(["folder"]); try await until { !model.busy && model.files.count == 4 }
    precondition(model.unrelatedPathMode == .gray && model.visibleFiles.count == 4 && model.pathScopes == [HistoryPathScope(path: "folder", isDirectory: true)])
    let outside = model.files.first { $0.path == "unrelated" }!, inside = model.files.first { $0.path == "folder/file" }!, renamed = model.files.first { $0.path == "renamed-outside" }!
    precondition(renamed.oldPath == "folder/old :(glob)* 雪\n" && !model.grayFile(renamed))
    func rgb(_ color: Color) -> [Int] {
        // NSApp.appearance does not establish a drawing appearance for this
        // unhosted dynamic NSColor conversion. Resolve the declared light-mode
        // palette explicitly, as an actual Aqua text cell does when drawing.
        var channels:[Int]=[]
        NSAppearance(named:.aqua)!.performAsCurrentDrawingAppearance {
            let value=NSColor(color).usingColorSpace(.sRGB)!
            channels=[value.redComponent,value.greenComponent,value.blueComponent].map {Int(($0*255).rounded())}
        }
        return channels
    }
    func requireColor(_ condition:Bool,_ phase:String)throws {
        guard condition else {
            let diagnostic="\(phase): inside=\(rgb(model.fileForeground(inside,selected:false))),renamed=\(rgb(model.fileForeground(renamed,selected:false))),renameAction=\(renamed.action),renameRole=\(String(describing:model.fileStatusTextRole(renamed))),renameOld=\(String(describing:renamed.oldPath)),grayRename=\(model.grayFile(renamed)),selectedPrimary=\(model.fileForeground(outside,selected:true) == .primary),storedModified=\(String(describing:defaults.object(forKey:StatusTextRole.modified.preferenceKey))),storedRenamed=\(String(describing:defaults.object(forKey:StatusTextRole.renamed.preferenceKey))),appAppearance=\(String(describing:NSApp.appearance?.name))"
            throw NSError(domain:"NativeLogPathColors",code:1,userInfo:[NSLocalizedDescriptionKey:diagnostic])
        }
    }
    try requireColor(model.grayFile(outside) && model.fileForeground(outside, selected: false) == .secondary && rgb(model.fileForeground(inside, selected: false)) == [0,50,160],"Default Modified/unrelated colors")
    try requireColor(rgb(model.fileForeground(renamed, selected: false)) == [0,0,255] && model.fileForeground(outside, selected: true) == .primary,"Default Rename/selected colors")
    let colors = StatusColorSettingsModel(preferences: defaults)
    colors.set(.modified, rgb: [3,127,249]); colors.set(.renamed, rgb: [10,20,30]); colors.apply()
    try requireColor(rgb(model.fileForeground(inside, selected: false)) == [3,127,249],"Applied Modified color")
    try requireColor(rgb(model.fileForeground(renamed, selected: false)) == [10,20,30],"Applied Rename color")
    try requireColor(model.fileForeground(outside, selected: false) == .secondary && model.fileForeground(inside, selected: true) == .primary,"Applied unrelated/selected colors")
    let revisions = model.entries.map(\.hash), selection = model.selected
    model.fileTableSelection.wrappedValue = Set(([outside.id]).map(GitPathRowIdentity.encode))
    precondition(model.fileSelectionMark == outside.id)
    model.toggleUnrelatedPaths(.hide)
    precondition(!model.busy && model.entries.map(\.hash) == revisions && model.selected == selection)
    precondition(Set(model.visibleFiles.map(\.path)) == ["folder/file", "renamed-outside"] && model.files.count == 4)
    precondition(model.selectedFiles.isEmpty && model.fileSelectionMark == nil && !model.canCopyFiles([outside.id]))
    model.toggleUnrelatedPaths(.hide); precondition(model.unrelatedPathMode == .all && model.visibleFiles.count == 4 && !model.grayFile(outside))
    model.toggleUnrelatedPaths(.gray); precondition(model.unrelatedPathMode == .gray)
    model.toggleUnrelatedPaths(.gray); precondition(model.unrelatedPathMode == .all)
    model.toggleUnrelatedPaths(.hide); model.showWholeProject = true
    precondition(model.visibleFiles.count == 4 && !model.unrelatedFile(outside)); model.showWholeProject = false
    let host = NSHostingView(rootView: LogDialog(model: model)); host.frame = NSRect(x: 0, y: 0, width: 1100, height: 760); host.layoutSubtreeIfNeeded(); precondition(host.fittingSize.width > 0)
    model.busy = true; model.toggleUnrelatedPaths(.gray); precondition(model.unrelatedPathMode == .hide); model.busy = false
    model.invalidate(); model.toggleUnrelatedPaths(.gray); precondition(model.unrelatedPathMode == .hide)
    let afterHead = try await repo.run(["rev-parse", "HEAD"]).stdout
    let historicalIndex = try Data(contentsOf: root.appendingPathComponent(".git/index"))
    precondition(afterHead == head && historicalIndex == index)
    try Data("work inside\n".utf8).write(to: root.appendingPathComponent("folder/file")); try Data("work outside\n".utf8).write(to: root.appendingPathComponent("unrelated"))
    try Data("unversioned\n".utf8).write(to: root.appendingPathComponent("unversioned-outside"))
    defaults.set(false, forKey: "AddBeforeCommit")
    let working = LogWindowModel(repository: repo, access: nil, labelDefaults: defaults); defer { working.invalidate() }
    working.setPathScope(["folder"]); try await until { !working.busy && working.selectedWorkingTree && working.files.count == 2 }
    precondition(working.visibleFiles.count == 2 && working.grayFile(working.files.first { $0.path == "unrelated" }!))
    working.toggleUnrelatedPaths(.hide); precondition(working.visibleFiles.map(\.path) == ["folder/file"])
    working.toggleUnversionedFiles(); precondition(working.showUnversionedFiles && Set(working.visibleFiles.map(\.path)) == ["folder/file", "unversioned-outside"])
    precondition(!working.grayFile(working.visibleFiles.first { $0.path == "unversioned-outside" }!))
    working.toggleUnversionedFiles(); precondition(!working.showUnversionedFiles && working.visibleFiles.count == 1)
    let workingIndex = try Data(contentsOf: root.appendingPathComponent(".git/index")), insideBytes = try Data(contentsOf: root.appendingPathComponent("folder/file")), outsideBytes = try Data(contentsOf: root.appendingPathComponent("unrelated"))
    precondition(workingIndex == index && insideBytes == Data("work inside\n".utf8) && outsideBytes == Data("work outside\n".utf8))
    print("Native Log View paths: default Gray, exclusive Hide/Gray/All toggles without history reload, real directory boundary and literal rename-origin match, source action colors/gray precedence and selected text, hidden selection/clipboard refusal, Whole Project bypass, busy/closed guards, hidden hosted menu, working tracked paths retained and grayed, unversioned switch/exemption and exact HEAD/index/work preservation passed. Displayed colors/gestures remain pending.")
}

@MainActor func verifyNativeCommitVisibleSelection(executable: URL) async throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent("turtlegit-commit-visible-" + UUID().uuidString)
    try FileManager.default.createDirectory(at: root.appendingPathComponent("inside"), withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: root) }
    let suite = "TurtleGit.CommitVisible.QA." + UUID().uuidString
    let defaults = UserDefaults(suiteName: suite)!
    defer { defaults.removePersistentDomain(forName: suite) }
    let repo = GitRepository(root: root, executable: executable)
    _ = try await repo.run(["init", "--initial-branch=main"])
    _ = try await repo.run(["config", "user.name", "Native QA"])
    _ = try await repo.run(["config", "user.email", "native@example.invalid"])
    _ = try await repo.run(["config", "commit.gpgsign", "false"])
    for path in ["inside/file", "outside"] { try Data("base\n".utf8).write(to: root.appendingPathComponent(path)) }
    try Data("ignored\n".utf8).write(to: root.appendingPathComponent(".gitignore"))
    try await repo.stage(["inside/file", "outside", ".gitignore"]); _ = try await repo.commit(message: "visible selection base")
    for path in ["inside/file", "outside"] { try Data("changed\n".utf8).write(to: root.appendingPathComponent(path)) }
    try Data("unknown\n".utf8).write(to: root.appendingPathComponent("inside/unknown"))
    try Data("ignored bytes\n".utf8).write(to: root.appendingPathComponent("ignored"))
    let model = CommitWindowModel(repository: repo, access: nil, unversionedDefaults: defaults)
    model.reload(paths: ["inside"]); try await settleCommit(model); model.message = "Visible tracked only"
    let cached: GitPathSet = ["inside/file", "inside/unknown", "outside", "ignored", "stale"]
    model.checked = cached
    precondition(model.checkedPathsForCommit == ["inside/file", "inside/unknown"] && model.canCommit)
    model.setShowUnversioned(false)
    precondition(model.checked == cached && model.checkedPathsForCommit == ["inside/file"] && model.canCommit)
    precondition(!model.checkedFileList.contains("inside/unknown"))
    model.checked = ["inside/unknown", "outside", "ignored", "stale"]
    precondition(model.checkedPathsForCommit.isEmpty && !model.canCommit)
    model.setShowUnversioned(true)
    precondition(model.checkedPathsForCommit == ["inside/unknown"] && model.canCommit)
    // Whole Project is an acquisition command: scoped initial reads do not
    // already contain unrelated unstaged rows for a filter-only property flip.
    model.setShowWholeProject(true);try await settleCommit(model)
    precondition(model.showWholeProject && model.checkedPathsForCommit == ["inside/unknown", "outside"],"Whole Project accepted roster: whole=\(model.showWholeProject),busy=\(model.busy),checked=\(model.checkedPathsForCommit),entries=\(model.entries.map(\.path))")
    model.setShowWholeProject(false);try await settleCommit(model)
    precondition(!model.showWholeProject && !model.entries.contains{$0.path=="outside"},"Scoped roster did not return after Whole Project")
    model.setShowUnversioned(false); model.checked = cached
    let config = try Data(contentsOf: root.appendingPathComponent(".git/config"))
    var closed = false, completions = 0
    model.close = { closed = true }; model.onCommitted = { _ in completions += 1 }
    model.commit(); try await settleCommit(model)
    precondition(closed && completions == 1)
    let changed = try await repo.run(["diff-tree", "--no-commit-id", "--name-only", "-r", "HEAD"]).text
    precondition(changed == "inside/file\n", changed)
    let unknown = try await repo.run(["ls-files", "--", "inside/unknown"]).stdout
    precondition(unknown.isEmpty)
    let outsideIndex = try await repo.run(["show", ":outside"]).stdout
    precondition(outsideIndex == Data("base\n".utf8))
    let afterConfig = try Data(contentsOf: root.appendingPathComponent(".git/config"))
    precondition(afterConfig == config)
    // Staging mode continues to commit the full index independently of checkboxes.
    try await repo.stage(["outside"]); model.reload(paths: ["inside"]); try await settleCommit(model)
    model.stagingEnabled = true; model.checked = []; model.message = "Full index outside scope"
    precondition(model.canCommit)
    model.commit(); try await settleCommit(model)
    let stagedChanged = try await repo.run(["diff-tree", "--no-commit-id", "--name-only", "-r", "HEAD"]).text
    precondition(stagedChanged == "outside\n" && completions == 2)
    for (path, expected) in [("inside/file", "changed\n"), ("outside", "changed\n"), ("inside/unknown", "unknown\n"), ("ignored", "ignored bytes\n")] {
        let bytes = try Data(contentsOf: root.appendingPathComponent(path)); precondition(bytes == Data(expected.utf8))
    }
    print("Native Commit visible checks: hidden unversioned/scoped/ignored/stale checks excluded from button/count/clipboard/real commit, checks retained on reveal, Whole Project visibility, full-index staging behavior and owned private preferences/repository cleanup passed.")
}

@MainActor func verifyNativeSharedUnversionedPreference(executable: URL) async throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent("turtlegit-unversioned-preference-" + UUID().uuidString)
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: root) }
    let suite = "TurtleGit.Unversioned.QA." + UUID().uuidString
    let defaults = UserDefaults(suiteName: suite)!
    defer { defaults.removePersistentDomain(forName: suite) }
    let repo = GitRepository(root: root, executable: executable)
    _ = try await repo.run(["init", "--initial-branch=main"])
    _ = try await repo.run(["config", "user.name", "Native QA"])
    _ = try await repo.run(["config", "user.email", "native@example.invalid"])
    _ = try await repo.run(["config", "commit.gpgsign", "false"])
    try Data("base\n".utf8).write(to: root.appendingPathComponent("tracked"))
    try await repo.stage(["tracked"]); _ = try await repo.commit(message: "unversioned preference base")
    try Data("working\n".utf8).write(to: root.appendingPathComponent("tracked"))
    try Data("unknown\n".utf8).write(to: root.appendingPathComponent("unknown"))
    let index = try Data(contentsOf: root.appendingPathComponent(".git/index"))
    let head = try await repo.run(["rev-parse", "HEAD"]).stdout
    let config = try Data(contentsOf: root.appendingPathComponent(".git/config"))
    let commit = CommitWindowModel(repository: repo, access: nil, unversionedDefaults: defaults)
    defer { commit.invalidateForClose() }
    commit.reload(); try await settleCommit(commit)
    precondition(commit.commitIdentityPrepared && commit.error == nil)
    commit.entries = try await repo.status(refreshIndex: false)
    let log = LogWindowModel(repository: repo, access: nil, labelDefaults: defaults); defer { log.invalidate() }
    precondition(commit.showUnversioned && log.showUnversionedFiles && defaults.object(forKey: "AddBeforeCommit") == nil)
    log.reload()
    let deadline = Date().addingTimeInterval(30)
    while (log.busy || !log.selectedWorkingTree) && Date() < deadline { try await Task.sleep(nanoseconds: 10_000_000) }
    precondition(!log.busy && log.selectedWorkingTree && log.visibleFiles.contains { $0.path == "unknown" })
    precondition(commit.visibleEntries.contains { $0.path == "unknown" })
    commit.setShowUnversioned(false)
    precondition(!commit.showUnversioned && !commit.visibleEntries.contains { $0.path == "unknown" } && !defaults.bool(forKey: "AddBeforeCommit"))
    let reopenedLog = LogWindowModel(repository: repo, access: nil, labelDefaults: defaults); defer { reopenedLog.invalidate() }
    precondition(!reopenedLog.showUnversionedFiles)
    log.toggleUnversionedFiles(); precondition(!log.showUnversionedFiles && !log.visibleFiles.contains { $0.path == "unknown" })
    log.toggleUnversionedFiles(); precondition(log.showUnversionedFiles && log.visibleFiles.contains { $0.path == "unknown" } && defaults.bool(forKey: "AddBeforeCommit"))
    let reopenedCommit = CommitWindowModel(repository: repo, access: nil, unversionedDefaults: defaults)
    precondition(reopenedCommit.showUnversioned)
    commit.busy = true; commit.setShowUnversioned(false)
    log.busy = true; log.toggleUnversionedFiles()
    precondition(defaults.bool(forKey: "AddBeforeCommit") && log.showUnversionedFiles)
    commit.busy = false; commit.confirmingQuit = true; commit.setShowUnversioned(false)
    precondition(defaults.bool(forKey: "AddBeforeCommit"))
    log.busy = false; log.invalidate(); log.toggleUnversionedFiles(); precondition(log.showUnversionedFiles && defaults.bool(forKey: "AddBeforeCommit"))
    let afterHead = try await repo.run(["rev-parse", "HEAD"]).stdout
    let afterIndex = try Data(contentsOf: root.appendingPathComponent(".git/index"))
    let afterConfig = try Data(contentsOf: root.appendingPathComponent(".git/config"))
    let trackedBytes = try Data(contentsOf: root.appendingPathComponent("tracked"))
    let unknownBytes = try Data(contentsOf: root.appendingPathComponent("unknown"))
    precondition(afterHead == head && afterIndex == index && afterConfig == config)
    precondition(trackedBytes == Data("working\n".utf8) && unknownBytes == Data("unknown\n".utf8))
    print("Native shared unversioned preference: true default, Commit/Log reopen both directions, real working rows show/hide, busy/quit/closed guards, private preference domain and exact repository preservation passed.")
}

/// Mount the shipping revision table before asking for a row. Rendering owns
/// Coordinator.renderedEntries; an ad-hoc coordinator has no native projection.
/// The pinned LOGLIST_MESSAGE column paints labels, not a synthetic subject cell.
@MainActor final class NativeLogHistoryFixtureOwner {
    struct Failure:Error,CustomStringConvertible {let description:String}
    let owner:LogWindowController
    var model:LogWindowModel {owner.model}
    var window:NSWindow {owner.window!}
    init(repository:GitRepository,preferences:UserDefaults,selecting:Bool = false) {
        let choose:((LogEntry?)->Void)?
        if selecting {choose={_ in}} else {choose=nil}
        owner=LogWindowController(repository:repository,access:nil,onChoose:choose,labelDefaults:preferences,savesColumnLayout:false,savesGeometry:false,loadsImmediately:false)
        window.alphaValue=0;window.setFrameOrigin(.init(x:-28000,y:-28000));owner.showWindow(nil)
        window.contentView?.layoutSubtreeIfNeeded()
    }
    private func views(_ view:NSView)->[NSView] {[view]+view.subviews.flatMap(views)}
    var table:HistoryTableView? {window.contentView.flatMap{views($0).compactMap{$0 as? HistoryTableView}.first}}
    func settle() async throws {
        for _ in 0..<3000 {
            window.contentView?.layoutSubtreeIfNeeded()
            if !model.busy,!model.loadingHistory,!model.historyProjectionWorkPending,model.error==nil,
               let table,let coordinator=table.delegate as? RevisionTable.Coordinator,
               coordinator.model === model,coordinator.table === table,table.window === window,
               coordinator.renderedEntries.map(\.hash)==model.entries.map(\.hash),table.numberOfRows==model.entries.count,
               coordinator.renderedProjection==model.historyProjectionEpoch,
               coordinator.graphEpoch==model.revisionGraphEpoch,coordinator.referenceVisibility==model.referenceVisibility {
                return
            }
            try await Task.sleep(nanoseconds:10_000_000)
        }
        throw Failure(description:"Actual native Log projection did not settle: "+(model.error ?? "no model error"))
    }
    func message(hash:String) throws -> LogReferenceTextField {
        guard let table,let coordinator=table.delegate as? RevisionTable.Coordinator,
              let row=coordinator.renderedEntries.firstIndex(where:{$0.hash==hash}),
              let column=table.tableColumn(withIdentifier:.init("message")),!column.isHidden else {
            throw Failure(description:"Actual message column/revision is unavailable")
        }
        table.scrollRowToVisible(row);table.layoutSubtreeIfNeeded()
        guard let cell=table.view(atColumn:table.column(withIdentifier:column.identifier),row:row,makeIfNecessary:true) as? NSTableCellView,
              let field=cell.textField as? LogReferenceTextField,field.referenceCell != nil,field.window === window else {
            throw Failure(description:"Actual native message reference painter is unavailable")
        }
        return field
    }
    func requireMountedLayout() throws {
        // LogWindowController deliberately clears NSHostingController sizing
        // options. Its fixed window layout need not report an intrinsic fitting
        // size; inspect the actual mounted host and revision viewport instead.
        guard let controller=window.contentViewController,let table else {
            throw Failure(description:"Mounted Log hosting controller/table missing")
        }
        let host=controller.view
        host.layoutSubtreeIfNeeded();table.layoutSubtreeIfNeeded()
        guard host.window === window,table.window === window,table.isDescendant(of:host),
              host.bounds.width>0,host.bounds.height>0,table.bounds.width>0,table.bounds.height>0,
              (table.tableColumn(withIdentifier:.init("message"))?.width ?? 0) > 0 else {
            throw Failure(description:"Mounted Log layout is empty: host=\(type(of:host)) bounds=\(host.bounds) fitting=\(host.fittingSize) table=\(table.bounds)")
        }
    }
    func tagItem() throws -> LogControlMenuItem {
        let menu=LogControlMenus.make(model:model,kind:.view)
        let items=menu.items.flatMap{[$0]+($0.submenu?.items ?? [])}
        guard let item=items.first(where:{$0.title==NSLocalizedString(HistoryLabelCommand.tags.rawValue,comment:"")}) as? LogControlMenuItem else {
            throw Failure(description:"Native View/Labels tag command unavailable")
        }
        return item
    }
    func close(){owner.close()}
    func closeAndDrain() async throws {
        close()
        for _ in 0..<3000 {
            if !window.isVisible,window.attachedSheet==nil,window.contentViewController==nil,model.isInvalidated,
               LogWindowModel.activeHistoryLoads==0,LogWindowModel.activeHistoryProjectionWorkers==0,
               LogWindowModel.activeActionReads==0,LogWindowModel.activeReferenceReads==0 {return}
            try await Task.sleep(nanoseconds:10_000_000)
        }
        throw Failure(description:"Owned native Log window/readers did not drain")
    }
}

@MainActor func verifyNativeLogLabelVisibility(executable: URL) async throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent("turtlegit-log-labels-" + UUID().uuidString)
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: root) }
    let suite = "TurtleGit.LogLabels.QA." + UUID().uuidString
    let defaults = UserDefaults(suiteName: suite)!
    // Use a private preference domain; no user preferences are changed.
    defer { defaults.removePersistentDomain(forName: suite) }
    defaults.set(false,forKey:"Gravatar");defaults.set(false,forKey:"EnableGravatar")
    let repo = GitRepository(root: root, executable: executable)
    _ = try await repo.run(["init", "--initial-branch=main"])
    _ = try await repo.run(["config", "user.name", "Native QA"]); _ = try await repo.run(["config", "user.email", "native@example.invalid"])
    _ = try await repo.run(["config", "commit.gpgsign", "false"]); _ = try await repo.run(["config", "tag.gpgsign", "false"])
    var hashes: [String] = []
    for index in 0..<5 {
        try Data("version \(index)\n".utf8).write(to: root.appendingPathComponent("file"))
        try await repo.stage(["file"]); _ = try await repo.commit(message: "label row \(index)")
        hashes.append(try await repo.run(["rev-parse", "HEAD"]).text.trimmingCharacters(in: .newlines))
    }
    _ = try await repo.run(["tag", "-a", "qa-label-tag", hashes[0], "-m", "annotated label"])
    _ = try await repo.run(["branch", "qa-label-local", hashes[1]])
    _ = try await repo.run(["update-ref", "refs/remotes/qa-label/remote", hashes[2]])
    _ = try await repo.run(["update-ref", "refs/custom/qa-label-other", hashes[3]])
    let index = try Data(contentsOf: root.appendingPathComponent(".git/index")), head = try await repo.run(["rev-parse", "HEAD"]).stdout, bytes = try Data(contentsOf: root.appendingPathComponent("file"))
    let fixture=NativeLogHistoryFixtureOwner(repository:repo,preferences:defaults,selecting:true),model=fixture.model
    defer {fixture.close()}
    func wait() async throws {try await fixture.settle();precondition(!model.busy && model.error==nil,model.error ?? "Labels timeout")}
    model.reload(); try await wait(); precondition(model.referenceVisibility == .all && model.entries.count == 5)
    let selection = model.selected, original = model.entries.map(\.hash)
    let tagRow = model.entries.firstIndex { $0.hash == hashes[0] }!
    func paintedTag() throws -> String {try fixture.message(hash:hashes[0]).stringValue}
    let tagField=try fixture.message(hash:hashes[0]),painted=tagField.attributedStringValue
    var annotatedTag=false
    painted.enumerateAttribute(.logReference,in:NSRange(location:0,length:painted.length)) {value,_,_ in
        if let style=value as? LogReferenceStyle,style.label.reference.name=="refs/tags/qa-label-tag",style.pointed {annotatedTag=true}
    }
    let initialPainted=try paintedTag()
    precondition(initialPainted.contains("qa-label-tag"));precondition(annotatedTag,"Actual annotated-tag painter style missing")
    let initialProjection=model.historyProjectionEpoch
    model.toggleHistoryLabel(.tags)
    precondition(!model.busy && model.entries.map(\.hash) == original && model.selected == selection)
    try await wait()
    precondition(model.historyProjectionEpoch==initialProjection,"Normal label visibility unnecessarily replaced history")
    let hiddenPainted=try paintedTag()
    precondition(!hiddenPainted.contains("qa-label-tag") && model.entries[tagRow].references.contains { $0.name == "refs/tags/qa-label-tag" })
    let reopened = LogWindowModel(repository: repo, access: nil, labelDefaults: defaults); defer { reopened.invalidate() }
    precondition(!reopened.referenceVisibility.contains(.tags) && reopened.referenceVisibility.contains(.localBranches))
    let other = LogWindowModel(repository: GitRepository(root: root.appendingPathComponent("other-repo"), executable: executable), access: nil, labelDefaults: defaults); defer { other.invalidate() }
    precondition(other.referenceVisibility == .all)
    model.toggleHistoryWalk(.labeled); try await wait()
    precondition(model.entries.map(\.hash) == [hashes[4], hashes[2], hashes[1]])
    model.toggleHistoryLabel(.remoteBranches); try await wait(); precondition(model.entries.map(\.hash) == [hashes[4], hashes[1]])
    model.toggleHistoryLabel(.localBranches); try await wait(); precondition(model.entries.map(\.hash) == [hashes[4]])
    model.toggleHistoryLabel(.otherRefs); try await wait(); precondition(model.entries.map(\.hash) == [hashes[4]])
    model.toggleHistoryLabel(.tags); try await wait(); precondition(model.entries.map(\.hash) == [hashes[4], hashes[0]])
    precondition(model.graph[1].edges.contains { $0.endsAtNode })
    model.toggleHistoryWalk(.compressed); try await wait(); precondition(model.entries.map(\.hash) == [hashes[4], hashes[0]])
    try fixture.requireMountedLayout()
    let restoredPainted=try paintedTag()
    precondition(restoredPainted.contains("qa-label-tag"),"Compressed native projection lost the restored tag")
    let mask = model.referenceVisibility,heldBusy=try fixture.tagItem()
    precondition(heldBusy.image != nil && heldBusy.state == .on && heldBusy.isEnabled)
    model.busy = true; model.toggleHistoryLabel(.tags);heldBusy.invokeCaptured();precondition(model.referenceVisibility == mask);model.busy = false
    try await wait()
    let heldClosed=try fixture.tagItem()
    try await fixture.closeAndDrain()
    model.invalidate();model.toggleHistoryLabel(.tags);heldClosed.invokeCaptured();precondition(model.referenceVisibility == mask && model.isInvalidated)
    let afterHead = try await repo.run(["rev-parse", "HEAD"]).stdout
    let afterIndex = try Data(contentsOf: root.appendingPathComponent(".git/index")), afterBytes = try Data(contentsOf: root.appendingPathComponent("file"))
    precondition(afterHead == head && afterIndex == index && afterBytes == bytes)
    print("Native Log labels: four checked model toggles, actual annotated/local/remote/other refs, actual mounted message-column reference painter hide/show without normal history reload or metadata loss, isolated per-repository persistence, labeled/compressed rows and bridged graph, HEAD retained with hidden local label, busy/closed guards including captured native View/Labels callbacks, hidden owned native table and exact HEAD/index/work preservation passed. Displayed menu gestures remain pending.")
}

@MainActor func verifyNativeLogHistoryWalk(executable: URL) async throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent("turtlegit-log-walk-" + UUID().uuidString)
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: root) }
    let suite="TurtleGit.LogWalk.QA."+UUID().uuidString,defaults=UserDefaults(suiteName:suite)!
    defer {defaults.removePersistentDomain(forName:suite)}
    defaults.set(false,forKey:"Gravatar");defaults.set(false,forKey:"EnableGravatar")
    let repo = GitRepository(root: root, executable: executable)
    _ = try await repo.run(["init", "--initial-branch=main"])
    _ = try await repo.run(["config", "user.name", "Native QA"]); _ = try await repo.run(["config", "user.email", "native@example.invalid"])
    _ = try await repo.run(["config", "commit.gpgsign", "false"])
    let old = "old 雪\n.txt", new = "new :(glob)* 雪\n.txt", bytes = Data((0..<30).map { "line \($0)\n" }.joined().utf8)
    try bytes.write(to: root.appendingPathComponent(old)); try await repo.stage([old]); _ = try await repo.commit(message: "walk base")
    let base = try await repo.run(["rev-parse", "HEAD"]).text.trimmingCharacters(in: .newlines)
    _ = try await repo.run(["branch", "walk-side"])
    _ = try await repo.run(["mv", "--", old, new]); _ = try await repo.commit(message: "walk rename")
    _ = try await repo.run(["switch", "walk-side"])
    try Data("side\n".utf8).write(to: root.appendingPathComponent("side-file")); try await repo.stage(["side-file"]); _ = try await repo.commit(message: "walk side")
    _ = try await repo.run(["switch", "main"]); _ = try await repo.run(["merge", "--no-ff", "walk-side", "-m", "walk merge"])
    let fixture=NativeLogHistoryFixtureOwner(repository:repo,preferences:defaults),model=fixture.model
    defer {fixture.close()}
    func until(_ condition: () -> Bool) async throws {
        let deadline = Date().addingTimeInterval(30)
        while !condition() && Date() < deadline { try await Task.sleep(nanoseconds: 10_000_000) }
        precondition(condition(), model.error ?? "Walk fixture timed out")
        if !model.isInvalidated {try await fixture.settle()}
    }
    model.reload(); try await until { !model.busy }
    precondition(model.error == nil && !model.historyWalk.isActive && !model.canToggleHistoryWalk(.followRenames))
    let index = try Data(contentsOf: root.appendingPathComponent(".git/index")), head = try await repo.run(["rev-parse", "HEAD"]).stdout
    model.toggleHistoryWalk(.firstParent); try await until { !model.busy }
    precondition(model.entries.filter { !$0.hash.isEmpty }.map(\.subject) == ["walk merge", "walk rename", "walk base"])
    precondition(model.entries.first { $0.subject == "walk merge" }?.parents.count == 2)
    model.toggleHistoryWalk(.noMerges); try await until { !model.busy }
    precondition(model.entries.filter { !$0.hash.isEmpty }.map(\.subject) == ["walk rename", "walk base"])
    model.toggleHistoryWalk(.firstParent); try await until { !model.busy }
    precondition(model.entries.filter { !$0.hash.isEmpty }.count == 3)
    model.toggleHistoryWalk(.noMerges); try await until { !model.busy }
    model.toggleHistoryWalk(.fullHistory); try await until { !model.busy }; precondition(model.historyWalk.fullHistory)
    model.toggleHistoryWalk(.fullHistory); try await until { !model.busy }
    model.toggleHistoryWalk(.compressed); try await until { !model.busy }
    precondition(model.historyWalk.graphMode == .compressed && model.entries.contains { $0.hash == base } && !model.entries.contains { $0.subject == "walk rename" })
    precondition(model.entries.first?.hash == "" && model.graph.count == model.entries.count)
    model.toggleHistoryWalk(.labeled); try await until { !model.busy }
    precondition(!model.historyWalk.contains(.compressed) && model.historyWalk.contains(.labeled))
    precondition(model.entries.filter { !$0.hash.isEmpty }.map(\.subject) == ["walk merge", "walk side"])
    model.toggleHistoryWalk(.labeled); try await until { !model.busy }; precondition(!model.historyWalk.isActive)
    model.setPathScope([new]); try await until { !model.busy }
    precondition(model.canFollowRenames)
    model.allBranches = true; model.reload(); try await until { !model.busy }
    model.toggleHistoryWalk(.followRenames); try await until { !model.busy }
    precondition(model.historyWalk.followRenames && !model.allBranches && !model.showWholeProject)
    precondition(model.entries.filter { !$0.hash.isEmpty }.map(\.subject) == ["walk rename", "walk base"])
    try fixture.requireMountedLayout()
    precondition(fixture.table?.tableColumn(withIdentifier:.init("graph"))?.isHidden==true,"Follow-renames native projection kept the normal graph column")
    model.setPathScope([new, "side-file"]); try await until { !model.busy }
    precondition(!model.historyWalk.followRenames && !model.canFollowRenames)
    try FileManager.default.createDirectory(at: root.appendingPathComponent("folder"), withIntermediateDirectories: true)
    model.setPathScope(["folder"]); try await until { !model.busy }; precondition(!model.canFollowRenames)
    model.busy = true; model.toggleHistoryWalk(.firstParent); precondition(!model.historyWalk.firstParent); model.busy = false
    let staleWalk=LogControlMenus.make(model:model,kind:.walk).items.compactMap{$0 as? LogControlMenuItem}.first{$0.title==NSLocalizedString(HistoryWalkCommand.firstParent.rawValue,comment:"")}!
    try await fixture.closeAndDrain()
    model.invalidate();model.toggleHistoryWalk(.firstParent);staleWalk.invokeCaptured();precondition(model.isInvalidated && !model.historyWalk.firstParent)
    let afterIndex = try Data(contentsOf: root.appendingPathComponent(".git/index")), afterHead = try await repo.run(["rev-parse", "HEAD"]).stdout
    let afterBytes = try Data(contentsOf: root.appendingPathComponent(new))
    precondition(afterIndex == index && afterHead == head && afterBytes == bytes)
    try Data("gap\n".utf8).write(to: root.appendingPathComponent("gap-file")); try await repo.stage(["gap-file"]); _ = try await repo.commit(message: "graph omitted gap")
    let gap = try await repo.run(["rev-parse", "HEAD"]).text.trimmingCharacters(in: .newlines)
    try Data("graph path change\n".utf8).write(to: root.appendingPathComponent(new)); try await repo.stage([new]); _ = try await repo.commit(message: "graph visible path")
    let graphIndex = try Data(contentsOf: root.appendingPathComponent(".git/index")), graphHead = try await repo.run(["rev-parse", "HEAD"]).stdout
    let graphBytes = try Data(contentsOf: root.appendingPathComponent(new))
    let scopedFixture=NativeLogHistoryFixtureOwner(repository:repo,preferences:defaults),scoped=scopedFixture.model
    defer {scopedFixture.close()}
    scoped.setPathScope([new]);try await until {!scoped.busy};try await scopedFixture.settle()
    precondition(scoped.error == nil)
    let pathEntries = scoped.entries.filter { !$0.hash.isEmpty }
    precondition(pathEntries.map(\.subject) == ["graph visible path", "walk rename"])
    precondition(pathEntries[0].parents == [gap] && pathEntries[0].graphParents == [pathEntries[1].hash])
    let olderRow = scoped.entries.firstIndex { $0.hash == pathEntries[1].hash }!
    precondition(scoped.graph[olderRow].edges.contains { $0.endsAtNode })
    let graphFiles = try await repo.files(in: pathEntries[0]); precondition(graphFiles.map(\.path) == [new])
    let graphTargets = try await repo.prepareLogFileRevert(pathEntries[0], files: graphFiles, parent: true)
    precondition(graphTargets.map(\.revision) == [gap])
    let finalIndex = try Data(contentsOf: root.appendingPathComponent(".git/index")), finalHead = try await repo.run(["rev-parse", "HEAD"]).stdout
    let finalBytes = try Data(contentsOf: root.appendingPathComponent(new))
    precondition(finalIndex == graphIndex && finalHead == graphHead && finalBytes == graphBytes)
    try await scopedFixture.closeAndDrain()
    print("Native Log Walk Behavior: rewritten path graph with actual file/revert parents, all six controls with actual mounted native projections, actual first-parent/no-merge rows and retained merge parents, full-history toggle, compressed fork/merge and labeled-only views with working row, mutual mode toggles, literal rename history, all-branch/whole-project exclusion, single-file eligibility, multi/folder reset, busy/closed guards including a captured native Walk callback, hidden owned tables and exact index/HEAD/file preservation passed. Displayed gestures and per-node rollup remain pending.")
}

@MainActor func verifyNativeLogWorkingAddCommit(executable: URL) async throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent("turtlegit-log-add-commit-" + UUID().uuidString)
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: root) }
    let repo = GitRepository(root: root, executable: executable)
    _ = try await repo.run(["init", "--initial-branch=main"])
    _ = try await repo.run(["config", "user.name", "Native QA"]); _ = try await repo.run(["config", "user.email", "native@example.invalid"])
    _ = try await repo.run(["config", "commit.gpgSign", "false"])
    try Data("base\n".utf8).write(to: root.appendingPathComponent("tracked"))
    try await repo.stage(["tracked"]); _ = try await repo.commit(message: "base")
    let head = try await repo.run(["rev-parse", "HEAD"]).stdout
    try Data("working\n".utf8).write(to: root.appendingPathComponent("tracked"))
    let path = "new :(glob)* 雪\n.txt"
    try Data("new selected\n".utf8).write(to: root.appendingPathComponent(path))
    try Data("unrelated\n".utf8).write(to: root.appendingPathComponent("unrelated"))
    let preferenceName="TurtleGit.LogWorkingAddCommit."+UUID().uuidString
    let preferences=UserDefaults(suiteName:preferenceName)!
    defer{preferences.removePersistentDomain(forName:preferenceName)}
    preferences.set(true,forKey:"HintStagingMode");preferences.set(true,forKey:"AddBeforeCommit")
    preferences.set(false,forKey:"EnableGravatar")
    var log=LogWindowModel(repository:repo,access:nil,labelDefaults:preferences);defer{log.invalidate()}
    func until(_ condition: () -> Bool) async throws {
        let deadline = Date().addingTimeInterval(30)
        while !condition() && Date() < deadline { try await Task.sleep(nanoseconds: 10_000_000) }
        precondition(condition())
    }
    var requests: [(RepositoryAction, [String])] = []
    log.onWorkingFiles = { requests.append(($0, $1)) }
    log.showUnversionedFiles = true; log.reload(); try await until { !log.busy }; log.select([""])
    let index = try Data(contentsOf: root.appendingPathComponent(".git/index"))
    precondition(log.canWorkingFiles(.add, ids: [path]) && log.canWorkingFiles(.commit, ids: [path]))
    precondition(!log.canWorkingFiles(.add, ids: ["tracked"]))
    log.requestWorkingFiles(.commit, ids: [path]); try await until { !log.busy }
    precondition(requests.last?.0 == .commit && requests.last?.1 == [path])
    let commit=CommitWindowModel(repository:repo,access:nil,unversionedDefaults:preferences,dialogDefaults:preferences)
    defer{commit.invalidateForClose()}
    commit.reload(paths: requests.last!.1); try await until { !commit.busy }
    precondition(commit.scopePaths == [path] && commit.checked == [path] && !commit.showWholeProject)
    let commitIndex = try Data(contentsOf: root.appendingPathComponent(".git/index")); precondition(commitIndex == index)
    commit.invalidateForClose()
    try await until{CommitWindowModel.activeReloads==0 && CommitWindowModel.activeMetadataOperations==0 && CommitWindowModel.activePreferenceOperations==0 && !commit.fileWorkPending}
    log.requestWorkingFiles(.add, ids: [path]); try await until { !log.busy }
    precondition(requests.last?.0 == .add && requests.last?.1 == [path])
    let add=AddProgressWindowModel(repository:repo,access:nil,paths:requests.last!.1,preferences:preferences)
    defer{add.retire()}
    var completed = false
    add.onFinished = { _, ok in precondition(ok); completed = true; log.requestRepositoryRefresh() }
    add.start(); try await until { completed && !log.busy && log.files.contains { $0.path == path && $0.action == "A" } }
    let staged = try await repo.run(["show", ":" + path]).stdout
    precondition(staged == Data("new selected\n".utf8))
    let unrelated = try await repo.run(["ls-files", "--error-unmatch", "--", "unrelated"], successfulExitCodes: 0...1)
    let unchangedTracked = try await repo.run(["show", ":tracked"]).stdout
    let finalHead = try await repo.run(["rev-parse", "HEAD"]).stdout
    precondition(unrelated.exitCode == 1 && unchangedTracked == Data("base\n".utf8) && finalHead == head)
    let trackedBytes = try Data(contentsOf: root.appendingPathComponent("tracked")); precondition(trackedBytes == Data("working\n".utf8))
    let count = requests.count
    log.busy = true; log.requestWorkingFiles(.commit, ids: [path]); log.busy = false
    log.bare = true; log.requestWorkingFiles(.commit, ids: [path]); log.bare = false
    log.requestWorkingFiles(.commit, ids: ["missing"])
    log.requestWorkingFiles(.commit, ids: [path]); log.selected = [String(decoding: head, as: UTF8.self).trimmingCharacters(in: .newlines)]; try await until { !log.busy }
    precondition(requests.count == count)
    log.select([""]); log.requestWorkingFiles(.commit, ids: [path]); log.invalidate(); try await until { !log.busy }
    precondition(log.isInvalidated && requests.count == count)
    // A closed owner cannot be reopened. Retain its refusal assertions, then
    // use a fresh live owner for the independently stale unversioned Add case.
    let retiredLog=log,retiredFiles=log.files
    retiredLog.reload();retiredLog.select([""])
    precondition(retiredLog.isInvalidated && !retiredLog.busy && retiredLog.files==retiredFiles && requests.count==count)
    log=LogWindowModel(repository:repo,access:nil,labelDefaults:preferences)
    log.onWorkingFiles={requests.append(($0,$1))};log.showUnversionedFiles=true
    log.reload();try await until{!log.busy};log.select([""])
    precondition(!log.isInvalidated && log.selectedWorkingTree && log.canWorkingFiles(.add,ids:["unrelated"]))
    // Cached unversioned menu refuses Add after another client stages the file.
    try await repo.stage(["unrelated"])
    let staleIndex=try Data(contentsOf:root.appendingPathComponent(".git/index"))
    log.error=nil;log.requestWorkingFiles(.add,ids:["unrelated"]);try await until{!log.busy}
    let staleIndexAfter=try Data(contentsOf:root.appendingPathComponent(".git/index")),staleHead=try await repo.run(["rev-parse","HEAD"]).stdout
    precondition(log.error != nil && requests.count==count && staleIndexAfter==staleIndex && staleHead==head && retiredLog.isInvalidated)
    let staleUnknownBytes=try Data(contentsOf:root.appendingPathComponent("unrelated")),staleTrackedBytes=try Data(contentsOf:root.appendingPathComponent("tracked"))
    precondition(staleUnknownBytes==Data("unrelated\n".utf8) && staleTrackedBytes==Data("working\n".utf8))
    add.retire();try await until{AddProgressWindowModel.activeOperations==0}
    print("Native Log working Add/Commit: literal selected path handoffs, actual Commit model scope/checks without committing, actual Add progress stages only selected path and refreshes Log, tracked index/work and HEAD preserved, busy/bare/empty/selection/invalidation guards, permanent retired-owner refusal and fresh successor stale-Add refusal with exact index/HEAD/working bytes retained passed. Root handoffs injected; no windows shown.")
}

@MainActor func verifyNativeLogParentWorkingComparison(executable: URL) async throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent("turtlegit-log-parent-" + UUID().uuidString)
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: root) }
    let repo = GitRepository(root: root, executable: executable)
    _ = try await repo.run(["init", "--initial-branch=main"])
    _ = try await repo.run(["config", "user.name", "Native QA"]); _ = try await repo.run(["config", "user.email", "native@example.invalid"])
    _ = try await repo.run(["config", "commit.gpgSign", "false"])
    let old = "old 雪\n.txt", new = "new 雪\n.txt"
    let renameBytes = Data((0..<30).map { "rename line \($0)\n" }.joined().utf8)
    try renameBytes.write(to: root.appendingPathComponent(old))
    try Data("base\n".utf8).write(to: root.appendingPathComponent("keep"))
    try Data("removed\n".utf8).write(to: root.appendingPathComponent("deleted"))
    try await repo.stage([old, "keep", "deleted"]); _ = try await repo.commit(message: "A parent subject longer than twenty three characters")
    let base = try await repo.run(["rev-parse", "HEAD"]).text.trimmingCharacters(in: .newlines)
    _ = try await repo.run(["branch", "side"])
    _ = try await repo.run(["mv", "--", old, new]); _ = try await repo.run(["rm", "--", "deleted"])
    try Data("committed change\n".utf8).write(to: root.appendingPathComponent("keep"))
    try await repo.stage(["keep"]); _ = try await repo.commit(message: "rename delete modify")
    let changed = try await repo.run(["rev-parse", "HEAD"]).text.trimmingCharacters(in: .newlines)
    let workingBytes = Data([0xff, 13, 10]); try workingBytes.write(to: root.appendingPathComponent("keep"))
    let log = LogWindowModel(repository: repo, access: nil); defer { log.invalidate() }
    log.clipboard = NSPasteboard(name: NSPasteboard.Name("TurtleGit-parent-groups-" + UUID().uuidString))
    defer { log.clipboard.releaseGlobally() }
    func until(_ condition: () -> Bool) async throws {
        let deadline = Date().addingTimeInterval(30)
        while !condition() && Date() < deadline { try await Task.sleep(nanoseconds: 10_000_000) }
        precondition(condition())
    }
    log.reload(); try await until { !log.busy }; log.select([changed])
    try await until { log.files.count == 3 && log.parentMetadata[changed] != nil }
    let renameIDs = Set(log.files.filter { $0.path == new }.map(\.id))
    let beforeCopyIndex = try Data(contentsOf: root.appendingPathComponent(".git/index"))
    log.copyFiles(renameIDs, information: .all)
    precondition(log.clipboard.string(forType: .string) == "Path\tExtension\tStatus\tLines added\tLines removed\n" + new + " (from " + old + ")\t.txt\tRenamed\t0\t0\n")
    log.copyFiles(renameIDs, information: .fullPaths); precondition(log.clipboard.string(forType: .string) == root.appendingPathComponent(new).path + "\n")
    log.copyFiles(renameIDs, information: .names); precondition(log.clipboard.string(forType: .string) == new + "\n")
    let afterCopyIndex = try Data(contentsOf: root.appendingPathComponent(".git/index"))
    precondition(beforeCopyIndex == afterCopyIndex)
    precondition(log.fileParentComparisonTitle(Set(log.files.map(\.id)))?.contains("A parent subject lon...") == true && log.fileParentComparisonTitle(Set(log.files.map(\.id)))?.contains(String(base.prefix(8))) == true)
    var requests: [(ComparisonRevision, ComparisonRevision, [String])] = []
    log.onFileCompare = { requests.append(($0, $1, $2)) }
    let ids = Set([new, "keep", "deleted"])
    let index = try await repo.run(["ls-files", "--stage", "-z"]).stdout
    precondition(log.canCompareFilesWithParent(ids)); log.compareFiles(ids, parentWorkingTree: true)
    let request = requests.last!; precondition(request.0 == .revision(base) && request.1 == .workingTree && Set(request.2) == ids)
    let snapshot = try await repo.revisionFileComparison(from: request.0, to: request.1, paths: request.2)
    let kept = try await repo.comparisonFile(snapshot, path: "keep")
    let renamed = try await repo.comparisonFile(snapshot, path: new)
    let deleted = try await repo.comparisonFile(snapshot, path: "deleted")
    precondition(kept.base.bytes == Data("base\n".utf8) && kept.destination.bytes == workingBytes)
    precondition(renamed.base.bytes == renameBytes && renamed.destination.bytes == renameBytes && snapshot.files.contains { $0.path == new && $0.oldPath == old })
    precondition(deleted.base.bytes == Data("removed\n".utf8) && deleted.destination.bytes.isEmpty)
    let unchangedIndex = try await repo.run(["ls-files", "--stage", "-z"]).stdout
    let unchangedHead = try await repo.run(["rev-parse", "HEAD"]).text.trimmingCharacters(in: .newlines)
    precondition(unchangedIndex == index && unchangedHead == changed)
    let count = requests.count
    log.busy = true; log.compareFiles(ids, parentWorkingTree: true); log.busy = false
    log.bare = true; log.compareFiles(ids, parentWorkingTree: true); log.bare = false
    log.compareFiles(["absent"], parentWorkingTree: true)
    log.select([base]); precondition(log.fileParentComparisonTitle(Set(log.files.map(\.id))) == nil); log.compareFiles(ids, parentWorkingTree: true)
    log.select([""]); precondition(log.fileParentComparisonTitle(Set(log.files.map(\.id))) == nil); log.compareFiles(ids, parentWorkingTree: true)
    log.selected = [base, changed]; log.compareFiles(ids, parentWorkingTree: true)
    precondition(requests.count == count)
    // A real merge retains the parent corresponding to the currently listed first-parent files.
    _ = try await repo.run(["restore", "--", "keep"]); _ = try await repo.run(["switch", "side"])
    try Data("side\n".utf8).write(to: root.appendingPathComponent("side-file"))
    try await repo.stage(["side-file"]); _ = try await repo.commit(message: "side")
    _ = try await repo.run(["switch", "main"]); _ = try await repo.run(["merge", "--no-ff", "side", "-m", "merge side"])
    let merge = try await repo.run(["rev-parse", "HEAD"]).text.trimmingCharacters(in: .newlines)
    log.reload(); try await until { !log.busy }; log.select([merge])
    try await until { log.files.contains { $0.path == "side-file" } && log.parentMetadata[merge]?.count == 2 }
    let sideIDs = Set(log.files.filter { $0.path == "side-file" }.map(\.id))
    log.compareFiles(sideIDs, parentWorkingTree: true); precondition(requests.last?.0 == .revision(changed))
    precondition(log.fileTableRows.filter { $0.header != nil }.count == 2)
    let secondParentDeleted = log.files.first { $0.path == "deleted" && $0.parentIndex == 1 }!
    let secondParentKept = log.files.first { $0.path == "keep" && $0.parentIndex == 1 }!
    let pair = try await repo.historicalFilePairComparison(revision: merge, files: [secondParentDeleted, secondParentKept])
    let pairDocument = try await repo.comparisonFile(pair, path: "keep")
    precondition(pair.from == .revision(log.revision!.parents[1]) && pairDocument.base.bytes == Data("removed\n".utf8))
    // Build a second real merge with the same modified path in both parent groups.
    _ = try await repo.run(["branch", "duplicate-side"])
    try Data("left\n".utf8).write(to: root.appendingPathComponent("keep")); try await repo.stage(["keep"]); _ = try await repo.commit(message: "left")
    let left = try await repo.run(["rev-parse", "HEAD"]).text.trimmingCharacters(in: .newlines)
    _ = try await repo.run(["switch", "duplicate-side"])
    try Data("right\n".utf8).write(to: root.appendingPathComponent("keep")); try await repo.stage(["keep"]); _ = try await repo.commit(message: "right")
    let right = try await repo.run(["rev-parse", "HEAD"]).text.trimmingCharacters(in: .newlines)
    _ = try await repo.run(["switch", "main"]); _ = try await repo.run(["merge", "--no-ff", "duplicate-side", "-m", "duplicates"], successfulExitCodes: 0...1)
    try Data("merged\n".utf8).write(to: root.appendingPathComponent("keep")); try await repo.stage(["keep"]); _ = try await repo.commit(message: "resolved duplicates")
    let duplicateMerge = try await repo.run(["rev-parse", "HEAD"]).text.trimmingCharacters(in: .newlines)
    log.reload(); try await until { !log.busy }; log.select([duplicateMerge])
    try await until { log.files.count == 2 && log.parentMetadata[duplicateMerge]?.count == 2 }
    let duplicates = Set(log.files.map(\.id)); precondition(duplicates.count == 2 && log.files.allSatisfy { $0.path == "keep" })
    precondition(log.fileTableRows.count == 4 && log.fileTableRows.filter { $0.header != nil }.count == 2)
    log.fileTableSelection.wrappedValue = Set(log.fileTableRows.map(\.id)); precondition(log.selectedFiles == GitPathSet(duplicates))
    log.filterPaths = "missing"; precondition(log.fileTableRows.isEmpty); log.filterPaths = ""
    let rightID = log.files.first { $0.parentIndex == 1 }!.id
    let leftID = log.files.first { $0.parentIndex == 0 }!.id
    log.fileTableSelection.wrappedValue = Set(([leftID]).map(GitPathRowIdentity.encode))
    log.fileTableSelection.wrappedValue = Set((duplicates).map(GitPathRowIdentity.encode))
    precondition(log.fileSelectionMark == rightID && log.fileParentComparisonTitle(duplicates)?.contains(String(right.prefix(8))) == true)
    precondition(log.fileParentComparisonTitle([rightID])?.contains(String(right.prefix(8))) == true)
    var batches: [[(ComparisonRevision, ComparisonRevision, [String])]] = []
    log.onFileComparisons = { batches.append($0) }
    log.compareFiles(duplicates); precondition(batches.last!.map { $0.0 } == [.revision(left), .revision(right)] && batches.last!.allSatisfy { $0.1 == .revision(duplicateMerge) && $0.2 == ["keep"] })
    log.compareFiles(duplicates, parentWorkingTree: true); precondition(batches.last!.allSatisfy { $0.1 == .workingTree })
    for request in batches.first! {
        let snapshot = try await repo.revisionFileComparison(from: request.0, to: request.1, paths: request.2)
        let document = try await repo.comparisonFile(snapshot, path: "keep")
        precondition(document.base.bytes == Data((request.0 == .revision(left) ? "left\n" : "right\n").utf8) && document.destination.bytes == Data("merged\n".utf8))
    }
    precondition(!log.canCompareFilePair(duplicates))
    var patch = Data(); log.onUnifiedDiff = { patch = $0; _ = $1 }
    log.selectedFileDiff(duplicates); try await until { !log.busy }
    let text = String(decoding: patch, as: UTF8.self)
    precondition(text.contains("-left") && text.contains("-right") && text.components(separatedBy: "+merged").count == 3)
    log.copyFiles(duplicates, information: .relativePaths); precondition(log.clipboard.string(forType: .string) == "keep\nkeep\n")
    log.copyFiles(duplicates, information: .all)
    precondition(log.clipboard.string(forType: .string) == "Path\tExtension\tStatus\tLines added\tLines removed\nkeep\t\tModified\t1\t1\nkeep\t\tModified\t1\t1\n")
    let mergedClipboard = log.clipboard.string(forType: .string)
    let headerIDs = Set(log.fileTableRows.filter { $0.header != nil }.map(\.id))
    precondition(!log.canCopyFiles(headerIDs)); log.copyFiles(headerIDs, information: .all)
    log.filterPaths = "missing"; precondition(!log.canCopyFiles(duplicates)); log.copyFiles(duplicates, information: .all); log.filterPaths = ""
    precondition(log.clipboard.string(forType: .string) == mergedClipboard)
    var ownedTrash: [URL] = []; defer { for file in ownedTrash { try? FileManager.default.removeItem(at: file) } }
    var restoreResults: [String] = [], restoreFailures: [String] = [], restoreChanges = 0
    log.showHistoricalRevertResult = { restoreResults.append($0) }
    log.handleHistoricalRevertFailure = { restoreFailures.append($0); return true }
    log.onRevisionChanged = { _ in restoreChanges += 1 }
    try Data("untouched stage\n".utf8).write(to: root.appendingPathComponent("untouched-stage")); try await repo.stage(["untouched-stage"])
    log.revertHistoricalFiles([rightID], parent: true)
    try await until { !log.busy && restoreResults.count == 1 && log.files.count == 2 }
    ownedTrash += log.historicalRevertTrash
    let rightWork = try Data(contentsOf: root.appendingPathComponent("keep")), rightIndex = try await repo.run(["show", ":keep"]).stdout
    precondition(rightWork == Data("right\n".utf8) && rightIndex == rightWork && restoreResults[0].contains(right) && restoreFailures.isEmpty)
    try await until { !log.busy && log.files.count == 2 }
    log.revertHistoricalFiles(duplicates, parent: false)
    try await until { !log.busy && restoreResults.count == 2 && log.files.count == 2 }
    ownedTrash += log.historicalRevertTrash
    let mergeWork = try Data(contentsOf: root.appendingPathComponent("keep")), mergeIndex = try await repo.run(["show", ":keep"]).stdout
    let untouchedStage = try await repo.run(["show", ":untouched-stage"]).stdout, restoreHead = try await repo.run(["rev-parse", "HEAD"]).text.trimmingCharacters(in: .newlines)
    precondition(mergeWork == Data("merged\n".utf8) && mergeIndex == mergeWork && untouchedStage == Data("untouched stage\n".utf8) && restoreHead == duplicateMerge && restoreChanges == 2)
    let restoredCount = restoreResults.count
    log.revertHistoricalFiles(duplicates, parent: true); log.selected = [left]; try await until { !log.busy }
    precondition(restoreResults.count == restoredCount && restoreChanges == 2)
    log.selected = [duplicateMerge]; log.bare = true; precondition(!log.canRevertHistoricalFiles(duplicates, parent: true)); log.bare = false
    log.revertHistoricalFiles(duplicates, parent: true); log.invalidate(); try await until { !log.busy }
    precondition(restoreResults.count == restoredCount && restoreChanges == 2)
    print("Native historical Log file Revert: actual parent-2 and current-revision checkout changes selected work/index, duplicate-parent rows counted, per-revision summaries, unchanged HEAD/unrelated staged blob, stale selection/bare/invalidation refusal passed. Failure/result dialogs injected; owned Trash cleanup deferred; no windows shown.")
    let mergeCount = batches.count; log.invalidate(); log.compareFiles(duplicates, parentWorkingTree: true)
    precondition(!log.canCompareFilesWithParent(duplicates) && batches.count == mergeCount)
    print("Native grouped merge file list: duplicate occurrence identities, two headers, nonselectable headers/filtering, parent-specific menu title, batch base/working comparison bytes, duplicate unified patches, raw clipboard paths and parent-2 deleted pair passed. Root viewer callback injected; no windows shown.")
    print("Native Log parent-working comparison: parent subject/hash title, pinned first-parent routing, real renamed/deleted/raw working bytes via root comparison engine, unchanged HEAD/index, root/working/multi/empty/busy/bare/invalidated refusal and real merge first-parent mapping passed. Root viewer handoff injected; no windows shown.")
}

@MainActor func verifyNativeLogUnifiedViewerRouting(executable: URL) async throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent("turtlegit-log-viewer-" + UUID().uuidString)
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: root) }
    let repo = GitRepository(root: root, executable: executable)
    _ = try await repo.run(["init", "--initial-branch=main"])
    _ = try await repo.run(["config", "user.name", "Native QA"]); _ = try await repo.run(["config", "user.email", "native@example.invalid"])
    _ = try await repo.run(["config", "commit.gpgSign", "false"])
    let path = "viewer 雪\n.txt"
    try Data("committed\n".utf8).write(to: root.appendingPathComponent(path))
    try await repo.stage([path]); _ = try await repo.commit(message: "initial")
    let head = try await repo.run(["rev-parse", "HEAD"]).text.trimmingCharacters(in: .newlines)
    try Data("changed\n".utf8).write(to: root.appendingPathComponent(path))
    let log = LogWindowModel(repository: repo, access: nil); defer { log.invalidate() }
    func wait() async throws {
        let deadline = Date().addingTimeInterval(30)
        while log.busy && Date() < deadline { try await Task.sleep(nanoseconds: 10_000_000) }
        precondition(!log.busy)
    }
    log.reload(); try await wait(); log.select([""])
    let index = try await repo.run(["ls-files", "--stage", "-z"]).stdout
    let saved = UnifiedDiffViewerPreferences.load(); defer { saved.save() }
    // Invalid configuration exercises the real selection path without opening an application.
    let invalid = UnifiedDiffViewerPreferences(enabled: true, applicationPath: "invalid viewer")
    invalid.save(); log.diff(); try await wait()
    precondition(log.error == UnifiedDiffViewerFailure.application.localizedDescription && log.unifiedWindow == nil && UnifiedDiffApplication.activeRequests == 0)
    log.error = nil
    UnifiedDiffViewerPreferences(enabled: false, applicationPath: "invalid viewer").save()
    log.diff(alternate: true); try await wait()
    precondition(log.error == UnifiedDiffViewerFailure.application.localizedDescription && log.unifiedWindow == nil)
    log.error = nil; invalid.save()
    let useExternal = try await UnifiedDiffApplication.openExternal(Data(), alternate: true)
    precondition(!useExternal) // Shift inverts enabled external selection to built-in.
    var handoffs = 0, patch = Data(), alternate = false
    log.onUnifiedDiff = { patch = $0; alternate = $1; handoffs += 1 }
    log.diff(path: path, alternate: true); try await wait()
    let expected = try await repo.run(["diff", "--no-ext-diff", "--no-textconv", "--no-color", head, "--", path]).stdout
    precondition(handoffs == 1 && alternate && patch == expected)
    // Change selection before the asynchronous Git read resumes: all routes drop stale handoffs.
    let before = handoffs
    log.diff(); log.selected = [head]; try await wait(); precondition(handoffs == before)
    log.diff(); log.selected = [""]; try await wait(); precondition(handoffs == before)
    log.selectedFileDiff([path]); log.selected = [head]; try await wait(); precondition(handoffs == before)
    log.select([""]); log.diff(); log.invalidate(); try await wait()
    precondition(log.isInvalidated && handoffs == before && log.error == nil && log.unifiedWindow == nil)
    log.diff(); log.selectedFileDiff([path]); precondition(!log.busy && handoffs == before)
    let finalIndex = try await repo.run(["ls-files", "--stage", "-z"]).stdout
    let finalHead = try await repo.run(["rev-parse", "HEAD"]).text.trimmingCharacters(in: .newlines)
    let finalBytes = try Data(contentsOf: root.appendingPathComponent(path))
    precondition(finalIndex == index && finalHead == head && finalBytes == Data("changed\n".utf8))
    print("Native Log unified viewer routing: whole working-tree external selection and disabled+Shift validation, enabled+Shift built-in choice, exact literal-path patch and alternate handoff, stale working/revision/selected-file reads and invalidated-model refusal passed. Invalid viewer path prevents application launch; successful viewer handoff injected; HEAD/index/working bytes preserved.")
}

private final class NativeDeferredProjectionGate:@unchecked Sendable {
    private let condition=NSCondition()
    private var released=false,started=false
    var entered:Bool {condition.lock();defer{condition.unlock()};return started}
    func open(){condition.lock();released=true;condition.broadcast();condition.unlock()}
    func hold(_ cancellation:OperationCancellation)throws {
        condition.lock();started=true
        while !released {
            if cancellation.isCancelled {condition.unlock();throw OperationCancellationFailure.cancelled}
            _=condition.wait(until:Date().addingTimeInterval(0.01))
        }
        condition.unlock();try cancellation.check()
    }
}
@MainActor func verifyNativeLogDeferredRefresh(executable: URL) async throws {
    struct Failure:Error,CustomStringConvertible {let description:String}
    let root = ProcessInfo.processInfo.environment["TURTLEGIT_NATIVE_DEFERRED_ROOT"].map{URL(fileURLWithPath:$0)} ?? FileManager.default.temporaryDirectory.appendingPathComponent("turtlegit-log-refresh-" + UUID().uuidString)
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: root) }
    let suite="TurtleGit.LogDeferredRefresh."+UUID().uuidString
    guard let preferences=UserDefaults(suiteName:suite) else {throw Failure(description:"Private Log refresh preferences unavailable")}
    defer{preferences.removePersistentDomain(forName:suite)}
    preferences.set(true,forKey:"LogIncludeWorkingTreeChanges");preferences.set(true,forKey:"AddBeforeCommit")
    preferences.set(false,forKey:"UseLibgit2");preferences.set(false,forKey:"EnableGravatar")
    UnifiedDiffViewerPreferences(enabled:false,applicationPath:"").save(to:preferences)
    let repo = GitRepository(root: root, executable: executable,askpass:nil,libgit2Configuration:.init(mask:0))
    _ = try await repo.run(["init", "--initial-branch=main"])
    for(key,value)in[("user.name","Native QA"),("user.email","native@example.invalid"),("commit.gpgSign","false"),("core.hooksPath","/dev/null")] {_ = try await repo.run(["config",key,value])}
    @MainActor func commit(_ value: String) async throws -> String {
        try Data((value + "\n").utf8).write(to: root.appendingPathComponent("file"))
        try await repo.stage(["file"]); _ = try await repo.commit(message: value)
        return try await repo.run(["rev-parse", "HEAD"]).text.trimmingCharacters(in: .newlines)
    }
    let initial = try await commit("initial")
    let log = LogWindowModel(repository: repo, access: nil,labelDefaults:preferences)
    var models=[log],controllers:[LogWindowController]=[],starts=0
    var reloadAdmissions:[ObjectIdentifier:Int]=[:]
    @MainActor func admissions(_ model:LogWindowModel)->Int {reloadAdmissions[ObjectIdentifier(model),default:0]}
    @MainActor func observeReloadAdmissions(_ model:LogWindowModel) {
        let identifier=ObjectIdentifier(model),previous=model.onFindReferenceRefresh
        model.onFindReferenceRefresh={
            reloadAdmissions[identifier,default:0] += 1
            previous?() // Keep the native controller's reference picker refresh.
        }
    }
    observeReloadAdmissions(log)
    var gate:CheckedContinuation<Void,Never>?,otherGate:CheckedContinuation<Void,Never>?
    let projection=NativeDeferredProjectionGate()
    @MainActor func pending(_ model:LogWindowModel)->Bool {model.pendingHistoryLoads>0 || model.historyProjectionWorkPending || model.unifiedComparisonReadPending || model.fileNavigationReadPending}
    @MainActor func diagnostics(_ model:LogWindowModel)->String {
        "busy=\(model.busy) loadingHistory=\(model.loadingHistory) pendingHistoryLoads=\(model.pendingHistoryLoads) projection=\(model.historyProjectionWorkPending) unified=\(model.unifiedComparisonReadPending) fileRead=\(model.fileNavigationReadPending) invalidated=\(model.isInvalidated) reloadAdmissions=\(admissions(model)) selected=\(model.selected.sorted()) workingSelected=\(model.selectedWorkingTree) workingSnapshot=\(model.workingTreeSnapshot != nil) showWorking=\(model.showWorkingTree) referencePicker=\(model.referencePickerBlocked) canInspect=\(model.canInspectHistory) starts=\(starts) gate=\(gate != nil) otherGate=\(otherGate != nil) projectionEntered=\(projection.entered) entries=\(model.entries.count)/\(model.entries.prefix(12).map{String($0.hash.prefix(12))}) error=\(String(reflecting:model.error)) backend=\(String(describing:repo.libgit2Configuration))"
    }
    @MainActor func until(_ stage:String,_ model:LogWindowModel,_ condition:()->Bool)async throws {
        let deadline=Date().addingTimeInterval(30)
        while !condition(),Date()<deadline {try await Task.sleep(nanoseconds:10_000_000)}
        guard condition() else {
            let message="Log deferred refresh stage [\(stage)] timed out; "+diagnostics(model)
            try? message.write(to:root.deletingLastPathComponent().appendingPathComponent("log-deferred-diagnostic.txt"),atomically:true,encoding:.utf8)
            throw Failure(description:message)
        }
    }
    @MainActor func require(_ condition:Bool,_ stage:String,_ model:LogWindowModel)throws {guard condition else{throw Failure(description:"Log deferred refresh stage [\(stage)] failed; "+diagnostics(model))}}
    @MainActor func release(){let held=gate;gate=nil;held?.resume()}
    @MainActor func releaseOther(){let held=otherGate;otherGate=nil;held?.resume()}
    @MainActor func cleanup()async {
        projection.open();models.forEach{$0.invalidate()};release();releaseOther();controllers.forEach{$0.close()}
        for _ in 0..<3000 {if models.allSatisfy({!pending($0)}) {break};try? await Task.sleep(nanoseconds:10_000_000)}
    }
    do {
        log.reload();try await until("initial history/working row",log){!log.busy && log.pendingHistoryLoads==0 && log.entries.contains{$0.hash==initial} && log.workingTreeSnapshot != nil}
        log.select([""])
        try require(log.selectedWorkingTree,"initial working selection",log)
        let subscription=log.$busy.dropFirst().sink{if $0 {starts += 1}};defer{subscription.cancel()}
        log.onUnifiedDiff={_,_ in await withCheckedContinuation{gate=$0}}
        log.diff();try await until("first held unified handoff",log){log.busy && gate != nil}
        let updated=try await commit("updated while viewer handoff waits"),heldAdmissions=admissions(log)
        for _ in 0..<5 {log.requestRepositoryRefresh()}
        log.reload() // Direct Reload must also survive the captured owner.
        try require(starts==1 && log.busy && admissions(log)==heldAdmissions && !log.entries.contains{$0.hash==updated},"busy refresh/manual coalescing",log)
        release();try await until("released handoff publishes latest HEAD",log){!log.busy && log.pendingHistoryLoads==0 && log.entries.contains{$0.hash==updated}}
        try require(starts==2 && log.error==nil,"one deferred reload",log)
        let beforeIdle=starts
        for _ in 0..<5 {log.requestRepositoryRefresh()}
        try await until("idle notifications coalesce",log){starts>beforeIdle && !log.busy && log.pendingHistoryLoads==0}
        try require(starts==beforeIdle+1,"idle single reload count",log)
        let manualHead=try await commit("manual reload consumes pending"),beforeManual=starts
        log.requestRepositoryRefresh();log.reload()
        try await until("manual consumes queued refresh",log){!log.busy && log.pendingHistoryLoads==0 && log.entries.contains{$0.hash==manualHead}}
        try require(starts==beforeManual+1,"manual single reload count",log)
        let blockedAdmissions=admissions(log),beforePicker=starts
        log.referencePickerBlocked=true
        for _ in 0..<5 {log.requestRepositoryRefresh()}
        await Task.yield();await Task.yield()
        try require(admissions(log)==blockedAdmissions && starts==beforePicker,"reference picker holds pending refresh",log)
        log.referencePickerBlocked=false
        try await until("unblocked reference picker retains refresh",log){admissions(log)==blockedAdmissions+1 && !log.busy && log.pendingHistoryLoads==0}
        try require(starts==beforePicker+1,"one refresh after reference picker",log)
        let beforeClose=starts,retiredAdmissions=admissions(log)
        log.requestRepositoryRefresh();log.invalidate()
        try await Task.sleep(nanoseconds:20_000_000)
        try require(log.isInvalidated && starts==beforeClose && !log.busy,"close cancels queued refresh",log)
        log.reload();log.select([""]);log.diff()
        await Task.yield()
        try require(log.isInvalidated && admissions(log)==retiredAdmissions && starts==beforeClose && gate==nil && !pending(log),"retired reload/diff remains inert",log)

        // A closed Log is permanently retired. A reopened window is a new owner,
        // rather than attempting to resurrect the original invalidated model.
        let successor=LogWindowController(repository:repo,access:nil,labelDefaults:preferences,savesColumnLayout:false,savesGeometry:false,loadsImmediately:false)
        controllers.append(successor);let reopened=successor.model;models.append(reopened);observeReloadAdmissions(reopened)
        successor.window?.alphaValue=0;successor.window?.setFrameOrigin(.init(x:-24000,y:-24000));successor.showWindow(nil)
        reopened.reload();try await until("fresh successor history",reopened){!reopened.busy && reopened.pendingHistoryLoads==0 && reopened.workingTreeSnapshot != nil}
        reopened.select([""]);reopened.onUnifiedDiff={_,_ in await withCheckedContinuation{otherGate=$0}}
        reopened.diff();try await until("fresh successor held comparison",reopened){reopened.busy && otherGate != nil && reopened.unifiedComparisonReadPending}
        let afterClosed=try await commit("closed model must not revive")
        reopened.requestRepositoryRefresh()
        var closed=0,earlyClose=false
        successor.onClosed={closed += 1;earlyClose = earlyClose || pending(reopened)}
        successor.window?.performClose(nil)
        try require(closed==0 && reopened.unifiedComparisonReadPending,"Close retains actual held worker",reopened)
        releaseOther()
        try await until("deferred native Close drains comparison",reopened){closed==1 && reopened.isInvalidated && !pending(reopened) && successor.window?.isVisible==false}
        try require(!earlyClose && !reopened.entries.contains{$0.hash==afterClosed},"closed worker cannot publish deferred refresh",reopened)

        let concurrent=LogWindowModel(repository:repo,access:nil,labelDefaults:preferences);models.append(concurrent);observeReloadAdmissions(concurrent)
        concurrent.reload();try await until("concurrent cohort initial history",concurrent){!concurrent.busy && concurrent.pendingHistoryLoads==0 && concurrent.entries.contains{$0.hash==afterClosed}}
        concurrent.select([afterClosed])
        let ordinaryProjection=concurrent.readHistoryProjection
        concurrent.readHistoryProjection={input in if input.isFinal {try projection.hold(input.cancellation)};return try ordinaryProjection(input)}
        concurrent.reload();try await until("held final history projection",concurrent){projection.entered && concurrent.loadingHistory}
        concurrent.onUnifiedDiff={_,_ in await withCheckedContinuation{otherGate=$0}}
        concurrent.diff();try await until("immutable diff during history projection",concurrent){otherGate != nil && concurrent.unifiedComparisonReadPending}
        projection.open()
        try await until("history settles before unified worker",concurrent){!concurrent.loadingHistory && concurrent.pendingHistoryLoads==0 && !concurrent.historyProjectionWorkPending}
        try require(concurrent.busy && concurrent.unifiedComparisonReadPending,"history completion retains comparison busy ownership",concurrent)
        let concurrentAdmissions=admissions(concurrent)
        for _ in 0..<5 {concurrent.requestRepositoryRefresh()}
        try require(admissions(concurrent)==concurrentAdmissions,"refresh waits for overlapping comparison",concurrent)
        releaseOther();concurrent.readHistoryProjection=ordinaryProjection
        try await until("overlapping owners drain and refresh once",concurrent){!concurrent.busy && !pending(concurrent) && admissions(concurrent)==concurrentAdmissions+1}
        try require(concurrent.error==nil,"same-selection history settlement preserves accepted unified handoff",concurrent)
        concurrent.select([""]);concurrent.diff()
        try await until("selection cancellation held worker",concurrent){otherGate != nil && concurrent.unifiedComparisonReadPending}
        concurrent.select([initial])
        try require(concurrent.busy && concurrent.unifiedComparisonReadPending,"selection cancellation retains actual worker drain",concurrent)
        releaseOther();try await until("selection cancellation drains without stale error",concurrent){!concurrent.busy && !pending(concurrent)}
        try require(concurrent.error==nil && concurrent.selected==[initial],"selection cancellation preserves successor selection",concurrent)
        await cleanup()
        try require(models.allSatisfy{!pending($0)} && controllers.allSatisfy{$0.window?.isVisible != true && $0.window?.attachedSheet==nil},"all owned models/windows drained",concurrent)
        print("Native deferred Log refresh: real held unified handoff, latest HEAD, busy/idle/manual/reference-picker coalescing, permanently retired refusal, fresh native successor Close drain, overlapping history/comparison ownership and selection cancellation passed. Private preferences/backend, injected handoff/projection gates; owned windows hidden/offscreen and closed.")
        print("PASS: Log deferred refresh family")
    } catch {await cleanup();throw error}
}

@MainActor func verifyNativeLogWorkingConflicts(executable: URL) async throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent("turtlegit-log-conflict-" + UUID().uuidString)
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: root) }
    let repo = GitRepository(root: root, executable: executable)
    _ = try await repo.run(["init", "--initial-branch=main"])
    _ = try await repo.run(["config", "user.name", "Native QA"]); _ = try await repo.run(["config", "user.email", "native@example.invalid"])
    _ = try await repo.run(["config", "commit.gpgSign", "false"])
    let first = "-conflict 雪\n[*].txt", second = "second.txt", normal = "normal.txt"
    for path in [first, second, normal] { try Data("base\n".utf8).write(to: root.appendingPathComponent(path)) }
    try await repo.stage([first, second, normal]); _ = try await repo.commit(message: "base")
    _ = try await repo.run(["checkout", "-b", "side"])
    for path in [first, second] { try Data("theirs\n".utf8).write(to: root.appendingPathComponent(path)) }
    try await repo.stage([first, second]); _ = try await repo.commit(message: "theirs")
    _ = try await repo.run(["checkout", "main"])
    for path in [first, second] { try Data("mine\n".utf8).write(to: root.appendingPathComponent(path)) }
    try await repo.stage([first, second]); _ = try await repo.commit(message: "mine")
    let head = try await repo.run(["rev-parse", "HEAD"]).stdout
    struct WorkingConflictCheckFailure: Error, CustomStringConvertible {
        let description: String
    }
    var requests: [(RepositoryAction, [String])] = [], comparisons: [[String]] = []
    func makeLog() -> LogWindowModel {
        let model = LogWindowModel(repository: repo, access: nil)
        model.onConflictAction = { requests.append(($0, $1)) }
        model.onFileCompare = { _, _, paths in comparisons.append(paths) }
        return model
    }
    var log = makeLog(); defer { log.invalidate() }
    func requireLog(_ condition: Bool, _ phase: String) throws {
        guard condition else {
            throw WorkingConflictCheckFailure(description: "Log working-conflict " + phase
                + "; retired=\(log.isInvalidated), busy=\(log.busy), selected=\(log.selected), working=\(log.selectedWorkingTree)"
                + ", conflicts=\(log.workingConflictPaths([first, second])), rebase=\(log.conflictRebase), requests=\(requests.count), error=\(String(describing: log.error))")
        }
    }
    func waitLog() async throws {
        let deadline = Date().addingTimeInterval(30)
        while log.busy && Date() < deadline { try await Task.sleep(nanoseconds: 10_000_000) }
        try requireLog(!log.busy, "operation did not drain")
    }
    func refreshLog() async throws {
        try requireLog(!log.isInvalidated, "refresh requires a live owner")
        log.reload(); try await waitLog()
        try requireLog(log.error == nil, "refresh failed")
        log.select([""])
        try requireLog(log.selectedWorkingTree && !log.workingConflictPaths([first, second]).isEmpty, "working rows not accepted")
    }
    for action in [RepositoryAction.editConflict, .resolveCurrent, .resolveMine, .resolveTheirs] { precondition(action.icon.contextImage() != nil) }
    for choice in [ResolveChoice.current, .mine, .theirs] {
        _ = try await repo.run(["reset", "--hard", "main"])
        let merge = try await repo.run(["merge", "--no-edit", "side"], successfulExitCodes: 0...1); precondition(merge.exitCode == 1)
        try Data("unrelated index\n".utf8).write(to: root.appendingPathComponent(normal)); try await repo.stage([normal])
        try Data("unrelated working\n".utf8).write(to: root.appendingPathComponent(normal))
        try await refreshLog(); precondition(log.workingConflictPaths([first, second, normal]).count == 2 && !log.conflictRebase)
        let initialFiles = log.files, index = try Data(contentsOf: root.appendingPathComponent(".git/index"))
        let otherIndex = try await repo.run(["ls-files", "--stage", "-z", "--", normal]).stdout
        precondition(log.canWorkingConflict(.editConflict, ids: [first]) && !log.canWorkingConflict(.editConflict, ids: [first, second]))
        log.primaryFileAction([first]); try await waitLog(); precondition(requests.last?.0 == .editConflict && requests.last?.1 == [first])
        if choice == .current {
            let editor = TextConflictWindowController(repository: repo, access: nil, path: first)
            var editorClosed = false; editor.onClosed = { editorClosed = true }; defer { if !editorClosed { editor.close() } }
            editor.model.load()
            let deadline = Date().addingTimeInterval(30)
            while editor.model.busy && Date() < deadline { try await Task.sleep(nanoseconds: 10_000_000) }
            precondition(!editor.model.busy && editor.model.error == nil && editor.model.document?.entry.path == first && editor.window?.isVisible == false)
            editor.close(); precondition(editorClosed)
        }
        log.primaryFileAction([normal]); precondition(comparisons.last == [normal])
        for action in [RepositoryAction.resolveCurrent, .resolveMine, .resolveTheirs] {
            log.requestWorkingConflict(action, ids: [first, normal]); try await waitLog(); precondition(requests.last?.0 == action && requests.last?.1 == [first])
        }
        log.requestWorkingConflict(.resolveCurrent, ids: [first, second]); try await waitLog(); precondition(Set(requests.last!.1) == Set([first, second]))
        let requestCount = requests.count
        log.busy = true; log.requestWorkingConflict(.editConflict, ids: [first]); precondition(requests.count == requestCount); log.busy = false
        log.requestWorkingConflict(.editConflict, ids: [first]); log.selected = [String(decoding: head, as: UTF8.self).trimmingCharacters(in: .newlines)]; try await waitLog(); precondition(requests.count == requestCount)
        log.select([""]); log.invalidate(); log.requestWorkingConflict(.resolveCurrent, ids: [first])
        try requireLog(log.isInvalidated && requests.count == requestCount, "retired owner dispatched")
        // Invalidation permanently retires a native owner. Reopening creates a
        // fresh model; reload must never revive this retained, retired instance.
        log.reload()
        try requireLog(log.isInvalidated && !log.busy && requests.count == requestCount, "retired owner revived")
        log = makeLog()
        try await refreshLog()
        log.bare = true; log.requestWorkingConflict(.resolveMine, ids: [first]); precondition(requests.count == requestCount); log.bare = false
        let marker = root.appendingPathComponent(".git/rebase-merge")
        try FileManager.default.createDirectory(at: marker, withIntermediateDirectories: true)
        try requireLog(log.canWorkingConflict(.resolveMine, ids: [first]), "changed-rebase preflight not admitted")
        log.requestWorkingConflict(.resolveMine, ids: [first]); try await waitLog()
        try requireLog(log.error != nil && requests.count == requestCount, "changed-rebase preflight did not refuse")
        try FileManager.default.removeItem(at: marker); log.error = nil
        let guardedIndex = try Data(contentsOf: root.appendingPathComponent(".git/index")); precondition(guardedIndex == index)
        if choice == .current { try Data("selected current\n".utf8).write(to: root.appendingPathComponent(first)) }
        let action: RepositoryAction = choice == .current ? .resolveCurrent : choice == .mine ? .resolveMine : .resolveTheirs
        log.requestWorkingConflict(action, ids: [first, normal]); try await waitLog(); precondition(requests.last?.0 == action && requests.last?.1 == [first])
        let resolver = ResolveWindowModel(repository: repo, access: nil, paths: requests.last!.1, quick: action.resolveChoice)
        var confirmation: (ResolveChoice, [ConflictEntry])?
        resolver.confirm = { confirmation = ($0, $1) }; resolver.onChanged = { _ in log.reload() }
        resolver.load(); let deadline = Date().addingTimeInterval(30)
        while resolver.busy && Date() < deadline { try await Task.sleep(nanoseconds: 10_000_000) }
        precondition(resolver.error == nil && confirmation?.0 == choice && confirmation?.1.map(\.path) == [first])
        resolver.apply(confirmation!.1, using: confirmation!.0)
        let applyDeadline = Date().addingTimeInterval(30)
        while resolver.busy && Date() < applyDeadline { try await Task.sleep(nanoseconds: 10_000_000) }
        try await waitLog(); precondition(!resolver.busy && resolver.error == nil && log.files.first { $0.path == first }?.action != "U")
        let expected = choice == .current ? "selected current\n" : choice == .mine ? "mine\n" : "theirs\n"
        let saved = try Data(contentsOf: root.appendingPathComponent(first)); precondition(saved == Data(expected.utf8))
        let otherAfter = try await repo.run(["ls-files", "--stage", "-z", "--", normal]).stdout, headAfter = try await repo.run(["rev-parse", "HEAD"]).stdout
        let normalAfter = try Data(contentsOf: root.appendingPathComponent(normal)), remaining = try await repo.conflicts()
        precondition(otherAfter == otherIndex && headAfter == head && normalAfter == Data("unrelated working\n".utf8) && remaining.map(\.path) == [second])
        log.files = initialFiles; let staleCount = requests.count
        log.requestWorkingConflict(.resolveCurrent, ids: [first]); try await waitLog(); precondition(log.error != nil && requests.count == staleCount); log.error = nil
    }
    _ = try await repo.run(["reset", "--hard", "main"])
    let rebase = try await repo.run(["rebase", "side"], successfulExitCodes: 0...1); precondition(rebase.exitCode == 1)
    try await refreshLog(); precondition(log.conflictRebase && log.canWorkingConflict(.resolveTheirs, ids: [first]))
    log.requestWorkingConflict(.resolveMine, ids: [first]); try await waitLog(); precondition(requests.last?.0 == .resolveMine)
    let resolver = ResolveWindowModel(repository: repo, access: nil, paths: [first], quick: .mine)
    var rebaseEntries: [ConflictEntry] = []; resolver.confirm = { choice, entries in precondition(choice == .mine); rebaseEntries = entries }
    resolver.load(); let deadline = Date().addingTimeInterval(30)
    while resolver.busy && Date() < deadline { try await Task.sleep(nanoseconds: 10_000_000) }
    precondition(resolver.rebase && !rebaseEntries.isEmpty)
    resolver.apply(rebaseEntries, using: .mine); let applyDeadline = Date().addingTimeInterval(30)
    while resolver.busy && Date() < applyDeadline { try await Task.sleep(nanoseconds: 10_000_000) }
    let rebasedBytes = try Data(contentsOf: root.appendingPathComponent(first)); precondition(resolver.error == nil && rebasedBytes == Data("theirs\n".utf8))
    _ = try await repo.run(["rebase", "--abort"])
    print("Native Log working conflicts: single primary Edit and hidden text editor, mixed/multi Resolve callbacks with original icons, fresh-stage and rebase-caption checks, busy/bare/selection/invalidation refusal, real Current/Mine/Theirs resolutions preserving unrelated index/work bytes and HEAD, injected completion Log refresh, stale resolved refusal and real rebase stage-2 mapping passed. Root dispatch/confirmations injected; owned editor closed.")
}

@MainActor func verifyNativeBisect(executable: URL) async throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent("TurtleGitBisectNative-" + UUID().uuidString)
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: false)
    defer { try? FileManager.default.removeItem(at: root) }
    let suite="TurtleGit.RetainedBisect."+UUID().uuidString,preferences=UserDefaults(suiteName:suite)!
    preferences.set(0,forKey:"AutoCloseGitProgress");preferences.set(false,forKey:"EnableGravatar");preferences.set(true,forKey:"ShowAppContextMenuIcons")
    DialogGeometry.install(preferences:preferences)
    defer {preferences.removePersistentDomain(forName:suite);DialogGeometry.install(preferences:.standard)}
    var retireOwned:[()->Void]=[]
    func retireAndDrain() async {
        retireOwned.forEach {$0()}
        for _ in 0..<2500 {
            if BisectWindowModel.activeOperations==0 && BisectWindowController.activeChildReleases==0 && LogWindowModel.activeHistoryLoads==0 && LogWindowModel.activeReferenceReads==0 && LogWindowModel.activeActionReads==0 && LogWindowModel.activeFileOpenReads==0 && BlameWindowModel.activeSyntaxRequests==0 && BlameWindowModel.activeHistoryOperations==0 {return}
            try? await Task.sleep(nanoseconds:10_000_000)
        }
        preconditionFailure("Retained Bisect owned operations did not drain")
    }
    do {
    let repo = GitRepository(root: root, executable: executable)
    _ = try await repo.run(["init", "-b", "main"])
    _ = try await repo.run(["config", "user.name", "Bisect Native QA"])
    _ = try await repo.run(["config", "user.email", "bisect@example.invalid"])
    _ = try await repo.run(["config", "commit.gpgsign", "false"])
    let unbornLog = LogWindowModel(repository: repo, access: nil,labelDefaults:preferences)
    retireOwned.append {unbornLog.invalidate()}
    unbornLog.reload()
    let unbornDeadline = Date().addingTimeInterval(30)
    while unbornLog.busy && Date() < unbornDeadline { try await Task.sleep(nanoseconds: 10_000_000) }
    precondition(!unbornLog.busy && unbornLog.error == nil && unbornLog.entries.count == 1 && unbornLog.entries[0].hash.isEmpty && !unbornLog.bisectActive)
    unbornLog.invalidate()
    var hashes: [String] = []
    for step in 0...7 {
        if step == 0 {
            try Data("[submodule \"fixture\"]\n\tpath = fixture\n\turl = ./fixture\n".utf8).write(to: root.appendingPathComponent(".gitmodules"))
            try await repo.stage([".gitmodules"])
        } else if step == 4 {
            _ = try await repo.run(["rm", "--", ".gitmodules"])
        }
        try Data("step \(step)\n".utf8).write(to: root.appendingPathComponent("change"))
        try await repo.stage(["change"]); _ = try await repo.commit(message: "step \(step)")
        hashes.append(try await repo.run(["rev-parse", "HEAD"]).text.trimmingCharacters(in: .newlines))
    }
    func wait(_ model: BisectWindowModel) async throws {
        let deadline = Date().addingTimeInterval(30)
        while model.busy && Date() < deadline { try await Task.sleep(nanoseconds: 10_000_000) }
        precondition(!model.busy)
    }
    let controller = BisectWindowController(repository: repo, access: nil,preferences:preferences); defer { controller.close() }
    controller.window?.alphaValue=0;retireOwned.append {controller.close()}
    let model = controller.model; try await wait(model)
    precondition(!model.hasSubmodules)
    guard let window = controller.window else { fatalError("Bisect window missing") }
    window.contentView?.layoutSubtreeIfNeeded()
    func combos(_ view: NSView) -> [NSComboBox] { (view as? NSComboBox).map { [$0] } ?? view.subviews.flatMap(combos) }
    let fields = window.contentView.map(combos) ?? []
    precondition(fields.count == 2 && fields.allSatisfy { $0.objectValues.contains { ($0 as? String) == "main" } })
    precondition(model.good.isEmpty && model.bad == "main" && !model.canStart && !window.isVisible)
    for operation in BisectOperation.allCases { precondition(operation.icon.image() != nil) }
    model.good = hashes[0]; model.bad = "HEAD"; precondition(model.canStart)
    model.busy = true; precondition(controller.activeOperation && !controller.windowShouldClose(window)); model.busy = false
    let dirty = Data("dirty tracked bytes".utf8), untracked = Data("keep untracked".utf8)
    try dirty.write(to: root.appendingPathComponent("change")); try untracked.write(to: root.appendingPathComponent("untracked"))
    var prompts = 0
    model.confirmStash = { prompts += 1; return false }; model.start(); try await wait(model)
    precondition(model.error == nil && prompts == 1 && model.state?.active == false)
    let keptDirty = try Data(contentsOf: root.appendingPathComponent("change")); precondition(keptDirty == dirty)
    let noStash = try await repo.run(["rev-parse", "--verify", "refs/stash"], successfulExitCodes: 0...128); precondition(noStash.exitCode != 0)
    model.confirmStash = { prompts += 1; return true }; model.start(); try await wait(model)
    precondition(model.error == nil && prompts == 2 && model.state?.active == true && window.contentLayoutRect.height >= 440)
    precondition(model.hasSubmodules)
    do { let keptUntracked = try Data(contentsOf: root.appendingPathComponent("untracked")); precondition(keptUntracked == untracked) }
    let stash = try await repo.run(["show", "stash:change"]).stdout; precondition(stash == dirty)
    let reopened = BisectWindowController(repository: repo, access: nil,preferences:preferences); defer { reopened.close() }
    reopened.window?.alphaValue=0;retireOwned.append {reopened.close()}
    struct BisectRecoveryCheckFailure:Error,CustomStringConvertible {let description:String}
    func recoveryDiagnostic(_ phase:String)->String {
        "Bisect \(phase): exit=\(String(describing:reopened.model.lastExitCode)), error=\(String(describing:reopened.model.error)), active=\(String(describing:reopened.model.state?.active)), busy=\(reopened.model.busy), pending=\(reopened.model.hasPendingWork), sheet=\(String(describing:reopened.window?.attachedSheet)), reset=\(reopened.model.canPerform(.reset)), good=\(reopened.model.canPerform(.good)), output=\(reopened.model.output.suffix(1024))"
    }
    func requireRecovery(_ condition:Bool,_ phase:String)throws {
        if !condition {throw BisectRecoveryCheckFailure(description:recoveryDiagnostic(phase))}
    }
    func dismissBisectError()async throws {
        // SwiftUI's error binding dismisses the owned native sheet
        // asynchronously. The next Git operation must wait for actual detach.
        reopened.model.error=nil
        let deadline=Date().addingTimeInterval(30)
        while (reopened.window?.attachedSheet != nil || reopened.model.hasPendingWork) && Date()<deadline {
            try await Task.sleep(nanoseconds:10_000_000)
        }
        try requireRecovery(reopened.model.error==nil && reopened.window?.attachedSheet==nil && !reopened.model.hasPendingWork,"error dismissal/drain")
    }
    try await wait(reopened.model); precondition(reopened.model.state?.active == true && reopened.model.state?.originalRevision == "main")
    var submoduleUpdates = 0
    reopened.model.onSubmoduleUpdate = { submoduleUpdates += 1 }
    // This retained case verifies eligibility across several classifications.
    // Actual owner closure/detachment is covered by BisectOperationVerification.
    reopened.model.closeForSubmoduleHandoff = { action in action() }
    func checkSubmoduleAction() {
        let present = FileManager.default.fileExists(atPath: root.appendingPathComponent(".gitmodules").path)
        precondition(reopened.model.hasSubmodules == present)
        let allowed = present && reopened.model.lastExitCode == 0
        precondition(reopened.model.canUpdateSubmodules == allowed)
        let before = submoduleUpdates
        reopened.model.updateSubmodules(); precondition(submoduleUpdates == before + (allowed ? 1 : 0))
        reopened.model.busy = true; reopened.model.updateSubmodules(); precondition(submoduleUpdates == before + (allowed ? 1 : 0))
        reopened.model.busy = false
    }
    // load alone has no successful progress result; it must not launch Update.
    precondition(reopened.model.hasSubmodules && !reopened.model.canUpdateSubmodules)
    reopened.model.updateSubmodules(); precondition(submoduleUpdates == 0)
    for _ in 0..<10 {
        if reopened.model.state?.firstBadCommit != nil { break }
        let current = hashes.firstIndex(of: reopened.model.state!.head)!
        reopened.model.perform(current >= 4 ? .bad : .good); try await wait(reopened.model); precondition(reopened.model.error == nil)
        checkSubmoduleAction()
    }
    precondition(reopened.model.state?.firstBadCommit == hashes[4]); reopened.model.perform(.reset); try await wait(reopened.model)
    precondition(reopened.model.state?.active == false && reopened.model.state?.head == hashes[7])
    checkSubmoduleAction(); precondition(!reopened.model.hasSubmodules)
    reopened.model.load(good:hashes[0],bad:"HEAD",requireStart:true);try await wait(reopened.model)
    reopened.model.start(); try await wait(reopened.model)
    checkSubmoduleAction(); precondition(reopened.model.hasSubmodules)
    reopened.model.perform(.skip, revisions: Array(hashes[1...6])); try await wait(reopened.model)
    try requireRecovery(reopened.model.lastExitCode.map {$0 != 0} == true && reopened.model.error != nil && reopened.model.postOperations == [.reset] && !reopened.model.canPerform(.good),"indeterminate Skip result/reset-only recovery")
    if reopened.window?.attachedSheet != nil {
        let before=try await repo.bisectState()
        try requireRecovery(!reopened.model.canPerform(.reset),"error sheet blocks Reset dispatch")
        reopened.model.perform(.reset);reopened.model.perform(.good)
        let after=try await repo.bisectState()
        try requireRecovery(after.head==before.head && after.log==before.log,"error sheet refused Git actions")
    }
    checkSubmoduleAction()
    try await dismissBisectError()
    try requireRecovery(reopened.model.canPerform(.reset) && !reopened.model.canPerform(.good),"dismissed error admits only Reset")
    reopened.model.perform(.reset); try await wait(reopened.model); precondition(reopened.model.error == nil)
    checkSubmoduleAction()
    _ = try await repo.run(["bisect", "start", "--term-good=old", "--term-bad=new", hashes[7], hashes[0]])
    reopened.model.load(); try await wait(reopened.model)
    precondition(reopened.model.title(.good) == "Bisect old" && reopened.model.title(.bad) == "Bisect new")
    reopened.model.perform(.good, revisions: [hashes[1]]); try await wait(reopened.model); precondition(reopened.model.error == nil)
    reopened.model.perform(.reset); try await wait(reopened.model)
    // Finder requests must refresh state, then classify the checked-out commit.
    _ = try await repo.startBisect(good: hashes[0], bad: "HEAD")
    let candidate = try await repo.bisectState().head
    reopened.model.load(requireStart: true); try await wait(reopened.model)
    precondition(reopened.model.error == BisectFailure.active.localizedDescription)
    let unchangedCandidate = try await repo.bisectState().head; precondition(unchangedCandidate == candidate)
    try await dismissBisectError()
    reopened.model.load(operation: .good); try await wait(reopened.model)
    precondition(reopened.model.error == nil && reopened.model.state?.log.contains("git bisect good " + candidate) == true)
    reopened.model.load(operation: .reset); try await wait(reopened.model); precondition(reopened.model.state?.active == false)
    let afterReset = try await repo.bisectState()
    reopened.model.load(operation: .bad); try await wait(reopened.model)
    precondition(reopened.model.error == BisectFailure.inactive.localizedDescription && reopened.model.state?.active == false)
    let afterStale = try await repo.bisectState(); precondition(afterStale.head == afterReset.head && !afterStale.active)
    try await dismissBisectError()
    print("Native Finder Bisect dispatch: fresh active Start refusal, current-commit Good after load, Reset handoff and stale ended-session Bad refusal preserve HEAD/state passed.")
    precondition(submoduleUpdates > 0)
    print("Native Bisect submodule progress: checkout adds/removes .gitmodules, Start/classification/Reset refresh availability, failed result and busy callback guards passed. Update callback injected; dialog handoff not activated.")
    // Actual Log menu construction and selected-revision handoff.
    let log = LogWindowModel(repository: repo, access: nil,labelDefaults:preferences)
    defer { log.invalidate() };retireOwned.append {log.invalidate()}
    log.endRevision = "main"
    var requests: [LogBisectRequest] = []
    log.onBisect = { requests.append($0) }
    func waitLog(_ expected: () -> Bool = { true }) async throws {
        let deadline = Date().addingTimeInterval(30)
        while (log.busy || !expected()) && Date() < deadline { try await Task.sleep(nanoseconds: 10_000_000) }
        precondition(!log.busy && expected())
    }
    log.reload(); try await waitLog()
    log.selected = [hashes[0], hashes[7]]
    let host = NSHostingView(rootView: RevisionTable(model: log).defaultAppStorage(preferences)); host.frame = NSRect(x: 0, y: 0, width: 1040, height: 300); host.layoutSubtreeIfNeeded()
    guard let table = findTable(host), let coordinator = table.delegate as? RevisionTable.Coordinator, let menu = table.menu else { fatalError("Bisect Log menu missing") }
    func menuItem(_ command: LogBisectCommand) -> NSMenuItem? {
        coordinator.menuNeedsUpdate(menu); return menu.items.first { $0.title == command.title }
    }
    func requireMenu(_ item:NSMenuItem?,_ label:String) throws -> NSMenuItem {
        guard let item,let action=item.action,let target=item.target as? NSObject,item.image != nil,item.isEnabled,target.responds(to:action) else {
            let state="item=\(String(describing:item)) image=\(String(describing:item?.image)) enabled=\(String(describing:item?.isEnabled)) action=\(String(describing:item?.action)) target=\(String(describing:item?.target)) invalidated=\(log.isInvalidated) busy=\(log.busy) workingRow=\(log.selectedWorkingTree) selected=\(log.selected) canStart=\(log.canBisect(.start)) bisect=\(log.bisectActive) merge=\(log.mergeActive) bare=\(log.bare)"
            throw NSError(domain:"RetainedBisectMenu",code:1,userInfo:[NSLocalizedDescriptionKey:label+": "+state])
        }
        return item
    }
    func sendMenu(_ item:NSMenuItem) throws {
        guard let action=item.action,let target=item.target,NSApp.sendAction(action,to:target,from:item) else {
            throw NSError(domain:"RetainedBisectMenu",code:2,userInfo:[NSLocalizedDescriptionKey:"Native menu relay did not dispatch "+item.title])
        }
    }
    // Shipping menus retain a single-use captured-command relay rather than
    // targeting the mutable table coordinator directly.
    let startItem=try requireMenu(menuItem(.start),"Bisect Start native command")
    try sendMenu(startItem); try await waitLog()
    precondition(requests.count == 1 && requests[0].good == hashes[0] && requests[0].bad == "refs/heads/main" && requests[0].operation == nil && requests[0].revisions.isEmpty)
    try sendMenu(startItem);try await waitLog();precondition(requests.count == 1,"Consumed Bisect popup command dispatched twice")
    reopened.model.load(good: requests[0].good, bad: requests[0].bad, requireStart: true); try await wait(reopened.model)
    precondition(reopened.model.good == hashes[0] && reopened.model.bad == "refs/heads/main" && reopened.model.canStart)
    log.busy = true; precondition(menuItem(.start)?.isEnabled == false); coordinator.bisectStart(); precondition(requests.count == 1); log.busy = false
    log.mergeActive = true; precondition(menuItem(.start) == nil); log.mergeActive = false
    log.bare = true; precondition(menuItem(.start) == nil); log.bare = false
    coordinator.bisectStart(); log.selected = [hashes[1]]; try await waitLog(); precondition(requests.count == 1)
    log.selected = [hashes[0], hashes[7]]
    // First-ref preset falls back to the selected commit if that ref moved.
    _ = try await repo.run(["tag", "log-bisect-preset", hashes[7]])
    log.reload(); try await waitLog(); log.selected = [hashes[0], hashes[7]]
    let tip = log.entries.firstIndex { $0.hash == hashes[7] }!
    log.entries[tip].references.sort { $0.name.hasPrefix("refs/tags/") && !$1.name.hasPrefix("refs/tags/") }
    _ = try await repo.run(["tag", "-f", "log-bisect-preset", hashes[6]])
    coordinator.bisectStart(); try await waitLog(); precondition(requests.count == 2 && requests.last?.bad == hashes[7])
    _ = try await repo.run(["tag", "-d", "log-bisect-preset"])
    _ = try await repo.startBisect(good: hashes[0], bad: "main")
    coordinator.bisectStart(); try await waitLog(); precondition(requests.count == 2 && log.error == BisectFailure.active.localizedDescription)
    log.error = nil; log.reload(); try await waitLog(); precondition(log.bisectActive)
    log.selected = [hashes[7]]; precondition(menuItem(.good) == nil && menuItem(.bad) == nil && menuItem(.skip) == nil)
    log.selected = [hashes[1]]
    for command in [LogBisectCommand.good, .bad, .skip] { precondition(menuItem(command)?.image != nil && menuItem(command)?.isEnabled == true) }
    precondition(menuItem(.start) == nil)
    reopened.model.observeLog(log); reopened.model.observeLog(log)
    let bisectPicker = LogWindowController(repository: repo, access: nil, onChoose: { _ in },labelDefaults:preferences)
    defer { bisectPicker.close() };bisectPicker.window?.alphaValue=0;retireOwned.append {bisectPicker.close()}
    bisectPicker.model.endRevision = "main"; bisectPicker.model.reload()
    func waitPicker(_ expected: () -> Bool = { true }) async throws {
        let deadline = Date().addingTimeInterval(30)
        while (bisectPicker.model.busy || !expected()) && Date() < deadline { try await Task.sleep(nanoseconds: 10_000_000) }
        precondition(!bisectPicker.model.busy && expected())
    }
    try await waitPicker(); reopened.model.observeLog(bisectPicker.model)
    var transient: LogWindowModel? = LogWindowModel(repository: repo, access: nil, selecting: true,labelDefaults:preferences)
    weak var weakTransient = transient
    reopened.model.observeLog(transient!); transient = nil; precondition(weakTransient == nil)
    coordinator.bisectGood(); try await waitLog()
    precondition(requests.count == 3 && requests.last?.operation == .good && requests.last?.revisions == [hashes[1]])
    reopened.model.load(operation: requests.last!.operation, revisions: requests.last!.revisions); try await wait(reopened.model)
    precondition(reopened.model.error == nil && reopened.model.state?.log.contains("git bisect good " + hashes[1]) == true)
    func hasGoodAndHead(_ model: LogWindowModel) -> Bool {
        model.entries.first { $0.hash == hashes[1] }?.references.contains { $0.name.hasPrefix("refs/bisect/good-") } == true && model.entries.first { $0.isHead }?.hash == reopened.model.state?.head
    }
    try await waitLog { hasGoodAndHead(log) }; try await waitPicker { hasGoodAndHead(bisectPicker.model) }
    for refreshed in [log, bisectPicker.model] {
        precondition(refreshed.entries.first { $0.hash == hashes[1] }?.references.contains { $0.name.hasPrefix("refs/bisect/good-") } == true)
        precondition(refreshed.entries.first { $0.isHead }?.hash == reopened.model.state?.head)
    }
    log.selected = [hashes[2], hashes[5]]
    precondition(menuItem(.good) == nil && menuItem(.bad) == nil && menuItem(.skip)?.isEnabled == true)
    coordinator.bisectSkip(); try await waitLog()
    precondition(requests.count == 4 && requests.last?.operation == .skip && requests.last?.revisions == [hashes[5], hashes[2]])
    reopened.model.load(operation: requests.last!.operation, revisions: requests.last!.revisions); try await wait(reopened.model)
    precondition(reopened.model.error == nil)
    for hash in [hashes[2], hashes[5]] { precondition(reopened.model.state?.log.contains("git bisect skip " + hash) == true) }
    try await waitLog { log.entries.first { $0.isHead }?.hash == reopened.model.state?.head }
    try await waitPicker { [hashes[2], hashes[5]].allSatisfy { hash in bisectPicker.model.entries.first { $0.hash == hash }?.references.contains { $0.name.hasPrefix("refs/bisect/skip-") } == true } }
    for hash in [hashes[2], hashes[5]] {
        precondition(bisectPicker.model.entries.first { $0.hash == hash }?.references.contains { $0.name.hasPrefix("refs/bisect/skip-") } == true)
    }
    log.selected = [hashes[6]]
    coordinator.bisectBad(); try await waitLog(); precondition(requests.count == 5 && requests.last?.operation == .bad && requests.last?.revisions == [hashes[6]])
    reopened.model.load(operation: requests.last!.operation, revisions: requests.last!.revisions); try await wait(reopened.model)
    precondition(reopened.model.error == nil && reopened.model.state?.log.contains("git bisect bad " + hashes[6]) == true)
    // A menu built before another caller marks the selected commit must refuse it.
    try await waitLog { log.entries.first { $0.isHead }?.hash == reopened.model.state?.head }
    try await waitPicker { bisectPicker.model.entries.first { $0.hash == hashes[6] }?.references.contains { $0.name == "refs/bisect/bad" } == true }
    precondition(bisectPicker.model.entries.first { $0.hash == hashes[6] }?.references.contains { $0.name == "refs/bisect/bad" } == true)
    bisectPicker.close(); precondition(bisectPicker.model.isInvalidated)
    // A Bisect completion schedules coalesced observer reloads. The cached-menu
    // experiment starts after an explicit accepted reload cancels that pending
    // refresh; otherwise the old HEAD predicate can settle before a later
    // projection retires the action or sees the external mark before admission.
    try await waitLog { LogWindowModel.activeHistoryLoads == 0 && LogWindowModel.activeReferenceReads == 0 && LogWindowModel.activeActionReads == 0 }
    guard log.reload(acceptedBackend:nil) else {throw BisectRecoveryCheckFailure(description:"Stale Bisect menu could not establish its owned Log reload")}
    try await waitLog { LogWindowModel.activeHistoryLoads == 0 && LogWindowModel.activeReferenceReads == 0 && LogWindowModel.activeActionReads == 0 }
    log.selected = [hashes[4]]
    let retainedGood=menuItem(.good)
    func staleBisectDiagnostic(_ phase:String)->String {
        let chosen=log.revisions.map {entry in "\(entry.hash):\(entry.references.map(\.name))"}
        return "Stale Bisect menu \(phase): requests=\(requests.count),error=\(String(describing:log.error)),busy=\(log.busy),history=\(log.loadingHistory),invalidated=\(log.isInvalidated),quit=\(log.confirmingQuit),active=\(log.bisectActive),canGood=\(log.canBisect(.good)),selected=\(log.selected),chosen=\(chosen),nativeRows=\(table.numberOfRows),nativeSelection=\(table.selectedRowIndexes),cachedEnabled=\(String(describing:retainedGood?.isEnabled)),cachedAction=\(String(describing:retainedGood?.action)),historyReads=\(LogWindowModel.activeHistoryLoads),referenceReads=\(LogWindowModel.activeReferenceReads),actionReads=\(LogWindowModel.activeActionReads)"
    }
    guard requests.count == 5,log.error == nil,log.canBisect(.good),retainedGood?.isEnabled == true,retainedGood?.image != nil,
          log.revisions.first?.hash == hashes[4],log.revisions.first?.references.contains(where:{$0.name.hasPrefix("refs/bisect/")}) == false else {
        throw BisectRecoveryCheckFailure(description:staleBisectDiagnostic("cached admission"))
    }
    _ = try await repo.run(["update-ref", "refs/bisect/skip-" + hashes[4], hashes[4]])
    guard log.canBisect(.good),log.selected == [hashes[4]] else {throw BisectRecoveryCheckFailure(description:staleBisectDiagnostic("external mark admission"))}
    coordinator.bisectGood()
    try await waitLog { LogWindowModel.activeActionReads == 0 }
    guard requests.count == 5,log.error != nil else {throw BisectRecoveryCheckFailure(description:staleBisectDiagnostic("fresh marked-ref refusal"))}
    reopened.model.perform(.reset); try await wait(reopened.model)
    try await waitLog { !log.bisectActive && log.entries.first { $0.isHead }?.hash == hashes[7] }
    precondition(!log.bisectActive && log.entries.first { $0.isHead }?.hash == hashes[7])
    precondition(log.entries.allSatisfy { !$0.references.contains { $0.name.hasPrefix("refs/bisect/") } })
    precondition(bisectPicker.model.isInvalidated && !bisectPicker.model.busy)
    // Recreate a stale cached menu independently of the automatic refresh.
    log.bisectActive = true
    log.error = nil; coordinator.bisectBad(); try await waitLog()
    precondition(requests.count == 5 && log.error == BisectFailure.inactive.localizedDescription)
    let logResetState = try await repo.bisectState(); precondition(!logResetState.active && logResetState.head == hashes[7])
    // Working-tree row rendering, comparison and current-commit operations.
    log.error = nil; log.reload(); try await waitLog(); log.select([""])
    precondition(log.selectedWorkingTree && log.entries.first?.hash == "" && log.entries.first?.parents == [hashes[7]])
    precondition(log.revision == nil && !log.canEditNotes && !log.canCherryPick && !log.integrationAvailable && log.formatPatchPreset == nil)
    log.showUnversionedFiles = true; log.updateWorkingFiles(); precondition(log.files.contains { $0.path == "untracked" && $0.status == "Unversioned" })
    log.showUnversionedFiles = false; log.updateWorkingFiles(); precondition(log.files.isEmpty)
    var comparisons: [(ComparisonRevision, ComparisonRevision)] = [], comparedPaths: [String] = [], commits = 0
    log.onCompare = { comparisons.append(($0, $1)) }; log.onFileCompare = { _, _, paths in comparedPaths = paths }; log.onCommit = { commits += 1 }
    coordinator.menuNeedsUpdate(menu)
    precondition(menu.items.first { $0.title == "Commit…" }?.image != nil && menuItem(.reset) == nil)
    coordinator.commitWorkingTree(); precondition(commits == 1)
    var workingCommands: [RepositoryAction] = []
    log.onWorkingCommand = { workingCommands.append($0) }
    func workingItem(_ action: RepositoryAction) -> NSMenuItem? {
        coordinator.menuNeedsUpdate(menu); return menu.items.first { $0.representedObject as? String == action.rawValue }
    }
    for action in [RepositoryAction.stash, .stashPop, .stashList, .pull, .fetch] {
        guard let item = workingItem(action) else { fatalError("Missing working-tree command \(action)") }
        let native=try requireMenu(item,"Working-tree \(action.rawValue) native command"),before=workingCommands.count
        try sendMenu(native);try await waitLog();precondition(workingCommands.last == action && workingCommands.count == before+1)
        try sendMenu(native);try await waitLog();precondition(workingCommands.count == before+1,"Consumed working-tree popup command dispatched twice")
    }
    precondition(workingItem(.submoduleUpdate) == nil)
    let commandCount = workingCommands.count
    log.busy = true; log.requestWorkingCommand(.fetch); precondition(workingCommands.count == commandCount && workingItem(.fetch)?.isEnabled == false); log.busy = false
    log.requestWorkingCommand(.fetch); log.selected = [hashes[1]]; try await waitLog(); precondition(workingCommands.count == commandCount)
    log.select([""])
    try Data((hashes[7] + "\n").utf8).write(to: root.appendingPathComponent(".git/MERGE_HEAD"))
    log.requestWorkingCommand(.pull); try await waitLog(); precondition(log.error != nil && workingCommands.count == commandCount)
    log.error = nil; log.reload(); try await waitLog(); log.select([""])
    precondition(workingItem(.pull) == nil && workingItem(.stash) == nil && workingItem(.fetch)?.isEnabled == true)
    log.requestWorkingCommand(.fetch); try await waitLog(); precondition(workingCommands.last == .fetch && workingCommands.count == commandCount + 1)
    try FileManager.default.removeItem(at: root.appendingPathComponent(".git/MERGE_HEAD"))
    log.reload(); try await waitLog(); log.select([""])
    let stashRef = try await repo.run(["rev-parse", "refs/stash"]).text.trimmingCharacters(in: .newlines)
    _ = try await repo.run(["update-ref", "-d", "refs/stash"])
    log.requestWorkingCommand(.stashPop); try await waitLog(); precondition(log.error != nil && workingCommands.count == commandCount + 1)
    log.error = nil; log.reload(); try await waitLog(); log.select([""])
    precondition(workingItem(.stashPop) == nil && workingItem(.stashList) == nil)
    _ = try await repo.run(["update-ref", "refs/stash", stashRef])
    try Data("[submodule \"fixture\"]\n\tpath = fixture\n\turl = ./fixture\n".utf8).write(to: root.appendingPathComponent(".gitmodules"))
    log.reload(); try await waitLog(); log.select([""])
    guard let submoduleItem = workingItem(.submoduleUpdate) else { fatalError("Missing Submodule Update") }
    precondition(submoduleItem.image != nil && submoduleItem.isEnabled)
    coordinator.workingCommand(submoduleItem); try await waitLog(); precondition(workingCommands.last == .submoduleUpdate)
    let beforeStaleSubmodule = workingCommands.count
    try FileManager.default.removeItem(at: root.appendingPathComponent(".gitmodules"))
    log.requestWorkingCommand(.submoduleUpdate); try await waitLog(); precondition(log.error != nil && workingCommands.count == beforeStaleSubmodule)
    log.error = nil
    var stashHistory = HistoryOptions(); stashHistory.allBranches = true
    log.entries = try await repo.history(options: stashHistory); log.graph = CommitGraph.layout(log.entries); log.selected = [stashRef]
    precondition(log.selectedIsStash && workingItem(.stashPop)?.isEnabled == true && workingItem(.stashList)?.isEnabled == true && workingItem(.fetch) == nil)
    log.reload(); try await waitLog(); log.select([""])
    print("Native working-tree repository menus: original icons/targets, Stash Save/Pop/List and Pull/Fetch handoffs, Submodule Update presence, merge hides Save/Pull while Fetch remains, busy/selection guards, fresh Merge/stash/config disappearance refusal and selected stash-row Pop/List passed. Handoffs injected; no network or stash pop executed.")
    coordinator.compare(); precondition(comparisons.last?.0 == .revision(hashes[7]) && comparisons.last?.1 == .workingTree)
    log.selected = ["", hashes[0]]; coordinator.compare(); precondition(comparisons.last?.0 == .revision(hashes[0]) && comparisons.last?.1 == .workingTree)
    let savedWorking = try Data(contentsOf: root.appendingPathComponent("change"))
    try Data("native working-row diff\n".utf8).write(to: root.appendingPathComponent("change"))
    log.reload(); try await waitLog(); log.select([""])
    precondition(log.files.contains { $0.path == "change" && $0.status == "Modified" })
    log.compareFiles(["change"]); precondition(comparedPaths == ["change"])
    var workingPatch = Data(), selectedWorkingAlternate = false; log.onUnifiedDiff = { bytes, alternate in workingPatch = bytes; selectedWorkingAlternate = alternate }
    coordinator.showDiff(); try await waitLog(); precondition(String(decoding: workingPatch, as: UTF8.self).contains("+native working-row diff"))
    workingPatch = Data(); log.selectedFileDiff(["change"], alternate: true); try await waitLog()
    precondition(selectedWorkingAlternate && String(decoding: workingPatch, as: UTF8.self).contains("+native working-row diff"))
    log.showUnversionedFiles = true; log.updateWorkingFiles(); workingPatch = Data()
    log.selectedFileDiff(["untracked"]); precondition(!log.busy && workingPatch.isEmpty)
    log.showUnversionedFiles = false; log.updateWorkingFiles()
    print("Native selected working-file unified diff: tracked selection produces actual patch bytes, alternate handoff retained, unversioned selection refused without opening viewer passed. Handoff injected.")
    log.window = window
    let workingCopyPath = "copy :(glob)* 雪\n.bin", workingCopyURL = root.appendingPathComponent(workingCopyPath)
    let workingCopyBytes = Data([0xff, 0, 13, 10])
    try workingCopyBytes.write(to: workingCopyURL)
    let workingCopyFolder = FileManager.default.temporaryDirectory.appendingPathComponent("turtlegit-log-copy-" + UUID().uuidString)
    try FileManager.default.createDirectory(at: workingCopyFolder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: workingCopyFolder) }
    let workingSaveURL = workingCopyFolder.appendingPathComponent("saved.bin")
    log.showUnversionedFiles = true; log.reload(); try await waitLog(); log.select([""])
    var workingOpened: [(URL, HistoricalOpenAction)] = [], workingSavePath: String?, workingExportPaths: [String] = []
    log.presentWorkingOpen = { workingOpened.append(($0, $1)) }
    log.presentWorkingSave = { workingSavePath = $0 }; log.presentWorkingExport = { workingExportPaths = $0 }
    let copyIndex = try Data(contentsOf: root.appendingPathComponent(".git/index")), copyHead = try await repo.run(["rev-parse", "HEAD"]).stdout
    for action in [HistoricalOpenAction.open, .openWith, .alternativeEditor] {
        log.openHistoricalFile([workingCopyPath], action: action); try await waitLog()
        precondition(log.error == nil && workingOpened.last?.0 == workingCopyURL && workingOpened.last?.1 == action)
    }
    log.saveHistoricalFile([workingCopyPath]); precondition(workingSavePath == workingCopyPath)
    log.copyWorkingFiles([workingCopyPath], to: workingSaveURL, save: true); try await waitLog()
    let savedWorkingCopy = try Data(contentsOf: workingSaveURL); precondition(savedWorkingCopy == workingCopyBytes)
    log.chooseHistoricalExport([workingCopyPath, "change", "untracked"])
    precondition(Set(workingExportPaths) == Set([workingCopyPath, "change", "untracked"]))
    log.copyWorkingFiles(workingExportPaths, to: workingCopyFolder, save: false); try await waitLog()
    let exportedWorkingCopy = try Data(contentsOf: workingCopyFolder.appendingPathComponent(workingCopyPath))
    let exportedUntracked = try Data(contentsOf: workingCopyFolder.appendingPathComponent("untracked"))
    let exportedTracked = try Data(contentsOf: workingCopyFolder.appendingPathComponent("change"))
    precondition(log.error == nil && exportedWorkingCopy == workingCopyBytes && exportedUntracked == untracked && exportedTracked == Data("native working-row diff\n".utf8))
    let headFile = try await repo.historicalFile(revision: "HEAD", path: "change")
    var blameRequests: [(String, String)] = [], workingFileLogRequests = 0
    log.onBlame = { blameRequests.append(($0, $1)) }; log.onFileLog = { _, _ in workingFileLogRequests += 1 }
    precondition(log.canBlameFile(["change"]) && !log.canBlameFile([workingCopyPath]) && !log.canBlameFile(["change", workingCopyPath]))
    log.fileLog([workingCopyPath]); precondition(workingFileLogRequests == 0)
    log.fileLog(["change"]); precondition(workingFileLogRequests == 1)
    log.blameFile(["change"]); try await waitLog()
    precondition(log.error == nil && blameRequests.last?.0 == "change" && blameRequests.last?.1 == hashes[7])
    let blameController = BlameWindowController(repository: repo, access: nil, path: "change", revision: blameRequests.last!.1, options: GitBlameOptions(),preferences:preferences)
    blameController.window?.alphaValue=0;retireOwned.append {blameController.close()}
    var blameClosed = false; blameController.onClosed = { blameClosed = true }
    defer { if !blameClosed { blameController.close() } }
    let blameDeadline = Date().addingTimeInterval(30)
    while blameController.model.busy && Date() < blameDeadline { try await Task.sleep(nanoseconds: 10_000_000) }
    precondition(!blameController.model.busy && blameController.model.error == nil && blameController.model.snapshot?.contents == headFile.bytes)
    precondition(blameController.model.snapshot?.contents != Data("native working-row diff\n".utf8) && blameController.window?.isVisible == false)
    blameController.close(); precondition(blameClosed)
    _ = try await repo.run(["update-ref", "HEAD", hashes[6]])
    log.blameFile(["change"]); try await waitLog(); precondition(blameRequests.last?.1 == hashes[6])
    _ = try await repo.run(["update-ref", "HEAD", hashes[7]])
    let blameCount = blameRequests.count
    log.blameFile(["change"]); log.selected = [hashes[7]]; try await waitLog(); precondition(blameRequests.count == blameCount)
    log.blameFile(["change"]); precondition(blameRequests.last?.1 == hashes[7] && blameRequests.count == blameCount + 1)
    log.select([""])
    let guardedBlameCount = blameRequests.count
    var workingPairPaths: [String] = [], preparedPairs: [(PreparedFileComparisonMark, PreparedFileComparisonMark)] = []
    log.onWorkingFilePairCompare = { workingPairPaths = $0 }
    log.onPreparedFileCompare = { preparedPairs.append(($0, $1)) }
    let pairIDs = Set(["change", workingCopyPath]), pairOrder = log.visibleFiles.filter { pairIDs.contains($0.id) }.map(\.path)
    precondition(log.canCompareFilePair(pairIDs)); log.compareFilePair(pairIDs); precondition(workingPairPaths == pairOrder)
    let actualPair = try await repo.workingFilePairComparison(paths: workingPairPaths)
    let pairDocument = try await repo.comparisonFile(actualPair, path: workingPairPaths[1])
    let pairBytes = ["change": Data("native working-row diff\n".utf8), workingCopyPath: workingCopyBytes]
    precondition(pairDocument.base.bytes == pairBytes[workingPairPaths[0]] && pairDocument.destination.bytes == pairBytes[workingPairPaths[1]])
    try FileManager.default.removeItem(at: root.appendingPathComponent("change"))
    log.blameFile(["change"]); try await waitLog()
    guard log.error != nil && blameRequests.count == guardedBlameCount else {
        let blameAllowed=log.canBlameFile(["change"]),pathExists=FileManager.default.fileExists(atPath:root.appendingPathComponent("change").path)
        throw BisectRecoveryCheckFailure(description:"Working-row missing-leaf Blame: error=\(String(describing:log.error)), requests=\(blameRequests.count)/\(guardedBlameCount), selected=\(log.selected), working=\(log.selectedWorkingTree), busy=\(log.busy), canBlame=\(blameAllowed), reads=\(LogWindowModel.activeFileOpenReads), pendingNavigation=\(log.fileNavigationReadPending), pathExists=\(pathExists)")
    }
    log.error = nil
    log.compareFilePair(pairIDs); let deletedPair = try await repo.workingFilePairComparison(paths: workingPairPaths)
    let deletedDocument = try await repo.comparisonFile(deletedPair, path: workingPairPaths[1])
    let deletedBytes = ["change": headFile.bytes, workingCopyPath: workingCopyBytes]
    precondition(deletedDocument.base.bytes == deletedBytes[workingPairPaths[0]] && deletedDocument.destination.bytes == deletedBytes[workingPairPaths[1]])
    precondition(deletedPair.from == .revision(hashes[7]) || deletedPair.to == .revision(hashes[7]))
    try Data("native working-row diff\n".utf8).write(to: root.appendingPathComponent("change"))
    log.markForComparison([workingCopyPath]); precondition(log.comparisonMark?.revision == "" && log.comparisonMark?.label(for: workingCopyPath) == "Working tree")
    log.compareWithMarkedFile(["change"]); precondition(preparedPairs.last?.0.path == workingCopyPath && preparedPairs.last?.1.revision == "")
    let preparedWorking = try await repo.preparedPathComparison(from: .workingTree, fromPath: workingCopyPath, to: .workingTree, toPath: "change")
    let preparedWorkingDocument = try await repo.comparisonFile(preparedWorking, path: "change")
    precondition(preparedWorkingDocument.base.bytes == workingCopyBytes && preparedWorkingDocument.destination.bytes == Data("native working-row diff\n".utf8))
    log.selected = [hashes[7]]; log.markForComparison(["change"]); log.select([""]); log.compareWithMarkedFile([workingCopyPath])
    precondition(preparedPairs.last?.0.revision == hashes[7] && preparedPairs.last?.1.revision == "")
    let mixed = try await repo.preparedPathComparison(from: .revision(hashes[7]), fromPath: "change", to: .workingTree, toPath: workingCopyPath)
    let mixedDocument = try await repo.comparisonFile(mixed, path: workingCopyPath)
    precondition(mixedDocument.base.bytes == headFile.bytes && mixedDocument.destination.bytes == workingCopyBytes)
    log.markForComparison([workingCopyPath]); log.selected = [hashes[7]]; log.compareWithMarkedFile(["change"])
    precondition(preparedPairs.last?.0.revision == "" && preparedPairs.last?.1.revision == hashes[7])
    let reverseMixed = try await repo.preparedPathComparison(from: .workingTree, fromPath: workingCopyPath, to: .revision(hashes[7]), toPath: "change")
    let reverseMixedDocument = try await repo.comparisonFile(reverseMixed, path: "change")
    precondition(reverseMixedDocument.base.bytes == workingCopyBytes && reverseMixedDocument.destination.bytes == headFile.bytes)
    log.select([""])
    let preparedCount = preparedPairs.count, retainedMark = log.comparisonMark?.path
    workingPairPaths = []
    let openedCount = workingOpened.count
    workingSavePath = nil; workingExportPaths = []; log.busy = true
    log.openHistoricalFile([workingCopyPath], action: .open); log.saveHistoricalFile([workingCopyPath]); log.chooseHistoricalExport([workingCopyPath])
    log.copyWorkingFiles([workingCopyPath], to: workingSaveURL, save: true)
    log.compareFilePair(pairIDs); log.markForComparison(["change"]); log.compareWithMarkedFile(["change"])
    log.blameFile(["change"]); precondition(!log.canBlameFile(["change"]) && blameRequests.count == guardedBlameCount)
    precondition(workingPairPaths.isEmpty && preparedPairs.count == preparedCount && log.comparisonMark?.path == retainedMark)
    precondition(workingOpened.count == openedCount && workingSavePath == nil && workingExportPaths.isEmpty); log.busy = false
    log.openHistoricalFile([workingCopyPath], action: .open); log.selected = [hashes[7]]; try await waitLog()
    precondition(workingOpened.count == openedCount); log.select([""])
    let deleted = CommitFile.parse(names: Data("D\0deleted-copy\0".utf8), statistics: Data())[0]
    let module = CommitFile.parse(names: Data("M\0module-copy\0".utf8), statistics: Data(), raw: Data(":160000 160000 old new M\0module-copy\0".utf8))[0]
    let added = CommitFile.parse(names: Data("A\0added-copy\0".utf8), statistics: Data())[0]
    log.files += [deleted, module, added]
    for path in [deleted.path, module.path, added.path, workingCopyPath] { precondition(!log.canBlameFile([path])); log.blameFile([path]) }
    precondition(blameRequests.count == guardedBlameCount)
    log.markForComparison([deleted.path]); log.compareWithMarkedFile([module.path]); log.compareFilePair([module.path, workingCopyPath])
    precondition(log.comparisonMark?.path == retainedMark && preparedPairs.count == preparedCount && workingPairPaths.isEmpty)
    log.saveHistoricalFile([deleted.path]); log.openHistoricalFile([module.path], action: .open)
    log.chooseHistoricalExport([workingCopyPath, deleted.path, module.path])
    precondition(workingSavePath == nil && workingOpened.count == openedCount && workingExportPaths == [workingCopyPath])
    try FileManager.default.removeItem(at: workingCopyURL)
    log.openHistoricalFile([workingCopyPath], action: .open); try await waitLog(); precondition(log.error != nil && workingOpened.count == openedCount)
    log.error = nil
    let copyAfterIndex = try Data(contentsOf: root.appendingPathComponent(".git/index")), copyAfterHead = try await repo.run(["rev-parse", "HEAD"]).stdout
    precondition(copyAfterIndex == copyIndex && copyAfterHead == copyHead)
    log.showUnversionedFiles = false; log.reload(); try await waitLog(); log.select([""])
    print("Native working-file Open/Open With/editor handoffs use actual disk URL; Save As/export preserve raw working bytes and unversioned selection, tracked bytes, HEAD/index, busy/selection/invalidation guards, deleted/submodule exclusions and stale missing-file refusal passed. Panels and application launches injected.")
    print("Native working-file pair/prepared comparison: list-order routing, real raw-byte working/working and historical/working comparisons in both directions, missing working side uses pinned HEAD, working mark label, busy/invalidation and deleted/submodule guards passed. Root viewer handoffs injected.")
    do {
        let unbornRoot = root.appendingPathComponent("blame-unborn")
        _ = try await repo.run(["init", "--initial-branch=main", unbornRoot.path])
        let unbornRepository = GitRepository(root: unbornRoot, executable: repo.executable)
        try Data("new\n".utf8).write(to: unbornRoot.appendingPathComponent("new")); _ = try await unbornRepository.run(["add", "--", "new"])
        let unbornLog = LogWindowModel(repository: unbornRepository, access: nil,labelDefaults:preferences); unbornLog.onBlame = { _, _ in fatalError("Unborn Blame handoff") }
        retireOwned.append {unbornLog.invalidate()}
        unbornLog.reload(); let unbornDeadline = Date().addingTimeInterval(30)
        while unbornLog.busy && Date() < unbornDeadline { try await Task.sleep(nanoseconds: 10_000_000) }
        unbornLog.select([""]); precondition(!unbornLog.busy && unbornLog.error == nil && unbornLog.selectedWorkingTree && unbornLog.workingTreeSnapshot?.entry.parents.isEmpty == true && !unbornLog.canBlameFile(["new"]))
        unbornLog.blameFile(["new"]); unbornLog.invalidate(); try FileManager.default.removeItem(at: unbornRoot)
    }
    print("Native working-row Blame: fresh pinned HEAD handoff, hidden actual viewer displays committed bytes rather than edits, moved HEAD and historical selection, missing working-file refusal, added/unversioned/deleted/submodule/unborn/busy/selection/invalidation guards and unversioned Show Log exclusion passed. Root handoff injected; owned viewer closed.")
    try savedWorking.write(to: root.appendingPathComponent("change"))
    reopened.model.load(good: hashes[0], bad: hashes[7], requireStart: true); try await wait(reopened.model)
    reopened.model.start(); try await wait(reopened.model); try await waitLog()
    log.select([""])
    for command in [LogBisectCommand.good, .bad, .skip, .reset] { _ = try requireMenu(menuItem(command),"Active working-row \(command.title)") }
    log.busy = true; let prior = requests.count; coordinator.bisectReset(); precondition(requests.count == prior && menuItem(.reset)?.isEnabled == false); log.busy = false
    for command in [LogBisectCommand.skip, .good, .bad] {
        log.select([""])
        let candidate = reopened.model.state!.head
        log.requestBisect(command); try await waitLog()
        precondition(requests.last?.operation == command.operation && requests.last?.revisions.isEmpty == true)
        reopened.model.load(operation: requests.last!.operation, revisions: requests.last!.revisions); try await wait(reopened.model); try await waitLog()
        precondition(reopened.model.error == nil && reopened.model.state?.log.contains("git bisect " + command.operation!.rawValue + " " + candidate) == true)
    }
    log.select([""]); coordinator.bisectReset(); try await waitLog()
    precondition(requests.last?.operation == .reset && requests.last?.revisions.isEmpty == true)
    reopened.model.load(operation: .reset); try await wait(reopened.model); try await waitLog()
    precondition(!log.bisectActive && log.workingTreeSnapshot?.entry.parents == [hashes[7]])
    log.showWorkingTree = false; log.reload(); try await waitLog(); precondition(log.entries.allSatisfy { !$0.hash.isEmpty })
    log.showWorkingTree = true; log.reload(); try await waitLog(); precondition(log.entries.first?.hash.isEmpty == true)
    precondition(bisectPicker.model.entries.allSatisfy { !$0.hash.isEmpty })
    print("Native working-tree Log row: top/HEAD linkage, unversioned toggle, tracked details, Commit callback, whole and mixed-revision/file comparisons, real unified patch, no commit-only routes, active current-commit Skip/Good/Bad and Reset, busy guard and show/hide passed. Handoffs injected; advanced working-file actions pending.")
    print("Native Log Bisect revision commands: actual menu icons/targets, two-row Bad/Good order, ref/hash and moved-ref presets, busy/bare/merge/selection guards, active Start refusal, marked-row exclusion, selected Good/Bad and literal multi-Skip execution, stale mark/ended-session refusal passed. Handoff injected; activated menus pending.")
    print("Native Bisect picker refresh: real hidden picker and source Log refresh HEAD/Good/Skip/Bad references without manual reload; Reset clears session/marks; closed retained picker stays invalidated and weak observers release models. Root handoff injected.")
    let branch = try await repo.branch(); precondition(branch == "main")
    do { let keptUntracked = try Data(contentsOf: root.appendingPathComponent("untracked")); precondition(keptUntracked == untracked) }
    let closingWindow=reopened.window
    var closeCallbacks=0,callbackBeforeDrain=false
    reopened.onClosed = { [weak reopened] in
        closeCallbacks += 1
        callbackBeforeDrain = callbackBeforeDrain || reopened?.hasPendingWork != false || closingWindow?.attachedSheet != nil || closingWindow?.sheetParent != nil
    }
    reopened.close()
    // The controller retains its native window until actual children, sheets
    // and accepted operations drain; onClosed follows that asynchronous release.
    let closeDeadline=Date().addingTimeInterval(30)
    while (closeCallbacks==0 || reopened.hasPendingWork) && Date()<closeDeadline {
        try await Task.sleep(nanoseconds:10_000_000)
    }
    try requireRecovery(closeCallbacks==1 && !callbackBeforeDrain && !reopened.hasPendingWork && reopened.model.retired && closingWindow?.isVisible==false && closingWindow?.attachedSheet==nil && closingWindow?.sheetParent==nil && !window.isVisible,
                        "owned Close/drain callbacks=\(closeCallbacks), early=\(callbackBeforeDrain), visible=\(String(describing:closingWindow?.isVisible))")
    reopened.close();await Task.yield()
    try requireRecovery(closeCallbacks==1 && !reopened.hasPendingWork,"duplicate Close callback after retirement")
    print("Native Bisect: real hidden two-combo dialog, defaults/icons, Stash Abort/accept with exact saved bytes and untracked preservation, fresh session reopening, regression classification/Reset, ambiguous Skip recovery, custom labels and owned-window cleanup passed. Prompt replies injected.")
    // Retire the model only after every live-menu/Bisect workflow. A retired
    // Log deliberately cannot be resurrected by reload.
    log.invalidate(); workingSavePath = nil; workingExportPaths = []
    log.saveHistoricalFile([workingCopyPath]); log.chooseHistoricalExport([workingCopyPath]); log.copyWorkingFiles([workingCopyPath], to: workingSaveURL, save: true)
    log.compareFilePair(pairIDs); log.markForComparison(["change"]); log.compareWithMarkedFile(["change"])
    log.blameFile(["change"]); precondition(!log.canBlameFile(["change"]) && blameRequests.count == guardedBlameCount)
    precondition(workingPairPaths.isEmpty && preparedPairs.count == preparedCount && log.comparisonMark?.path == retainedMark)
    precondition(!log.busy && workingSavePath == nil && workingExportPaths.isEmpty)
    await retireAndDrain()
    try requireRecovery(closeCallbacks==1 && !callbackBeforeDrain,"cleanup replayed Close or released owner before drain")
    } catch {await retireAndDrain();throw error}

}

@MainActor func verify() async throws {
    NSApplication.shared.setActivationPolicy(.prohibited)
    if ProcessInfo.processInfo.environment["TURTLEGIT_NATIVE_LOG_REVERT_FLAGS_ONLY"] == "1" {
        let executable=URL(fileURLWithPath:ProcessInfo.processInfo.environment["TURTLEGIT_TEST_GIT"] ?? "/usr/bin/git")
        var failure:Error?
        do {
            try await verifyNativeLogRevertFlags(executable:executable)
            try await verifyNativeLogWorkingAddCommit(executable:executable)
        } catch {failure=error}
        for window in NSApp.windows {if let parent=window.sheetParent {parent.endSheet(window,returnCode:.cancel)};window.close()}
        var drained=false
        for _ in 0..<3000 {
            if LogWindowModel.activeWorkingCommandReads==0,LogWindowModel.activeHistoryLoads==0,
               LogWindowModel.activeHistoryProjectionWorkers==0,LogWindowModel.activeActionReads==0,
               LogWindowModel.activeReferenceReads==0,RevertProgressWindowModel.activeOperations==0,
               CommitWindowModel.activeFileOperations==0,CommitWindowModel.activeReloads==0,
               CommitWindowModel.activeMetadataOperations==0,CommitWindowModel.activePreferenceOperations==0,
               NSApp.windows.allSatisfy({!$0.isVisible && $0.attachedSheet==nil}) {drained=true;break}
            try await Task.sleep(nanoseconds:10_000_000)
        }
        guard drained else {throw NSError(domain:"TurtleGit.Native.LogRevertFlags",code:1,userInfo:[NSLocalizedDescriptionKey:"Owned Log Revert readers/windows did not drain"])}
        if let failure {throw failure}
        print("PASS: Log working-file Revert and flags family");return
    }
    if ProcessInfo.processInfo.environment["TURTLEGIT_NATIVE_LOG_HISTORY_LABELS_ONLY"] == "1" {
        let executable=URL(fileURLWithPath:ProcessInfo.processInfo.environment["TURTLEGIT_TEST_GIT"] ?? "/usr/bin/git")
        try await verifyNativeLogLabelVisibility(executable:executable)
        try await verifyNativeLogHistoryWalk(executable:executable)
        precondition(NSApp.windows.allSatisfy{!$0.isVisible && $0.attachedSheet==nil},"Owned history-label windows left open")
        print("PASS: Log history labels and native projections family");return
    }
    if ProcessInfo.processInfo.environment["TURTLEGIT_NATIVE_LOG_ADD_MODES_ONLY"] == "1" {
        let executable=URL(fileURLWithPath:ProcessInfo.processInfo.environment["TURTLEGIT_TEST_GIT"] ?? "/usr/bin/git")
        try await verifyNativeLogAddModes(executable:executable)
        print("PASS: Log Add modes family");return
    }
    if ProcessInfo.processInfo.environment["TURTLEGIT_NATIVE_LOG_SUBMODULE_ONLY"] == "1" {
        let executable=URL(fileURLWithPath:ProcessInfo.processInfo.environment["TURTLEGIT_TEST_GIT"] ?? "/usr/bin/git")
        try await verifyNativeLogSubmodule(executable:executable)
        print("PASS: Log submodule history family");return
    }
    if ProcessInfo.processInfo.environment["TURTLEGIT_NATIVE_LOG_DEFERRED_REFRESH_ONLY"] == "1" {
        let executable=URL(fileURLWithPath:ProcessInfo.processInfo.environment["TURTLEGIT_TEST_GIT"] ?? "/usr/bin/git")
        try await verifyNativeLogParentWorkingComparison(executable:executable)
        try await verifyNativeLogUnifiedViewerRouting(executable:executable)
        try await verifyNativeLogDeferredRefresh(executable:executable);return
    }
    if ProcessInfo.processInfo.environment["TURTLEGIT_NATIVE_LOG_PATHS_ONLY"] == "1" {
        try await verifyNativeLogUnrelatedPaths(executable: URL(fileURLWithPath: ProcessInfo.processInfo.environment["TURTLEGIT_TEST_GIT"] ?? "/usr/bin/git")); return
    }
    let preference = "CherrypickAddCherryPickedFrom", saved = UserDefaults.standard.object(forKey: "CherrypickAddCherryPickedFrom")
    let savedSquashDate = UserDefaults.standard.object(forKey: "SquashDate")
    UserDefaults.standard.set(false, forKey: preference)
    defer {
        if let saved { UserDefaults.standard.set(saved, forKey: preference) } else { UserDefaults.standard.removeObject(forKey: preference) }
        if let savedSquashDate { UserDefaults.standard.set(savedSquashDate, forKey: "SquashDate") } else { UserDefaults.standard.removeObject(forKey: "SquashDate") }
        for window in NSApp.windows { precondition(!window.isVisible); window.close() }
    }
    let retainedReplayRoot = (ProcessInfo.processInfo.environment["TURTLEGIT_NATIVE_REPLAY_SELECTION_ONLY"] == "1" || ProcessInfo.processInfo.environment["TURTLEGIT_NATIVE_REBASE_MENUS_ONLY"] == "1") ? ProcessInfo.processInfo.environment["TURTLEGIT_NATIVE_DEFERRED_ROOT"]:nil
    let root = retainedReplayRoot.map {URL(fileURLWithPath:$0)} ?? FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: root) }
    let git = URL(fileURLWithPath: ProcessInfo.processInfo.environment["TURTLEGIT_TEST_GIT"] ?? "/usr/bin/git")
    if ProcessInfo.processInfo.environment["TURTLEGIT_NATIVE_COMMIT_SELECTION_ONLY"] == "1" { try await verifyNativeCommitVisibleSelection(executable: git); return }
    let repo = GitRepository(root: root, executable: git)
    _ = try await repo.run(["init", "--initial-branch=main"])
    _ = try await repo.run(["config", "user.name", "Native tester"])
    _ = try await repo.run(["config", "user.email", "native@example.invalid"])
    try Data("base\n".utf8).write(to: root.appendingPathComponent("base.txt"))
    try await repo.stage(["base.txt"]); _ = try await repo.commit(message: "base")
    let base = try await repo.rebaseCommit("HEAD")
    _ = try await repo.run(["checkout", "-b", "side"])
    try Data("side\n".utf8).write(to: root.appendingPathComponent("side.txt"))
    try await repo.stage(["side.txt"]); _ = try await repo.commit(message: "Side native parent")
    let side = try await repo.rebaseCommit("HEAD")
    _ = try await repo.run(["checkout", "main"])
    try Data("main\n".utf8).write(to: root.appendingPathComponent("main.txt"))
    try await repo.stage(["main.txt"]); _ = try await repo.commit(message: "Main native parent")
    let parent = try await repo.rebaseCommit("HEAD")
    _ = try await repo.run(["merge", "--no-ff", "--no-edit", "side"])
    let merge = try await repo.rebaseCommit("HEAD")
    _ = try await repo.run(["checkout", "-b", "target", parent.hash])
    if ProcessInfo.processInfo.environment["TURTLEGIT_NATIVE_REBASE_MENUS_ONLY"] == "1" {
        try await verifyNativeRebaseMenus(repo,editor:URL(fileURLWithPath:FileManager.default.currentDirectoryPath).appendingPathComponent(".build/debug/TurtleGitMac"),revisions:[merge,parent,side,base])
        print("PASS: Rebase revision menus, captured references and completion family");return
    }
    if ProcessInfo.processInfo.environment["TURTLEGIT_NATIVE_LOG_INTEGRATION_ONLY"] == "1" {
        var failure:Error?
        do {try await verifyLogIntegration(repo,revisions:[merge,parent,side,base],editor:URL(fileURLWithPath:FileManager.default.currentDirectoryPath).appendingPathComponent(".build/debug/TurtleGitMac"))}
        catch {failure=error}
        for window in NSApp.windows {if let parent=window.sheetParent {parent.endSheet(window,returnCode:.cancel)};window.close()}
        var drained=false
        for _ in 0..<3000 {
            if LogWindowModel.activeReferenceReads==0,LogWindowModel.activeHistoryLoads==0,
               MergeWindowModel.activeReads==0,MergeProgressWindowModel.activeOperations==0,
               ExportWindowModel.activeReads==0,ExportWindowModel.activeOperations==0,
               ExportProgressWindowModel.activeOperations==0,ExportWindowController.activeReleases==0,
               RebaseWindowModel.activePreparationReads==0,RebaseWindowModel.activeColumnReads==0,
               RebaseWindowModel.activeReplayOperations==0,RebaseWindowModel.activeStashRestorations==0,
               NSApp.windows.allSatisfy({!$0.isVisible && $0.attachedSheet==nil && $0.sheetParent==nil}) {drained=true;break}
            try await Task.sleep(nanoseconds:10_000_000)
        }
        guard drained else {throw NSError(domain:"TurtleGit.Native.LogIntegration",code:1,userInfo:[NSLocalizedDescriptionKey:"Owned Log integration readers/windows did not drain"])}
        if let failure {throw failure}
        print("PASS: Log integration source targets, moved-ref refresh and ownership family");return
    }
    if ProcessInfo.processInfo.environment["TURTLEGIT_NATIVE_REFERENCE_ONLY"] == "1" { try await verifyNativeSquashReferenceUpdates(repo, editor: URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent(".build/debug/TurtleGitMac")); try await verifyNativeRepeatedAndOmittedReferences(repo, editor: URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent(".build/debug/TurtleGitMac")); return }
    if ProcessInfo.processInfo.environment["TURTLEGIT_NATIVE_REBASE_LIST_ONLY"] == "1" {
        try await verifyListInteraction(repo,revisions:[merge.hash,parent.hash,side.hash,base.hash])
        print("PASS: Rebase list actions and Preserve family");return
    }
    // The full CI path keeps every family. A focused recovery run omits only
    // unrelated Log/Commit/Bisect prefixes whose completed passes are retained.
    if ProcessInfo.processInfo.environment["TURTLEGIT_NATIVE_REPLAY_SELECTION_ONLY"] != "1" {
        try await verifyNativeBisect(executable: repo.executable)
        try await verifyNativeLogWorkingConflicts(executable: repo.executable)
        try await verifyNativeLogDeferredRefresh(executable: repo.executable)
        try await verifyNativeLogUnifiedViewerRouting(executable: repo.executable)
        try await verifyNativeLogParentWorkingComparison(executable: repo.executable)
        try await verifyNativeLogSubmodule(executable: repo.executable)
        try await verifyNativeLogDelete(executable: repo.executable)
        try await verifyNativeLogIgnore(executable: repo.executable)
        try await verifyNativeLogAddModes(executable: repo.executable)
        try await verifyNativeLogHistoryWalk(executable: repo.executable)
        try await verifyNativeCommitVisibleSelection(executable: repo.executable)
        try await verifyNativeSharedUnversionedPreference(executable: repo.executable)
        try await verifyNativeLogLabelVisibility(executable: repo.executable)
        try await verifyNativeLogUnrelatedPaths(executable: repo.executable)
        try await verifyNativeLogPatchPreview(executable: repo.executable)
        try await verifyNativeLogWorkingAddCommit(executable: repo.executable)
        try await verifyNativeLogRevertFlags(executable: repo.executable)
        try await verifyLogIntegration(repo, revisions: [merge, parent, side, base], editor: URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent(".build/debug/TurtleGitMac"))
    }
    if ProcessInfo.processInfo.environment["TURTLEGIT_NATIVE_MENUS_ONLY"] == "1" { try await verifyNativeRebaseMenus(repo, editor: URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent(".build/debug/TurtleGitMac"), revisions: [merge, parent, side, base]); return }
    try await verifyListInteraction(repo, revisions: [merge.hash, parent.hash, side.hash, base.hash])

    let log = LogWindowModel(repository: repo, access: nil)
    log.entries = [merge, parent, side, base]; log.graph = CommitGraph.layout(log.entries); log.bare = false
    var received: [[String]] = []; log.onCherryPick = { received.append($0) }
    log.selected = [side.hash, merge.hash]
    precondition(log.canCherryPick)
    log.request(.cherryPick)
    precondition(received == [[merge.hash, side.hash]] && log.commandRequest == nil)
    let host = NSHostingView(rootView: RevisionTable(model: log)); host.frame = NSRect(x: 0, y: 0, width: 1040, height: 300); host.layoutSubtreeIfNeeded()
    guard let table = findTable(host), let coordinator = table.delegate as? RevisionTable.Coordinator, let menu = table.menu else { fatalError("Actual Log table unavailable") }
    coordinator.menuNeedsUpdate(menu)
    let multi = menu.items.first { $0.title == "Cherry Pick selected commits…" }!
    precondition(multi.isEnabled && multi.image != nil)
    coordinator.cherryPick(); precondition(received.count == 2)
    log.selected = [merge.hash]; coordinator.menuNeedsUpdate(menu)
    let single = menu.items.first { $0.title == "Cherry Pick this commit…" }!
    precondition(single.isEnabled && single.image != nil)
    log.busy = true; precondition(!log.canCherryPick); log.requestCherryPick(); precondition(received.count == 2); log.busy = false
    log.mergeActive = true; precondition(!log.cherryPickAvailable); coordinator.menuNeedsUpdate(menu)
    precondition(!menu.items.contains { $0.title.hasPrefix("Cherry Pick") }); log.mergeActive = false
    log.bare = true; precondition(!log.cherryPickAvailable); log.bare = false
    log.entries[0].isHead = true; precondition(!log.cherryPickAvailable); log.entries[0].isHead = false
    _ = try await repo.run(["update-ref", "refs/stash", merge.hash])
    var historyOptions = HistoryOptions(); historyOptions.allBranches = true
    let stashRows = try await repo.history(options: historyOptions); log.entries[0].references = stashRows.first { $0.hash == merge.hash }!.references
    _ = try await repo.run(["update-ref", "-d", "refs/stash"])
    precondition(log.cherryPickAvailable); log.entries[0].references = []
    log.selected = [merge.hash, parent.hash]; log.entries[1].isHead = true
    precondition(log.cherryPickAvailable); log.entries[1].isHead = false
    log.selected = [base.hash]; precondition(log.canCherryPick)
    print("Actual hosted Log menu: single/multiple/merge/root selection handoff, visible order, icon, busy/bare/first-selected-HEAD/active-merge guards and stash selection passed.")

    let model = RebaseWindowModel(repository: repo, access: nil)
    model.editorExecutable = URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent(".build/debug/TurtleGitMac")
    var modeUpdates = 0, changed = 0
    model.onModeChanged = { modeUpdates += 1 }; model.onChanged = { changed += 1 }
    model.load(cherryPick: [merge.hash, side.hash]); try await settle(model)
    precondition(model.operationTitle == "Cherry Pick" && model.startTitle == "Continue" && modeUpdates == 1)
    precondition(model.entries.map(\.id) == [merge.hash, side.hash] && model.canStart)
    precondition(model.entries.map { model.entryNumber($0) } == [2, 1])
    let before = model.plan!.originalCommits
    model.reloadPlan(); precondition(model.plan!.originalCommits == before)
    model.options.addCherryPickedFrom = true; model.updateAttribution()
    precondition(model.plan!.options.addCherryPickedFrom && UserDefaults.standard.bool(forKey: preference))
    model.selection = [merge.hash]; model.move(up: false)
    precondition(model.entries.map(\.id) == [side.hash, merge.hash]); model.move(up: true)
    precondition(model.entries.map(\.id) == [merge.hash,side.hash] && model.plan!.entries.map(\.id)==[side.hash,merge.hash])
    // RebaseDlg367 refuses Squash on the oldest execution row. The public
    // action setter preserves that complete plan instead of making it invalid.
    let beforeRefusedSquash=String(reflecting:model.plan),beforeRefusedSelection=model.selection
    precondition(!model.revisionActionChoices([side.hash]).contains(.squash))
    model.setAction(.squash,ids:[side.hash])
    precondition(String(reflecting:model.plan)==beforeRefusedSquash && model.selection==beforeRefusedSelection && model.canStart,"Oldest Squash changed the accepted plan/order/selection or disabled a valid start")
    // A non-oldest merge is a valid Squash target in Cherry Pick. Reordering
    // that real action to the oldest position exercises canStart's defensive
    // guard through public actions, without injecting a malformed plan.
    precondition(model.revisionActionChoices([merge.hash]).contains(.squash))
    model.setAction(.squash,ids:[merge.hash])
    precondition(model.plan!.entries.map(\.action)==[.pick,.squash] && model.entries.map(\.id)==[merge.hash,side.hash] && model.canStart)
    model.move(up:false)
    precondition(model.entries.map(\.id)==[side.hash,merge.hash] && model.plan!.entries.first?.id==merge.hash && model.plan!.entries.first?.action == .squash && !model.canStart,"Oldest Squash introduced by reordering did not block Start")
    model.move(up:true)
    precondition(model.entries.map(\.id)==[merge.hash,side.hash] && model.plan!.entries.map(\.action)==[.pick,.squash] && model.canStart,"Restoring legal Squash order did not restore Start")
    model.setAction(.skip, ids: [side.hash]); model.setAction(.edit, ids: [merge.hash]); precondition(model.canStart)
    precondition(model.plan!.entries.map(\.id)==[side.hash,merge.hash] && model.plan!.entries.map(\.action)==[.skip,.edit] && model.selection==beforeRefusedSelection)
    let dialog = NSHostingView(rootView: RebaseDialog(model: model)); dialog.frame = NSRect(x: 0, y: 0, width: 1040, height: 720); dialog.layoutSubtreeIfNeeded()
    precondition(dialog.fittingSize.width > 0 && model.isCherryPick && TurtleGitHelp.topic(dialog:model.operationTitle) == .cherryPick)
    var prompted = 0,questionDecision:RebaseMainlineDecision?,questionIndex:Data?
    let changesBeforeParentCancel=changed
    model.chooseMainline = { commit, choices in
        prompted += 1; precondition(commit.hash == merge.hash && choices.count == 2)
        precondition(choices.map(\.hash)==merge.parents && choices.map(\.number)==[1,2])
        precondition(choices[0].title.contains("Main native parent") && choices[1].title.contains("Side native parent"))
        questionDecision=model.state?.mainlineDecision
        questionIndex=try? Data(contentsOf:root.appendingPathComponent(".git/index"))
        return nil
    }
    model.request("start"); try await settle(model)
    // RebaseDlg2115 asks only when this occurrence is reached. Cancel preserves
    // that durable active checkpoint rather than rolling the replay back to an
    // unstarted draft; its skipped predecessor must not be submitted again.
    guard let cancelledParent=questionDecision,let cancelledIndex=questionIndex else {throw NSError(domain:"NativeCherryPickCheckpoint",code:1,userInfo:[NSLocalizedDescriptionKey:"Reached parent question did not capture its actual checkpoint/index"])}
    let cancelledState=try await repo.rebaseState()
    let cancelReceipt="prompts=\(prompted),active=\(model.active),finished=\(model.finished),decision=\(String(reflecting:model.state?.mainlineDecision)),selection=\(model.selection),changes=\(changed),pending=\(model.pendingBatchWorkers),error=\(String(reflecting:model.error))"
    precondition(prompted==1 && model.active && !model.finished && model.confirmation==nil && !model.canStart && model.pendingBatchWorkers==0,"Reached parent Cancel lost resumable ownership: "+cancelReceipt)
    precondition(cancelledParent.entryID==merge.hash && cancelledParent.commit==merge.hash && cancelledParent.requestedAction == .edit && cancelledParent.step==2 && cancelledParent.parents==merge.parents && cancelledParent.head==parent.hash,"Reached parent question changed occurrence/action/order/HEAD: "+cancelReceipt)
    precondition(cancelledState.mainlineDecision==cancelledParent && model.state?.mainlineDecision==cancelledParent && model.selection==[merge.hash] && changed==changesBeforeParentCancel+1,"Parent Cancel changed its checkpoint or repeated session-change callback: "+cancelReceipt)
    let afterParentCancelIndex=try Data(contentsOf:root.appendingPathComponent(".git/index"))
    precondition(afterParentCancelIndex==cancelledIndex,"Parent Cancel changed the reached index")
    let unchanged = try await repo.rebaseCommit("HEAD"); precondition(unchanged.hash == parent.hash)
    let changesBeforeParentContinue=changed
    model.chooseMainline = { commit, choices in
        prompted += 1;precondition(commit.hash==merge.hash && choices.map(\.hash)==merge.parents && choices.map(\.number)==[1,2])
        precondition(model.state?.mainlineDecision==cancelledParent,"Continue replaced the reached parent receipt")
        return 1
    }
    model.request("continue"); try await settle(model)
    precondition(prompted==2 && model.active && !model.finished && model.state?.mainlineDecision==nil && changed==changesBeforeParentContinue+1,"Accepted parent continuation did not settle exactly once: prompts=\(prompted),changes=\(changed),error=\(String(reflecting:model.error))")
    precondition(model.state?.isCherryPick == true && model.state?.stoppedCommit == merge.hash)
    let picked = try await repo.rebaseCommit("HEAD")
    precondition(picked.message.contains("(cherry picked from commit " + merge.hash + ")"))
    let reopened = RebaseWindowModel(repository: GitRepository(root: root, executable: git), access: nil)
    reopened.finished = true
    reopened.load(); try await settle(reopened)
    precondition(!reopened.finished)
    precondition(reopened.isCherryPick && reopened.operationTitle == "Cherry Pick")
    precondition(reopened.entries.map(\.id) == [merge.hash, side.hash] && !reopened.canStart)
    precondition(reopened.replayRows.map(\.progress) == [.completed, .current])
    reopened.execute("continue"); try await settle(reopened)
    precondition(reopened.finished && !reopened.active && reopened.status == "Cherry Pick finished")
    let branch = try await repo.branch(); precondition(branch == "target")
    print("Actual Cherry Pick model/dialog host: order/IDs/actions, attribution persistence, cancel leaves HEAD unchanged, merge parent metadata, Edit, reopened mode and Continue passed. No displayed windows or alerts.")
    let multiplePicker = LogWindowModel(repository: repo, access: nil, selecting: true, selectingMultiple: true)
    multiplePicker.entries = [merge, parent, side]; multiplePicker.selected = [side.hash, merge.hash]
    var chosen: [LogEntry] = []
    multiplePicker.finishMultipleSelection = { chosen = $0 ?? [] }
    precondition(multiplePicker.canAcceptSelection)
    multiplePicker.accept(); precondition(chosen.map(\.hash) == [merge.hash, side.hash])
    chosen = []; multiplePicker.busy = true; multiplePicker.accept(); precondition(chosen.isEmpty)
    multiplePicker.busy = false; multiplePicker.selected = []; precondition(!multiplePicker.canAcceptSelection)
    let singlePicker = LogWindowModel(repository: repo, access: nil, selecting: true)
    singlePicker.entries = multiplePicker.entries; singlePicker.selected = [merge.hash, side.hash]
    precondition(!singlePicker.canAcceptSelection)
    singlePicker.selected = [merge.hash]; var selectedOne: LogEntry?
    singlePicker.finishSelection = { selectedOne = $0 }; singlePicker.accept(); precondition(selectedOne?.hash == merge.hash)

    _ = try await repo.run(["checkout", "side"])
    _ = try await repo.run(["commit", "--allow-empty", "-m", "Repeated native empty"])
    let empty = try await repo.rebaseCommit("HEAD")
    _ = try await repo.run(["checkout", "target"])
    let adding = RebaseWindowModel(repository: repo, access: nil); adding.editorExecutable = model.editorExecutable
    adding.load(cherryPick: [empty.hash]); try await settle(adding)
    precondition(adding.canAdd)
    let addHost = NSHostingView(rootView: RebaseDialog(model: adding)); addHost.frame = NSRect(x: 0, y: 0, width: 1040, height: 720); addHost.layoutSubtreeIfNeeded(); precondition(addHost.fittingSize.width > 0)
    let originalPlan = adding.plan!
    adding.pickingCommits = true; precondition(!adding.canAdd && !adding.canStart)
    adding.finishPickingCommits(nil); precondition(adding.plan!.originalCommits == originalPlan.originalCommits)
    adding.pickingCommits = true; adding.finishPickingCommits([empty.hash]); try await settle(adding)
    precondition(adding.entries.map(\.occurrence) == [1, 0])
    precondition(adding.selection == [adding.entries[0].id] && adding.entries[0].action == .pick)
    adding.options.preserveMerges = true; precondition(!adding.canAdd); adding.options.preserveMerges = false
    adding.setAction(.edit, ids: Set(adding.entries.map(\.id)))
    adding.request("start"); try await settle(adding)
    precondition(adding.active && adding.state?.stoppedEntryID == empty.hash && !adding.canAdd)
    adding.execute("continue"); try await settle(adding)
    precondition(adding.active && adding.state?.stoppedEntryID == empty.hash + ":1")
    precondition(adding.selection == [empty.hash + ":1"] && adding.entries.map(\.id) == [empty.hash + ":1", empty.hash])
    let reopenedDuplicate = RebaseWindowModel(repository: GitRepository(root: root, executable: git), access: nil)
    reopenedDuplicate.load(); try await settle(reopenedDuplicate)
    precondition(reopenedDuplicate.entries.map(\.id) == [empty.hash + ":1", empty.hash])
    precondition(reopenedDuplicate.replayRows.map(\.progress) == [.completed, .current])
    reopenedDuplicate.execute("continue"); try await settle(reopenedDuplicate)
    precondition(reopenedDuplicate.finished && !reopenedDuplicate.active)
    print("Actual native Add: multiple-picker OK order/busy/empty checks, single-picker regression, cancel preserves plan, repeated Add uses distinct row IDs, active/Preserve Merges guards, repeated Edit/Continue selection and reopening passed.")
    let draftModel = RebaseWindowModel(repository: repo, access: nil)
    draftModel.load(); try await settle(draftModel)
    precondition(draftModel.plan == nil && draftModel.options.upstream.isEmpty && draftModel.canAdd && !draftModel.canStart)
    let draftHost = NSHostingView(rootView: RebaseDialog(model: draftModel)); draftHost.frame = NSRect(x: 0, y: 0, width: 1040, height: 720); draftHost.layoutSubtreeIfNeeded()
    draftModel.addCommits([merge.hash, side.hash]); try await settle(draftModel)
    precondition(draftModel.entries.map { $0.commit.hash } == [merge.hash, side.hash] && !draftModel.canStart && draftModel.canAdd)
    precondition(draftModel.entries.map { draftModel.entryNumber($0) } == [2, 1])
    draftModel.selection = [merge.hash]; draftModel.setAction(.skip)
    precondition(draftModel.entries[0].action == .skip)
    draftModel.move(up: false); precondition(draftModel.entries.map { $0.commit.hash } == [side.hash, merge.hash])
    let preservedDraft = draftModel.entries.map(\.id)
    draftModel.pickingCommits = true; draftModel.finishPickingCommits(nil)
    precondition(draftModel.entries.map(\.id) == preservedDraft)
    draftModel.options.preserveMerges = true; precondition(!draftModel.canAdd); draftModel.options.preserveMerges = false
    draftModel.options.upstream = "missing-upstream"; draftModel.plan = nil; draftModel.draftEntries = []
    draftModel.addCommits([side.hash]); try await settle(draftModel)
    precondition(draftModel.entries.map { $0.commit.hash } == [side.hash] && !draftModel.canStart)
    draftModel.options.upstream = "side"; draftModel.reloadPlan()
    let loadedPlan = Date().addingTimeInterval(30)
    while draftModel.plan == nil && Date() < loadedPlan { try await Task.sleep(nanoseconds: 10_000_000) }
    precondition(draftModel.plan != nil && draftModel.draftEntries.isEmpty)
    // Represent a reference reload superseded by opening Add: valid references, no completed plan yet.
    draftModel.plan = nil; draftModel.draftEntries = []
    draftModel.addCommits([empty.hash]); try await settle(draftModel)
    precondition(draftModel.plan?.hasAddedCommits == true && draftModel.entries.first?.commit.hash == empty.hash && draftModel.canStart)
    print("Actual draft Add: enabled without upstream/plan, newest-first draft rows/IDs/actions/order, Cancel/Preserve guards, invalid-reference drafts, valid-reference rebuild and Add during pending reload passed.")
    func replayReceipt(_ value:RebaseWindowModel,_ prompts:Int)->String {
        "prompts=\(prompts),canStart=\(value.canStart),canContinue=\(value.canContinueReplay),busy=\(value.busy),revisionBusy=\(value.revisionFiles.busy),pending=\(value.pendingBatchWorkers),active=\(value.active),finished=\(value.finished),state=\(String(reflecting:value.state).prefix(2500)),confirmation=\(String(reflecting:value.confirmation)),error=\(String(reflecting:value.error))"
    }
    func admitReplayPlanEdit(_ value:RebaseWindowModel) async throws {
        let deadline=Date().addingTimeInterval(30)
        while (!value.editable || value.pendingBatchWorkers != 0) && Date()<deadline {try await Task.sleep(nanoseconds:10_000_000)}
        precondition(value.editable && value.pendingBatchWorkers==0,"Squash plan edit not available: "+replayReceipt(value,0))
    }
    func admitReplayRequest(_ value:RebaseWindowModel,_ action:String,_ phase:String) async throws {
        let deadline=Date().addingTimeInterval(30)
        func ready()->Bool { !value.busy && !value.revisionFiles.busy && value.pendingBatchWorkers==0 && (action == "start" ? value.canStart:value.canContinueReplay) }
        while !ready() && Date()<deadline {try await Task.sleep(nanoseconds:10_000_000)}
        precondition(ready(),"\(phase) request not available: "+replayReceipt(value,0))
        value.request(action)
        precondition(value.busy,"\(phase) available request was not admitted: "+replayReceipt(value,0))
    }
    let beforeEmpty = try await repo.rebaseCommit("HEAD")
    let emptyPatch = RebaseWindowModel(repository: repo, access: nil); emptyPatch.editorExecutable = model.editorExecutable
    var emptyPrompts = 0; emptyPatch.chooseEmptyResult = { emptyPrompts += 1; return .cancel }
    emptyPatch.load(cherryPick: [side.hash]); try await settle(emptyPatch)
    try await admitReplayRequest(emptyPatch,"start","Empty Cancel start")
    let emptyDeadline = Date().addingTimeInterval(30)
    while emptyPatch.busy && Date() < emptyDeadline { try await Task.sleep(nanoseconds: 10_000_000) }
    precondition(!emptyPatch.busy && emptyPatch.error == nil && emptyPatch.active && emptyPrompts == 1)
    precondition(emptyPatch.state?.conflicts.isEmpty == true && emptyPatch.state?.stoppedCommit == side.hash)
    precondition(emptyPatch.selection == [side.hash])
    emptyPatch.chooseEmptyResult = { emptyPrompts += 1; return .skip }; try await admitReplayRequest(emptyPatch,"continue","Empty Skip continuation"); try await settle(emptyPatch)
    precondition(emptyPatch.finished && !emptyPatch.active)
    let afterEmpty = try await repo.rebaseCommit("HEAD"); precondition(afterEmpty.hash == beforeEmpty.hash)
    precondition(emptyPrompts == 2)
    let keepEmpty = RebaseWindowModel(repository: repo, access: nil); keepEmpty.editorExecutable = model.editorExecutable
    var keepPrompts = 0; keepEmpty.chooseEmptyResult = { keepPrompts += 1; return .commit }
    var emptyAmendFailures:[RebaseCleanCommitFailure]=[]
    keepEmpty.chooseCleanCommitFailure={ failure in emptyAmendFailures.append(failure);return .retry }
    keepEmpty.load(cherryPick: [side.hash]); try await settle(keepEmpty); try await admitReplayRequest(keepEmpty,"start","Empty Commit start"); try await settle(keepEmpty)
    // RebaseDlg's original-message commit may be empty, but its subsequent
    // attribution amendment has no --allow-empty. Default Retry returns to the
    // durable editor with that first commit retained; Continue must not create
    // the original commit twice. Ignore accepts the failed amendment, not its text.
    guard let emptyPhase=keepEmpty.state?.conflictMessage else {
        throw NSError(domain:"NativeCherryPickCheckpoint",code:2,userInfo:[NSLocalizedDescriptionKey:"Empty Commit did not retain its message phase: "+replayReceipt(keepEmpty,keepPrompts)])
    }
    let originalEmpty=try await repo.rebaseCommit("HEAD"),originalEmptyFiles=try await repo.files(in:originalEmpty)
    let emptyIndex=try Data(contentsOf:root.appendingPathComponent(".git/index"))
    let emptyRetryState=try await repo.rebaseState()
    precondition(keepEmpty.active && !keepEmpty.finished && keepEmpty.state?.isEditPause == true && keepPrompts==1 && emptyAmendFailures.count==1,"Empty Commit Retry outcome: "+replayReceipt(keepEmpty,keepPrompts))
    precondition(emptyPhase.phase == .pending && emptyPhase.needsAmend && emptyPhase.requestedAction == .pick && emptyPhase.entryID==side.hash && emptyPhase.originalCommit==side.hash && emptyPhase.beforeHead==beforeEmpty.hash && emptyPhase.head==originalEmpty.hash && emptyRetryState.conflictMessage==emptyPhase)
    precondition(emptyPhase.originalMessage==side.message && emptyPhase.rawMessage==keepEmpty.amendMessage && emptyPhase.rawMessage.contains("(cherry picked from commit "+side.hash+")"))
    precondition(originalEmpty.parents==[beforeEmpty.hash] && originalEmptyFiles.isEmpty && originalEmpty.author==side.author && originalEmpty.email==side.email && originalEmpty.date==side.date && originalEmpty.message==side.message)
    let firstEmptyFailure=emptyAmendFailures[0]
    precondition(firstEmptyFailure.head==originalEmpty.hash && firstEmptyFailure.exitCode != 0 && firstEmptyFailure.command.contains("--amend") && firstEmptyFailure.command.contains("--only") && !firstEmptyFailure.command.contains("--allow-empty"))
    keepEmpty.chooseCleanCommitFailure={ failure in
        precondition(failure.head==originalEmpty.hash && failure.message==firstEmptyFailure.message && failure.exitCode != 0 && failure.command.contains("--amend") && !failure.command.contains("--allow-empty"))
        emptyAmendFailures.append(failure);return .ignore
    }
    try await admitReplayRequest(keepEmpty,"continue","Empty Commit message Retry/Ignore");try await settle(keepEmpty)
    precondition(keepEmpty.finished && !keepEmpty.active && keepPrompts == 1 && emptyAmendFailures.count==2,"Empty Commit Ignore outcome: "+replayReceipt(keepEmpty,keepPrompts))
    let keptEmpty = try await repo.rebaseCommit("HEAD"), keptFiles = try await repo.files(in: keptEmpty)
    let afterEmptyIndex=try Data(contentsOf:root.appendingPathComponent(".git/index"))
    precondition(keptEmpty.hash==originalEmpty.hash && afterEmptyIndex==emptyIndex && keptEmpty.message==side.message)
    precondition(keptEmpty.parents == [beforeEmpty.hash] && keptFiles.isEmpty && keptEmpty.author == side.author && keptEmpty.email==side.email && keptEmpty.date == side.date)
    let beforeDirectEmpty=try await repo.rebaseCommit("HEAD")
    let beforeDirectIndex=try Data(contentsOf:root.appendingPathComponent(".git/index"))
    let directEmpty=RebaseWindowModel(repository:repo,access:nil);directEmpty.editorExecutable=model.editorExecutable
    var directPrompts=0
    directEmpty.chooseEmptyResult={directPrompts+=1;return .commit}
    directEmpty.chooseCleanCommitFailure={_ in preconditionFailure("Unchanged empty-commit message must not require a secondary amendment")}
    directEmpty.load(cherryPick:[side.hash]);try await settle(directEmpty);try await admitReplayPlanEdit(directEmpty)
    let savedDirectAttribution=directEmpty.options.addCherryPickedFrom
    directEmpty.options.addCherryPickedFrom=false;directEmpty.updateAttribution()
    precondition(directEmpty.plan?.options.addCherryPickedFrom==false && !UserDefaults.standard.bool(forKey:preference))
    try await admitReplayRequest(directEmpty,"start","Unchanged-message Empty Commit");try await settle(directEmpty)
    precondition(directEmpty.finished && !directEmpty.active && directPrompts==1,"Unchanged-message Empty Commit outcome: "+replayReceipt(directEmpty,directPrompts))
    let directCommit=try await repo.rebaseCommit("HEAD"),directFiles=try await repo.files(in:directCommit)
    let afterDirectIndex=try Data(contentsOf:root.appendingPathComponent(".git/index"))
    precondition(directCommit.parents==[beforeDirectEmpty.hash] && directFiles.isEmpty && directCommit.message==side.message && directCommit.author==side.author && directCommit.email==side.email && directCommit.date==side.date && afterDirectIndex==beforeDirectIndex)
    directEmpty.options.addCherryPickedFrom=savedDirectAttribution;directEmpty.updateAttribution()
    precondition(UserDefaults.standard.bool(forKey:preference)==savedDirectAttribution)
    print("Actual empty-patch choices: Cancel retains HEAD/recovery, Skip retains target HEAD, unchanged-message Commit finishes with exact empty source metadata; attribution amendment Retry/Continue/Ignore retains the original empty commit and index without duplicating it. Decisions injected.")

    _ = try await repo.run(["checkout", "-b", "native-squash-source"])
    var squashCommits: [LogEntry] = []
    for (name, date) in [("one", "2001-01-01T01:02:03+02:00"), ("two", "2002-02-02T02:03:04-03:00")] {
        let path = "native-squash-" + name + ".txt"
        try Data(name.utf8).write(to: root.appendingPathComponent(path)); try await repo.stage([path])
        _ = try await repo.run(["commit", "-m", "Squash " + name + "\n\n# literal source 雪"], environmentOverrides: ["GIT_AUTHOR_DATE": date, "GIT_AUTHOR_NAME": "Author " + name, "GIT_AUTHOR_EMAIL": name + "@example.invalid"])
        squashCommits.append(try await repo.rebaseCommit("HEAD"))
    }
    _ = try await repo.run(["checkout", "target"])
    UserDefaults.standard.set(1, forKey: "SquashDate")
    let squash = RebaseWindowModel(repository: repo, access: nil); squash.editorExecutable = model.editorExecutable
    squash.load(cherryPick: squashCommits.reversed().map(\.hash)); try await settle(squash)
    precondition(squash.plan?.options.squashDate == .latest)
    try await admitReplayPlanEdit(squash)
    squash.setAction(.squash, ids: [squashCommits[1].hash])
    precondition(squash.plan?.entries.map(\.action)==[.pick,.squash],"Squash action was not accepted: "+replayReceipt(squash,0))
    try await admitReplayRequest(squash,"start","Squash start"); try await settle(squash)
    precondition(squash.active && !squash.finished && squash.state?.squashMessage != nil && squash.tab == 1 && squash.error == nil,"Squash initial pause: "+replayReceipt(squash,0))
    precondition(squash.amendMessage.contains("Squash one") && squash.amendMessage.contains("Squash two") && squash.amendMessage.contains("# literal source 雪"))
    precondition(squash.selection == [squashCommits[1].hash])
    let splitDateState = try await repo.beginRebaseSplit()
    let splitDateModel = CommitWindowModel(repository: repo, access: nil)
    splitDateModel.loadReplaySplit(splitDateState, message: squash.amendMessage); try await settleCommit(splitDateModel)
    let selectedDate = splitDateModel.authorDate
    splitDateModel.dateChanged(); try await Task.sleep(nanoseconds: 100_000_000)
    precondition(splitDateModel.authorDate == selectedDate && ISO8601DateFormatter().string(from: selectedDate) == ISO8601DateFormatter().string(from: ISO8601DateFormatter().date(from: squashCommits[1].date)!))
    try await repo.cancelUnstartedRebaseSplit()
    let squashReopened = RebaseWindowModel(repository: GitRepository(root: root, executable: git), access: nil)
    squashReopened.editorExecutable = model.editorExecutable; squashReopened.load(); try await settle(squashReopened)
    precondition(squashReopened.isCherryPick && squashReopened.tab == 1 && squashReopened.amendMessage == squash.amendMessage)
    let squashHost = NSHostingView(rootView: RebaseDialog(model: squashReopened)); squashHost.frame = NSRect(x: 0, y: 0, width: 1040, height: 720); squashHost.layoutSubtreeIfNeeded()
    func findEditor(_ view: NSView) -> NSTextView? {
        if let text = view as? NSTextView, text.isEditable { return text }
        return view.subviews.compactMap { findEditor($0) }.first
    }
    guard let editor = findEditor(squashHost) else { fatalError("Actual multiline squash editor unavailable") }
    precondition(editor.string == squashReopened.amendMessage)
    let approved = "Native combined 雪\n\n# literal approved\nDetails"
    squashReopened.amendMessage = approved; try await admitReplayRequest(squashReopened,"continue","Squash approval"); try await settle(squashReopened)
    precondition(squashReopened.finished && !squashReopened.active,"Squash Continue outcome: "+replayReceipt(squashReopened,0))
    let combined = try await repo.rebaseCommit("HEAD")
    precondition(combined.author == squashCommits[0].author && combined.email == squashCommits[0].email && combined.date == squashCommits[1].date)
    // Pretty-format %B adds its own record terminator. Verify the committed
    // object payload itself, preserving every Unicode/comment/trailing byte.
    let approvedObject=try await repo.run(["cat-file","commit",combined.hash]).stdout
    guard let bodyBoundary=approvedObject.range(of:Data([10,10])) else {
        throw NSError(domain:"NativeCherryPickCheckpoint",code:3,userInfo:[NSLocalizedDescriptionKey:"Combined commit has no raw header/body boundary: bytes=\(approvedObject.count)"])
    }
    let approvedBody=approvedObject.subdata(in:bodyBoundary.upperBound..<approvedObject.count)
    let expectedApprovedBody=Data((approved+"\n").utf8)
    precondition(approvedBody==expectedApprovedBody,"Squash raw message mismatch: expectedBytes=\(expectedApprovedBody.count),actualBytes=\(approvedBody.count),actual=\(String(reflecting:String(decoding:approvedBody,as:UTF8.self).prefix(512)))")
    print("Actual native squash: Advanced SquashDate captured, editor pause without error alert, original selected identity, reopened Cherry Pick/multiline editor, exact Unicode/comment message approval, first author/latest date and Continue passed.")
    try await verifyNativeSplit(repo, editor: model.editorExecutable)
    try await verifyNativeRecoveryFiles(repo, editor: model.editorExecutable)
    try await verifyNativeSquashConflict(repo, editor: model.editorExecutable)
    try await verifyNativeEmptySquash(repo, editor: model.editorExecutable)
    try await verifyNativeEmptySquash(repo, editor: model.editorExecutable, repeatedConflicts: true)
    try await verifyNativeSquashReferenceUpdates(repo, editor: model.editorExecutable)
    try await verifyNativeRepeatedAndOmittedReferences(repo, editor: model.editorExecutable)
    try await verifyNativeRebaseMenus(repo, editor: model.editorExecutable, revisions: [merge, parent, side, base])
    print("PASS: Cherry Pick selection, mainline, draft Add and replay recovery family")



}
@main struct Receiver { @MainActor static func main() async throws { try await verify() } }
