import Foundation

public enum GitStatusReadPolicy: Sendable, Equatable {
    /// Observe current state without Git's optional on-disk index-stat update.
    case automatic
    /// Permit the existing explicit index-stat refresh behavior.
    case refreshIndex
}

/// A display-only record of the exact executable and argv about to run. Git
/// still receives an argument array; this quoted text is never executed.
public struct GitCommandInvocation: Sendable, Equatable {
    public let executable: URL
    public let directory: URL
    public let arguments: [String]
    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.executable.path.utf8.elementsEqual(rhs.executable.path.utf8) &&
        lhs.directory.path.utf8.elementsEqual(rhs.directory.path.utf8) &&
        lhs.arguments.count == rhs.arguments.count &&
        zip(lhs.arguments, rhs.arguments).allSatisfy { pair in pair.0.utf8.elementsEqual(pair.1.utf8) }
    }
    public var preamble: Data {
        func quote(_ value: String) -> String {
            let safe = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789/_-.@:=+%,"
            if !value.isEmpty, value.utf8.allSatisfy({ safe.utf8.contains($0) }) { return value }
            return "'" + value.replacingOccurrences(of: "'", with: "'\\''") + "'"
        }
        return Data(([executable.path] + arguments).map(quote).joined(separator: " ").appending("\n").utf8)
    }
}

