// SPDX-License-Identifier: GPL-2.0-or-later
import Darwin
import Foundation

public enum BrowserGitHost: String, CaseIterable, Identifiable, Sendable {
    case github = "github.com"
    case gitlab = "gitlab.com"
    case codeberg = "codeberg.org"
    case bitbucket = "bitbucket.org"

    public var id: String { rawValue }
    public var name: String {
        switch self {
        case .github: return "GitHub"
        case .gitlab: return "GitLab"
        case .codeberg: return "Codeberg"
        case .bitbucket: return "Bitbucket"
        }
    }

    var username: String { self == .bitbucket ? "x-token-auth" : "oauth2" }
}

public enum BrowserGitSignInFailure: LocalizedError, Equatable {
    case authentication, keychain

    public var errorDescription: String? {
        switch self {
        case .authentication: return "Browser sign-in did not return usable credentials. Try signing in again."
        case .keychain: return "Could not save the login in macOS Keychain. Unlock your login keychain and try again."
        }
    }
}

public enum BrowserGitSignIn {
    private static let preferenceKey = "git.browserSignIn.hosts"
    private static let preferencesLock = NSLock()
    private static let isolatedGit = [
        "GIT_DIR": "/dev/null",
        "GIT_CONFIG_GLOBAL": "/dev/null",
        "GIT_CONFIG_SYSTEM": "/dev/null",
        "GIT_CONFIG_NOSYSTEM": "1",
        "GIT_CONFIG_COUNT": "0",
        "GIT_CONFIG_PARAMETERS": ""
    ]

    public static func enabledHosts(in preferences: UserDefaults = .standard) -> Set<BrowserGitHost> {
        Set((preferences.stringArray(forKey: preferenceKey) ?? []).compactMap(BrowserGitHost.init(rawValue:)))
    }

    public static func setEnabled(_ enabled: Bool, for host: BrowserGitHost, in preferences: UserDefaults = .standard) {
        preferencesLock.lock()
        defer { preferencesLock.unlock() }
        var hosts = enabledHosts(in: preferences)
        if enabled { hosts.insert(host) } else { hosts.remove(host) }
        preferences.set(hosts.map(\.rawValue).sorted(), forKey: preferenceKey)
    }

    public static func installedHelper(git: URL) -> URL? {
        guard !GitRuntime.isAppStoreBuild else { return nil }
        let path = GitRuntime.environment(executable: git)["PATH"] ?? ProcessInfo.processInfo.environment["PATH"] ?? ""
        let directories = path.split(separator: ":").map(String.init) + ["/opt/homebrew/bin", "/usr/local/bin", "/opt/local/bin"]
        return directories.lazy.filter { $0.hasPrefix("/") }.map {
            URL(fileURLWithPath: $0, isDirectory: true).appendingPathComponent("git-credential-oauth")
        }.first { FileManager.default.isExecutableFile(atPath: $0.path) }
    }

    /// Keep helpers scoped to Git's actual credential URL, including rewritten
    /// remotes and nested Git commands. Explicit command-line Git overrides win.
    static func apply(to environment: inout [String: String], hosts: Set<BrowserGitHost>, helper: URL?) {
        guard !hosts.isEmpty else { return }
        let configuredCount = environment["GIT_CONFIG_COUNT"] ?? "0"
        guard var index = Int(configuredCount), (0...Int.max - 24).contains(index) else { return }
        for host in BrowserGitHost.allCases where hosts.contains(host) {
            let prefix = "credential.https://" + host.rawValue + "."
            var settings = [
                ("helper", ""), ("helper", "osxkeychain"),
                ("useHttpPath", "false"), ("username", host.username)
            ]
            if let helper {
                // Refuse repo-local OAuth endpoint overrides, including during
                // refresh. Git appends the credential protocol action.
                let isolation = isolatedGit.keys.sorted().map { key in key + "=" + shellQuote(isolatedGit[key]!) }
                settings.append(("helper", "!exec /usr/bin/env -u GIT_CONFIG " + (isolation + [shellQuote(helper.path)]).joined(separator: " ")))
            }
            for (key, value) in settings {
                environment["GIT_CONFIG_KEY_\(index)"] = prefix + key
                environment["GIT_CONFIG_VALUE_\(index)"] = value
                index += 1
            }
        }
        environment["GIT_CONFIG_COUNT"] = String(index)
    }

