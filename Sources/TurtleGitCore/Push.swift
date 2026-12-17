import Foundation

public enum PushSubmodules: String, CaseIterable, Sendable { case none = "no", check, onDemand = "on-demand" }
public struct PushOptions: Sendable {
    public var source = ""
    public var destination = ""
    public var remote = ""
    public var arbitraryURL = false
    public var allRemotes = false
    public var allBranches = false
    public var force = false
    public var forceWithLease = false
    public var includeTags = false
    public var setUpstream = false
    public var savePushRemote = false
    public var savePushBranch = false
    public var submodules = PushSubmodules.none
    public var pushOption = ""
    public var showBranchRevisionNumber = false
    public init() {}
}
public enum CommitPushContinuationPlan:Sendable {
    case noBranch
    case dialog
    case push(PushOptions)
}
public struct PushDefaults: Sendable {
    public let remote: String
    public let destination: String
    public let setUpstream: Bool
    public let localBranch: String?
}
public struct PushExecutionFailure: LocalizedError, Sendable {
    public let completed: [String]
    public let failedRemote: String
    public let details: String
    public let output: String
    public let commandFailure: GitFailure?
    public let cancelled:Bool
    public let commandCancellation:GitCommandCancellationFailure?
    public init(completed: [String], failedRemote: String, details: String, output: String = "", commandFailure: GitFailure? = nil,
                cancelled:Bool=false,commandCancellation:GitCommandCancellationFailure?=nil) {
        self.completed = completed; self.failedRemote = failedRemote; self.details = details; self.output = output; self.commandFailure = commandFailure
        self.cancelled=cancelled;self.commandCancellation=commandCancellation
    }
    public var githubRepositoryUnavailable: Bool {
        guard !cancelled, let commandFailure, commandFailure.identity.command == "push" else { return false }
        let lines = commandFailure.diagnosticText.split(whereSeparator: \.isNewline)
        let prefix = "fatal: repository '"
        let suffix = "' not found"
        return lines.contains { line in
            guard line.hasPrefix(prefix), line.hasSuffix(suffix),
                  let url = URLComponents(string: String(line.dropFirst(prefix.count).dropLast(suffix.count))) else { return false }
            return url.scheme?.lowercased() == "https" && url.host?.lowercased() == "github.com" &&
                (url.port == nil || url.port == 443)
        }
    }
    public var errorDescription: String? {
        let interrupted=commandCancellation?.result.text ?? ""
        return output + (completed.isEmpty ? "" : "Completed: " + completed.joined(separator: ", ") + ".\n") + "Push to \(failedRemote) failed.\n"
            + (interrupted.isEmpty ? "":interrupted+(interrupted.hasSuffix("\n") ? "":"\n")) + details
    }
}
/// The accepted Push command list has drained. Completed remotes remain real
/// even if a later remote, revision counter or hook fails. Validation and SSH
/// preparation before the first command do not emit a transport receipt.
public struct PushTransportCompletion:Sendable {
    public let success:Bool,cancelled:Bool
    public let output:String,completed:[String]
    public let failure:PushExecutionFailure?
    public init(success:Bool,cancelled:Bool,output:String,completed:[String],failure:PushExecutionFailure?=nil) {
        self.success=success;self.cancelled=cancelled;self.output=output;self.completed=completed;self.failure=failure
    }
}
public enum PushValidationFailure: LocalizedError {
    case remote, source, destination, combination, pushOption
    public var errorDescription: String? {
        switch self {
        case .remote: return "Choose a configured remote or enter a destination URL."
        case .source: return "Choose an unambiguous local reference or revision."
        case .destination: return "Enter a valid remote branch or tag name."
        case .combination: return "These push options cannot be combined."
        case .pushOption: return "Push options cannot contain NUL or newlines."
        }
    }
}
extension GitRepository {
    private func pushCommand(_ arguments: [String], environmentOverrides: [String:String] = [:], cancellation: OperationCancellation? = nil, onOutput: (@Sendable (GitOutputChunk) -> Void)? = nil) throws -> GitResult {
        do { return try run(["-c", "core.precomposeunicode=false"] + arguments, environmentOverrides: environmentOverrides, cancellation: cancellation, onOutput: onOutput) }
        catch let failure as GitFailure { throw GitFailure(arguments: arguments, code: failure.code, message: failure.message,outputWasDelivered:failure.outputWasDelivered,standardError:failure.standardError) }
    }