/// Serializes repository operations off the main actor. Arguments never pass through a shell.
public actor GitRepository {
    public nonisolated let root: URL
    public nonisolated let executable: URL
    public nonisolated let askpass: URL?
    // Synchronous actor-isolated replay scopes cannot interleave repository work.
    // Nested helpers inherit the owned token; explicit caller tokens still win.
    var replayCancellation: OperationCancellation?
    var replayOutput: (@Sendable (GitOutputChunk) -> Void)?
    var replayProgressObservation: RebaseProgressObservation?
    public nonisolated let diffDetection: GitDiffDetection
    public nonisolated let libgit2Configuration: GitLibGit2Configuration?
    public nonisolated let sshConfigurationAccess:SSHConfigurationAccessStore?
    public init(root: URL, executable: URL = URL(fileURLWithPath: "/usr/bin/git"), askpass: URL? = GitAskpassRuntime.bundled(), diffDetection: GitDiffDetection = .load(), libgit2Configuration: GitLibGit2Configuration? = nil, sshConfigurationAccess:SSHConfigurationAccessStore? = GitRuntime.sshConfigurationAccess) {
        self.root = root.standardizedFileURL; self.executable = executable; self.askpass = askpass; self.diffDetection = diffDetection
        self.libgit2Configuration = libgit2Configuration
        self.sshConfigurationAccess=sshConfigurationAccess
    }
    func commandInvocation(_ arguments: [String], literalPathspecs: Bool = true, executorOverride: URL? = nil) -> GitCommandInvocation {
        GitCommandInvocation(executable: executorOverride ?? executable, directory: root,
            arguments: (literalPathspecs ? ["--literal-pathspecs"] : ["--no-literal-pathspecs"]) + ["-C", root.path] + arguments)
    }
    /// With retainStandardOutput false, stdout is delivered only through onOutput;
    /// stderr and exit/cancellation diagnostics remain in the returned result.
    /// `argumentBytes` replaces only explicitly indexed arguments at spawn time.
    /// It carries Git path bytes that have no UTF-8 spelling; the corresponding
    /// String is a diagnostic caption, never a replacement filesystem pathname.
    public func run(_ arguments: [String], argumentBytes: [Int: Data] = [:], environmentOverrides: [String: String] = [:], literalPathspecs: Bool = true, successfulExitCodes: ClosedRange<Int32> = 0...0, cancellation: OperationCancellation? = nil, input: Data? = nil, retainStandardOutput: Bool = true, consumeOutput: ((GitOutputChunk) throws -> Void)? = nil, onOutput: (@Sendable (GitOutputChunk) -> Void)? = nil, executorOverride: URL? = nil) throws -> GitResult {
        try execute(arguments, argumentBytes:argumentBytes, environmentOverrides:environmentOverrides, literalPathspecs:literalPathspecs, successfulExitCodes:successfulExitCodes, cancellation:cancellation, input:input, retainStandardOutput:retainStandardOutput, consumeOutput:consumeOutput, onOutput:onOutput, executorOverride:executorOverride)
    }
    /// Inspect the selected executable without repository/configuration authority.
    /// This owned metadata operation uses a fresh directory and neutralizes Git
    /// configuration and repository environment after merging caller overrides.
    public func executableVersion(environmentOverrides:[String:String] = [:], cancellation:OperationCancellation? = nil) throws -> GitResult {
        try execute(["--version"],environmentOverrides:environmentOverrides,cancellation:cancellation,executableMetadata:true)
    }
    private func execute(_ arguments: [String], argumentBytes: [Int: Data] = [:], environmentOverrides: [String: String] = [:], literalPathspecs: Bool = true, successfulExitCodes: ClosedRange<Int32> = 0...0, cancellation: OperationCancellation? = nil, input: Data? = nil, retainStandardOutput: Bool = true, consumeOutput: ((GitOutputChunk) throws -> Void)? = nil, onOutput: (@Sendable (GitOutputChunk) -> Void)? = nil, executorOverride: URL? = nil, executableMetadata:Bool = false) throws -> GitResult {
        guard argumentBytes.keys.allSatisfy(arguments.indices.contains), argumentBytes.values.allSatisfy({ !$0.contains(0) }) else {
            throw NSError(domain: NSPOSIXErrorDomain, code: Int(EINVAL))
        }
        let cancellation = cancellation ?? replayCancellation
        let onOutput = onOutput ?? replayCommandOutput(arguments)
        let replayObservation=["rebase","commit","reset","cherry-pick"].contains(GitCommandIdentity(arguments).command ?? "") ? replayProgressObservation:nil
        try cancellation?.check()
        var sshConfigurationPermissions:[SSHConfigurationAccess]=[]
        defer {withExtendedLifetime(sshConfigurationPermissions) {}}
        // Both CLI and optional libgit2 executors use this boundary. Saved
        // config/include directory scopes must precede either engine's reads.
        // Only the dedicated metadata API isolates configuration/repository
        // inputs; generic run, including plain --version, retains preparation.
        if !executableMetadata {try GitRuntime.prepareForGitReads(cancellation:cancellation)}
        // The parent retains the global Shell-status fence through process
        // cancellation and drain. It is deliberately close-on-exec and does not
        // turn a GUI window or an idle app into a permanent cache blocker.
        let finderOperation=FinderStatusOperationLease.isCommandActivity(arguments) ? (try? FinderStatusOperationLease.begin(root:root,cancellation:cancellation)):nil
        defer { finderOperation?.end() }
        let temporary = try TurtleGitTemporaryStorage.root.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: temporary, withIntermediateDirectories: true, attributes: [.posixPermissions:0o700])
        defer { try? FileManager.default.removeItem(at: temporary) }
        let out = temporary.appendingPathComponent("stdout"), err = temporary.appendingPathComponent("stderr")
        FileManager.default.createFile(atPath: out.path, contents: nil)
        FileManager.default.createFile(atPath: err.path, contents: nil)
        let output = try FileHandle(forWritingTo: out), error = try FileHandle(forWritingTo: err)
        defer { try? output.close(); try? error.close() }
        let commandArguments = executableMetadata ? ["--literal-pathspecs","-C",temporary.path,"--version"] : commandInvocation(arguments, literalPathspecs: literalPathspecs, executorOverride: executorOverride).arguments
        let prefixCount = commandArguments.count - arguments.count
        let commandArgumentBytes = Dictionary(uniqueKeysWithValues: argumentBytes.map { ($0.key + prefixCount, $0.value) })
        let promptCancellation = try executorOverride.map { _ in try GitRemotePromptCancellation(directory: temporary) }
        let certificateAcceptances = try (executorOverride != nil && GitAskpassRuntime.mayAuthenticate(arguments) ? GitRemoteCertificateAcceptanceExchange(directory: temporary) : nil)
        defer { certificateAcceptances?.consume(cancelled: cancellation?.isCancelled == true || promptCancellation.map { FileManager.default.fileExists(atPath: $0.cancelURL.path) } == true) }
        var inputReader:FileHandle?
        if let input {
            let file=temporary.appendingPathComponent("stdin")
            guard FileManager.default.createFile(atPath:file.path,contents:input,attributes:[.posixPermissions:0o600]) else { throw NSError(domain:NSPOSIXErrorDomain,code:Int(EIO)) }
            inputReader=try FileHandle(forReadingFrom:file)
        }
        defer { try? inputReader?.close() }
        var environment = ProcessInfo.processInfo.environment
        environment["GIT_TERMINAL_PROMPT"] = "0"
        environment["GIT_PAGER"] = "cat"
        environment["LC_ALL"] = "C"
        environment.merge(GitRuntime.environment(executable: executable)) { _, runtime in runtime }
        if !executableMetadata {environment.merge(SSHClientPreferences.load().environment(existing: environment)) { _, selected in selected }}
        environment.merge(environmentOverrides) { _, override in override }
        let browserTransport = !executableMetadata && executorOverride == nil && !GitRuntime.isAppStoreBuild &&
            GitAskpassRuntime.mayAuthenticate(arguments)
        let enabledBrowserHosts = browserTransport ? BrowserGitSignIn.enabledHosts() : []
        let oauth = browserTransport ? BrowserGitSignIn.installedHelper(git: executable) : nil
        if executableMetadata {
            // Git initializes config even for --version. Do not let inherited
            // or caller-provided repository/config paths turn About into a
            // repository operation. PATH and bundled binary runtime stay intact.
            let contextKeys:Set<String>=["GIT_DIR","GIT_WORK_TREE","GIT_COMMON_DIR","GIT_INDEX_FILE","GIT_OBJECT_DIRECTORY","GIT_ALTERNATE_OBJECT_DIRECTORIES","GIT_SHALLOW_FILE","GIT_GRAFT_FILE","GIT_NAMESPACE","GIT_PREFIX","GIT_CONFIG"]
            for key in Array(environment.keys) where contextKeys.contains(key) || key.hasPrefix("GIT_CONFIG_") {environment.removeValue(forKey:key)}
            environment.merge(["GIT_CONFIG_GLOBAL":"/dev/null","GIT_CONFIG_SYSTEM":"/dev/null","GIT_CONFIG_NOSYSTEM":"1","GIT_CONFIG_COUNT":"0","GIT_CONFIG_PARAMETERS":""]) {_, own in own}
        }
        if !executableMetadata,let sshConfigurationAccess,
           try sshConfigurationNeeded(arguments,argumentBytes:argumentBytes,environment:environment,cancellation:cancellation) {
            sshConfigurationPermissions=try sshConfigurationAccess.acquireAll(cancellation:cancellation)
        }
        environment.removeValue(forKey: "TURTLEGIT_LIBGIT2_CERTIFICATE_ACCEPTANCES")
        let sshPrompt = executableMetadata ? [:] : GitAskpassRuntime.sshEnvironment(arguments: arguments, environment: environment, helper: askpass)
        environment.merge(sshPrompt) { _, selected in selected }
        if !sshPrompt.isEmpty { environment["TURTLEGIT_ASKPASS_APPEARANCE"] = UserDefaults.standard.string(forKey: "appearance") ?? "system" }
        var installedNativeAskpass = false
        if !executableMetadata, GitAskpassRuntime.shouldInstall(arguments: arguments, environment: environment, helper: askpass), let askpass {
            // Preserve explicit core.askPass, including an explicitly empty value.
            let configured = try run(["config", "--get", "core.askPass"], environmentOverrides: environmentOverrides, successfulExitCodes: 0...1, cancellation: cancellation)
            if configured.exitCode == 1 {
                installedNativeAskpass = true
                environment["GIT_ASKPASS"] = GitAskpassRuntime.command(askpass)
                environment["TURTLEGIT_ASKPASS_APPEARANCE"] = UserDefaults.standard.string(forKey: "appearance") ?? "system"
            }
        }
        var installedBrowserPrompt = false
        if browserTransport, let oauth, installedNativeAskpass,
           !["credential", "svn"].contains(GitCommandIdentity(arguments).command ?? ""),
           let app = Bundle.main.executableURL, Bundle.main.bundleIdentifier == "org.turtlegit.macos",
           enabledBrowserHosts.count < BrowserGitHost.allCases.count {
            BrowserGitCredentialPrompt.install(in: &environment, enabled: enabledBrowserHosts,
                                               git: executable, helper: oauth, app: app, directory: temporary)
            installedBrowserPrompt = true
        }
        BrowserGitSignIn.apply(to: &environment, hosts: enabledBrowserHosts, helper: oauth)
        defer {
            if installedBrowserPrompt, cancellation?.isCancelled != true {
                BrowserGitCredentialPrompt.rememberCompletedSignIns(in: temporary)
            }
        }
        if GitCommandIdentity(arguments).command=="svn", let askpass,
           environment["GIT_ASKPASS"] == GitAskpassRuntime.command(askpass), environment["TURTLEGIT_DISABLE_ASKPASS"] != "1" {
            let certificates = temporary.appendingPathComponent("svn-certificates", isDirectory: true)
            try FileManager.default.createDirectory(at: certificates, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
            environment["TURTLEGIT_SVN_NATIVE_PROMPTS"] = "1"
            environment["TURTLEGIT_SVN_CERT_DIRECTORY"] = certificates.path
        } else {
            environment.removeValue(forKey: "TURTLEGIT_SVN_NATIVE_PROMPTS"); environment.removeValue(forKey: "TURTLEGIT_SVN_CERT_DIRECTORY")
        }
        if let promptCancellation {
            environment.merge(promptCancellation.environment) { _, own in own }
            environment.merge(certificateAcceptances?.environment ?? [:]) { _, own in own }
            environment["TURTLEGIT_LIBGIT2_GIT_EXECUTABLE"] = executable.path
            // libgit2 owns a native credential/certificate callback, independent
            // of the CLI's core.askPass or credential helper selection.
            if let askpass, FileManager.default.isExecutableFile(atPath: askpass.path), environment["TURTLEGIT_DISABLE_ASKPASS"] != "1" {
                environment["TURTLEGIT_LIBGIT2_ASKPASS"] = askpass.path
                if environment["TURTLEGIT_ASKPASS_APPEARANCE"] == nil { environment["TURTLEGIT_ASKPASS_APPEARANCE"] = UserDefaults.standard.string(forKey:"appearance") ?? "system" }
            } else { environment.removeValue(forKey: "TURTLEGIT_LIBGIT2_ASKPASS") }
        }
        // Disk-backed streams avoid pipe deadlock with large diffs and command output.
        let status: Int32
        var diagnosticExitCode:Int32?
        let diagnosticSpan=GitCommandDiagnostics.begin(executable:executorOverride ?? executable,arguments:commandArguments,opaqueArgumentIndices:Set(commandArgumentBytes.keys))
        // The runner returns only after its child is reaped; emit the terminal
        // event here, never when cancellation is merely requested.
        defer {GitCommandDiagnostics.finish(diagnosticSpan,exitCode:diagnosticExitCode,cancelled:cancellation?.isCancelled==true)}
        var outputWasDelivered=false
        if cancellation != nil || onOutput != nil || consumeOutput != nil || replayObservation != nil {
            let outputReader = try FileHandle(forReadingFrom: out), errorReader = try FileHandle(forReadingFrom: err)
            defer { try? outputReader.close(); try? errorReader.close() }
            // Synchronous consumers run on this repository actor, so bounded
            // history metadata reads cannot interleave unrelated mutations.
            var consumerError:Error?
            let processCancellation = consumeOutput == nil ? (cancellation ?? OperationCancellation()) : OperationCancellation()
            func read(_ reader: FileHandle, stream: GitOutputChunk.Stream, drain: Bool = false) {
                guard consumerError==nil,onOutput != nil || consumeOutput != nil || replayObservation != nil else { return }
                replayObservation?.sample()
                repeat {
                    let bytes = (try? reader.read(upToCount:64 * 1024)) ?? Data()
                    if bytes.isEmpty {
                        // A walk may remain live after producing a short prefix.
                        // Let the synchronous consumer flush it during idle polls.
                        if !drain,case .stdout=stream {
                            do { try consumeOutput?(GitOutputChunk(stream:stream,data:Data())) }
                            catch { consumerError=error;processCancellation.cancel() }
                        }
                        return
                    }
                    let chunk=GitOutputChunk(stream:stream,data:bytes)
                    do { try consumeOutput?(chunk) }
                    catch { consumerError=error;processCancellation.cancel();return }
                    if let onOutput {onOutput(chunk);outputWasDelivered=true}
                    if !drain { return }
                } while true
            }
            status = try CancellableGitProcess.run(executable: executorOverride ?? executable, arguments: commandArguments, argumentBytes: commandArgumentBytes, environment: environment, output: output.fileDescriptor, error: error.fileDescriptor, input:inputReader?.fileDescriptor, cancellation: processCancellation, pollOutput: {
                if cancellation?.isCancelled==true { processCancellation.cancel() }
                read(outputReader, stream:.stdout);read(errorReader, stream:.stderr)
            }, cancellationReady: promptCancellation.map { gate in { gate.cancellationReady() } })
            diagnosticExitCode=status
            read(outputReader, stream: .stdout, drain: true); read(errorReader, stream: .stderr, drain: true)
            if let consumerError { throw consumerError }
        } else {
            status = try CancellableGitProcess.run(executable: executorOverride ?? executable, arguments: commandArguments, argumentBytes: commandArgumentBytes, environment: environment, output: output.fileDescriptor, error: error.fileDescriptor,input:inputReader?.fileDescriptor)
        }
        diagnosticExitCode=status
        let result = GitResult(exitCode: status, stdout: retainStandardOutput ? try Data(contentsOf: out) : Data(), stderr: try Data(contentsOf: err))
        if cancellation?.isCancelled == true { throw GitCommandCancellationFailure(result: result,outputWasDelivered:outputWasDelivered) }
        guard successfulExitCodes.contains(status) else {
            throw GitFailure(arguments:arguments,code:status,message:result.text,outputWasDelivered:outputWasDelivered,standardError:result.stderr)
        }
        return result
    }
    public func discoverRoot(cancellation:OperationCancellation? = nil) throws -> URL {
        let result: GitResult
        do { result = try run(["rev-parse", "--show-toplevel"],cancellation:cancellation) }
        catch let original as GitFailure {
            try cancellation?.check()
            guard (try? isBare(cancellation:cancellation)) == true else { try cancellation?.check();throw original }
            result = try run(["rev-parse", "--absolute-git-dir"],cancellation:cancellation)
        }
        // Only remove Git's final LF: spaces and embedded newlines can be part of a path.
        var bytes = result.stdout
        if bytes.last == 10 { bytes.removeLast() }
        // FinderRequest and GitRepository normalize file URLs. Git can report
        // /private/tmp while Foundation spells that same root /tmp on macOS.
        return URL(fileURLWithPath: String(decoding: bytes, as: UTF8.self), isDirectory: true).standardizedFileURL
    }
    public func isBare(cancellation: OperationCancellation? = nil) throws -> Bool { try run(["rev-parse", "--is-bare-repository"], cancellation: cancellation).text.trimmingCharacters(in: .newlines) == "true" }
    public func status(refreshIndex: Bool = true, cancellation: OperationCancellation? = nil) throws -> [StatusEntry] {
        try status(readPolicy:refreshIndex ? .refreshIndex:.automatic,cancellation:cancellation)
    }
    /// Automatic observers must not publish Git's optional index-stat refresh:
    /// that write is itself a repository event and can retrigger every observer.
    /// Disabling optional locks still computes status from current file contents.
    private func workingStatusPorcelain(readPolicy:GitStatusReadPolicy,includeIgnored:Bool,includeUntracked:Bool,paths:[String]?,cancellation:OperationCancellation?)throws->Data {
        try run(["status","--porcelain=v1","-z",includeUntracked ? "--untracked-files=all":"--untracked-files=no"] + (includeIgnored ? ["--ignored"]:[]) + [diffDetection.statusArgument] + (paths.map{["--"]+$0} ?? []),environmentOverrides:readPolicy == .automatic ? ["GIT_OPTIONAL_LOCKS":"0"]:[:],cancellation:cancellation).stdout
    }
    func workingStatusIncludingStaged(_ entries:[StatusEntry],names:[String],readPolicy:GitStatusReadPolicy,cancellation:OperationCancellation?)throws->[StatusEntry] {
        var seen=GitPathSet(entries.map(\.path)),missing:[String]=[]
        for name in names {try cancellation?.check();if seen.insert(name).inserted {missing.append(name)}}
        let arguments=["status","--porcelain=v1","-z","--untracked-files=no",diffDetection.statusArgument,"--"]
        let invocation=commandInvocation(arguments)
        let batches=try SubmoduleUpdateBatchPlan.paths(missing,fixedArguments:[invocation.executable.path]+invocation.arguments,byteLimit:SubmoduleUpdateBatchPlan.platformByteLimit)
        var result=entries,published=GitPathSet(entries.map(\.path))
        for batch in batches {
            try cancellation?.check()
            let fresh=StatusEntry.parse(try workingStatusPorcelain(readPolicy:readPolicy,includeIgnored:false,includeUntracked:false,paths:batch,cancellation:cancellation))
            for entry in fresh where entry.staged && published.insert(entry.path).inserted {result.append(entry)}
        }
        return result
    }
    public func status(readPolicy:GitStatusReadPolicy,includeIgnored:Bool=true,sourceReporting:Bool=true,paths:[String]?=nil,includedStaged:Bool=false,cancellation:OperationCancellation? = nil) throws -> [StatusEntry] {
        try cancellation?.check()
        let scope=try workingStatusScope(paths)
        if scope?.isEmpty == true {return []}
        var packets=Data()
        if let scope {
            for path in scope {
                try cancellation?.check()
                packets.append(try workingStatusPorcelain(readPolicy:readPolicy,includeIgnored:includeIgnored,includeUntracked:true,paths:[path],cancellation:cancellation))
            }
        } else {packets=try workingStatusPorcelain(readPolicy:readPolicy,includeIgnored:includeIgnored,includeUntracked:true,paths:nil,cancellation:cancellation)}
        var entries=StatusEntry.parse(packets)
        if let scope,includedStaged,!scope.contains(".") {
            // Included-staged owns a global INDEX inventory, not a global
            // untracked/generated-tree traversal. Query actual XY only for
            // missing cached names, retaining the original scoped rows first.
            let roster=try run(["-c","diff.autoRefreshIndex=false","diff","--cached","--no-ext-diff","--no-color","--no-renames","--name-only","-z","--"],environmentOverrides:readPolicy == .automatic ? ["GIT_OPTIONAL_LOCKS":"0"]:[:],cancellation:cancellation).stdout
            guard roster.isEmpty || roster.last==0 else{throw SourceWorkingStatusFailure.malformedOutput}
            let names=roster.split(separator:0).compactMap{String(bytes:$0,encoding:.utf8)}
            entries=try workingStatusIncludingStaged(entries,names:names,readPolicy:readPolicy,cancellation:cancellation)
        }
        return sourceReporting ? try sourceWorkingStatus(entries,readPolicy:readPolicy,paths:scope,includedStaged:includedStaged,cancellation:cancellation):entries
    }
    public func trackedPaths(cancellation:OperationCancellation? = nil) throws -> [String] {
        try run(["ls-files", "-z"],cancellation:cancellation).stdout.split(separator: 0).map { String(decoding: $0, as: UTF8.self) }
    }
    public func branch(cancellation: OperationCancellation? = nil) throws -> String { try run(["branch", "--show-current"], cancellation: cancellation).text.trimmingCharacters(in: .newlines) }
    public func log() throws -> [LogEntry] {
        try history()
    }

    public func diff(path: String? = nil, staged: Bool = false,backend:GitLibGit2Configuration? = nil) throws -> String {
        try diff(paths: path.map { [$0] } ?? [], staged: staged,backend:backend)
    }
    public func diff(paths: [String], staged: Bool = false,backend:GitLibGit2Configuration? = nil) throws -> String {
        var args = ["-c","core.precomposeunicode=false","diff", "--no-ext-diff", "--no-color"]
        if staged { args.append("--cached") }
        args.append("--")
        args += paths
        return String(decoding:try unifiedDiffData(arguments:args,backend:backend),as:UTF8.self)
    }
    public func stage(_ paths: [String], cancellation: OperationCancellation? = nil) throws {
        try cancellation?.check(); guard !paths.isEmpty else { return }
        _ = try run(["add","--pathspec-from-file=-","--pathspec-file-nul"],cancellation:cancellation,input:literalPathPacket(paths))
    }
    func literalPathPacket(_ paths:[String]) throws -> Data {
        guard paths.allSatisfy({ !$0.isEmpty && !$0.utf8.contains(0) }) else { throw RevisionComparisonFailure.selection }
        return Data(paths.flatMap { Array($0.utf8) + [0] })
    }
    public func unstage(_ paths: [String], cancellation: OperationCancellation? = nil) throws {
        try cancellation?.check()
        guard !paths.isEmpty else { return }
        let head = try run(["rev-parse", "--verify", "HEAD"], successfulExitCodes: 0...128, cancellation: cancellation)
        try cancellation?.check()
        if head.exitCode == 0 {
            _ = try run(["restore","--staged","--pathspec-from-file=-","--pathspec-file-nul"],cancellation:cancellation,input:literalPathPacket(paths))
        } else { _ = try run(["rm","-f","--cached","--pathspec-from-file=-","--pathspec-file-nul"],cancellation:cancellation,input:literalPathPacket(paths)) }
    }
    public func commit(message: String) throws -> String {
        guard !message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw GitFailure(arguments: ["commit"], code: 1, message: "Enter a commit message.")
        }
        let messageFile = try makeCommitMessageFile(message); defer { messageFile.remove() }
        return try run(["commit", "-F", messageFile.url.path]).text
    }
}

