import AppKit
import ObjectiveC
import SwiftUI
import TurtleGitCore

/// Independent native hosting panes opt in before their SwiftUI children mount.
/// A list in such a pane must wait for its own Table, never borrow a sibling.
@MainActor enum NativeListOwnershipBoundary {
    private static var key:UInt8=0
    static func mark(_ view:NSView){objc_setAssociatedObject(view,&key,NSNumber(value:true),.OBJC_ASSOCIATION_RETAIN_NONATOMIC)}
    static func isMarked(_ view:NSView)->Bool {(objc_getAssociatedObject(view,&key) as? NSNumber)?.boolValue == true}
    static func containing(_ view:NSView)->NSView? {
        var ancestor:NSView?=view
        while let current=ancestor {if isMarked(current){return current};ancestor=current.superview}
        return nil
    }
    static func tables(in root:NSView)->[NSTableView] {
        func collect(_ view:NSView)->[NSTableView] {
            if view !== root,isMarked(view){return []}
            if let table=view as? NSTableView{return [table]}
            var tables:[NSTableView]=[]
            for child in view.subviews {tables += collect(child);if tables.count>1{break}}
            return tables
        }
        return collect(root)
    }
}

/// Preserve the initiating action's Shift choice across asynchronous preparation.
/// Nested comparison routes inherit it; independent actions capture their own event.
enum ComparisonToolInvocation {
    @TaskLocal static var alternate: Bool?
    @MainActor static var capture: Bool { alternate ?? NSEvent.modifierFlags.contains(.shift) }
    @MainActor static var cacheKey: String { capture ? "alternate" : "default" }
}

/// Own the complete selected-file launch, including its question and Git reads.
/// The initiating window is captured before any suspension; switching windows
/// cannot move the question or retarget the eventual viewers.
@MainActor final class FileListComparisonSession {
    private(set) static var activeOperations = 0
    let cancellation: OperationCancellation
    let alternateTool: Bool
    private weak var window: NSWindow?
    private let preferences: UserDefaults
    private var observer: NSObjectProtocol?
    private var alert: NSAlert?
    private var started = false
    var confirmation: ((Int) async -> Bool)?
    // Row/document replacement can retire a request without closing its window.
    // This check excludes the session's own confirmation sheet.
    var isOwnerCurrent: () -> Bool = { true }

    init(window: NSWindow?, preferences: UserDefaults = .standard, cancellation: OperationCancellation = OperationCancellation(), alternateTool: Bool? = nil) {
        self.window = window; self.preferences = preferences; self.cancellation = cancellation
        self.alternateTool = alternateTool ?? ComparisonToolInvocation.capture
        if let window {
            observer = NotificationCenter.default.addObserver(forName: NSWindow.willCloseNotification, object: window, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.cancel() }
            }
        }
    }
    func cancel() {
        cancellation.cancel()
        if let alert, let window, window.attachedSheet === alert.window {
            window.endSheet(alert.window, returnCode: .cancel); alert.window.orderOut(nil)
        }
    }
    func check() throws {
        guard isOwnerCurrent(), !cancellation.isCancelled, !Task.isCancelled else {
            cancel(); throw OperationCancellationFailure.cancelled
        }
    }
    func run(selectedCount: Int, operation: (OperationCancellation) async throws -> Void) async throws {
        guard !started else { throw OperationCancellationFailure.cancelled }
        started = true; Self.activeOperations += 1
        // Cancellation may come from a document replacement while its native
        // window stays open. Retire our own question immediately, but retain the
        // session until the actual operation/injected answer has returned.
        let watcher = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                if self.cancellation.isCancelled || !self.isOwnerCurrent() { self.cancel(); return }
                try? await Task.sleep(nanoseconds: 10_000_000)
            }
        }
        defer {
            watcher.cancel()
            Self.activeOperations -= 1
            if let observer { NotificationCenter.default.removeObserver(observer); self.observer = nil }
            alert = nil
        }
        try check()
        if AdvancedListBehavior(defaults: preferences).warnsBeforeDiffs(count: selectedCount) {
            let accepted: Bool
            if let confirmation { accepted = await confirmation(selectedCount) }
            else {
                guard let window, window.attachedSheet == nil else { return }
                let question = NSAlert(); question.messageText = "Open diffs for \(selectedCount) files?"
                question.informativeText = "Each selected file opens in its own viewer."
                question.addButton(withTitle: "Yes"); question.addButton(withTitle: "No"); alert = question
                question.window.appearance = window.effectiveAppearance
                question.window.alphaValue = window.alphaValue
                accepted = await withCheckedContinuation { reply in
                    question.beginSheetModal(for: window) { reply.resume(returning: $0 == .alertFirstButtonReturn) }
                }
                // The reply can arrive before AppKit has detached the sheet.
                // Keep this session/counter and source ownership through that
                // actual teardown, on accepted, declined and cancelled replies.
                question.window.orderOut(nil)
                while question.window.sheetParent != nil || window.attachedSheet === question.window {
                    await withCheckedContinuation { reply in
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.005) { reply.resume() }
                    }
                }
                question.window.close(); alert = nil
            }
            try check()
            guard accepted else { return }
        }
        try await ComparisonToolInvocation.$alternate.withValue(alternateTool) {
            try await operation(cancellation)
        }
        try check()
    }
    deinit { if let observer { NotificationCenter.default.removeObserver(observer) } }
}

/// Source group headings span the list, independently of text-column widths.
/// This drawing layer leaves the underlying native row/accessibility and input
/// implementations intact and never intercepts pointer events.
final class FileListGroupHeaders: NSView {
    weak var table: NSTableView?
    var rows: [StatusListRow] = []
    var font = NSFont.boldSystemFont(ofSize: NSFont.systemFontSize)
    override var isFlipped: Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
    var headings: [(title: String, rect: NSRect)] {
        guard let table, table.numberOfRows == rows.count else { return [] }
        let visible = table.visibleRect
        return rows.enumerated().compactMap { index, row in
            guard let group = row.group else { return nil }
            var rect = table.rect(ofRow: index)
            rect.origin.x = visible.minX; rect.size.width = visible.width
            return (FileListLabels.groupTitle(group), rect)
        }
    }
    override func draw(_ dirtyRect: NSRect) {
        for heading in headings where heading.rect.intersects(dirtyRect) {
            NSGraphicsContext.saveGraphicsState()
            defer {NSGraphicsContext.restoreGraphicsState()}
            heading.rect.clip()
            NSColor.controlBackgroundColor.setFill(); heading.rect.fill()
            let available = heading.rect.insetBy(dx: 12, dy: 0)
            guard available.width>0,available.height>0 else{continue}
            let cell=NSTextFieldCell(textCell:heading.title)
            cell.font=font;cell.textColor = .controlAccentColor;cell.isBordered=false;cell.drawsBackground=false
            cell.wraps=false;cell.isScrollable=false;cell.usesSingleLineMode=true;cell.lineBreakMode = .byTruncatingTail
            let height=min(available.height,ceil(NSLayoutManager().defaultLineHeight(for:font)))
            let rect=NSRect(x:available.minX,y:available.midY-height/2,width:available.width,height:height)
            cell.drawInterior(withFrame:rect,in:self)
            let start=available.minX+min(available.width,ceil(cell.cellSize.width))+12
            if start < available.maxX {
                NSColor.controlAccentColor.withAlphaComponent(0.35).setFill()
                NSRect(x: start, y: available.midY, width: available.maxX - start, height: 1).fill()
            }
        }
    }
    override func viewDidChangeEffectiveAppearance() { super.viewDidChangeEffectiveAppearance(); needsDisplay = true }
}

/// Original list artwork remains anchored to the viewport, below native cells.
/// It never receives pointer or accessibility focus.
final class FileListWatermark: NSView {
    weak var table: NSTableView?
    var preferences: UserDefaults = .standard
    private(set) var icon: MenuIcon?
    private(set) var image: NSImage?
    override var isFlipped: Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
    func setIcon(_ value: MenuIcon) {
        if icon != value { icon = value; image = value.image(size: 128) }
        needsDisplay = true
    }
    var artworkRect: NSRect? {
        guard preferences.object(forKey: "ShowListBackgroundImage") as? Bool ?? true,
              image != nil, let viewport = table?.visibleRect, viewport.width > 0, viewport.height > 0 else { return nil }
        return NSRect(x: viewport.maxX - 128, y: viewport.maxY - 128, width: 128, height: 128)
    }
    override func draw(_ dirtyRect: NSRect) {
        guard let rect = artworkRect, rect.intersects(dirtyRect), let viewport = table?.visibleRect else { return }
        NSGraphicsContext.saveGraphicsState(); NSBezierPath(rect: viewport.intersection(dirtyRect)).addClip()
        image?.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
        NSGraphicsContext.restoreGraphicsState()
    }
}

/// One refresh owns one native position restore. The model keeps its read/token
/// alive while SwiftUI publishes the matching rows; cancellation releases that
/// wait without allowing an older callback to move a replacement table.
@MainActor protocol FileListRefreshClient:AnyObject {
    func storeListPosition(selectedIDs:GitPathSet?)
    func restoreListPosition(ids:[String],enabled:Bool,completion:@escaping()->Void)
    func cancelListPosition()
    func retireListPresentation()
}
extension FileListRefreshClient {func retireListPresentation(){cancelListPosition()}}
extension CommitFileInteraction.Probe:FileListRefreshClient {}

@MainActor final class FileListRefreshCoordinator {
    private weak var probe:(any FileListRefreshClient)?
    private var current: UUID?
    private var retired = false
    var hasPendingPosition:Bool {current != nil}
    struct Ticket { fileprivate let id: UUID; let remember: Bool }
    func attach(_ value:any FileListRefreshClient) {
        guard !retired else { return }
        if let probe, probe !== value { cancel() }
        probe = value
    }
    func begin<S:Sequence>(preferences:UserDefaults,reset:Bool = false,selectedIDs:S)->Ticket where S.Element == String {
        begin(preferences:preferences,reset:reset,selectedIDs:Optional(GitPathSet(selectedIDs)))
    }
    func begin(preferences: UserDefaults, reset: Bool = false, selectedIDs: GitPathSet? = nil) -> Ticket {
        cancel()
        let ticket = Ticket(id: UUID(), remember: !reset && ((preferences.object(forKey: "RememberFileListPosition") as? NSNumber)?.boolValue ?? true))
        current = ticket.id; probe?.storeListPosition(selectedIDs:selectedIDs); return ticket
    }
    func restore(_ ticket: Ticket, ids: [String]) async {
        guard !retired, current == ticket.id, let probe else { return }
        await withCheckedContinuation { continuation in
            probe.restoreListPosition(ids: ids, enabled: ticket.remember) { continuation.resume() }
        }
    }
    func finish(_ ticket: Ticket) { if current == ticket.id { cancel() } }
    func cancel() { current = nil; probe?.cancelListPosition() }
    func retire() { retired = true; cancel(); probe?.retireListPresentation(); probe = nil }
}

