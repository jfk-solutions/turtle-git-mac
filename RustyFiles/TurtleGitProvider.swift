// SPDX-License-Identifier: GPL-2.0-or-later
import AppKit
import ExtensionFoundation
import TurtleGitCore

#if !PROVIDER_TEST
@main struct TurtleGitProvider: AppExtension {
    var configuration: some AppExtensionConfiguration {
        ConnectionHandler(onConnection: { connection in
            let session = FileActionSession(connection)
            connection.exportedInterface = NSXPCInterface(with: FileActionsV1.self)
            connection.exportedObject = session
            connection.remoteObjectInterface = NSXPCInterface(with: FileChangesV1.self)
            connection.invalidationHandler = { [weak session] in session?.close() }
            connection.resume()
            return true
        })
    }
}

#endif

// One session per connection. Keep cache I/O on its own serial queue. Only the
// extension's main thread builds AppKit objects and owns the pending menu.
final class FileActionSession: NSObject, FileActionsV1, @unchecked Sendable {
    private weak var connection: NSXPCConnection?
    private let queue = DispatchQueue(label: "org.turtlegit.macos.rustyfiles.snapshots")
    private let reader = FinderIntegration.snapshotURL.map { FinderSnapshotLiveReader(url: $0) }
    private let queries = FinderObservedStatusQueries()
    private let cancellation = OperationCancellation()
    private var publication: FinderSync.Publication?
    @MainActor private var commands: [UUID: FinderRequest] = [:]
    @MainActor private var deadline = Date.distantPast