/// Foreground workspace facts do not depend on the shared Finder publication
/// store, full clean-file overlay expansion, overlay policy scans or child snapshots.
/// The publisher separately acquires a ticket before collecting its complete
/// authoritative snapshot; this value must never be submitted as that snapshot.
public struct WorkspaceRepositoryState: Sendable {
    public let bare: Bool
    public let entries: [StatusEntry]
    public let branch: String
    public let conflictIsRebase: Bool
    public let submodules: GitPathSet
    public let metadata: FinderRepositoryMetadata
    public let watchDirectories: [URL]
}

extension GitRepository {
    public func workspaceState(authorizedRoot: URL, cancellation: OperationCancellation? = nil,
                               watchReady: (@Sendable ([URL]) async -> Void)? = nil) async throws -> WorkspaceRepositoryState {
        try cancellation?.check()
        guard RepositoryAccessLease.pathIsContained(root, by: authorizedRoot) else { throw RepositoryAccessFailure.securityScopeUnavailable }
        let bare = try isBare(cancellation: cancellation)
        let watch = try finderWatchDirectories(cancellation: cancellation)
        await watchReady?(watch)
        try cancellation?.check()
        let entries = try bare ? [] : status(readPolicy: .automatic, cancellation: cancellation)
        let conflict = try bare ? false : conflictIsRebase(cancellation: cancellation)
        let submodules = try bare ? GitPathSet() : GitPathSet(submodulePathNames(cancellation: cancellation).map(\.rawValue))
        let branch = try self.branch(cancellation: cancellation)
        let metadata = try finderMetadata(knownBare: bare, cancellation: cancellation)
        try cancellation?.check()
        return WorkspaceRepositoryState(bare: bare, entries: entries, branch: branch, conflictIsRebase: conflict,
                                        submodules: submodules, metadata: metadata, watchDirectories: watch)
    }
}

extension FinderRepositoryCollection {
    public var workspaceState: WorkspaceRepositoryState {
        WorkspaceRepositoryState(bare: bare, entries: entries, branch: branch, conflictIsRebase: conflictIsRebase,
                                 submodules: submodules, metadata: metadata, watchDirectories: watchDirectories)
    }
}