/// A dialog-owned native file chooser. A response is delivered once and only
/// after AppKit has released its sheet; forced retirement cancels a queued OK.
@MainActor final class OwnedFilePanelSession {
    private final class Request {
        let picker:NSSavePanel
        let continuation:CheckedContinuation<URL?,Never>
        var responded = false
        var releasing = false
        var result:URL?
        var observer:NSObjectProtocol?
        init(_ picker:NSSavePanel,_ continuation:CheckedContinuation<URL?,Never>) {self.picker = picker;self.continuation = continuation}
    }
    private weak var window:NSWindow?
    private var request:Request?
    private var retired = false
    var currentPanel:NSSavePanel? {request?.picker}
    init(window:NSWindow?) {self.window = window}
    func choose(_ picker:NSSavePanel) async -> URL? {
        guard !retired,request == nil,let window,window.attachedSheet == nil else {return nil}
        return await withCheckedContinuation { continuation in
            let pending = Request(picker,continuation);request = pending
            pending.observer = NotificationCenter.default.addObserver(forName:NSWindow.didEndSheetNotification,object:window,queue:.main) { [weak self,weak pending] _ in
                DispatchQueue.main.async {if let pending {self?.drain(pending)}}
            }
            picker.beginSheetModal(for:window) { [weak self] response in self?.receive(picker,response:response) }
        }
    }
    func receive(_ picker:NSSavePanel,response:NSApplication.ModalResponse) {
        guard let pending = request,pending.picker === picker,!pending.responded else {return}
        pending.responded = true;pending.result = !retired && response == .OK ? picker.url:nil
        release(pending,response:response)
    }
    func cancel() {
        guard let pending = request else {return}
        pending.responded = true;pending.result = nil;release(pending,response:.cancel)
    }
    func retire() {retired = true;cancel()}
    private func release(_ pending:Request,response:NSApplication.ModalResponse) {
        if !pending.releasing {
            pending.releasing = true
            if pending.picker.sheetParent === window {window?.endSheet(pending.picker,returnCode:response)}
            pending.picker.orderOut(nil)
        }
        DispatchQueue.main.async { [weak self,weak pending] in if let pending {self?.drain(pending)} }
    }
    private func drain(_ pending:Request) {
        guard request === pending,pending.responded,pending.picker.sheetParent == nil,window?.attachedSheet !== pending.picker else {return}
        request = nil
        if let observer = pending.observer {NotificationCenter.default.removeObserver(observer);pending.observer = nil}
        pending.continuation.resume(returning:!retired && window != nil && window?.attachedSheet == nil ? pending.result:nil)
    }
}

/// Pointer activation belongs to its clicked displayed row. Keyboard activation
/// owns the complete selected rows independently of SwiftUI Set enumeration.
struct StatusListPrimaryActionReceipt {
    let path:String
    let revision:UUID
    let alternate:Bool
    /// nil is the legacy/clicked-row receipt; Return carries the complete
    /// accepted native selection in displayed order, including no checkbox IDs.
    let selectedPaths:[String]?
    var paths:[String] {selectedPaths ?? [path]}
    init(path:String,revision:UUID,alternate:Bool,selectedPaths:[String]?=nil) {
        self.path=path;self.revision=revision;self.alternate=alternate;self.selectedPaths=selectedPaths
    }
    @MainActor static func selected(_ ids:some Sequence<String>,rows:[String?],revision:UUID,alternate:Bool?=nil)->Self? {
        if let event=NSApp.currentEvent,event === nonRowPointerEvent {return nil}
        let requested=GitPathSet(ids),ordered=rows.compactMap{$0}.filter{requested.contains($0)}
        guard let first=ordered.first,!ordered.isEmpty else{return nil}
        return .init(path:first,revision:revision,alternate:alternate ?? ComparisonToolInvocation.capture,selectedPaths:ordered)
    }
    @MainActor private static weak var nonRowPointerEvent:NSEvent?
    @MainActor static func excludePointerActivation(_ event:NSEvent) {nonRowPointerEvent=event}
    @MainActor static func focused(_ ids:some Sequence<String>,focus:String?,rows:[String?],revision:UUID)->Self? {
        if let event=NSApp.currentEvent,event === nonRowPointerEvent {return nil}
        let requested=GitPathSet(ids),available=rows.compactMap{$0}.filter{requested.contains($0)}
        guard let path=available.first(where:{GitReferenceName.equal($0,focus)}) ?? available.first else{return nil}
        return .init(path:path,revision:revision,alternate:ComparisonToolInvocation.capture)
    }
}

/// Opt in only source status-list default actions. GUI staging transfers and
/// explicit multi-file menu commands retain their selected-set semantics.
struct StatusListPrimaryActionBridge:NSViewRepresentable {
    let rows:[String?]
    let revision:UUID
    var checkboxColumns=0
    let activate:(StatusListPrimaryActionReceipt)->Void
    func makeNSView(context:Context)->Probe {Probe()}
    func updateNSView(_ view:Probe,context:Context) {view.rows=rows;view.revision=revision;view.checkboxColumns=checkboxColumns;view.activate=activate}
    static func dismantleNSView(_ view:Probe,coordinator:()) {view.stop()}
    final class Probe:NSView {
        var rows:[String?]=[],revision=UUID(),checkboxColumns=0
        var activate:((StatusListPrimaryActionReceipt)->Void)?
        var commandKeyWindow:()->NSWindow? = {NSApp.keyWindow}
        private var monitor:Any?,closeObserver:NSObjectProtocol?
        private(set) var active=false
        override func hitTest(_ point:NSPoint)->NSView? {nil}
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow();stop();guard let window else{return};active=true
            monitor=NSEvent.addLocalMonitorForEvents(matching:[.leftMouseDown,.keyDown]) { [weak self] event in guard let self else{return event};return self.observe(event) }
            closeObserver=NotificationCenter.default.addObserver(forName:NSWindow.willCloseNotification,object:window,queue:.main) { [weak self] _ in MainActor.assumeIsolated {self?.stop()} }
        }
        func stop() {
            active=false
            if let monitor {NSEvent.removeMonitor(monitor)};monitor=nil
            if let closeObserver {NotificationCenter.default.removeObserver(closeObserver)};closeObserver=nil
        }
        private func table(in view:NSView,point:NSPoint)->NSTableView? {
            if let table=view as? NSTableView,convert(bounds,to:nil).intersects(table.convert(table.visibleRect,to:nil)),table.visibleRect.contains(table.convert(point,from:nil)) {return table}
            return view.subviews.lazy.compactMap{self.table(in:$0,point:point)}.first
        }
        func observe(_ event:NSEvent)->NSEvent? {
            if event.type == .keyDown {
                guard active,[36,76].contains(event.keyCode),event.modifierFlags.intersection([.command,.control,.option]).isEmpty,
                      let window,event.window === window,commandKeyWindow() === window,window.isVisible,
                      window.attachedSheet==nil,NSApp.modalWindow==nil,
                      let table=window.firstResponder as? NSTableView,table.window === window,table.isEnabled,
                      !table.isHiddenOrHasHiddenAncestor,!isHiddenOrHasHiddenAncestor,
                      convert(bounds,to:nil).intersects(table.convert(table.visibleRect,to:nil)) else{return event}
                // An in-flight native projection cannot authorize old row IDs,
                // but Return still belongs to the list, never the dialog button.
                guard table.numberOfRows==rows.count else{return nil}
                let ids=table.selectedRowIndexes.compactMap{rows.indices.contains($0) ? rows[$0]:nil}
                if let receipt=StatusListPrimaryActionReceipt.selected(ids,rows:rows,revision:revision,alternate:event.modifierFlags.contains(.shift)) {activate?(receipt)}
                // The shared source list consumes Return even without selection;
                // it must not submit Commit/Revert's default dialog button.
                return nil
            }
            guard active,event.type == .leftMouseDown,event.clickCount==2,let window,event.window === window,
                  let root=window.contentView,let table=table(in:root,point:event.locationInWindow) else{return event}
            let point=table.convert(event.locationInWindow,from:nil),row=table.row(at:point),column=table.column(at:point)
            // The native checkbox still receives its ordinary mouse event.
            // Only a selection-based table primary callback is excluded for it.
            if column>=0,column<checkboxColumns {StatusListPrimaryActionReceipt.excludePointerActivation(event);return event}
            // Group/empty rows cannot activate a different highlighted file.
            guard rows.indices.contains(row),let path=rows[row] else{return nil}
            let receipt=StatusListPrimaryActionReceipt(path:path,revision:revision,alternate:event.modifierFlags.contains(.shift))
            activate?(receipt)
            return nil
        }
    }
}

