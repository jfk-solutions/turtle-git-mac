import AppKit
import TurtleGitCore

final class Listener: NSObject, NSXPCListenerDelegate {
    func listener(_ listener: NSXPCListener, shouldAcceptNewConnection connection: NSXPCConnection) -> Bool {
        connection.exportedInterface = NSXPCInterface(with: FileActionsV1.self)
        connection.exportedObject = FileActionSession(connection)
        connection.resume()
        return true
    }
}

@main enum SessionTest {
    @MainActor static func main() async throws {
        NSApplication.shared.setActivationPolicy(.prohibited)
        let delegate = Listener(), listener = NSXPCListener.anonymous()
        listener.delegate = delegate
        listener.resume()
        let connection = NSXPCConnection(listenerEndpoint: listener.endpoint)
        connection.remoteObjectInterface = NSXPCInterface(with: FileActionsV1.self)
        connection.resume()
        defer { connection.invalidate(); listener.invalidate(); withExtendedLifetime(delegate) {} }
        let proxy = connection.remoteObjectProxyWithErrorHandler { fatalError(String(describing: $0)) } as! FileActionsV1
        func send(_ query: FileActionQuery) async throws -> FileActionResult {
            let bytes = try JSONEncoder().encode(query)
            let data: Data = await withCheckedContinuation { continuation in
                proxy.request(bytes) { continuation.resume(returning: $0) }
            }
            return try JSONDecoder().decode(FileActionResult.self, from: data)
        }
        let folder = CommandLine.arguments[1]
        let app = URL(fileURLWithPath: folder, isDirectory: true).appendingPathComponent("QA.app")
        let plugin = app.appendingPathComponent("Contents/Extensions/Provider.appex")
        let other = app.deletingLastPathComponent().appendingPathComponent("Other.app")
        precondition(FileActionSession.containingApp(plugin, registered: [other, app])?.path == app.path)
        precondition(FileActionSession.containingApp(plugin, registered: [other]) == nil)
        precondition(FileActionSession.containingApp(app.appendingPathComponent("Contents/PlugIns/Provider.appex"), registered: [app]) == nil)
        func checkImage(_ data: Data) {
            precondition(data.count <= 65536)
            let bitmap = NSBitmapImageRep(data: data)
            precondition(bitmap?.pixelsWide == 32 && bitmap?.pixelsHigh == 32)
        }
        let catalog = try await send(.init(operation: .catalog))
        precondition(catalog.roots.isEmpty && !catalog.icons.isEmpty)
        catalog.icons.values.forEach(checkImage)
        let badges = try await send(.init(operation: .badges, paths: [folder, folder + "/x"]))
        precondition(badges.badges == [nil, nil])
        let background = try await send(.init(operation: .menu, directory: folder))
        let add = background.items.first { $0.title == RepositoryAction.registerRepository.title }
        precondition(add?.token != nil)
        checkImage(background.menuIcon!)
        checkImage(add!.icon!)
        let selection = try await send(.init(operation: .menu, paths: [folder], directory: "/", folders: [0]))
        precondition(selection.items.contains { $0.title == add?.title && $0.token != add?.token })
        let expired = try await send(.init(operation: .perform, token: add?.token))
        precondition(!expired.accepted)
        let multiple = try await send(.init(operation: .menu, paths: [folder, folder + "/x"], directory: "/", folders: [0]))
        precondition(!multiple.items.contains { $0.title == add?.title })
        print("RustyFiles anonymous XPC checks passed")
    }
}
