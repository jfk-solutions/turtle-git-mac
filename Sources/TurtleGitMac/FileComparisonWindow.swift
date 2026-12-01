import AppKit
import UniformTypeIdentifiers
import SwiftUI
import TurtleGitCore

private func displayedComparisonPath(_ path:String) -> String {
    path.contains("\0") ? RepositoryBrowserGitPath.display(key:path):path
}

private extension FileComparisonDocument {
    func exchangingSides() -> Self { replacingPane(base:true,content:destination).replacingPane(base:false,content:base) }
}

/// SwiftUI can reset a hosting window's minimum during lazy view attachment.
/// This editor owns its minimum independently of the current pane content.
@MainActor private final class FileComparisonHostingController: NSHostingController<FileComparisonDialog> {
    override func viewDidLayout() { super.viewDidLayout(); preserveMinimum() }
    override func viewDidAppear() { super.viewDidAppear(); preserveMinimum() }
    private func preserveMinimum() {
        guard let window = view.window else { return }
        let minimum = NSSize(width: 800, height: 440)
        if window.contentMinSize != minimum { window.contentMinSize = minimum }
    }
}

@MainActor class FileComparisonNativeWindow: NSWindow, ImageComparisonKeyRouting {
    weak var imageKeyModel: ImageComparisonViewModel?
    var imageKeyOwner: UUID?
    var imageKeysRetired = false
    weak var model: FileComparisonWindowModel?
    var openMergeDocument: () -> Void = {}
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if let owner = delegate as? FileComparisonWindowController,owner.editorCommandMenu?.performKeyEquivalent(event) == true { return true }
        if let imageKeyModel, !imageKeysRetired {
            let keyWindow: NSWindow?
            if let toolbar = (delegate as? FileComparisonWindowController)?.imageToolbar { keyWindow = toolbar.keyWindow() }
            else { keyWindow = NSApp.keyWindow }
            if keyWindow === self, event.window == nil || event.window === self,
               NSApp.modalWindow == nil, attachedSheet == nil, (firstResponder as? NSTextView)?.isFieldEditor != true,
               imageKeyModel.performKey(event, window: self) { return true }
            return super.performKeyEquivalent(with: event)
        }
        if event.modifierFlags.intersection([.command, .shift, .option, .control]) == .command, event.charactersIgnoringModifiers?.lowercased() == "o" { openMergeDocument(); return true }
        if (firstResponder as? NSTextView)?.isFieldEditor != true, MergeFindInterface.performKey(event, in: model?.activeFindText) { return true }
        let flags = event.modifierFlags.intersection([.command, .shift, .option, .control])
        if flags == .command || flags == [.command, .shift], event.charactersIgnoringModifiers?.lowercased() == "z", (firstResponder as? NSTextView)?.isFieldEditor != true {
            if flags.contains(.shift) { model?.redo() } else { model?.undo() }; return true
        }
        if flags == .command, event.charactersIgnoringModifiers == "s" { model?.save(); return true }
        if flags == .command, event.charactersIgnoringModifiers == "f" { model?.find(.showFindInterface); return true }
        if flags == .command || flags == [.command, .shift], event.charactersIgnoringModifiers?.lowercased() == "g" {
            model?.find(flags.contains(.shift) ? .previousMatch : .nextMatch); return true
        }
        if flags == .control, event.charactersIgnoringModifiers?.lowercased() == "g", let text = firstResponder as? FileComparisonTextView {
            text.goToSourceLine(nil); return true
        }
        if event.keyCode == 96,flags.isEmpty,event.type == .keyDown,
           let owner=delegate as? FileComparisonWindowController,owner.window === self,model === owner.model,owner.model.window === self,
           event.window === self || event.window == nil && (owner.editorCommandMenu?.keyWindow() ?? NSApp.keyWindow) === self,
           NSApp.modalWindow == nil,attachedSheet == nil,(firstResponder as? NSTextView)?.isFieldEditor != true,
           owner.model.contextCommandsAllowed,!owner.model.filtering {
            // Reload remains available after a failed first read, before any
            // native text view exists; its owner and event still must be current.
            owner.reloadEditor(nil);return true
        }
        return super.performKeyEquivalent(with: event)
    }
}
@MainActor final class FileComparisonWindowController: NSWindowController, NSWindowDelegate, NSMenuItemValidation {
    let model: FileComparisonWindowModel
    private(set) var editorToolbar: MergeEditorToolbar?
    private(set) var editorCommandMenu: MergeEditorCommandMenu?
    private(set) var imageToolbar: ImageEditorToolbar?
    var showEditorHelp: () -> Void = { TurtleGitHelp.show(.compare) }
    private weak var patchMenu: NSMenu?
    private var patchMenuItem: NSMenuItem?
    private(set) var externalReload: MergeExternalReloadCoordinator?
    private var externalReloadSheetObserver: NSObjectProtocol?
    private var closingComparison = false
    deinit { if let externalReloadSheetObserver { NotificationCenter.default.removeObserver(externalReloadSheetObserver) } }
    func windowDidBecomeKey(_ notification: Notification) {
        guard let owner = notification.object as? NSWindow, owner === window, !closingComparison else { return }
        refreshScopedFileMenu()
        externalReload?.activate()
    }
    private func installExternalReload(_ window: NSWindow) {
        let coordinator = MergeExternalReloadCoordinator(window: window,
            sources: { [weak model] in model?.externalReloadSources ?? [] },
            permissions: { [weak model] in model?.openPermissions ?? [] },
            ready: { [weak self] in
                guard let self, !self.closingComparison, self.editorOpenWorkflow == nil, !self.preparingReplacement,
                      NSApp.modalWindow == nil else { return false }
                return self.model.externalReloadReady
            }, dirty: { [weak model] in model?.dirty == true },
            reload: { [weak model] in model?.reload(discardingDraft: true) },
            keep: { [weak model] ids in model?.keepExternalSources(ids) },
            failed: { [weak model] error in model?.externalReloadFailed(error) })
        externalReload = coordinator; model.externalReload = coordinator
        coordinator.stateChanged = { [weak model, weak coordinator] in
            guard let model, let coordinator, model.externalReload === coordinator else { return }
            model.externalReloadStateChanged()
        }
        externalReloadSheetObserver = NotificationCenter.default.addObserver(forName: NSWindow.didEndSheetNotification, object: window, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.model.resumeExternalReload() }
        }
    }
    func refreshScopedFileMenu() {
        removePatchMenu()
        if model.imageComparison != nil {
            editorCommandMenu?.remove(); imageToolbar?.installMainMenu()
        } else { imageToolbar?.removeMainMenu(); editorCommandMenu?.install() }
    }
    func windowDidResignKey(_ notification: Notification) {
        guard notification.object as? NSWindow === window else { return }
        editorCommandMenu?.remove(); removePatchMenu(); imageToolbar?.removeMainMenu()
    }
    private func removePatchMenu() {
        if let item = patchMenuItem, let menu = patchMenu, menu.items.contains(item) { menu.removeItem(item) }
        patchMenuItem = nil; patchMenu = nil
    }
    func detachForReplacement() {
        externalReload?.retire()
        imageToolbar?.retire(); editorCommandMenu?.retire(); editorToolbar?.retire(); imageToolbar?.removeMainMenu(); removePatchMenu(); model.retireImageLoader(); model.resetHistory(); model.window = nil
    }
    @objc func createPatchFile(_ sender: Any?) { model.createUnifiedPatch() }
    @objc func reloadEditor(_ sender: Any?) {
        guard let window,model.window === window,!closingComparison,NSApp.modalWindow == nil,
              !preparingReplacement,editorOpenWorkflow == nil,window.attachedSheet == nil,
              model.contextCommandsAllowed,!model.filtering else{return}
        model.reload()
    }
    func validateMenuItem(_ item: NSMenuItem) -> Bool {
        guard let window,model.window === window,!closingComparison,NSApp.modalWindow == nil else{return false}
        if model.imageComparison != nil, item.action == #selector(openMergeDocument(_:)) || item.action == #selector(reloadEditor(_:)) { return model.imageCommandsAllowed && !preparingReplacement && editorOpenWorkflow == nil }
        if item.action == #selector(openMergeDocument(_:)) || item.action == #selector(reloadEditor(_:)) { return !preparingReplacement && editorOpenWorkflow == nil && !model.busy && !model.hasPendingEditorChoice && !model.filtering && !model.confirmingQuit && window.attachedSheet == nil }
        return item.action == #selector(createPatchFile(_:)) && model.canCreateUnifiedPatch
    }
    var onClosed: () -> Void = {}
    var editorOpenWorkflow: MergeEditorOpenWorkflow?
    var mergeToolHasPendingWork: Bool { model.mergeToolHasPendingWork || editorOpenWorkflow?.hasPendingWork == true }
    var makeEditorOpenWorkflow: (NSWindow, [RepositoryAccessLease], UserDefaults) -> MergeEditorOpenWorkflow = { MergeEditorOpenWorkflow(window: $0, permissions: $1, preferences: $2) }
    var replacementOwner: MergeEditorReplacementOwner?
    weak var sharedReplacementOwner: MergeEditorReplacementOwner?
    var preparingReplacement: Bool { (sharedReplacementOwner ?? replacementOwner)?.preparingPatch == true }
    @objc func openMergeDocument(_ sender: Any?) {
        if model.imageComparison != nil { model.imageViewerModel.perform(.open); return }
        guard !preparingReplacement, editorOpenWorkflow == nil, let window, !model.busy, !model.hasPendingEditorChoice, !model.filtering, !model.confirmingQuit, window.attachedSheet == nil else { return }
        let workflow = makeEditorOpenWorkflow(window, model.openPermissions, model.comparisonDefaults)
        editorOpenWorkflow = workflow
        workflow.onClosed = { [weak self, weak workflow] in
            guard let self, self.editorOpenWorkflow === workflow else { return }
            self.editorOpenWorkflow = nil; self.model.resumeExternalReload()
        }
        workflow.accept = { [weak self] request, permissions in
            guard let self else { throw OperationCancellationFailure.cancelled }; try self.replaceEditor(request, permissions: permissions)
        }
        workflow.start(dirty: model.dirty, description: model.unsavedFilesDescription, save: { [weak self] completion in
            guard let self else { completion(false); return }; self.model.saveAll(completion: completion)
        })
    }
    func replaceEditor(_ request: MergeOpenRequest, permissions: [RepositoryAccessLease]) throws {
        guard let window, !closingComparison, !model.busy, !model.hasPendingEditorChoice, !model.filtering, !model.confirmingQuit else { throw OperationCancellationFailure.cancelled }
        let owner = sharedReplacementOwner ?? replacementOwner ?? MergeEditorReplacementOwner(onClosed: onClosed)
        if sharedReplacementOwner == nil { replacementOwner = owner }
        try owner.replace(request, permissions: permissions, preferences: model.comparisonDefaults, window: window, previous: self)
    }
    convenience init(repository: GitRepository, access: RepositoryAccessLease?, snapshot: RevisionComparisonSnapshot, path: String, preferences: UserDefaults = .standard, line: Int? = nil) {
        let model = FileComparisonWindowModel(repository: repository, access: access, snapshot: snapshot, path: path)
        model.comparisonDefaults = preferences; model.configureSourceLine(line)
        self.init(model: model)
    }
    convenience init(repository: GitRepository, access: RepositoryAccessLease?, conflict: ConflictBaseComparison, preferences: UserDefaults = .standard) {
        let model = FileComparisonWindowModel(repository: repository, access: access, conflict: conflict)
        model.comparisonDefaults = preferences; self.init(model: model)
    }
    convenience init(images: ImageFileComparison, permissions: [RepositoryAccessLease], preferences: UserDefaults = .standard) {
        let model = FileComparisonWindowModel(images: images, permissions: permissions); model.comparisonDefaults = preferences
        self.init(model: model)
    }
    /// Install accepted bytes before hosting attachment can synchronously admit
    /// the view's first appearance read. The strict model admission stays intact.
    convenience init(imageReceipt:ImageLoadReceipt,permissions:[RepositoryAccessLease],preferences:UserDefaults = .standard)throws {
        let model=FileComparisonWindowModel(images:imageReceipt.comparison,permissions:permissions)
        model.comparisonDefaults=preferences;try model.prepareImageReceipt(imageReceipt)
        self.init(model:model)
    }
    convenience init(comparison: WorkingFileComparison, permissions: [RepositoryAccessLease], preferences: UserDefaults = .standard, deferInitialLoad: Bool = false, line: Int? = nil) {
        let model = FileComparisonWindowModel(comparison: comparison, permissions: permissions)
        model.comparisonDefaults = preferences; model.initialLoadDeferred = deferInitialLoad; model.configureSourceLine(line)
        self.init(model: model)
    }
    convenience init(repository: GitRepository, access: RepositoryAccessLease?, comparison: HistoricalWorkingFileComparison, permission: RepositoryAccessLease, preferences: UserDefaults = .standard) {
        let model = FileComparisonWindowModel(repository: repository, access: access, comparison: comparison, permission: permission)
        model.comparisonDefaults = preferences
        self.init(model: model)
    }
    convenience init(repository: GitRepository, access: RepositoryAccessLease?, changeSets: CommitChangeSetComparison, preferences: UserDefaults = .standard) {
        let model = FileComparisonWindowModel(repository: repository, access: access, changeSets: changeSets)
        model.comparisonDefaults = preferences
        self.init(model: model)
    }
    convenience init(readOnly document: FileComparisonDocument, root: URL, preferences: UserDefaults = .standard) {
        let model = FileComparisonWindowModel(readOnly: document, root: root); model.comparisonDefaults = preferences
        self.init(model: model)
    }
    private init(model: FileComparisonWindowModel) {
        self.model = model;model.requiresNativeEditors=true
        let window = TextConflictNSWindow(contentRect: NSRect(x: 0, y: 0, width: 1120, height: 720), styleMask: [.titled, .closable, .resizable, .miniaturizable], backing: .buffered, defer: false)
        window.title = model.windowTitle; window.isReleasedWhenClosed = false
        // Appearance inheritance can precede image decoding and bridge mount.
        // This controller already owns the exact window for that whole lifetime.
        model.imagePresentation.attach(window)
        let host = FileComparisonHostingController(rootView: FileComparisonDialog(model: model))
        host.sizingOptions = []
        window.contentViewController = host
        window.contentMinSize = NSSize(width: 800, height: 440)
        super.init(window: window); TurtleGitHelp.attach(window, topic: .compare); window.model = model; window.openMergeDocument = { [weak self] in self?.openMergeDocument(nil) }; window.delegate = self; model.window = window; model.installMarkedSavePrompt()
        model.externalDidOpen = { [weak window] in window?.close() }
        window.setContentSize(NSSize(width: 1120, height: 720))
        window.center()
        installEditorToolbar()
        imageToolbar = ImageEditorToolbar.comparison(self)
        installExternalReload(window)

        DialogGeometry.attach(window, identifier: "TurtleGit.TwoFileDiff", legacyName: "TurtleGit.TwoFileDiff")
        window.contentMinSize = NSSize(width: 800, height: 440)
    }
    func windowShouldClose(_ sender: NSWindow) -> Bool {
        guard !preparingReplacement, editorOpenWorkflow == nil else { return false }
        if model.cancelLoadForClose() { return false }
        guard sender.attachedSheet == nil, !model.busy, !model.hasPendingEditorChoice, !model.confirmingQuit else { return false }
        guard model.dirty else { return true }
        let alert = NSAlert(); alert.messageText = "Save changes to “\(model.unsavedFilesDescription)” before closing?"
        alert.addButton(withTitle: "Save"); alert.addButton(withTitle: "Don’t Save"); alert.addButton(withTitle: "Cancel")
        switch alert.runModal() {
        case .alertFirstButtonReturn: model.saveAll { [weak self] saved in if saved { self?.window?.performClose(nil) } }; return false
        case .alertSecondButtonReturn: return true
        default: return false
        }
    }
    func windowWillClose(_ notification: Notification) {
        guard let closing = notification.object as? NSWindow, closing === window, !closingComparison else { return }
        closingComparison = true; externalReload?.retire()
        if let observer = externalReloadSheetObserver { NotificationCenter.default.removeObserver(observer); externalReloadSheetObserver = nil }
        MergeLineRuler.retire(in:window?.contentView)
        imageToolbar?.retire(); editorCommandMenu?.retire(); editorToolbar?.retire(); imageToolbar?.removeMainMenu(); removePatchMenu()
        if let window = window as? FileComparisonNativeWindow { window.imageKeyModel?.presentation.retire(); window.imageKeyModel?.retire(); window.imageKeysRetired = true; window.imageKeyModel = nil; window.imageKeyOwner = nil }
        editorOpenWorkflow?.retire(); model.retireImageLoader(); model.resetHistory()
        let replacement = sharedReplacementOwner ?? replacementOwner
        let closingReplacement = replacement?.current == nil || replacement?.current === self ? replacement : nil
        guard mergeToolHasPendingWork || externalReload?.hasPendingWork==true || closingReplacement?.hasPendingRetiredWork == true else {onClosed();return}
        Task { @MainActor [self, closingReplacement] in
            while mergeToolHasPendingWork || externalReload?.hasPendingWork==true || closingReplacement?.hasPendingRetiredWork == true {try? await Task.sleep(nanoseconds:10_000_000)}
            onClosed()
        }
    }
    func installEditorToolbar() {
        editorCommandMenu?.retire();editorToolbar?.retire();editorToolbar = MergeEditorToolbar.comparison(self)
        editorCommandMenu = MergeEditorCommandMenu.comparison(self)
        if window?.isKeyWindow == true { editorCommandMenu?.install() }
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }
}
@MainActor final class FileComparisonWindowModel: ObservableObject {
    private let repository: GitRepository?
    private var historicalWorkingComparison: HistoricalWorkingFileComparison?
    private var workingComparison: WorkingFileComparison?
    private var standaloneImages: ImageFileComparison?
    private var imageInputSeeds=[ImageLoadSeed]()
    private var initialImageDocument:FileComparisonDocument?
    private var imageLoader: ImageLoadWindowController?
    var retainedImageModel: ImageComparisonViewModel?
    var imageCommandsAllowed: Bool { contextCommandsAllowed && imageComparison != nil && imageLoader == nil }
    var imageViewerModel: ImageComparisonViewModel {
        if let retainedImageModel { return retainedImageModel }
        let image = ImageComparisonViewModel(presentation: imagePresentation)
        image.commandsAllowed = { [weak self] in self?.imageCommandsAllowed == true }
        image.observeCommandOwner(objectWillChange.eraseToAnyPublisher())
        image.reloadImages = { [weak self] in if self?.imageCommandsAllowed == true { self?.load() } }
        retainedImageModel = image; return image
    }
    var makeImageLoader: (String, [RepositoryAccessLease]) -> ImageLoadWindowController = { ImageLoadWindowController(leftPath: $0, permissions: $1) }
    private var workingPermissions: [RepositoryAccessLease] = []
    private(set) var paneTargets: [Bool: SavedMergePane] = [:]
    /// Keys describe original input ownership, not the current visual side.
    @Published private(set) var inputEncodingOverrides:[Bool:ComparisonTextEncoding]=[:]
    struct InputEncodingReceipt {
        let owner:ObjectIdentifier,epoch:UUID,generation:Int,base:Bool,storageBase:Bool
    }
    var inputEncodingOwnerRetired:Bool {retired}
    func inputEncoding(base:Bool)->ComparisonTextEncoding? {inputEncodingOverrides[storageSide(base)]}
    /// Seed captured source decoders before any bytes are loaded by an owned child.
    func configureInputEncodings(base:ComparisonTextEncoding?,destination:ComparisonTextEncoding?) {
        guard !retired,!busy,document==nil,!attemptedAppearanceLoad else{return}
        inputEncodingOverrides=[:]
        if let base {inputEncodingOverrides[true]=base}
        if let destination {inputEncodingOverrides[false]=destination}
        paneTabEpoch=UUID()
    }
    func canReloadInputEncoding(base:Bool)->Bool {
        guard !retired,!busy,!filtering,!confirmingQuit,!initialLoadDeferred,!hasPendingEditorChoice,NSApp.modalWindow==nil,window?.attachedSheet==nil,
              imageComparison==nil,viewerSelection != .image,let document,(!base || !singleFileMode && !onePaneActive) else{return false}
        let content=base ? document.base:document.destination
        return !content.isDeleted && content.mode != "160000"
    }
    func inputEncodingReceipt(base:Bool)->InputEncodingReceipt? {
        guard canReloadInputEncoding(base:base) else{return nil}
        return .init(owner:ObjectIdentifier(self),epoch:paneTabEpoch,generation:alignmentGeneration,base:base,storageBase:storageSide(base))
    }
    func acceptsInputEncoding(_ receipt:InputEncodingReceipt)->Bool {
        receipt.owner==ObjectIdentifier(self) && receipt.epoch==paneTabEpoch && receipt.generation==alignmentGeneration && receipt.storageBase==storageSide(receipt.base) && canReloadInputEncoding(base:receipt.base)
    }
    func reloadInputEncoding(_ encoding:ComparisonTextEncoding,base:Bool,receipt:InputEncodingReceipt?=nil) {
        guard let receipt=receipt ?? inputEncodingReceipt(base:base),receipt.base==base,acceptsInputEncoding(receipt) else{return}
        let physical=receipt.storageBase
        requestProjectionChange(reason:"reloading with a different input encoding",detail:"Reloading the input encoding rereads the files and clears Undo history after a successful comparison.",preservingProjection:true) { [weak self] in
            guard let self,!self.retired,!self.busy,!self.confirmingQuit,self.storageSide(base)==physical else{return}
            var overrides=self.inputEncodingOverrides;overrides[physical]=encoding
            self.load(discardingDraft:true,inputOverrides:overrides)
        }
    }
    private var originalPaneDocument: FileComparisonDocument?
    func savedPaneURL(base: Bool) -> URL? { paneTargets[base]?.url }
    private func mutablePane(_ base: Bool) -> Bool {
        let content=base ? document?.base:document?.destination
        let protected=content.map{value in imageInputSeeds.contains{$0.url.path==value.path}} ?? false
        return !mergeToolReadOnly && (sourceSnapshotRoot==nil && !protected || paneTargets[base] != nil)
    }
    private func savingContext(_ document: FileComparisonDocument) -> FileComparisonDocument {
        guard let originalPaneDocument else { return document }
        return paneTargets.keys.reduce(document) { $0.replacingPane(base: $1, content: $1 ? originalPaneDocument.base : originalPaneDocument.destination) }
    }
    private var sourceSnapshotRoot: URL?
    func retainSourceSnapshotDirectory(_ folder: URL) throws {
        let root = folder.resolvingSymlinksInPath().standardizedFileURL
        let temporary = FileManager.default.temporaryDirectory.resolvingSymlinksInPath().standardizedFileURL
        guard root.deletingLastPathComponent() == temporary, root.lastPathComponent.hasPrefix("TurtleGitSourceCompare-"),
              let comparison = workingComparison, [comparison.base, comparison.destination].allSatisfy({ $0.resolvingSymlinksInPath().deletingLastPathComponent() == root }) else { throw RepositoryAccessFailure.securityScopeUnavailable }
        sourceSnapshotRoot = root
    }
    weak var externalReload: MergeExternalReloadCoordinator?
    var externalReloadReady: Bool {
        !retired && document != nil && imageComparison == nil && viewerSelection != .image && !initialLoadDeferred &&
        !busy && !filtering && !confirmingQuit && !exporting && formatRequest == nil && paneSave == nil &&
        projectionChange == nil && regexList == nil && window?.attachedSheet == nil
    }
    var externalReloadSources: [MergeExternalSource] {
        guard !retired, imageComparison == nil, viewerSelection != .image, let document else { return [] }
        let sides = singleFileMode ? [false] : [true, false]
        return sides.compactMap { base in
            var content = base ? document.base : document.destination
            let url: URL
            if let target = paneTargets[base] { url = target.url; content = target.content }
            else {
                // Repository objects, conflict stages and private immutable source
                // copies are not live files. A rebound Save As target is live.
                guard sourceSnapshotRoot == nil, content.revision == .workingTree else { return nil }
                let physicalBase = storageSide(base)
                if let input = mergeToolInputs[physicalBase] {
                    // A separate merged output can supply the displayed draft's
                    // saved bytes; it does not replace the accepted input receipt.
                    url = input.url; content = input.content
                } else if let comparison = workingComparison { url = physicalBase ? comparison.base : comparison.destination }
                else if let comparison = historicalWorkingComparison {
                    guard physicalBase else { return nil }; url = comparison.workingFile
                } else {
                    url = content.path.hasPrefix("/") ? URL(fileURLWithPath: content.path) : snapshot.root.appendingPathComponent(content.path)
                }
            }
            return MergeExternalSource(id: base ? "base" : "destination", url: url,
                expectedBytes: content.bytes, expectedMissing: content.isDeleted, expectedPermissions: content.permissions)
        }
    }
    private func acknowledgeExternalWrites(_ urls: [URL]) {
        guard !urls.isEmpty else { return }
        let paths = urls.map { $0.resolvingSymlinksInPath().standardizedFileURL.path }
        let written = Set(externalReloadSources.filter { source in
            paths.contains { GitReferenceName.equal($0, source.url.resolvingSymlinksInPath().standardizedFileURL.path) }
        }.map { $0.id })
        externalReload?.reset(preservingUnchangedSources: true, invalidatingSources: written)
    }
    func resumeExternalReload() {
        // A load/save may settle while SwiftUI is updating its graph. Resume the
        // observer outside that publication transaction, coalesced by its owner.
        DispatchQueue.main.async { [weak self] in guard let self, !self.retired else { return }; self.externalReload?.resume() }
    }
    func keepExternalSources(_ ids: Set<String>) {
        guard !retired, document != nil else { return }
        // A single/combined view has only the Your destination editor. Combined
        // comparison still watches Base, but the source does not dirty a hidden
        // Base pane when those outside changes are ignored.
        for base in [true, false] where ids.contains(base ? "base" : "destination") && (!base || !singleFileMode && !onePaneActive) {
            drafts?.markExternallyChanged(base: base)
        }
        updateHistoryState()
    }
    func externalReloadStateChanged() { guard !retired else { return };synchronizeNativeEditors();objectWillChange.send() }
    func externalReloadFailed(_ error: Error) { guard !retired else { return }; self.error = error.localizedDescription }
    var openPermissions: [RepositoryAccessLease] { workingPermissions + [access].compactMap { $0 } }
    func retainPermissions(_ permissions: [RepositoryAccessLease]) {
        guard !retired else { return }
        for permission in permissions where !workingPermissions.contains(where: { $0 === permission }) { workingPermissions.append(permission) }
    }
    private let access: RepositoryAccessLease?
    let snapshot: RevisionComparisonSnapshot
    let path: String
    let imagePresentation = ImageWindowPresentation()
    @Published var imageComparison: ImageComparisonDocument?
    var decodeImages:(FileComparisonDocument,OperationCancellation) async throws -> ImageComparisonDocument = { document,token in
        try await Task.detached {
            try token.check()
            // Explicit IDiff routing survives unsupported or empty sides.
            let base=ComparisonImage(bytes:document.base.bytes,cancellation:token);try token.check()
            let destination=ComparisonImage(bytes:document.destination.bytes,cancellation:token);try token.check()
            return ImageComparisonDocument(base:base,destination:destination)
        }.value
    }
    var externalDidOpen: () -> Void = {}
    private(set) var alternateTool = ComparisonToolInvocation.capture
    private var externalAttempted = false, retired = false
    private(set) var viewerSelection: DiffToolSelection = .merge
    private var pendingToolSelection: DiffToolSelection?
    /// Explicit Merge Open/source comparisons never re-enter configured tools or
    /// silently switch to IDiff because their bytes happen to decode as an image.
    func useInternalMergeViewer() {
        guard !busy, !retired else { return }
        externalAttempted = true; viewerSelection = .merge; pendingToolSelection = nil
    }
    lazy var openExternalComparison: (FileComparisonDocument, URL, [RepositoryAccessLease], Bool) async throws -> Bool = { [weak self] document, root, permissions, alternate in
        guard let self, !self.retired else { throw OperationCancellationFailure.cancelled }
        return try await DiffToolApplication.open(document, root: root, permissions: permissions, alternate: alternate, preferences: self.comparisonDefaults, cancellation: self.loadSession?.cancellation, owner: self.window, selection: self.pendingToolSelection, line: self.requestedSourceLine)
    }
    private(set) var mergeToolInvocation: MergeToolInvocation?
    private var mergeToolOutput: MergeToolOutputTarget?
    private var mergeToolInputs: [Bool: MergeToolOutputTarget] = [:]
    private var replacementReflectedNames: [Bool:String] = [:]
    @Published private var mergeToolDidSave = false
    var mergeToolSaved: Bool { mergeToolDidSave && drafts?.dirtySides.isEmpty != false && !mergeToolSaveRequired && pendingNewOutputAdd == nil }
    @Published private(set) var mergeToolSaveRequired = false
    private var ownedMergeOperations = 0
    var mergeToolHasPendingWork: Bool { loadSession != nil || ownedMergeOperations > 0 || externalReload?.hasPendingWork == true }
    private var enforcedMergeToolReadOnly = false
    private var replacementBlame = false
    var mergeToolBlame: Bool { mergeToolInvocation?.blame ?? replacementBlame }
    var mergeToolReadOnly: Bool { enforcedMergeToolReadOnly || (mergeToolInvocation.map { $0.readOnly || $0.blame } ?? false) }
    /// Patch children already have a loaded document; apply the same immutable
    /// invocation policy without replacing their patch-owned snapshot or draft.
    func configureMergeToolReadOnly(_ enabled: Bool) {
        guard !busy, !retired else { return }
        enforcedMergeToolReadOnly = enabled
        if mergeToolReadOnly {
            drafts?.setEditing(false,base:true); drafts?.setEditing(false,base:false)
            mergeToolSaveRequired = false; resetHistory()
        }
        objectWillChange.send()
    }
    /// File/Open keeps the frame's immutable policy and current view choice,
    /// while choosing new files clears source output, save-required, descriptive
    /// names and line intent. Reflected metadata is informational, never a path.
    func configureMergeToolReplacement(readOnly: Bool, oneWay: Bool, blame: Bool = false, reflectedBase: String? = nil, reflectedMine: String? = nil) {
        guard document == nil, !busy, !retired, mergeToolInvocation == nil else { return }
        replacementBlame = blame
        configureMergeToolReadOnly(readOnly || blame)
        onePaneMode = oneWay; loadedPaneMode = true
        replacementReflectedNames = [:]
        if let reflectedBase { replacementReflectedNames[true] = reflectedBase }
        if let reflectedMine { replacementReflectedNames[false] = reflectedMine }
        useInternalMergeViewer()
    }
    private var mergeToolResultSide: Bool { storageSide(false) }
    /// Configure a source invocation before the deferred first read. Names never
    /// replace filesystem paths or grant authority to the reflected paths.
    func configureMergeTool(_ invocation: MergeToolInvocation) throws {
        guard document == nil, !busy, !retired, mergeToolInvocation == nil else { throw FileComparisonEditFailure.changed }
        let output = try invocation.merged.map { try MergeToolOutputTarget(capturing: $0) }
        mergeToolInvocation = invocation; mergeToolOutput = output
        mergeToolSaveRequired = invocation.saveRequired && !mergeToolReadOnly
        onePaneMode = invocation.oneWay; loadedPaneMode = true
        configureSourceLine(invocation.line); useInternalMergeViewer()
    }
    private var sourceComparisonTitles:[Bool:String]=[:]
    private var imageToolTitles:[Bool:String]=[:]
    private var imageToolOpenImages:(()->Void)?
    /// Standalone IDiff captions survive accepted asynchronous reads. They never
    /// replace document paths, access grants or comparison-side identity.
    func configureStandaloneImageTool(leftTitle:String?,rightTitle:String?,openImages:@escaping()->Void) {
        guard standaloneImages != nil,!retired else{return}
        imageToolTitles=[:];imageToolTitles[true]=leftTitle;imageToolTitles[false]=rightTitle
        imageViewerModel.titleOverrides=imageToolTitles
        imageToolOpenImages=openImages;imagePresentation.openImages=openImages
        window?.title=windowTitle
    }
    /// One title policy for initial presentation and every accepted reload or
    /// side swap. Captured descriptive names follow physical input identity;
    /// private storage paths remain exclusively document/location authority.
    var windowTitle:String {
        if let images=standaloneImages,!imageToolTitles.isEmpty {
            return [imageToolTitles[true] ?? images.base?.lastPathComponent,imageToolTitles[false] ?? images.destination?.lastPathComponent].compactMap{$0}.joined(separator:" — ")+" — TurtleGitIDiff"
        }
        guard !sourceComparisonTitles.isEmpty,standaloneImages==nil,imageComparison==nil else {
            let name=standaloneImages == nil ? (sidesReversed ? document?.destination.path ?? path:path) : (standaloneImages?.destination?.path ?? standaloneImages?.base?.path ?? "Images")
            return displayedComparisonPath(name)+" – "+(imageComparison == nil ? "TurtleGitMerge":"TurtleGitIDiff")
        }
        // MainFrm::SetWindowTitle shortening/order, independent of full pane
        // captions. storageSide maps the current right/left presentation.
        func caption(_ value:String)->String {
            var result=value
            for separator in [" - "," : "] {if let range=result.range(of:separator){result=String(result[..<range.lowerBound])}}
            return MergePanePresentation.display(result)
        }
        let mine=caption(sourceComparisonTitles[storageSide(false)] ?? ""),other=caption(sourceComparisonTitles[storageSide(true)] ?? "")
        let title:String
        if mine.isEmpty {title=other}
        else if other.isEmpty || mine.caseInsensitiveCompare(other) == .orderedSame {title=mine}
        else if mine.utf16.count<10 && other.utf16.count<10 {title=mine+" - "+other}
        else {title=mine}
        return title.isEmpty ? "TurtleGitMerge":title+" – TurtleGitMerge"
    }
    func configureSourceComparisonTitles(base:String,side:String) {
        guard document==nil,!busy,!retired else{return}
        sourceComparisonTitles=[true:base,false:side];window?.title=windowTitle
    }
    func mergeToolDescriptiveName(base: Bool) -> String? {
        if let title=sourceComparisonTitles[storageSide(base)] {return title}
        guard let invocation = mergeToolInvocation else { return nil }
        return storageSide(base) ? invocation.baseName : invocation.mineName
    }
    func mergeToolReflectedName(base: Bool) -> String? {
        guard let invocation = mergeToolInvocation else { return replacementReflectedNames[storageSide(base)] }
        return storageSide(base) ? invocation.baseReflectedName : invocation.mineReflectedName
    }
    @Published private(set) var focusedPresentationPane:Bool?
    private var panePresentationViews:[ObjectIdentifier?]=[]
    @Published private(set) var paneStatusColumn=1
    @Published private(set) var paneStatusMarked:[MergePaneMarkCount]=[]
    var panePresentationAvailable:Bool {!retired && !busy && !filtering && !confirmingQuit && !hasPendingEditorChoice && window?.attachedSheet==nil}
    func paneModified(base:Bool)->Bool {drafts?.isDirty(base:base)==true || base==mergeToolResultSide && (mergeToolSaveRequired || mergeToolNeedsOutput)}
    func panePresentationAction(base:Bool)->()->Bool {
        let identity=headerIdentity(base:base),physical=storageSide(base),preferences=comparisonDefaults,owner=window
        return {[weak self,weak owner] in
            guard let self,let owner,self.window === owner,self.headerIdentity(base:base)==identity,
                  self.storageSide(base)==physical,self.comparisonDefaults === preferences else{return false}
            return self.focusPresentationPane(base:base,generation:identity.generation)
        }
    }
    var revealPaneInFinder:(URL)->Void = {NSWorkspace.shared.activateFileViewerSelecting([$0])}
    private func headerFileURL(base:Bool)->URL? {
        externalReloadSources.first {$0.id == (base ? "base":"destination") && !$0.expectedMissing}?.url
    }
    private func headerIdentity(base:Bool)->MergePaneHeaderIdentity {
        .init(owner:ObjectIdentifier(self),epoch:paneTabEpoch,generation:alignmentGeneration,role:base ? "base":"destination",location:Data((headerFileURL(base:base)?.path ?? "").utf8),pane:(scrolls[base]?.documentView).map{ObjectIdentifier($0)})
    }
    func paneHeaderActions(base:Bool)->MergePaneHeaderActions {
        let identity=headerIdentity(base:base),owner=window
        let allowed:()->Bool = {[weak self,weak owner] in
            guard let self,let owner,self.window === owner,NSApp.modalWindow==nil else{return false}
            guard let scroll=self.scrolls[base],self.ownsViewport(scroll,base:base),self.ownsEditor(scroll,base:base),scroll.window === owner,!scroll.isHiddenOrHasHiddenAncestor else{return false}
            return self.headerIdentity(base:base)==identity && self.panePresentationAvailable && (!self.onePaneActive || !base)
        }
        let save=MergePaneHeaderCommand(title:"Save this pane as…",icon:.mergeSaveAs,available:{[weak self] in allowed() && self?.canSavePaneAs == true},perform:{[weak self] in self?.saveAs(base:base)})
        var commands=[save]
        if let url=headerFileURL(base:base) {
            commands.append(.init(title:"Reveal in Finder",icon:.explore,available:allowed,perform:{[weak self] in self?.revealPaneInFinder(url)}))
        }
        return .init(identity:identity,commands:commands)
    }
    @discardableResult func focusPresentationPane(base:Bool,generation:Int)->Bool {
        guard panePresentationAvailable,alignmentGeneration==generation,(!onePaneActive || !base),let window,NSApp.modalWindow==nil,
              let scroll=scrolls[base],ownsViewport(scroll,base:base),ownsEditor(scroll,base:base),
              !scroll.isHiddenOrHasHiddenAncestor,let view=scroll.documentView as? FileComparisonTextView,
              view.blockGeneration==generation else{return false}
        guard window.makeFirstResponder(view),window.firstResponder === view,
              scrolls[base] === scroll,scroll.documentView === view else{return false}
        refreshPaneStatus();return true
    }
    func refreshPaneStatus() {
        guard !retired else{return}
        let attached:[ObjectIdentifier?]=[true,false].map {base in
            guard let scroll=scrolls[base],ownsViewport(scroll,base:base),ownsEditor(scroll,base:base),
                  !scroll.isHiddenOrHasHiddenAncestor,let view=scroll.documentView else{return nil}
            return ObjectIdentifier(view)
        }
        if panePresentationViews != attached {panePresentationViews=attached;objectWillChange.send()}
        let focused=scrolls.first{side,scroll in ownsViewport(scroll,base:side) && ownsEditor(scroll,base:side) && !scroll.isHiddenOrHasHiddenAncestor && window?.firstResponder === scroll.documentView && (!onePaneActive || !side)}
        let side=focused?.key,column=MergePanePresentation.column(in:focused?.value.documentView as? NSTextView)
        func liveView(_ base:Bool)->NSTextView? {
            guard let scroll=scrolls[base],ownsViewport(scroll,base:base),ownsEditor(scroll,base:base),!scroll.isHiddenOrHasHiddenAncestor,(!onePaneActive || !base) else{return nil}
            return scroll.documentView as? NSTextView
        }
        let marked:[MergePaneMarkCount]
        if onePaneActive || singleFileMode {marked=[MergePanePresentation.marked(label:"L",in:liveView(false))]}
        else {marked=[MergePanePresentation.marked(label:"L",in:liveView(true)),MergePanePresentation.marked(label:"R",in:liveView(false))]}
        if focusedPresentationPane != side{focusedPresentationPane=side}
        if paneStatusColumn != column{paneStatusColumn=column}
        if paneStatusMarked != marked{paneStatusMarked=marked}
    }
    func paneTitle(base: Bool) -> String {
        let name = mergeToolDescriptiveName(base:base).flatMap { $0.isEmpty ? nil : $0 } ?? (base ? "Base" : "Mine")
        let absent = mergeToolInvocation != nil && mergeToolInputs[storageSide(base)]?.content.isDeleted == true
        return absent ? name + " " + String(localized:"(not found)") : name
    }
    func paneHeader(base: Bool) -> String {
        let content = base ? document?.base : document?.destination
        if let name = mergeToolDescriptiveName(base: base), !name.isEmpty { return name }
        return displayedComparisonPath(content?.path ?? path) + " : " + (content?.revision.label ?? (base ? snapshot.from.label : snapshot.to.label))
    }
    func paneHelp(base: Bool) -> String {
        let content = base ? document?.base : document?.destination
        return [content.map{displayedComparisonPath($0.path)}, mergeToolReflectedName(base: base)].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: "\n")
    }
    private var mergeToolNeedsOutput: Bool { mergeToolOutput != nil && (!mergeToolDidSave || mergeToolSaveRequired) && !mergeToolReadOnly }
    private var saveAllSides: [Bool] {
        var sides = drafts?.dirtySides ?? []
        if mergeToolSaveRequired || mergeToolNeedsOutput || pendingNewOutputAdd != nil, !sides.contains(mergeToolResultSide) { sides.append(mergeToolResultSide) }
        return sides
    }
    private(set) var requestedSourceLine: Int?
    private var sourceLineApplied = false
    private var sourceLineSelectionID: UUID?
    func configureSourceLine(_ line: Int?) { guard !busy, document == nil, !retired else { return }; requestedSourceLine = line.flatMap { $0 > 0 ? $0 : nil } }
    func sourceLineDidApply(_ id: UUID) {
        if sourceLineSelectionID == id { sourceLineApplied = true; sourceLineSelectionID = nil }
    }
    func captureToolChoice(_ alternate: Bool) { guard !busy, !externalAttempted, !retired else { return }; alternateTool = alternate }
    @Published var document: FileComparisonDocument? {didSet{nativeDocumentIdentity=UUID()}}
    // A synchronous native presentation must not restore a selection captured
    // for a document replaced by a reentrant owner callback.
    fileprivate private(set) var nativeDocumentIdentity=UUID()
    private struct ReloadPanePosition {
        let value:MergeEditorReloadPosition
        // Common rows belong to both inputs; nil prefers Mine if they split.
        let caretOrigin:Bool?,topOrigin:Bool?
    }
    @MainActor private final class ReloadPositionRequest {
        weak var owner: NSWindow?
        var document: UUID
        let intent: UUID, reversed: Bool, onePane: Bool, single: Bool
        let paths: [String]
        let active: Bool
        var positions: [Bool:ReloadPanePosition]
        var acceptedDocument: UUID?
        var generation: Int?
        init(model: FileComparisonWindowModel, owner: NSWindow, positions: [Bool:ReloadPanePosition]) {
            self.owner=owner; document=model.nativeDocumentIdentity; intent=model.reloadIntentEpoch
            reversed=model.sidesReversed; onePane=model.onePaneActive; single=model.singleFileMode
            paths=[model.document?.base.path ?? "",model.document?.destination.path ?? ""]
            active=model.activeBase; self.positions=positions
        }
    }
    private var reloadIntentEpoch=UUID()
    private var reloadRestoration: ReloadPositionRequest?
    var reloadPositionPending: Bool { reloadRestoration != nil }
    private func acceptsReloadScope(_ request: ReloadPositionRequest) -> Bool {
        guard !retired,let owner=request.owner,owner === window,request.intent==reloadIntentEpoch,
              request.reversed==sidesReversed,request.onePane==onePaneActive,request.single==singleFileMode,
              let document else {return false}
        return zip(request.paths,[document.base.path,document.destination.path]).allSatisfy {$0.utf8.elementsEqual($1.utf8)}
    }
    private func acceptsReloadPosition(_ request: ReloadPositionRequest, adopted: Bool = false) -> Bool {
        acceptsReloadScope(request) && (adopted ? request.acceptedDocument : request.document)==nativeDocumentIdentity
    }
    private func reloadCoordinateCells(base:Bool,origin:Bool?) -> [MergeSourceCell] {
        guard onePaneActive,!base,let combined,let alignment else {return displayCells(base:base)}
        let preferred=origin ?? false
        return combined.rows.map { row in
            let common=row.cell.state.isUnchanged
            let pair=alignment.rows[row.alignmentRow]
            let number=(common || row.base==preferred) ? (preferred ? pair.base.lineNumber:pair.destination.lineNumber):nil
            return MergeSourceCell(text:row.cell.text,lineNumber:number,state:.normal)
        }
    }
    private func captureReloadPosition() -> ReloadPositionRequest? {
        guard let window,document != nil,imageComparison == nil,!lineWrapping.isGeometryPending else {return nil}
        var positions:[Bool:ReloadPanePosition]=[:]
        for (side,scroll) in scrolls where ownsViewport(scroll,base:side) {
            guard let view=scroll.documentView as? FileComparisonTextView,ownsNativeEditor(view),
                  view.nativePresentationEpoch==nativePresentationEpoch else {continue}
            func origin(_ row:Int)->Bool? {
                guard onePaneActive,!side,let combined,combined.rows.indices.contains(row) else{return nil}
                let value=combined.rows[row]
                return value.cell.state.isUnchanged ? nil:value.base
            }
            let caretRow=max(0,MergeLineEndings.lineNumber(in:view.string,utf16Offset:view.selectedRange().location)-1)
            let caretOrigin=origin(caretRow),topOrigin=origin(MergeLocatorScrolling.viewport(scroll).rows.lowerBound)
            if let caret=MergeEditorReloadPosition.capture(view:view,scroll:scroll,cells:reloadCoordinateCells(base:side,origin:caretOrigin)),
               let top=MergeEditorReloadPosition.capture(view:view,scroll:scroll,cells:reloadCoordinateCells(base:side,origin:topOrigin)) {
                positions[side]=ReloadPanePosition(value:.init(line:caret.line,column:caret.column,topLine:top.topLine),caretOrigin:caretOrigin,topOrigin:topOrigin)
            }
        }
        return ReloadPositionRequest(model:self,owner:window,positions:positions)
    }
    fileprivate func applyReloadPosition(base: Bool, view: FileComparisonTextView, cells: [MergeSourceCell]) {
        guard let request=reloadRestoration else {return}
        guard acceptsReloadPosition(request,adopted:true) else {reloadRestoration=nil;return}
        guard !busy,!filtering,!lineWrapping.isGeometryPending,request.generation==alignmentGeneration else {return}
        var panes:[Bool:(FileComparisonTextView,NSScrollView,[MergeSourceCell])]=[:]
        // One accepted aligned projection owns the whole restore. Wait for all
        // its native panes, rather than briefly scrolling each independently.
        for side in request.positions.keys {
            guard let scroll=scrolls[side],ownsViewport(scroll,base:side),
                  let native=scroll.documentView as? FileComparisonTextView,ownsNativeEditor(native),
                  native.nativePresentationEpoch==nativePresentationEpoch,native.blockGeneration==alignmentGeneration,
                  scroll.contentSize.width>32,scroll.contentSize.height>32 else {return}
            let projection=displayCells(base:side)
            let expected=projection.map(\.displayText).joined(separator:"\n")+(projection.isEmpty ? "":"\n")
            guard native.string.utf8.elementsEqual(expected.utf8) else {return}
            panes[side]=(native,scroll,projection)
        }
        reloadRestoration=nil
        let wasSynchronizing=synchronizing;synchronizing=true
        defer{synchronizing=wasSynchronizing;lineWrapping.recordViewportIntent();refreshLocatorViewport()}
        for (side,(native,scroll,projection)) in panes {
            guard let position=request.positions[side] else {continue}
            let caretCells=reloadCoordinateCells(base:side,origin:position.caretOrigin)
            let topCells=reloadCoordinateCells(base:side,origin:position.topOrigin)
            let caret=position.value.offsets(in:native,cells:caretCells).caret
            let top=position.value.offsets(in:native,cells:topCells).top
            native.presentationDepth += 1
            native.blockSelection.clear(in:native)
            native.foldLayout.reveal(selection:NSRange(location:caret,length:0),in:native)
            native.foldLayout.reveal(selection:NSRange(location:top,length:0),in:native)
            position.value.restore(in:native,scroll:scroll,cells:topCells)
            native.setSelectedRange(NSRange(location:caret,length:0))
            native.presentationDepth -= 1
        }
        // Source LoadViews(-1) maps the Right viewport then ScrollAllToLine.
        // Keep that canonical target row, with native per-pane source carets.
        let target=panes[false] ?? panes[request.active] ?? panes.values.first
        if let (_,canonical,_) = target {
            let y=canonical.contentView.bounds.minY
            for (_,(_,scroll,_)) in panes {
                let rect=NSRect(x:-scroll.contentView.contentInsets.left,y:y,width:scroll.contentView.bounds.width,height:scroll.contentView.bounds.height)
                scroll.contentView.scroll(to:scroll.contentView.constrainBoundsRect(rect).origin)
                scroll.reflectScrolledClipView(scroll.contentView)
            }
        }
        if let (native,_,projection)=panes[activeBase] {updateSelection(native.selectedRange(),cells:projection)}
    }
    var singleFileMode = false
    @Published var nativeToolbarInstalled = false
    @Published private(set) var showToolbar = MergeEditorChrome.visible("Toolbar",defaults:.standard)
    @Published private(set) var showStatusBar = MergeEditorChrome.visible("StatusBar",defaults:.standard)
    func setToolbarVisible(_ value: Bool) {
        guard !retired, showToolbar != value else { return }
        showToolbar = value;comparisonDefaults.set(value,forKey:"TurtleGitMerge.ToolbarVisible")
    }
    func setStatusBarVisible(_ value: Bool) {
        guard !retired, !busy, !confirmingQuit, showStatusBar != value else { return }
        showStatusBar = value;comparisonDefaults.set(value,forKey:"TurtleGitMerge.StatusBarVisible")
    }
    private(set) var sidesReversed = false
    var canSwitchSides: Bool {
        guard contextCommandsAllowed,!filtering,!singleFileMode,imageComparison == nil,alignment != nil,
              let owner = window?.delegate as? FileComparisonWindowController else { return false }
        return owner.editorOpenWorkflow == nil && !owner.preparingReplacement
    }
    private func storageSide(_ base: Bool) -> Bool { sidesReversed ? !base : base }
    private func oriented(_ value: FileComparisonDocument) -> FileComparisonDocument { sidesReversed ? value.exchangingSides() : value }
    func switchSides() {
        guard canSwitchSides else { return }
        requestProjectionChange(reason:"switching left and right",detail:"Switching left and right reloads the files and clears Undo history.") { [self] in
            sidesReversed.toggle()
            paneTargets = Dictionary(uniqueKeysWithValues:paneTargets.map { (!$0.key,$0.value) })
            originalPaneDocument = originalPaneDocument?.exchangingSides()
        }
    }
    @Published var alignment: FileComparisonAlignment? { didSet { combinedCache = nil;nativePresentationEpoch=UUID() } }
    fileprivate private(set) var nativePresentationEpoch=UUID()
    @Published private(set) var onePaneMode = false
    private var loadedPaneMode = false
    private var combinedCache: OnePaneFileComparison?
    private var retainingViewEdits = false
    @Published var overwriteModes: [Bool:Bool] = [:]
    struct EditingPresentation {
        let alignment: FileComparisonAlignment
        let combined: OnePaneFileComparison?
        let annotations: [Bool: FileComparisonEditing.Annotations]
        let revisions: [Bool: UUID]
        let moves: [MergeMovedBlock]
        let moveLinks: [Bool:[Int:MovedRowLink]]?
    }
    func captureEditingPresentation() -> EditingPresentation? {
        alignment.map { .init(alignment:$0,combined:onePaneActive ? combined : nil,annotations:[true:annotations(base:true),false:annotations(base:false)],revisions:editRevisions,moves:movedBlockRecords,moveLinks:retainedMoveLinks) }
    }
    private var editRevisions: [Bool:UUID] { Dictionary(uniqueKeysWithValues:[true,false].compactMap { side in drafts?.editRevision(base:side).map { (side,$0) } }) }
    func installEditingPresentation(_ presentation: EditingPresentation) {
        regexCancellation?.cancel(); regexCancellation = nil; filtering = false
        cancelDeferredNavigation(); alignmentGeneration += 1
        alignment = presentation.alignment; combinedCache = presentation.combined; movedBlockRecords = presentation.moves; retainedMoveLinks = presentation.moveLinks
        retainingViewEdits = true
        for (side,value) in presentation.annotations { updateAnnotations(value,base:side) }
        for side in [true,false] { drafts?.setEditRevision(presentation.revisions[side],base:side) }
        selectedRows = nil; difference = -1; previewRow = nil
        inlineCache = [:]; inlineNavigationCache = [:]
    }
    func presentation(for edit: FileComparisonInPlaceEdit, base: Bool) -> EditingPresentation {
        var values: [Bool:FileComparisonEditing.Annotations] = [:]
        for side in [true,false] {
            var value = alignment.map { annotations(base:side).remapped(from:$0,to:edit.alignment,targetBase:side,typing:false) } ?? .init()
            value.edited.formUnion(edit.alignment.rows.indices.filter { (side ? edit.alignment.rows[$0].base : edit.alignment.rows[$0].destination).state == .edited })
            values[side] = value
        }
        var revisions = editRevisions; revisions[base] = UUID()
        return .init(alignment:edit.alignment,combined:edit.combined,annotations:values,revisions:revisions,moves:movedBlockRecords,moveLinks:remappedMoves(for:edit,base:base))
    }
    var onePaneActive: Bool { onePaneMode && !singleFileMode && document?.base.text != nil && document?.destination.text != nil }
    var combined: OnePaneFileComparison? {
        guard let alignment else { return nil }
        if combinedCache == nil { combinedCache = OnePaneFileComparison(alignment: alignment, options: comparisonOptions) }
        return combinedCache
    }
    lazy var folding: MergeFoldingController = {
        let value = MergeFoldingController(preferences: comparisonDefaults)
        value.geometryChanged = { [weak self] in DispatchQueue.main.async { self?.objectWillChange.send();self?.refreshPaneStatus() } }
        value.actionsAllowed = { [weak self] in self?.contextCommandsAllowed == true && self?.filtering == false }
        return value
    }()
    func setCollapsed(_ value: Bool) {
        guard !retired, !busy, !filtering, !confirmingQuit else { return }
        folding.setCollapsed(value)
    }
    func updateFolding() {
        let unchanged: [Bool]
        if onePaneActive { unchanged = combined?.rows.map { $0.cell.hiddenByComparison } ?? [] }
        else { unchanged = alignment?.rows.map { $0.base.hiddenByComparison && $0.destination.hiddenByComparison } ?? [] }
        folding.update(unchanged: unchanged)
    }
    func displayCells(base: Bool) -> [MergeSourceCell] {
        func paint(_ cell: MergeSourceCell, row: Int, side: Bool) -> MergeSourceCell {
            guard annotations(base: side).edited.contains(row), cell.lineNumber != nil else { return cell }
            return MergeSourceCell(text: cell.text, lineNumber: cell.lineNumber, state: .edited)
        }
        if onePaneActive, !base { return combined?.rows.map { paint($0.cell, row: $0.alignmentRow, side: $0.base) } ?? [] }
        return alignment?.rows.enumerated().map { paint(base ? $0.element.base : $0.element.destination, row: $0.offset, side: base) } ?? []
    }
    func switchPaneMode(_ value: Bool) {
        guard !retired, !busy, !filtering, !confirmingQuit, !singleFileMode, value != onePaneMode else { return }
        requestProjectionChange(reason: "changing the view") { [self] in
            scrolls.removeValue(forKey: true)
            onePaneMode = value; loadedPaneMode = true
            comparisonDefaults.set(value, forKey: "TurtleGitMerge.OnePane")
        }
    }
    @Published private(set) var regexFilters = MergeRegexFilters.load()
    @Published private(set) var regexFilterName: String?
    @Published private(set) var filtering = false { didSet { if oldValue != filtering { resumeExternalReload() } } }
    var regexExecutable: URL?
    var engineConfiguration: SubversionMergeConfiguration?
    @Published private(set) var comparisonOptions = MergeComparisonOptions.load()
    @Published private(set) var palette = MergePalette.Context()
    var comparisonDefaults: UserDefaults = .standard {
        didSet { palette = MergePalette.Context(defaults: comparisonDefaults); generalPreferences = .load(from: comparisonDefaults); if document == nil { comparisonOptions = .load(from:comparisonDefaults); showMovedBlocks = MergeMovedBlock.enabled(defaults:comparisonDefaults)
            showToolbar = MergeEditorChrome.visible("Toolbar",defaults:comparisonDefaults)
            showStatusBar = MergeEditorChrome.visible("StatusBar",defaults:comparisonDefaults)
            editorPreferences = .load(from:comparisonDefaults); showLineNumbers = editorPreferences.showLineNumbers
            editorConfigEnabled = [true:editorPreferences.enableEditorConfig,false:editorPreferences.enableEditorConfig]
        } }
    }
    @Published private(set) var generalPreferences = MergeGeneralPreferences.load()
    private var pendingLoadNavigation = false
    var initialNavigationPending: Bool { pendingLoadNavigation || initialBlockGeneration != nil }
    private var initialBlockGeneration: Int?
    @Published private(set) var whitespaceDisplay = MergeWhitespaceDisplayPreferences.load()
    func setWhitespaceDisplay(_ value: MergeWhitespaceDisplayPreferences) {
        guard !busy, !confirmingQuit, !retired else { return }
        whitespaceDisplay = value; value.save(to: comparisonDefaults)
    }
    @Published private(set) var locatorPreferences = MergeLocatorPreferences.load()
    @Published private(set) var locatorViewport = MergeLocatorViewport()
    @Published private(set) var locatorHighlights = [MergeLocatorHighlights(), .init(), .init()]
    private var locatorHighlightsScheduled = false
    func refreshLocatorHighlights() {
        guard !retired, !locatorHighlightsScheduled else { return }
        locatorHighlightsScheduled = true
        Task { @MainActor [weak self] in
            guard let self else { return }; self.locatorHighlightsScheduled = false
            guard !self.retired else { return }
            let next: [MergeLocatorHighlights] = self.onePaneActive
                ? [.read(self.scrolls[false]), .init(), .init()]
                : [.read(self.scrolls[true]), .init(), .read(self.scrolls[false])]
            if self.locatorHighlights != next { self.locatorHighlights = next }
            self.refreshPaneStatus()
        }
    }
    var locatorMap: MergeLocatorMap {
        if onePaneActive { return MergeLocatorMap(columns: [displayCells(base: false).map(\.state), [], []]) }
        return MergeLocatorMap(columns: [displayCells(base: true).map(\.state), [], displayCells(base: false).map(\.state)])
    }
    func setLocatorPreferences(_ value: MergeLocatorPreferences) {
        guard !retired, !busy, !confirmingQuit else { return }
        locatorPreferences = value; value.save(to: comparisonDefaults)
    }
    func scrollLocator(to row: Int) {
        guard !retired, !busy, !filtering, !confirmingQuit else { return }
        lineWrapping.prepareForInput()
        for scroll in scrolls.values { MergeLocatorScrolling.scroll(scroll, to: row) }
        lineWrapping.recordViewportIntent(); refreshLocatorViewport()
    }
    func invalidateLineRulers() { for scroll in scrolls.values { scroll.verticalRulerView?.needsDisplay = true } }
    func refreshLocatorViewport() {
        guard !retired, !lineWrapping.isGeometryPending else { return }
        let value = MergeLocatorScrolling.viewport(onePaneActive ? scrolls[false] : scrolls[true] ?? scrolls[false])
        if value != locatorViewport { locatorViewport = value }
    }
    var commentProfileURL = MergeCommentProfileFile.url
    private var commentProfiles = MergeCommentProfiles.bundled()
    private var reloadCommentProfiles = true
    private var commentTokens: MergeCommentTokens? {
        document.flatMap { commentProfiles.tokens(paths: [$0.base.path, $0.destination.path]) }
    }
    var supportsComments: Bool { commentTokens != nil }
    @Published private(set) var showMovedBlocks = MergeMovedBlock.enabled()
    @Published private(set) var movedBlockRecords: [MergeMovedBlock] = []
    var canChangeMovedBlocks: Bool { !retired && !busy && !filtering && !confirmingQuit && !singleFileMode && imageComparison == nil && alignment != nil }
    func setMovedBlocks(_ enabled: Bool) {
        guard canChangeMovedBlocks, enabled != showMovedBlocks else { return }
        requestProjectionChange { [self] in
            showMovedBlocks = enabled; comparisonDefaults.set(enabled,forKey:"TurtleGitMerge.ViewMovedBlocks")
        }
    }
    struct MovedRowLink {
        let targetBase: Bool, targetRow: Int, rows: Range<Int>, tooltip: String
    }
    private var retainedMoveLinks: [Bool:[Int:MovedRowLink]]?
    /// In-place edits keep view-record identities, as BaseView does. New records
    /// have no move marker; deleted records retire their links. History captures
    /// both directions with the exact matching display projection.
    private func remappedMoves(for edit: FileComparisonInPlaceEdit, base: Bool) -> [Bool:[Int:MovedRowLink]] {
        let oldCount = onePaneActive ? combined?.rows.count ?? 0 : alignment?.rows.count ?? 0
        let newCount = onePaneActive ? edit.combined?.rows.count ?? 0 : edit.alignment.rows.count
        let delta = newCount + edit.removedEmptyRows.count - oldCount
        let removed = Set(edit.removedEmptyRows)
        func map(_ row: Int, side: Bool) -> Int? {
            var next = row
            if onePaneActive || side == base {
                if edit.replacedRows.contains(row),row != edit.replacedRows.lowerBound { return nil }
                if row >= edit.replacedRows.upperBound { next += delta }
            } else if row >= edit.replacedRows.upperBound { next += max(0,delta) }
            guard !removed.contains(next) else { return nil }
            next -= edit.removedEmptyRows.filter { $0 < next }.count
            return (0..<newCount).contains(next) ? next : nil
        }
        var result: [Bool:[Int:MovedRowLink]] = [:]
        for side in onePaneActive ? [false] : [true,false] {
            for (row,link) in movedRowLinks(base:side) {
                guard let origin = map(row,side:side),let target = map(link.targetRow,side:link.targetBase) else { continue }
                result[side,default:[:]][origin] = .init(targetBase:link.targetBase,targetRow:target,rows:target..<(target + 1),tooltip:link.tooltip)
            }
        }
        // Rebuild the destination's contiguous marked run after insertion or
        // deletion. An inserted unmarked row divides that selection, as source.
        for side in Array(result.keys) {
            for (row,link) in result[side] ?? [:] {
                let peers = result[link.targetBase] ?? [:]
                var first = link.targetRow,last = first
                while peers[first - 1] != nil { first -= 1 }
                while peers[last + 1] != nil { last += 1 }
                result[side]?[row] = .init(targetBase:link.targetBase,targetRow:link.targetRow,rows:first..<(last + 1),tooltip:link.tooltip)
            }
        }
        return result
    }
    func movedRowLinks(base: Bool) -> [Int:MovedRowLink] {
        guard !retired, !filtering, showMovedBlocks, let alignment, !movedBlockRecords.isEmpty else { return [:] }
        if let retainedMoveLinks { return retainedMoveLinks[base] ?? [:] }
        var left: [Int:Int] = [:], right: [Int:Int] = [:]
        if onePaneActive {
            for (index,row) in (combined?.rows ?? []).enumerated() {
                let cell = row.base ? alignment.rows[row.alignmentRow].base : alignment.rows[row.alignmentRow].destination
                if let number = cell.lineNumber { if row.base { left[number - 1] = index } else { right[number - 1] = index } }
            }
        } else {
            for (index,row) in alignment.rows.enumerated() {
                if let number = row.base.lineNumber { left[number - 1] = index }
                if let number = row.destination.lineNumber { right[number - 1] = index }
            }
        }
        var result: [Int:MovedRowLink] = [:]
        for block in movedBlockRecords {
            let a = block.base.compactMap { left[$0] }, b = block.mine.compactMap { right[$0] }
            guard let af = a.min(),let al = a.max(),let bf = b.min(),let bl = b.max() else { continue }
            if base || onePaneActive {
                for (offset,i) in block.base.enumerated() { if let row = left[i] { result[row] = .init(targetBase:false,targetRow:right[block.mine.lowerBound + offset] ?? bf,rows:bf..<(bl + 1),tooltip:"Moved to line \(block.mine.lowerBound + offset + 1)") } }
            }
            if !base || onePaneActive {
                for (offset,j) in block.mine.enumerated() { if let row = right[j] { result[row] = .init(targetBase:!onePaneActive,targetRow:left[block.base.lowerBound + offset] ?? af,rows:af..<(al + 1),tooltip:"Moved from line \(block.base.lowerBound + offset + 1)") } }
            }
        }
        return result
    }
    func followMovedBlock(row: Int, base: Bool, generation: Int) {
        guard generation == alignmentGeneration, contextCommandsAllowed, !filtering,
              let link = movedRowLinks(base:base)[row],let view = scrolls[link.targetBase]?.documentView as? FileComparisonTextView else { return }
        let cells = displayCells(base:link.targetBase)
        guard link.rows.lowerBound >= 0, link.rows.upperBound <= cells.count else { return }
        view.beginUserNavigation();clearNavigationBlockSelection(clearTextSelections:true)
        let start = cells.prefix(link.rows.lowerBound).reduce(0) { $0 + $1.displayText.utf16.count + 1 }
        let length = cells[link.rows].reduce(0) { $0 + $1.displayText.utf16.count + 1 } - 1
        let range = NSRange(location:start,length:max(0,length))
        guard NSMaxRange(range) <= view.string.utf16.count else { return }
        selectingDifferenceBlock = true
        defer { selectingDifferenceBlock = false; lineWrapping.recordViewportIntent() }
        view.foldLayout.reveal(selection:range,in:view,includeMarker:true)
        activatePane(base:link.targetBase);view.window?.makeFirstResponder(view)
        view.blockSelection.install(range,caret:start,in:view);view.blockSelection.centerCaret(in:view)
        updateSelection(view.selectedRange(),cells:cells)
    }
    func setComparisonOptions(_ value: MergeComparisonOptions) {
        guard value != comparisonOptions else { return }
        requestProjectionChange { [self] in comparisonOptions = value; value.save(to:comparisonDefaults) }
    }
    private final class ProjectionChange {
        enum Answer { case save([Bool]), discard, cancel }
        let change: () -> Void
        let preservingProjection:Bool
        let didSave:()->Void
        var question: NSAlert?
        var answers: [Answer] = []
        var answered = false
        var sheetObserver: NSObjectProtocol?
        init(_ change: @escaping () -> Void,preservingProjection:Bool=false,didSave:@escaping ()->Void = {}) { self.change = change;self.preservingProjection=preservingProjection;self.didSave=didSave }
    }
    private var projectionChange: ProjectionChange? {didSet{synchronizeNativeEditors()}}
    private(set) static var activeProjectionChoices = 0
    var presentProjectionQuestion: (NSAlert, NSWindow, @escaping (NSApplication.ModalResponse) -> Void) -> Void = { alert,owner,answer in alert.beginSheetModal(for:owner,completionHandler:answer) }
    private func finishProjectionChange(_ request: ProjectionChange) {
        guard projectionChange === request else { return }
        if let observer = request.sheetObserver { NotificationCenter.default.removeObserver(observer); request.sheetObserver = nil }
        projectionChange = nil; confirmingQuit = false; Self.activeProjectionChoices -= 1
        resumeExternalReload()
        if let question = request.question {
            if let owner = question.window.sheetParent { owner.endSheet(question.window) }
            question.window.orderOut(nil); request.question = nil
        }
    }
    private func applyProjectionChange(_ request: ProjectionChange) {
        guard !retired, projectionChange === request else { return }
        finishProjectionChange(request); request.change()
        if request.preservingProjection {return}
        regexCancellation?.cancel(); regexCancellation = nil; filtering = false
        cancelDeferredNavigation(); alignmentGeneration += 1; resetHistory()
        load(discardingDraft:true)
    }
    private func requestProjectionChange(reason: String = "changing comparison options", detail: String = "Changing comparison options reloads the files and clears Undo history.", preservingProjection:Bool=false, afterSave:@escaping ()->Void = {}, _ change: @escaping () -> Void) {
        guard !retired, !busy, !confirmingQuit, !hasPendingEditorChoice, window?.attachedSheet == nil else { return }
        guard document != nil else { change(); return }
        let request = ProjectionChange(change,preservingProjection:preservingProjection,didSave:afterSave)
        projectionChange = request; Self.activeProjectionChoices += 1
        guard dirty else { applyProjectionChange(request); return }
        guard let window else { finishProjectionChange(request); return }
        confirmingQuit = true
        let alert = NSAlert(); alert.alertStyle = .warning
        alert.messageText = "Save changes to “" + unsavedFilesDescription + "” before " + reason + "?"
        alert.informativeText = detail + " Any pane you do not save will be reloaded from disk."
        let sides = saveAllSides
        let choices: [(String,ProjectionChange.Answer)] = sides.count > 1
            ? [("Save left pane",.save([true])),("Save right pane",.save([false])),("Save both panes",.save(sides)),("Don’t Save",.discard),("Cancel",.cancel)]
            : [("Save",.save(sides)),("Don’t Save",.discard),("Cancel",.cancel)]
        request.answers = choices.map { $0.1 }
        for (title,_) in choices { alert.addButton(withTitle:title).keyEquivalent = title == "Cancel" ? "\u{1b}" : "" }
        let defaultButton = alert.buttons[sides.count > 1 ? 2 : 0]
        defaultButton.keyEquivalent = "\r"; alert.window.defaultButtonCell = defaultButton.cell as? NSButtonCell
        request.question = alert
        presentProjectionQuestion(alert,window) { [weak self, weak request] answer in
            guard let self, let request, !self.retired, self.projectionChange === request, !request.answered else { return }
            request.answered = true
            if let question = request.question {
                if let parent = question.window.sheetParent { parent.endSheet(question.window) }
                question.window.orderOut(nil); request.question = nil
            }
            self.resumeProjectionAnswer(request, answer: answer)
        }
    }
    private func resumeProjectionAnswer(_ request: ProjectionChange, answer: NSApplication.ModalResponse) {
        guard !retired, projectionChange === request else { return }
        if let window, window.attachedSheet != nil {
            guard request.sheetObserver == nil else { return }
            request.sheetObserver = NotificationCenter.default.addObserver(forName: NSWindow.didEndSheetNotification, object: window, queue: .main) { [weak self, weak request] _ in
                Task { @MainActor in
                    guard let self, let request, self.projectionChange === request else { return }
                    if let observer = request.sheetObserver { NotificationCenter.default.removeObserver(observer); request.sheetObserver = nil }
                    self.resumeProjectionAnswer(request, answer: answer)
                }
            }
            return
        }
        let index = answer.rawValue - NSApplication.ModalResponse.alertFirstButtonReturn.rawValue
        switch request.answers.indices.contains(index) ? request.answers[index] : .cancel {
        case .save(let sides):
            save(sides:sides,ownerInitiated:true) { [weak self, weak request] saved in
                guard let self, let request, self.projectionChange === request else { return }
                if saved { request.didSave();self.applyProjectionChange(request) } else { self.finishProjectionChange(request) }
            }
        case .discard: applyProjectionChange(request)
        default: finishProjectionChange(request)
        }
    }
    struct AlignmentSelection { let id = UUID(); let sourceRange: NSRange; var scroll = false }
    @Published var alignmentSelections: [Bool: AlignmentSelection] = [:]
    var regexDefaults: UserDefaults = .standard
    private var regexCancellation: OperationCancellation?
    private var regexList: MergeRegexFilterListController?
    func refreshRegexFilters() {
        guard !retired else { return }
        let incoming = MergeRegexFilters.load(defaults:regexDefaults)
        let old = regexFilters.first { MergeRegexFilters.sameName($0.name,regexFilterName) }, next = incoming.first { MergeRegexFilters.sameName($0.name,regexFilterName) }
        if regexFilterName == nil || old == next { regexFilters = incoming; return }
        requestProjectionChange { [self] in regexFilters = incoming; if next == nil { regexFilterName = nil } }
    }
    func selectRegexFilter(_ name: String?) {
        guard !MergeRegexFilters.sameName(name,regexFilterName), name == nil || regexFilters.contains(where: { MergeRegexFilters.sameName($0.name,name) }) else { return }
        requestProjectionChange { [self] in regexFilterName = name; difference = -1 }
    }
    private func rebuildFilterAlignment() {
        let previous = alignment; rebuildAlignment()
        if let previous, let alignment {
            drafts?.remapAnnotations(from: previous, to: alignment, base: true)
            drafts?.remapAnnotations(from: previous, to: alignment, base: false)
        }
    }
    func manageRegexFilters() {
        guard !busy, !confirmingQuit, !retired else { return }
        if let regexList { regexList.showWindow(nil); regexList.window?.makeKeyAndOrderFront(nil); return }
        let controller = MergeRegexFilterListController(defaults: regexDefaults); controller.executable = regexExecutable
        controller.onClosed = { [weak self] in self?.regexList = nil; self?.refreshRegexFilters(); self?.resumeExternalReload() }
        regexList = controller; controller.showWindow(nil); controller.window?.makeKeyAndOrderFront(nil)
    }
    private var loadSession: FileListComparisonSession?
    private var closeAfterLoad = false
    @Published var busy = false { didSet { synchronizeNativeEditors(installPresentation:!busy);if oldValue != busy { paneTabEpoch = UUID(); resumeExternalReload() } } }
    private var editorInteractionEpoch=UUID()
    @Published var confirmingQuit = false { didSet {
        if oldValue != confirmingQuit {editorInteractionEpoch=UUID();paneTabEpoch=UUID();if confirmingQuit {cancelOutput();formatPrompt?.cancel()};resumeExternalReload()}
        synchronizeNativeEditors()
    } }
    @Published var error: String?
    @Published var difference = -1
    @Published var showLineNumbers = MergeEditorPreferences.load().showLineNumbers
    @Published private(set) var wrapLines = UserDefaults.standard.bool(forKey: "TurtleGitMerge.WrapLines")
    let lineWrapping = MergeLineWrapping()
    func setWrapLines(_ value: Bool) {
        guard !retired, !busy, !confirmingQuit else { return }
        wrapLines = value; comparisonDefaults.set(value, forKey: "TurtleGitMerge.WrapLines")
    }
    @Published var showLineDiffBar = UserDefaults.standard.object(forKey: "TurtleGitMerge.LineDiff") == nil || UserDefaults.standard.bool(forKey: "TurtleGitMerge.LineDiff") {
        didSet { comparisonDefaults.set(showLineDiffBar, forKey: "TurtleGitMerge.LineDiff") }
    }
    @Published private(set) var previewRow: Int?
    @Published private(set) var previewHorizontalOffsets: [Bool: CGFloat] = [:]
    var lineDiffRow: FileComparisonRow? {
        guard !retired, !singleFileMode, !onePaneActive, !filtering, let index = previewRow,
              let alignment, alignment.rows.indices.contains(index) else { return nil }
        return alignment.rows[index]
    }
    func previewLine(atRow index: Int?) {
        guard !retired, !singleFileMode, !onePaneActive, !filtering, let index, let alignment,
              alignment.rows.indices.contains(index) else { if previewRow != nil { previewRow = nil }; return }
        if previewRow != index { previewRow = index }
    }
    @Published var showInlineDiff = true
    @Published var inlineWordDiff = false
    func setInlineDiff(_ value: Bool) {
        guard !retired, !busy, !filtering, !confirmingQuit, !singleFileMode else { return }
        showInlineDiff = value; MergeInlinePresentation.saveEnabled(value, to: comparisonDefaults)
    }
    func setInlineWordDiff(_ value: Bool) {
        guard !retired, !busy, !filtering, !confirmingQuit, showInlineDiff, !singleFileMode else { return }
        inlineWordDiff = value
    }
    func canNavigateInline(forward: Bool) -> Bool {
        (scrolls[activeBase]?.documentView as? MergeInlineNavigationProviding)?.canNavigateInline(forward: forward) == true
    }
    func navigateInline(forward: Bool) {
        (scrolls[activeBase]?.documentView as? MergeInlineNavigationProviding)?.navigateInline(forward: forward)
    }

    @Published var editorPreferences = MergeEditorPreferences.load()
    @Published var tabWidths: [Bool: Int] = [:]
    @Published var spacePanes: [Bool: Bool] = [:]
    @Published var smartTabPanes: [Bool: Bool] = [:]
    @Published var editorConfigEnabled: [Bool: Bool] = {
        let enabled = MergeEditorPreferences.load().enableEditorConfig
        return [true: enabled, false: enabled]
    }()
    @Published var editorConfigLoaded: [Bool: Bool] = [:]
    @Published var editorConfigLoading: Set<Bool> = []
    private var editorConfigRequests: [Bool: UUID] = [:]
    func setEditorConfig(_ enabled: Bool, base: Bool, readGroup: UUID = UUID()) {
        guard let document, !retired, !confirmingQuit else { return }
        editorConfigReads.removeValue(forKey:base)?.cancel()
        let content = base ? document.base : document.destination
        let reflectedName = mergeToolReflectedName(base: base)
        let request = UUID(); editorConfigRequests[base] = request; paneTabEpoch = UUID()
        editorConfigEnabled[base] = enabled
        if enabled { editorConfigLoaded[base] = false }
        tabWidths[base] = editorPreferences.tabWidth
        spacePanes[base] = editorPreferences.useSpaces
        smartTabPanes[base] = editorPreferences.smartTab
        editorConfigLoading.remove(base)
        // Repository byte names are not paths into the current checkout.
        guard enabled,!content.path.contains("\0") else { return }
        let read = makeEditorConfigRead(); editorConfigReads[base] = read
        editorConfigLoading.insert(base)
        let permissions = openPermissions; ownedMergeOperations += 1
        Task {
            defer { ownedMergeOperations -= 1 }
            let resolved: Result<MergeEditorConfigProperties?,Error>
            do {
                let file = try MergeEditorConfigPath.fileURL(actualPath: content.path, reflectedName: reflectedName, root: snapshot.root)
                resolved = .success(try await editorConfigAccess.read(read, file: file, permissions: permissions, window: window, group: readGroup))
            } catch { resolved = .failure(error) }
            guard !retired, editorConfigRequests[base] == request else { return }
            editorConfigLoading.remove(base); editorConfigReads.removeValue(forKey:base); paneTabEpoch = UUID()
            switch resolved {
            case .success(let values):
                guard let values else { return }
                editorConfigLoaded[base] = values.loaded
                let settings = values.applying(to: editorPreferences)
                tabWidths[base] = settings.tabWidth; spacePanes[base] = settings.useSpaces
            case .failure(let failure): if !read.cancellation.isCancelled { error = failure.localizedDescription }
            }
        }
    }
    private var paneTabEpoch = UUID()
    private var editorConfigReads: [Bool:MergeEditorConfigRead] = [:]
    private let editorConfigAccess = MergeEditorConfigAccess()
    var makeEditorConfigRead: () -> MergeEditorConfigRead = { MergeEditorConfigRead() }
    func captureTabCommand(base:Bool) -> MergePaneTabCommand {
        .init(epoch:paneTabEpoch,writable:canTransfer(toBase:base) && !retired && window?.attachedSheet == nil && !editorConfigLoading.contains(base),editorConfigLoaded:editorConfigLoaded[base] == true)
    }
    func applyTabCommand(_ command:MergePaneTabCommand,base:Bool,action:MergePaneTabCommand.Action) {
        guard command.epoch == paneTabEpoch, command.writable, captureTabCommand(base:base).writable else { return }
        switch action {
        case .width(let width): guard [1,2,4,8].contains(width) else { return }; tabWidths[base] = width
        case .spaces(let value): spacePanes[base] = value
        case .smart(let value): smartTabPanes[base] = value
        case .editorConfig(let value): guard command.editorConfigLoaded,editorConfigLoaded[base] == true else { return }; setEditorConfig(value,base:base)
        }
        paneTabEpoch = UUID()
    }
    private func cancelEditorConfigReads() {
        paneTabEpoch = UUID(); editorConfigRequests = [:]
        for read in editorConfigReads.values { read.cancel() }
        editorConfigReads.removeAll(); editorConfigLoading.removeAll()
    }
    private func reloadEditorConfig() {
        let group = UUID()
        for base in editorConfigEnabled.keys where editorConfigEnabled[base] == true { setEditorConfig(true, base: base, readGroup: group) }
    }

    func tabWidth(base: Bool) -> Int { tabWidths[base] ?? editorPreferences.tabWidth }
    func useSpaces(base: Bool) -> Bool { spacePanes[base] ?? editorPreferences.useSpaces }
    func smartTab(base: Bool) -> Bool { smartTabPanes[base] ?? editorPreferences.smartTab }
    var legacyEncoding:ComparisonTextEncoding { .legacyEncoding(from:comparisonDefaults) }
    func refreshPreferences() {
        guard !retired else { return }
        palette = MergePalette.Context(defaults: comparisonDefaults)
        paneTabEpoch = UUID()
        let general = MergeGeneralPreferences.load(from: comparisonDefaults)
        if general != generalPreferences { generalPreferences = general; inlineCache = [:] }
        if !singleFileMode { showInlineDiff = MergeInlinePresentation.defaultEnabled(from: comparisonDefaults) }
        showLineDiffBar = comparisonDefaults.object(forKey: "TurtleGitMerge.LineDiff") == nil || comparisonDefaults.bool(forKey: "TurtleGitMerge.LineDiff")
        wrapLines = comparisonDefaults.bool(forKey: "TurtleGitMerge.WrapLines")
        locatorPreferences = .load(from: comparisonDefaults)
        whitespaceDisplay = .load(from: comparisonDefaults)
        let options = MergeComparisonOptions.load(from: comparisonDefaults)
        if options != comparisonOptions { setComparisonOptions(options) }
        let next = MergeEditorPreferences.load(from: comparisonDefaults)
        if next.tabWidth != editorPreferences.tabWidth || next.useSpaces != editorPreferences.useSpaces || next.smartTab != editorPreferences.smartTab {
            tabWidths = [:]; spacePanes = [:]; smartTabPanes = [:]
            editorPreferences = next
            reloadEditorConfig()
        }
        editorPreferences = next; showLineNumbers = next.showLineNumbers
    }
    @Published private var drafts: FileComparisonDrafts?
    @Published private(set) var activeBase = false {didSet{synchronizeNativeEditors()}}
    @Published private var preferredSeparateEditorBase: Bool?
    private var usesSeparateEditorLayout: Bool {
        comparisonDefaults.bool(forKey: "TurtleGit.Comparison.CurvedInterface") &&
            window?.delegate is FileComparisonWindowController && !singleFileMode && !onePaneActive
    }
    var separateEditorBase: Bool? {
        guard usesSeparateEditorLayout, alignment != nil else { return nil }
        return [preferredSeparateEditorBase ?? false, !(preferredSeparateEditorBase ?? false)].first { side in
            canEdit(base: side) && drafts?.editingEnabled(base: side) == true
        }
    }
    func setSeparateEditor(_ side: Bool?) {
        guard contextCommandsAllowed, usesSeparateEditorLayout, alignment != nil else { return }
        if let side {
            guard canEdit(base: side) else { return }
            preferredSeparateEditorBase = side
            activatePane(base: side)
            editingEnabled = true
        } else {
            drafts?.setEditing(false, base: true)
            drafts?.setEditing(false, base: false)
            preferredSeparateEditorBase = nil
            synchronizeNativeEditors()
        }
    }
    var editingEnabled: Bool {
        get { mutablePane(activeBase) && !retired && drafts?.editingEnabled(base: activeBase) == true }
        set { guard mutablePane(activeBase), !retired, !busy, !hasPendingEditorChoice, !confirmingQuit else { return }; drafts?.setEditing(newValue, base: activeBase);synchronizeNativeEditors() }
    }
    func canEdit(base: Bool) -> Bool { mutablePane(base) && !retired && drafts?.canEdit(base: base) == true }
    func draftText(base: Bool) -> String { drafts?.text(base: base) ?? "" }
    func updateDraft(_ text: String, base: Bool) {
        guard mutablePane(base), !retired, !hasPendingEditorChoice || updatingSaveDecision else { return }
        do { try drafts?.update(text: text, base: base) } catch { self.error = error.localizedDescription }
    }
    func updateAnnotations(_ value: FileComparisonEditing.Annotations, base: Bool) { guard !mergeToolReadOnly, !retired, !hasPendingEditorChoice || updatingSaveDecision else { return }; drafts?.update(annotations: value, base: base) }
    func recordTypingEdit(base: Bool) { guard !mergeToolReadOnly else { return }; drafts?.setEditRevision(UUID(),base:base) }
    @Published var canUndo = false
    @Published var canRedo = false
    @Published var selectedRows: Range<Int>?
    private(set) var alignmentGeneration = 0
    private struct InlineResult { let value: MergeInlineComparison? }
    private var inlineCache: [Int: InlineResult] = [:]
    private var inlineNavigationCache: [Int: InlineResult] = [:]
    private var inlineGeneration = -1
    private var cachedWordMode = false
    private var cachedInlineMaximum = -1
    func inlineDifference(_ index: Int, force: Bool = false) -> MergeInlineComparison? {
        guard !filtering, (showInlineDiff || force), let alignment, alignment.rows.indices.contains(index), alignment.rows[index].changed else { return nil }
        if inlineGeneration != alignmentGeneration || cachedWordMode != inlineWordDiff || cachedInlineMaximum != generalPreferences.maximumInlineLength {
            inlineCache = [:]; inlineNavigationCache = [:]; inlineGeneration = alignmentGeneration; cachedWordMode = inlineWordDiff; cachedInlineMaximum = generalPreferences.maximumInlineLength
        }
        if let cached = inlineCache[index] { return cached.value }
        let row = alignment.rows[index]
        guard min(row.base.displayText.utf16.count, row.destination.displayText.utf16.count) <= generalPreferences.maximumInlineLength else { return nil }
        let value = row.base.lineNumber != nil && row.destination.lineNumber != nil ? MergeInlineComparison(base: row.base.displayText, destination: row.destination.displayText, word: inlineWordDiff, maximumLength: generalPreferences.maximumInlineLength) : nil
        inlineCache[index] = InlineResult(value: value); return value
    }
    func inlineNavigationDifference(_ row: Int) -> MergeInlineComparison? {
        guard !retired, !busy, !filtering, !confirmingQuit, showInlineDiff, !onePaneActive,
              let alignment, alignment.rows.indices.contains(row) else { return nil }
        if inlineGeneration != alignmentGeneration || cachedWordMode != inlineWordDiff || cachedInlineMaximum != generalPreferences.maximumInlineLength {
            inlineCache = [:]; inlineNavigationCache = [:]; inlineGeneration = alignmentGeneration; cachedWordMode = inlineWordDiff; cachedInlineMaximum = generalPreferences.maximumInlineLength
        }
        if let cached = inlineNavigationCache[row] { return cached.value }
        let pair = alignment.rows[row]
        // Source navigation does not use the painting cutoff. Retain the native
        // upper input bound while permitting navigation beyond a smaller saved
        // painting limit. The current-line similarity gate still applies.
        let value = MergeInlineComparison(base: pair.base.displayText, destination: pair.destination.displayText,
                                          word: inlineWordDiff, maximumLength: 100_000)
        inlineNavigationCache[row] = InlineResult(value: value); return value
    }
    weak var window: NSWindow?
    func undo() {
        synchronizeNativeEditors(installPresentation:true)
        guard documentHistoryActionsAllowed, comparisonHistory.canUndo else { return }
        comparisonHistory.undo(); updateHistoryState()
    }
    func redo() {
        synchronizeNativeEditors(installPresentation:true)
        guard documentHistoryActionsAllowed, comparisonHistory.canRedo else { return }
        comparisonHistory.redo(); updateHistoryState()
    }
    // Undo can supersede an edit's pending comparison request. Restoring its
    // presentation cancels that request and fences any late engine result.
    var documentHistoryActionsAllowed: Bool {
        !mergeToolReadOnly && !retired && !busy && !hasPendingEditorChoice && !confirmingQuit && window?.attachedSheet==nil
    }
    // Native commands still require the current mounted presentation. Document
    // history also runs between pane teardown and replacement; its saved caret
    // remains pending until a new owned viewport can consume it.
    var historyActionsAllowed: Bool {
        guard documentHistoryActionsAllowed else{return false}
        return !requiresNativeEditors || scrolls.values.contains{scroll in
            guard let view=scroll.documentView as? FileComparisonTextView else{return false}
            return ownsNativeEditor(view) && view.nativePresentationEpoch==nativePresentationEpoch
        }
    }
    var canTransfer: Bool { canTransfer(toBase: activeBase) }
    func canTransfer(toBase base: Bool) -> Bool { mutablePane(base) && drafts?.editingEnabled(base: base) == true && (!usesSeparateEditorLayout || separateEditorBase == base) && alignment != nil && !busy && !hasPendingEditorChoice && !confirmingQuit && !filtering && (!requiresNativeEditors || nativeCommandPaneAvailable(base:base)) }
    var copyCommandsAllowed: Bool { !retired }
    var contextCommandsAllowed: Bool { !retired && !busy && !hasPendingEditorChoice && !confirmingQuit && window?.attachedSheet == nil }
    var oppositeViewCommandsAllowed: Bool { !onePaneActive && contextCommandsAllowed }
    var transferRows: Range<Int>? { selectedRows }
    func useOtherBlock(_ choice: FileComparisonEditing.BlockChoice = .other, targetBase: Bool? = nil) {
        let base = targetBase ?? activeBase
        guard let rows = transferRows else { return }
        transferBlock(rows, choice: choice, toBase: base)
    }
    fileprivate func transferSeparateBlock(_ rows: Range<Int>, toBase base: Bool, from editor: FileComparisonTextView, epoch: UUID) {
        guard contextCommandsAllowed, separateEditorBase == base, editor.separateEditor,
              editor.baseSide == base, ownsNativeEditor(editor),
              editor.nativePresentationEpoch == epoch, nativePresentationEpoch == epoch,
              alignment?.differences.contains(rows) == true else { return }
        activatePane(base: base)
        transferBlock(rows, choice: .other, toBase: base)
    }
    private func transferBlock(_ rows: Range<Int>, choice: FileComparisonEditing.BlockChoice, toBase base: Bool) {
        guard !onePaneActive, canTransfer(toBase: base), let alignment else { return }
        do { let edit = try FileComparisonEditing.takingOtherRows(alignment, rows: rows, targetBase: base, choice: choice); editingActions(for: base)?.replace(edit.text, edit.caret, choice == .other ? rows : nil) }
        catch { self.error = error.localizedDescription }
    }
    func useOtherFile(targetBase: Bool? = nil) {
        let base = targetBase ?? activeBase
        guard !onePaneActive, canTransfer(toBase: base), let alignment else { return }
        if alignment.rows.isEmpty { editingActions(for: base)?.replace("", 0, nil); return }
        do { let edit = try FileComparisonEditing.takingOtherRows(alignment, rows: alignment.rows.indices, targetBase: base); editingActions(for: base)?.replace(edit.text, 0, alignment.rows.indices) }
        catch { self.error = error.localizedDescription }
    }
    func markBlock(_ marked: Bool, targetBase: Bool? = nil) {
        let base = targetBase ?? activeBase
        guard !onePaneActive, canTransfer(toBase: base), let rows = transferRows else { return }
        var value = annotations(base: base)
        if marked { value.marked.formUnion(rows) } else { value.marked.subtract(rows) }
        editingActions(for: base)?.annotate(value)
    }
    func leaveOnlyMarked(targetBase: Bool? = nil) {
        let base = targetBase ?? activeBase
        guard !onePaneActive, canTransfer(toBase: base), let alignment else { return }
        do { editingActions(for: base)?.keep(try FileComparisonEditing.leavingOnlyMarked(alignment, targetBase: base, annotations: annotations(base: base))) }
        catch { self.error = error.localizedDescription }
    }
    func encoding(base: Bool) -> ComparisonTextEncoding? { drafts?.encoding(base: base) }
    private var formatRequest: UUID? {didSet{synchronizeNativeEditors()}}
    var hasPendingEditorChoice: Bool { exporting || formatRequest != nil || paneSave != nil || projectionChange != nil || externalReload?.blocksCommands == true }
    var chooseFormat: ((NSWindow, String, MergeFormatSelection) async -> MergeFormatSelection?)?
    private var formatPrompt: MergeFormatPrompt?
    func showFormatDialog(base: Bool) {
        guard canTransfer(toBase: base), let window, window.attachedSheet == nil,
              let originalEncoding = encoding(base: base) else { return }
        let original = draftText(base: base), request = UUID(), generation = alignmentGeneration,interaction=editorInteractionEpoch
        let permissions = openPermissions
        formatRequest = request; Self.activePaneExports += 1; onExportStateChanged()
        Task {
            defer {
                withExtendedLifetime(permissions) {}
                Self.activePaneExports -= 1
                if formatRequest == request { formatRequest = nil; formatPrompt = nil; onExportStateChanged() }
            }
            guard !retired, formatRequest == request, self.window === window else { return }
            let initial = MergeFormatSelection.initial(encoding: originalEncoding, text: original)
            let choice: MergeFormatSelection?
            if let chooseFormat { choice = await chooseFormat(window, base ? "Base" : "Mine", initial) }
            else {
                let prompt = MergeFormatPrompt(pane: base ? "Base" : "Mine", selection: initial,legacyEncoding:legacyEncoding); formatPrompt = prompt
                choice = await prompt.choose(window: window)
            }
            guard let choice,
                  !retired,!confirmingQuit,editorInteractionEpoch==interaction,formatRequest == request, alignmentGeneration == generation, self.window === window, window.attachedSheet == nil,
                  draftText(base: base).utf8.elementsEqual(original.utf8), encoding(base: base) == originalEncoding else { return }
            // Release this chooser's lock before applying its captured result.
            formatRequest = nil; formatPrompt = nil; onExportStateChanged()
            guard canTransfer(toBase: base) else { return }
            do {
                let converted = try choice.applying(to: original)
                applyOutputFormat(text:converted,encoding:choice.encoding,base:base,actionName:"Change file format")
            } catch { self.error = error.localizedDescription }
        }
    }
    func changeEncoding(_ value: ComparisonTextEncoding, base: Bool) {
        guard canTransfer(toBase: base) else { return }
        do {
            _ = try value.encode(draftText(base:base))
            applyOutputFormat(text:draftText(base:base),encoding:value,base:base,actionName:"Change encoding")
        } catch { self.error = error.localizedDescription }
    }
    private func applyOutputFormat(text:String,encoding:ComparisonTextEncoding,base:Bool,actionName:String) {
        if let action=editingActions(for:base)?.format {action(text,encoding,actionName);return}
        guard !requiresNativeEditors,canTransfer(toBase:base),!text.utf8.elementsEqual(draftText(base:base).utf8) || encoding != self.encoding(base:base) else{return}
        do {
            _ = try encoding.encode(text)
            comparisonHistory.beginUndoGrouping();defer{comparisonHistory.endUndoGrouping();updateHistoryState()}
            registerEditingHistory(base:base,fallbackCaret:0);comparisonHistory.setActionName(actionName)
            try drafts?.update(text:text,base:base);try drafts?.setEncoding(encoding,base:base);rebuildAlignment()
        } catch {self.error=error.localizedDescription}
    }
    fileprivate func setEditingEncoding(_ value:ComparisonTextEncoding,base:Bool)throws {try drafts?.setEncoding(value,base:base)}
    func changeWhitespace(_ command: MergeWhitespaceCommand, base: Bool) {
        guard canTransfer(toBase: base) else { return }
        let text = MergeWhitespace.applying(command, to: draftText(base: base), tabWidth: tabWidth(base: base))
        editingActions(for: base)?.replace(text, 0, nil)
    }
    func indent(_ range: NSRange, cells: [MergeSourceCell], base: Bool, remove: Bool) -> NSRange? {
        guard activeBase == base, canTransfer(toBase: base) else { return nil }
        do {
            if onePaneActive, !base, let combined {
                let expanded = try combined.editingSource(for: [range]), source = expanded.ranges[0]
                if let edit = MergeWhitespace.indentSelection(in: expanded.text, selection: source, tabWidth: tabWidth(base: false), useSpaces: useSpaces(base: false), smart: smartTab(base: false), remove: remove) {
                    let text = (expanded.text as NSString).replacingCharacters(in: edit.range, with: edit.replacement)
                    editingActions(for: false)?.type(text, edit.range.location + edit.replacement.utf16.count)
                    return NSRange(location: edit.range.location, length: edit.replacement.utf16.count)
                }
                guard !remove else { return nil }
                let remaining = (expanded.text as NSString).replacingCharacters(in: source, with: "")
                let inserted = MergeWhitespace.tabInsertion(in: remaining, utf16Offset: source.location, tabWidth: tabWidth(base: false), useSpaces: useSpaces(base: false), smart: smartTab(base: false))
                editingActions(for: false)?.type((remaining as NSString).replacingCharacters(in: NSRange(location: source.location, length: 0), with: inserted), source.location + inserted.utf16.count)
                return NSRange(location: source.location + inserted.utf16.count, length: 0)
            }
            guard let edit = try FileComparisonEditing.indentation(range, cells: cells, tabWidth: tabWidth(base: base), useSpaces: useSpaces(base: base), smart: smartTab(base: base), remove: remove) else { return nil }
            editingActions(for: base)?.type(edit.text, edit.selection.location)
            selectionRequest = nil
            return edit.selection
        } catch { self.error = error.localizedDescription; return nil }
    }
    func changeLineEnding(_ ending: MergeLineEnding, base: Bool) {
        guard canTransfer(toBase: base) else { return }
        editingActions(for: base)?.replace(MergeLineEndings.converting(draftText(base: base), to: ending), 0, nil)
    }
    func updateSelection(_ range: NSRange, cells: [MergeSourceCell]) {
        refreshPaneStatus()
        guard !retired, let alignment else { return }
        let active = scrolls[activeBase]?.documentView as? FileComparisonTextView
        let block = active?.mergeSelectedBlockRange
        var nextRows = block.flatMap { MergeBlockSelection.rows($0,cells:cells) }
            ?? (try? FileComparisonEditing.selectedRows(range,cells:cells))
        if !selectingDifferenceBlock, block == nil {
            for scroll in scrolls.values { if let view = scroll.documentView as? FileComparisonTextView { view.blockSelection.clear(in:view) } }
        }
        if onePaneActive, let selection = nextRows, let combined {
            let mapped = selection.compactMap { combined.rows.indices.contains($0) ? combined.rows[$0].alignmentRow : nil }
            nextRows = mapped.min().flatMap { start in mapped.max().map { start..<($0 + 1) } }
        }
        if selectedRows != nextRows { selectedRows = nextRows }
        previewLine(atRow: nextRows?.lowerBound)
        var cursor = 0, row = cells.count
        for (index, cell) in cells.enumerated() { cursor += (cell.displayText as NSString).length + 1; if range.location < cursor { row = index; break } }
        if onePaneActive, let combined, combined.rows.indices.contains(row) { row = combined.rows[row].alignmentRow }
        let index = alignment.differences.firstIndex { $0.contains(row) } ?? -1
        if difference != index { difference = index }
    }
    @Published private(set) var exporting = false { didSet { synchronizeNativeEditors(installPresentation:!exporting);onExportStateChanged() } }
    // Includes held output/format choices after their owner has retired.
    static private(set) var activePaneExports = 0
    var onExportStateChanged: () -> Void = {}
    private final class OutputRequest {
        let cancellation = OperationCancellation()
        let permissions: [RepositoryAccessLease]
        weak var panel: NSSavePanel?
        weak var window:NSWindow?
        let interaction:UUID
        init(permissions: [RepositoryAccessLease],window:NSWindow?,interaction:UUID) {self.permissions=permissions;self.window=window;self.interaction=interaction}
    }
    private var outputRequest: OutputRequest?
    var canSavePaneAs: Bool { !mergeToolReadOnly && canBeginOutput && document != nil }
    private var canBeginOutput: Bool { !retired && !busy && !hasPendingEditorChoice && !confirmingQuit && window?.attachedSheet == nil }
    private func beginOutput() -> OutputRequest? {
        guard canBeginOutput else { return nil }
        let request = OutputRequest(permissions:openPermissions,window:window,interaction:editorInteractionEpoch)
        outputRequest = request; Self.activePaneExports += 1; ownedMergeOperations += 1
        error = nil; exporting = true; busy = true
        return request
    }
    private func acceptsOutput(_ request: OutputRequest) -> Bool {
        !retired && !confirmingQuit && outputRequest === request && !request.cancellation.isCancelled && window === request.window && editorInteractionEpoch==request.interaction
    }
    private func finishOutput(_ request: OutputRequest) {
        Self.activePaneExports -= 1; ownedMergeOperations -= 1
        guard outputRequest === request else { return }
        outputRequest = nil; busy = false; exporting = false
        withExtendedLifetime(request.permissions) {}
    }
    func cancelOutput() {
        guard let request = outputRequest else { return }
        request.cancellation.cancel();saveFolderAccess.cancel()
        if let panel = request.panel {
            panel.sheetParent?.endSheet(panel, returnCode: .cancel)
            panel.orderOut(nil)
        }
    }
    private func chooseOutput(_ window: NSWindow, name: String, directory: URL, patch: Bool) async -> URL? {
        if outputRequest == nil, let paneSave, (try? ensurePaneSave(paneSave)) != nil {return await saveChoices.output(window:window,name:name,directory:directory)}
        guard let request = outputRequest, acceptsOutput(request), window.attachedSheet == nil else { return nil }
        let panel = NSSavePanel(); panel.nameFieldStringValue = name
        panel.canCreateDirectories = true; panel.directoryURL = directory
        if patch {
            panel.title = "Create unified diff file"; panel.prompt = "Save"
            panel.allowedContentTypes = [UTType(filenameExtension: "diff") ?? .plainText, UTType(filenameExtension: "patch") ?? .plainText]
        }
        request.panel = panel
        defer { request.panel = nil }
        let response = await withCheckedContinuation { continuation in
            panel.beginSheetModal(for: window) { continuation.resume(returning: $0) }
        }
        return response == .OK && acceptsOutput(request) ? panel.url : nil
    }
    lazy var chooseExportLocation: (NSWindow, String, URL) async -> URL? = { [weak self] window, name, directory in
        await self?.chooseOutput(window, name: name, directory: directory, patch: false)
    }
    func export(base: Bool) { writePane(base: base, rebind: false) }
    func saveAs(base: Bool) { writePane(base: base, rebind: true) }
    private func writePane(base: Bool, rebind: Bool) {
        guard !mergeToolReadOnly, canBeginOutput, let window, let document else { return }
        let content = base ? document.base : document.destination
        do {
            let selectedEncoding = drafts?.encoding(base: base) ?? content.encoding
            let bytes: Data
            if onePaneActive, !base, let combined, let selectedEncoding { bytes = try selectedEncoding.encode(combined.sourceSaveText) }
            else { bytes = try drafts?.exported(base: base) ?? content.bytes }
            let directory = paneTargets[base]?.url.deletingLastPathComponent() ?? (sourceSnapshotRoot == nil ? snapshot.root : FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first ?? FileManager.default.homeDirectoryForCurrentUser)
            let name:String
            if content.path.contains("\0"){name=try ComparisonPreviewInputName.leaf(for:content,other:base ? document.destination:document.base,side:base ? "base":"mine",fallbackExtension:"")}else{name=(content.path as NSString).lastPathComponent}
            let chooser = chooseExportLocation
            guard let request = beginOutput() else { return }
            Task {
                var writtenURLs: [URL] = []
                defer { acknowledgeExternalWrites(writtenURLs); finishOutput(request) }
                guard acceptsOutput(request), let url = await chooser(window, name, directory), acceptsOutput(request) else { return }
                let permission = RepositoryAccessLease(url: url)
                do {
                    guard !imageInputSeeds.contains(where:{$0.protects(url)}) else {throw FileComparisonEditFailure.unsupported}
                    if rebind, let sourceSnapshotRoot,
                       url.resolvingSymlinksInPath().standardizedFileURL.path.hasPrefix(sourceSnapshotRoot.path + "/") { throw FileComparisonEditFailure.unsupported }
                    guard try await authorizeWorkingReplacement(at:url,cancellation:request.cancellation),acceptsOutput(request) else {return}
                    try withExtendedLifetime(permission) { try MergePaneSaveAs.write(bytes,to:url) }
                    writtenURLs.append(url)
                    if rebind, acceptsOutput(request) {
                        let target = try SavedMergePane(url: url, writtenBytes: bytes, encoding: selectedEncoding)
                        if originalPaneDocument == nil { originalPaneDocument = document }
                        paneTargets[base] = target;inputEncodingOverrides.removeValue(forKey:storageSide(base));retainPermissions([permission])
                        self.document = document.replacingPane(base: base, content: target.content)
                        try drafts?.didSaveAs(target.content, base: base)
                        if base == mergeToolResultSide { pendingNewOutputAdd = nil }
                        if base == mergeToolResultSide, mergeToolInvocation != nil {
                            mergeToolOutput = try MergeToolOutputTarget(capturing: url); mergeToolDidSave = true; mergeToolSaveRequired = false
                            pendingNewOutputAdd = nil
                        }
                        updateHistoryState(); rebuildAlignment(); reloadEditorConfig()
                    }
                } catch { if acceptsOutput(request) { self.error = error.localizedDescription } }
            }
        } catch { self.error = error.localizedDescription }
    }
    var patchExecutable: URL?
    lazy var choosePatchLocation: (NSWindow, String, URL) async -> URL? = { [weak self] window, name, directory in
        await self?.chooseOutput(window, name: name, directory: directory, patch: true)
    }
    var canCreateUnifiedPatch: Bool { canBeginOutput && !singleFileMode && !onePaneActive && document != nil }
    func createUnifiedPatch() {
        guard canCreateUnifiedPatch, let document, let window, let request = beginOutput() else { return }
        let context = MergeUnifiedPatch.contextLines(from: comparisonDefaults)
        let generator = patchExecutable, directory = snapshot.root, chooser = choosePatchLocation
        let reflectedBase = mergeToolReflectedName(base: true), reflectedDestination = mergeToolReflectedName(base: false)
        func label(_ content: ComparisonFileContent) -> String {
            content.path.hasPrefix("/") ? (content.path as NSString).lastPathComponent : content.path
        }
        Task {
            defer { finishOutput(request) }
            do {
                let suggested:String
                if document.destination.path.contains("\0"){suggested=try ComparisonPreviewInputName.leaf(for:document.destination,other:document.base,side:"mine",fallbackExtension:"")+".diff"}else{suggested=label(document.destination)+".diff"}
                guard acceptsOutput(request), let target = await chooser(window, suggested, directory), acceptsOutput(request) else { return }
                let permission = RepositoryAccessLease(url: target)
                let executable = try generator ?? GitRuntime.executable()
                func savedContent(_ content: ComparisonFileContent) throws -> ComparisonFileContent {
                    guard content.revision == .workingTree, !content.isDeleted else { return content }
                    let file = content.path.hasPrefix("/") ? URL(fileURLWithPath: content.path) : directory.appendingPathComponent(content.path)
                    return try WorkingFileComparison.workingContent(at: file)
                }
                guard try await authorizeWorkingReplacement(at:target,cancellation:request.cancellation),acceptsOutput(request) else {return}
                let savedBase = try savedContent(document.base), savedDestination = try savedContent(document.destination)
                let generated = try await MergeUnifiedPatch.create(base: savedBase, destination: savedDestination,
                    baseLabel: label(document.base), destinationLabel: label(document.destination), contextLines: context,
                    executable: executable, cancellation: request.cancellation)
                let bytes = try await MergeReflectedPatch.rewrite(generated, baseReflectedName: reflectedBase, destinationReflectedName: reflectedDestination, executable: executable, cancellation: request.cancellation)
                guard acceptsOutput(request) else { return }
                try withExtendedLifetime(permission) { try bytes.write(to: target, options: .atomic) }
            } catch {
                if acceptsOutput(request) { self.error = error.localizedDescription }
            }
        }
    }
    var editableBase: Bool? { canEdit(base: activeBase) ? activeBase : nil }
    var editedFilePath: String { activeBase ? document?.base.path ?? path : document?.destination.path ?? path }
    var unsavedFilesDescription: String {
        if mergeToolSaveRequired, let output = mergeToolOutput { return output.url.path }
        let names = drafts?.dirtyPaths ?? []
        return names.isEmpty ? editedFilePath : names.joined(separator: "”, “")
    }
    var dirty: Bool { document != nil && !mergeToolReadOnly && (drafts?.dirtySides.isEmpty == false || mergeToolSaveRequired) }
    private var saveBase: Bool { separateEditorBase ?? activeBase }
    var activeDirty: Bool { !mergeToolReadOnly && (drafts?.isDirty(base: saveBase) == true || saveBase == mergeToolResultSide && (mergeToolSaveRequired || mergeToolNeedsOutput)) }
    func annotations(base: Bool) -> FileComparisonEditing.Annotations { drafts?.annotations(base: base) ?? .init() }
    struct EditorActions {
        var replace: (String, Int, Range<Int>?) -> Void
        var type: (String, Int) -> Void
        var annotate: (FileComparisonEditing.Annotations) -> Void
        var keep: (String) -> Void
        var resolveForSave: (String) -> Void
        var format: ((String, ComparisonTextEncoding, String) -> Void)? = nil
    }
    private var editorActions: [Bool: EditorActions] = [:]
    private var editorOwners: [Bool: ObjectIdentifier] = [:]
    var requiresNativeEditors=false
    private struct NativeEditorStamp:Equatable {let owner:ObjectIdentifier;let epoch:UUID;let eligible:Bool}
    private var nativeEditorStamps:[Bool:NativeEditorStamp]=[:]
    private var nativeEditorPublicationScheduled=false
    private func publishNativeEditorAvailability() {
        guard !nativeEditorPublicationScheduled else{return};nativeEditorPublicationScheduled=true
        DispatchQueue.main.async{[weak self] in guard let self else{return};self.nativeEditorPublicationScheduled=false;if !self.retired{self.objectWillChange.send()}}
    }
    fileprivate func nativeEditorDidUpdate(_ view:FileComparisonTextView) {
        let stamp=NativeEditorStamp(owner:ObjectIdentifier(view),epoch:nativePresentationEpoch,eligible:ownsNativeEditor(view) && view.nativePresentationEpoch==nativePresentationEpoch)
        guard nativeEditorStamps[view.baseSide] != stamp else{return}
        nativeEditorStamps[view.baseSide]=stamp;publishNativeEditorAvailability()
    }
    private func nativeCommandPaneAvailable(base:Bool)->Bool {
        guard let view=scrolls[base]?.documentView as? FileComparisonTextView else{return false}
        return ownsNativeEditor(view) && view.nativePresentationEpoch==nativePresentationEpoch
    }
    // TortoiseMerge's CUndo stores one ordered all-view history. Sharing it is
    // essential now that an edit snapshot also owns the opposite row layout.
    let comparisonHistory: UndoManager = { let value = UndoManager(); value.groupsByEvent = false; return value }()
    func editingActions(for base: Bool) -> EditorActions? {
        guard let scroll = scrolls[base], ownsViewport(scroll, base: base), ownsEditor(scroll, base: base) else { return nil }
        return editorActions[base]
    }
    func ownsEditor(_ scroll: NSScrollView, base: Bool) -> Bool {
        editorOwners[base] == ObjectIdentifier(scroll) && scrolls[base] === scroll
    }
    fileprivate func ownsNativeEditor(_ view:FileComparisonTextView)->Bool {
        guard !retired,view.model === self,view.window != nil,view.window === window,
              !view.isHiddenOrHasHiddenAncestor,let scroll=view.enclosingScrollView,
              ownsEditor(scroll,base:view.baseSide),ownsViewport(scroll,base:view.baseSide) else{return false}
        guard singleFileMode || onePaneActive || view.curvedPresentation == comparisonDefaults.bool(forKey:"TurtleGit.Comparison.CurvedInterface") else { return false }
        return !usesSeparateEditorLayout || view.separateEditor == (separateEditorBase == view.baseSide)
    }
    func synchronizeNativeEditors(installPresentation:Bool=false) {
        for scroll in Array(scrolls.values) {
            guard let view=scroll.documentView as? FileComparisonTextView else{continue}
            if installPresentation,ownsNativeEditor(view),view.nativePresentationEpoch != nativePresentationEpoch {
                (view.delegate as? FileComparisonEditor.Coordinator)?.installCurrentPresentation()
            }
            view.synchronizeWritability()
        }
    }
    func nativeEditorWritable(base:Bool)->Bool {
        guard let view=scrolls[base]?.documentView as? FileComparisonTextView else{return false}
        return view.nativeMutationAllowed
    }
    func registerEditor(base: Bool, scroll: NSScrollView, actions: EditorActions) {
        guard scrolls[base] === scroll else { return }
        let id = ObjectIdentifier(scroll)
        for other in [true, false] where other != base && editorOwners[other] == id {
            editorOwners.removeValue(forKey: other); editorActions.removeValue(forKey: other)
        }
        editorOwners[base] = id; editorActions[base] = actions
        updateHistoryState()
    }
    func updateHistoryState() {
        if canUndo != comparisonHistory.canUndo { canUndo = comparisonHistory.canUndo }
        if canRedo != comparisonHistory.canRedo { canRedo = comparisonHistory.canRedo }
    }
    /// Undo targets the document. Native coordinators can be reused for another
    /// pane or dismantled while this ordered all-view history remains live.
    private struct EditingHistoryState {
        let base: Bool
        let text: String
        let annotations: FileComparisonEditing.Annotations
        let caret: HistoryCaret
        let presentation: EditingPresentation?
        let needsComparison: Bool
        let encoding: ComparisonTextEncoding?
    }
    private func editingHistoryState(base: Bool, fallbackCaret: Int) -> EditingHistoryState {
        .init(base: base, text: draftText(base: base), annotations: annotations(base: base),
              caret: captureHistoryCaret(base: base) ?? .init(displayText: "", displayOffset: 0, sourceOffset: min(fallbackCaret, draftText(base: base).utf16.count)),
              presentation: captureEditingPresentation(), needsComparison: filtering, encoding:encoding(base:base))
    }
    func registerEditingHistory(base: Bool, fallbackCaret: Int) {
        let state = editingHistoryState(base: base, fallbackCaret: fallbackCaret)
        comparisonHistory.registerUndo(withTarget: self) { $0.restoreEditingHistory(state) }
    }
    private func restoreEditingHistory(_ state: EditingHistoryState) {
        guard documentHistoryActionsAllowed, canEdit(base: state.base) else { return }
        comparisonHistory.beginUndoGrouping()
        defer { comparisonHistory.endUndoGrouping(); updateHistoryState() }
        registerEditingHistory(base: state.base, fallbackCaret: state.caret.sourceOffset)
        updateDraft(state.text, base: state.base)
        if let encoding=state.encoding {
            do {try drafts?.restoreEncodingForHistory(encoding,base:state.base)}
            catch {self.error=error.localizedDescription;return}
        }
        if let presentation = state.presentation { installEditingPresentation(presentation) }
        if state.presentation == nil || state.needsComparison {
            rebuildAlignment()
            if state.presentation == nil { updateAnnotations(state.annotations, base: state.base) }
        }
        clearNavigationBlockSelection(clearTextSelections: true)
        requestHistoryCaret(state.caret, base: state.base)
        updateFolding()
        for (base, scroll) in scrolls where ownsViewport(scroll, base: base) {
            if let view = scroll.documentView as? NSTextView, let coordinator = view.delegate as? FileComparisonEditor.Coordinator { coordinator.installCurrentPresentation() }
        }
    }
    func activatePane(base: Bool) {
        guard !busy, !hasPendingEditorChoice, !confirmingQuit, (!onePaneActive || !base), activeBase != base else { return }
        activeBase = base; selectedRows = nil; selectionRequest = nil; updateHistoryState();refreshPaneStatus()
    }
    func resetHistory() {
        historyCaretRequests = [:]
        // The history belongs to the document, including while a native pane
        // is being replaced. Weak editor callbacks cannot own its lifetime.
        comparisonHistory.removeAllActions()
        canUndo = false; canRedo = false
        updateHistoryState()
    }
    struct HistoryCaret {
        let displayText: String
        let displayOffset: Int
        let sourceOffset: Int
    }
    private var historyCaretRequests: [Bool: (generation: Int, caret: HistoryCaret)] = [:]
    func cancelDeferredNavigation() {
        reloadIntentEpoch=UUID();reloadRestoration=nil
        sourceLineApplied = true; sourceLineSelectionID = nil
        historyCaretRequests = [:]; initialBlockGeneration = nil; pendingLoadNavigation = false
        alignmentSelections = [:]; selectionRequest = nil
    }
    func captureHistoryCaret(base: Bool) -> HistoryCaret? {
        guard let scroll = scrolls[base], ownsViewport(scroll, base: base), let view = scroll.documentView as? FileComparisonTextView,
              let source = try? FileComparisonEditing.sourceRange(NSRange(location:view.selectedRange().location,length:0),cells:view.sourceCells) else { return nil }
        return HistoryCaret(displayText:view.string,displayOffset:view.selectedRange().location,sourceOffset:source.location)
    }
    func requestHistoryCaret(_ caret: HistoryCaret, base: Bool) {
        guard !retired else { return }
        selectionRequest = nil
        historyCaretRequests[base] = (alignmentGeneration,caret)
    }
    func hasHistoryCaret(base: Bool) -> Bool { historyCaretRequests[base] != nil }
    func restoreHistoryCaret(base: Bool, view: NSTextView, cells: [MergeSourceCell]) {
        guard !retired, !filtering, let scroll = scrolls[base], ownsViewport(scroll, base: base), scroll.documentView === view, let request = historyCaretRequests[base] else { return }
        guard request.generation == alignmentGeneration else { historyCaretRequests.removeValue(forKey:base); return }
        let expected = cells.map(\.displayText).joined(separator:"\n") + (cells.isEmpty ? "" : "\n")
        guard view.string.utf8.elementsEqual(expected.utf8) else { return }
        historyCaretRequests.removeValue(forKey:base); alignmentSelections.removeValue(forKey:base)
        let offset = view.string.utf8.elementsEqual(request.caret.displayText.utf8)
            ? request.caret.displayOffset : FileComparisonEditing.displayOffset(sourceOffset:request.caret.sourceOffset,cells:cells)
        clearNavigationBlockSelection(clearTextSelections:true)
        view.setSelectedRange(NSRange(location:min(offset,view.string.utf16.count),length:0))
        view.scrollRangeToVisible(view.selectedRange())
    }
    var selectionRequest: Int?
    private var scrolls: [Bool: NSScrollView] = [:]
    func connectionEditors() -> (NSScrollView?, NSScrollView?) { (scrolls[true], scrolls[false]) }
    private weak var comparisonPreviewScroll: NSScrollView?
    private var comparisonPreviewBase: Bool?
    func comparisonSourceEditors() -> (NSScrollView?, NSScrollView?) {
        guard let side = separateEditorBase else { return connectionEditors() }
        let preview = comparisonPreviewScroll.flatMap { comparisonPreviewBase == side && $0.window === window ? $0 : nil }
        return side ? (preview, scrolls[false]) : (scrolls[true], preview)
    }
    func registerComparisonPreview(_ scroll: NSScrollView, base: Bool) {
        guard !retired, let window, scroll.window === window, separateEditorBase == base else { return }
        comparisonPreviewScroll = scroll
        comparisonPreviewBase = base
        syncComparisonPreview()
    }
    func unregisterComparisonPreview(_ scroll: NSScrollView) {
        if comparisonPreviewScroll === scroll { comparisonPreviewScroll = nil }
    }
    private func syncComparisonPreview() {
        guard let side = separateEditorBase, let editor = scrolls[side], let preview = comparisonPreviewScroll,
              comparisonPreviewBase == side, preview.window === window, editor.window === window else { return }
        let clip = preview.contentView
        let bounds = NSRect(origin: editor.contentView.bounds.origin, size: clip.bounds.size)
        let origin = clip.constrainBoundsRect(bounds).origin
        if origin != clip.bounds.origin { clip.scroll(to: origin); preview.reflectScrolledClipView(clip) }
    }
    func scrollComparisonPreview(_ event: NSEvent, from preview: NSScrollView) {
        guard comparisonPreviewScroll === preview, let side = separateEditorBase, comparisonPreviewBase == side,
              let editor = scrolls[side], ownsViewport(editor, base: side) else { return }
        editor.scrollWheel(with: event)
    }
    private var viewportNavigation: [Bool: () -> Void] = [:]
    func registerViewportNavigation(base: Bool, scroll: NSScrollView, action: @escaping () -> Void) {
        guard !retired, scrolls[base] === scroll else { return }
        viewportNavigation[base] = { [weak self, weak scroll] in
            guard let self, let scroll, self.ownsViewport(scroll, base: base) else { return }
            action()
        }
    }
    func ownsViewport(_ scroll: NSScrollView, base: Bool) -> Bool {
        guard !retired, !base || !onePaneActive && !singleFileMode, let window,
              scrolls[base] === scroll, scroll.window === window,
              let view = scroll.documentView as? FileComparisonTextView else { return false }
        return view.window === window && view.model === self && view.baseSide == base
    }
    func unregister(_ scroll: NSScrollView, base: Bool) {
        guard scrolls[base] === scroll else { return }
        scrolls.removeValue(forKey: base); viewportNavigation.removeValue(forKey: base)
        if editorOwners[base] == ObjectIdentifier(scroll) { editorOwners.removeValue(forKey: base); editorActions.removeValue(forKey: base) }
        nativeEditorStamps.removeValue(forKey:base);publishNativeEditorAvailability()
        refreshLocatorHighlights()
    }
    func applyViewportNavigation() { guard !retired else { return }; for action in viewportNavigation.values { action() } }
    private var synchronizing = false
    var onRegisterScroll: (NSScrollView, Bool) -> Void = { _, _ in }
    var patchEditingEnabled: Bool { mutablePane(false) && drafts?.editingEnabled(base: false) == true }
    func setPatchEditing(_ enabled: Bool) {
        guard mutablePane(false), !retired, !busy, !hasPendingEditorChoice, !confirmingQuit else { return }
        drafts?.setEditing(enabled, base: false); activeBase = false;synchronizeNativeEditors();updateHistoryState()
    }
    func acceptPatchSave(_ saved: FileComparisonDocument) throws {
        guard !mergeToolReadOnly, !retired, let document, document.destination.path == saved.destination.path else { throw FileComparisonEditFailure.changed }
        try drafts?.didSave(saved.destination, base: false)
        drafts?.setEditing(false, base: false)
        self.document = saved; resetHistory(); rebuildAlignment()
    }
    init(patchComparison: WorkingTreePatchFileComparison, access: RepositoryAccessLease?, preferences: UserDefaults) {
        repository = nil; self.access = access; snapshot = patchComparison.snapshot; path = patchComparison.document.destination.path
        let value = (patchComparison.textEncodingPolicy ?? MergeTextEncodingPolicy(defaults:preferences)).applying(patchComparison.editingDocument)
        document = value; originalPaneDocument = value; drafts = FileComparisonDrafts(value)
        comparisonDefaults = preferences; comparisonOptions = .load(from:preferences)
        palette = MergePalette.Context(defaults: preferences); generalPreferences = .load(from: preferences)
        drafts?.setEditing(false, base: false); showInlineDiff = false
        editorPreferences = .load(from: preferences); showLineNumbers = editorPreferences.showLineNumbers
        editorConfigEnabled = [true: editorPreferences.enableEditorConfig, false: editorPreferences.enableEditorConfig]
        rebuildAlignment(); reloadEditorConfig()
    }
    init(repository: GitRepository, access: RepositoryAccessLease?, snapshot: RevisionComparisonSnapshot, path: String) {
        self.repository = repository; self.access = access; self.snapshot = snapshot; self.path = path
    }
    init(images: ImageFileComparison, permissions: [RepositoryAccessLease]) {
        repository = nil; access = nil; standaloneImages = images; workingPermissions = permissions
        snapshot = images.snapshot; path = images.destination?.path ?? images.base?.path ?? "Images"
        externalAttempted = true; viewerSelection = .image
    }
    func retireImageLoader() {
        reloadIntentEpoch=UUID();reloadRestoration=nil
        externalReload?.retire()
        cancelEditorConfigReads(); editorConfigAccess.retire()
        if let request = projectionChange { finishProjectionChange(request) }
        folding.retire()
        loadSession?.cancel(); closeAfterLoad = false
        lineWrapping.retire(); viewportNavigation.removeAll()
        cancelOutput(); cancelPaneSave()
        formatPrompt?.cancel(); formatPrompt = nil; formatRequest = nil; previewRow = nil
        onExportStateChanged = {}
        retired = true;synchronizeNativeEditors();resetHistory();movedBlockRecords = []; retainedMoveLinks = nil; regexCancellation?.cancel(); regexCancellation = nil; regexList?.retire(); regexList = nil
        imageLoader?.retire(); imageLoader = nil
        imageInputSeeds=[];initialImageDocument=nil
        retainedImageModel?.retire(); retainedImageModel?.presentation.retire()
    }
    private func retainImageReceipt(_ receipt:ImageLoadReceipt) {
        imageInputSeeds=receipt.seeds;initialImageDocument=receipt.document
        sidesReversed=false;paneTargets=[:];inputEncodingOverrides=[:]
        imageToolTitles=[:]
        for (base,url) in [(true,receipt.comparison.base),(false,receipt.comparison.destination)] {
            if let url,let seed=receipt.seeds.first(where:{$0.contains(url)}) {imageToolTitles[base]=displayedComparisonPath(seed.original.path)+" — "+seed.original.revision.label}
        }
        retainedImageModel?.titleOverrides=imageToolTitles
    }
    func prepareImageReceipt(_ receipt:ImageLoadReceipt)throws {
        guard !retired,!busy,document==nil,!attemptedAppearanceLoad,let inputs=standaloneImages,
              inputs.base==receipt.comparison.base,inputs.destination==receipt.comparison.destination,
              receipt.document.base.path==(inputs.base?.path ?? ""),receipt.document.destination.path==(inputs.destination?.path ?? "") else {throw FileComparisonEditFailure.changed}
        retainImageReceipt(receipt)
    }
    func seedImageChooser(_ loader:ImageLoadWindowController) {
        loader.retainSeeds(imageInputSeeds)
        if let base=document?.base,!base.path.isEmpty,base.revision != .workingTree || !base.path.hasPrefix("/") || sourceSnapshotRoot != nil {loader.prepareSeed(base)}
    }
    func chooseImageFiles() {
        guard !retired, !busy, !confirmingQuit, imageLoader == nil, let window, window.attachedSheet == nil else { return }
        let left = document?.base.path ?? ""
        let loader = makeImageLoader(left.hasPrefix("/") ? left : "", workingPermissions + [access].compactMap { $0 })
        objectWillChange.send(); imageLoader = loader
        seedImageChooser(loader)
        var accepted:(ImageLoadReceipt,[RepositoryAccessLease])?
        loader.onAcceptedReceipt = { [weak self,weak loader] receipt,permissions in
            guard let self,let loader,!self.retired,!self.confirmingQuit,self.imageLoader === loader else {throw CocoaError(.userCancelled)}
            accepted=(receipt,permissions)
        }
        loader.onClosed = { [weak self, weak loader] in
            guard let self, let loader, self.imageLoader === loader else { accepted = nil; return }
            self.objectWillChange.send(); self.imageLoader = nil
            guard let request=accepted,!self.retired,!self.confirmingQuit else {accepted=nil;return}
            accepted = nil
            self.imageViewerModel.fit = true
            self.standaloneImages=request.0.comparison;self.workingPermissions=request.1
            self.retainImageReceipt(request.0)
            self.externalAttempted = true; self.viewerSelection = .image
            // The chooser must end its sheet before the ordinary reload guards
            // can admit this captured replacement. Cancel never supplies input.
            self.load()
        }
        loader.present(parent: window)
    }
    private var conflictBaseEntry: ConflictEntry?
    init(repository: GitRepository, access: RepositoryAccessLease?, conflict: ConflictBaseComparison) {
        self.repository = repository; self.access = access; snapshot = conflict.snapshot; path = conflict.entry.path
        conflictBaseEntry = conflict.entry
    }
    private var changeSetDocument: FileComparisonDocument?
    private var initialWorkingDocument: FileComparisonDocument?
    /// File Services already performed an owned, authorized read. Consume that
    /// exact first receipt through the normal load/tool/decoder session; Reload
    /// continues to read the current files and all editing permissions remain.
    func prepareWorkingDocument(_ document:FileComparisonDocument) throws {
        guard !retired,!busy,!attemptedAppearanceLoad,let comparison=workingComparison,
              GitReferenceName.equal(document.base.path,comparison.base.path),
              GitReferenceName.equal(document.destination.path,comparison.destination.path),
              document.base.revision == .workingTree,document.destination.revision == .workingTree else {throw RevisionComparisonFailure.selection}
        try validateWorkingAccess(comparison)
        initialWorkingDocument=document
    }
    init(readOnly document: FileComparisonDocument, root: URL) {
        repository = nil; access = nil
        snapshot = RevisionComparisonSnapshot(root: root, from: document.base.revision, to: document.destination.revision, fromDetails: nil, toDetails: nil, files: [], options: .init())
        path = document.destination.path; changeSetDocument = document; externalAttempted = true
    }
    init(repository: GitRepository, access: RepositoryAccessLease?, changeSets: CommitChangeSetComparison) {
        self.repository = repository; self.access = access
        snapshot = changeSets.snapshot; path = changeSets.document.destination.path
        changeSetDocument = changeSets.document
    }
    init(comparison: WorkingFileComparison, permissions: [RepositoryAccessLease]) {
        repository = nil; access = nil; workingComparison = comparison; workingPermissions = permissions
        snapshot = comparison.snapshot; path = comparison.destination.path
    }
    init(repository: GitRepository, access: RepositoryAccessLease?, comparison: HistoricalWorkingFileComparison, permission: RepositoryAccessLease) {
        self.repository = repository; self.access = access; historicalWorkingComparison = comparison; workingPermissions = [permission]
        snapshot = comparison.snapshot; path = comparison.path
    }
    private func validateHistoricalWorkingAccess(_ comparison: HistoricalWorkingFileComparison) throws {
        guard !GitRuntime.isAppStoreBuild || (access?.hasSecurityScope == true && access?.contains(snapshot.root) == true && workingPermissions.contains { $0.hasSecurityScope && $0.contains(comparison.workingFile) }) else { throw RepositoryAccessFailure.securityScopeUnavailable }
    }
    private func validateWorkingAccess(_ comparison: WorkingFileComparison) throws {
        if let sourceSnapshotRoot, [comparison.base, comparison.destination].allSatisfy({ $0.resolvingSymlinksInPath().deletingLastPathComponent() == sourceSnapshotRoot }) { return }
        guard !GitRuntime.isAppStoreBuild || [comparison.base, comparison.destination].allSatisfy({ file in
            workingPermissions.contains { $0.hasSecurityScope && $0.contains(file) }
        }) else { throw RepositoryAccessFailure.securityScopeUnavailable }
    }
    func cancelLoadForClose() -> Bool {
        guard let loadSession else { return false }
        closeAfterLoad = true; loadSession.cancel(); return true
    }
    var initialLoadDeferred = false
    private var attemptedAppearanceLoad = false
    func loadOnAppearance() {
        guard !attemptedAppearanceLoad else { return }
        load()
    }
    func beginTransferredDocument() { initialLoadDeferred = false; load() }
    func reload(discardingDraft:Bool=false) {
        guard !busy,!hasPendingEditorChoice,!confirmingQuit,!retired,let window,window.attachedSheet == nil else {return}
        // A failed first read has no old viewport to preserve. Its Retry must
        // not wait for geometry belonging to an absent native projection.
        if document == nil {load();return}
        lineWrapping.prepareForInput()
        guard !lineWrapping.isGeometryPending else{return}
        reloadIntentEpoch=UUID();reloadRestoration=nil
        let position=captureReloadPosition()
        load(discardingDraft:discardingDraft,inputOverrides:nil,purpose:.reload,position:position)
    }
    func load(discardingDraft:Bool=false) {load(discardingDraft:discardingDraft,inputOverrides:nil)}
    private func load(discardingDraft: Bool,inputOverrides proposedOverrides:[Bool:ComparisonTextEncoding]?,purpose:MergeEditorLoadPurpose = .fresh,position:ReloadPositionRequest? = nil) {
        guard !initialLoadDeferred, !retired, !busy, !hasPendingEditorChoice, !confirmingQuit, window?.attachedSheet == nil else { return }
        if let position,!acceptsReloadPosition(position) {return}
        if purpose == .fresh {reloadIntentEpoch=UUID();reloadRestoration=nil}
        let transactional=proposedOverrides != nil
        let overrides=proposedOverrides ?? inputEncodingOverrides
        if !transactional {cancelEditorConfigReads()}
        let reloadingMergeOutput = attemptedAppearanceLoad
        attemptedAppearanceLoad = true
        if !transactional {
            wrapLines = comparisonDefaults.bool(forKey: "TurtleGitMerge.WrapLines")
            if !singleFileMode {showInlineDiff=MergeInlinePresentation.defaultEnabled(from:comparisonDefaults)}
            if !loadedPaneMode {onePaneMode=OnePaneFileComparison.defaultEnabled(from:comparisonDefaults);loadedPaneMode=true}
        }
        if dirty && !discardingDraft {
            requestProjectionChange(reason: "reloading",preservingProjection:true,afterSave:{ [weak self,weak position] in
                guard let self,let position,self.acceptsReloadScope(position) else{return}
                // Save legitimately publishes a new baseline in this same
                // document. Retarget only its successful owned continuation.
                position.document=self.nativeDocumentIdentity
            }) { [weak self] in
                self?.load(discardingDraft:true,inputOverrides:proposedOverrides,purpose:purpose,position:position)
            }
            return
        }
        var refreshedOutput=mergeToolOutput
        if reloadingMergeOutput, let output = mergeToolOutput {
            do { refreshedOutput = try MergeToolOutputTarget(capturing:output.url);if !transactional {mergeToolOutput=refreshedOutput} }
            catch { self.error = error.localizedDescription; return }
        }
        if !transactional {
            externalReload?.reset();reloadCommentProfiles=true
            generalPreferences = .load(from: comparisonDefaults);pendingLoadNavigation=purpose == .fresh && generalPreferences.firstDifference;initialBlockGeneration=nil
        }
        let session = FileListComparisonSession(window: window, preferences: comparisonDefaults)
        loadSession = session; busy = true; error = nil
        let acceptedInputEpoch=paneTabEpoch
        let capturedPermissions=workingPermissions,decodeImages=decodeImages
        let preparedWorkingDocument=initialWorkingDocument;initialWorkingDocument=nil
        let preparedImageDocument=initialImageDocument;initialImageDocument=nil
        let capturedImageSeeds=imageInputSeeds
        Task {
            var externalOpened = false
            defer {
                if loadSession === session { loadSession = nil; busy = false }
                if !retired {
                    if externalOpened { externalDidOpen() }
                    else if closeAfterLoad { closeAfterLoad = false; window?.performClose(nil) }
                }
                withExtendedLifetime(access) {}; withExtendedLifetime(capturedPermissions) {};withExtendedLifetime(capturedImageSeeds) {}
            }
            do {
                try await session.run(selectedCount: 0) { [self] token in
                    var replacements: [Bool: ComparisonFileContent] = [:]
                    var loadedMergeInputs: [Bool: MergeToolOutputTarget] = [:]
                    for (base, target) in paneTargets {
                        guard !saveFolderAccess.requireScope || openPermissions.contains(where: { $0.permits(target.url) }) else { throw RepositoryAccessFailure.securityScopeUnavailable }
                        replacements[base] = try target.read()
                    }
                    let storageReplacements = Dictionary(uniqueKeysWithValues:replacements.map { (storageSide($0.key),$0.value) })
                    var value: FileComparisonDocument
                    if replacements.count == 2, let originalPaneDocument { value = oriented(originalPaneDocument) }
                    else if standaloneImages==nil,let conflictBaseEntry,let repository {
                        if GitRuntime.isAppStoreBuild && (access?.hasSecurityScope != true || access?.contains(repository.root) != true) { throw RepositoryAccessFailure.securityScopeUnavailable }
                        value = try await repository.conflictBaseComparison(conflictBaseEntry, cancellation: token).document
                    } else if standaloneImages==nil,let changeSetDocument {
                        value = changeSetDocument
                    } else if let standaloneImages {
                        guard !GitRuntime.isAppStoreBuild || [standaloneImages.base,standaloneImages.destination].compactMap({$0}).allSatisfy({file in capturedImageSeeds.contains{$0.contains(file)} || capturedPermissions.contains{$0.permits(file)}}) else {throw ImageFileComparisonFailure.filePermissionRequired}
                        if let preparedImageDocument {value=preparedImageDocument}
                        else {
                            value=try await Task.detached {
                                try token.check();let document=try standaloneImages.read()
                                for seed in capturedImageSeeds {try seed.validate(document)}
                                try token.check();return document
                            }.value
                        }
                    } else if let historicalWorkingComparison, let repository {
                        try validateHistoricalWorkingAccess(historicalWorkingComparison)
                        value = try await repository.comparisonFile(historicalWorkingComparison, replacements: storageReplacements, cancellation: token)
                    } else if let workingComparison {
                        try validateWorkingAccess(workingComparison)
                        if mergeToolInvocation != nil {
                            loadedMergeInputs = [true:try MergeToolOutputTarget(capturing:workingComparison.base),false:try MergeToolOutputTarget(capturing:workingComparison.destination)]
                            value = try workingComparison.readForMergeTool(replacements:storageReplacements)
                            for input in loadedMergeInputs.values { try input.validate() }
                        } else if let preparedWorkingDocument,storageReplacements.isEmpty { value=preparedWorkingDocument }
                        else { value = try workingComparison.read(replacements: storageReplacements) }
                    } else if let repository {
                        if GitRuntime.isAppStoreBuild && (access?.hasSecurityScope != true || access?.contains(repository.root) != true) { throw RepositoryAccessFailure.securityScopeUnavailable }
                        value = try await repository.comparisonFile(snapshot, path: path, replacements: storageReplacements, cancellation: token)
                    } else { throw RevisionComparisonFailure.selection }
                    value = oriented(value)
                    var original = value
                    for (base, replacement) in replacements {
                        if let prior = originalPaneDocument { original = original.replacingPane(base: base, content: base ? prior.base : prior.destination) }
                        value = value.replacingPane(base: base, content: replacement)
                    }
                    guard !retired, loadSession === session, !token.isCancelled else { return }
                    if !transactional && !externalAttempted {
                        let chosen = try DiffToolPreferences.load(from: comparisonDefaults).selection(base: value.base.path, destination: value.destination.path, alternate: alternateTool)
                        pendingToolSelection = chosen
                        defer { pendingToolSelection = nil }
                        externalOpened = try await openExternalComparison(value, snapshot.root, workingPermissions + [access].compactMap { $0 }, alternateTool)
                        externalAttempted = true
                        viewerSelection = chosen == .image ? .image : .merge
                        guard !externalOpened, !retired, !token.isCancelled else { return }
                }
                let automatic=value.usingMergeEncoding(preferUTF8:ComparisonTextEncoding.preferUTF8(from:comparisonDefaults),legacyEncoding:legacyEncoding)
                let adapted=try automatic.reinterpreting(base:overrides[storageSide(true)],destination:overrides[storageSide(false)])
                let prepared=transactional ? try await prepareInputEncodingPresentation(adapted,cancellation:token):nil
                var recordedTargets=paneTargets
                for (base,target) in paneTargets {recordedTargets[base]=try target.recording(base ? adapted.base:adapted.destination)}
                let decodedImages=viewerSelection == .image ? try await decodeImages(adapted,token):nil
                try token.check()
                guard !retired,!confirmingQuit,loadSession === session,!transactional || acceptedInputEpoch==paneTabEpoch else{return}
                originalPaneDocument=original
                mergeToolOutput=refreshedOutput
                let restoring=position.flatMap {acceptsReloadPosition($0) ? $0:nil}
                document = adapted
                if let restoring {
                    restoring.acceptedDocument=nativeDocumentIdentity;reloadRestoration=restoring.positions.isEmpty ? nil:restoring
                    activeBase=restoring.active
                }
                if mergeToolInvocation != nil { mergeToolInputs = loadedMergeInputs }
                paneTargets=recordedTargets
                inputEncodingOverrides=overrides
                for physical in overrides.keys {
                    let content=storageSide(true)==physical ? adapted.base:adapted.destination
                    if let encoding=content.encoding {inputEncodingOverrides[physical]=encoding}
                }
                if let imageToolOpenImages {imagePresentation.openImages=imageToolOpenImages}
                else {imagePresentation.openImages = { [weak self] in self?.chooseImageFiles() }}
                // Source dispatch chooses the viewer before decoding. Failed/empty
                // image sides stay in IDiff; Merge stays Merge even for PNG bytes.
                imageComparison = decodedImages
                if let images = imageComparison {retainedImageModel?.configureImages(base:images.base,destination:images.destination,force:true)}
                window?.title=windowTitle
                drafts = imageComparison == nil ? FileComparisonDrafts(adapted) : nil
                if !transactional,restoring == nil {activeBase = onePaneActive ? false : drafts?.preferredBase ?? false}
                updateHistoryState()
                if let prepared {
                    cancelEditorConfigReads();externalReload?.reset();commentProfiles=prepared.profiles;reloadCommentProfiles=false
                    regexCancellation?.cancel();regexCancellation=nil;filtering=false;cancelDeferredNavigation()
                    historyCaretRequests=[:];initialBlockGeneration=nil;alignmentSelections=[:];selectedRows=nil;previewRow=nil;selectionRequest=nil
                    alignmentGeneration += 1;alignment=prepared.presentation.alignment;movedBlockRecords=prepared.presentation.movedBlocks;retainedMoveLinks=nil;inlineCache=[:];inlineNavigationCache=[:]
                    pendingLoadNavigation=generalPreferences.firstDifference
                    if pendingLoadNavigation {pendingLoadNavigation=false;initialBlockGeneration=alignmentGeneration}
                } else {rebuildAlignment()}
                resetHistory(); selectionRequest = nil
                difference = -1
                if imageComparison == nil { reloadEditorConfig() }
                }
            } catch { if !retired,!confirmingQuit,!session.cancellation.isCancelled {self.error=error.localizedDescription} }
        }
    }
    private struct PreparedInputEncoding {
        let presentation:SubversionComparisonPresentation,profiles:MergeCommentProfiles
    }
    private func prepareInputEncodingPresentation(_ candidate:FileComparisonDocument,cancellation:OperationCancellation) async throws->PreparedInputEncoding {
        guard let a=candidate.base.text,let b=candidate.destination.text else{throw FileComparisonEditFailure.encoding}
        let profiles=try MergeCommentProfileFile.load(at:commentProfileURL)
        let filter=regexFilters.first {MergeRegexFilters.sameName($0.name,regexFilterName)}
        var configuration=try engineConfiguration ?? SubversionMergeConfiguration.bundled(filter:filter)
        configuration.blame=mergeToolBlame;configuration.blameEncodings=[candidate.base.encoding,candidate.destination.encoding]
        configuration.filter=filter;configuration.options=comparisonOptions;configuration.commentTokens=profiles.tokens(paths:[candidate.base.path,candidate.destination.path]);configuration.regexExecutable=regexExecutable ?? configuration.regexExecutable
        let captured=configuration,detectMoves=showMovedBlocks
        let presentation=try await Task.detached {try SubversionComparisonPresentation(plan:captured.plan(base:a,mine:b,cancellation:cancellation),detectMovedBlocks:detectMoves,whitespace:captured.options.whitespace,cancellation:cancellation)}.value
        try cancellation.check();return .init(presentation:presentation,profiles:profiles)
    }
    func rebuildAlignment() {
        guard let document else { return }
        retainingViewEdits = false
        regexCancellation?.cancel(); regexCancellation = nil; filtering = false
        historyCaretRequests = [:]; initialBlockGeneration = nil
        alignmentSelections = [:]
        alignmentGeneration += 1; selectedRows = nil; previewRow = nil; movedBlockRecords = []; retainedMoveLinks = nil
        let a = drafts?.text(base: true) ?? document.base.text
        let b = drafts?.text(base: false) ?? document.destination.text
        // Immediate projection supports native text/Undo coordinate updates.
        // It is unverified while filtering is true; transfers, navigation and
        // inline comparison are gated until Subversion publishes its ranges.
        let blameEncodings = [drafts?.encoding(base: true) ?? document.base.encoding, drafts?.encoding(base: false) ?? document.destination.encoding]
        let blameMask = mergeToolBlame ? MergeBlameComparison.conversionMask(texts: [a ?? "", b ?? ""], encodings: blameEncodings, forceConversion: comparisonOptions.ignoreCase || comparisonOptions.ignoreComments || regexFilterName != nil) : [false, false]
        alignment = a.flatMap { old in b.map { FileComparisonAlignment(base: old, destination: $0, baseKeys: mergeToolBlame && blameMask[0] ? MergeBlameComparison.keys(in: old) : nil, destinationKeys: mergeToolBlame && blameMask[1] ? MergeBlameComparison.keys(in: $0) : nil) } }
        guard let a, let b, imageComparison == nil, !retired else { return }
        let filter = regexFilters.first(where: { MergeRegexFilters.sameName($0.name,regexFilterName) })
        let current = alignmentGeneration, token = OperationCancellation(), detectMoves = showMovedBlocks
        let configuration = Result { () throws -> SubversionMergeConfiguration in
            if reloadCommentProfiles {
                commentProfiles = try MergeCommentProfileFile.load(at: commentProfileURL)
                reloadCommentProfiles = false
            }
            var value = try engineConfiguration ?? SubversionMergeConfiguration.bundled(filter: filter)
            value.blame = mergeToolBlame; value.blameEncodings = blameEncodings
            value.filter = filter; value.options = comparisonOptions; value.commentTokens = commentTokens; value.regexExecutable = regexExecutable ?? value.regexExecutable
            return value
        }
        filtering = true; regexCancellation = token
        MergeRegexOperations.activeRequests += 1; ownedMergeOperations += 1
        Task {
            defer { MergeRegexOperations.activeRequests -= 1; ownedMergeOperations -= 1 }
            // Editing uses an immediate coordinate projection. Debounce the
            // authoritative engine request so typing does not spawn a helper
            // for every intermediate keystroke; stale requests never publish.
            try? await Task.sleep(nanoseconds: 60_000_000)
            guard !retired, alignmentGeneration == current, !token.isCancelled else { return }
            let result = await Task.detached { Result { try SubversionComparisonPresentation(plan: configuration.get().plan(base: a, mine: b, cancellation: token), detectMovedBlocks:detectMoves, whitespace:configuration.get().options.whitespace, cancellation:token) } }.value
            guard !retired, alignmentGeneration == current, !token.isCancelled else { return }
            filtering = false; regexCancellation = nil
            switch result {
            case .success(let presentation):
                let value = presentation.alignment
                movedBlockRecords = presentation.movedBlocks
                var selections: [Bool: AlignmentSelection] = [:]
                for (side, scroll) in scrolls where !side || !onePaneActive && !singleFileMode {
                    // An outgoing native split child can register after the
                    // mode switch. Never queue a restore for a hidden pane.
                    if let owner=window,let text = scroll.documentView as? FileComparisonTextView,text.window === owner,
                       let source = try? FileComparisonEditing.sourceRange(text.selectedRange(), cells: text.sourceCells) {
                        selections[side] = .init(sourceRange: source)
                    }
                }
                if let previous = alignment {
                    drafts?.remapAnnotations(from: previous, to: value, base: true)
                    drafts?.remapAnnotations(from: previous, to: value, base: false)
                }
                alignment = value; difference = -1; selectedRows = nil; inlineCache = [:]
                if !sourceLineApplied, let line = requestedSourceLine {
                    pendingLoadNavigation = false; initialBlockGeneration = nil
                    let ranges = MergeSourceComparison.navigationRanges(text: draftText(base: false))
                    if !ranges.isEmpty {
                        let selection = AlignmentSelection(sourceRange: ranges[min(line, ranges.count) - 1], scroll: true)
                        sourceLineSelectionID = selection.id; selections[false] = selection
                    } else { sourceLineApplied = true }
                }
                if let restoration=reloadRestoration,acceptsReloadPosition(restoration,adopted:true) {
                    restoration.generation=current;selections=[:];pendingLoadNavigation=false;initialBlockGeneration=nil
                }
                alignmentSelections = selections
                if pendingLoadNavigation {
                    pendingLoadNavigation = false
                    initialBlockGeneration = current
                }

            case .failure(let failure): pendingLoadNavigation = false; alignment = nil; regexFilterName = nil; error = failure.localizedDescription
            }
        }
    }
    let saveFolderAccess=MergeSaveFolderAccess()
    let newOutputAdd = MergeNewOutputAdd()
    private var newOutputAddRevision=UUID()
    @Published private(set) var pendingNewOutputAdd: MergeNewOutputReceipt? {didSet {newOutputAddRevision=UUID()}}
    var canRetryNewOutputAdd: Bool { pendingNewOutputAdd != nil && !mergeToolReadOnly && canBeginOutput }
    private func advanceNewOutputAdd(before: ComparisonFileContent, after: ComparisonFileContent, at url: URL, enabled: Bool) throws {
        if let pending = pendingNewOutputAdd, GitReferenceName.equal(pending.url.path, url.path) {
            pendingNewOutputAdd = try pending.refreshingSavedOutput(after)
        } else if enabled {
            pendingNewOutputAdd = try MergeNewOutputReceipt.capture(before: before, after: after, at: url)
        }
    }
    private func addSavedNewOutput(_ request: OperationCancellation) async throws -> Bool {
        guard let pending = pendingNewOutputAdd else { return true }
        let revision=newOutputAddRevision,saveWindow=window
        guard let acquired = try await newOutputAdd.perform(pending, repository: repository,
            permissions: [access].compactMap { $0 } + openPermissions, window: window, cancellation: request) else { return false }
        // Core's index rename is its acceptance boundary. A later Cancel cannot
        // turn an accepted Add into a failed retry; stale owners still cannot
        // adopt the result or clear a replacement receipt.
        guard !retired,paneSave === request,window === saveWindow,newOutputAddRevision==revision else {return false}
        retainPermissions(acquired); pendingNewOutputAdd = nil
        return true
    }
    func retryNewOutputAdd() {
        guard canRetryNewOutputAdd else { return }
        let request = OperationCancellation(), permissions = openPermissions
        paneSave = request; busy = true; error = nil
        Self.activePaneExports += 1; ownedMergeOperations += 1
        Task {
            defer {
                if paneSave === request { paneSave = nil; busy = false }
                Self.activePaneExports -= 1; ownedMergeOperations -= 1; withExtendedLifetime(permissions) {}
            }
            do { _ = try await addSavedNewOutput(request) }
            catch { if !retired && !request.isCancelled { self.error = "The result is saved, but Git Add did not complete. " + error.localizedDescription } }
        }
    }
    private func authorizeWorkingReplacement(at file:URL,cancellation:OperationCancellation) async throws -> Bool {
        guard let acquired=try await saveFolderAccess.authorize(file:file,permissions:openPermissions,window:window,cancellation:cancellation) else {return false}
        try cancellation.check();guard !retired else {throw OperationCancellationFailure.cancelled}
        retainPermissions(acquired);return true
    }
    func save(completion: ((Bool) -> Void)? = nil) {
        let base = saveBase
        guard canEdit(base: base) else { completion?(false); return }
        save(sides: [base], completion: completion)
    }
    func saveAll(completion: ((Bool) -> Void)? = nil) { save(sides: saveAllSides, completion: completion) }
    func saveAllForQuit(completion: @escaping (Bool) -> Void) {
        guard confirmingQuit else { completion(false); return }
        save(sides: saveAllSides, ownerInitiated: true, completion: completion)
    }
    func saveReboundResultFromOwner(completion: @escaping (Bool) -> Void) {
        guard paneTargets[false] != nil else { completion(false); return }
        save(sides: [false], ownerInitiated: true, completion: completion)
    }
    private var paneSave: OperationCancellation? {didSet{synchronizeNativeEditors()}}
    private let saveChoices=MergeSaveChoices()
    private var updatingSaveDecision = false
    func cancelPaneSave() {paneSave?.cancel();saveChoices.cancel();saveFolderAccess.cancel();newOutputAdd.cancel()}
    private func ensurePaneSave(_ request: OperationCancellation) throws {
        guard !retired, paneSave === request else { throw OperationCancellationFailure.cancelled }
        try request.check()
    }
    var chooseMarkedSave: () async -> FileComparisonEditing.MarkedSaveChoice? = { nil }
    var chooseEmptyResult: ((String) async -> MergeEmptyResult)?
    func installMarkedSavePrompt() {
        chooseMarkedSave = { [weak self] in
            guard let self else {return nil}
            return await self.saveChoices.marked(window:self.window)
        }
    }
    private func saveReadOnlyPane(base:Bool,document:FileComparisonDocument,text:String,request:OperationCancellation,wrote:(URL)->Void) async throws -> Bool {
        guard let window else {return false}
        let content=base ? document.base : document.destination
        let proposed = base == mergeToolResultSide ? mergeToolOutput?.url : nil
        let directory=proposed?.deletingLastPathComponent() ?? paneTargets[base]?.url.deletingLastPathComponent() ?? snapshot.root
        let name:String
        if let proposed{name=proposed.lastPathComponent}
        else if content.path.contains("\0"){name=try ComparisonPreviewInputName.leaf(for:content,other:base ? document.destination:document.base,side:base ? "base":"mine",fallbackExtension:"")}
        else{name=(content.path as NSString).lastPathComponent}
        guard let url=await chooseExportLocation(window,name,directory) else {return false}
        try ensurePaneSave(request)
        let permission=RepositoryAccessLease(url:url)
        guard !imageInputSeeds.contains(where:{$0.protects(url)}) else {throw FileComparisonEditFailure.unsupported}
        if let sourceSnapshotRoot,url.resolvingSymlinksInPath().standardizedFileURL.path.hasPrefix(sourceSnapshotRoot.path + "/") {throw FileComparisonEditFailure.unsupported}
        let encoding=drafts?.encoding(base:base) ?? content.encoding
        let bytes=try encoding?.encode(text) ?? FileComparisonEditing.encoded(text,like:content)
        guard try await authorizeWorkingReplacement(at:url,cancellation:request) else {return false}
        try ensurePaneSave(request)
        try withExtendedLifetime(permission) {try MergePaneSaveAs.write(bytes,to:url)}
        wrote(url)
        let target=try SavedMergePane(url:url,writtenBytes:bytes,encoding:encoding)
        if originalPaneDocument==nil {originalPaneDocument=document}
        paneTargets[base]=target;inputEncodingOverrides.removeValue(forKey:storageSide(base));retainPermissions([permission])
        self.document=document.replacingPane(base:base,content:target.content)
        try drafts?.didSaveAs(target.content,base:base)
        if base == mergeToolResultSide { pendingNewOutputAdd = nil }
        if mergeToolInvocation != nil, base == mergeToolResultSide {
            mergeToolOutput = try MergeToolOutputTarget(capturing:url); mergeToolDidSave = true; mergeToolSaveRequired = false
            pendingNewOutputAdd = nil
        }
        updateHistoryState();rebuildAlignment();reloadEditorConfig()
        return true
    }
    private func save(sides: [Bool], ownerInitiated: Bool = false, completion: ((Bool) -> Void)?) {
        let choiceAllowed = !hasPendingEditorChoice || ownerInitiated && projectionChange != nil && !exporting && formatRequest == nil && paneSave == nil
        guard !mergeToolReadOnly, paneSave == nil, (!busy && !confirmingQuit || ownerInitiated), choiceAllowed, !retired, window?.attachedSheet == nil, document != nil else { completion?(false); return }
        let request = OperationCancellation(), permissions = openPermissions
        paneSave = request;saveChoices.reset();error=nil; Self.activePaneExports += 1; ownedMergeOperations += 1; busy = true
        let autoAdd = MergeEditorPreferences.load(from: comparisonDefaults).autoAdd
        Task {
            var saved = false, writtenURLs: [URL] = []
            defer {
                acknowledgeExternalWrites(writtenURLs)
                if paneSave === request { paneSave = nil; busy = false }
                Self.activePaneExports -= 1; ownedMergeOperations -= 1; withExtendedLifetime(permissions) {}; completion?(saved)
            }
            do {
                try ensurePaneSave(request)
                for base in sides where drafts?.isDirty(base: base) == true || base == mergeToolResultSide && (mergeToolSaveRequired || mergeToolNeedsOutput) {
                    // Upstream FileSave resolves marks in Mine; the writable Base save
                    // and automatic PatchSave use separate paths without this prompt.
                    if !base, !annotations(base: false).marked.isEmpty {
                        guard let choice = await chooseMarkedSave() else { return }
                        try ensurePaneSave(request)
                        guard let alignment, let actions = editingActions(for: false) else { throw FileComparisonEditFailure.unsupported }
                        let text = try FileComparisonEditing.resolvingMarkedBlocks(alignment, targetBase: false, annotations: annotations(base: false), choice: choice)
                        updatingSaveDecision = true; actions.resolveForSave(text); updatingSaveDecision = false
                    }
                    guard let document, let text = drafts?.text(base: base) else { throw FileComparisonEditFailure.unsupported }
                    let content=base ? document.base : document.destination
                    if base == mergeToolResultSide, let output = mergeToolOutput {
                        if MergePaneSaveAs.requiresSaveAs(at:output.url,permissions:output.content.permissions,absent:output.content.isDeleted) {
                            guard try await saveReadOnlyPane(base:base,document:document,text:text,request:request,wrote:{ writtenURLs.append($0) }) else { return }
                            continue
                        }
                        let directories = try await Task.detached { try MergeOutputDirectories(capturing: output.url) }.value
                        try ensurePaneSave(request)
                        if let pending = pendingNewOutputAdd, GitReferenceName.equal(pending.url.path, output.url.path) {
                            try await Task.detached { try request.check(); try pending.validate() }.value
                            try ensurePaneSave(request)
                        }
                        guard try await authorizeWorkingReplacement(at:output.url,cancellation:request) else { return }
                        try ensurePaneSave(request)
                        let choice: MergeEmptyResult
                        if text.isEmpty {
                            if let chooseEmptyResult { choice = await chooseEmptyResult(output.url.path) }
                            else { guard let answer = await saveChoices.empty(window:window,path:output.url.path) else { return }; choice = answer }
                        } else { choice = .keep }
                        try ensurePaneSave(request)
                        let options = MergeFileSaveOptions(backupOriginal:MergeFileSaveOptions.backupEnabled(from:comparisonDefaults),emptyResult:choice,outputDirectories:directories)
                        let inputs = Array(mergeToolInputs.values), selectedEncoding = drafts?.encoding(base:base)
                        let target = try await Task.detached {
                            try request.check()
                            for input in inputs { try request.check(); try input.validate() }
                            return try output.save(text:text,encoding:selectedEncoding,options:options,cancellation:request)
                        }.value
                        writtenURLs.append(target.url)
                        guard !retired, paneSave === request else { return }
                        let savedContent = target.savedPaneContent(like:content)
                        mergeToolOutput = target
                        for (side,input) in mergeToolInputs where input.url.resolvingSymlinksInPath().standardizedFileURL.path == target.url.resolvingSymlinksInPath().standardizedFileURL.path {
                            mergeToolInputs[side] = target
                        }
                        self.document = document.replacingPane(base:base,content:savedContent)
                        try drafts?.didSave(savedContent,base:base)
                        if inputEncodingOverrides[storageSide(base)] != nil,let codec=savedContent.encoding {inputEncodingOverrides[storageSide(base)]=codec}
                        mergeToolDidSave = true; mergeToolSaveRequired = false
                        try advanceNewOutputAdd(before: output.content, after: target.content, at: target.url, enabled: autoAdd)
                        if request.isCancelled { return }
                        continue
                    }
                    if content.path.contains("\0") {
                        guard content.revision != .workingTree else{throw FileComparisonEditFailure.unsupported}
                        guard try await saveReadOnlyPane(base:base,document:document,text:text,request:request,wrote:{writtenURLs.append($0)}) else{return}
                        continue
                    }
                    let file=content.path.hasPrefix("/") ? URL(fileURLWithPath:content.path) : snapshot.root.appendingPathComponent(content.path)
                    if MergePaneSaveAs.requiresSaveAs(at:file,permissions:content.permissions,absent:content.isDeleted) {
                        guard try await saveReadOnlyPane(base:base,document:document,text:text,request:request,wrote:{ writtenURLs.append($0) }) else {return}
                        continue
                    }
                    let directories = try await Task.detached { try MergeOutputDirectories(capturing: file) }.value
                    try ensurePaneSave(request)
                    if let pending = pendingNewOutputAdd, GitReferenceName.equal(pending.url.path, file.path) {
                        try await Task.detached { try request.check(); try pending.validate() }.value
                        try ensurePaneSave(request)
                    }
                    guard try await authorizeWorkingReplacement(at:file,cancellation:request) else {return}
                    try ensurePaneSave(request)
                    let choice: MergeEmptyResult
                    if text.isEmpty {
                        let savePath = base ? document.base.path : document.destination.path
                        if let chooseEmptyResult { choice = await chooseEmptyResult(savePath) }
                        else {guard let answer=await saveChoices.empty(window:window,path:savePath) else {return};choice=answer}
                    }
                    else { choice = .keep }
                    try ensurePaneSave(request)
                    let options = MergeFileSaveOptions(backupOriginal: MergeFileSaveOptions.backupEnabled(from: comparisonDefaults), emptyResult: choice,outputDirectories:directories)
                    let result: FileComparisonDocument
                    let context = oriented(savingContext(document)), physicalBase = storageSide(base)
                    if let target = paneTargets[base] {
                        guard !saveFolderAccess.requireScope || openPermissions.contains(where: { $0.permits(target.url) }) else { throw RepositoryAccessFailure.securityScopeUnavailable }
                        result = try target.save(document, base: base, text: text, encoding: drafts?.encoding(base: base), options: options)
                    } else if let conflictBaseEntry, let repository {
                        guard !physicalBase else { throw FileComparisonEditFailure.unsupported }
                        if GitRuntime.isAppStoreBuild && (access?.hasSecurityScope != true || access?.contains(repository.root) != true) { throw RepositoryAccessFailure.securityScopeUnavailable }
                        result = oriented(try await repository.saveConflictBaseComparison(conflictBaseEntry, document: context, text: text, encoding: drafts?.encoding(base: base), options: options,cancellation:request))
                    } else if let historicalWorkingComparison {
                        try validateHistoricalWorkingAccess(historicalWorkingComparison)
                        guard physicalBase else { throw FileComparisonEditFailure.unsupported }
                        result = oriented(try historicalWorkingComparison.saveBase(context, text: text, encoding: drafts?.encoding(base: base), options: options))
                    } else if let workingComparison {
                        try validateWorkingAccess(workingComparison)
                        result = oriented(try workingComparison.save(context, base: physicalBase, text: text, encoding: drafts?.encoding(base: base), options: options))
                    } else if let repository {
                        if GitRuntime.isAppStoreBuild && (access?.hasSecurityScope != true || access?.contains(repository.root) != true) { throw RepositoryAccessFailure.securityScopeUnavailable }
                        result = oriented(try await repository.saveComparisonFile(snapshot, document: context, base: physicalBase, text: text, encoding: drafts?.encoding(base: base), options: options,cancellation:request))
                    } else { throw RevisionComparisonFailure.selection }
                    writtenURLs.append(paneTargets[base]?.url ?? file)
                    guard !retired, paneSave === request else { return }
                    var combined = result
                    for other in paneTargets.keys where other != base { combined = combined.replacingPane(base: other, content: other ? document.base : document.destination) }
                    self.document = combined
                    let savedContent = base ? result.base : result.destination
                    try drafts?.didSave(savedContent, base: base)
                    if inputEncodingOverrides[storageSide(base)] != nil,let codec=savedContent.encoding {inputEncodingOverrides[storageSide(base)]=codec}
                    if mergeToolInvocation != nil {
                        let savedURL = URL(fileURLWithPath:savedContent.path).resolvingSymlinksInPath().standardizedFileURL
                        for (side,input) in mergeToolInputs where input.url.resolvingSymlinksInPath().standardizedFileURL.path == savedURL.path {
                            mergeToolInputs[side] = try MergeToolOutputTarget(capturing:input.url)
                        }
                    }
                    if mergeToolInvocation != nil, base == mergeToolResultSide { mergeToolDidSave = true; mergeToolSaveRequired = false }
                    if let target = paneTargets[base] { paneTargets[base] = try target.recording(savedContent) }
                    else { originalPaneDocument = originalPaneDocument?.replacingPane(base: base, content: savedContent) }
                    if base == mergeToolResultSide && paneTargets[base] == nil {
                        try advanceNewOutputAdd(before: content, after: savedContent, at: file, enabled: autoAdd)
                    }
                    if request.isCancelled { return }
                }
                if sides.contains(mergeToolResultSide) {
                    if autoAdd { if !(try await addSavedNewOutput(request)) { return } }
                    else { pendingNewOutputAdd = nil }
                }
                // Publication is accepted, but a late cancellation need not
                // start another presentation/reload operation.
                if !request.isCancelled,!retainingViewEdits { rebuildAlignment() }; saved = true
            } catch { if !retired && !request.isCancelled { self.error = pendingNewOutputAdd == nil ? error.localizedDescription : "The result is saved, but Git Add did not complete. " + error.localizedDescription } }
        }
    }
    func remapOtherAnnotations(from old: FileComparisonAlignment, to new: FileComparisonAlignment, changedBase: Bool) {
        drafts?.remapAnnotations(from: old, to: new, base: !changedBase)
    }
    func applyInitialBlockSelection() {
        guard let generation = initialBlockGeneration, !retired, !filtering, contextCommandsAllowed else { return }
        guard generation == alignmentGeneration else { initialBlockGeneration = nil; return }
        let sides: [Bool] = onePaneActive || singleFileMode ? [false] : [true,false]
        for side in sides {
            guard let scroll = scrolls[side], ownsViewport(scroll, base: side), scroll.contentSize.width > 32, scroll.contentSize.height > 32,
                  let view = scroll.documentView as? FileComparisonTextView,
                  view.blockGeneration == generation else { return }
            let cells = displayCells(base:side)
            let expected = cells.map(\.displayText).joined(separator:"\n") + (cells.isEmpty ? "" : "\n")
            guard view.string.utf8.elementsEqual(expected.utf8), let layout = view.layoutManager, let container = view.textContainer else { return }
            layout.ensureLayout(for: container)
        }
        initialBlockGeneration = nil; alignmentSelections = [:]; selectionRequest = nil
        updateFolding()
        let base = false, cells = displayCells(base:false), visible = folding.projection.rows.map(\.sourceRow)
        guard let first = visible.first,
              let target = MergeBlockNavigation.target(states:cells.map(\.state),visibleRows:visible,caret:first,direction:1,skipCurrent:false) else { return }
        if let view = scrolls[base]?.documentView as? NSTextView { window?.makeFirstResponder(view) }
        selectDifferenceBlock(target,base:base,advanceInline:true)
    }
    func register(_ scroll: NSScrollView, base: Bool) {
        guard !retired, !base || !onePaneActive && !singleFileMode,
              let view = scroll.documentView as? FileComparisonTextView, view.model === self,
              scroll.window == nil || scroll.window === window else { return }
        guard scrolls[base] !== scroll else { return }
        // A new representable registers before attachment. Keep the live pane
        // authoritative until its replacement actually joins this editor window.
        if let current = scrolls[base], current.window != nil, scroll.window == nil { return }
        for other in [true, false] where other != base && scrolls[other] === scroll {
            scrolls.removeValue(forKey: other); viewportNavigation.removeValue(forKey: other)
            if editorOwners[other] == ObjectIdentifier(scroll) { editorOwners.removeValue(forKey: other); editorActions.removeValue(forKey: other) }
        }
        scrolls[base] = scroll
        if let pointer=scroll as? MergePointerScrollView {
            MergePointerScrolling.captureOrigin(pointer)
            pointer.pointerIdentity={ [weak self,weak scroll] in guard let self,let scroll else{return nil};return self.pointerIdentity(for:scroll) }
            pointer.pointerWheel={ [weak self] event,source in self?.scrollPointer(event,from:source) }
        }
        onRegisterScroll(scroll,base); refreshLocatorViewport(); syncComparisonPreview()
    }
    var canScrollViewport:Bool {
        contextCommandsAllowed && !filtering && alignment != nil && !lineWrapping.isGeometryPending && !viewportScrolls.isEmpty
    }
    private var viewportScrolls:[NSScrollView] {
        guard let window,window.isVisible,!window.isMiniaturized else{return []}
        return [true,false].compactMap {base in
            guard let scroll=scrolls[base],ownsViewport(scroll,base:base),ownsEditor(scroll,base:base),
                  !scroll.isHiddenOrHasHiddenAncestor,let view=scroll.documentView as? FileComparisonTextView,
                  !view.isHiddenOrHasHiddenAncestor,view.paneInputAllowed else{return nil}
            return scroll
        }
    }
    func pointerIdentity(for source:NSScrollView)->MergePointerScrollIdentity? {
        guard let window,window.isVisible,!window.isMiniaturized,
              viewportScrolls.contains(where:{$0 === source}) else{return nil}
        lineWrapping.prepareForInput()
        guard canScrollViewport,viewportScrolls.contains(where:{$0 === source}),
              let view=source.documentView as? FileComparisonTextView else{return nil}
        return .init(owner:ObjectIdentifier(view),document:alignmentGeneration,
                     role:"\(paneTabEpoch):\(view.baseSide):\(storageSide(view.baseSide)):\(onePaneActive):\(singleFileMode):\(source.contentView.bounds.size):\(view.font?.fontName ?? ""):\(view.font?.pointSize ?? 0)",
                     wrapping:wrapLines,window:ObjectIdentifier(window))
    }
    func scrollPointer(_ event:NSEvent,from source:NSScrollView) {
        guard event.type == .scrollWheel,event.window == nil || event.window === window,
              event.scrollingDeltaX.isFinite,event.scrollingDeltaY.isFinite,
              pointerIdentity(for:source) != nil,!synchronizing else{return}
        (source.documentView as? FileComparisonTextView)?.beginUserNavigation()
        let targets=viewportScrolls
        guard targets.contains(where:{$0 === source}),!lineWrapping.isGeometryPending else{return}
        synchronizing=true;lineWrapping.beginViewportInput()
        defer {
            synchronizing=false;lineWrapping.endViewportInput();refreshLocatorViewport()
            syncComparisonPreview()
            let next=scrolls.mapValues{$0.contentView.bounds.minX}
            if next != previewHorizontalOffsets {previewHorizontalOffsets=next}
        }
        MergePointerScrolling.wheel(event,targets:targets,horizontalEnabled:!wrapLines)
    }
    func scrollViewport(_ direction:MergeViewportScrollCommand) {
        guard canScrollViewport,!synchronizing else{return}
        lineWrapping.prepareForInput()
        let targets=viewportScrolls
        guard !targets.isEmpty,!lineWrapping.isGeometryPending else{return}
        // An accepted explicit View/Scroll owns the viewport, without erasing
        // unrelated selection or Undo caret requests.
        reloadIntentEpoch=UUID();reloadRestoration=nil
        synchronizing=true;lineWrapping.beginViewportInput()
        defer {synchronizing=false;lineWrapping.endViewportInput();refreshLocatorViewport();syncComparisonPreview()}
        // Each pane advances from its own origin once. Disable ordinary linked
        // callbacks during the batch so the second pane cannot advance twice.
        for scroll in targets {MergeViewportScrolling.step(direction,in:scroll)}
        let next=scrolls.mapValues{$0.contentView.bounds.minX}
        if next != previewHorizontalOffsets {previewHorizontalOffsets=next}
    }
    func scrolled(_ source: NSScrollView) {
        let changes=MergePointerScrolling.originChanges(in:source)
        defer {
            syncComparisonPreview()
            refreshLocatorViewport()
            let next = scrolls.mapValues { $0.contentView.bounds.minX }
            if next != previewHorizontalOffsets { previewHorizontalOffsets = next }
        }
        guard !synchronizing,canScrollViewport,viewportScrolls.contains(where:{$0 === source}) else { return }
        synchronizing = true; defer { synchronizing = false }
        let targets=viewportScrolls
        if changes.horizontal {MergePointerScrolling.coupleHorizontal(from:source,targets:targets,horizontalEnabled:!wrapLines)}
        for target in targets where target !== source && changes.vertical {
            var point = target.contentView.bounds.origin; point.y = source.contentView.bounds.origin.y
            let constrained = target.contentView.constrainBoundsRect(NSRect(origin: point, size: target.contentView.bounds.size)).origin
            if constrained != target.contentView.bounds.origin {
                target.contentView.scroll(to: constrained); target.reflectScrolledClipView(target.contentView)
            }
        }
    }
    func clearNavigationBlockSelection(clearTextSelections: Bool = false) {
        for scroll in scrolls.values {
            if let view = scroll.documentView as? FileComparisonTextView {
                view.blockSelection.clear(in:view)
                if clearTextSelections { view.setSelectedRange(NSRange(location:view.selectedRange().location,length:0)) }
            }
        }
        selectedRows = nil
    }
    private(set) var selectingDifferenceBlock = false
    func selectMargin(rows: Range<Int>, selection: NSRange, caret: Int, base: Bool) {
        guard contextCommandsAllowed, !filtering, let scroll = scrolls[base], ownsViewport(scroll, base: base), let active = scroll.documentView as? FileComparisonTextView,
              MergeMarginGeometry.range(rows:rows,in:active) != nil, NSMaxRange(selection) <= active.string.utf16.count else { return }
        selectingDifferenceBlock = true
        defer { selectingDifferenceBlock = false; lineWrapping.recordViewportIntent() }
        activeBase = base; selectionRequest = nil
        for (side,scroll) in scrolls where !onePaneActive || !side {
            guard let view = scroll.documentView as? FileComparisonTextView, let block = MergeMarginGeometry.range(rows:rows,in:view) else { continue }
            view.blockSelection.install(block,caret:side == base ? caret:block.location,selection:side == base ? selection:nil,in:view)
        }
        updateSelection(selection,cells:displayCells(base:base));objectWillChange.send()
    }
    private func differenceTarget(_ step: Int) -> (MergeBlockNavigation.Target, Bool)? {
        guard contextCommandsAllowed, !filtering, alignment != nil,
              let view = activeFindText else { return nil }
        let base = onePaneActive ? false : scrolls[true]?.documentView === view
        let cells = displayCells(base: base)
        let selection = view.selectedRange()
        var offset = 0, row = max(0,cells.count - 1)
        for (index,cell) in cells.enumerated() {
            offset += cell.displayText.utf16.count + 1
            if selection.location < offset { row = index; break }
        }
        let visible = folding.projection.rows.map(\.sourceRow)
        return MergeBlockNavigation.target(states: cells.map(\.state), visibleRows: visible,
                                           caret: row, direction: step).map { ($0, base) }
    }
    func canNavigateDifference(_ step: Int) -> Bool { differenceTarget(step) != nil }
    func navigate(_ step: Int) {
        (activeFindText as? MergeLineNavigationProviding)?.beginUserNavigation()
        guard let (target,base) = differenceTarget(step) else { return }
        selectDifferenceBlock(target,base:base,advanceInline:true,reverseEntry:step < 0)
    }
    func selectContextBlock(at offset: Int, base: Bool) {
        guard contextCommandsAllowed, !filtering else { return }
        let cells = displayCells(base:base), lines = MergeFindLine.displayCells(cells)
        guard let row = lines.lastIndex(where: { $0.offset <= offset }),
              let block = MergeBlockNavigation.block(states:cells.map(\.state),containing:row) else { return }
        activatePane(base:base)
        clearNavigationBlockSelection(clearTextSelections:true)
        selectDifferenceBlock(block,base:base,advanceInline:false,contextOffset:offset)
    }
    private func selectDifferenceBlock(_ target: MergeBlockNavigation.Target, base: Bool, advanceInline: Bool, reverseEntry: Bool = false, contextOffset: Int? = nil) {
        lineWrapping.prepareForInput()
        selectingDifferenceBlock = true
        defer { selectingDifferenceBlock = false; lineWrapping.recordViewportIntent() }
        activeBase = base
        selectionRequest = nil
        var clickedSubline: Int?
        if let contextOffset, let view = scrolls[base]?.documentView as? NSTextView {
            let cells = displayCells(base:base)
            if cells.indices.contains(target.caret) {
                let start = cells.prefix(target.caret).reduce(0) { $0 + $1.displayText.utf16.count + 1 }
                clickedSubline = MergeWrappedCaret.subline(in:MergeWrappedCaret.starts(in:view,row:NSRange(location:start,length:cells[target.caret].displayText.utf16.count)),containing:contextOffset)
            }
        }
        for (side, scroll) in scrolls {
            guard ownsViewport(scroll, base: side), let text = scroll.documentView as? NSTextView else { continue }
            let cells = displayCells(base: side)
            guard cells.indices.contains(target.rows.lowerBound), cells.indices.contains(target.rows.upperBound - 1) else { continue }
            let start = cells.prefix(target.rows.lowerBound).reduce(0) { $0 + $1.displayText.utf16.count + 1 }
            let length = cells[target.rows].reduce(0) { $0 + $1.displayText.utf16.count + 1 } - 1
            let range = NSRange(location: start, length: max(0, length))
            guard NSMaxRange(range) <= text.string.utf16.count else { continue }
            let rowStart = cells.prefix(target.caret).reduce(0) { $0 + $1.displayText.utf16.count + 1 }
            let rowRange = NSRange(location:rowStart,length:cells[target.caret].displayText.utf16.count)
            let caret = MergeWrappedCaret.offset(in:text,row:rowRange,reverse:reverseEntry,subline:clickedSubline)
            if let view = text as? FileComparisonTextView {
                view.blockSelection.install(range,caret:caret,in:view)
            }
        }
        // Source SelectNextBlock advances within the entry line after setting
        // the block, and only when inline navigation is available.
        if advanceInline { (scrolls[base]?.documentView as? FileComparisonTextView)?.navigateInline(forward:true) }
        // One active-pane center keeps the linked viewports aligned when peer
        // lines wrap into different numbers of actual TextKit fragments.
        if let view = scrolls[base]?.documentView as? FileComparisonTextView { view.blockSelection.centerCaret(in:view) }
        if let text = scrolls[base]?.documentView as? NSTextView {
            updateSelection(text.selectedRange(), cells: displayCells(base: base))
        }
        objectWillChange.send()
    }
    var activeFindText: NSTextView? {
        let current = scrolls.filter { ownsViewport($0.value, base: $0.key) }
        return current.values.compactMap { $0.documentView as? NSTextView }.first { $0.window?.firstResponder === $0 }
            ?? (current[activeBase]?.documentView as? NSTextView)
    }
    func find(_ action: NSTextFinder.Action) {
        (activeFindText as? MergeLineNavigationProviding)?.beginUserNavigation()
        if let text = activeFindText { MergeFindInterface.perform(action, in: text) }
    }
    func replaceFindMatches(_ ranges: [NSRange], cells: [MergeSourceCell], base: Bool, replacement: String) -> Bool {
        guard canTransfer(toBase: base), let actions = editingActions(for: base), !ranges.isEmpty else { return false }
        do {
            if onePaneActive, !base, let combined {
                let edit = try combined.applying(replacement, ranges: ranges); actions.replace(edit.text, edit.caret, nil); return true
            }
            let sourceRanges = try ranges.map { try FileComparisonEditing.sourceRange($0, cells: cells) }
            let value = NSMutableString(string: draftText(base: base))
            guard sourceRanges.allSatisfy({ NSMaxRange($0) <= value.length }) else { return false }
            for range in sourceRanges.reversed() { value.replaceCharacters(in: range, with: replacement) }
            activatePane(base: base)
            let delta = sourceRanges.dropLast().reduce(0) { $0 + (replacement as NSString).length - $1.length }
            let caret = sourceRanges.last!.location + delta + (replacement as NSString).length
            actions.replace(value as String, caret, nil)
            return true
        } catch { self.error = error.localizedDescription; return false }
    }
}
struct FileComparisonPane: View {
    @ObservedObject var model: FileComparisonWindowModel
    let base: Bool
    var sourceOnly = false
    var separateEditor = false
    var body: some View {
        let content = base ? model.document?.base : model.document?.destination
        let header: String
        if model.onePaneActive, let document = model.document {
            header = model.paneHeader(base:true) + " – " + model.paneHeader(base:false)
        } else { header = model.paneHeader(base:base) }
        return VStack(alignment: .leading, spacing: 5) {
            let title=model.onePaneActive ? model.paneTitle(base:true)+" – "+model.paneTitle(base:false):model.paneTitle(base:base)
            let fileCaption=title==header ? header:title+" — "+header
            let caption=separateEditor ? String(localized: "Edit file") + " — " + fileCaption : fileCaption
            let activate=model.panePresentationAction(base:base)
            MergePaneHeader(title:caption,location:model.onePaneActive ? model.paneHelp(base:true)+"\n"+model.paneHelp(base:false):model.paneHelp(base:base),modified:model.onePaneActive ? model.paneModified(base:true) || model.paneModified(base:false):model.paneModified(base:base),active:model.focusedPresentationPane==base,kind:model.onePaneActive ? .removed:model.singleFileMode ? .neutral:base ? .removed:.added,font:model.generalPreferences.nativeFont,enabled:model.panePresentationAvailable,preferences:model.comparisonDefaults,activate:activate,actions:model.paneHeaderActions(base:base))
                .frame(maxWidth:.infinity)
            if model.alignment != nil {
                HStack(spacing: 0) {
                    FileComparisonEditor(model: model, cells: model.displayCells(base: base), base: base, separateEditor: separateEditor)
                    if separateEditor {
                        FileComparisonBlockTransfers(model: model, base: base)
                            .frame(width: 29)
                    }
                }
            } else if let content {
                if let text = content.text { FileComparisonEditor(model: model, cells: FileComparisonAlignment(base: text, destination: text).rows.map(\.base), base: base) }
                else if let image = NSImage(data: content.bytes) { Image(nsImage: image).resizable().scaledToFit().frame(maxWidth: .infinity, maxHeight: .infinity) }
                else { ScrollView { Text("Binary or unsupported text encoding · \(content.bytes.count) bytes\n\n" + content.bytes.prefix(4096).enumerated().map { ($0.offset % 16 == 0 ? "\n" : " ") + String(format: "%02X", $0.element) }.joined()).font(.system(.caption, design: .monospaced)).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading) } }
            } else { Color(nsColor: .textBackgroundColor) }
            if !sourceOnly, let alignment=model.alignment {
                let states=model.onePaneActive ? model.combined?.rows.map { $0.cell.state } ?? []:alignment.rows.map {base ? $0.base.state:$0.destination.state}
                let counts=MergeLineStatistics(states:states)
                if !counts.isEmpty {MergeLineStatisticsView(statistics:counts,palette:model.palette)}
            }
            if !sourceOnly { HStack {
                let inputReceipt=model.inputEncodingReceipt(base:base)
                MergeFormatControls(label: base ? "Base" : "Mine", encoding: model.encoding(base: base) ?? content?.encoding, text: content?.text == nil ? nil : model.draftText(base: base), editable: model.canTransfer(toBase: base), changeEncoding: { value in if let inputReceipt,model.acceptsInputEncoding(inputReceipt) {model.changeEncoding(value,base:base)} }, changeEnding: { value in if let inputReceipt,model.acceptsInputEncoding(inputReceipt) {model.changeLineEnding(value,base:base)} }, legacyEncoding:model.legacyEncoding, showFormatDialog:{ if let inputReceipt,model.acceptsInputEncoding(inputReceipt) {model.showFormatDialog(base:base)} },reloadEncoding:{ value in if let inputReceipt {model.reloadInputEncoding(value,base:base,receipt:inputReceipt)} },reloadAvailable:inputReceipt != nil,inputEncoding:model.inputEncoding(base:base) ?? content?.encoding,preferences:model.comparisonDefaults)
                Spacer()
                let tabCommand = model.captureTabCommand(base:base)
                MergeTabControls(label: base ? "Base" : "Mine", tabWidth: model.tabWidth(base: base), useSpaces: model.useSpaces(base: base), smartTab: model.smartTab(base: base), changeWidth: { model.applyTabCommand(tabCommand,base:base,action:.width($0)) }, changeSpaces: { model.applyTabCommand(tabCommand,base:base,action:.spaces($0)) }, changeSmart: { model.applyTabCommand(tabCommand,base:base,action:.smart($0)) }, writable: tabCommand.writable, editorConfigEnabled: model.editorConfigEnabled[base] == true, editorConfigLoaded: tabCommand.editorConfigLoaded, changeEditorConfig: { model.applyTabCommand(tabCommand,base:base,action:.editorConfig($0)) }).disabled(model.busy || model.confirmingQuit || model.editorConfigLoading.contains(base))
                Text("\(content?.isDeleted == true ? "Deleted" : content?.mode ?? "Absent") · \(content?.bytes.count ?? 0) saved bytes").font(.caption).foregroundStyle(.secondary)
            } }
        }.padding(8).frame(minWidth: 300, maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// One native action beside each visible difference in the lower editor. The
/// alignment and write ownership belong to the existing comparison document.
private struct FileComparisonBlockTransfers: NSViewRepresentable {
    @ObservedObject var model: FileComparisonWindowModel
    let base: Bool

    func makeNSView(context: Context) -> Gutter { Gutter(frame: .zero) }
    func updateNSView(_ gutter: Gutter, context: Context) {
        let editors = model.connectionEditors()
        gutter.bind(model: model, scroll: base ? editors.0 : editors.1, base: base)
    }
    static func dismantleNSView(_ gutter: Gutter, coordinator: ()) { gutter.retire() }

    @MainActor final class Gutter: NSView {
        private struct Anchor {
            let rows: Range<Int>
            let offset: Int
        }

        private weak var model: FileComparisonWindowModel?
        private weak var scroll: NSScrollView?
        private weak var editor: FileComparisonTextView?
        private var base = false
        private var epoch: UUID?
        private var anchors: [Anchor] = []
        private var buttons: [Int: NSButton] = [:]
        private var observations: [NSObjectProtocol] = []
        override var isFlipped: Bool { true }
        deinit { observations.forEach(NotificationCenter.default.removeObserver) }

        func bind(model: FileComparisonWindowModel, scroll: NSScrollView?, base: Bool) {
            self.model = model
            self.base = base
            let current = scroll?.documentView as? FileComparisonTextView
            if self.editor !== current || self.scroll !== scroll {
                retire()
                self.model = model
                self.scroll = scroll
                editor = current
                if let clip = scroll?.contentView, let current {
                    clip.postsBoundsChangedNotifications = true
                    clip.postsFrameChangedNotifications = true
                    current.postsFrameChangedNotifications = true
                    observe(NSView.boundsDidChangeNotification, object: clip)
                    observe(NSView.frameDidChangeNotification, object: clip)
                    observe(NSView.frameDidChangeNotification, object: current)
                }
            }
            needsLayout = true
        }

        private func observe(_ event: Notification.Name, object: NSView) {
            let token = NotificationCenter.default.addObserver(forName: event, object: object, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.needsLayout = true }
            }
            observations.append(token)
        }

        func retire() {
            observations.forEach(NotificationCenter.default.removeObserver)
            observations.removeAll()
            setVisibleButtons([])
            anchors.removeAll()
            epoch = nil
            scroll = nil
            editor = nil
            model = nil
        }

        override func draw(_ dirtyRect: NSRect) {
            NSColor.controlBackgroundColor.setFill()
            dirtyRect.fill()
        }

        private func refreshAnchors(_ differences: [Range<Int>], in text: FileComparisonTextView, epoch: UUID) {
            setVisibleButtons([])
            self.epoch = epoch
            anchors = []
            var offset = 0, index = differences.startIndex
            for (row, cell) in text.sourceCells.enumerated() {
                guard index < differences.endIndex else { break }
                if differences[index].lowerBound == row {
                    anchors.append(Anchor(rows: differences[index], offset: offset))
                    index += 1
                }
                offset += cell.displayText.utf16.count + 1
            }
        }

        private func setVisibleButtons(_ visible: Set<Int>) {
            for index in buttons.keys.filter({ !visible.contains($0) }) {
                if let button = buttons.removeValue(forKey: index) {
                    button.target = nil
                    button.action = nil
                    button.removeFromSuperview()
                }
            }
        }

        override func layout() {
            super.layout()
            guard let model, let scroll, let editor, editor.separateEditor,
                  editor.window === window, model.ownsNativeEditor(editor),
                  editor.nativePresentationEpoch == model.nativePresentationEpoch,
                  let alignment = model.alignment, let manager = editor.layoutManager,
                  let container = editor.textContainer else {
                setVisibleButtons([])
                return
            }
            let currentEpoch = model.nativePresentationEpoch
            if epoch != currentEpoch {
                refreshAnchors(alignment.differences, in: editor, epoch: currentEpoch)
            }
            guard !anchors.isEmpty else { return }
            let origin = editor.textContainerOrigin
            let clip = editor.convert(scroll.contentView.bounds, from: scroll.contentView)
            let viewport = NSRect(x: 0, y: clip.minY - origin.y, width: max(1, editor.bounds.width), height: clip.height)
            let glyphs = manager.glyphRange(forBoundingRect: viewport, in: container)
            let characters = manager.characterRange(forGlyphRange: glyphs, actualGlyphRange: nil)

            var first = 0, end = anchors.count
            while first < end {
                let middle = first + (end - first) / 2
                if anchors[middle].offset < characters.location { first = middle + 1 }
                else { end = middle }
            }
            let enabled = model.contextCommandsAllowed && model.canTransfer(toBase: base)
            let title = base ? String(localized: "Use right block") : String(localized: "Use left block")
            var visible: Set<Int> = []
            for index in first..<anchors.count {
                let anchor = anchors[index]
                guard anchor.offset < NSMaxRange(characters) else { break }
                let glyph = manager.glyphIndexForCharacter(at: anchor.offset)
                let line = manager.lineFragmentUsedRect(forGlyphAt: glyph, effectiveRange: nil)
                let center = convert(NSPoint(x: 0, y: origin.y + line.midY), from: editor).y
                let height = min(23, line.height), top = center - height / 2
                guard height > 0, top < bounds.height, top + height > 0 else { continue }
                visible.insert(index)
                let button = buttons[index] ?? makeButton(index: index, title: title)
                button.frame = NSRect(x: 3, y: top, width: 23, height: height)
                button.isEnabled = enabled
            }
            setVisibleButtons(visible)
        }

        private func makeButton(index: Int, title: String) -> NSButton {
            let symbol = base ? "arrow.left.square.fill" : "arrow.right.square.fill"
            let image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil) ?? NSImage()
            let button = NSButton(image: image, target: self, action: #selector(transfer(_:)))
            button.tag = index
            button.imagePosition = .imageOnly
            button.isBordered = false
            button.contentTintColor = .controlAccentColor
            button.toolTip = title
            button.setAccessibilityLabel(title)
            addSubview(button)
            buttons[index] = button
            return button
        }

        @objc private func transfer(_ sender: NSButton) {
            guard sender.isEnabled, buttons[sender.tag] === sender,
                  anchors.indices.contains(sender.tag), let epoch, let editor else { return }
            model?.transferSeparateBlock(anchors[sender.tag].rows, toBase: base, from: editor, epoch: epoch)
        }
    }
}

private struct FileComparisonDialog: View {
    @ObservedObject var model: FileComparisonWindowModel
    @AppStorage("TurtleGit.Comparison.CurvedInterface") private var curvedInterface = false
    @AppStorage("TurtleGit.Comparison.SourceFraction") private var sourceFraction = 0.58
    @State private var dividerStart: Double?
    init(model: FileComparisonWindowModel) {
        self.model = model
        _curvedInterface = AppStorage(wrappedValue: false, "TurtleGit.Comparison.CurvedInterface", store: model.comparisonDefaults)
        _sourceFraction = AppStorage(wrappedValue: 0.58, "TurtleGit.Comparison.SourceFraction", store: model.comparisonDefaults)
    }
    private func pane(base: Bool) -> some View { FileComparisonPane(model: model, base: base) }
    var body: some View {
        Group {
            if let images = model.imageComparison, let document = model.document {
                ImageComparisonDialog(images: images, document: document, model: model.imageViewerModel).id(images.id)
            } else { textBody }
        }.onAppear { model.loadOnAppearance() }
        .onReceive(NotificationCenter.default.publisher(for: .mergeEditorPreferencesChanged)) { _ in model.refreshPreferences() }
        .onReceive(NotificationCenter.default.publisher(for: .mergeRegexFiltersChanged)) { _ in model.refreshRegexFilters() }
        .alert("Comparison failed", isPresented: Binding(get: { model.error != nil }, set: { if !$0 { model.error = nil } })) { Button("OK") { model.error = nil } } message: { Text(model.error ?? "") }
    }
    private var textBody: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer(minLength: 0)
                Picker("Interface", selection: $curvedInterface) {
                    Text("Classic").tag(false); Text("P4Merge-style").tag(true)
                }.pickerStyle(.menu).labelsHidden().controlSize(.small).fixedSize()
                    .accessibilityLabel("Interface")
                    .disabled(model.busy || model.confirmingQuit)
            }.padding(.horizontal, 10).padding(.top, 6).padding(.bottom, 4)
            if model.pendingNewOutputAdd != nil {
                HStack {
                    Text("The result is saved. Git Add is pending.").font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    Button { model.retryNewOutputAdd() } label: { CommandLabel(title: "Retry Add", icon: .add) }
                        .disabled(!model.canRetryNewOutputAdd)
                }.padding(.horizontal, 10).padding(.bottom, 6)
            }
            if !model.nativeToolbarInstalled {
            HStack {
                Button { model.save() } label: { CommandLabel(title: "Save", icon: .mergeSave) }.disabled(!model.activeDirty)
                Menu { if !model.onePaneActive { Button("Save left pane as…") { model.saveAs(base: true) } }; Button("Save right pane as…") { model.saveAs(base: false) } } label: { CommandLabel(title: "Save As", icon: .mergeSaveAs) }.disabled(!model.canSavePaneAs)
                Button { if model.historyActionsAllowed { model.undo() } } label: { Image(nsImage: MenuIcon.mergeUndo.image() ?? NSImage()) }.help("Undo").accessibilityLabel("Undo").disabled(!model.historyActionsAllowed || !model.canUndo)
                Button { if model.historyActionsAllowed { model.redo() } } label: { Image(nsImage: MenuIcon.mergeRedo.image() ?? NSImage()) }.help("Redo").accessibilityLabel("Redo").disabled(!model.historyActionsAllowed || !model.canRedo)
                Button { model.reload() } label: { CommandLabel(title: "Reload", icon: .mergeReload) }
                Button { model.navigate(-1) } label: { CommandLabel(title: "Previous difference", icon: .mergePreviousConflict) }.disabled(!model.canNavigateDifference(-1))
                Button { model.navigate(1) } label: { CommandLabel(title: "Next difference", icon: .mergeNextConflict) }.disabled(!model.canNavigateDifference(1))
                Button { model.find(.showFindInterface) } label: { CommandLabel(title: "Find", icon: .mergeFind) }.disabled(model.alignment == nil)
                Button { model.createUnifiedPatch() } label: { CommandLabel(title: "Create patch file", icon: .patch) }.disabled(!model.canCreateUnifiedPatch)
                Spacer()
            }.padding(10).disabled(model.busy || model.confirmingQuit)
            }
            HStack {
                if curvedInterface && !model.singleFileMode && !model.onePaneActive {
                    Menu("Edit file") {
                        if model.canEdit(base: true) { Button("Edit left file") { model.setSeparateEditor(true) } }
                        if model.canEdit(base: false) { Button("Edit right file") { model.setSeparateEditor(false) } }
                        if model.separateEditorBase != nil { Button("Hide editor") { model.setSeparateEditor(nil) } }
                    }.fixedSize().disabled(!model.contextCommandsAllowed || model.alignment == nil || !(model.canEdit(base: true) || model.canEdit(base: false)))
                } else {
                    Toggle("Enable editing", isOn: $model.editingEnabled).disabled(model.editableBase == nil || model.busy || model.confirmingQuit)
                }
                Spacer()
                MergeInlineControls(enabled: model.showInlineDiff, word: model.inlineWordDiff, applyEnabled: model.setInlineDiff, applyWord: model.setInlineWordDiff).disabled(model.singleFileMode || model.filtering || model.alignment == nil)
                Menu("Inline navigation") {
                    Button { model.navigateInline(forward: true) } label: { CommandLabel(title: "Next inline difference", icon: .mergeNextInline) }.disabled(!model.canNavigateInline(forward: true))
                    Button { model.navigateInline(forward: false) } label: { CommandLabel(title: "Previous inline difference", icon: .mergePreviousInline) }.disabled(!model.canNavigateInline(forward: false))
                }.fixedSize().disabled(model.onePaneActive || model.filtering || model.alignment == nil)
                Toggle("Two-pane view", isOn: Binding(get: { !model.onePaneMode }, set: { model.switchPaneMode(!$0) })).disabled(model.singleFileMode || model.filtering || model.alignment == nil)
                Toggle("Line diff bar", isOn: $model.showLineDiffBar).disabled(model.singleFileMode || model.onePaneActive)
                Toggle("Line numbers", isOn: $model.showLineNumbers)
            }.toggleStyle(.checkbox).padding(.horizontal, 10).padding(.bottom, 8)
            HStack {
                MergeViewControls(preferences: model.locatorPreferences, apply: model.setLocatorPreferences, whitespace: model.whitespaceDisplay, applyWhitespace: model.setWhitespaceDisplay, wrapLines: model.wrapLines, applyWrap: model.setWrapLines, collapsed: model.folding.collapsed, applyCollapsed: model.setCollapsed, movedBlocks:model.showMovedBlocks, canChangeMovedBlocks:model.canChangeMovedBlocks, applyMovedBlocks:model.setMovedBlocks, toolbarVisible:model.showToolbar, applyToolbar:model.setToolbarVisible, statusBarVisible:model.showStatusBar, applyStatusBar:model.setStatusBarVisible, canSwitchSides:model.canSwitchSides, switchSides:model.switchSides).disabled(model.busy || model.confirmingQuit)
                MergeComparisonControls(options: model.comparisonOptions, apply: model.setComparisonOptions, supportsComments: model.supportsComments).disabled(model.busy || model.confirmingQuit)
                Menu {
                    Button { model.selectRegexFilter(nil) } label: {
                        if model.regexFilterName == nil { Label("No Filter", systemImage: "checkmark") } else { Text("No Filter") }
                    }
                    ForEach(model.regexFilters) { filter in
                        Button { model.selectRegexFilter(filter.name) } label: {
                            if MergeRegexFilters.sameName(model.regexFilterName,filter.name) { Label(filter.name, systemImage: "checkmark") } else { Text(filter.name) }
                        }
                    }
                    Divider(); Button("Edit Filters…") { model.manageRegexFilters() }
                } label: { Text("Regex Filter: " + (model.regexFilterName ?? "No Filter")) }
                .fixedSize().disabled(model.busy || model.confirmingQuit)
                if model.filtering { ProgressView().controlSize(.small); Text("Comparing…").font(.caption) }
                Spacer()
            }.padding(.horizontal, 10).padding(.bottom, 8)
            HStack {
                Menu {
                    Button { model.useOtherBlock() } label: { CommandLabel(title: "Use other block", icon: .mergeUseTheirs) }
                    Button { model.useOtherBlock(.currentThenOther) } label: { CommandLabel(title: "Use both blocks, this one first", icon: .mergeMineThenTheirs) }
                    Button { model.useOtherBlock(.otherThenCurrent) } label: { CommandLabel(title: "Use both blocks, this one last", icon: .mergeTheirsThenMine) }
                } label: { CommandLabel(title: "Use other block", icon: .mergeUseTheirs) }.disabled(!model.oppositeViewCommandsAllowed || !model.canTransfer || model.transferRows == nil)
                Button { model.useOtherFile() } label: { CommandLabel(title: "Use other file", icon: .mergeUseTheirs) }.disabled(!model.oppositeViewCommandsAllowed || !model.canTransfer)
                Spacer()
            }.padding(.horizontal, 10).padding(.bottom, 8)
            Divider()
            if curvedInterface, let editorBase = model.separateEditorBase {
                comparisonWithEditor(base: editorBase)
            } else {
                comparisonSources(previewing: nil)
            }
            if model.showStatusBar {
                Divider()
                HStack {
                    if model.busy { ProgressView().controlSize(.small) }
                    Text(model.filtering ? "Comparing…" : model.alignment.map { "\($0.differences.count) difference(s)" } ?? "").font(.caption)
                    MergePaneStatus(column:model.paneStatusColumn,marked:model.paneStatusMarked)
                    Spacer()
                    MergeTypingModeControl(overwrite:model.overwriteModes[model.activeBase] == true,enabled:model.canTransfer(toBase:model.activeBase),toggle:{ model.overwriteModes[model.activeBase] = !(model.overwriteModes[model.activeBase] ?? false) })
                    Text(model.dirty ? "Modified · working file not saved" : model.separateEditorBase != nil || model.editingEnabled && model.editableBase != nil ? "Editing working file" : "Read-only comparison").font(.caption).foregroundStyle(.secondary)
                }.padding(8)
            }
        }
    }
    private func comparisonWithEditor(base: Bool) -> some View {
        GeometryReader { geometry in
            let height = max(0, geometry.size.height - 7)
            let fraction = min(0.7, max(0.3, sourceFraction))
            VStack(spacing: 0) {
                comparisonSources(previewing: base).frame(height: height * fraction)
                Divider().frame(height: 7).background(Color(nsColor: .separatorColor).opacity(0.35))
                    .contentShape(Rectangle())
                    .gesture(DragGesture(minimumDistance: 0).onChanged { value in
                        if dividerStart == nil { dividerStart = fraction }
                        sourceFraction = min(0.7, max(0.3, (dividerStart ?? fraction) + value.translation.height / max(1, height)))
                    }.onEnded { _ in dividerStart = nil })
                    .accessibilityElement(children: .ignore).accessibilityLabel("Comparison and editor divider")
                    .accessibilityAdjustableAction { direction in
                        sourceFraction = min(0.7, max(0.3, fraction + (direction == .increment ? 0.05 : -0.05)))
                    }
                FileComparisonPane(model: model, base: base, separateEditor: true)
                    .id(base).frame(height: height * (1 - fraction))
            }
        }
    }
    private func comparisonSources(previewing side: Bool?) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                if model.locatorPreferences.visible {
                    MergeLocatorBar(map: model.locatorMap, viewport: model.locatorViewport, highlights: model.locatorHighlights, fishEye: model.locatorPreferences.fishEye,
                                    enabled: !model.busy && !model.filtering && !model.confirmingQuit, navigate: model.scrollLocator,palette:model.palette)
                        .frame(width: 44).help("Left and right file overview; click or drag to scroll")
                }
                if !model.singleFileMode && !model.onePaneActive {
                    if curvedInterface {
                        HStack(spacing: 0) {
                            comparisonSource(base: true, previewing: side)
                            CurvedDiffConnections(editors: model.comparisonSourceEditors, blocks: model.alignment?.differences ?? []).frame(width: 52)
                            comparisonSource(base: false, previewing: side)
                        }
                    } else { MergeComparisonSplit(model: model) }
                } else { pane(base:false) }
            }
            if model.showLineDiffBar && !model.singleFileMode && !model.onePaneActive {
                Divider()
                MergeLineDiffBar(model: model).frame(height: MergeLineDiffPreview.lineHeight(model.generalPreferences.nativeFont) * 2)
            }
        }
    }
    @ViewBuilder private func comparisonSource(base: Bool, previewing side: Bool?) -> some View {
        if side == base {
            VStack(alignment: .leading, spacing: 5) {
                let title = model.paneTitle(base: base), header = model.paneHeader(base: base)
                MergePaneHeader(title: title == header ? header : title + " — " + header, location: model.paneHelp(base: base), modified: model.paneModified(base: base), active: false, kind: base ? .removed : .added, font: model.generalPreferences.nativeFont, enabled: false, preferences: model.comparisonDefaults, activate: { false }, actions: model.paneHeaderActions(base: base))
                    .frame(maxWidth: .infinity)
                FileComparisonSourcePreview(model: model, base: base).id(base)
            }.padding(8).frame(minWidth: 300, maxWidth: .infinity, maxHeight: .infinity)
        } else {
            FileComparisonPane(model: model, base: base, sourceOnly: side != nil)
        }
    }
}

