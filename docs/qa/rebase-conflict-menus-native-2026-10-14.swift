import AppKit
import TurtleGitCore

@main struct RebaseConflictMenusVerification {
    struct Failure: Error, CustomStringConvertible { let description: String }
    static func require(_ condition: Bool, _ message: String) throws { if !condition { throw Failure(description: message) } }
    @MainActor static var traceStart = ProcessInfo.processInfo.systemUptime
    @MainActor static weak var traceOwner: RebaseWindowController?
    @MainActor static func trace(_ phase: String, line: UInt = #line) {
        let elapsed=ProcessInfo.processInfo.systemUptime-traceStart
        var state="owner=nil"
        if let owner=traceOwner {
            let model=owner.model,window=owner.window
            state="owner=\(ObjectIdentifier(owner)),retired=\(model.retired),busy=\(model.busy),pending=\(model.pendingBatchWorkers),reads=\(RebaseWindowModel.activePreparationReads),question=\(model.hasReplayQuestion),active=\(model.active),rows=\(model.conflictRows.count),window=\(String(describing:window.map{ObjectIdentifier($0)})),visible=\(window?.isVisible ?? false),sheet=\(String(describing:window.flatMap{$0.attachedSheet}.map{ObjectIdentifier($0)})),base=\(owner.conflictBaseViewer != nil),ignore=\(owner.conflictIgnoreWindow != nil),add=\(owner.conflictAddWindow != nil),revert=\(owner.conflictRevertWindow != nil),error=\(String(reflecting:model.error.map{String($0.prefix(256))}))"
        }
        fputs("REPLAY MENUS elapsed=\(String(format:"%.3f",elapsed)) line=\(line) \(phase) \(state)\n",stderr);fflush(stderr)
    }
    @MainActor static func wait(line: UInt = #line, _ condition: () -> Bool) async throws {
        trace("ENTER WAIT",line:line)
        for iteration in 0..<2000 {
            if condition() { trace("READY iteration=\(iteration)",line:line); return }
            if iteration % 500 == 0 {trace("WAIT iteration=\(iteration)",line:line)}
            try await Task.sleep(nanoseconds:10_000_000)
        }
        trace("TIMEOUT",line:line)
        throw Failure(description:"Replay file menu timeout at line \(line)")
    }
    @MainActor static func descendants(_ view: NSView) -> [NSView] { [view] + view.subviews.flatMap(descendants) }
    @MainActor static func main() async { do { try await verify() } catch { fputs("Replay file menu failed: \(error)\n",stderr);exit(1) } }
    struct PrivateBookmarks:RepositoryBookmarkProvider {
        func create(for url:URL) throws -> Data {Data(url.path.utf8)}
        func resolve(_ data:Data) throws -> ResolvedBookmark {ResolvedBookmark(url:URL(fileURLWithPath:String(decoding:data,as:UTF8.self)),stale:false)}
        func startAccessing(_ url:URL)->Bool {true}
        func stopAccessing(_ url:URL) {}
    }
    @MainActor static func verifyComparisons(owner:RebaseWindowController,repo:GitRepository,root:URL,path:String,clean:String,prefs:UserDefaults) async throws {
        traceOwner=owner;trace("ENTER comparisons");defer {trace("EXIT comparisons")}
        let model=owner.model,window=owner.window!,git=URL(fileURLWithPath:CommandLine.arguments[2])
        let all=model.conflictFileMenu([path,clean]);var externalChoice:Bool?
        owner.openConflictUnifiedExternal={_,alternate,_ in externalChoice=alternate;return false}
        trace("ACTION model.showConflictUnified")
        model.showConflictUnified(all,alternate:true)
        try await wait {!model.busy && RebaseWindowModel.activePreparationReads==0 && owner.conflictUnifiedWindows.count==1}
        var expected=Data()
        for row in all.rows {expected.append(try await repo.run(["diff","--no-ext-diff","--no-textconv","--no-color",all.head,"--",row.path]+(row.originalPath.map {[$0]} ?? [])).stdout)}
        let viewer=owner.conflictUnifiedWindows.values.first!
        try require(externalChoice==true && viewer.model.readOnly && viewer.model.exportDocument.bytes==expected,"Unified diff lost selected order/raw bytes/Shift")
        viewer.model.busy=true;try require(!owner.windowShouldClose(window),"Parent closed while unified child was busy");viewer.model.busy=false
        trace("ACTION viewer.close")
        viewer.close();try await wait {owner.conflictUnifiedWindows.isEmpty}
        let workspace=RepositoryModel(startMonitoring:false,initializePreferences:false);workspace.fileComparisonPreferences=prefs
        var opened:[String]=[],choices:[Bool]=[]
        workspace.fileComparisonPresentation={_,file in opened.append(file.path);choices.append(ComparisonToolInvocation.capture)}
        var mixed:([String],Bool)?
        model.onConflictWorkingComparison={paths,amend in mixed=(paths,amend);workspace.showWorkingFiles(repository:repo,access:nil,paths:paths,amendToParent:amend,owner:window)}
        ComparisonToolInvocation.$alternate.withValue(true) {model.compareConflictMenu(all)}
        model.selectedConflicts=[clean]
        try await wait {!model.busy && !workspace.busy && RebaseWindowModel.activePreparationReads==0 && FileListComparisonSession.activeOperations==0}
        try require(mixed?.0==all.paths && mixed?.1==false && Set(opened)==Set([path,clean]) && choices.allSatisfy {$0},"Mixed comparison dropped rows or Shift")
        model.markConflictForComparison(model.conflictFileMenu([clean]));try await wait {!model.busy}
        let captured=model.conflictFileMenu([path]);try require(captured.comparisonMark?.path==clean,"Local comparison mark was not captured")
        model.markConflictForComparison(model.conflictFileMenu([path]));try await wait {!model.busy}
        opened=[];choices=[];var prepared:(PreparedFileComparisonMark,PreparedFileComparisonMark,Bool)?
        model.onConflictPreparedComparison={marked,current in
            prepared=(marked,current,ComparisonToolInvocation.capture)
            if marked.workingAccess==nil {workspace.showPreparedFileComparison(repository:repo,access:nil,marked:marked,current:current,owner:window)}
        }
        model.compareConflictWithMarked(captured,alternate:true)
        try await wait {!model.busy && !workspace.busy && RebaseWindowModel.activePreparationReads==0 && FileListComparisonSession.activeOperations==0}
        try require(prepared?.0.path==clean && prepared?.1.path==path && prepared?.2==true && opened==[path] && choices==[true],"Captured local mark comparison followed a new mark")
        let external=root.appendingPathComponent("external-mark.txt");try Data("external marked bytes\n".utf8).write(to:external)
        let bookmarks=PrivateBookmarks(),grant=RepositoryAccessLease(url:root,provider:bookmarks)
        let store=WorkingComparisonMarkStore(storageURL:root.appendingPathComponent("private-mark.json"),provider:bookmarks)
        _ = try store.remember(file:external,permission:grant);let access=try store.acquire()
        model.importConflictComparisonMark(access);let imported=model.conflictFileMenu([path])
        model.markConflictForComparison(model.conflictFileMenu([clean]));try await wait {!model.busy};model.importConflictComparisonMark(access)
        try require(model.conflictComparisonMark?.path==clean,"Repeated Finder mark overwrote local choice")
        model.compareConflictWithMarked(imported,alternate:false);try await wait {!model.busy}
        try require(prepared?.0.workingAccess?.mark.id==access.mark.id && prepared?.1.path==path && prepared?.2==false,"Imported mark lost captured permission/endpoint")
        // Real initialized working gitlink history, without advancing the parent.
        let index=root.appendingPathComponent(".git/index"),savedIndex=try Data(contentsOf:index),mode=try FileManager.default.attributesOfItem(atPath:index.path)[.posixPermissions]!
        let modulePath="module",moduleRoot=root.appendingPathComponent(modulePath),modules=root.appendingPathComponent(".gitmodules")
        try require(!FileManager.default.fileExists(atPath:moduleRoot.path) && !FileManager.default.fileExists(atPath:modules.path),"Submodule fixture target already exists")
        try FileManager.default.createDirectory(at:moduleRoot,withIntermediateDirectories:true)
        defer {try? savedIndex.write(to:index,options:.atomic);try? FileManager.default.setAttributes([.posixPermissions:mode],ofItemAtPath:index.path);try? FileManager.default.removeItem(at:moduleRoot);try? FileManager.default.removeItem(at:modules)}
        trace("GIT ENTER")
        let child=GitRepository(root:moduleRoot,executable:git);_ = try await child.run(["init","-b","main"])
        for (key,value) in [("user.name","Module QA"),("user.email","qa@example.invalid"),("commit.gpgsign","false"),("core.hooksPath","/dev/null")] {_ = try await child.run(["config",key,value])}
        try Data("module bytes\n".utf8).write(to:moduleRoot.appendingPathComponent("module.txt"));try await child.stage(["module.txt"]);_ = try await child.commit(message:"Module history")
        trace("GIT ENTER")
        let childHead=try await child.run(["rev-parse","HEAD"]).text.trimmingCharacters(in:.newlines)
        try Data("[submodule \"module\"]\n\tpath = module\n\turl = ./module\n".utf8).write(to:modules)
        trace("GIT ENTER")
        _ = try await repo.run(["update-index","--add","--cacheinfo","160000",childHead,modulePath])
        model.refreshState();try await wait {!model.busy && model.conflictRows.contains {$0.path==modulePath}}
        let moduleMenu=model.conflictFileMenu([modulePath]);try require(model.canConflictFileCommand(.submoduleLog,menu:moduleMenu) && !model.canMarkConflictComparison(moduleMenu),"Gitlink history/mark gates wrong")
        var loaded:GitRepository?;model.onConflictSubmoduleLog={loaded=$0};model.conflictFileCommand(.submoduleLog,menu:moduleMenu)
        try await wait {!model.busy && SubmoduleWorkingLogSession.activeReads==0}
        guard let loaded else {throw Failure(description:"Submodule Log callback missing: "+(model.error ?? ""))}
        let childRows=try await loaded.history();try require(loaded.root.resolvingSymlinksInPath().path==moduleRoot.resolvingSymlinksInPath().path && childRows.first?.hash==childHead,"Submodule Log endpoint mismatch: \(loaded.root.path), expected \(moduleRoot.path); HEAD \(childRows.first?.hash ?? "nil"), expected \(childHead)")
        // Stale generation and retired async preparation cannot publish a viewer.
        let stale=model.conflictFileMenu([path]);model.refreshState();try await wait {!model.busy}
        trace("ACTION model.showConflictUnified")
        model.showConflictUnified(stale);try require(!model.busy && owner.conflictUnifiedWindows.isEmpty,"Stale unified popup launched")
        traceOwner=nil;trace("ENTER model-only late comparison")
        let late=RebaseWindowModel(repository:repo,access:nil,messageDefaults:prefs);late.load();try await wait {!late.busy && late.fileRecovery}
        trace("GIT ENTER")
        let snapshot=try await repo.rebaseSessionSnapshot();var reply:CheckedContinuation<RebaseSessionSnapshot,Never>?,delivered=0
        late.readSession={_,_ in await withCheckedContinuation {reply=$0}};late.onConflictUnified={_,_,_,_ in delivered += 1}
        late.showConflictUnified(late.conflictFileMenu([path]));try await wait {reply != nil};late.retire();reply?.resume(returning:snapshot)
        try await wait {RebaseWindowModel.activePreparationReads==0}
        try require(delivered==0 && late.error==nil && late.conflictComparisonMark==nil,"Retired comparison preparation published")
        traceOwner=owner;trace("EXIT model-only late comparison")
    }
    @MainActor static func verifyReplayMessages(root:URL,git:URL) async throws {
        traceOwner=nil;trace("ENTER replay messages");defer {trace("EXIT replay messages")}
        for kind in ["cancel","retire","pick","squash"] {
            trace("ENTER replay message kind=\(kind)")
            let location=root.appendingPathComponent("messages-"+kind);try FileManager.default.createDirectory(at:location,withIntermediateDirectories:true)
            let repo=GitRepository(root:location,executable:git),path="message conflict 雪.txt",group="group-first.txt"
            trace("GIT ENTER")
            _ = try await repo.run(["init","-b","main"])
            for (key,value) in [("user.name","Message QA"),("user.email","qa@example.invalid"),("commit.gpgsign","false"),("core.hooksPath","/dev/null"),("core.commentchar",";")] {_ = try await repo.run(["config",key,value])}
            try Data("base\n".utf8).write(to:location.appendingPathComponent(path));try await repo.stage([path]);_ = try await repo.commit(message:"base")
            trace("GIT ENTER")
            let base=try await repo.rebaseCommit("HEAD");_ = try await repo.run(["switch","-c","upstream"])
            try Data("destination\n".utf8).write(to:location.appendingPathComponent(path));try await repo.stage([path]);_ = try await repo.commit(message:"destination")
            trace("GIT ENTER")
            _ = try await repo.run(["switch","-c","topic",base.hash])
            try Data("group first\n".utf8).write(to:location.appendingPathComponent(group));try await repo.stage([group])
            trace("GIT ENTER")
            _ = try await repo.run(["commit","--author","First Message <first@example.invalid>","-m","first source"],environmentOverrides:["GIT_AUTHOR_DATE":"2001-02-03T04:05:06+02:00"])
            try Data("source\n".utf8).write(to:location.appendingPathComponent(path));try await repo.stage([path])
            trace("GIT ENTER")
            _ = try await repo.run(["commit","--author","Last Message <last@example.invalid>","-m","last source"],environmentOverrides:["GIT_AUTHOR_DATE":"2002-03-04T05:06:07-03:00"])
            trace("GIT ENTER")
            let source=try await repo.rebaseCommit("HEAD")
            var options=RebaseOptions();options.branch="topic";options.upstream="upstream";options.squashDate = .latest
            trace("GIT ENTER")
            var plan=try await repo.rebasePlan(options);if kind=="squash" {plan.entries[plan.entries.count-1].action = .squash}
            let editor=URL(fileURLWithPath:FileManager.default.currentDirectoryPath).appendingPathComponent("build/Build/Products/Debug/TurtleGitMac.app/Contents/MacOS/TurtleGitMac")
            trace("GIT ENTER")
            _ = try await repo.startRebase(plan,editorExecutable:editor)
            try Data("resolved message bytes\n".utf8).write(to:location.appendingPathComponent(path));try await repo.stage([path])
            let suite="TurtleGit.ReplayMessage."+UUID().uuidString,prefs=UserDefaults(suiteName:suite)!
            prefs.set(false,forKey:"EnableLogCache");prefs.set(false,forKey:"EnableGravatar");prefs.set(false,forKey:"ConfirmKillProcess")
            prefs.set(true,forKey:"StripCommentedLines");prefs.set(false,forKey:"SanitizeCommitMsg")
            defer {prefs.removePersistentDomain(forName:suite)}
            let owner=RebaseWindowController(repository:repo,access:nil,preferences:prefs),model=owner.model
            traceOwner=owner;trace("Owner constructed")
            model.confirmConflictHints={true};model.chooseEmptyResult={.cancel};model.load()
            try await wait {!model.busy && model.fileRecovery && RebaseWindowModel.activePreparationReads==0}
            defer {owner.close()}
            if kind=="squash" {
                try require(model.canCheckConflictFiles && !model.supportsConflictSelection && model.primaryActionTitle=="Continue","Squash checkbox/continuation semantics conflated")
                let index=try Data(contentsOf:location.appendingPathComponent(".git/index"))
                for row in model.conflictRows {model.setConflictChecked(row.path,checked:false)}
                try require(model.checkedConflicts.isEmpty && Data(contentsOf:location.appendingPathComponent(".git/index"))==index,"Squash checks mutated staged index")
                model.refreshState();try await wait {!model.busy}
                try require(model.checkedConflicts.isEmpty,"Squash refresh discarded checkbox choices")
                model.execute("continue");try await wait {!model.busy && !model.replaying}
                try require(model.error==nil && model.state?.squashMessage != nil,"Unchecked Squash failed staged-index continuation: "+(model.error ?? ""))
            }
            trace("GIT ENTER")
            let head=try await repo.run(["rev-parse","HEAD"]).stdout,index=try Data(contentsOf:location.appendingPathComponent(".git/index"))
            if kind=="pick" || kind=="squash" {
                model.amendMessage="; comment only\n";model.execute("continue");try await wait {!model.busy && !model.replaying}
                try require(model.error != nil && model.tab==1 && model.amendMessage=="; comment only\n" && Data(contentsOf:location.appendingPathComponent(".git/index"))==index,"Empty prepared message mutated state or lost editable draft")
                trace("GIT ENTER")
                let currentHead=try await repo.run(["rev-parse","HEAD"]).stdout;try require(currentHead==head,"Empty prepared message advanced HEAD")
                model.error=nil;try await wait {owner.window?.attachedSheet==nil}
            }
            let draft="Captured "+kind+" 雪\n\n; stripped\nbody\n",prepare=model.prepareReplayMessage
            var reply:CheckedContinuation<Void,Never>?,captured:(String,Bool,Bool)?
            model.prepareReplayMessage={raw,strip,sanitize,token in
                captured=(raw,strip,sanitize);await withCheckedContinuation {reply=$0}
                return try await prepare(raw,strip,sanitize,token)
            }
            model.amendMessage=draft;model.execute("continue");try await wait {reply != nil}
            if kind=="cancel" {model.cancelReplay()} else if kind=="retire" {owner.close()}
            else {model.amendMessage="Replacement must not commit";prefs.set(false,forKey:"StripCommentedLines");prefs.set(true,forKey:"SanitizeCommitMsg")}
            trace("ACTION reply?.resume")
            reply?.resume();try await wait {!model.replaying && !model.busy && RebaseWindowModel.activePreparationReads==0}
            try require(captured?.0==draft && captured?.1==true && captured?.2==false,"Message preparation lost captured draft/preferences")
            if kind=="cancel" || kind=="retire" {
                trace("GIT ENTER")
                let after=try await repo.run(["rev-parse","HEAD"]).stdout
                try require(after==head && Data(contentsOf:location.appendingPathComponent(".git/index"))==index && !model.finished,"Cancelled/retired message preparation advanced replay")
                trace("GIT ENTER")
                _ = try await repo.abortRebase()
            } else {
                try require(model.finished && model.error==nil,"Prepared message continuation failed: "+(model.error ?? ""))
                trace("GIT ENTER")
                let commit=try await repo.rebaseCommit("HEAD")
                try require(commit.message=="Captured "+kind+" 雪\n\nbody\n","Commit used a replacement draft/preferences or retained stripped comments")
                if kind=="squash" {
                    trace("GIT ENTER")
                    let files=try await repo.files(in:commit)
                    try require(commit.author=="First Message" && commit.date==source.date && Set(files.map(\.path))==Set([group,path]),"Squash lost staged files, first author or Latest date")
                }
            }
            trace("ACTION owner.close")
            owner.close()
        }
        print("Replay message family: active Squash checks retain staged-index semantics; custom comment stripping, empty-message refusal/editable draft, captured preferences/draft, actual Pick/Squash messages and author/date, cancelled/retired late preparation passed; owned windows closed.")
    }
    @MainActor static func verifyAddIgnoreDelete(owner:RebaseWindowController,repo:GitRepository,root:URL,path:String,conflict:String) async throws {
        traceOwner=owner;trace("ENTER Add Ignore Delete");defer {trace("EXIT Add Ignore Delete")}
        let model=owner.model,file=root.appendingPathComponent(path),index=root.appendingPathComponent(".git/index")
        func lifecycle(_ phase:String,child:NSWindow?=nil)->String {
            "phase=\(phase),busy=\(model.busy),pending=\(model.pendingBatchWorkers),replayQuestion=\(model.hasReplayQuestion),parentSheet=\(String(describing:owner.window?.attachedSheet)),childParent=\(String(describing:child?.sheetParent)),childSheet=\(String(describing:child?.attachedSheet)),ignoreOwned=\(owner.conflictIgnoreWindow != nil),addOwned=\(owner.conflictAddWindow != nil),error=\(String(reflecting:model.error))"
        }
        func idle(_ phase:String,child:NSWindow?=nil) async throws {
            do {try await wait {
                !model.busy && model.pendingBatchWorkers==0 && !model.hasReplayQuestion &&
                owner.conflictAddWindow==nil && owner.conflictIgnoreWindow==nil &&
                owner.window?.attachedSheet==nil && child?.sheetParent==nil && child?.attachedSheet==nil
            }} catch {throw Failure(description:"Replay mutation lifetime did not drain: \(lifecycle(phase,child:child)); \(error)")}
        }
        trace("GIT ENTER")
        let head=try await repo.run(["rev-parse","HEAD"]).stdout,stages=try await repo.run(["ls-files","--unmerged","-z"]).stdout
        // Deleted-from-index paths with an unversioned copy remain visible in
        // the source's versioned replay filter and can be re-added.
        try Data("re-add bytes\n".utf8).write(to:file)
        trace("GIT ENTER")
        _ = try await repo.run(["rm","--cached","-f","--",path]);model.refreshState();try await wait {!model.busy}
        let addMenu=model.conflictFileMenu([path]);try require(model.canAddConflictFiles(addMenu),"Deleted/unversioned-copy Add gate missing")
        var add:AddProgressWindowModel?;owner.configureConflictAdd={add=$0}
        trace("ACTION model.addConflictFiles")
        model.addConflictFiles(addMenu,mode:.executable)
        try await wait {add != nil && add?.busy==false}
        guard let add else {throw Failure(description:"Owned Add progress missing")}
        try require(add.success && !add.allowsCommit && owner.window?.attachedSheet===owner.conflictAddWindow?.window,"Replay Add missing progress sheet or exposes Commit")
        trace("GIT ENTER")
        let added=try await repo.run(["ls-files","--stage","--",path]).text
        try require(added.hasPrefix("100755 ") && Data(contentsOf:file)==Data("re-add bytes\n".utf8),"Executable Add changed bytes or lost index mode")
        let addSheet=owner.conflictAddWindow?.window
        add.close();try await idle("Add acknowledgement",child:addSheet)
        try require(RebaseWindowModel.activePreparationReads==0,"Add acknowledgement retained preparation read")
        // A missing versioned row offers Ignore; the real options sheet writes
        // the private exclude destination without touching replay history.
        try FileManager.default.removeItem(at:file);model.refreshState();try await wait {!model.busy}
        let missing=model.conflictFileMenu([path]);try require(model.canIgnoreConflictFiles(missing) && model.canConflictFileCommand(.delete,menu:missing),"Missing-row Ignore/Delete gates wrong")
        var ignore:IgnoreWindowModel?;owner.configureConflictIgnore={ignore=$0}
        trace("ACTION model.ignoreConflictFiles")
        model.ignoreConflictFiles(missing,action:.ignore,paths:[path]);try await wait {ignore != nil}
        guard let ignore,let ignoredOwner=owner.conflictIgnoreWindow,ignoredOwner.model === ignore,let ignoredSheet=ignoredOwner.window else {throw Failure(description:"Owned Ignore dialog missing")}
        let exclude=root.appendingPathComponent(".git/info/exclude"),before=try Data(contentsOf:exclude)
        ignore.options.destination = .exclude
        // Changing selected status while the sheet is open must refuse Apply.
        try Data("changed while asking\n".utf8).write(to:file)
        trace("ACTION ignore.apply")
        ignore.apply();try await wait {!ignore.busy && IgnoreWindowModel.activeOperations==0}
        try require(ignore.error != nil && Data(contentsOf:exclude)==before,"Stale Ignore sheet wrote rules")
        ignore.error=nil
        do {try await wait {ignoredSheet.attachedSheet==nil}}
        catch {throw Failure(description:"Stale Ignore error sheet did not detach: \(lifecycle("stale Ignore error dismissal",child:ignoredSheet)); \(error)")}
        trace("ACTION ignore.close")
        ignore.close();try await idle("stale Ignore close",child:ignoredSheet)
        try FileManager.default.removeItem(at:file);model.refreshState();try await idle("fresh missing-file snapshot")
        var actualIgnore:IgnoreWindowModel?;owner.configureConflictIgnore={actualIgnore=$0}
        let actualMenu=model.conflictFileMenu([path])
        try require(model.canIgnoreConflictFiles(actualMenu),"Fresh missing-file Ignore was not admitted: \(lifecycle("before actual Ignore"))")
        trace("ACTION model.ignoreConflictFiles")
        model.ignoreConflictFiles(actualMenu,action:.ignore,paths:[path])
        do {try await wait {actualIgnore != nil}}
        catch {throw Failure(description:"Fresh actual Ignore was not presented: \(lifecycle("actual Ignore presentation")); \(error)")}
        guard let actualIgnore,let actualOwner=owner.conflictIgnoreWindow,actualOwner.model === actualIgnore,let actualSheet=actualOwner.window else {throw Failure(description:"Actual Ignore owner identity missing")}
        try require(actualSheet.sheetParent === owner.window && owner.window?.attachedSheet === actualSheet,"Actual Ignore paired sheet ownership missing")
        trace("ACTION actualIgnore.options.destination = .exclude;actualIgnore.apply")
        actualIgnore.options.destination = .exclude;actualIgnore.apply()
        try await wait {!actualIgnore.busy && IgnoreWindowModel.activeOperations==0}
        try require(actualIgnore.error==nil,"Replay Ignore failed: "+(actualIgnore.error ?? ""))
        try await idle("actual Ignore success",child:actualSheet)
        trace("GIT ENTER")
        let ignored=try await repo.run(["check-ignore","--no-index","-q","--",path],literalPathspecs:false,successfulExitCodes:0...1)
        try require(ignored.exitCode==0 && Data(contentsOf:exclude) != before,"Replay Ignore did not write an effective literal rule")
        // Native Delete defaults to No, and refusal preserves exact index.
        let beforeDelete=try Data(contentsOf:index)
        trace("ACTION model.deleteConflictFiles")
        model.deleteConflictFiles(model.conflictFileMenu([path]),permanently:false)
        try await wait {model.hasReplayQuestion && owner.window?.attachedSheet != nil}
        let question=owner.window!.attachedSheet!;try require(question.defaultButtonCell?.title=="No","Delete must default to No")
        trace("ACTION owner.window!.endSheet")
        owner.window!.endSheet(question,returnCode:.alertFirstButtonReturn);question.orderOut(nil)
        try await idle("Delete No",child:question);try require(try Data(contentsOf:index)==beforeDelete,"Declined Delete changed index")
        // Yes after external status change is refused before the backend.
        var answer:CheckedContinuation<Bool,Never>?
        model.confirmConflictDeletion={_,_ in await withCheckedContinuation {answer=$0}}
        trace("ACTION model.deleteConflictFiles")
        model.deleteConflictFiles(model.conflictFileMenu([path]),permanently:true);try await wait {answer != nil}
        try Data("must survive stale Yes\n".utf8).write(to:file);answer?.resume(returning:true)
        try await wait {!model.busy};try require(model.error != nil && Data(contentsOf:file)==Data("must survive stale Yes\n".utf8) && Data(contentsOf:index)==beforeDelete,"Stale Delete Yes mutated files/index")
        model.error=nil;try await wait {owner.window?.attachedSheet==nil}
        try FileManager.default.removeItem(at:file);model.refreshState();try await wait {!model.busy}
        model.confirmConflictDeletion={_,_ in true};model.deleteConflictFiles(model.conflictFileMenu([path]),permanently:true)
        try await wait {!model.busy && RebaseWindowModel.activePreparationReads==0}
        try require(model.conflictDeletionResult?.removedIndexPaths==[path],"Missing-file Delete did not remove exact index entry")
        // A deleted path's local copy can use normal Trash and must remain
        // recoverable. Only this test-owned Trash item is cleaned afterwards.
        try Data("recoverable replay copy\n".utf8).write(to:file);model.refreshState();try await wait {!model.busy}
        let trashMenu=model.conflictFileMenu([path]);try require(model.canAddConflictFiles(trashMenu) && model.canConflictFileCommand(.delete,menu:trashMenu),"Deleted local copy lost Add/Delete")
        trace("ACTION model.deleteConflictFiles")
        model.deleteConflictFiles(trashMenu,permanently:false);try await wait {!model.busy}
        let trash=model.conflictDeletionResult?.trashedFiles ?? [];defer {for copy in trash {try? FileManager.default.removeItem(at:copy)}}
        let recovered=try trash.count==1 && Data(contentsOf:trash[0])==Data("recoverable replay copy\n".utf8) && !FileManager.default.fileExists(atPath:file.path)
        if !recovered {
            func rowState(_ rows:[StatusEntry])->[String] {rows.filter{GitReferenceName.equal($0.path,path)}.map{row in
                "XY=\(String([row.index,row.worktree])),copy=\(row.hasUnversionedCopy),copyState=\(String(describing:row.unversionedCopyState)),actions=\(String(describing:row.sourceActions?.rawValue)),origin=\(String(reflecting:row.reportingOriginalPath))"
            }}
            trace("GIT ENTER")
            let current=try await repo.status(refreshIndex:false)
            throw Failure(description:"Replay Delete lost recoverable Trash bytes: error=\(String(reflecting:model.error)),resultRemoved=\(String(reflecting:model.conflictDeletionResult?.removedPaths)),resultIndex=\(String(reflecting:model.conflictDeletionResult?.removedIndexPaths)),trash=\(String(reflecting:trash.map(\.path))),fileExists=\(FileManager.default.fileExists(atPath:file.path)),captured=\(rowState(trashMenu.rows)),current=\(rowState(current)),busy=\(model.busy),pending=\(model.pendingBatchWorkers)")
        }
        trace("GIT ENTER")
        let finalHead=try await repo.run(["rev-parse","HEAD"]).stdout,finalStages=try await repo.run(["ls-files","--unmerged","-z"]).stdout
        try require(finalHead==head && finalStages==stages && model.active && model.conflicts.contains {$0.path==conflict},"File mutation actions advanced replay or changed unrelated stages")
        // Closing an owned Add during suspended validation retires the child;
        // a late validation reply cannot stage files or publish completion.
        try Data("late Add bytes\n".utf8).write(to:file);model.refreshState();try await wait {!model.busy}
        var validation:CheckedContinuation<Void,Never>?,lateAdd:AddProgressWindowModel?
        owner.configureConflictAdd={child in
            lateAdd=child;let validate=child.validateMutation
            child.validateMutation={token,initial in await withCheckedContinuation {validation=$0};try await validate(token,initial)}
        }
        trace("ACTION model.addConflictFiles")
        model.addConflictFiles(model.conflictFileMenu([path]),mode:.normal);try await wait {validation != nil}
        let lateIndex=try Data(contentsOf:index);owner.close();validation?.resume()
        try await wait {RebaseWindowModel.activePreparationReads==0}
        try require(lateAdd?.success==false && Data(contentsOf:index)==lateIndex,"Retired Add staged files after late validation")
    }
    @MainActor static func verifyMutations(root:URL,git:URL,prefs:UserDefaults) async throws {
        traceOwner=nil;trace("ENTER mutations");defer {trace("EXIT mutations")}
        let root=root.appendingPathComponent("mutations");try FileManager.default.createDirectory(at:root,withIntermediateDirectories:true)
        let repo=GitRepository(root:root,executable:git),path="normal 雪.txt",conflict="conflict.txt"
        trace("GIT ENTER")
        _ = try await repo.run(["init","-b","main"])
        for (key,value) in [("user.name","Replay mutation QA"),("user.email","qa@example.invalid"),("commit.gpgsign","false"),("core.hooksPath","/dev/null")] {_ = try await repo.run(["config",key,value])}
        for name in [path,conflict] {try Data("base\n".utf8).write(to:root.appendingPathComponent(name))};try await repo.stage([path,conflict]);_ = try await repo.commit(message:"base")
        trace("GIT ENTER")
        let base=try await repo.rebaseCommit("HEAD");_ = try await repo.run(["switch","-c","upstream"])
        try Data("upstream\n".utf8).write(to:root.appendingPathComponent(conflict));try await repo.stage([conflict]);_ = try await repo.commit(message:"upstream")
        trace("GIT ENTER")
        _ = try await repo.run(["switch","-c","topic",base.hash])
        for name in [path,conflict] {try Data("topic\n".utf8).write(to:root.appendingPathComponent(name))};try await repo.stage([path,conflict]);_ = try await repo.commit(message:"topic")
        var options=RebaseOptions();options.branch="topic";options.upstream="upstream"
        let editor=URL(fileURLWithPath:FileManager.default.currentDirectoryPath).appendingPathComponent("build/Build/Products/Debug/TurtleGitMac.app/Contents/MacOS/TurtleGitMac")
        trace("GIT ENTER")
        _ = try await repo.startRebase(try await repo.rebasePlan(options),editorExecutable:editor)
        let owner=RebaseWindowController(repository:repo,access:nil,preferences:prefs),model=owner.model
        traceOwner=owner;trace("Owner constructed")
        defer {owner.close()};model.load();try await wait {!model.busy && model.fileRecovery}
        if ProcessInfo.processInfo.environment["TURTLEGIT_REPLAY_MUTATION_ONLY"] == "1" {
            try await verifyAddIgnoreDelete(owner:owner,repo:repo,root:root,path:path,conflict:conflict)
            trace("GIT ENTER")
            _ = try await repo.abortRebase();return
        }
        trace("GIT ENTER")
        let head=try await repo.run(["rev-parse","HEAD"]).stdout,stages=try await repo.run(["ls-files","--unmerged","-z"]).stdout
        let index=try Data(contentsOf:root.appendingPathComponent(".git/index")),working=try Data(contentsOf:root.appendingPathComponent(path))
        model.focusedConflictPath=path
        let selected=model.conflictFileMenu([path]),bad=model.conflictFileMenu([conflict])
        try require(model.canSetConflictFlags(.assumeUnchanged,menu:selected) && !model.canSetConflictFlags(.clear,menu:selected) && !model.canSetConflictFlags(.skipWorktree,menu:bad),"Index flag source gates wrong")
        trace("ACTION model.setConflictFlags")
        model.setConflictFlags(.assumeUnchanged,menu:selected)
        try await wait {owner.window?.attachedSheet != nil && model.hasReplayQuestion}
        let question=owner.window!.attachedSheet!
        try require(question.defaultButtonCell?.title=="No","Index flags must default to No")
        trace("ACTION owner.window!.endSheet")
        owner.window!.endSheet(question,returnCode:.alertSecondButtonReturn);question.orderOut(nil)
        try await wait {!model.busy && RebaseWindowModel.activePreparationReads==0}
        try require(try Data(contentsOf:root.appendingPathComponent(".git/index"))==index,"No changed index flags")
        model.confirmConflictMutation={_,_ in true}
        trace("ACTION model.setConflictFlags")
        model.setConflictFlags(.assumeUnchanged,menu:model.conflictFileMenu([path,conflict]));try await wait {!model.busy && RebaseWindowModel.activePreparationReads==0}
        try require(model.error != nil,"Mixed stage-zero/unmerged selection lost its partial failure")
        model.error=nil;try await wait {owner.window?.attachedSheet == nil}
        try require(model.conflictIndexFlags[path]?.assumeUnchanged==true && model.conflictColumnText(model.conflictRows.first {$0.path==path}!, .status)=="Assume unchanged","Index flag result/status not refreshed")
        let stale=model.conflictFileMenu([path])
        trace("ACTION model.setConflictFlags")
        model.setConflictFlags(.skipWorktree,menu:stale);try await wait {!model.busy && RebaseWindowModel.activePreparationReads==0}
        try require(model.conflictIndexFlags[path]?.skipWorktree==true && model.conflictIndexFlags[path]?.assumeUnchanged==true,"Skip overwrote other index flag")
        let beforeStale=try Data(contentsOf:root.appendingPathComponent(".git/index"));model.setConflictFlags(.clear,menu:stale)
        try require(!model.busy && Data(contentsOf:root.appendingPathComponent(".git/index"))==beforeStale,"Stale flag popup mutated index")
        trace("ACTION model.setConflictFlags")
        model.setConflictFlags(.clear,menu:model.conflictFileMenu([path]));try await wait {!model.busy && RebaseWindowModel.activePreparationReads==0}
        try require(model.conflictIndexFlags[path]==nil && Data(contentsOf:root.appendingPathComponent(path))==working,"Clear flags changed working bytes")
        var progress:RevertProgressWindowModel?
        owner.configureConflictRevert={progress=$0};model.confirmConflictMutation={_,_ in false}
        let revertIndex=try Data(contentsOf:root.appendingPathComponent(".git/index"))
        trace("ACTION model.revertConflictFiles")
        model.revertConflictFiles(model.conflictFileMenu([path]));try await wait {!model.busy && RebaseWindowModel.activePreparationReads==0}
        try require(progress==nil && Data(contentsOf:root.appendingPathComponent(".git/index"))==revertIndex,"Declined Revert opened operation or changed index")
        model.confirmConflictMutation={_,_ in true};model.revertConflictFiles(model.conflictFileMenu([path]))
        try await wait {progress != nil && progress?.busy==false && RevertProgressWindowModel.activeOperations==0}
        guard let progress else {throw Failure(description:"Owned Revert progress missing")}
        defer {for copy in progress.trashedFiles {try? FileManager.default.removeItem(at:copy)}}
        try require(!progress.failed && !progress.cancelled,"Owned Revert failed: "+progress.information)
        try await wait {!model.busy && RebaseWindowModel.activePreparationReads==0}
        try require(progress.retired && !progress.failed && !progress.cancelled && owner.conflictRevertWindow==nil,"Owned Revert did not finish/close")
        try require(try Data(contentsOf:root.appendingPathComponent(path))==Data("base\n".utf8) && !model.conflictRows.contains {$0.path==path},"Revert did not restore HEAD or refresh list")
        trace("GIT ENTER")
        let afterHead=try await repo.run(["rev-parse","HEAD"]).stdout,afterStages=try await repo.run(["ls-files","--unmerged","-z"]).stdout
        try require(afterHead==head && afterStages==stages && model.active,"Revert advanced replay or changed unrelated conflict")
        try require(progress.trashedFiles.count==1 && Data(contentsOf:progress.trashedFiles[0])==working,"Revert lost recoverable working bytes")
        // A private nondefault policy is accepted before the question. Changing
        // that same preference store in the reply must not alter the child or
        // its custom Core executor, and must not fabricate a recovery copy.
        let directDraft=Data("direct replacement draft\n".utf8)
        try directDraft.write(to:root.appendingPathComponent(path))
        model.refreshState();try await wait {!model.busy && model.fileRecovery && model.conflictRows.contains{$0.path==path}}
        prefs.set(false,forKey:"RevertWithRecycleBin");prefs.set(false,forKey:"RevertRenamedFilesWithRecycleBin")
        var directProgress:RevertProgressWindowModel?,truthfulQuestion=false
        owner.configureConflictRevert={directProgress=$0}
        model.confirmConflictMutation={message,flags in
            truthfulQuestion = !flags && message.contains("will not be saved to Trash") && model.pendingConflictRevertPolicy == WorkingFileRevertPolicy(recycle:false,recycleRenamedFiles:false)
            prefs.set(true,forKey:"RevertWithRecycleBin");prefs.set(true,forKey:"RevertRenamedFilesWithRecycleBin")
            return true
        }
        trace("ACTION model.revertConflictFiles")
        model.revertConflictFiles(model.conflictFileMenu([path]))
        try await wait {directProgress != nil && directProgress?.busy==false && RevertProgressWindowModel.activeOperations==0 && !model.busy && RebaseWindowModel.activePreparationReads==0}
        guard let directProgress else {throw Failure(description:"Direct-disposition Revert child missing")}
        defer {for copy in directProgress.trashedFiles {try? FileManager.default.removeItem(at:copy)}}
        try require(truthfulQuestion && directProgress.policy == WorkingFileRevertPolicy(recycle:false,recycleRenamedFiles:false),"Rebase confirmation/child lost approved private policy")
        try require(!directProgress.failed && !directProgress.cancelled && directProgress.retired && owner.conflictRevertWindow==nil && directProgress.trashedFiles.isEmpty,"Direct-disposition Revert failed or invented Trash recovery")
        try require(try Data(contentsOf:root.appendingPathComponent(path))==Data("base\n".utf8) && !model.conflictRows.contains{$0.path==path},"Direct-disposition Revert did not restore and refresh the selected file")
        trace("GIT ENTER")
        let directHead=try await repo.run(["rev-parse","HEAD"]).stdout,directStages=try await repo.run(["ls-files","--unmerged","-z"]).stdout
        try require(directHead==head && directStages==stages && model.active && model.pendingConflictRevertPolicy==nil,"Direct-disposition Revert changed replay HEAD/stages or retained policy")
        try await verifyAddIgnoreDelete(owner:owner,repo:repo,root:root,path:path,conflict:conflict)
        trace("ACTION owner.close")
        owner.close()
        // Restore only this private path for the separate late flag scenario.
        trace("GIT ENTER")
        _ = try await repo.run(["restore","--source=HEAD","--staged","--",path])
        // A captured Yes after retirement cannot resume a pending flag command.
        try Data("later\n".utf8).write(to:root.appendingPathComponent(path))
        let late=RebaseWindowController(repository:repo,access:nil,preferences:prefs);defer {late.close()}
        traceOwner=late;trace("Owner constructed: late flag confirmation")
        late.model.load();try await wait {!late.model.busy && late.model.fileRecovery}
        var reply:CheckedContinuation<Bool,Never>?
        late.model.confirmConflictMutation={_,_ in await withCheckedContinuation {reply=$0}}
        let lateIndex=try Data(contentsOf:root.appendingPathComponent(".git/index"))
        late.model.setConflictFlags(.assumeUnchanged,menu:late.model.conflictFileMenu([path]));try await wait {reply != nil}
        trace("ACTION late.close")
        late.close();reply?.resume(returning:true);try await wait {RebaseWindowModel.activePreparationReads==0}
        try require(try Data(contentsOf:root.appendingPathComponent(".git/index"))==lateIndex,"Retired confirmation changed index")
        trace("GIT ENTER")
        _ = try await repo.abortRebase()
        func mutationsDrained()->Bool {
            let controllers: [RebaseWindowController] = [owner,late]
            for child in controllers {
                guard child.model.retired else {return false}
                guard child.model.pendingBatchWorkers==0 else {return false}
                guard child.window?.attachedSheet==nil else {return false}
                guard child.window?.sheetParent==nil else {return false}
                guard child.window?.isVisible != true else {return false}
                guard child.conflictAddWindow==nil else {return false}
                guard child.conflictIgnoreWindow==nil else {return false}
                guard child.conflictRevertWindow==nil else {return false}
            }
            guard RebaseWindowModel.activePreparationReads==0 else {return false}
            guard RebaseWindowModel.activeReplayOperations==0 else {return false}
            guard AddProgressWindowModel.activeOperations==0 else {return false}
            guard RevertProgressWindowModel.activeOperations==0 else {return false}
            guard IgnoreWindowModel.activeOperations==0 else {return false}
            return true
        }
        trace("ENTER mutation boundary drain")
        try await wait {mutationsDrained()}
        try require(mutationsDrained(),"Replay mutation cohort retained owned windows/sheets/workers")
        trace("READY mutation boundary drain")
    }
    @MainActor static func verify() async throws {
        traceOwner=nil;trace("ENTER main verification");defer {trace("EXIT main verification")}
        let root=URL(fileURLWithPath:CommandLine.arguments[1],isDirectory:true).standardizedFileURL,git=URL(fileURLWithPath:CommandLine.arguments[2]),repo=GitRepository(root:root,executable:git)
        let cohort=ProcessInfo.processInfo.environment["TURTLEGIT_REPLAY_MENU_COHORT"] ?? ""
        try require(["","review","mutations"].contains(cohort),"Unknown replay menu cohort")
        if cohort=="mutations" {
            try require(ProcessInfo.processInfo.environment["TURTLEGIT_REPLAY_MUTATION_ONLY"] != "1","Full mutation cohort must not use partial Add/Ignore/Delete seam")
            let suite="TurtleGit.ReplayFullMutations."+UUID().uuidString,prefs=UserDefaults(suiteName:suite)!
            prefs.set(false,forKey:"EnableLogCache");prefs.set(false,forKey:"EnableGravatar");defer {prefs.removePersistentDomain(forName:suite)}
            try await verifyMutations(root:root,git:git,prefs:prefs)
            print("Replay full mutation cohort passed: flags, Revert policies, Add/Ignore/Delete and retired confirmations; owned work drained.")
            return
        }
        if ProcessInfo.processInfo.environment["TURTLEGIT_REPLAY_MESSAGE_ONLY"] == "1" {
            try await verifyReplayMessages(root:root,git:git);return
        }
        if ProcessInfo.processInfo.environment["TURTLEGIT_REPLAY_MUTATION_ONLY"] == "1" {
            let suite="TurtleGit.ReplayMutationOnly."+UUID().uuidString,prefs=UserDefaults(suiteName:suite)!
            prefs.set(false,forKey:"EnableLogCache");prefs.set(false,forKey:"EnableGravatar");defer {prefs.removePersistentDomain(forName:suite)}
            try await verifyMutations(root:root,git:git,prefs:prefs);return
        }
        trace("GIT ENTER")
        _ = try await repo.run(["init","-b","main"])
        for (key,value) in [("user.name","Replay file QA"),("user.email","qa@example.invalid"),("commit.gpgsign","false"),("core.hooksPath","/dev/null")] { _ = try await repo.run(["config",key,value]) }
        let path="-conflict 雪\n[*].txt",file=root.appendingPathComponent(path),clean="added.txt"
        try Data("base\n".utf8).write(to:file);try await repo.stage([path]);_ = try await repo.commit(message:"base")
        trace("GIT ENTER")
        let base=try await repo.rebaseCommit("HEAD");_ = try await repo.run(["switch","-c","upstream"]);try Data("upstream\n".utf8).write(to:file);try await repo.stage([path]);_ = try await repo.commit(message:"upstream")
        trace("GIT ENTER")
        _ = try await repo.run(["switch","-c","topic",base.hash]);try Data("topic\n".utf8).write(to:file);try Data("clean applied\n".utf8).write(to:root.appendingPathComponent(clean));try await repo.stage([path,clean]);_ = try await repo.commit(message:"topic")
        var options=RebaseOptions();options.branch="topic";options.upstream="upstream"
        let editor=URL(fileURLWithPath:FileManager.default.currentDirectoryPath).appendingPathComponent("build/Build/Products/Debug/TurtleGitMac.app/Contents/MacOS/TurtleGitMac")
        trace("GIT ENTER")
        _ = try await repo.startRebase(try await repo.rebasePlan(options),editorExecutable:editor)
        let suite="TurtleGit.ReplayFileMenus."+UUID().uuidString,prefs=UserDefaults(suiteName:suite)!
        prefs.set(false,forKey:"EnableLogCache");prefs.set(false,forKey:"EnableGravatar");defer { prefs.removePersistentDomain(forName:suite) }
        let owner=RebaseWindowController(repository:repo,access:nil,preferences:prefs),model=owner.model
        traceOwner=owner;trace("Owner constructed")
        owner.window?.alphaValue=0;owner.window?.setFrameOrigin(NSPoint(x:-24000,y:-24000));owner.showWindow(nil)
        defer { owner.close() }
        let pasteboard=NSPasteboard.withUniqueName();model.conflictPasteboard=pasteboard
        defer { pasteboard.releaseGlobally() }
        owner.configureConflictBaseViewer={ $0.openExternalComparison={ _,_,_,_ in false } }
        model.load();try await wait { !model.busy && model.fileRecovery && model.conflictRows.count == 2 }
        trace("GIT ENTER")
        let head=try await repo.run(["rev-parse","HEAD"]).stdout,index=try Data(contentsOf:root.appendingPathComponent(".git/index")),working=try Data(contentsOf:file)
        let menu=model.conflictFileMenu(Set([path])),all=model.conflictFileMenu(Set([path,clean]))
        try require(model.canConflictFileCommand(.open,menu:menu) && !model.canConflictFileCommand(.open,menu:all) && model.canConflictFileCommand(.compareTwo,menu:all),"Source selection gates incorrect")
        model.copyConflictFiles(menu,copy:.relativePaths);try require(pasteboard.string(forType:.string) == path+"\n","Literal path copy changed newline/Unicode")
        model.copyConflictFiles(all,copy:.all);let copied=pasteboard.string(forType:.string) ?? ""
        try require(copied.hasPrefix("Path\tExtension\tStatus\tLines added\tLines removed\n") && copied.contains("Conflicted") && copied.contains(".txt"),"Five displayed-column copy missing")
        model.copyConflictFiles(menu,copy:.column(.status));try require(pasteboard.string(forType:.string) == "Conflicted\n","Per-column status copy differs from table")
        var logged="",blame:(String,String)?,pair:[String]=[],opened:[URL]=[],reveal:[URL]=[],edited:[URL]=[]
        model.onConflictFileLog={logged=$0};model.onConflictFileBlame={blame=($0,$1)};model.onConflictWorkingPair={pair=$0}
        model.openConflictWorkingFile={url,_ in opened.append(url)};model.openConflictAlternativeEditor={edited.append($0)};model.revealConflictFiles={reveal=$0}
        trace("ACTION model.conflictFileCommand")
        model.conflictFileCommand(.log,menu:menu);try await wait { !model.busy };try require(logged == path,"File Log lost captured path")
        trace("ACTION model.conflictFileCommand")
        model.conflictFileCommand(.blame,menu:menu);try await wait { !model.busy };try require(blame?.0 == path && blame?.1 == String(decoding:head,as:UTF8.self).trimmingCharacters(in:.newlines),"Blame lost captured HEAD/path")
        trace("ACTION model.conflictFileCommand")
        model.conflictFileCommand(.compareTwo,menu:all);try await wait { !model.busy };try require(pair == all.paths,"Pair comparison changed selected order")
        // conflictLocation is rooted in the accepted repository URL; compare
        // literal leaf bytes beneath that same standardized ancestor.
        let acceptedFile=repo.root.appendingPathComponent(path).standardizedFileURL
        try require(model.canConflictFileCommand(.editor,menu:menu),"Alternative editor refused current captured menu before dispatch")
        trace("ACTION model.conflictFileCommand")
        model.conflictFileCommand(.editor,menu:menu);try await wait { !model.busy }
        try require(edited.map{Data($0.path.utf8)}==[Data(acceptedFile.path.utf8)] && model.error==nil,"Alternative editor lost path: actual=\(String(reflecting:edited.map(\.path))),expected=\(String(reflecting:acceptedFile.path)),error=\(String(reflecting:model.error)),pending=\(model.pendingBatchWorkers)")
        try require(!model.canConflictFileCommand(.blame,menu:model.conflictFileMenu(Set([clean]))) && !model.canConflictFileCommand(.reveal,menu:all),"Added Blame/multiple Explore gates differ from source")
        trace("ACTION model.conflictFileCommand")
        model.conflictFileCommand(.reveal,menu:menu);try await wait { !model.busy };try require(reveal.map{Data($0.path.utf8)} == [Data(acceptedFile.path.utf8)],"Reveal did not preserve selected file")
        // Open With retains menu selection even when highlight changes while its
        // picker awaits a reply, then revalidates the stopped replay.
        var release:(()->Void)?
        model.chooseConflictApplication={ await withCheckedContinuation { continuation in release={continuation.resume(returning:root.appendingPathComponent("Fake.app"))} } }
        trace("ACTION model.conflictFileCommand")
        model.conflictFileCommand(.openWith,menu:menu);try await wait { release != nil }
        model.selectedConflicts=GitPathSet([clean]);release?();try await wait { !model.busy }
        try require(opened.map{Data($0.path.utf8)} == [Data(acceptedFile.path.utf8)],"Open With redirected to later highlight")
        let exported=root.appendingPathComponent("export");try FileManager.default.createDirectory(at:exported,withIntermediateDirectories:true)
        model.chooseConflictExport={exported};model.conflictFileCommand(.export,menu:all);try await wait { !model.busy }
        try require(try Data(contentsOf:exported.appendingPathComponent(path)) == working && Data(contentsOf:exported.appendingPathComponent(clean)) == Data("clean applied\n".utf8),"Export did not preserve selected working bytes")
        // New front-end snapshot invalidates a stale popup without changing its
        // selection, contents, index or HEAD.
        model.refreshState();try await wait { !model.busy };model.conflictFileCommand(.open,menu:menu)
        try require(opened.count == 1,"Old popup survived refresh generation")
        trace("ACTION model.compareConflicts")
        model.compareConflicts(Set([path]));try await wait { owner.conflictBaseViewer != nil }
        let viewer=owner.conflictBaseViewer!;viewer.model.load();try await wait { !viewer.model.busy && !viewer.model.filtering && (viewer.model.alignment != nil || viewer.model.error != nil) }
        try require(viewer.model.error == nil && viewer.model.document?.base.text == "base\n" && viewer.model.canEdit(base:false),"Replay base viewer does not use stage 1/editable current bytes")
        try require(model.busy && model.viewingConflictBase && !owner.windowShouldClose(owner.window!),"Replay remains actionable while base child owns review")
        trace("ACTION viewer.close")
        viewer.close();try await wait { !model.busy && !model.viewingConflictBase }
        owner.window?.contentView?.layoutSubtreeIfNeeded();model.tab=0
        try await wait { descendants(owner.window!.contentView!).contains { $0 is ConflictReportNativeTable } }
        let table=descendants(owner.window!.contentView!).compactMap { $0 as? ConflictReportNativeTable }.first!
        try await wait {table.numberOfRows == model.conflictTableRows.count && table.isEnabled}
        let row=model.conflictTableRows.firstIndex(where:{$0.entry.path == path})!
        table.commandKeyWindow={[weak window=owner.window] in window}
        table.selectRowIndexes(IndexSet(integer:row),byExtendingSelection:false);owner.window?.makeFirstResponder(table)
        let event=NSEvent.keyEvent(with:.keyDown,location:.zero,modifierFlags:.command,timestamp:0,windowNumber:owner.window!.windowNumber,context:nil,characters:"c",charactersIgnoringModifiers:"c",isARepeat:false,keyCode:8)!
        try require(table.performKeyEquivalent(with:event) && pasteboard.string(forType:.string) == path+"\n","Scoped native Command-C failed")
        let checked=model.checkedConflicts;let space=NSEvent.keyEvent(with:.keyDown,location:.zero,modifierFlags:[],timestamp:0,windowNumber:owner.window!.windowNumber,context:nil,characters:" ",charactersIgnoringModifiers:" ",isARepeat:false,keyCode:49)!
        table.keyDown(with:space)
        try require(model.checkedConflicts.contains(path) != checked.contains(path) && model.checkedConflicts.contains(clean) == checked.contains(clean),"Space changed highlight/unchecked other paths")
        // Inspect the actual native header/cells after the report migration;
        // removed SwiftUI probes no longer mirror column state.
        try await wait { table.tableColumns.count==6 && table.headerView?.menu != nil }
        let header=table.headerView!.menu!;header.delegate?.menuNeedsUpdate?(header)
        try await wait {table.isEnabled && model.conflictColumnsAvailable && header.items.first(where:{$0.title=="Lines added"})?.isEnabled == true}
        let addedColumn=header.items.first { $0.title=="Lines added" }!
        try require(addedColumn.isEnabled && !header.items.contains { $0.title=="File size" || $0.title=="Last modified" || $0.title=="Filename" || $0.title=="LFS Lock" },"Header does not honor source allowed-column mask; enabled=\(table.isEnabled), busy=\(model.busy), items=\(header.items.map { $0.title })")
        _ = NSApp.sendAction(addedColumn.action!,to:addedColumn.target,from:addedColumn)
        try await wait { !model.conflictFileColumns.visible.contains(.added) && table.tableColumns.first(where:{$0.identifier.rawValue==StatusListColumn.added.rawValue})?.isHidden==true }
        header.delegate?.menuNeedsUpdate?(header)
        let showAdded=header.items.first { $0.title=="Lines added" }!
        _ = NSApp.sendAction(showAdded.action!,to:showAdded.target,from:showAdded)
        try await wait { model.conflictFileColumns.visible.contains(.added) && table.tableColumns.first(where:{$0.identifier.rawValue==StatusListColumn.added.rawValue})?.isHidden==false }
        var layout=model.conflictFileColumns.order;layout.removeAll { $0 == .added };layout.insert(.added,at:0)
        try require(model.saveConflictColumnLayout(order:layout,widths:[.path:310,.added:143]),"Replay layout rejected")
        // Use distinct multi-digit counts to distinguish numeric sorting from
        // lexical sorting without assuming Git omits conflict-marker statistics.
        let liveStatistics=model.conflictStatistics
        for (name,count) in [(path,2),(clean,10)] {
            model.conflictStatistics[name]=CommitFile(path:name,oldPath:nil,action:"M",added:count,removed:0,hasStatistics:true,isSubmodule:false)
        }
        model.setConflictSort([RebaseConflictSort(column:.added,order:.reverse)])
        owner.window!.contentView!.layoutSubtreeIfNeeded()
        try await wait { table.tableColumns.first(where:{$0.headerCell.stringValue=="Lines added"})?.isHidden == false }
        let sorted=model.conflictTableRows.map(\.entry.path)
        try require(sorted.first==clean,"Lines added did not order numeric 10 ahead of 2")
        let selected=Set(sorted),captured=model.conflictFileMenu(selected)
        model.copyConflictFiles(captured,copy:.all)
        try require((pasteboard.string(forType:.string) ?? "").hasPrefix("Lines added\tPath\tExtension\tStatus\tLines removed\n"),"Clipboard ignored saved visible column order")
        model.copyConflictFiles(captured,copy:.column(.added))
        try require(pasteboard.string(forType:.string)==sorted.map { model.conflictStatistics[$0]?.added.map(String.init) ?? "–" }.joined(separator:"\n")+"\n","Clipboard ignored sorted metadata rows")
        model.conflictStatistics=liveStatistics
        traceOwner=nil;trace("ENTER model-only reopened layout")
        let reopened=RebaseWindowModel(repository:repo,access:nil,messageDefaults:prefs)
        try require(reopened.conflictFileColumns.widths[.path]==310 && reopened.conflictFileColumns.widths[.added]==143 && reopened.conflictFileColumns.order.first == .added && reopened.conflictSortOrder.first?.column == .added && reopened.conflictSortOrder.first?.order == .reverse,"Replay file layout/sort did not survive reopening")
        reopened.retire()
        traceOwner=owner;trace("EXIT model-only reopened layout")
        let beforeHide=model.conflictFileColumns
        model.setConflictColumn(.path,visible:false);model.setConflictColumn(.lfsOwner,visible:true)
        try require(model.conflictFileColumns==beforeHide,"Unavailable/path column visibility changed")
        var resetReply:CheckedContinuation<Bool,Never>?,accepted=0
        model.resetConflictColumns(choose:{await withCheckedContinuation {resetReply=$0}},onAccepted:{accepted += 1})
        try await wait { resetReply != nil }
        try require(model.busy && RebaseWindowModel.activePreparationReads>0 && TurtleGitApplicationDelegate().applicationShouldTerminate(NSApp) == .terminateCancel,"Reset lost owner/Quit guard")
        trace("ACTION resetReply?.resume")
        resetReply?.resume(returning:false);resetReply=nil;try await wait {!model.busy}
        try require(model.conflictFileColumns==beforeHide && accepted==0,"Declined Reset changed layout")
        model.resetConflictColumns(choose:{true},onAccepted:{accepted += 1});try await wait {!model.busy}
        try require(model.conflictFileColumns==StatusListColumnSettings() && accepted==1,"Accepted Reset did not restore source defaults")
        // A sorted native row routes Copy and Space to its stable path identity.
        model.setConflictSort([RebaseConflictSort(column:.path,order:.reverse)])
        owner.window!.contentView!.layoutSubtreeIfNeeded();try await wait {
            guard let column=table.tableColumns.firstIndex(where:{$0.identifier.rawValue==StatusListColumn.path.rawValue}),table.numberOfRows==model.conflictTableRows.count else{return false}
            return model.conflictTableRows.enumerated().allSatisfy{index,row in
                (table.view(atColumn:column,row:index,makeIfNecessary:true) as? NSTableCellView)?.textField?.toolTip==model.conflictColumnText(row.entry,.path)
            }
        }
        table.selectRowIndexes(IndexSet(integer:0),byExtendingSelection:false);owner.window!.makeFirstResponder(table)
        let sortedFirst=model.conflictTableRows[0].entry.path,checks=model.checkedConflicts
        try require(table.performKeyEquivalent(with:event) && pasteboard.string(forType:.string)==sortedFirst+"\n","Sorted Copy targeted old index")
        table.keyDown(with:space);try require(model.checkedConflicts.contains(sortedFirst) != checks.contains(sortedFirst),"Sorted Space targeted old index")
        try await verifyComparisons(owner:owner,repo:repo,root:root,path:path,clean:clean,prefs:prefs)
        trace("GIT ENTER")
        let after=try await repo.run(["rev-parse","HEAD"]).stdout;try require(after == head && Data(contentsOf:root.appendingPathComponent(".git/index")) == index && Data(contentsOf:file) == working,"Review/menu actions changed repository baseline")
        trace("ACTION owner.close")
        owner.close()
        // Forced-close settles an owned actual native export picker once; late OK
        // cannot create files. The lifetime persists until its task settles.
        let pending=RebaseWindowController(repository:repo,access:nil,preferences:prefs);defer { pending.close() }
        traceOwner=pending;trace("Owner constructed: pending export")
        pending.model.load();try await wait { !pending.model.busy && pending.model.fileRecovery }
        var answer:((NSApplication.ModalResponse)->Void)?;pending.presentConflictPanel={_,_,reply in answer=reply;return true}
        pending.model.conflictFileCommand(.export,menu:pending.model.conflictFileMenu(Set([clean])));try await wait { answer != nil }
        trace("ACTION pending.close")
        pending.close();answer?(.OK);answer?(.OK);try await wait { RebaseWindowModel.activePreparationReads == 0 }
        try require(pending.model.retired && pending.model.error == nil,"Late export picker revived retired owner")
        traceOwner=nil;trace("ENTER model-only retired Reset")
        let retired=RebaseWindowModel(repository:repo,access:nil,messageDefaults:prefs)
        retired.load();try await wait { !retired.busy && retired.fileRecovery }
        let savedColumns=retired.conflictFileColumns
        var lateReset:CheckedContinuation<Bool,Never>?
        retired.resetConflictColumns(choose:{await withCheckedContinuation {lateReset=$0}},onAccepted:{accepted += 100})
        try await wait {lateReset != nil};retired.retire();lateReset?.resume(returning:true)
        try await wait {RebaseWindowModel.activePreparationReads==0}
        try require(retired.conflictFileColumns==savedColumns && accepted==1,"Retired Reset wrote settings or callback")
        trace("GIT ENTER")
        _ = try await repo.abortRebase()
        // The independently owned mutation repository must not conceal review
        // workers or sheets when the grouped driver uses a fresh receiver.
        func reviewDrained()->Bool {
            let controllers: [RebaseWindowController] = [owner,pending]
            for child in controllers {
                guard child.model.retired else {return false}
                guard child.model.pendingBatchWorkers==0 else {return false}
                guard child.window?.attachedSheet==nil else {return false}
                guard child.window?.sheetParent==nil else {return false}
                guard child.window?.isVisible != true else {return false}
                guard child.conflictBaseViewer==nil else {return false}
                guard child.conflictUnifiedWindows.isEmpty else {return false}
                guard child.conflictAddWindow==nil else {return false}
                guard child.conflictIgnoreWindow==nil else {return false}
                guard child.conflictRevertWindow==nil else {return false}
            }
            guard retired.retired else {return false}
            guard RebaseWindowModel.activePreparationReads==0 else {return false}
            guard RebaseWindowModel.activeReplayOperations==0 else {return false}
            guard FileListComparisonSession.activeOperations==0 else {return false}
            guard AddProgressWindowModel.activeOperations==0 else {return false}
            guard RevertProgressWindowModel.activeOperations==0 else {return false}
            guard IgnoreWindowModel.activeOperations==0 else {return false}
            return true
        }
        traceOwner=owner;trace("ENTER review boundary drain")
        try await wait {reviewDrained()}
        try require(reviewDrained(),"Replay review cohort retained owned windows/sheets/workers")
        trace("READY review boundary drain")
        if cohort != "review" {try await verifyMutations(root:root,git:git,prefs:prefs)}
        print("Replay file menus: captured Log/Blame/Open With/Editor/Reveal/pair callbacks, exact multi-file export and private clipboard, stale-popup rejection, native stage-1 viewer/parent blocking, scoped native copy/check keys and owned picker retirement passed. HEAD/raw index/working bytes preserved; all owned windows closed.")
    }
}