    init(_ connection: NSXPCConnection) {
        self.connection = connection
        super.init()
        for name in [FinderIntegration.notification, FinderStatusPolicyPreferences.notification, FinderStatusOperationLease.notification] {
            DistributedNotificationCenter.default().addObserver(self, selector: #selector(changed(_:)), name: .init(name), object: nil)
        }
    }

    deinit { close() }
    func close() {
        cancellation.cancel()
        queries.retire()
        DistributedNotificationCenter.default().removeObserver(self)
    }

    @objc private func changed(_ note: Notification) {
        queue.async { [weak self] in
            guard let self, !cancellation.isCancelled else { return }
            publication = nil
            (connection?.remoteObjectProxy as? FileChangesV1)?.invalidateBadges()
        }
    }

    func request(_ data: Data, reply: @escaping (Data) -> Void) {
        queue.async { [weak self] in
            guard let self, !cancellation.isCancelled, data.count <= 1_048_576,
                  let query = try? JSONDecoder().decode(FileActionQuery.self, from: data), query.valid else {
                reply(Data()); return
            }
            func finish(_ response: FileActionResult) {
                reply((try? JSONEncoder().encode(response)) ?? Data())
            }
            if query.operation == .perform {
                DispatchQueue.main.async { self.perform(query.token, reply: finish) }
                return
            }
            // Revalidate publisher leases even when the publisher died without
            // posting a change. Reuse the prepared lookup across visible batches.
            let current = reader?.cachedLiveIfCurrent()
            if current == nil || publication?.snapshot == nil || current?.liveRevision != publication?.snapshot?.liveRevision {
                let snapshot = try? reader?.read(cancellation: cancellation)
                publication = try? FinderSync.Publication(snapshot: snapshot, debt: [], cancellation: cancellation)
            }
            guard let state = publication, !cancellation.isCancelled else { reply(Data()); return }
            let snapshot = state.snapshot
            switch query.operation {
            case .catalog:
                DispatchQueue.main.async {
                    var result = FileActionResult(roots: snapshot?.roots ?? [])
                    for badge in FinderOverlayBadge.allCases {
                        result.icons[badge.rawValue] = Self.png(badge.image(set: state.settings.iconSet))
                    }
                    finish(result)
                }
            case .badges:
                let discovery = FinderContextDiscovery(snapshot: snapshot)
                let blocked = state.policy.map {
                    ($0.cacheMode == .shell || $0.cacheMode == .shellExtended) && $0.blockStatus && FinderStatusOperationLease.isBlocked()
                } ?? true
                let badges = query.paths.map { path -> String? in
                    guard discovery.permitsStatus(path), !blocked else { return nil }
                    self.queries.request(path)
                    return state.lookup.badge(for: path, caseSensitive: snapshot?.overlayCaseSensitive(for: path,
                        fallback: state.fileSystem.volume(path).caseSensitive) ?? true)?.rawValue
                }
                finish(.init(badges: badges))
            case .menu:
                DispatchQueue.main.async { finish(self.menu(query, snapshot: snapshot)) }
            case .perform: break
            }
        }
    }

    @MainActor private static func png(_ image: NSImage?) -> Data? {
        // An .icns can contain a 1024px representation even for a 16pt menu
        // item. Rasterize at 2x so all icons fit the host's 64 KiB limit.
        guard let image, let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 32, pixelsHigh: 32,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
            bytesPerRow: 0, bitsPerPixel: 0), let context = NSGraphicsContext(bitmapImageRep: bitmap) else { return nil }
        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }
        NSGraphicsContext.current = context
        context.imageInterpolation = .high
        image.draw(in: NSRect(x: 0, y: 0, width: 32, height: 32), from: .zero, operation: .copy, fraction: 1)
        return bitmap.representation(using: .png, properties: [:])
    }

    @MainActor private func menu(_ query: FileActionQuery, snapshot: FinderSnapshot?) -> FileActionResult {
        commands.removeAll()
        guard let directory = query.directory, !cancellation.isCancelled else { return .init() }
        let target = URL(fileURLWithPath: directory, isDirectory: true)
        let folders = Set(query.folders)
        let selection = query.paths.enumerated().map { URL(fileURLWithPath: $0.element, isDirectory: folders.contains($0.offset)) }
        let paths = selection.isEmpty ? [target] : selection
        let single = paths.count == 1 ? paths.first : nil
        let settings = FinderMenuSettings.read()
        let menu = FinderMenuBuilder.make(paths: paths, snapshot: snapshot, settings: settings,
            comparisonMark: try? WorkingComparisonMarkSnapshot.read(), target: nil, actionSelector: #selector(changed(_:)),
            creationDirectory: single, toolbar: true, sourceSelection: selection,
            registrationCandidate: single?.hasDirectoryPath == true ? single : nil,
            cloneDirectory: single?.hasDirectoryPath == true ? single : target,
            localizationBundle: .main, registeredRoots: try? FinderRegisteredRoots.read())
        deadline = Date().addingTimeInterval(120)
        return .init(menuIcon: settings.showIcons ? Self.png(MenuIcon.turtle.image()) : nil,
                     items: descriptors(menu))
    }

    @MainActor private func descriptors(_ menu: NSMenu) -> [FileActionResult.Item] {
        menu.items.compactMap { item in
            guard !item.isSeparatorItem, item.isEnabled, !item.isHidden else { return nil }
            if let submenu = item.submenu {
                let children = descriptors(submenu)
                return children.isEmpty ? nil : .init(title: item.title, icon: Self.png(item.image), children: children)
            }
            guard let command = item.representedObject as? FinderMenuCommand else { return nil }
            // Limit v1 to native dialog handoffs. Never accept a command name,
            // arbitrary URL, clipboard payload or replacement paths from the host.
            switch command.request.action {
            case .registerRepository, .commit, .log, .diff, .add, .status, .blame, .revisionGraph,
                 .repositoryBrowser, .referenceBrowser, .reflog, .push, .pull, .fetch, .settings:
                let token = UUID()
                commands[token] = command.request
                return .init(title: item.title, icon: Self.png(item.image), token: token)
            default: return nil
            }
        }
    }

    // In a sandboxed ExtensionKit process Bundle(url:) can fail for the
    // containing app. Only accept the enclosing .app at its registered path.
    static func containingApp(_ extensionURL: URL, registered: [URL]) -> URL? {
        let extensions = extensionURL.deletingLastPathComponent()
        let contents = extensions.deletingLastPathComponent()
        let app = contents.deletingLastPathComponent()
        guard extensionURL.pathExtension == "appex", extensions.lastPathComponent == "Extensions",
              contents.lastPathComponent == "Contents", app.pathExtension == "app",
              registered.contains(where: { $0.isFileURL && $0.path.utf8.elementsEqual(app.path.utf8) }) else { return nil }
        return app
    }

    @MainActor private func perform(_ token: UUID?, reply: @escaping (FileActionResult) -> Void) {
        guard let token, let request = commands[token], Date() < deadline, !cancellation.isCancelled,
              let app = Self.containingApp(Bundle.main.bundleURL,
                registered: NSWorkspace.shared.urlsForApplications(withBundleIdentifier: FinderCacheServiceIdentity.appIdentifier)),
              let store = FinderActionHandoff.current else { reply(.init()); return }
        commands.removeAll()
        queue.async {
            guard !self.cancellation.isCancelled, let delivery = try? store.publish(request) else { reply(.init()); return }
            DispatchQueue.main.async {
                guard !self.cancellation.isCancelled else { store.discard(delivery); reply(.init()); return }
                FinderApplicationHandoff.open(delivery, application: app, activates: request.action != .registerRepository) { _, error in
                    if error != nil { store.discard(delivery) }
                    reply(.init(accepted: error == nil))
                }
            }
        }
    }
}