/// A read-only view of the edited side in the top comparison. The actual
/// draft and all mutations stay with the native FileComparisonEditor below.
private struct FileComparisonSourcePreview: NSViewRepresentable {
    @ObservedObject var model: FileComparisonWindowModel
    let base: Bool

    final class ScrollView: NSScrollView {
        weak var model: FileComparisonWindowModel?
        var base = false
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            if window == nil { model?.unregisterComparisonPreview(self) }
            else { model?.registerComparisonPreview(self, base: base) }
        }
        override func scrollWheel(with event: NSEvent) { model?.scrollComparisonPreview(event, from: self) }
    }

    final class TextView: NSTextView {
        let cache = MergeEditorPresentationCache()
        let folds = MergeFoldTextLayout()
        let whitespace = MergeWhitespaceRenderer()
        var missingOffsets: [Int] = []
        override func draw(_ dirtyRect: NSRect) {
            super.draw(dirtyRect)
            whitespace.draw(in: self, dirtyRect: dirtyRect)
            MergeInlineTicks.draw(in: self, offsets: missingOffsets, dirtyRect: dirtyRect)
            folds.draw(in: self, dirtyRect: dirtyRect)
        }
    }

    func makeNSView(context: Context) -> ScrollView {
        let view = TextView()
        view.isEditable = false; view.isRichText = false
        view.textContainerInset = NSSize(width: 8, height: 8)
        view.isVerticallyResizable = true; view.isHorizontallyResizable = true
        view.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        view.textContainer?.widthTracksTextView = false; view.textContainer?.containerSize = view.maxSize
        view.setAccessibilityLabel(base ? "Base file" : "Destination file")
        let scroll = ScrollView()
        scroll.model = model; scroll.base = base; scroll.documentView = view
        scroll.contentView.postsBoundsChangedNotifications = true
        scroll.borderType = .bezelBorder
        scroll.hasVerticalRuler = true; scroll.rulersVisible = true
        scroll.verticalRulerView = MergeLineRuler(scrollView: scroll, orientation: .verticalRuler)
        return scroll
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView: ScrollView, context: Context) -> CGSize? {
        guard let width = proposal.width, let height = proposal.height, width.isFinite, height.isFinite else { return nil }
        return CGSize(width: max(0, width), height: max(0, height))
    }

    func updateNSView(_ scroll: ScrollView, context: Context) {
        guard let view = scroll.documentView as? TextView else { return }
        let cells = model.displayCells(base: base), peers = model.displayCells(base: !base)
        let style = MergeEditorPresentationCache.Style(font: model.generalPreferences.nativeFont, tabWidth: model.tabWidth(base: base), inline: model.showInlineDiff && !model.filtering, word: model.inlineWordDiff, maximumInlineLength: model.generalPreferences.maximumInlineLength, palette: model.palette.revision, mode: base ? 0 : 1)
        let rendered = view.cache.value(text: "", cells: cells, peers: peers, style: style) {
            .init(text: FileComparisonEditor.attributed(cells, font: style.font, model: model, base: base), missingOffsets: FileComparisonEditor.missingOffsets(cells, model: model, base: base))
        }
        view.missingOffsets = rendered.missingOffsets
        view.backgroundColor = model.palette.color(.normal); scroll.backgroundColor = view.backgroundColor
        view.whitespace.palette = model.palette; view.whitespace.removal = base
        view.whitespace.highlightEndings = model.showInlineDiff
        view.whitespace.update(text: rendered.text.string, cells: cells, otherCells: peers, preferences: model.whitespaceDisplay)
        model.updateFolding()
        view.folds.installPresentation(rendered.text, font: style.font, in: view, controller: model.folding)
        if let ruler = scroll.verticalRulerView as? MergeLineRuler {
            ruler.showNumbers = model.showLineNumbers
            ruler.updateRecords(cells, peers: peers)
            ruler.sourceNumbers = cells.map(\.lineNumber)
            ruler.updateMetrics(for: view)
        }
        model.lineWrapping.update(scroll, key: "Comparison source preview", aligned: true, enabled: model.wrapLines)
        model.registerComparisonPreview(scroll, base: base)
        view.needsDisplay = true
    }

    static func dismantleNSView(_ scroll: ScrollView, coordinator: ()) {
        scroll.model?.unregisterComparisonPreview(scroll)
        scroll.model = nil
    }
}
struct FileComparisonEditor: NSViewRepresentable {
    @ObservedObject var model: FileComparisonWindowModel
    let cells: [MergeSourceCell]
    let base: Bool
    var separateEditor = false
    func makeNSView(context: Context) -> NSScrollView {
        context.coordinator.base = base
        let view = FileComparisonTextView(); view.isEditable = false; view.isRichText = false
        view.model = model; view.baseSide = base; view.separateEditor = separateEditor
        view.curvedPresentation=model.comparisonDefaults.bool(forKey:"TurtleGit.Comparison.CurvedInterface")
        view.allowsUndo = true; view.delegate = context.coordinator
        view.isAutomaticQuoteSubstitutionEnabled = false; view.isAutomaticDashSubstitutionEnabled = false
        view.isAutomaticSpellingCorrectionEnabled = false
        view.font = model.generalPreferences.nativeFont
        view.textContainerInset = NSSize(width: 8, height: 8)
        view.isVerticallyResizable = true; view.isHorizontallyResizable = true
        view.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        view.textContainer?.widthTracksTextView = false; view.textContainer?.containerSize = view.maxSize
        view.usesFindBar = true; view.isIncrementalSearchingEnabled = true
        view.setAccessibilityLabel(separateEditor ? String(localized: "Edit file") : base ? "Base file" : "Destination file")
        let scroll = MergePointerScrollView(); scroll.documentView = view; scroll.hasVerticalScroller = true; scroll.hasHorizontalScroller = true
        scroll.borderType = .bezelBorder; scroll.findBarPosition = .belowContent
        scroll.hasVerticalRuler = true; scroll.verticalRulerView = MergeLineRuler(scrollView: scroll, orientation: .verticalRuler)
        scroll.contentView.postsBoundsChangedNotifications = true
        context.coordinator.scroll = scroll
        context.coordinator.bind(scroll, base: base)
        view.history = context.coordinator.history
        NotificationCenter.default.addObserver(context.coordinator, selector: #selector(Coordinator.scrolled(_:)), name: NSView.boundsDidChangeNotification, object: scroll.contentView)
        model.register(scroll, base: base)
        return scroll
    }
    func sizeThatFits(_ proposal: ProposedViewSize, nsView: NSScrollView, context: Context) -> CGSize? {
        guard let width = proposal.width, let height = proposal.height, width.isFinite, height.isFinite else { return nil }
        return CGSize(width: max(0, width), height: max(0, height))
    }
    func updateNSView(_ scroll: NSScrollView, context: Context) {
        guard let view = scroll.documentView as? NSTextView, let presentationCache = (view as? MergeEditorPresentationProviding)?.presentationCache else { return }
        (view as? FileComparisonTextView)?.baseSide = base
        (view as? FileComparisonTextView)?.separateEditor = separateEditor
        view.setAccessibilityLabel(separateEditor ? String(localized: "Edit file") : base ? "Base file" : "Destination file")
        context.coordinator.bind(scroll, base: base)
        let background = model.palette.color(MergeSourceState.normal), foreground = model.palette.foreground(.normal)
        if view.backgroundColor != background { view.backgroundColor = background }
        scroll.drawsBackground = true; scroll.backgroundColor = background
        scroll.contentView.drawsBackground = true; scroll.contentView.backgroundColor = background
        if view.insertionPointColor != foreground { view.insertionPointColor = foreground }
        if !model.wrapLines { DispatchQueue.main.async { model.refreshLocatorViewport() } }
        // Hosting can deliver a previously captured View value after an edit.
        // Read the current alignment and preserve the selection in source
        // coordinates before replacing attributed display text.
        let sourceSelection=(view as? FileComparisonTextView).flatMap{context.coordinator.capturePresentationSelection(in:$0)}
        let cells = model.alignment == nil ? self.cells : model.displayCells(base: base)
        context.coordinator.cells = cells; context.coordinator.base = base
        if let target = view as? FileComparisonTextView, target.blockGeneration != model.alignmentGeneration {
            target.blockSelection.clear(in:target); target.invalidateNavigationRevision(); target.blockGeneration = model.alignmentGeneration
        }
        (view as? FileComparisonTextView)?.sourceCells = cells
        if let renderer = (view as? MergeWhitespaceDisplaying)?.whitespaceRenderer {
            renderer.palette = model.palette
            if renderer.preferences != model.whitespaceDisplay || renderer.removal != base || renderer.highlightEndings != model.showInlineDiff { view.needsDisplay = true }
            renderer.update(text: cells.map(\.displayText).joined(separator: "\n") + (cells.isEmpty ? "" : "\n"), cells: cells,
                            otherCells: model.onePaneActive ? nil : model.alignment?.rows.map { base ? $0.destination : $0.base }, preferences: model.whitespaceDisplay)
            renderer.removal = base; renderer.highlightEndings = model.showInlineDiff
        }
        (view as? FileComparisonTextView)?.mergeFindController?.updateGates()
        let peerCells = model.onePaneActive || model.singleFileMode ? nil : model.displayCells(base: !base)
        let style = MergeEditorPresentationCache.Style(font: model.generalPreferences.nativeFont, tabWidth: model.tabWidth(base: base), inline: model.showInlineDiff && !model.filtering, word: model.inlineWordDiff, maximumInlineLength: model.generalPreferences.maximumInlineLength, palette: model.palette.revision, mode: model.onePaneActive ? 2 : base ? 0 : 1)
        let rendered = presentationCache.value(text: "", cells: cells, peers: peerCells, style: style) {
            .init(text: Self.attributed(cells, font: style.font, model: model, base: base), missingOffsets: Self.missingOffsets(cells, model: model, base: base))
        }
        let value = rendered.text
        (view as? FileComparisonTextView)?.missingOffsets = rendered.missingOffsets
        // Preserve settled folds and wrapping on an identical hosting update.
        model.updateFolding()
        let target = view as? FileComparisonTextView
        target?.presentationDepth += 1
        let presentationChanged = target?.foldLayout.installPresentation(value, font: model.generalPreferences.nativeFont, in: view, controller: model.folding) ?? false
        if presentationChanged,let target {
            context.coordinator.restorePresentationSelection(sourceSelection,in:target,cells:cells)
        }
        target?.presentationDepth -= 1
        if presentationChanged { view.needsDisplay = true }
        model.lineWrapping.geometryChanged = { [weak model] in DispatchQueue.main.async {
            model?.applyViewportNavigation(); model?.refreshLocatorViewport(); model?.invalidateLineRulers();model?.refreshPaneStatus()
        } }
        model.lineWrapping.update(scroll, key: base ? "Base" : "Mine", aligned: !model.onePaneActive && !model.singleFileMode, enabled: model.wrapLines)
        let moved = model.movedRowLinks(base:base), generation = model.alignmentGeneration
        if !scroll.rulersVisible { scroll.rulersVisible = true }
        if let ruler = scroll.verticalRulerView as? MergeLineRuler {
            ruler.showNumbers = model.showLineNumbers
            ruler.movedRows = moved.mapValues(\.tooltip)
            ruler.followMovedRow = { [weak model] row in model?.followMovedBlock(row:row,base:base,generation:generation) }
            ruler.updateRecords(cells,peers:peerCells)
        }
        (scroll.verticalRulerView as? MergeLineRuler)?.sourceNumbers = cells.map(\.lineNumber)
        (scroll.verticalRulerView as? MergeLineRuler)?.updateMetrics(for: view)
        (scroll.verticalRulerView as? MergeLineRuler)?.markedRows = model.onePaneActive ? Set((model.combined?.rows ?? []).enumerated().compactMap { model.annotations(base: false).marked.contains($0.element.alignmentRow) ? $0.offset : nil }) : model.annotations(base: base).marked
        if presentationChanged { scroll.verticalRulerView?.needsDisplay = true }
        if let target=view as? FileComparisonTextView {target.nativePresentationEpoch=model.nativePresentationEpoch;target.synchronizeWritability();model.nativeEditorDidUpdate(target)}
        model.registerViewportNavigation(base: base, scroll: scroll) { [weak coordinator = context.coordinator] in coordinator?.applyViewportSelection() }
        if let target = view as? MergeFindProviding {
            target.mergeFindHighlights.annotationsChanged = { [weak model] in model?.refreshLocatorHighlights() }
            target.mergeFindHighlights.refresh(in: view)
        }
        model.refreshLocatorHighlights()
        // Run once after layout, including the first representable update.
        if model.initialNavigationPending || model.reloadPositionPending || model.hasHistoryCaret(base: base) || model.alignmentSelections[base]?.id != context.coordinator.appliedSelection {
            context.coordinator.scheduleViewportSelection()
        }
    }
    static func dismantleNSView(_ scroll: NSScrollView, coordinator: Coordinator) {
        coordinator.model.unregister(scroll, base: coordinator.base)
        NotificationCenter.default.removeObserver(coordinator)
        if let view = scroll.documentView as? FileComparisonTextView {
            view.isEditable=false;view.nativePresentationEpoch=nil
            view.mergeFindController?.close(); view.delegate = nil; view.model = nil; view.history = nil
        }
        coordinator.scroll = nil
    }
    static func inline(_ row: Int, model: FileComparisonWindowModel, base: Bool) -> MergeInlineComparison? {
        if model.onePaneActive, !base, model.showInlineDiff, let combined = model.combined, combined.rows.indices.contains(row) {
            let current = combined.rows[row], neighbor = current.base ? row + 1 : row - 1
            guard current.cell.displayText.utf16.count <= model.generalPreferences.maximumInlineLength, combined.rows.indices.contains(neighbor), combined.rows[neighbor].base != current.base,
                  current.cell.state == (current.base ? .removed : .added),
                  combined.rows[neighbor].cell.state == (current.base ? .added : .removed) else { return nil }
            let old = current.base ? current.cell.displayText : combined.rows[neighbor].cell.displayText
            let new = current.base ? combined.rows[neighbor].cell.displayText : current.cell.displayText
            return MergeInlineComparison(base: old, destination: new, word: model.inlineWordDiff, maximumLength: model.generalPreferences.maximumInlineLength)
        }
        guard let alignment = model.alignment, alignment.rows.indices.contains(row),
              (base ? alignment.rows[row].base : alignment.rows[row].destination).displayText.utf16.count <= model.generalPreferences.maximumInlineLength else { return nil }
        return model.inlineDifference(row)
    }
    static func missingOffsets(_ cells: [MergeSourceCell], model: FileComparisonWindowModel, base: Bool) -> [Int] {
        var offset = 0, result: [Int] = []
        for (index, cell) in cells.enumerated() {
            if let diff = inline(index, model: model, base: base) { result += ((model.onePaneActive && !base ? model.combined?.rows[index].base == true : base) ? diff.baseMissing : diff.destinationMissing).map { offset + $0 } }
            offset += (cell.displayText as NSString).length + 1
        }
        return result
    }
    static func attributed(_ cells: [MergeSourceCell], font: NSFont, model: FileComparisonWindowModel, base: Bool) -> NSAttributedString {
        let paragraph = NSMutableParagraphStyle(); paragraph.tabStops = []
        paragraph.defaultTabInterval = CGFloat(model.tabWidth(base: base)) * (" " as NSString).size(withAttributes: [.font: font]).width
        let value = NSMutableAttributedString(string: "")
        for (index, cell) in cells.enumerated() {
            let diff = inline(index, model: model, base: base), offset = value.length
            value.append(NSAttributedString(string: cell.displayText + "\n", attributes: [.font: font, .foregroundColor: model.palette.foreground(cell.state), .backgroundColor: diff == nil ? model.palette.color(cell.state) : model.palette.inlineCommon, .paragraphStyle: paragraph]))
            if let diff {
                let removal = model.onePaneActive && !base ? model.combined?.rows[index].base == true : base
                for range in removal ? diff.base : diff.destination { value.addAttribute(.backgroundColor, value: removal ? model.palette.inlineRemoved : model.palette.inlineAdded, range: NSRange(location: offset + range.location, length: range.length)) }
            }
        }
        return value
    }
    func makeCoordinator() -> Coordinator { Coordinator(model: model) }
    @MainActor final class Coordinator: NSObject, NSTextViewDelegate {
        let model: FileComparisonWindowModel
        private var viewportSelectionScheduled = false
        func scheduleViewportSelection() {
            guard !viewportSelectionScheduled else { return }
            viewportSelectionScheduled = true
            DispatchQueue.main.async { [weak self] in self?.viewportSelectionScheduled = false; self?.applyViewportSelection() }
        }
        var appliedSelection: UUID?
        weak var scroll: NSScrollView?
        var cells: [MergeSourceCell] = []
        var base = false
        let history: UndoManager
        init(model: FileComparisonWindowModel) { self.model = model; history = model.comparisonHistory }
        func applyViewportSelection() {
            let model = self.model, base = self.base
            guard let scroll,let owned=scroll.documentView as? FileComparisonTextView,model.ownsNativeEditor(owned),scroll.contentSize.width > 32, scroll.contentSize.height > 32,
                  let view = scroll.documentView as? FileComparisonTextView, view.blockGeneration == model.alignmentGeneration,
                  let layout = view.layoutManager, let container = view.textContainer else { return }
            layout.ensureLayout(for:container)
            model.applyInitialBlockSelection()
            if let selection = model.alignmentSelections[base], appliedSelection != selection.id {
                appliedSelection = selection.id
                let start = FileComparisonEditing.displayOffset(sourceOffset: selection.sourceRange.location, cells: cells)
                let end = FileComparisonEditing.displayOffset(sourceOffset: NSMaxRange(selection.sourceRange), cells: cells)
                view.setSelectedRange(NSRange(location: min(start, (view.string as NSString).length), length: max(0, min(end, (view.string as NSString).length) - min(start, (view.string as NSString).length))))
                model.sourceLineDidApply(selection.id)
                if selection.scroll { view.scrollRangeToVisible(view.selectedRange()) }
                DispatchQueue.main.async { if model.alignmentSelections[base]?.id == selection.id { model.alignmentSelections.removeValue(forKey: base) } }
            }
            if model.editableBase == base, let caret = model.selectionRequest {
                let offset = FileComparisonEditing.displayOffset(sourceOffset: caret, cells: cells)
                view.setSelectedRange(NSRange(location: min(offset, (view.string as NSString).length), length: 0))
                view.scrollRangeToVisible(view.selectedRange())
                DispatchQueue.main.async { if model.selectionRequest == caret { model.selectionRequest = nil } }
            }
            model.restoreHistoryCaret(base:base,view:view,cells:cells)
            model.applyReloadPosition(base:base,view:view,cells:cells)
        }
        @objc func scrolled(_ notification: Notification) { if let scroll { model.scrolled(scroll) } }
        func textView(_ textView: NSTextView, shouldChangeTextIn affectedCharRange: NSRange, replacementString: String?) -> Bool {
            guard let view=textView as? FileComparisonTextView,view.model === model,view.baseSide==base,view.nativeMutationAllowed else {return false}
            if affectedCharRange.length == 0 && (replacementString ?? "").isEmpty { return false }
            do {
                if !model.filtering, let alignment = model.alignment {
                    let edit = try FileComparisonInPlaceEdit(alignment:alignment,combined:model.onePaneActive && !base ? model.combined : nil,base:base,range:affectedCharRange,replacement:replacementString ?? "")
                    replace(edit.text,caret:edit.caret,typing:true,presentation:model.presentation(for:edit,base:base),displayCaret:edit.displayCaret)
                    return false
                }
                let edit: (text: String, caret: Int)
                if model.onePaneActive, !base, let combined = model.combined { edit = try combined.applying(replacementString ?? "", ranges: [affectedCharRange]) }
                else { edit = try FileComparisonEditing.applying(replacementString ?? "", range: affectedCharRange, cells: cells) }
                replace(edit.text, caret: edit.caret, typing: true)
            } catch { model.error = error.localizedDescription }
            return false
        }
        func textViewDidChangeSelection(_ notification: Notification) {
            guard let view = notification.object as? FileComparisonTextView,view.presentationDepth==0,model.ownsNativeEditor(view),view.nativePresentationEpoch==model.nativePresentationEpoch else{return}
            if !model.selectingDifferenceBlock { (view as? FileComparisonTextView)?.foldLayout.reveal(selection: view.selectedRange(), in: view) }
            let range = view.selectedRange(), cells = cells, generation = model.alignmentGeneration
            // A user's new selection supersedes the caret requested by the
            // preceding edit. Clear it synchronously before a queued hosting
            // update can collapse that selection while the engine is pending.
            if let caret = model.selectionRequest,
               let source = try? FileComparisonEditing.sourceRange(range, cells: cells),
               source.length > 0 || source.location != caret {
                model.selectionRequest = nil
            }
            let epoch=model.nativePresentationEpoch
            DispatchQueue.main.async { if self.model.ownsNativeEditor(view),view.nativePresentationEpoch==epoch,self.model.nativePresentationEpoch==epoch,self.model.activeBase == self.base, self.model.alignmentGeneration == generation, view.selectedRange() == range { self.model.updateSelection(range, cells: cells) } }
        }
        func updateUndoState() { model.updateHistoryState() }
        func bind(_ scroll: NSScrollView, base: Bool) {
            self.scroll = scroll; self.base = base
            model.register(scroll, base: base)
            guard !model.ownsEditor(scroll, base: base) else { return }
            let current: () -> Coordinator? = { [weak self, weak scroll] in
                guard let self,let scroll,self.base==base,let view=scroll.documentView as? FileComparisonTextView,self.model.ownsNativeEditor(view) else{return nil}
                if view.nativePresentationEpoch != self.model.nativePresentationEpoch {self.installCurrentPresentation()}
                return view.nativePresentationEpoch==self.model.nativePresentationEpoch ? self:nil
            }
            model.registerEditor(base: base, scroll: scroll, actions: .init(
                replace: { text, caret, cleared in current()?.replace(text, caret: caret, cleared: cleared) },
                type: { text, caret in current()?.replace(text, caret: caret, typing: true) },
                annotate: { value in current()?.annotate(value) },
                keep: { text in current()?.replace(text, caret: 0, clearMarks: true) },
                resolveForSave: { text in current()?.replace(text, caret: 0, clearMarks: true, resolvingSave: true) },
                format: { text,encoding,name in current()?.replace(text,caret:0,actionName:name,encoding:encoding) }
            ))
        }
        fileprivate struct PresentationSelection {
            let sourceRange:NSRange,view:ObjectIdentifier,window:ObjectIdentifier
            let document:UUID,presentation:UUID,generation:Int,base:Bool
        }
        fileprivate func capturePresentationSelection(in view:FileComparisonTextView)->PresentationSelection? {
            guard model.ownsNativeEditor(view),let window=view.window,
                  let source=try? FileComparisonEditing.sourceRange(view.selectedRange(),cells:view.sourceCells) else{return nil}
            return .init(sourceRange:source,view:ObjectIdentifier(view),window:ObjectIdentifier(window),
                         document:model.nativeDocumentIdentity,presentation:model.nativePresentationEpoch,
                         generation:model.alignmentGeneration,base:base)
        }
        fileprivate func restorePresentationSelection(_ receipt:PresentationSelection?,in view:FileComparisonTextView,cells:[MergeSourceCell]) {
            guard let receipt,receipt.view==ObjectIdentifier(view),receipt.window==view.window.map(ObjectIdentifier.init),
                  receipt.document==model.nativeDocumentIdentity,receipt.presentation==model.nativePresentationEpoch,
                  receipt.generation==model.alignmentGeneration,receipt.base==base,view.baseSide==base,
                  model.ownsNativeEditor(view) else{return}
            let length=view.string.utf16.count
            let start=min(FileComparisonEditing.displayOffset(sourceOffset:receipt.sourceRange.location,cells:cells),length)
            let end=min(FileComparisonEditing.displayOffset(sourceOffset:NSMaxRange(receipt.sourceRange),cells:cells),length)
            let range=NSRange(location:start,length:max(0,end-start))
            // Restore while presentation callbacks are suppressed. Explicit
            // history, initial navigation and queued source selections still
            // run afterward and take precedence over this passive preservation.
            if view.selectedRange() != range {view.setSelectedRange(range)}
        }
        func installCurrentPresentation() {
            guard let scroll,let view=scroll.documentView as? FileComparisonTextView,model.ownsNativeEditor(view) else{return}
            let selection=capturePresentationSelection(in:view)
            cells = model.displayCells(base: base); view.sourceCells = cells
            if view.blockGeneration != model.alignmentGeneration { view.blockSelection.clear(in: view); view.invalidateNavigationRevision(); view.blockGeneration = model.alignmentGeneration }
            view.presentationDepth += 1
            let changed=view.foldLayout.installPresentation(FileComparisonEditor.attributed(cells, font: view.font ?? model.generalPreferences.nativeFont, model: model, base: base), font: view.font ?? model.generalPreferences.nativeFont, in: view, controller: model.folding)
            if changed {restorePresentationSelection(selection,in:view,cells:cells)}
            view.presentationDepth -= 1
            view.missingOffsets = FileComparisonEditor.missingOffsets(cells, model: model, base: base)
            view.whitespaceRenderer.update(text: view.string, cells: cells, otherCells: model.onePaneActive ? nil : model.displayCells(base: !base), preferences: model.whitespaceDisplay)
            view.nativePresentationEpoch=model.nativePresentationEpoch;view.synchronizeWritability()
            model.restoreHistoryCaret(base: base, view: view, cells: cells)
        }
        func annotate(_ value:FileComparisonEditing.Annotations) {
            guard model.canTransfer(toBase:base),let view = scroll?.documentView as? FileComparisonTextView else {return}
            let selection = view.selectedRange(),block = view.mergeSelectedBlockRange
            let sourceCaret = (try? FileComparisonEditing.sourceRange(NSRange(location:selection.location,length:0),cells:cells).location) ?? 0
            replace(model.draftText(base:base),caret:sourceCaret,restored:value,presentation:model.captureEditingPresentation(),displayCaret:selection.location,actionName:"Mark block")
            view.setSelectedRange(selection)
            if let block {view.blockGeneration = model.alignmentGeneration;view.blockSelection.install(block,caret:selection.location,in:view)}
            model.updateSelection(selection,cells:cells)
        }
        func cycleEnding(_ edit:FileComparisonLineEndingEdit,displayCaret:Int) {
            guard model.canTransfer(toBase:base),let old = model.captureEditingPresentation() else {return}
            var annotations = old.annotations,revisions = old.revisions
            if edit.combined != nil {
                for side in [true,false] { annotations[side] = model.annotations(base:side).remapped(from:old.alignment,to:edit.alignment,targetBase:side,typing:false) }
            }
            var changed = annotations[base] ?? .init();changed.edited.insert(edit.alignmentRow);annotations[base] = changed;revisions[base] = UUID()
            // The combined display keeps its record order even when its
            // alignment indices change; retained links use display coordinates.
            let links = edit.combined == nil ? old.moveLinks : [false:model.movedRowLinks(base:false)]
            let next = FileComparisonWindowModel.EditingPresentation(alignment:edit.alignment,combined:edit.combined,annotations:annotations,revisions:revisions,moves:old.moves,moveLinks:links)
            let sourceCaret = (try? FileComparisonEditing.sourceRange(NSRange(location:displayCaret,length:0),cells:cells).location) ?? 0
            replace(edit.text,caret:sourceCaret,presentation:next,displayCaret:displayCaret,actionName:"Cycle line ending")
        }
        func replace(_ text: String, caret: Int, restored: FileComparisonEditing.Annotations? = nil, cleared: Range<Int>? = nil, typing: Bool = false, clearMarks: Bool = false, resolvingSave: Bool = false, presentation: FileComparisonWindowModel.EditingPresentation? = nil, displayCaret: Int? = nil, actionName:String = "Edit comparison",encoding:ComparisonTextEncoding? = nil) {
            guard let scroll,let native=scroll.documentView as? FileComparisonTextView,model.ownsNativeEditor(native),native.nativePresentationEpoch==model.nativePresentationEpoch,model.canEdit(base:base),resolvingSave || model.contextCommandsAllowed else{return}
            let old = model.draftText(base: base), previous = model.annotations(base: base), oldAlignment = model.alignment
            let encodingChanged=encoding.map{$0 != model.encoding(base:base)} ?? false
            if let encoding {do {_ = try encoding.encode(text)}catch {model.error=error.localizedDescription;return}}
            var next = previous
            if clearMarks { next.marked = [] }
            if let cleared { next.marked.subtract(cleared); next.edited.subtract(cleared) }
            let textChanged = !old.utf8.elementsEqual(text.utf8)
            guard textChanged || encodingChanged || restored != nil || next != previous || presentation != nil || typing else { return }
            if !textChanged, !encodingChanged, (restored ?? next) == previous, presentation == nil, !typing { return }
            history.beginUndoGrouping(); defer { history.endUndoGrouping(); updateUndoState() }
            model.registerEditingHistory(base: base, fallbackCaret: caret)
            history.setActionName(actionName)
            model.updateDraft(text, base: base)
            if let encoding {do {try model.setEditingEncoding(encoding,base:base)}catch {model.error=error.localizedDescription;return}}
            if model.activeBase == base { model.selectionRequest = caret }
            if let presentation { model.installEditingPresentation(presentation) }
            else { model.rebuildAlignment() }
            if typing && presentation == nil { model.recordTypingEdit(base:base) }
            if presentation == nil, let oldAlignment, let alignment = model.alignment { model.remapOtherAnnotations(from: oldAlignment, to: alignment, changedBase: base) }
            if let restored { model.updateAnnotations(restored, base: base) }
            else if presentation == nil, let oldAlignment, let alignment = model.alignment { model.updateAnnotations(next.remapped(from: oldAlignment, to: alignment, targetBase: base, typing: typing), base: base) }
            if let alignment = model.alignment, let view = scroll.documentView as? NSTextView {
                cells = model.displayCells(base: base)
                (view as? FileComparisonTextView)?.sourceCells = cells
                view.textStorage?.setAttributedString(FileComparisonEditor.attributed(cells, font: view.font!, model: model, base: base))
                (view as? FileComparisonTextView)?.missingOffsets = FileComparisonEditor.missingOffsets(cells, model: model, base: base)
                if model.activeBase == base {
                    view.setSelectedRange(NSRange(location: min(displayCaret ?? FileComparisonEditing.displayOffset(sourceOffset: caret, cells: cells), (view.string as NSString).length), length: 0))
                    // The native editor has consumed this edit's caret. Do not
                    // replay it during a later hosting update after the user
                    // has selected another range.
                    if model.selectionRequest == caret { model.selectionRequest = nil }
                }
                if let native=view as? FileComparisonTextView {native.nativePresentationEpoch=model.nativePresentationEpoch;native.synchronizeWritability()}
            }
        }
        deinit { NotificationCenter.default.removeObserver(self) }
    }
}
@MainActor private final class InputEncodingMenuCommand:NSObject {
    weak var model:FileComparisonWindowModel?
    weak var view:FileComparisonTextView?
    let receipt:FileComparisonWindowModel.InputEncodingReceipt,encoding:ComparisonTextEncoding,reload:Bool
    private var used=false
    init(model:FileComparisonWindowModel,view:FileComparisonTextView,receipt:FileComparisonWindowModel.InputEncodingReceipt,encoding:ComparisonTextEncoding,reload:Bool) {self.model=model;self.view=view;self.receipt=receipt;self.encoding=encoding;self.reload=reload}
    @objc func chooseInputEncoding(_ sender:NSMenuItem) {
        guard !used,let model,let view,view.model === model,view.baseSide==receipt.base,view.window === model.window,let scroll=view.enclosingScrollView,model.ownsEditor(scroll,base:receipt.base),model.acceptsInputEncoding(receipt) else{return}
        used=true
        let reinterpret=reload || (NSApp.currentEvent?.modifierFlags ?? NSEvent.modifierFlags).contains(.control)
        if reinterpret {model.reloadInputEncoding(encoding,base:receipt.base,receipt:receipt)}
        else {model.changeEncoding(encoding,base:receipt.base)}
    }
}

@MainActor protocol ComparisonContextMenuProviding {
    func comparisonContextMenu(defaults: UserDefaults, pasteboard: NSPasteboard) -> NSMenu
}
fileprivate final class FileComparisonTextView: MergePaneInputTextView, MergeEditorPresentationProviding, NSMenuDelegate, ComparisonContextMenuProviding, MergeLineNavigationProviding, MergeWhitespaceDisplaying, MergeFindProviding, MergeLineDiffHoverProviding, MergeInlineNavigationProviding, MergeBlockSelecting, MergeTypingProviding, MergeMarginSelecting {
    override var paneInputLayout:MergeFoldTextLayout {foldLayout}
    override var paneInputCells:[MergeSourceCell]? {sourceCells}
    override var paneInputRevision:Int {model?.alignmentGeneration ?? -1}
    override var paneInputAllowed:Bool {
        guard navigationAllowed,let model,window === model.window,let scroll=enclosingScrollView else{return false}
        return model.ownsEditor(scroll,base:baseSide) && model.ownsViewport(scroll,base:baseSide)
    }
    override var paneInputMutationAllowed:Bool {paneInputAllowed && mergeTypingAllowed}
    override func paneInputBegan(){beginUserNavigation();model?.clearNavigationBlockSelection()}
    let presentationCache = MergeEditorPresentationCache()
    var presentationDepth = 0
    var marginSelectionAllowed: Bool { navigationAllowed && window?.attachedSheet == nil }
    var marginSelectionStamp: MergeMarginStamp { .init(values:[model?.alignmentGeneration ?? -1,model?.folding.revision ?? -1,navigationIntentRevision],text:string) }
    func beginMarginSelection() { beginUserNavigation();model?.activatePane(base:baseSide) }
    func selectMargin(rows:Range<Int>,selection:NSRange,caret:Int) { model?.selectMargin(rows:rows,selection:selection,caret:caret,base:baseSide) }
    func expandMarginFold(row:Int) -> Bool {
        guard marginSelectionAllowed,let controller = foldLayout.controller,let screen = controller.projection.screenRow(containing:row) else { return false }
        return controller.expand(screenRow:screen)
    }
    var chooseNavigationLine: (NSWindow, Int) async -> Int? = MergeLineNumberPrompt.choose
    var navigationPending = false
    var navigationCells: [MergeSourceCell]? { sourceCells }
    var navigationAllowed: Bool { ownedPresentationReady && model?.contextCommandsAllowed == true && model?.filtering == false }
    private(set) var navigationIntentRevision = 0
    func invalidateNavigationRevision() { navigationIntentRevision &+= 1 }
    func beginUserNavigation() { model?.lineWrapping.prepareForInput(); invalidateNavigationRevision(); model?.cancelDeferredNavigation() }
    override func scrollWheel(with event:NSEvent) {
        if let scroll=enclosingScrollView as? MergePointerScrollView {scroll.scrollWheel(with:event);return}
        beginUserNavigation();model?.lineWrapping.beginViewportInput();defer{model?.lineWrapping.endViewportInput()};super.scrollWheel(with:event)
    }
    func didNavigateViewport() { model?.lineWrapping.recordViewportIntent() }
    @objc func goToSourceLine(_ sender: Any?) { navigateToSourceLine() }
    @objc private func expandFoldedSection(_ sender: Any?) { _ = foldLayout.expandSelection(in: self) }
    private func inlineTarget(forward: Bool) -> Int? {
        guard let model, window != nil, window?.attachedSheet == nil, model.contextCommandsAllowed,
              !model.onePaneActive, !model.filtering, model.showInlineDiff else { return nil }
        let caret = selectedRange().location
        var start = 0
        for (row, cell) in sourceCells.enumerated() {
            let length = cell.displayText.utf16.count
            if caret <= start + length {
                return model.inlineNavigationDifference(row)?.navigationOffset(from: caret - start, base: baseSide, forward: forward).map { start + $0 }
            }
            start += length + 1
        }
        return nil
    }
    func canNavigateInline(forward: Bool) -> Bool { inlineTarget(forward: forward) != nil }
    func navigateInline(forward: Bool) {
        // Automatic block-entry advancement must not cancel its own selection.
        if model?.selectingDifferenceBlock != true { beginUserNavigation() }
        guard let target = inlineTarget(forward: forward) else { return }
        model?.selectionRequest = nil
        blockSelection.moveCaret(target,in:self); scrollRangeToVisible(selectedRange())
    }
    @objc private func nextInlineDifference(_ sender: Any?) { navigateInline(forward: true) }
    @objc private func previousInlineDifference(_ sender: Any?) { navigateInline(forward: false) }

    @objc private func nextDifferenceBlock(_ sender: Any?) { model?.navigate(1) }
    @objc private func previousDifferenceBlock(_ sender: Any?) { model?.navigate(-1) }
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        guard ownedPresentationReady else{return false}
        if event.keyCode == 125 || event.keyCode == 126,
           event.modifierFlags.intersection([.command, .shift, .option, .control]) == .control {
            model?.navigate(event.keyCode == 125 ? 1 : -1); return true
        }
        let modifiers = event.modifierFlags.intersection([.command, .shift, .option, .control])
        if (event.keyCode == 98 || event.keyCode == 103), modifiers.isEmpty || modifiers == .shift || event.keyCode == 103 && modifiers == .control {
            model?.navigate(modifiers.isEmpty ? 1 : -1); return true
        }
        if modifiers == .option, event.keyCode == 125 || event.keyCode == 126 {
            model?.navigate(event.keyCode == 125 ? 1 : -1); return true
        }
        if modifiers == .control, event.charactersIgnoringModifiers?.lowercased() == "g" {
            goToSourceLine(nil); return true
        }
        if modifiers == [.control, .option], event.keyCode == 123 || event.keyCode == 124 {
            navigateInline(forward: event.keyCode == 124); return true
        }
        return super.performKeyEquivalent(with: event)
    }
    var mergeOverwrite:Bool { model?.overwriteModes[baseSide] == true }
    var mergeTypingAllowed:Bool { nativeMutationAllowed && model?.canTransfer(toBase:baseSide) == true }
    func toggleMergeOverwrite() { guard mergeTypingAllowed else {return};model?.overwriteModes[baseSide] = !mergeOverwrite;needsDisplay = true }
    private var currentEndingEdit:FileComparisonLineEndingEdit? {
        guard mergeTypingAllowed,let model,let alignment = model.alignment,let row = MergeTyping.displayRow(in:string,offset:selectedRange().location) else {return nil}
        return FileComparisonLineEndingEdit(alignment:alignment,combined:model.onePaneActive ? model.combined : nil,base:baseSide,row:row)
    }
    var canCycleCurrentEnding:Bool {
        guard mergeTypingAllowed,let row = MergeTyping.displayRow(in:string,offset:selectedRange().location),sourceCells.indices.contains(row),
              !sourceCells[row].state.isViewEmpty else {return false}
        return MergeTyping.cycledLine(sourceCells[row].text) != nil
    }
    func cycleCurrentEnding() {
        guard let edit = currentEndingEdit else {return}
        (delegate as? FileComparisonEditor.Coordinator)?.cycleEnding(edit,displayCaret:selectedRange().location)
    }
    override func drawInsertionPoint(in rect:NSRect,color:NSColor,turnedOn flag:Bool) {
        if mergeOverwrite,mergeTypingAllowed {MergeTypingCaret.draw(in:self,rect:rect,color:color,on:flag)}
        else {super.drawInsertionPoint(in:rect,color:color,turnedOn:flag)}
    }
    override func insertText(_ insertString:Any,replacementRange:NSRange) {
        guard nativeMutationAllowed else{return}
        var range = replacementRange
        let payload = (insertString as? String) ?? (insertString as? NSAttributedString)?.string
        if mergeOverwrite,mergeTypingAllowed,!hasMarkedText(),range.location == NSNotFound,let payload {
            range = MergeTyping.overwriteRange(in:string,range:selectedRange(),inserted:payload)
        }
        super.insertText(insertString,replacementRange:range)
    }
    var history: UndoManager?
    var curvedPresentation=false
    var separateEditor = false
    var nativePresentationEpoch:UUID?
    fileprivate var currentNativeOwner:Bool {model?.ownsNativeEditor(self)==true}
    fileprivate var ownedPresentationReady:Bool {
        guard let model,currentNativeOwner else{return false}
        if nativePresentationEpoch != model.nativePresentationEpoch,model.contextCommandsAllowed {(delegate as? FileComparisonEditor.Coordinator)?.installCurrentPresentation()}
        return nativePresentationEpoch==model.nativePresentationEpoch
    }
    fileprivate func synchronizeWritability() {
        let writable=model.map{ $0.ownsNativeEditor(self) && nativePresentationEpoch==$0.nativePresentationEpoch && $0.contextCommandsAllowed && $0.editingEnabled && $0.editableBase==baseSide } ?? false
        if isEditable != writable {isEditable=writable}
    }
    fileprivate var nativeMutationAllowed:Bool {
        guard let model,model.contextCommandsAllowed,currentNativeOwner else{synchronizeWritability();return false}
        if nativePresentationEpoch != model.nativePresentationEpoch {(delegate as? FileComparisonEditor.Coordinator)?.installCurrentPresentation()}
        synchronizeWritability();return isEditable
    }
    weak var model: FileComparisonWindowModel?
    var baseSide = false
    var sourceCells: [MergeSourceCell] = []
    var blockGeneration = -1
    let blockSelection = MergeBlockSelection()
    var mergeSelectedBlockRange: NSRange? { blockSelection.range(in:self) }
    var mergeBlockBoundaryRects: [NSRect] { blockSelection.boundaryRects(in:self) }
    let foldLayout = MergeFoldTextLayout()
    override func scrollRangeToVisible(_ range: NSRange) {
        if model?.selectingDifferenceBlock != true { foldLayout.reveal(selection: range, in: self, includeMarker: true) }
        super.scrollRangeToVisible(range)
    }
    private var lineDiffTracking: NSTrackingArea?
    override func updateTrackingAreas() {
        if let lineDiffTracking { removeTrackingArea(lineDiffTracking) }
        let area = NSTrackingArea(rect: .zero, options: [.mouseMoved, .mouseEnteredAndExited, .activeInKeyWindow, .inVisibleRect], owner: self)
        addTrackingArea(area); lineDiffTracking = area
        super.updateTrackingAreas()
    }
    func previewLine(atDisplayOffset offset: Int?) {
        guard ownedPresentationReady else{return}
        guard let offset, offset >= 0 else { model?.previewLine(atRow: nil); return }
        var start = 0
        for (index, cell) in sourceCells.enumerated() {
            let end = start + cell.displayText.utf16.count + 1
            if offset < end { model?.previewLine(atRow: index); return }
            start = end
        }
        model?.previewLine(atRow: nil)
    }
    override func mouseMoved(with event: NSEvent) {
        guard let layoutManager, let textContainer else { return }
        let point = convert(event.locationInWindow, from: nil)
        let local = NSPoint(x: point.x - textContainerOrigin.x, y: point.y - textContainerOrigin.y)
        let used = layoutManager.usedRect(for: textContainer)
        guard local.y >= used.minY, local.y < used.maxY else { previewLine(atDisplayOffset: nil); return }
        let offset = layoutManager.characterIndex(for: local, in: textContainer, fractionOfDistanceBetweenInsertionPoints: nil)
        previewLine(atDisplayOffset: offset)
    }
    override func mouseExited(with event: NSEvent) { previewLine(atDisplayOffset: nil) }