/// Native binary checkbox shared by file-selection dialogs. Git membership is
/// authoritative even when AppKit has already advanced its cell's visual state.
struct FileSelectionCheckbox:NSViewRepresentable {
    let path:String
    let verb:String
    let checked:Bool
    let enabled:Bool
    let change:(Bool)->Void
    func makeCoordinator()->Coordinator {Coordinator()}
    func makeNSView(context:Context)->NSButton {NSButton(checkboxWithTitle:"",target:context.coordinator,action:#selector(Coordinator.clicked(_:)))}
    func updateNSView(_ button:NSButton,context:Context) {
        context.coordinator.change = change;context.coordinator.nextChecked = !checked
        button.state = checked ? .on:.off;button.isEnabled = enabled && context.environment.isEnabled
        button.setAccessibilityLabel(verb + " " + path)
    }
    static func dismantleNSView(_ button:NSButton,coordinator:Coordinator) {button.isEnabled = false;button.target = nil;button.action = nil;coordinator.change = {_ in}}
    final class Coordinator:NSObject {
        var nextChecked = true
        var change:(Bool)->Void = {_ in}
        @objc func clicked(_ sender:NSButton) {guard sender.isEnabled else {return};change(nextChecked)}
    }
}

/// Opt-in report geometry; other status-table consumers retain their own policy.
@MainActor struct FileListUniformRowGeometry {
    let font:NSFont
    let groupFont:NSFont
    var minimumContentHeight:CGFloat=20
    var verticalPadding:CGFloat=4
    var rowHeight:CGFloat {NativeReportRowGeometry.rowHeight(font:font,groupFont:groupFont,minimumContentHeight:minimumContentHeight,verticalPadding:verticalPadding)}
    var contentHeight:CGFloat {rowHeight-verticalPadding}
    static func resolve(useLogFont:Bool,name:String,size:Int)->Self {
        let font=useLogFont ? MessageEditorFont.resolve(name:name,size:size):NSFont.systemFont(ofSize:NSFont.systemFontSize)
        return Self(font:font,groupFont:NSFontManager.shared.convert(font,toHaveTrait:.boldFontMask))
    }
}
/// Observe the public AppKit table without replacing its selection, accessibility
/// or context-menu implementation.
/// SwiftUI owns row/selection delivery; this opt-in binding owns Commit's
/// persistent native columns. Otherwise SwiftUI can temporarily restore all
/// declared columns and their default widths before its background adapter runs.
/// Keep each real AppKit class and original implementation; only weakly bound
/// instances admit the originating header gesture or the current saved layout.
@MainActor private enum CommitNativeColumnOwnership {
    private static var columnKey:UInt8=0,tableKey:UInt8=0
    private static var columnClasses=Set<ObjectIdentifier>(),tableClasses=Set<ObjectIdentifier>()
    private final class Binding {
        weak var owner:CommitFileInteraction.Probe?
        init(_ owner:CommitFileInteraction.Probe){self.owner=owner}
    }
    static func install(_ table:NSTableView,columns:[NSTableColumn],owner:CommitFileInteraction.Probe) {
        for column in columns {
            if let base=object_getClass(column),!columnClasses.contains(ObjectIdentifier(base)),
               let hidden=class_getInstanceMethod(base,#selector(setter:NSTableColumn.isHidden)),
               let width=class_getInstanceMethod(base,#selector(setter:NSTableColumn.width)) {
                let originalHidden=method_getImplementation(hidden),originalWidth=method_getImplementation(width)
                let hide:@convention(block)(NSTableColumn,Bool)->Void={column,value in
                    typealias Setter=@convention(c)(AnyObject,Selector,Bool)->Void
                    func forward(){unsafeBitCast(originalHidden,to:Setter.self)(column,#selector(setter:NSTableColumn.isHidden),value)}
                    guard Thread.isMainThread else{forward();return}
                    MainActor.assumeIsolated {
                        if let owner=(objc_getAssociatedObject(column,&columnKey) as? Binding)?.owner,
                           !owner.admitsNativeHidden(column,value:value){return}
                        forward()
                    }
                }
                let resize:@convention(block)(NSTableColumn,CGFloat)->Void={column,value in
                    typealias Setter=@convention(c)(AnyObject,Selector,CGFloat)->Void
                    func forward(){unsafeBitCast(originalWidth,to:Setter.self)(column,#selector(setter:NSTableColumn.width),value)}
                    guard Thread.isMainThread else{forward();return}
                    MainActor.assumeIsolated {
                        if let owner=(objc_getAssociatedObject(column,&columnKey) as? Binding)?.owner,
                           !owner.admitsNativeWidth(column,value:value){return}
                        forward()
                    }
                }
                class_replaceMethod(base,#selector(setter:NSTableColumn.isHidden),imp_implementationWithBlock(hide),method_getTypeEncoding(hidden))
                class_replaceMethod(base,#selector(setter:NSTableColumn.width),imp_implementationWithBlock(resize),method_getTypeEncoding(width))
                columnClasses.insert(ObjectIdentifier(base))
            }
            objc_setAssociatedObject(column,&columnKey,Binding(owner),.OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        }
        if let base=object_getClass(table),!tableClasses.contains(ObjectIdentifier(base)),
           let move=class_getInstanceMethod(base,#selector(NSTableView.moveColumn(_:toColumn:))) {
            let original=method_getImplementation(move)
            let reorder:@convention(block)(NSTableView,Int,Int)->Void={table,from,to in
                typealias Move=@convention(c)(AnyObject,Selector,Int,Int)->Void
                func forward(){unsafeBitCast(original,to:Move.self)(table,#selector(NSTableView.moveColumn(_:toColumn:)),from,to)}
                guard Thread.isMainThread else{forward();return}
                MainActor.assumeIsolated {
                    if let owner=(objc_getAssociatedObject(table,&tableKey) as? Binding)?.owner,
                       !owner.admitsNativeMove(table,from:from,to:to){return}
                    forward()
                }
            }
            class_replaceMethod(base,#selector(NSTableView.moveColumn(_:toColumn:)),imp_implementationWithBlock(reorder),method_getTypeEncoding(move))
            tableClasses.insert(ObjectIdentifier(base))
        }
        objc_setAssociatedObject(table,&tableKey,Binding(owner),.OBJC_ASSOCIATION_RETAIN_NONATOMIC)
    }
    static func remove(_ table:NSTableView?,columns:[NSTableColumn],owner:CommitFileInteraction.Probe) {
        for column in columns where (objc_getAssociatedObject(column,&columnKey) as? Binding)?.owner === owner {
            objc_setAssociatedObject(column,&columnKey,nil,.OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        }
        if let table,(objc_getAssociatedObject(table,&tableKey) as? Binding)?.owner === owner {
            objc_setAssociatedObject(table,&tableKey,nil,.OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        }
    }
}

struct CommitFileInteraction: NSViewRepresentable {
    /// SwiftUI's outline-table coordinator can publish an empty ID set when
    /// selectRowIndexes replaces a multi-selection with its subset. Use two
    /// explicit native transitions for refresh and keyboard replacement requests.
    static func replaceSelection(in table:NSTableView,with indexes:IndexSet) {
        table.deselectAll(nil)
        if !indexes.isEmpty {table.selectRowIndexes(indexes,byExtendingSelection:false)}
    }

    @AppStorage("LogFontForFileListCtrl") private var useLogFont = false
    @AppStorage("ShowListBackgroundImage") private var showListBackground = true
    @AppStorage("ShowAppContextMenuIcons") private var showMenuIcons=true
    @AppStorage("LogFontName") private var fontName = MessageEditorFont.defaultName
    @AppStorage("LogFontSize") private var fontSize = MessageEditorFont.defaultSize
    let rows: [StatusListRow]
    /// Opt-in immutable content epoch for consumers whose text callbacks change
    /// independently of rows (statistics, metadata and lock ownership).
    var contentRevision:UUID?=nil
    var uniformRowGeometry:FileListUniformRowGeometry?=nil
    var ownsNativeColumns=false
    var requiresNativeListBoundary=false
    var leadingColumnCount = 1
    var selectionLabelInset:CGFloat = 24
    var keyboardDeleteEnabled = true
    var keyboardCheckWithoutColumn = false
    var captureWorkingDrag: (([String]) -> WorkingFileListDrag?)? = nil
    var workingDragOrigin: String? = nil
    var nativeColumns = StatusListColumn.allCases
    var rowTexts: [[StatusListColumn: String]]? = nil
    var itemIDs: [String]? = nil
    var copyIDs: (([String], Bool) -> Void)? = nil
    var copyColumnIDs: (([String], StatusListColumn) -> Void)? = nil
    var captureColumnCopy: (([String], StatusListColumn) -> (() -> Void)?)? = nil
    var toggleCheckIDs: (([String], String) -> Void)? = nil
    var configureRefresh: ((Probe) -> Void)? = nil
    var watermarkIcon: MenuIcon? = nil
    var preferences:UserDefaults = .standard
    let visibleColumns: Set<StatusListColumn>
    var availableColumns: Set<StatusListColumn> = Set(StatusListColumn.allCases)
    let columnText: (StatusEntry, StatusListColumn) -> String
    let savedOrder: [StatusListColumn]
    let savedWidths: [StatusListColumn: Double]
    let saveLayout: ([StatusListColumn], [StatusListColumn: Double]) -> Bool
    let setColumnVisible: (StatusListColumn, Bool) -> Void
    let resetColumns: (@escaping () async -> Bool, @escaping () -> Void) -> Void
    @Binding var focusedPath: String?
    let enabled: Bool
    let delete: ([StatusEntry], StatusEntry, Bool) -> Void
    let copy: ([StatusEntry], Bool) -> Void
    let copyColumn: ([StatusEntry], StatusListColumn) -> Void
    let toggleCheck: ([StatusEntry], StatusEntry) -> Void

    func makeNSView(context: Context) -> Probe {let probe=Probe();probe.requiresNativeListBoundary=requiresNativeListBoundary;return probe}
    func sizeThatFits(_ proposal: ProposedViewSize, nsView: Probe, context: Context) -> CGSize? {
        CGSize(width: proposal.width ?? nsView.frame.width, height: proposal.height ?? nsView.frame.height)
    }
    func updateNSView(_ view: Probe, context: Context) {
        view.requiresNativeListBoundary=requiresNativeListBoundary
        view.preferences=preferences;view.menuIconPreference=showMenuIcons
        view.fileListFont = useLogFont ? MessageEditorFont.resolve(name: fontName, size: fontSize) : nil
        view.uniformRowGeometry=uniformRowGeometry;view.ownsNativeColumns=ownsNativeColumns
        view.leadingColumnCount = leadingColumnCount; view.selectionLabelInset=selectionLabelInset; view.keyboardDeleteEnabled = keyboardDeleteEnabled; view.keyboardCheckWithoutColumn = keyboardCheckWithoutColumn
        view.captureWorkingDrag = captureWorkingDrag; view.workingDragOrigin = workingDragOrigin
        view.nativeColumns = nativeColumns; view.rowTexts = rowTexts; view.itemIDs = itemIDs
        view.copyIDs = copyIDs; view.copyColumnIDs = copyColumnIDs; view.captureColumnCopy = captureColumnCopy; view.toggleCheckIDs = toggleCheckIDs
        view.columnText = columnText
        view.watermarkIcon = showListBackground ? watermarkIcon:nil
        view.savedOrder = savedOrder; view.savedWidths = savedWidths; view.saveLayout = saveLayout
        view.availableColumns = availableColumns; view.visibleColumns = visibleColumns; view.setColumnVisible = setColumnVisible; view.resetColumns = resetColumns
        view.rows=rows;view.contentRevision=contentRevision; view.focusedPath = $focusedPath
        view.enabled = enabled; view.delete = delete; view.copy = copy; view.copyColumn = copyColumn; view.toggleCheck = toggleCheck
        configureRefresh?(view)
        view.scheduleColumnConfiguration()
    }
    static func dismantleNSView(_ view: Probe, coordinator: ()) { view.stopObserving() }

    final class Probe: NSView, NSDraggingSource {
        var preferences:UserDefaults = .standard
        var ownsNativeColumns=false
        var requiresNativeListBoundary=false
        var menuIconPreference=true
        var fileListFont: NSFont?
        var uniformRowGeometry:FileListUniformRowGeometry?
        var rows: [StatusListRow] = []
        var contentRevision:UUID?
        private(set) var configurationApplications=0
        private func invalidateConfiguration(){appliedConfiguration=nil}
        private struct ConfigurationState:Equatable{
            let content:UUID?,rows:[StatusListRow],texts:[[StatusListColumn:String]]?,ids:[String]?
            let columns:[StatusListColumn],visible:Set<StatusListColumn>,available:Set<StatusListColumn>,order:[StatusListColumn],widths:[StatusListColumn:Double]
            let enabled:Bool,leading:Int,inset:CGFloat,fontName:String,fontSize:CGFloat,geometry:[CGFloat],groupFontName:String,preferences:ObjectIdentifier
            let watermark:MenuIcon?
        }
        private var appliedConfiguration:ConfigurationState?
        private struct HeaderMenuState:Equatable{
            let columns:[StatusListColumn],visible:Set<StatusListColumn>,available:Set<StatusListColumn>,enabled:Bool,icons:Bool,preferences:ObjectIdentifier
        }
        private var appliedHeaderMenu:HeaderMenuState?
        private var installedHeaderMenu:NSMenu?
        private weak var configuredHeader:NSTableHeaderView?
        private var adornmentBounds:NSRect?
        private var adornmentViewport:NSRect?
        private func updateAdornmentGeometry(_ table:NSTableView){
            guard adornmentBounds != table.bounds || adornmentViewport != table.visibleRect else{return}
            adornmentBounds=table.bounds;adornmentViewport=table.visibleRect
            if let groupHeaders{if groupHeaders.frame != table.bounds{groupHeaders.frame=table.bounds};groupHeaders.needsDisplay=true}
            if let watermark{if watermark.frame != table.bounds{watermark.frame=table.bounds};watermark.needsDisplay=true}
        }
        var leadingColumnCount = 1
        var selectionLabelInset:CGFloat = 24
        var keyboardDeleteEnabled = true
        var keyboardCheckWithoutColumn = false
        var captureWorkingDrag: (([String]) -> WorkingFileListDrag?)?
        var workingDragOrigin: String?
        private struct WorkingDragPress {
            let point:NSPoint, row:Int, rows:[Data], generation:UUID
        }
        private var workingDragPress:WorkingDragPress?
        private(set) var activeWorkingDrag:WorkingFileListDrag?
        // A native drag may outlive its source window. Released only by AppKit's
        // terminal session callback, rather than owner retirement.
        private var workingDragSessionOwner:Probe?
        var nativeTable:NSTableView? {configuredTable}
        /// Read the highlighted native rows at the gesture, after AppKit has
        /// handled ordinary click/Shift/Command selection. Checkbox state is absent.
        func workingDragSelection()->WorkingFileListDrag? {
            guard integrationActive,enabled,let captureWorkingDrag,let table=configuredTable,
                  let window,table.window===window,window.attachedSheet==nil,NSApp.modalWindow==nil,
                  table.numberOfRows==rows.count else{return nil}
            let paths=table.selectedRowIndexes.compactMap { rows.indices.contains($0) ? rows[$0].entry?.path:nil }
            guard !paths.isEmpty else{return nil}
            return captureWorkingDrag(paths)
        }
        func draggingSession(_ session:NSDraggingSession,sourceOperationMaskFor context:NSDraggingContext)->NSDragOperation {activeWorkingDrag?.fileURLs.isEmpty == false ? [.copy,.move]:.copy}
        func ignoreModifierKeys(for session:NSDraggingSession)->Bool {false}
        func draggingSession(_ session:NSDraggingSession,endedAt screenPoint:NSPoint,operation:NSDragOperation) {
            activeWorkingDrag=nil;workingDragPress=nil;workingDragSessionOwner=nil
        }
        private func rememberWorkingDragPress(_ event:NSEvent) {
            workingDragPress=nil
            guard captureWorkingDrag != nil,integrationActive,enabled,event.clickCount==1,
                  let table=configuredTable,let window,table.window===window,window.attachedSheet==nil,NSApp.modalWindow==nil else{return}
            let point=table.convert(event.locationInWindow,from:nil),row=table.row(at:point),column=table.column(at:point)
            guard table.visibleRect.contains(point),rows.indices.contains(row),rows[row].entry != nil,column>=leadingColumnCount else{return}
            // A checkbox embedded in the path column has no separate NSTableColumn.
            if leadingColumnCount==0,columnDefinition(atNativeIndex:column) == .path,
               point.x-table.rect(ofColumn:column).minX < selectionLabelInset{return}
            workingDragPress = .init(point:event.locationInWindow,row:row,rows:rows.map {Data(($0.entry?.path ?? "\0group").utf8)},generation:integrationGeneration)
        }
        private func beginWorkingDrag(_ event:NSEvent)->Bool {
            guard let press=workingDragPress,press.generation==integrationGeneration,
                  press.rows==rows.map({Data(($0.entry?.path ?? "\0group").utf8)}),
                  hypot(event.locationInWindow.x-press.point.x,event.locationInWindow.y-press.point.y)>=4,
                  let table=configuredTable,table.selectedRowIndexes.contains(press.row),let drag=workingDragSelection() else{return false}
            workingDragPress=nil;activeWorkingDrag=drag;workingDragSessionOwner=self
            let point=table.convert(event.locationInWindow,from:nil)
            let items=drag.writers.enumerated().map {index,writer in
                let item=NSDraggingItem(pasteboardWriter:writer)
                let icon=drag.fileURLs.indices.contains(index) ? NSWorkspace.shared.icon(forFile:drag.fileURLs[index].path):MenuIcon.copy.image()
                item.setDraggingFrame(NSRect(x:point.x+CGFloat(index)*3,y:point.y+CGFloat(index)*3,width:24,height:24),contents:icon)
                return item
            }
            table.beginDraggingSession(with:items,event:event,source:self)
            return true
        }
        var nativeColumns = StatusListColumn.allCases
        var rowTexts: [[StatusListColumn: String]]? = nil
        var itemIDs: [String]? = nil
        var copyIDs: (([String], Bool) -> Void)? = nil
        var copyColumnIDs: (([String], StatusListColumn) -> Void)? = nil
        var captureColumnCopy: (([String], StatusListColumn) -> (() -> Void)?)? = nil
        var toggleCheckIDs: (([String], String) -> Void)? = nil
        var visibleColumns = Set(StatusListColumn.defaultColumns)
        var availableColumns = Set(StatusListColumn.allCases)
        var columnText: (StatusEntry, StatusListColumn) -> String = { _, _ in "" }
        var savedOrder = StatusListColumn.allCases
        var savedWidths: [StatusListColumn: Double] = [:]
        var saveLayout: ([StatusListColumn], [StatusListColumn: Double]) -> Bool = { _, _ in false }
        var setColumnVisible: (StatusListColumn, Bool) -> Void = { _, _ in }
        var resetColumns: (@escaping () async -> Bool, @escaping () -> Void) -> Void = { _, _ in }
        private var resetAlert:NSAlert?
        private var resetReply:((Bool)->Void)?
        lazy var confirmResetColumns:(NSWindow) async -> Bool = { [weak self] window in
            guard let self,self.integrationActive,self.window === window,window.attachedSheet == nil else {return false}
            let alert=NSAlert();alert.messageText="Are you sure to reset columns?"
            alert.addButton(withTitle:"Yes");alert.addButton(withTitle:"No");self.resetAlert=alert
            return await withCheckedContinuation { continuation in
                self.resetReply={continuation.resume(returning:$0)}
                alert.beginSheetModal(for:window) { [weak self] response in
                    guard let self,self.resetAlert === alert else {return}
                    self.finishResetQuestion(response == .alertFirstButtonReturn)
                }
            }
        }
        private func finishResetQuestion(_ accepted:Bool) {
            let reply=resetReply;resetReply=nil
            if let alert=resetAlert {resetAlert=nil;alert.window.sheetParent?.endSheet(alert.window,returnCode:.abort);alert.window.orderOut(nil)}
            reply?(accepted)
        }
        /// The caller supplies the exact list instance and captured path. Wait
        /// for SwiftUI's native selection projection instead of focusing another
        /// table which still has an old selected row.
        func focusFile(_ path:String)->Bool {
            guard integrationActive,enabled,let window,window.attachedSheet==nil,
                  focusedPath?.wrappedValue.map({GitReferenceName.equal($0,path)}) == true,
                  let table=configuredTable,table.window===window,table.numberOfRows==rows.count,
                  let row=rows.firstIndex(where:{$0.entry.map{GitReferenceName.equal($0.path,path)} ?? false}),
                  table.selectedRowIndexes==IndexSet(integer:row) else{return false}
            table.scrollRowToVisible(row)
            return window.makeFirstResponder(table)
        }
        private weak var boundTable:NSTableView?
        private weak var configuredBoundary:NSView?
        private var configuredWithBoundary=false
        private var configuredTable:NSTableView? {
            get {
                guard let table=boundTable,admitsTableScope(table) else{return nil}
                if requiresNativeListBoundary || configuredWithBoundary {
                    guard integrationActive,configuredWithBoundary,configuredBoundary === NativeListOwnershipBoundary.containing(self) else{return nil}
                }
                return table
            }
            set {boundTable=newValue}
        }
        private func admitsTableScope(_ table:NSTableView)->Bool {
            guard requiresNativeListBoundary || configuredWithBoundary else{return true}
            guard let owner=NativeListOwnershipBoundary.containing(self),let window,table.window === window else{return false}
            let candidates=NativeListOwnershipBoundary.tables(in:owner)
            return candidates.count==1 && candidates[0] === table && NativeListOwnershipBoundary.containing(table) === owner
        }
        /// Release only this table association, retaining mount/layout observers
        /// so an empty or late replacement pane can publish its own Table later.
        private func detachBoundaryTable() {
            if let previous=boundTable {
                NativeListSelection.remove(from:previous,client:self);NativeReportRowGeometry.remove(from:previous,client:self)
                if previous.headerView?.menu === installedHeaderMenu {previous.headerView?.menu=nil}
            }
            CommitNativeColumnOwnership.remove(boundTable,columns:originalColumns,owner:self);columnOwnershipInstalled=false
            releasePendingSurface();cancelListPosition();finishResetQuestion(false)
            for observer in geometryObservers+layoutObservers{NotificationCenter.default.removeObserver(observer)}
            geometryObservers=[];layoutObservers=[];groupHeaders?.removeFromSuperview();groupHeaders=nil;watermark?.removeFromSuperview();watermark=nil
            boundTable=nil;configuredBoundary=nil;configuredWithBoundary=false;originalColumns=[];originalWidths=[:];desiredColumns=[];desiredWidths=[:];columnDefinitions=[:]
            invalidateConfiguration();appliedHeaderMenu=nil;installedHeaderMenu=nil;configuredHeader=nil;adornmentBounds=nil;adornmentViewport=nil
            trackingHeader=false;draggingHeader=false;workingDragPress=nil;contextColumn=nil;contextEntries=[];contextIDs=[]
        }
        private var columnDefinitions: [ObjectIdentifier: StatusListColumn] = [:]
        private var originalColumns: [NSTableColumn] = []
        private var originalWidths: [ObjectIdentifier: CGFloat] = [:]
        private var desiredColumns: [NSTableColumn] = []
        private var desiredWidths: [ObjectIdentifier: CGFloat] = [:]
        private var layoutObservers: [NSObjectProtocol] = []
        private var geometryObservers: [NSObjectProtocol] = []
        private(set) var groupHeaders: FileListGroupHeaders?
        var watermarkIcon: MenuIcon?
        private(set) var watermark: FileListWatermark?
        private var integrationActive = false
        private var integrationGeneration = UUID()
        private var configurationScheduled = false
        private var configuringColumns=false
        private var mountObserver:NSObjectProtocol?
        private weak var pendingColumnSurface:NSScrollView?
        private var pendingSurfaceAlpha:CGFloat?
        private(set) var rejectedColumnResets=0
        private(set) var nativeColumnResetAttempts=[String]()
        private var columnOwnershipInstalled=false
        private func rejectedColumnReset(_ detail:String) {
            rejectedColumnResets+=1
            if nativeColumnResetAttempts.count>=128 {nativeColumnResetAttempts.removeFirst()}
            nativeColumnResetAttempts.append(detail)
        }
        private var headerGestureOwnsLayout:Bool {enabled && trackingHeader && draggingHeader}
        fileprivate func admitsNativeHidden(_ column:NSTableColumn,value:Bool)->Bool {
            guard ownsNativeColumns,integrationActive,column.tableView === configuredTable else{return true}
            if adjustingLayout{return true}
            let desired=columnDefinitions[ObjectIdentifier(column)].map{!visibleColumns.contains($0) && $0 != .path} ?? false
            if value != desired{rejectedColumnReset("hidden \(column.title): \(column.isHidden) -> \(value), owned=\(desired)");return false};return true
        }
        fileprivate func admitsNativeWidth(_ column:NSTableColumn,value:CGFloat)->Bool {
            guard ownsNativeColumns,integrationActive,column.tableView === configuredTable else{return true}
            if adjustingLayout || headerGestureOwnsLayout{return true}
            guard let desired=desiredWidths[ObjectIdentifier(column)] else{return true}
            if value != desired && value != column.width{rejectedColumnReset("width \(column.title): \(column.width) -> \(value), owned=\(desired)");return false};return true
        }
        fileprivate func admitsNativeMove(_ table:NSTableView,from:Int,to:Int)->Bool {
            guard ownsNativeColumns,integrationActive,table === configuredTable else{return true}
            if adjustingLayout || headerGestureOwnsLayout{return true}
            guard table.tableColumns.indices.contains(from),table.tableColumns.indices.contains(to) else{return false}
            var proposed=table.tableColumns;let column=proposed.remove(at:from);proposed.insert(column,at:to)
            if proposed.map(ObjectIdentifier.init) != desiredColumns.map(ObjectIdentifier.init){rejectedColumnReset("move \(from) -> \(to)");return false};return true
        }
        private func releasePendingSurface() {
            if let pendingColumnSurface,let pendingSurfaceAlpha {pendingColumnSurface.alphaValue=pendingSurfaceAlpha}
            pendingColumnSurface=nil;pendingSurfaceAlpha=nil
        }
        private func awaitColumns(_ table:NSTableView) {
            guard ownsNativeColumns,configuredTable !== table,let scroll=table.enclosingScrollView else{return}
            if pendingColumnSurface !== scroll {releasePendingSurface();pendingColumnSurface=scroll;pendingSurfaceAlpha=scroll.alphaValue}
            scroll.alphaValue=0
        }
        private var needsColumnBinding:Bool {
            guard integrationActive else{return false}
            if requiresNativeListBoundary || configuredWithBoundary {
                guard let boundary=NativeListOwnershipBoundary.containing(self),configuredBoundary === boundary else{return true}
            }
            guard let configuredTable else{return true}
            return configuredTable.window !== window || configuredTable.tableColumns.count != nativeColumns.count+leadingColumnCount || Set(configuredTable.tableColumns.map(ObjectIdentifier.init)) != Set(originalColumns.map(ObjectIdentifier.init)) || configuredTable.headerView !== configuredHeader || configuredTable.headerView?.menu==nil
        }
        var nativeColumnLayoutReady:Bool {
            guard ownsNativeColumns,integrationActive,columnOwnershipInstalled,!needsColumnBinding,appliedConfiguration != nil,let table=configuredTable else{return false}
            return table.tableColumns.map(ObjectIdentifier.init)==desiredColumns.map(ObjectIdentifier.init) && table.tableColumns.allSatisfy {column in
                let hidden=columnDefinitions[ObjectIdentifier(column)].map{!visibleColumns.contains($0) && $0 != .path} ?? false
                return column.isHidden==hidden && desiredWidths[ObjectIdentifier(column)].map{abs(column.width-$0)<=0.5}==true
            }
        }
        override func viewDidMoveToSuperview() {
            super.viewDidMoveToSuperview()
            if integrationActive,needsColumnBinding {configureColumns()}
        }
        override func layout() {
            super.layout()
            if ownsNativeColumns,needsColumnBinding {configureColumns()}
        }
        func scheduleColumnConfiguration() {
            guard !configurationScheduled else { return }; configurationScheduled = true
            let generation = integrationGeneration
            DispatchQueue.main.async { [weak self] in
                guard let self, self.integrationGeneration == generation else { return }
                self.configurationScheduled = false
                guard self.integrationActive else { return }; self.configureColumns()
            }
        }
        override func viewDidChangeEffectiveAppearance() {
            super.viewDidChangeEffectiveAppearance();invalidateConfiguration();scheduleColumnConfiguration()
        }
        private func configureGroupHeadings(_ table: NSTableView) {
            guard rows.contains(where: { $0.group != nil }) else { groupHeaders?.removeFromSuperview(); groupHeaders = nil; return }
            let layer = groupHeaders ?? FileListGroupHeaders(frame: table.bounds)
            groupHeaders = layer; layer.table = table; layer.rows = rows
            layer.font = fileListFont.map { NSFontManager.shared.convert($0, toHaveTrait: .boldFontMask) } ?? NSFont.boldSystemFont(ofSize: NSFont.systemFontSize)
            layer.frame = table.bounds; layer.setAccessibilityElement(false)
            table.addSubview(layer, positioned: .above, relativeTo: nil)
            layer.needsDisplay = true
        }
        private struct ListPosition {
            let origin: NSPoint
            let selectedIndex: Int?
            let focusedIndex: Int?
            let selectedIDs: GitPathSet
            let focusedID: String?
            let readingIntent: Int
        }
        private var readingIntent = 0
        private var listPosition: ListPosition?
        private var positionGeneration = UUID()
        private var positionCompletion: (() -> Void)?
        private func finishListPosition() { let reply = positionCompletion; positionCompletion = nil; reply?() }

        func cancelListPosition() { positionGeneration = UUID(); listPosition = nil; finishListPosition() }
        func storeListPosition(selectedIDs: GitPathSet? = nil) {
            positionGeneration = UUID(); finishListPosition()
            guard let table = configuredTable, let scroll = table.enclosingScrollView else { listPosition = nil; return }
            let ids = itemIDs ?? rows.map(\.id)
            guard table.numberOfRows == ids.count else { return }
            let selected = selectedIDs ?? GitPathSet(table.selectedRowIndexes.compactMap { ids.indices.contains($0) ? ids[$0] : nil })
            let mark = focusedPath?.wrappedValue ?? ids.first {selected.contains($0)}
            listPosition = ListPosition(origin: scroll.contentView.bounds.origin, selectedIndex: ids.indices.first {selected.contains(ids[$0])} ?? table.selectedRowIndexes.first,
                focusedIndex: mark.flatMap { mark in ids.firstIndex { GitReferenceName.equal($0,mark) } }, selectedIDs: selected, focusedID: mark, readingIntent: readingIntent)
        }
        func restoreListPosition(ids: [String], enabled: Bool, completion: @escaping () -> Void = {}) {
            finishListPosition()
            let position = listPosition; listPosition = nil
            positionGeneration = UUID(); let generation = positionGeneration
            var answered = false
            let reply = { guard !answered else { return }; answered = true; completion() }
            positionCompletion = reply
            DispatchQueue.main.async { [weak self] in
                guard let self else { reply(); return }
                self.applyListPosition(position, ids: ids, enabled: enabled, generation: generation, remaining: 1000)
            }
        }
        private func applyListPosition(_ position: ListPosition?, ids: [String], enabled: Bool, generation: UUID, remaining: Int) {
            guard positionGeneration == generation else { return }
            if let position, position.readingIntent != readingIntent { finishListPosition(); return }
            guard let table = configuredTable, let scroll = table.enclosingScrollView,
                  table.numberOfRows == ids.count && (itemIDs ?? rows.map(\.id)) == ids else {
                if remaining > 0 && window != nil { DispatchQueue.main.asyncAfter(deadline: .now() + 0.005) { [weak self] in
                    self?.applyListPosition(position, ids: ids, enabled: enabled, generation: generation, remaining: remaining - 1)
                } } else { finishListPosition() }
                return
            }
            configureColumns(); scroll.layoutSubtreeIfNeeded(); table.layoutSubtreeIfNeeded()
            if enabled, let position {
                let fileSlots = ids.indices.filter { rows.count != ids.count || rows[$0].entry != nil }
                var selected = IndexSet(fileSlots.filter { position.selectedIDs.contains(ids[$0]) })
                if selected.isEmpty, !position.selectedIDs.isEmpty, let old = position.selectedIndex,
                   let row = fileSlots.min(by: { abs($0 - old) < abs($1 - old) }) { selected.insert(row) }
                CommitFileInteraction.replaceSelection(in:table,with:selected)
                if let id = position.focusedID, let row = fileSlots.first(where: { GitReferenceName.equal(ids[$0],id) }) { focusedPath?.wrappedValue = ids[row] }
                else if let old = position.focusedIndex, let row = fileSlots.min(by: { abs($0 - old) < abs($1 - old) }) { focusedPath?.wrappedValue = ids[row] }
                else { focusedPath?.wrappedValue = nil }
                scroll.contentView.scroll(to: scroll.contentView.constrainBoundsRect(NSRect(origin: position.origin, size: scroll.contentView.bounds.size)).origin)
            } else {
                table.deselectAll(nil); focusedPath?.wrappedValue = nil; scroll.contentView.scroll(to: .zero)
            }
            scroll.reflectScrolledClipView(scroll.contentView)
            // Give the SwiftUI selection binding the same run-loop turn before
            // callers expose the list as ready for a new selection.
            DispatchQueue.main.async { [weak self] in
                guard let self, self.positionGeneration == generation else { return }
                self.finishListPosition()
            }
        }
        private var trackingHeader = false
        private var draggingHeader = false
        private var adjustingLayout = false
        func rememberNativeColumnLayout(adjustedColumn: StatusListColumn? = nil) {
            guard enabled, !adjustingLayout, let table = configuredTable else { return }
            let order = table.tableColumns.compactMap { columnDefinitions[ObjectIdentifier($0)] }
            var widths = savedWidths
            if let adjustedColumn, let column = table.tableColumns.first(where: { columnDefinitions[ObjectIdentifier($0)] == adjustedColumn }) {
                widths[adjustedColumn] = Double(column.width)
            }
            guard saveLayout(order, widths) else { return }
            savedOrder = order; savedWidths = widths
            desiredColumns = Array(originalColumns.prefix(leadingColumnCount)) + table.tableColumns.filter { columnDefinitions[ObjectIdentifier($0)] != nil }
            desiredWidths = Dictionary(uniqueKeysWithValues: table.tableColumns.map { (ObjectIdentifier($0), $0.width) })
        }
        func fittedWidth(_ column: NSTableColumn, definition: StatusListColumn, includeHeader: Bool) -> CGFloat {
            let font = fileListFont ?? NSFont.systemFont(ofSize: NSFont.systemFontSize)
            let padding: CGFloat = definition == .path ? 38 : 14
            let texts = rowTexts?.map { $0[definition] ?? "" } ?? rows.compactMap(\.entry).map { columnText($0, definition) }
            let content = texts.map { ($0 as NSString).size(withAttributes: [.font: font]).width + padding }.max() ?? column.minWidth
            let header = includeHeader ? (column.title as NSString).size(withAttributes: [.font: font]).width + 20 : 0
            return max(column.minWidth, min(column.maxWidth, ceil(max(content, header))))
        }
        @discardableResult func fitColumn(atNativeIndex index: Int, useDefault: Bool) -> Bool {
            guard enabled, let table = configuredTable, table.tableColumns.indices.contains(index),
                  let definition = columnDefinition(atNativeIndex: index), !table.tableColumns[index].isHidden else { return false }
            let column = table.tableColumns[index]
            var widths = savedWidths
            if useDefault { widths.removeValue(forKey: definition) }
            else { widths[definition] = Double(fittedWidth(column, definition: definition, includeHeader: false)) }
            guard saveLayout(savedOrder, widths) else { return false }
            savedWidths = widths
            configureColumns()
            return true
        }
        func dividerColumn(atHeaderPoint point: NSPoint) -> Int? {
            guard let table = configuredTable, let header = table.headerView, header.bounds.contains(point) else { return nil }
            return table.tableColumns.indices.first { index in
                !table.tableColumns[index].isHidden && columnDefinition(atNativeIndex: index) != nil &&
                abs(point.x - header.headerRect(ofColumn: index).maxX) <= 4
            }
        }
        /// An explicit native layout transaction (saved layout, Fit/Reset or a
        /// captured layout command) is distinct from incidental Table updates.
        func withOwnedColumnLayout(_ change:(NSTableView)->Void) {
            guard integrationActive,let table=configuredTable else{return}
            let previous=adjustingLayout;adjustingLayout=true;defer{adjustingLayout=previous}
            change(table)
        }
        private func applyNativeColumnLayout() {
            guard !trackingHeader else{return}
            withOwnedColumnLayout {table in
                for (index,column) in desiredColumns.enumerated() {
                    if let current=table.tableColumns.firstIndex(where:{$0 === column}),current != index {table.moveColumn(current,toColumn:index)}
                    if let width=desiredWidths[ObjectIdentifier(column)],(ownsNativeColumns ? column.width != width:abs(column.width-width)>0.5) {column.width=width}
                }
            }
        }
        func configureColumns() {
            // Installing column order/widths and native decorations can request
            // layout synchronously. Mount/layout callbacks must not re-enter
            // this procedure before its header/menu ownership is installed.
            guard !configuringColumns,integrationActive,let content=window?.contentView else{return}
            configuringColumns=true;defer{configuringColumns=false}
            let boundary=requiresNativeListBoundary ? NativeListOwnershipBoundary.containing(self):nil
            if configuredWithBoundary || requiresNativeListBoundary {
                if configuredBoundary !== boundary || boundTable.map({!admitsTableScope($0)}) == true {detachBoundaryTable()}
                guard !requiresNativeListBoundary || boundary != nil else{releasePendingSurface();return}
                if let boundary,NativeListOwnershipBoundary.tables(in:boundary).count != 1 {releasePendingSurface();return}
            }
            func find(_ view: NSView) -> NSTableView? {
                if requiresNativeListBoundary,view !== boundary,NativeListOwnershipBoundary.isMarked(view){return nil}
                if let table = view as? NSTableView, contains(table) { return table }
                return view.subviews.compactMap(find).first
            }
            // The background probe can mount before its Table has a nonzero
            // frame. Prefer its nearest unambiguous native-table ancestor;
            // geometry-only discovery used to miss that first configuration.
            func descendantTables(_ view:NSView)->[NSTableView] {
                if requiresNativeListBoundary,view !== boundary,NativeListOwnershipBoundary.isMarked(view){return []}
                if let table=view as? NSTableView{return admitsTableScope(table) ? [table]:[]}
                return view.subviews.flatMap(descendantTables)
            }
            var table=ownsNativeColumns ? configuredTable:nil
            if table?.window !== window {table=nil}
            if table==nil,ownsNativeColumns {
                var ancestor=superview
                while let view=ancestor {
                    let candidates=descendantTables(view)
                    if candidates.count==1 {table=candidates[0];break}
                    if candidates.count>1 {break}
                    if view === boundary {break}
                    ancestor=view.superview
                }
            }
            guard let table=table ?? find(boundary ?? content) else{return}
            guard table.tableColumns.count == nativeColumns.count+leadingColumnCount else{awaitColumns(table);return}
            let currentObjects = Set(table.tableColumns.map(ObjectIdentifier.init))
            let originalObjects = Set(originalColumns.map(ObjectIdentifier.init))
            if configuredTable !== table || currentObjects != originalObjects || layoutObservers.isEmpty {
                if let previous=configuredTable,previous !== table {NativeListSelection.remove(from:previous,client:self);NativeReportRowGeometry.remove(from:previous,client:self)}
                for observer in geometryObservers { NotificationCenter.default.removeObserver(observer) }; geometryObservers = []
                groupHeaders?.removeFromSuperview(); groupHeaders = nil
                watermark?.removeFromSuperview(); watermark = nil
                CommitNativeColumnOwnership.remove(configuredTable,columns:originalColumns,owner:self)
                configuredTable = table; originalColumns = table.tableColumns
                configuredBoundary=boundary;configuredWithBoundary=requiresNativeListBoundary
                invalidateConfiguration();appliedHeaderMenu=nil;installedHeaderMenu=nil;configuredHeader=nil;adornmentBounds=nil;adornmentViewport=nil
                columnDefinitions = Dictionary(uniqueKeysWithValues: zip(table.tableColumns.dropFirst(leadingColumnCount), nativeColumns).map { column, fallback in
                    let named = FileListLabels.column(named:column.headerCell.stringValue)
                    return (ObjectIdentifier(column), named.flatMap { nativeColumns.contains($0) ? $0 : nil } ?? fallback)
                })
                originalWidths = Dictionary(uniqueKeysWithValues: table.tableColumns.map { (ObjectIdentifier($0), $0.width) })
                desiredColumns = originalColumns; desiredWidths = originalWidths
                columnOwnershipInstalled=false
                for observer in layoutObservers { NotificationCenter.default.removeObserver(observer) }
                layoutObservers = [NSTableView.columnDidMoveNotification, NSTableView.columnDidResizeNotification].map { name in
                    NotificationCenter.default.addObserver(forName: name, object: table, queue: .main) { [weak self] notification in
                        guard let self, self.trackingHeader,
                              self.draggingHeader || NSApplication.shared.currentEvent?.type == .leftMouseDragged else { return }
                        self.draggingHeader = true
                        let column = notification.userInfo?["NSTableColumn"] as? NSTableColumn
                        let adjusted = name == NSTableView.columnDidResizeNotification ? column.flatMap { self.columnDefinitions[ObjectIdentifier($0)] } : nil
                        self.rememberNativeColumnLayout(adjustedColumn: adjusted)
                    }
                }
            }
            if ownsNativeColumns,!columnOwnershipInstalled {
                CommitNativeColumnOwnership.install(table,columns:originalColumns,owner:self);columnOwnershipInstalled=true
            } else if !ownsNativeColumns,columnOwnershipInstalled {
                CommitNativeColumnOwnership.remove(table,columns:originalColumns,owner:self);columnOwnershipInstalled=false
            }
            let geometry=uniformRowGeometry
            let state=ConfigurationState(content:contentRevision,rows:rows,texts:rowTexts,ids:itemIDs,columns:nativeColumns,visible:visibleColumns,available:availableColumns,order:savedOrder,widths:savedWidths,enabled:enabled,leading:leadingColumnCount,inset:selectionLabelInset,fontName:fileListFont?.fontName ?? "",fontSize:fileListFont?.pointSize ?? 0,geometry:geometry.map{[$0.font.pointSize,$0.groupFont.pointSize,$0.minimumContentHeight,$0.verticalPadding]} ?? [],groupFontName:geometry.map{$0.font.fontName+"/"+$0.groupFont.fontName} ?? "",preferences:ObjectIdentifier(preferences),watermark:watermarkIcon)
            let menuState=HeaderMenuState(columns:nativeColumns,visible:visibleColumns,available:availableColumns,enabled:enabled,icons:MenuPresentationSettings.applicationContextIcons(defaults:preferences),preferences:ObjectIdentifier(preferences))
            // Always refresh action closures in updateNSView, but avoid native
            // decoration/header mutation for unrelated draft/caret publications.
            let visibilityCurrent=table.tableColumns.allSatisfy{column in
                guard let definition=columnDefinitions[ObjectIdentifier(column)] else{return true}
                return column.isHidden == (!visibleColumns.contains(definition) && definition != .path)
            }
            if contentRevision != nil,appliedConfiguration==state,visibilityCurrent,configuredHeader === table.headerView,appliedHeaderMenu==menuState,NativeListSelection.usesFullRowSelection(in:table) != nil {
                applyNativeColumnLayout()
                updateAdornmentGeometry(table)
                if let installedHeaderMenu,table.headerView?.menu !== installedHeaderMenu{table.headerView?.menu=installedHeaderMenu}
                return
            }
            appliedConfiguration=state;configurationApplications += 1
            let byDefinition = Dictionary(uniqueKeysWithValues: originalColumns.dropFirst(leadingColumnCount).compactMap { column -> (StatusListColumn, NSTableColumn)? in
                columnDefinitions[ObjectIdentifier(column)].map { ($0, column) }
            })
            NativeListSelection.install(on:table,preferences:preferences,primaryColumn:byDefinition[.path],labelText:{[weak self] row in
                guard let self,self.rows.indices.contains(row),self.rows[row].group==nil else{return nil}
                if let texts=self.rowTexts,texts.indices.contains(row) {return texts[row][.path]}
                return self.rows[row].entry.map{self.columnText($0,.path)}
            },font:fileListFont,leadingInset:selectionLabelInset,client:self)
            if let geometry=uniformRowGeometry {
                NativeReportRowGeometry.install(on:table,font:geometry.font,groupFont:geometry.groupFont,minimumContentHeight:geometry.minimumContentHeight,verticalPadding:geometry.verticalPadding,client:self,rowIDs:{[weak self,weak table] in
                    guard let self,let table,self.integrationActive,self.configuredTable === table,self.window === table.window,table.numberOfRows==self.rows.count else{return nil}
                    return self.rows.map{Data($0.id.utf8)}
                })
            } else {NativeReportRowGeometry.remove(from:table,client:self)}
            desiredColumns = Array(originalColumns.prefix(leadingColumnCount)) + savedOrder.compactMap { byDefinition[$0] }
            desiredWidths = originalWidths
            for (definition, column) in byDefinition where visibleColumns.contains(definition) && savedWidths[definition] == nil {
                desiredWidths[ObjectIdentifier(column)] = fittedWidth(column, definition: definition, includeHeader: true)
            }
            for (definition, width) in savedWidths {
                if let column = byDefinition[definition] { desiredWidths[ObjectIdentifier(column)] = max(column.minWidth, min(column.maxWidth, CGFloat(width))) }
            }
            if table.allowsColumnReordering != enabled{table.allowsColumnReordering=enabled}
            if table.allowsColumnResizing != enabled{table.allowsColumnResizing=enabled}
            if table.columnAutoresizingStyle != .noColumnAutoresizing{table.columnAutoresizingStyle = .noColumnAutoresizing}
            for column in table.tableColumns {
                if let definition=columnDefinitions[ObjectIdentifier(column)] {
                    let hidden = !visibleColumns.contains(definition) && definition != .path
                    if column.isHidden != hidden{column.isHidden=hidden}
                }
            }
            applyNativeColumnLayout()
            releasePendingSurface()
            if configuredHeader !== table.headerView || appliedHeaderMenu != menuState || table.headerView?.menu == nil{
                let menu=columnMenu();table.headerView?.menu=menu;installedHeaderMenu=menu;configuredHeader=table.headerView;appliedHeaderMenu=menuState
            }
            configureGroupHeadings(table)
            if let watermarkIcon {
                let layer = watermark ?? FileListWatermark(frame: table.bounds)
                watermark = layer; layer.table = table; layer.preferences = preferences
                layer.frame = table.bounds; layer.setIcon(watermarkIcon); layer.setAccessibilityElement(false)
                table.addSubview(layer, positioned: .below, relativeTo: nil)
            } else { watermark?.removeFromSuperview(); watermark = nil }
            updateAdornmentGeometry(table)
            if geometryObservers.isEmpty {
                table.postsFrameChangedNotifications = true
                var observations:[(Notification.Name,AnyObject)]=[(NSView.frameDidChangeNotification,table),(UserDefaults.didChangeNotification,preferences)]
                if let clip = table.enclosingScrollView?.contentView { clip.postsBoundsChangedNotifications = true; observations.append((NSView.boundsDidChangeNotification, clip)) }
                if let window { observations.append((NSWindow.didResizeNotification, window)) }
                geometryObservers = observations.map { name, object in
                    NotificationCenter.default.addObserver(forName: name, object: object, queue: .main) { [weak self] _ in
                        guard let self,!self.adjustingLayout else{return}
                        if name == UserDefaults.didChangeNotification{self.invalidateConfiguration()}
                        self.scheduleColumnConfiguration()
                    }
                }
            }
        }
        func columnDefinition(atNativeIndex index: Int) -> StatusListColumn? {
            guard let table = configuredTable, table.tableColumns.indices.contains(index) else { return nil }
            return columnDefinitions[ObjectIdentifier(table.tableColumns[index])]
        }
        func columnMenu() -> NSMenu {
            let menu = NSMenu(); menu.autoenablesItems = false
            let reset = NSMenuItem(title: NSLocalizedString("Reset columns",comment:""), action: #selector(resetColumnLayout(_:)), keyEquivalent: "")
            reset.target = self; reset.image=MenuIcon.reset.contextImage(defaults:preferences); reset.isEnabled = enabled; menu.addItem(reset); menu.addItem(.separator())
            for (index, column) in StatusListColumn.allCases.enumerated() where column != .path && nativeColumns.contains(column) && availableColumns.contains(column) {
                let item = NSMenuItem(title: FileListLabels.caption(column.rawValue), action: #selector(toggleColumn(_:)), keyEquivalent: "")
                item.target = self; item.image=MenuIcon.settingsDialogs.contextImage(defaults:preferences); item.tag = index; item.state = visibleColumns.contains(column) ? .on : .off
                item.isEnabled = enabled && column != .path; menu.addItem(item)
            }
            return menu
        }
        @objc private func toggleColumn(_ sender: NSMenuItem) {
            guard enabled, StatusListColumn.allCases.indices.contains(sender.tag) else { return }
            let column = StatusListColumn.allCases[sender.tag]
            guard column != .path, availableColumns.contains(column) else { return }
            setColumnVisible(column, !visibleColumns.contains(column))
        }
        @objc private func resetColumnLayout(_ sender: Any?) {
            guard enabled, let window, window.attachedSheet == nil else { return }
            resetColumns({ [weak self, weak window] in
                guard let self, let window else { return false }
                let approved = await self.confirmResetColumns(window)
                return approved && self.window === window
            }, { [weak self] in self?.resetNativeLayout() })
        }
        private func resetNativeLayout() {
            guard configuredTable != nil else { return }
            desiredColumns = originalColumns; desiredWidths = originalWidths
            applyNativeColumnLayout()
        }
        var focusedPath: Binding<String?>?
        private var contextColumn: StatusListColumn?
        private var contextEntries: [StatusEntry] = []
        private var contextIDs: [String] = []
        var enabled = false
        var delete: ([StatusEntry], StatusEntry, Bool) -> Void = { _, _, _ in }
        var copy: ([StatusEntry], Bool) -> Void = { _, _ in }
        var copyColumn: ([StatusEntry], StatusListColumn) -> Void = { _, _ in }
        var toggleCheck: ([StatusEntry], StatusEntry) -> Void = { _, _ in }
        private var closeObserver:NSObjectProtocol?
        private var monitor: Any?
        private var menuObserver: NSObjectProtocol?
        func acceptsFileDrop(at location: CGPoint) -> Bool {
            guard enabled, window?.attachedSheet == nil, let table = configuredTable else { return false }
            if let workingDragOrigin,FileListDrag.isOwnWorkingDrop(pasteboard:NSPasteboard(name:.drag),origin:workingDragOrigin){return false}
            let point = NSPoint(x: location.x, y: isFlipped ? location.y : bounds.height - location.y)
            let row = table.row(at: table.convert(point, from: self))
            return row < 0 || rows.indices.contains(row) && rows[row].group == nil
        }
        override func hitTest(_ point: NSPoint) -> NSView? { nil }
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow(); stopObserving()
            guard window != nil else { return }
            integrationActive = true
            if ownsNativeColumns {configureColumns()}
            scheduleColumnConfiguration()
            // The representable may receive its opt-in after mounting. Keep
            // this lifecycle notification passive for all other list consumers.
            mountObserver=NotificationCenter.default.addObserver(forName:NSWindow.didUpdateNotification,object:window,queue:.main) { [weak self] _ in
                MainActor.assumeIsolated {guard let self,self.ownsNativeColumns,self.needsColumnBinding else{return};self.configureColumns()}
            }
            closeObserver=NotificationCenter.default.addObserver(forName:NSWindow.willCloseNotification,object:window,queue:.main) { [weak self] _ in
                MainActor.assumeIsolated {self?.stopObserving()}
            }
            monitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .leftMouseDragged, .leftMouseUp, .rightMouseDown, .scrollWheel, .keyDown]) { [weak self] event in
                guard let self else { return event }
                return self.observe(event)
            }
            menuObserver = NotificationCenter.default.addObserver(forName: NSMenu.didBeginTrackingNotification, object: nil, queue: .main) { [weak self] notification in
                guard let menu = notification.object as? NSMenu else { return }
                self?.prepareClipboardMenu(menu)
            }
        }
        func stopObserving() {
            CommitNativeColumnOwnership.remove(boundTable,columns:originalColumns,owner:self);columnOwnershipInstalled=false
            releasePendingSurface()
            if let mountObserver {NotificationCenter.default.removeObserver(mountObserver);self.mountObserver=nil}
            if let boundTable {NativeListSelection.remove(from:boundTable,client:self);NativeReportRowGeometry.remove(from:boundTable,client:self)}
            finishResetQuestion(false)
            if let closeObserver {NotificationCenter.default.removeObserver(closeObserver);self.closeObserver=nil}
            integrationActive = false; integrationGeneration = UUID(); configurationScheduled = false
            invalidateConfiguration();appliedHeaderMenu=nil;installedHeaderMenu=nil;configuredHeader=nil;adornmentBounds=nil;adornmentViewport=nil
            workingDragPress=nil
            for observer in geometryObservers { NotificationCenter.default.removeObserver(observer) }; geometryObservers = []
            groupHeaders?.removeFromSuperview(); groupHeaders = nil
            watermark?.removeFromSuperview(); watermark = nil
            cancelListPosition()
            if let monitor { NSEvent.removeMonitor(monitor) }
            monitor = nil
            if let menuObserver { NotificationCenter.default.removeObserver(menuObserver) }
            menuObserver = nil
            for observer in layoutObservers { NotificationCenter.default.removeObserver(observer) }
            layoutObservers = []
        }
        deinit { stopObserving() }
        private final class ColumnCopyInvocation: NSObject {
            let invoke: () -> Void
            init(_ invoke: @escaping () -> Void) { self.invoke = invoke }
        }
        private func prepareClipboardMenu(_ menu: NSMenu) {
            guard window?.isKeyWindow == true, let column = contextColumn, (!contextEntries.isEmpty || !contextIDs.isEmpty),
                  let submenu = menu.items.first(where: { $0.title == NSLocalizedString("Copy to Clipboard",comment:"") || $0.title == "Copy to Clipboard" })?.submenu else { return }
            let identifier = NSUserInterfaceItemIdentifier("TurtleGit.CopyColumn")
            if let previous = submenu.items.first(where: { $0.identifier == identifier }) { submenu.removeItem(previous) }
            let item = NSMenuItem(title: NSLocalizedString("column",comment:"")+" '"+FileListLabels.caption(column.rawValue)+"'", action: #selector(copyCurrentColumn(_:)), keyEquivalent: "")
            item.identifier = identifier; item.target = self
            if let captureColumnCopy {
                guard let invoke = captureColumnCopy(contextIDs.isEmpty ? contextEntries.map(\.path) : contextIDs, column) else { return }
                item.representedObject = ColumnCopyInvocation(invoke)
            }
            if let image = MenuIcon.copy.contextImage(defaults:preferences)?.copy() as? NSImage { image.size = NSSize(width: 16, height: 16); item.image = image }
            submenu.addItem(item)
        }
        @objc private func copyCurrentColumn(_ sender: NSMenuItem) {
            if let captured = sender.representedObject as? ColumnCopyInvocation { captured.invoke(); return }
            guard let column = contextColumn else { return }
            if !contextIDs.isEmpty { copyColumnIDs?(contextIDs, column) }
            else if !contextEntries.isEmpty { copyColumn(contextEntries, column) }
        }
        private func table(at point: NSPoint, in view: NSView) -> NSTableView? {
            if let table = view as? NSTableView, contains(table),
               table.visibleRect.contains(table.convert(point, from: nil)) { return table }
            for child in view.subviews {
                if let table = table(at: point, in: child) { return table }
            }
            return nil
        }
        private func contains(_ table: NSTableView) -> Bool {
            guard admitsTableScope(table) else{return false}
            let area = convert(bounds, to: nil)
            return area.intersects(table.convert(table.visibleRect, to: nil))
        }
        func observe(_ event: NSEvent) -> NSEvent? {
            guard integrationActive,let window, event.window === window else { return event }
            let tableInput = event.type == .keyDown && (window.firstResponder as? NSTableView).map { contains($0) } == true
            let pointerInput: Bool
            if [.leftMouseDown, .rightMouseDown, .scrollWheel].contains(event.type), let content = window.contentView {
                let header = configuredTable?.headerView
                pointerInput = convert(bounds,to:nil).contains(event.locationInWindow) || table(at: event.locationInWindow, in: content) != nil || header.map { $0.bounds.contains($0.convert(event.locationInWindow, from: nil)) } == true
            } else { pointerInput = false }
            if tableInput || pointerInput {
                readingIntent += 1
                if positionCompletion != nil { cancelListPosition() }
            }
            if event.type == .scrollWheel { return event }
            if event.type == .rightMouseDown { trackingHeader = false; draggingHeader = false;workingDragPress=nil }
            if event.type == .leftMouseDown {
                rememberWorkingDragPress(event)
                draggingHeader = false
                if let table = configuredTable, let header = table.headerView {
                    let point = header.convert(event.locationInWindow, from: nil)
                    trackingHeader = header.bounds.contains(point)
                    if event.clickCount == 2, let index = dividerColumn(atHeaderPoint: point) {
                        trackingHeader = false
                        if fitColumn(atNativeIndex: index, useDefault: event.modifierFlags.contains(.shift)) { return nil }
                    }
                }
            }
            if event.type == .leftMouseDragged {
                if trackingHeader { draggingHeader = true }
                else if beginWorkingDrag(event) {return nil}
                return event
            }
            if event.type == .leftMouseUp {
                workingDragPress=nil
                if trackingHeader {
                    if draggingHeader { rememberNativeColumnLayout() }
                    trackingHeader = false; draggingHeader = false
                    DispatchQueue.main.async { [weak self] in self?.configureColumns() }
                }
                return event
            }
            if event.type != .keyDown {
                contextColumn = nil; contextEntries = []; contextIDs = []
                guard let content = window.contentView,
                      let table = table(at: event.locationInWindow, in: content) else { return event }
                let row = table.row(at: table.convert(event.locationInWindow, from: nil))
                if let itemIDs, itemIDs.indices.contains(row) {
                    if rows.count == itemIDs.count && rows[row].group != nil {return event.type == .leftMouseDown ? nil:event}
                    if event.type == .rightMouseDown {
                        contextColumn = columnDefinition(atNativeIndex: table.column(at: table.convert(event.locationInWindow, from: nil)))
                        let indexes = table.selectedRowIndexes.contains(row) ? table.selectedRowIndexes : IndexSet(integer: row)
                        contextIDs = indexes.compactMap { itemIDs.indices.contains($0) ? itemIDs[$0] : nil }
                    }
                    let preserve = event.type == .rightMouseDown || event.modifierFlags.contains(.shift)
                    if !preserve || focusedPath?.wrappedValue == nil { focusedPath?.wrappedValue = itemIDs[row] }
                    return event
                }
                if event.type == .rightMouseDown && rows.indices.contains(row), rows[row].entry != nil {
                    let column = table.column(at: table.convert(event.locationInWindow, from: nil))
                    contextColumn = columnDefinition(atNativeIndex: column)
                    let rows = table.selectedRowIndexes.contains(row) ? table.selectedRowIndexes : IndexSet(integer: max(0, row))
                    contextEntries = StatusListGroups.files(at: rows, in: self.rows)
                }
                guard rows.indices.contains(row) else { return event }
                guard let entry = rows[row].entry else { return event.type == .leftMouseDown ? nil : event }
                // Native contextual clicks do not replace the highlighted rows.
                // Keep their anchor; StatusListSelection resolves an unselected
                // clicked row for that menu request without moving this anchor.
                let preserve = event.type == .rightMouseDown || event.modifierFlags.contains(.shift)
                if !preserve || focusedPath?.wrappedValue == nil { focusedPath?.wrappedValue = entry.path }
                return event
            }
            guard let table = window.firstResponder as? NSTableView, contains(table) else { return event }
            let flags = event.modifierFlags.intersection([.command, .control, .option, .shift])
            if event.keyCode == 0, flags == .command || flags == .control {
                guard enabled else { return event }
                let ids = itemIDs ?? rows.map(\.id)
                let slots = ids.indices.filter { rows.count != ids.count || rows[$0].entry != nil }
                CommitFileInteraction.replaceSelection(in:table,with:IndexSet(slots))
                if focusedPath?.wrappedValue == nil, let first = slots.first { focusedPath?.wrappedValue = ids[first] }
                return nil
            }
            contextColumn = nil; contextEntries = []; contextIDs = []
            if let itemIDs {
                let selected = table.selectedRowIndexes.compactMap { index in itemIDs.indices.contains(index) && (rows.count != itemIDs.count || rows[index].entry != nil) ? itemIDs[index]:nil }
                if flags.isEmpty,rows.count == itemIDs.count,rows.contains(where:{$0.group != nil}),[125,126,115,119].contains(event.keyCode) {
                    let forward=event.keyCode == 125 || event.keyCode == 115,endpoint=event.keyCode == 115 || event.keyCode == 119
                    let anchor=endpoint ? nil:focusedPath?.wrappedValue.flatMap { focus in itemIDs.firstIndex { GitReferenceName.equal($0,focus) }} ?? (table.selectedRow >= 0 ? table.selectedRow:nil)
                    guard let target=StatusListGroups.nextFileRow(after:anchor,forward:forward,in:rows) else {return nil}
                    CommitFileInteraction.replaceSelection(in:table,with:IndexSet(integer:target));table.scrollRowToVisible(target);focusedPath?.wrappedValue=itemIDs[target];return nil
                }
                if event.keyCode == 49, flags.isEmpty, enabled, (leadingColumnCount > 0 || keyboardCheckWithoutColumn),
                   let mark = selected.first(where: { GitReferenceName.equal($0,focusedPath?.wrappedValue) }) ?? selected.first {
                    toggleCheckIDs?(selected, mark); return nil
                }
                let commandCopy = event.keyCode == 8 && flags.contains(.command) && !flags.contains(.control) && !flags.contains(.option)
                let controlInsert = event.keyCode == 114 && flags.contains(.control)
                if (commandCopy || controlInsert), !selected.isEmpty { copyIDs?(selected, flags.contains(.shift)); return nil }
                if [123,124,125,126,115,119].contains(event.keyCode), !flags.contains(.shift) {
                    DispatchQueue.main.async { [weak self, weak table] in
                        guard let self, let table, table.selectedRowIndexes.count == 1, itemIDs.indices.contains(table.selectedRow) else { return }
                        self.focusedPath?.wrappedValue = itemIDs[table.selectedRow]
                    }
                }
                return event
            }
            if event.keyCode == 49, flags.isEmpty, enabled, (leadingColumnCount > 0 || keyboardCheckWithoutColumn) {
                let selected = StatusListGroups.files(at: table.selectedRowIndexes, in: rows)
                let mark = selected.first { GitReferenceName.equal($0.path,focusedPath?.wrappedValue) } ?? selected.first
                if let mark { toggleCheck(selected, mark); return nil }
            }
            // Headers are presentation rows. Skip them for ordinary navigation,
            // retaining AppKit's range selection and modifier behavior.
            if flags.isEmpty, rows.contains(where: { $0.group != nil }), [125, 126, 115, 119].contains(event.keyCode) {
                let forward = event.keyCode == 125 || event.keyCode == 115
                let endpoint = event.keyCode == 115 || event.keyCode == 119
                let current = endpoint || table.selectedRow < 0 ? nil : Optional(table.selectedRow)
                guard let target = StatusListGroups.nextFileRow(after: current, forward: forward, in: rows), let entry = rows[target].entry else { return nil }
                CommitFileInteraction.replaceSelection(in:table,with:IndexSet(integer:target))
                table.scrollRowToVisible(target); focusedPath?.wrappedValue = entry.path
                return nil
            }
            let commandCopy = event.keyCode == 8 && flags.contains(.command) && !flags.contains(.control) && !flags.contains(.option)
            let controlInsert = event.keyCode == 114 && flags.contains(.control)
            if commandCopy || controlInsert {
                let selected = StatusListGroups.files(at: table.selectedRowIndexes, in: rows)
                guard !selected.isEmpty else { return event }
                copy(selected, flags.contains(.shift)); return nil
            }
            if keyboardDeleteEnabled && (event.keyCode == 51 || event.keyCode == 117) {
                guard enabled else { return event }
                let selected = StatusListGroups.files(at: table.selectedRowIndexes, in: rows)
                let mark = rows.compactMap(\.entry).first { GitReferenceName.equal($0.path,focusedPath?.wrappedValue) } ?? (selected.count == 1 ? selected.first : nil)
                guard !selected.isEmpty, let mark, mark.canDeleteWithKeyboard else { return event }
                delete(selected, mark, flags.contains(.shift))
                return nil
            }
            // AppKit applies arrow/Home/End selection after the local monitor.
            // A non-range keyboard move starts a new selection mark.
            if [123, 124, 125, 126, 115, 119].contains(event.keyCode), !flags.contains(.shift) {
                DispatchQueue.main.async { [weak self, weak table] in
                    guard let self, let table, table.selectedRowIndexes.count == 1,
                          self.rows.indices.contains(table.selectedRow), let entry = self.rows[table.selectedRow].entry else { return }
                    self.focusedPath?.wrappedValue = entry.path
                }
            }
            return event
        }
    }
}