    public func remoteURLs(name: String) throws -> (fetch: String, push: String) {
        let fetch = try pushCommand(["remote", "get-url", "--", name]).text.trimmingCharacters(in: .newlines)
        return (fetch, pushConfig("remote." + name + ".pushurl"))
    }
    public func saveRemote(name: String, fetchURL: String, pushURL: String, existing: Bool) throws {
        guard !name.isEmpty, !name.hasPrefix("-"), !name.contains("/"), !fetchURL.isEmpty, !fetchURL.contains("\0"), !pushURL.contains("\0"), (try? pushCommand(["check-ref-format", "refs/remotes/" + name + "/test"])) != nil else { throw PushValidationFailure.remote }
        if existing { _ = try pushCommand(["remote", "set-url", "--", name, fetchURL]) }
        else { _ = try pushCommand(["remote", "add", "--", name, fetchURL]) }
        if pushURL.isEmpty { if !pushConfig("remote." + name + ".pushurl").isEmpty { _ = try pushCommand(["config", "--local", "--unset-all", "remote." + name + ".pushurl"]) } }
        else { _ = try pushCommand(["config", "--local", "remote." + name + ".pushurl", pushURL]) }
    }
    public func remoteNames(cancellation: OperationCancellation? = nil,backend:GitLibGit2Configuration?=nil) throws -> [String] {
        try cancellation?.check()
        if let names=try masterRemoteNames(cancellation:cancellation,backend:backend){return names}
        return try pushCommand(["remote"], cancellation: cancellation).text.split(separator: "\n").map(String.init) }
    private func pushConfig(_ key: String) -> String { ((try? pushCommand(["config", "--get", key]).text) ?? "").trimmingCharacters(in: .newlines) }
    public func pushDefaults(source: String, cancellation: OperationCancellation? = nil,backend:GitLibGit2Configuration?=nil) throws -> PushDefaults {
        let selected=backend ?? libgit2Configuration ?? .load()
        func optionalRead(_ arguments: [String]) throws -> GitResult? {
            do { return try pushCommand(arguments, cancellation: cancellation) }
            catch { try cancellation?.check(); return nil }
        }
        func configuration(_ key: String) throws -> String {
            try optionalRead(["config", "--get", key])?.text.trimmingCharacters(in: .newlines) ?? ""
        }
        let names = try remoteNames(cancellation: cancellation,backend:selected)
        let symbolic = try optionalRead(["rev-parse", "--symbolic-full-name", "--verify", "--end-of-options", source])?.text.trimmingCharacters(in: .newlines) ?? ""
        let candidate: String? = source.hasPrefix("refs/heads/") ? String(source.dropFirst(11)) : (!source.hasPrefix("refs/") && !source.hasPrefix("remotes/") ? source : nil)
        let exactBranch = try candidate.flatMap { name in try referenceExists("refs/heads/"+name,cancellation:cancellation,backend:selected) ? name : nil }
        let branch = exactBranch ?? (symbolic.hasPrefix("refs/heads/") ? String(symbolic.dropFirst(11)) : nil)
        var remote = try branch.map { try configuration("branch." + $0 + ".pushRemote") } ?? ""
        if remote.isEmpty { remote = try configuration("remote.pushDefault") }
        if remote.isEmpty, let branch { remote = try configuration("branch." + branch + ".remote") }
        if !names.contains(where:{GitReferenceName.equal($0,remote)}) { remote = names.count == 1 ? names[0] : "" }
        let destination = try branch.map { try configuration("branch." + $0 + ".pushbranch") } ?? ""
        var merge = try branch.map { try configuration("branch." + $0 + ".merge") } ?? ""
        if merge.hasPrefix("refs/heads/") { merge = String(merge.dropFirst(11)) }
        else if merge.hasPrefix("refs/") { merge = String(merge.dropFirst(5)) }
        return PushDefaults(remote: remote, destination: destination.isEmpty ? merge : destination,
                            setUpstream: branch != nil && merge.isEmpty, localBranch: branch)
    }
    /// CommitDlg::DoPush uses only explicit GetRemotePushBranch mappings. The
    /// ordinary Push dialog's sole-remote suggestion must not authorize this path.
    public func commitPushContinuationPlan(usePushDialog:Bool=false,cancellation:OperationCancellation?=nil)throws->CommitPushContinuationPlan {
        try cancellation?.check()
        let current=try branch(cancellation:cancellation)
        guard !current.isEmpty else{return .noBranch}
        if usePushDialog{return .dialog}
        func config(_ key:String)throws->String {
            let value=try run(["-c","core.precomposeunicode=false","config","--get",key],successfulExitCodes:0...1,cancellation:cancellation)
            guard value.exitCode==0 else{return ""}
            var bytes=value.stdout;if bytes.last==10{bytes.removeLast()}
            return String(decoding:bytes,as:UTF8.self)
        }
        var remote=try config("branch."+current+".pushremote")
        if remote.isEmpty{remote=try config("remote.pushdefault")}
        if remote.isEmpty{remote=try config("branch."+current+".remote")}
        var destination=try config("branch."+current+".pushbranch")
        if destination.isEmpty {
            destination=try config("branch."+current+".merge")
            if destination.hasPrefix("refs/heads/"){destination=String(destination.dropFirst(11))}
            else if destination.hasPrefix("refs/"){destination=String(destination.dropFirst(5))}
            while destination.last?.isWhitespace==true{destination.removeLast()}
        }
        guard !remote.isEmpty,!destination.isEmpty else{return .dialog}
        let names=try remoteNames(cancellation:cancellation)
        var options=PushOptions();options.source=current;options.remote=remote;options.destination=destination
        // Source mappings may name '.' or another direct Git transport target.
        options.arbitraryURL = !names.contains{GitReferenceName.equal($0,remote)}
        return .push(options)
    }
    public func pushSubmoduleDefault() -> PushSubmodules { (try? pushSubmoduleDefault(cancellation: nil)) ?? .none }
    public func pushSubmoduleDefault(cancellation: OperationCancellation?) throws -> PushSubmodules {
        try cancellation?.check()
        do {
            let value = try pushCommand(["config", "--get", "push.recurseSubmodules"], cancellation: cancellation).text.trimmingCharacters(in: .newlines)
            return PushSubmodules(rawValue: value) ?? .none
        } catch { try cancellation?.check(); return .none }
    }
    private func optionalPushRead(_ arguments: [String], cancellation: OperationCancellation?) throws -> GitResult? {
        do { return try pushCommand(arguments, cancellation: cancellation) }
        catch { try cancellation?.check(); return nil }
    }
    private func pushSourceIsUnique(_ source: String, cancellation: OperationCancellation?,backend:GitLibGit2Configuration) throws -> Bool {
        // CGit::IsBranchTagNameUnique checks exact refs formed from the supplied
        // name. Fully qualified refs/revision expressions retain their source behavior.
        try branchTagNameIsUnique(source,cancellation:cancellation,backend:backend)
    }
    private func validatedPush(_ options: PushOptions, cancellation: OperationCancellation?) throws -> (source: String, destination: String, remotes: [String], localBranch: String?) {
        let backend=libgit2Configuration ?? .load()
        try cancellation?.check()
        let names = try remoteNames(cancellation: cancellation,backend:backend), source = options.source.trimmingCharacters(in: .whitespacesAndNewlines)
        let destination = options.destination.trimmingCharacters(in: .whitespacesAndNewlines)
        let remotes = options.allRemotes ? names : [options.remote]
        guard !remotes.isEmpty, remotes.allSatisfy({ !$0.isEmpty && !$0.contains("\0") }), options.arbitraryURL || remotes.allSatisfy({remote in names.contains(where:{GitReferenceName.equal($0,remote)})}) else { throw PushValidationFailure.remote }
        guard !(options.force && options.forceWithLease), !(options.includeTags && options.forceWithLease), !(options.arbitraryURL && options.allRemotes) else { throw PushValidationFailure.combination }
        guard !options.pushOption.contains("\0"), !options.pushOption.contains("\n") else { throw PushValidationFailure.pushOption }
        if !options.allBranches, !source.isEmpty {
            // Verify before passing the original ref to push, retaining branch/tag identity.
            guard !source.contains(":"), !source.hasPrefix("+"), try pushSourceIsUnique(source, cancellation: cancellation,backend:backend), try revisionLookup(source,requirement:.existingObject,cancellation:cancellation,backend:backend).objectID != nil else { throw PushValidationFailure.source }
        }
        if !options.allBranches, !destination.isEmpty {
            let full = destination.hasPrefix("refs/") ? destination : "refs/heads/" + destination
            guard try optionalPushRead(["check-ref-format", full], cancellation: cancellation) != nil else { throw PushValidationFailure.destination }
        }
        let defaults = try pushDefaults(source: source, cancellation: cancellation,backend:backend)
        // DoPush forwards the entered destination literally. Git resolves an
        // existing remote branch/tag, rejects ambiguous names, and requires a
        // qualified new destination when a raw revision has no ref namespace.
        try cancellation?.check()
        if options.savePushRemote || options.savePushBranch {
            guard !options.arbitraryURL, !options.allRemotes, !options.allBranches, !options.setUpstream, !source.isEmpty else { throw PushValidationFailure.combination }
        }
        // IsLocalBranch compares the submitted short name with local branch names;
        // HEAD/revisions and fully qualified refs may suggest defaults but own no saved mapping.
        let mappingBranch = defaults.localBranch.flatMap { GitReferenceName.equal($0,source) ? $0 : nil }
        return (source, destination, remotes, mappingBranch)
    }
    /// Read-only submission validation, shared by the native history gate and transport.
    public func validatePushOptions(_ options: PushOptions, cancellation: OperationCancellation? = nil) throws {
        _ = try validatedPush(options, cancellation: cancellation)
    }
    /// The upstream first-parent counter is a display value, not a unique revision ID.
    public func branchRevisionNumber(_ revision: String, cancellation: OperationCancellation? = nil, onOutput: (@Sendable (GitOutputChunk) -> Void)? = nil) throws -> String {
        try pushCommand(["rev-list", "--count", "--first-parent", "--end-of-options", revision, "--"], cancellation: cancellation, onOutput: onOutput).text.trimmingCharacters(in: .newlines)
    }
    public func push(_ options: PushOptions, cancellation: OperationCancellation? = nil, onOutput: (@Sendable (GitOutputChunk) -> Void)? = nil, prepareTransport: SSHTransportPreparation? = nil,
                     onTransportFinished:(@Sendable(PushTransportCompletion)->Void)?=nil) async throws -> String {
        let token = cancellation ?? OperationCancellation(); try token.check()
        let plan = try validatedPush(options, cancellation: token)
        let source = plan.source, destination = plan.destination, remotes = plan.remotes
        // Source exposes these preferences for any nonempty source, but only
        // local branches own branch.<name> configuration. Tags/hashes are no-op.
        if options.savePushRemote || options.savePushBranch,let branch=plan.localBranch {
            if options.savePushRemote { _ = try pushCommand(["config", "--local", "branch." + branch + ".pushRemote", options.remote], cancellation: cancellation) }
            if options.savePushBranch {
                let key = "branch." + branch + ".pushbranch"
                if destination.isEmpty { if let value = try optionalPushRead(["config", "--get", key], cancellation: cancellation), !value.text.trimmingCharacters(in: .newlines).isEmpty { _ = try pushCommand(["config", "--local", "--unset-all", key], cancellation: cancellation) } }
                else { _ = try pushCommand(["config", "--local", key, destination], cancellation: cancellation) }
            }
        }
        var flags = ["--porcelain", "--progress", "--recurse-submodules=" + options.submodules.rawValue]
        if options.force { flags.append("--force") }
        if options.forceWithLease { flags.append("--force-with-lease") }
        if options.setUpstream { flags.append("--set-upstream") }
        if !options.pushOption.isEmpty { flags.append("--push-option=" + options.pushOption) }
        var output = "", completed: [String] = [],attempted=false
        func submit(_ arguments:[String],environment:[String:String])throws->GitResult {
            try token.check();attempted=true
            do {return try pushCommand(arguments,environmentOverrides:environment,cancellation:token,onOutput:onOutput)}
            catch let failure as GitCommandCancellationFailure where failure.result.exitCode == 0 {
                // Cancellation cannot turn a completed successful publication
                // into failure. Any remaining commands still check the token.
                return failure.result
            }
        }
        for remote in remotes {
            do {
                let session = try await prepareSSHTransport([remote], cancellation: token, preparation: prepareTransport)
                defer { withExtendedLifetime(session) {} }
                let environment = session?.transportEnvironment ?? [:]
                if options.allBranches {
                    output += try submit(["push", "--all"] + flags + ["--", remote],environment:environment).text
                    completed.append(remote + " (branches)")
                    if options.includeTags { output += try submit(["push", "--tags"] + flags + ["--", remote],environment:environment).text; completed.append(remote + " (tags)") }
                } else {
                    var args = ["push"] + flags
                    if options.includeTags { args.append("--tags") }
                    args += ["--", remote]
                    if !source.isEmpty || !destination.isEmpty { args.append(source + (destination.isEmpty ? "" : ":" + destination)) }
                    output += try submit(args,environment:environment).text; completed.append(remote)
                    if options.showBranchRevisionNumber { output += try branchRevisionNumber(source, cancellation: token, onOutput: onOutput) + "\n" }
                }
            } catch {
                let interrupted=error as? GitCommandCancellationFailure
                let failure=PushExecutionFailure(completed:completed,failedRemote:remote,details:error.localizedDescription,output:output,commandFailure:error as? GitFailure,
                    cancelled:interrupted != nil || error is OperationCancellationFailure || error is CancellationError,commandCancellation:interrupted)
                if attempted {onTransportFinished?(.init(success:false,cancelled:failure.cancelled,output:failure.errorDescription ?? failure.details,completed:completed,failure:failure))}
                throw failure
            }
        }
        if attempted {onTransportFinished?(.init(success:true,cancelled:false,output:output,completed:completed))}
        return output
    }
}