    let mergeFindHighlights = MergeFindHighlights()
    var mergeFindController: MergeFindWindowController?
    var mergeFindDefaults: UserDefaults { model?.comparisonDefaults ?? .standard }
    var mergeFindPaneID: Int { baseSide ? 1 : 2 }
    var mergeFindAllowed: Bool { ownedPresentationReady && !navigationPending && model?.contextCommandsAllowed == true && model?.filtering == false }
    var mergeFindWritable: Bool { mergeFindAllowed && nativeMutationAllowed }
    var mergeFindLines: [MergeFindLine] { MergeFindLine.displayCells(sourceCells) }
    func replaceFindMatches(_ ranges: [NSRange], with replacement: String) -> Bool {
        guard mergeFindWritable else { return false }
        return model?.replaceFindMatches(ranges, cells: sourceCells, base: baseSide, replacement: replacement) == true
    }
    let whitespaceRenderer = MergeWhitespaceRenderer()
    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        layoutManager?.invalidateDisplay(forCharacterRange: NSRange(location: 0, length: string.utf16.count))
        needsDisplay = true; enclosingScrollView?.contentView.needsDisplay = true
        enclosingScrollView?.verticalRulerView?.needsDisplay = true
    }

    var missingOffsets: [Int] = []
    func menuDidClose(_ menu: NSMenu) {
        guard ownedPresentationReady,let model, model.activeBase == baseSide, !model.busy, !model.confirmingQuit,
              let window, window.attachedSheet == nil else { return }
        window.makeFirstResponder(self)
        setAccessibilityFocused(true)
    }
    override func keyDown(with event: NSEvent) { guard ownedPresentationReady,model?.contextCommandsAllowed==true else {return};beginUserNavigation(); model?.lineWrapping.beginViewportInput(); defer { model?.lineWrapping.endViewportInput() }; model?.clearNavigationBlockSelection(); super.keyDown(with:event) }
    override func mouseDown(with event: NSEvent) {
        guard ownedPresentationReady,model?.contextCommandsAllowed==true else{return}
        beginUserNavigation(); model?.lineWrapping.beginViewportInput(); defer { model?.lineWrapping.endViewportInput() }
        model?.clearNavigationBlockSelection()
        model?.activatePane(base: baseSide)
        if MergeMarkedWordInterface.mouse(event, in: self) { window?.makeFirstResponder(self); return }
        if model?.contextCommandsAllowed == true, foldLayout.expand(at: event, in: self) { return }
        super.mouseDown(with: event)
    }
    @objc(undo:) func undoComparison(_ sender: Any?) {
        guard currentNativeOwner else{return};model?.synchronizeNativeEditors(installPresentation:true)
        guard model?.historyActionsAllowed==true else{return};model?.undo()
    }
    @objc(redo:) func redoComparison(_ sender: Any?) {
        guard currentNativeOwner else{return};model?.synchronizeNativeEditors(installPresentation:true)
        guard model?.historyActionsAllowed==true else{return};model?.redo()
    }
    override func validateMenuItem(_ item: NSMenuItem) -> Bool {
        if item.action == NSSelectorFromString("undo:") { return currentNativeOwner && model?.canUndo == true && model?.historyActionsAllowed == true }
        if item.action == NSSelectorFromString("redo:") { return currentNativeOwner && model?.canRedo == true && model?.historyActionsAllowed == true }
        if item.action == NSSelectorFromString("copy:") { return !(clipboardText ?? "").isEmpty }
        if item.action == NSSelectorFromString("cut:") { return nativeMutationAllowed && model?.canTransfer(toBase: baseSide) == true && !(clipboardText ?? "").isEmpty }
        if item.action == #selector(goToSourceLine(_:)) { return canNavigateToSourceLine }
        return super.validateMenuItem(item)
    }
    override func becomeFirstResponder() -> Bool {
        guard currentNativeOwner else{return false}
        let accepted = super.becomeFirstResponder()
        if accepted { model?.activatePane(base: baseSide);model?.refreshPaneStatus() }
        return accepted
    }
    override func resignFirstResponder()->Bool {
        let accepted=super.resignFirstResponder()
        if accepted {DispatchQueue.main.async{[weak model] in model?.refreshPaneStatus()}}
        return accepted
    }
    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        whitespaceRenderer.draw(in: self, dirtyRect: dirtyRect)
        MergeInlineTicks.draw(in: self, offsets: missingOffsets, dirtyRect: dirtyRect)
        foldLayout.draw(in: self, dirtyRect: dirtyRect)
        blockSelection.draw(in:self,dirtyRect:dirtyRect)
    }

    override var undoManager: UndoManager? { currentNativeOwner ? history:nil }
    override func insertTab(_ sender: Any?) { indent(remove: false) }
    override func insertBacktab(_ sender: Any?) { indent(remove: true) }
    private func indent(remove: Bool) {
        guard nativeMutationAllowed, let model, let selection = model.indent(selectedRange(), cells: sourceCells, base: baseSide, remove: remove) else { return }
        let start = FileComparisonEditing.displayOffset(sourceOffset: selection.location, cells: sourceCells)
        let end = FileComparisonEditing.displayOffset(sourceOffset: NSMaxRange(selection), cells: sourceCells)
        setSelectedRange(NSRange(location: start, length: max(0, end - start)))
    }
    override func copy(_ sender: Any?) { copySelection(to: .general) }
    override func cut(_ sender: Any?) { cutSelection(to: .general) }
    fileprivate func cutSelection(to pasteboard: NSPasteboard) {
        guard nativeMutationAllowed, model?.contextCommandsAllowed == true,
              model?.canTransfer(toBase: baseSide) == true, copySelection(to: pasteboard) else { return }
        if selectedRange().length > 0 { insertText("", replacementRange: selectedRange()) }
    }
    fileprivate var clipboardText: String? {
        guard ownedPresentationReady,let model, model.copyCommandsAllowed else { return nil }
        let rows = mergeSelectedBlockRange.flatMap { MergeBlockSelection.rows($0,cells:sourceCells) }
        return try? MergeClipboard.sourceText(selection:selectedRange(),cells:sourceCells,blockRows:rows)
    }
    @discardableResult fileprivate func copySelection(to pasteboard: NSPasteboard) -> Bool {
        guard model?.copyCommandsAllowed == true, let text = clipboardText, !text.isEmpty else { return false }
        pasteboard.clearContents(); return pasteboard.setString(text, forType: .string)
    }
    func selectContextBlock(at displayOffset: Int) {
        beginUserNavigation()
        window?.makeFirstResponder(self)
        let selected = selectedRange()
        if selected.length > 0, NSLocationInRange(displayOffset,selected) { return }
        if let block = mergeSelectedBlockRange, displayOffset >= block.location, displayOffset <= NSMaxRange(block) { return }
        model?.selectContextBlock(at:displayOffset,base:baseSide)
    }
    override func menu(for event: NSEvent) -> NSMenu? {
        guard ownedPresentationReady else { return nil }
        selectContextBlock(at:characterIndexForInsertion(at:convert(event.locationInWindow,from:nil)))
        return comparisonContextMenu(defaults:.standard,pasteboard:.general)
    }
    func comparisonContextMenu(defaults: UserDefaults, pasteboard: NSPasteboard) -> NSMenu {
        guard ownedPresentationReady,let model else { return NSMenu() }
        _=nativeMutationAllowed
        model.updateSelection(selectedRange(), cells: sourceCells)
        let menu = ComparisonClipboardMenu(); menu.autoenablesItems = false; menu.delegate = self
        let clipboard = ComparisonClipboardCommands(view: self, pasteboard: pasteboard); menu.clipboard = clipboard
        func add(_ title: String, _ action: Selector, _ icon: NSImage?, _ enabled: Bool) {
            let item = NSMenuItem(title: title, action: action, keyEquivalent: ""); item.target = self; item.image = MenuPresentationSettings.applicationContextIcons(defaults: defaults) ? icon : nil; item.isEnabled = enabled; menu.addItem(item)
        }
        let caretRow = MergeLineEndings.lineRanges(in:string).lastIndex { $0.location <= selectedRange().location }
        if let caretRow, let link = model.movedRowLinks(base:baseSide)[caretRow] {
            add("Go to moved block", #selector(goToMovedBlock(_:)), MenuIcon.mergeMoved.image(), model.contextCommandsAllowed && !model.filtering)
            menu.items.last?.representedObject = [caretRow,model.alignmentGeneration]
            menu.items.last?.toolTip = link.tooltip
            menu.addItem(.separator())
        }
        if model.folding.collapsed {
            add("Expand unchanged section", #selector(expandFoldedSection(_:)), NSImage(systemSymbolName: "chevron.down", accessibilityDescription: "Expand"), model.contextCommandsAllowed && foldLayout.canExpandSelection(in: self))
            menu.addItem(.separator())
        }
        let displayLeft = baseSide || model.onePaneActive
        let block = model.oppositeViewCommandsAllowed && model.canTransfer(toBase: false) && model.transferRows != nil
        add(displayLeft ? "Use this block" : "Use other block", #selector(useBlock), MenuIcon.mergeUseTheirs.image(), block)
        add("Use both blocks, this one first", #selector(useThisFirst), MenuIcon.mergeMineThenTheirs.image(), block)
        add("Use both blocks, this one last", #selector(useThisLast), MenuIcon.mergeTheirsThenMine.image(), block)
        if !model.onePaneActive && model.canTransfer(toBase: true) {
            menu.addItem(.separator())
            let leftBlock = model.transferRows != nil
            add(baseSide ? "Prepend right block" : "Prepend this block to left", #selector(prependRight), MenuIcon.mergeTheirsThenMine.image(), leftBlock)
            add(baseSide ? "Use right block" : "Use this block on left", #selector(replaceByRight), MenuIcon.mergeUseTheirs.image(), leftBlock)
            add(baseSide ? "Append right block" : "Append this block to left", #selector(appendRight), MenuIcon.mergeMineThenTheirs.image(), leftBlock)
        }
        if !baseSide && !model.onePaneActive {
            menu.addItem(.separator())
            if let rows = model.transferRows {
                let marks = model.annotations(base: false).marked
                if rows.count > 1 || !marks.contains(rows.lowerBound) { add("Mark block", #selector(markBlock), MenuIcon.mergeMarked.image(), block) }
                if rows.count > 1 || marks.contains(rows.lowerBound) { add("Unmark block", #selector(unmarkBlock), MenuIcon.mergeMarked.image(), block) }
            }
            add("Leave only marked blocks", #selector(leaveOnlyMarked), MenuIcon.mergeMarked.image(), model.canTransfer(toBase: false))
        }
        add(displayLeft ? "Use this whole file" : "Use other file", #selector(useFile), MenuIcon.mergeUseTheirs.image(), model.oppositeViewCommandsAllowed && model.canTransfer(toBase: false))
        if model.canTransfer(toBase: true) {
            add(baseSide ? "Use other file" : "Use this whole file", #selector(useRightFile), MenuIcon.mergeUseTheirs.image(), true)
        }
        func clipboardItems() {
            menu.addItem(.separator())
            add("Copy", #selector(ComparisonClipboardCommands.copySelection(_:)), MenuIcon.copy.image(), model.copyCommandsAllowed && !(clipboardText ?? "").isEmpty)
            menu.items.last?.target = clipboard; menu.items.last?.representedObject = clipboard
            if !model.onePaneActive || isEditable && model.canTransfer(toBase: baseSide) {
                add("Cut", #selector(ComparisonClipboardCommands.cutSelection(_:)), NSImage(systemSymbolName: "scissors", accessibilityDescription: nil), isEditable && model.canTransfer(toBase: baseSide) && !(clipboardText ?? "").isEmpty)
                menu.items.last?.target = clipboard; menu.items.last?.representedObject = clipboard
                add("Paste", #selector(ComparisonClipboardCommands.pasteSelection(_:)), MenuIcon.mergePaste.image(), isEditable && model.canTransfer(toBase: baseSide) && pasteboard.availableType(from: [.string]) != nil)
                menu.items.last?.target = clipboard; menu.items.last?.representedObject = clipboard
            }
        }
        if model.onePaneActive { clipboardItems() }
        if model.canTransfer(toBase: baseSide) {
            menu.addItem(.separator())
            let text = model.draftText(base: baseSide), width = model.tabWidth(base: baseSide)
            for (index, command) in MergeWhitespaceCommand.allCases.enumerated() {
                let item = NSMenuItem(title: command.rawValue, action: #selector(changeWhitespace(_:)), keyEquivalent: "")
                item.target = self; item.tag = index; item.image=MenuIcon.mergeWhitespace.contextImage(defaults:defaults)
                item.isEnabled = MergeWhitespace.canApply(command, to: text, tabWidth: width)
                menu.addItem(item)
            }
            let endings = NSMenu(title: "End of Line Style"); endings.autoenablesItems = false
            let styles = MergeLineEndings.styles(in: text)
            for (index, ending) in MergeLineEnding.allCases.enumerated() {
                let item = NSMenuItem(title: ending.menuTitle, action: #selector(changeLineEnding(_:)), keyEquivalent: "")
                item.target = self; item.tag = index; item.image=ending.menuIcon.contextImage(defaults:defaults); item.state = styles == [ending] ? .on : .off
                endings.addItem(item)
            }
            let item = NSMenuItem(title: "End of Line Style", action: nil, keyEquivalent: "")
            item.image=MenuIcon.mergeEndingLF.contextImage(defaults:defaults); item.submenu = endings; menu.addItem(item)
        }
        if let receipt=model.inputEncodingReceipt(base:baseSide) {
            let choices=MergeFormatSelection.encodingChoices(legacy:model.encoding(base:baseSide)?.legacyCodePage != nil ? model.encoding(base:baseSide)!:model.legacyEncoding)
            for explicitReload in [false,true] {
                let title=explicitReload ? "Reload with encoding":"File Encoding"
                let children=NSMenu(title:title);children.autoenablesItems=false
                for encoding in choices {
                    let command=InputEncodingMenuCommand(model:model,view:self,receipt:receipt,encoding:encoding,reload:explicitReload)
                    let item=NSMenuItem(title:encoding.rawValue,action:#selector(InputEncodingMenuCommand.chooseInputEncoding(_:)),keyEquivalent:"")
                    item.target=command;item.representedObject=command;item.image=MenuIcon.editor.contextImage(defaults:defaults)
                    item.isEnabled=explicitReload || model.canTransfer(toBase:baseSide) || (NSApp.currentEvent?.modifierFlags ?? NSEvent.modifierFlags).contains(.control)
                    let current=explicitReload ? model.inputEncoding(base:baseSide) ?? (baseSide ? model.document?.base.encoding:model.document?.destination.encoding):model.encoding(base:baseSide)
                    item.state=current==encoding ? .on:.off;children.addItem(item)
                }
                let parent=NSMenuItem(title:title,action:nil,keyEquivalent:"");parent.submenu=children
                parent.image=(explicitReload ? MenuIcon.mergeReload:.editor).contextImage(defaults:defaults)
                menu.addItem(parent)
            }
        }
        menu.addItem(.separator())
        add("Previous difference", #selector(previousDifferenceBlock(_:)), MenuIcon.mergePreviousDifference.image(), model.canNavigateDifference(-1))
        add("Next difference", #selector(nextDifferenceBlock(_:)), MenuIcon.mergeNextDifference.image(), model.canNavigateDifference(1))
        add("Find…", #selector(turtleShowMergeFind(_:)), MenuIcon.mergeFind.image(), model.contextCommandsAllowed)
        MergeFindInterface.appendSelectionCommands(to: menu, text: self, defaults: defaults)
        add("Next inline difference", #selector(nextInlineDifference(_:)), MenuIcon.mergeNextInline.image(), canNavigateInline(forward: true))
        add("Previous inline difference", #selector(previousInlineDifference(_:)), MenuIcon.mergePreviousInline.image(), canNavigateInline(forward: false))
        add("Go to Line…", #selector(goToSourceLine(_:)), NSImage(systemSymbolName: "number", accessibilityDescription: "Go to Line"), canNavigateToSourceLine)
        menu.items.last?.keyEquivalent = "g"; menu.items.last?.keyEquivalentModifierMask = .control
        add("Save As…", #selector(exportPane), MenuIcon.mergeSaveAs.image(), model.canSavePaneAs)
        add("Undo", #selector(undoEdit), MenuIcon.mergeUndo.image(), model.canUndo && !model.busy && !model.confirmingQuit)
        add("Redo", #selector(redoEdit), MenuIcon.mergeRedo.image(), model.canRedo && !model.busy && !model.confirmingQuit)
        if !model.onePaneActive { clipboardItems() }
        return menu
    }
    @objc private func goToMovedBlock(_ sender: NSMenuItem) {
        guard ownedPresentationReady else{return}
        guard let target = sender.representedObject as? [Int],target.count == 2 else { return }
        model?.followMovedBlock(row:target[0],base:baseSide,generation:target[1])
    }
    @objc private func useBlock() { guard ownedPresentationReady else{return};model?.useOtherBlock(targetBase: false) }
    @objc private func useThisFirst() { guard ownedPresentationReady else{return};model?.useOtherBlock(baseSide ? .otherThenCurrent : .currentThenOther, targetBase: false) }
    @objc private func useThisLast() { guard ownedPresentationReady else{return};model?.useOtherBlock(baseSide ? .currentThenOther : .otherThenCurrent, targetBase: false) }
    @objc private func useFile() { guard ownedPresentationReady else{return};model?.useOtherFile(targetBase: false) }
    @objc private func prependRight() { guard ownedPresentationReady else{return};model?.useOtherBlock(.otherThenCurrent, targetBase: true) }
    @objc private func replaceByRight() { guard ownedPresentationReady else{return};model?.useOtherBlock(targetBase: true) }
    @objc private func appendRight() { guard ownedPresentationReady else{return};model?.useOtherBlock(.currentThenOther, targetBase: true) }
    @objc private func useRightFile() { guard ownedPresentationReady else{return};model?.useOtherFile(targetBase: true) }
    @objc private func changeEncoding(_ sender: NSMenuItem) {
        guard ownedPresentationReady else{return}
        guard let raw = sender.representedObject as? String, let encoding = ComparisonTextEncoding(rawValue: raw) else { return }
        model?.changeEncoding(encoding, base: baseSide)
    }
    @objc private func changeWhitespace(_ sender: NSMenuItem) {
        guard ownedPresentationReady else{return}
        guard MergeWhitespaceCommand.allCases.indices.contains(sender.tag) else { return }
        model?.changeWhitespace(MergeWhitespaceCommand.allCases[sender.tag], base: baseSide)
    }
    @objc private func changeLineEnding(_ sender: NSMenuItem) {
        guard ownedPresentationReady else{return}
        guard MergeLineEnding.allCases.indices.contains(sender.tag) else { return }
        model?.changeLineEnding(MergeLineEnding.allCases[sender.tag], base: baseSide)
    }
    @objc private func markBlock() { guard ownedPresentationReady else{return};model?.markBlock(true, targetBase: false) }
    @objc private func unmarkBlock() { guard ownedPresentationReady else{return};model?.markBlock(false, targetBase: false) }
    @objc private func leaveOnlyMarked() { guard ownedPresentationReady else{return};model?.leaveOnlyMarked(targetBase: false) }
    @objc private func exportPane() { guard ownedPresentationReady else{return};model?.saveAs(base: baseSide) }
    @objc private func undoEdit() { guard ownedPresentationReady,model?.historyActionsAllowed==true else{return};model?.undo() }
    @objc private func redoEdit() { guard ownedPresentationReady,model?.historyActionsAllowed==true else{return};model?.redo() }

}

@MainActor private final class ComparisonClipboardMenu: NSMenu {
    var clipboard: ComparisonClipboardCommands?
}
@MainActor private final class ComparisonClipboardCommands: NSObject {
    private weak var view: FileComparisonTextView?
    private let pasteboard: NSPasteboard
    init(view: FileComparisonTextView, pasteboard: NSPasteboard) { self.view = view; self.pasteboard = pasteboard }
    @objc func copySelection(_ sender: Any?) { view?.copySelection(to: pasteboard) }
    @objc func cutSelection(_ sender: Any?) { view?.cutSelection(to: pasteboard) }
    @objc func pasteSelection(_ sender: Any?) {
        guard let view,view.nativeMutationAllowed,view.model?.contextCommandsAllowed == true,
              view.model?.canTransfer(toBase: view.baseSide) == true, let text = pasteboard.string(forType: .string) else { return }
        view.insertText(text, replacementRange: view.selectedRange())
    }
}

/// Native IDD_GOTO: a permanent range label, initially empty numeric input,
/// inline validation and source OK/Cancel order, owned by the invoking editor.
@MainActor final class MergeLineNumberPrompt: NSWindowController, NSWindowDelegate, NSTextFieldDelegate {
    let field = NSTextField(), label = NSTextField(labelWithString: ""), status = NSTextField(labelWithString: "")
    let ok = NSButton(title: "OK", target: nil, action: nil)
    let limit: Int
    private var ownerObserver: NSObjectProtocol?
    private var completion: ((Int?) -> Void)?
    private var finished = false
    init(limit: Int) {
        self.limit = limit
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 340, height: 156), styleMask: [.titled, .closable], backing: .buffered, defer: false)
        window.title = "Go To Line"; window.isReleasedWhenClosed = false
        super.init(window: window); window.delegate = self
        label.stringValue = "Line number (1 – \(limit))"; field.setAccessibilityLabel(label.stringValue)
        (field.cell as? NSTextFieldCell)?.usesSingleLineMode = true; (field.cell as? NSTextFieldCell)?.isScrollable = true
        field.delegate = self; field.widthAnchor.constraint(equalToConstant: 308).isActive = true
        ok.target = self; ok.action = #selector(accept); ok.keyEquivalent = "\r"; ok.isEnabled = false
        let cancel = NSButton(title: "Cancel", target: self, action: #selector(cancelClicked)); cancel.keyEquivalent = "\u{1b}"
        let buttons = NSStackView(views: [ok, cancel]); buttons.spacing = 10
        let footer = NSView(); footer.widthAnchor.constraint(equalToConstant: 308).isActive = true; footer.heightAnchor.constraint(equalToConstant: 32).isActive = true
        footer.addSubview(buttons); buttons.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([buttons.trailingAnchor.constraint(equalTo: footer.trailingAnchor), buttons.centerYAnchor.constraint(equalTo: footer.centerYAnchor)])
        status.textColor = .systemRed; status.isSelectable = true; status.maximumNumberOfLines = 2
        status.heightAnchor.constraint(equalToConstant: 30).isActive = true; status.widthAnchor.constraint(equalToConstant: 308).isActive = true
        status.setAccessibilityLabel("Line number validation")
        let stack = NSStackView(views: [label, field, status, footer]); stack.orientation = .vertical; stack.alignment = .leading; stack.spacing = 8
        let host = NSView(); window.contentView = host; host.addSubview(stack); stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([stack.topAnchor.constraint(equalTo: host.topAnchor, constant: 14), stack.leadingAnchor.constraint(equalTo: host.leadingAnchor, constant: 16)])
        window.initialFirstResponder = field
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }
    deinit { if let ownerObserver { NotificationCenter.default.removeObserver(ownerObserver) } }
    static func validated(_ input: String, limit: Int) -> Int? {
        guard !input.isEmpty, input.utf8.allSatisfy({ (48...57).contains($0) }),
              let value = Int(input), (1...max(1, limit)).contains(value), limit > 1 else { return nil }
        return value
    }
    func controlTextDidChange(_ notification: Notification) {
        guard !finished else { return }
        ok.isEnabled = Self.validated(field.stringValue, limit: limit) != nil
        status.stringValue = field.stringValue.isEmpty || ok.isEnabled ? "" : "Enter a whole number from 1 to \(limit)."
    }
    @objc func accept() {
        guard !finished else { return }
        guard let value = Self.validated(field.stringValue, limit: limit) else {
            status.stringValue = "Enter a whole number from 1 to \(limit)."; field.selectText(nil); return
        }
        finish(value)
    }
    private func finish(_ value: Int?, closing: Bool = false) {
        guard !finished else { return }; finished = true
        if let ownerObserver { NotificationCenter.default.removeObserver(ownerObserver); self.ownerObserver = nil }
        if let window, let parent = window.sheetParent { parent.endSheet(window); window.orderOut(nil) }
        ok.isEnabled = false; field.isEnabled = false; field.delegate = nil
        let callback = completion; completion = nil; if !closing { close() }; callback?(value)
    }
    func present(owner: NSWindow, completion: @escaping (Int?) -> Void) {
        guard !finished, self.completion == nil, owner.attachedSheet == nil, let window else { completion(nil); return }
        self.completion = completion
        ownerObserver = NotificationCenter.default.addObserver(forName: NSWindow.willCloseNotification, object: owner, queue: .main) { [weak self] _ in MainActor.assumeIsolated { self?.finish(nil) } }
        owner.beginSheet(window); window.makeFirstResponder(field)
    }
    func windowWillClose(_ notification: Notification) { finish(nil, closing: true) }
    @objc private func cancelClicked() { finish(nil) }
    static func choose(window: NSWindow, limit: Int) async -> Int? {
        let prompt = MergeLineNumberPrompt(limit: limit)
        let result: Int? = await withCheckedContinuation { continuation in prompt.present(owner: window) { continuation.resume(returning: $0) } }
        withExtendedLifetime(prompt) {}; return result
    }
}
@MainActor enum MergeNavigationRequests { static var activeRequests = 0 }
@MainActor protocol MergeLineNavigationProviding: AnyObject {
    var chooseNavigationLine: (NSWindow, Int) async -> Int? { get set }
    var navigationPending: Bool { get set }
    var navigationCells: [MergeSourceCell]? { get }
    var navigationAllowed: Bool { get }
    var navigationIntentRevision: Int { get }
    func beginUserNavigation()
    func didNavigateViewport()
}
extension MergeLineNavigationProviding where Self: NSTextView {
    var navigationIntentRevision: Int { 0 }
    func beginUserNavigation() {}
    func didNavigateViewport() {}
    var navigationLimit: Int? {
        if let cells = navigationCells { return MergeSourceComparison.navigationLimit(cells: cells) }
        let count = MergeSourceComparison.navigationRanges(text: string).count
        return count > 1 ? count : nil
    }
    var canNavigateToSourceLine: Bool {
        navigationAllowed && !navigationPending && window?.attachedSheet == nil && navigationLimit != nil
    }
    func navigateToSourceLine() {
        guard canNavigateToSourceLine, let window, let limit = navigationLimit else { return }
        beginUserNavigation()
        let original = string, revision = navigationIntentRevision
        navigationPending = true; MergeNavigationRequests.activeRequests += 1
        Task { @MainActor in
            defer { navigationPending = false; MergeNavigationRequests.activeRequests -= 1 }
            guard let line = await chooseNavigationLine(window, limit), line >= 1, line <= limit,
                  navigationAllowed, window.attachedSheet == nil, self.window === window,
                  navigationIntentRevision == revision, string.utf8.elementsEqual(original.utf8) else { return }
            let range: NSRange?
            if let cells = navigationCells { range = MergeSourceComparison.navigationRange(line: line, cells: cells) }
            else { range = MergeSourceComparison.navigationRanges(text: string)[line - 1] }
            guard let range, NSMaxRange(range) <= (string as NSString).length else { return }
            window.makeFirstResponder(self); setSelectedRange(range); scrollRangeToVisible(range); didNavigateViewport()
        }
    }
}

/// Native IDD_ENCODING, adapted from EncodingDlg (TortoiseGit 2023, 2026;
/// TortoiseSVN 2013, 2020), GPL-2.0-or-later. Pane/Encoding/EOL and OK/Cancel
/// retain source order while macOS owns the sheet and cancellation lifecycle.
@MainActor final class MergeFormatPrompt: NSWindowController, NSWindowDelegate {
    static private(set) var activeDialogs = 0
    let encoding = NSPopUpButton(), ending = NSPopUpButton()
    let paneLabel = NSTextField(labelWithString: ""), status = NSTextField(labelWithString: "")
    let ok = NSButton(title: "OK", target: nil, action: nil)
    let endings: [MergeLineEnding?] = [nil,.crlf,.lf,.cr,.lfcr,.verticalTab,.formFeed,.nextLine,.lineSeparator,.paragraphSeparator]
    private let initial: MergeFormatSelection
    let encodings:[ComparisonTextEncoding]
    private var completion: ((MergeFormatSelection?) -> Void)?
    private var ownerObserver: NSObjectProtocol?
    private var presentationParent: NSWindow?
    private var finished = false, registered = false
    init(pane: String, selection: MergeFormatSelection,legacyEncoding:ComparisonTextEncoding = .windows1252) {
        initial = selection
        encodings = MergeFormatSelection.encodingChoices(legacy:selection.encoding.legacyCodePage != nil ? selection.encoding : legacyEncoding)
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 440, height: 216), styleMask: [.titled, .closable], backing: .buffered, defer: false)
        window.title = pane + " Encoding"; window.isReleasedWhenClosed = false
        super.init(window: window); window.delegate = self
        paneLabel.stringValue = pane; paneLabel.isSelectable = true; paneLabel.setAccessibilityLabel("Encoding pane")
        encoding.addItems(withTitles: encodings.map(\.rawValue))
        encoding.selectItem(at: encodings.firstIndex(of: selection.encoding) ?? 7)
        ending.addItems(withTitles: endings.map { $0?.menuTitle ?? "Auto" })
        ending.selectItem(at: endings.firstIndex(where: { $0 == selection.ending }) ?? 0)
        encoding.widthAnchor.constraint(equalToConstant: 300).isActive = true
        encoding.setAccessibilityLabel(pane + " encoding"); ending.setAccessibilityLabel(pane + " line endings")
        let grid = NSGridView(views: [[NSTextField(labelWithString: "Encoding"), encoding], [NSTextField(labelWithString: "EOL"), ending]])
        grid.columnSpacing = 14; grid.rowSpacing = 10
        ok.target = self; ok.action = #selector(accept); ok.keyEquivalent = "\r"
        let cancel = NSButton(title: "Cancel", target: self, action: #selector(cancelClicked)); cancel.keyEquivalent = "\u{1b}"
        let buttons = NSStackView(views: [ok, cancel]); buttons.spacing = 10
        let footer = NSView(); footer.widthAnchor.constraint(equalToConstant: 408).isActive = true; footer.heightAnchor.constraint(equalToConstant: 32).isActive = true
        footer.addSubview(buttons); buttons.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([buttons.trailingAnchor.constraint(equalTo: footer.trailingAnchor), buttons.centerYAnchor.constraint(equalTo: footer.centerYAnchor)])
        status.isSelectable = true; status.maximumNumberOfLines = 2; status.textColor = .systemRed
        status.setAccessibilityLabel("Encoding validation"); status.widthAnchor.constraint(equalToConstant: 408).isActive = true; status.heightAnchor.constraint(equalToConstant: 30).isActive = true
        let stack = NSStackView(views: [paneLabel, grid, status, footer]); stack.orientation = .vertical; stack.alignment = .leading; stack.spacing = 10
        let host = NSView(); window.contentView = host; host.addSubview(stack); stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([stack.leadingAnchor.constraint(equalTo: host.leadingAnchor, constant: 16), stack.topAnchor.constraint(equalTo: host.topAnchor, constant: 14)])
        window.initialFirstResponder = encoding
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }
    deinit { if let ownerObserver { NotificationCenter.default.removeObserver(ownerObserver) } }
    private var validatedSelection: MergeFormatSelection? {
        guard encodings.indices.contains(encoding.indexOfSelectedItem), endings.indices.contains(ending.indexOfSelectedItem) else { return nil }
        return .init(encoding: encodings[encoding.indexOfSelectedItem], ending: endings[ending.indexOfSelectedItem])
    }
    var selection: MergeFormatSelection { validatedSelection ?? initial }
    @objc func accept() {
        guard !finished else { return }
        guard let choice = validatedSelection else { status.stringValue = "Choose an encoding and a line ending."; return }
        finish(choice)
    }
    func cancel() { finish(nil) }
    private func finish(_ value: MergeFormatSelection?, closing: Bool = false) {
        guard !finished else { return }; finished = true
        if let ownerObserver { NotificationCenter.default.removeObserver(ownerObserver); self.ownerObserver = nil }
        encoding.isEnabled = false; ending.isEnabled = false; ok.isEnabled = false
        let callback = completion; completion = nil
        guard registered,let window else {
            if registered {registered=false;Self.activeDialogs -= 1}
            presentationParent=nil;if !closing {close()};callback?(value);return
        }
        let parent=presentationParent
        Task{@MainActor [self] in
            await FileOperationWindowDrain.detach(window,parent:parent)
            if !closing {close()}
            presentationParent=nil;registered=false;Self.activeDialogs -= 1
            callback?(value)
        }
    }
    func present(owner: NSWindow, completion: @escaping (MergeFormatSelection?) -> Void) {
        guard !finished, self.completion == nil else { completion(nil); return }
        guard owner.attachedSheet == nil, let window else { completion(nil); cancel(); return }
        self.completion = completion; presentationParent=owner; registered = true; Self.activeDialogs += 1
        window.alphaValue=owner.alphaValue;window.appearance=owner.effectiveAppearance
        ownerObserver = NotificationCenter.default.addObserver(forName: NSWindow.willCloseNotification, object: owner, queue: .main) { [weak self] _ in MainActor.assumeIsolated { self?.cancel() } }
        owner.beginSheet(window) { [weak self] response in
            guard let self, !self.finished else { return }
            if response == .OK || response == .alertFirstButtonReturn { self.accept() } else { self.cancel() }
        }
        window.makeFirstResponder(encoding)
    }
    func windowWillClose(_ notification: Notification) { finish(nil, closing: true) }
    @objc private func cancelClicked() { cancel() }
    static func choose(window: NSWindow, pane: String, selection: MergeFormatSelection) async -> MergeFormatSelection? {
        await MergeFormatPrompt(pane: pane, selection: selection).choose(window: window)
    }
    func choose(window: NSWindow) async -> MergeFormatSelection? {
        let result: MergeFormatSelection? = await withCheckedContinuation { continuation in present(owner: window) { continuation.resume(returning: $0) } }
        withExtendedLifetime(self) {}; return result
    }
}

@MainActor protocol MergeLineDiffHoverProviding {
    func previewLine(atDisplayOffset offset: Int?)
}

private struct MergeLineDiffBar: NSViewRepresentable {
    @ObservedObject var model: FileComparisonWindowModel
    func makeNSView(context: Context) -> MergeLineDiffPreview { MergeLineDiffPreview() }
    func updateNSView(_ view: MergeLineDiffPreview, context: Context) { view.update(model) }
}

/// Two TextKit lines, without additional editors, selection or focus ownership.
@MainActor final class MergeLineDiffPreview: NSView {
    var palette = MergePalette.Context()
    private struct Line {
        let storage: NSTextStorage
        let layout: NSLayoutManager
        let container: NSTextContainer
        let renderer: MergeWhitespaceRenderer
        let font: NSFont
        let background: NSColor
        let missing: [Int]
        let horizontalOffset: CGFloat
    }
    private var lines: [Line] = []
    private(set) var displayedStrings: [String] = []
    var displayedAttributes: [NSAttributedString] { lines.map { NSAttributedString(attributedString: $0.storage) } }
    var displayedMarkers: [[MergeWhitespaceMarker]] { lines.map { $0.renderer.markers } }
    var horizontalOffsets: [CGFloat] { lines.map(\.horizontalOffset) }
    static func lineHeight(_ font: NSFont) -> CGFloat { ceil(NSLayoutManager().defaultLineHeight(for: font)) + 4 }
    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { false }
    override init(frame: NSRect) {
        super.init(frame: frame)
        setAccessibilityElement(true); setAccessibilityRole(.staticText)
        setAccessibilityLabel("Line diff bar, Base above Mine")
    }
    convenience init() { self.init(frame: .zero) }
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }
    func update(_ model: FileComparisonWindowModel) {
        palette = model.palette
        let row = model.lineDiffRow
        update(cells: row.map { [$0.base, $0.destination] },
               pairedDiff: row.flatMap { MergeInlineComparison(base:$0.base.displayText,destination:$0.destination.displayText,word:model.inlineWordDiff,maximumLength:model.generalPreferences.maximumInlineLength) },
               font: model.generalPreferences.nativeFont,
               tabWidths: [model.tabWidth(base: true), model.tabWidth(base: false)],
               maximumInlineLength: model.generalPreferences.maximumInlineLength,
               endingIcons: model.whitespaceDisplay.endingIcons,
               horizontalOffsets: [model.previewHorizontalOffsets[true] ?? 0, model.previewHorizontalOffsets[false] ?? 0],
               labels: ["Base", "Mine"])
    }
    /// Shared by two-file and three-way inspection. It never changes editor
    /// options, selections or focus; whitespace and inline inspection are local.
    func update(cells: [MergeSourceCell]?, pairedDiff: MergeInlineComparison?, font: NSFont,
                tabWidths: [Int], maximumInlineLength: Int, endingIcons: Bool,
                horizontalOffsets: [CGFloat], labels: [String]) {
        lines = []; displayedStrings = []
        let labels = labels.count == 2 ? labels : ["Left", "Right"]
        setAccessibilityLabel("Line diff bar, " + labels[0] + " above " + labels[1])
        guard let cells, cells.count == 2 else {
            setAccessibilityValue("No line under pointer"); needsDisplay = true; return
        }
        for index in 0..<2 {
            let base = index == 0, cell = cells[index], other = cells[1 - index]
            let diff = cell.displayText.utf16.count <= maximumInlineLength ? pairedDiff : nil
            let paragraph = NSMutableParagraphStyle(); paragraph.tabStops = []
            paragraph.defaultTabInterval = CGFloat(tabWidths.indices.contains(index) ? tabWidths[index] : 4) * (" " as NSString).size(withAttributes: [.font: font]).width
            let background = diff == nil ? palette.color(cell.state) : palette.inlineCommon
            let storage = NSTextStorage(string: cell.displayText + "\n", attributes: [.font: font, .foregroundColor: palette.foreground(cell.state), .backgroundColor: background, .paragraphStyle: paragraph])
            if let diff {
                for range in base ? diff.base : diff.destination {
                    storage.addAttribute(.backgroundColor, value: base ? palette.inlineRemoved : palette.inlineAdded, range: range)
                }
            }
            let layout = NSLayoutManager(), container = NSTextContainer(containerSize: NSSize(width: 10_000_000, height: Self.lineHeight(font)))
            container.lineFragmentPadding = 0; layout.addTextContainer(container); storage.addLayoutManager(layout)
            let renderer = MergeWhitespaceRenderer(); renderer.palette = palette; renderer.removal = base; renderer.highlightEndings = true
            renderer.update(text: storage.string, cells: [cell], otherCells: [other], preferences: .init(visible: true, endingIcons: endingIcons))
            lines.append(Line(storage: storage, layout: layout, container: container, renderer: renderer, font: font, background: background,
                              missing: (base ? diff?.baseMissing : diff?.destinationMissing) ?? [], horizontalOffset: horizontalOffsets.indices.contains(index) ? horizontalOffsets[index] : 0))
            displayedStrings.append(cell.displayText)
        }
        setAccessibilityValue(labels[0] + ": " + displayedStrings[0] + "\n" + labels[1] + ": " + displayedStrings[1]); needsDisplay = true
    }
    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        for line in lines { line.layout.invalidateDisplay(forCharacterRange: NSRange(location: 0, length: line.storage.length)) }
        needsDisplay = true
    }
    override func draw(_ dirtyRect: NSRect) {
        palette.color(.normal).setFill(); bounds.fill()
        for (index, line) in lines.enumerated() {
            let height = Self.lineHeight(line.font)
            let rect = NSRect(x: 0, y: CGFloat(index) * height, width: bounds.width, height: height)
            guard rect.intersects(dirtyRect) else { continue }
            NSGraphicsContext.saveGraphicsState(); rect.clip()
            line.background.setFill(); rect.fill()
            let origin = NSPoint(x: 6 - line.horizontalOffset, y: rect.minY + 2)
            let glyphs = line.layout.glyphRange(for: line.container)
            line.layout.drawBackground(forGlyphRange: glyphs, at: origin)
            line.layout.drawGlyphs(forGlyphRange: glyphs, at: origin)
            line.renderer.draw(layout: line.layout, container: line.container, origin: origin, appearance: effectiveAppearance, font: line.font, textLength: line.storage.length, dirtyRect: rect.intersection(dirtyRect))
            palette.inlineRemoved.setFill()
            for offset in line.missing where offset < line.storage.length {
                let glyph = line.layout.glyphRange(forCharacterRange: NSRange(location: offset, length: 1), actualCharacterRange: nil)
                let marker = line.layout.boundingRect(forGlyphRange: glyph, in: line.container).offsetBy(dx: origin.x, dy: origin.y)
                NSRect(x: marker.minX, y: marker.minY, width: 2, height: marker.height).fill()
            }
            NSGraphicsContext.restoreGraphicsState()
        }
    }
}