    static func shellQuote(_ value: String) -> String {
        "'" + value.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    public static func authenticate(_ host: BrowserGitHost, helper: URL, git: URL, cancellation: OperationCancellation) throws {
        _ = try authorize(host, helper: helper, git: git, cancellation: cancellation)
    }

    static func authorize(_ host: BrowserGitHost, helper: URL, git: URL, cancellation: OperationCancellation?) throws -> Data {
        let directory = FileManager.default.temporaryDirectory
        let request = "protocol=https\nhost=\(host.rawValue)\n"
        var environment = ProcessInfo.processInfo.environment
        environment.merge(GitRuntime.environment(executable: git)) { _, runtime in runtime }
        environment.removeValue(forKey: "GIT_CONFIG")
        environment.merge(isolatedGit) { _, isolated in isolated }
        let packet: Data
        do {
            let response = try run(helper, ["get"], input: Data((request + "\n").utf8),
                                   environment: environment, directory: directory, cancellation: cancellation, inheritProcessGroup: cancellation == nil)
            packet = try keychainPacket(response, context: request, username: host.username)
        } catch {
            try cancellation?.check()
            throw BrowserGitSignInFailure.authentication
        }
        do {
            _ = try run(git, ["credential-osxkeychain", "store"], input: packet,
                        environment: environment, directory: directory, cancellation: cancellation, inheritProcessGroup: cancellation == nil)
        } catch {
            try cancellation?.check()
            throw BrowserGitSignInFailure.keychain
        }
        // Git already has the caller's host and path. Only return the secret
        // fields so the credential response cannot change its destination.
        return Data(packet.dropFirst(request.utf8.count))
    }

    private static func keychainPacket(_ response: Data, context: String, username: String) throws -> Data {
        guard let output = String(data: response, encoding: .utf8) else { throw BrowserGitSignInFailure.authentication }
        let fields = ["username", "password", "password_expiry_utc", "oauth_refresh_token"]
        var values: [String: String] = [:]
        for line in output.split(separator: "\n") {
            let pair = line.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
            guard pair.count == 2, fields.contains(String(pair[0])) else { continue }
            let key = String(pair[0])
            guard values[key] == nil, !pair[1].isEmpty,
                  !pair[1].unicodeScalars.contains(where: CharacterSet.controlCharacters.contains) else {
                throw BrowserGitSignInFailure.authentication
            }
            values[key] = String(pair[1])
        }
        guard values["username"] == username, values["password"] != nil else { throw BrowserGitSignInFailure.authentication }
        return Data((context + fields.compactMap { key in values[key].map { key + "=" + $0 + "\n" } }.joined() + "\n").utf8)
    }

    static func run(_ executable: URL, _ arguments: [String], input: Data,
                    environment: [String: String], directory: URL, cancellation: OperationCancellation? = nil,
                    inheritProcessGroup: Bool = false, workingDirectory: URL? = nil) throws -> Data {
        // Credential protocol traffic uses anonymous descriptors. Diagnostics
        // from the helper are never copied into Git output or the app log.
        let source = try anonymousFile(in: directory)
        let output = try anonymousFile(in: directory)
        let discard = try FileHandle(forWritingTo: URL(fileURLWithPath: "/dev/null"))
        defer { try? source.close(); try? output.close(); try? discard.close() }
        try source.write(contentsOf: input)
        try source.seek(toOffset: 0)
        let status = try CancellableGitProcess.run(executable: executable, arguments: arguments, environment: environment,
            output: output.fileDescriptor, error: discard.fileDescriptor, input: source.fileDescriptor,
            cancellation: cancellation, terminateDescendantsOnExit: !inheritProcessGroup, workingDirectory: workingDirectory ?? directory,
            inheritProcessGroup: inheritProcessGroup)
        try cancellation?.check()
        guard status == 0 else { throw BrowserGitSignInFailure.authentication }
        try output.seek(toOffset: 0)
        let limit = 64 * 1024
        let response = try output.read(upToCount: limit) ?? Data()
        guard response.count < limit else { throw BrowserGitSignInFailure.authentication }
        return response
    }

    private static func anonymousFile(in directory: URL) throws -> FileHandle {
        var path = directory.appendingPathComponent("turtlegit-browser-auth.XXXXXX").path.utf8CString
        let descriptor = path.withUnsafeMutableBufferPointer { mkstemp($0.baseAddress!) }
        guard descriptor >= 0 else { throw NSError(domain: NSPOSIXErrorDomain, code: Int(errno)) }
        let removed = path.withUnsafeBufferPointer { unlink($0.baseAddress!) }
        guard removed == 0, fcntl(descriptor, F_SETFD, FD_CLOEXEC) != -1 else {
            let failure = errno
            close(descriptor)
            throw NSError(domain: NSPOSIXErrorDomain, code: Int(failure))
        }
        return FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
    }
}

/// Invoked by Git only when a configured public HTTPS host needs credentials.
/// The outer helper chain is replaced during this command so browser secrets
/// cannot reach an unrelated credential store. Non-browser requests are
/// delegated to Git with the original helper configuration.
public struct BrowserGitCredentialPrompt: Sendable {
    public static let command = "--internal-browser-git-credential"
    public static let quit = Data("quit=true\n\n".utf8)
    private static let directoryKey = "TURTLEGIT_BROWSER_CREDENTIAL_DIRECTORY"
    private static let countKey = "TURTLEGIT_BROWSER_CREDENTIAL_CONFIG_COUNT"
    private static let executableKey = "TURTLEGIT_BROWSER_CREDENTIAL_GIT"
    private static let helperKey = "TURTLEGIT_BROWSER_CREDENTIAL_OAUTH"
    private static let disabled = ["0", "false", "no", "off", "never"]

    public let host: BrowserGitHost
    private let explicitUser: Bool
    private let credentialURL: String
    private let packet: Data
    private let directory: URL
    private let git: URL
    private let oauth: URL
    private let environment: [String: String]
    private let workingDirectory: URL

    // Git's unmodified count must be captured before adding any app helpers.
    static func install(in environment: inout [String: String], enabled: Set<BrowserGitHost>,
                        git: URL, helper: URL, app: URL, directory: URL) {
        let count = environment["GIT_CONFIG_COUNT"] ?? "0"
        guard var index = Int(count), (0...Int.max - 32).contains(index) else { return }
        environment[directoryKey] = directory.path
        environment[countKey] = count
        environment[executableKey] = git.path
        environment[helperKey] = helper.path
        let command = "!exec " + BrowserGitSignIn.shellQuote(app.path) + " " + Self.command
        for host in BrowserGitHost.allCases where !enabled.contains(host) {
            for value in ["", command] {
                environment["GIT_CONFIG_KEY_\(index)"] = "credential.https://\(host.rawValue).helper"
                environment["GIT_CONFIG_VALUE_\(index)"] = value
                index += 1
            }
        }
        environment["GIT_CONFIG_COUNT"] = String(index)
    }

    public init?(packet: Data, environment: [String: String], workingDirectory: URL) {
        guard !GitRuntime.isAppStoreBuild, packet.count < 64 * 1024,
              let text = String(data: packet, encoding: .utf8), !text.contains("\0"), !text.contains("\r"),
              let protocolLine = Self.field("protocol", in: text), protocolLine == "https",
              let requestedHost = Self.field("host", in: text)?.lowercased(),
              let host = BrowserGitHost(rawValue: requestedHost.hasSuffix(":443") ? String(requestedHost.dropLast(4)) : requestedHost),
              let folder = environment[Self.directoryKey], folder.hasPrefix("/"),
              let configCount = environment[Self.countKey], let count = Int(configCount), count >= 0,
              let git = environment[Self.executableKey], git.hasPrefix("/"),
              let helper = environment[Self.helperKey], helper.hasPrefix("/") else { return nil }
        self.host = host
        self.packet = packet
        self.workingDirectory = workingDirectory
        explicitUser = Self.field("username", in: text) != nil
        var context = URLComponents()
        context.scheme = "https"
        context.host = host.rawValue
        if let path = Self.field("path", in: text) { context.path = "/" + path }
        credentialURL = context.string ?? "https://" + host.rawValue
        directory = URL(fileURLWithPath: folder, isDirectory: true)
        self.git = URL(fileURLWithPath: git)
        oauth = URL(fileURLWithPath: helper)
        var delegated = environment
        delegated["GIT_CONFIG_COUNT"] = configCount
        delegated.removeValue(forKey: Self.directoryKey)
        self.environment = delegated
    }

    private static func field(_ key: String, in text: String) -> String? {
        let prefix = key + "="
        let fields = text.split(separator: "\n", omittingEmptySubsequences: false)
            .prefix { !$0.isEmpty }.filter { $0.hasPrefix(prefix) }
        guard fields.count == 1, let value = fields.first else { return nil }
        return String(value.dropFirst(prefix.count))
    }

    private var receipt: URL { directory.appendingPathComponent("browser-sign-in-" + host.rawValue) }
    private var browserChosen: Bool { FileManager.default.fileExists(atPath: receipt.path) }

    public func configuredCredentials() -> Data? {
        var settings = environment
        settings["GIT_TERMINAL_PROMPT"] = "0"
        settings["GIT_ASKPASS"] = "/usr/bin/false"
        if browserChosen {
            BrowserGitSignIn.apply(to: &settings, hosts: [host], helper: nil)
        }
        return try? run(["credential", "fill"], environment: settings)
    }

    public var canOfferBrowser: Bool {
        guard !explicitUser || browserChosen else { return false }
        let result = try? run(["config", "--get-urlmatch", "credential.interactive", credentialURL])
        let policy = result.map { String(decoding: $0, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
        return policy.map { !Self.disabled.contains($0) } ?? true
    }

    public func manualCredentials() -> Data? {
        try? run(["credential", "fill"], environment: environment)
    }

    public func browserCredentials() throws -> Data {
        let credentials = try BrowserGitSignIn.authorize(host, helper: oauth, git: git, cancellation: nil)
        // Publish the route before sending credentials to Git. The same receipt
        // suppresses writes to the original helpers and enables app-wide reuse.
        try Data().write(to: receipt, options: .atomic)
        return credentials
    }

    public func finish(_ action: String) {
        guard action == "store" || action == "erase" else { return }
        if browserChosen { return }
        _ = try? run(["credential", action == "store" ? "approve" : "reject"], environment: environment)
    }

    private func run(_ arguments: [String], environment: [String: String]? = nil) throws -> Data {
        try BrowserGitSignIn.run(git, arguments, input: packet, environment: environment ?? self.environment,
                                 directory: directory, inheritProcessGroup: true, workingDirectory: workingDirectory)
    }

    static func rememberCompletedSignIns(in directory: URL) {
        for host in BrowserGitHost.allCases {
            let receipt = directory.appendingPathComponent("browser-sign-in-" + host.rawValue)
            if FileManager.default.fileExists(atPath: receipt.path) { BrowserGitSignIn.setEnabled(true, for: host) }
        }
    }
}
