import Foundation
import Darwin

/// One display-read lifetime, never a commit/preflight authority or cross-call cache.
public struct CommitDialogRead: Sendable {
    public let operation:CommitOperation?
    public let branch:String
    public let hasLFS:Bool,conflictIsRebase:Bool
    public let hasHead:Bool,hasParent:Bool
    public let comparisonBase:String?
    public let entries:[StatusEntry]
    public let working:[CommitFile],staged:[CommitFile],unstaged:[CommitFile]
    public let submodules:GitPathSet
    public let indexFlags:[WorkingTreeFile]
}

public enum CommitDialogReadFailure:LocalizedError {
    case malformedDiff,malformedIndex,malformedRepositoryLayout
    public var errorDescription:String? {
        switch self {
        case .malformedDiff:return "Git returned an invalid Commit difference record. Refresh the file list."
        case .malformedIndex:return "Git returned an invalid Commit index record. Refresh the file list."
        case .malformedRepositoryLayout:return "Git returned an invalid Commit repository directory. Refresh the file list."
        }
    }
}

/// Read-only, operation-local layout. Git resolves separate/linked worktrees and
/// environment overrides; no .git-file parsing or cross-refresh path cache is
/// involved. Marker names below are per-worktree even when Git shares objects.
private struct CommitDisplayRepositoryLayout {
    let directory:URL,common:URL
    func operation(cancellation:OperationCancellation?)throws->CommitOperation? {
        for (name,value) in [("MERGE_HEAD",CommitOperation.merge),("CHERRY_PICK_HEAD",.cherryPick),("REVERT_HEAD",.revert)] {
            try cancellation?.check()
            if FileManager.default.fileExists(atPath:directory.appendingPathComponent(name).path) {try cancellation?.check();return value}
        }
        try cancellation?.check();return nil
    }
    func hasDirectory(_ name:String,under root:URL,cancellation:OperationCancellation?)throws->Bool {
        try cancellation?.check()
        var directory:ObjCBool=false
        let exists=FileManager.default.fileExists(atPath:root.appendingPathComponent(name).path,isDirectory:&directory)
        try cancellation?.check();return exists && directory.boolValue
    }
    func isRebase(cancellation:OperationCancellation?)throws->Bool {
        try hasDirectory("rebase-merge",under:directory,cancellation:cancellation) || hasDirectory("rebase-apply",under:directory,cancellation:cancellation)
    }
}

/// Ordinary, disjoint selections can share Git processes. Structural changes
/// still need the source's separate pathspecs for rename/copy detection.
private struct CommitPathBatch {
    let paths: [String]
    private let positions: GitPathMap<Int>

    init?(_ paths: [String]) {
        guard (4...64).contains(paths.count),
              paths.reduce(0, { $0 + $1.utf8.count + 1 }) <= 16_384,
              paths.allSatisfy({ path in
                  !path.components(separatedBy: "/").contains(where: { $0.isEmpty || $0 == "." })
              }) else { return nil }

        // Aliases and overlapping selections retain the individual pathspecs.
        let folded = paths.map { $0.precomposedStringWithCanonicalMapping.lowercased() }
        guard Set(folded).count == folded.count,
              !folded.contains(where: { path in folded.contains(where: { path.hasPrefix($0 + "/") }) })
        else { return nil }
        self.paths = paths
        positions = GitPathMap(uniqueKeysWithValues: paths.enumerated().map { ($0.element, $0.offset) })
    }

    func ordered<Value>(_ values: [Value], path: KeyPath<Value, String>) -> [Value]? {
        var groups = Array(repeating: [Value](), count: paths.count)
        for value in values {
            var candidate = value[keyPath: path]
            // Git reports an unversioned embedded repository as "folder/".
            if candidate.hasSuffix("/") { candidate.removeLast() }
            while positions[candidate] == nil {
                guard let separator = candidate.lastIndex(of: "/") else { return nil }
                candidate = String(candidate[..<separator])
            }
            guard let position = positions[candidate] else { return nil }
            groups[position].append(value)
        }
        return groups.flatMap { $0 }
    }
}

/// Git diff.c diff_flush emits the complete raw section followed by numstat.
/// In -z form filenames are separate NUL packets; tabs/newlines/colon-leading
/// names are not separators. NAME_STATUS must not be requested: it disables RAW.
enum CommitCombinedDiff {
    static func parse(_ bytes:Data,cancellation:OperationCancellation? = nil)throws->[CommitFile] {
        guard bytes.isEmpty || bytes.last==0 else {throw CommitDialogReadFailure.malformedDiff}
        let packets=bytes.split(separator:0,omittingEmptySubsequences:false)
        var cursor=0,names=Data(),raw=Data(),statistics=Data()
        struct Pair:Hashable {let old:Data?;let new:Data}
        var rawPairs=[Pair:Int](),statPairs=[Pair:Int]()
        func append(_ value:Data.SubSequence,to destination:inout Data) {destination.append(contentsOf:value);destination.append(0)}
        func path()throws->Data.SubSequence {
            guard cursor<packets.count,!packets[cursor].isEmpty else {throw CommitDialogReadFailure.malformedDiff}
            defer{cursor += 1};return packets[cursor]
        }
        while cursor<packets.count,packets[cursor].first==58 {
            try cancellation?.check()
            let header=packets[cursor],fields=header.split(separator:32);cursor += 1
            guard fields.count==5,fields[0].count==7,fields[1].count==6,
                  fields[0].dropFirst().allSatisfy({(48...55).contains($0)}),fields[1].allSatisfy({(48...55).contains($0)}),
                  [40,64].contains(fields[2].count),fields[3].count==fields[2].count,
                  fields[2].allSatisfy({(48...57).contains($0)||(97...102).contains($0)}),fields[3].allSatisfy({(48...57).contains($0)||(97...102).contains($0)}),
                  let action=fields[4].first,"ACDMRTUXB".utf8.contains(action),fields[4].dropFirst().allSatisfy({(48...57).contains($0)}) else {throw CommitDialogReadFailure.malformedDiff}
            if fields[4].count>1 {
                guard [UInt8(77),82,67].contains(action),fields[4].count==4,let score=Int(String(decoding:fields[4].dropFirst(),as:UTF8.self)),score<=100 else {throw CommitDialogReadFailure.malformedDiff}
            }
            append(header,to:&raw);append(fields[4],to:&names)
            let first=try path();append(first,to:&raw);append(first,to:&names)
            let pair:Pair
            if action==82 || action==67 {let second=try path();append(second,to:&raw);append(second,to:&names);pair=Pair(old:Data(first),new:Data(second))}
            else {pair=Pair(old:nil,new:Data(first))}
            rawPairs[pair,default:0] += 1
        }
        while cursor<packets.count {
            try cancellation?.check()
            let packet=packets[cursor];cursor += 1
            if packet.isEmpty,cursor==packets.count {break}
            let fields=packet.split(separator:9,maxSplits:2,omittingEmptySubsequences:false)
            func number(_ field:Data.SubSequence)->Bool {!field.isEmpty && field.allSatisfy{(48...57).contains($0)} && Int(String(decoding:field,as:UTF8.self)) != nil}
            guard fields.count==3 else {throw CommitDialogReadFailure.malformedDiff}
            let binary=fields[0]==Data([45])[...] && fields[1]==Data([45])[...]
            guard binary || number(fields[0]) && number(fields[1]) else {throw CommitDialogReadFailure.malformedDiff}
            append(packet,to:&statistics)
            let pair:Pair
            if fields[2].isEmpty {let old=try path(),new=try path();append(old,to:&statistics);append(new,to:&statistics);pair=Pair(old:Data(old),new:Data(new))}
            else {pair=Pair(old:nil,new:Data(fields[2]))}
            statPairs[pair,default:0] += 1
            guard statPairs[pair,default:0]<=rawPairs[pair,default:0] else {throw CommitDialogReadFailure.malformedDiff}
        }
        try cancellation?.check()
        return CommitFile.parse(names:names,statistics:statistics,raw:raw).filter{$0.action != "M" || $0.hasStatistics}
    }
}

struct CommitDisplayIndex:Sendable {
    var submodules:GitPathSet=[]
    var flags:GitPathMap<(Bool,Bool)>=[:]
    init() {}
    init(_ bytes:Data,requested:GitPathSet,cancellation:OperationCancellation?)throws {
        guard bytes.isEmpty || bytes.last==0 else {throw CommitDialogReadFailure.malformedIndex}
        for record in bytes.split(separator:0) {
            try cancellation?.check()
            guard let tab=record.firstIndex(of:9) else {throw CommitDialogReadFailure.malformedIndex}
            let fields=record[..<tab].split(separator:32),path=String(decoding:record[record.index(after:tab)...],as:UTF8.self)
            guard fields.count==4,fields[0].count==1,let tag=fields[0].first,"HhSsMm".utf8.contains(tag),
                  fields[1].count==6,fields[1].allSatisfy({(48...55).contains($0)}),
                  [40,64].contains(fields[2].count),fields[2].allSatisfy({(48...57).contains($0)||(97...102).contains($0)}),!path.isEmpty,
                  let stage=Int(String(decoding:fields[3],as:UTF8.self)),(0...3).contains(stage) else {throw CommitDialogReadFailure.malformedIndex}
            // A literal directory pathspec can include children. Only the
            // captured exact names belong to this display inventory.
            guard requested.contains(path) else {continue}
            if fields[1]==Data("160000".utf8)[...] {submodules.insert(path)}
            flags[path]=(tag>=97 && tag<=122,tag==83 || tag==115)
        }
    }
}

extension GitRepository {
    /// Read only the current display candidates, never the clean repository's
    /// complete index. Each invocation remains literal and byte-budgeted; all
    /// batches are owned by the same cancellable display-read lifetime.
    func commitDisplayIndex(paths:[String],cancellation:OperationCancellation?=nil,argumentByteLimit:Int?=nil)throws->CommitDisplayIndex {
        try cancellation?.check()
        let requested=GitPathSet(paths)
        guard !requested.isEmpty else {return CommitDisplayIndex()}
        guard paths.allSatisfy({path in
            !path.isEmpty && !path.hasPrefix("/") && !path.utf8.contains(0) &&
            !path.split(separator:"/",omittingEmptySubsequences:false).contains(where:{$0.isEmpty || $0=="." || $0==".."})
        }) else {throw CommitDialogReadFailure.malformedIndex}
        let arguments=["-c","core.precomposeunicode=false","ls-files","--stage","-v","-z","--"]
        let invocation=commandInvocation(arguments)
        let names=Array(requested).sorted{$0.utf8.lexicographicallyPrecedes($1.utf8)}
        let batches:[[String]]
        do {batches=try SubmoduleUpdateBatchPlan.paths(names,fixedArguments:[invocation.executable.path]+invocation.arguments,byteLimit:argumentByteLimit ?? SubmoduleUpdateBatchPlan.platformByteLimit)}
        catch {throw CommitDialogReadFailure.malformedIndex}
        var result=CommitDisplayIndex()
        for batch in batches {
            try cancellation?.check()
            let bytes=try run(arguments+batch,environmentOverrides:["GIT_OPTIONAL_LOCKS":"0"],cancellation:cancellation).stdout
            let captured=try CommitDisplayIndex(bytes,requested:requested,cancellation:cancellation)
            result.submodules.formUnion(captured.submodules)
            for (path,flags) in captured.flags {result.flags[path]=flags}
        }
        try cancellation?.check()
        return result
    }
    public func commitDialogRead(amend:Bool,amendDiffToLastCommit:Bool,paths:[String]?=nil,
                                 cancellation:OperationCancellation? = nil,
                                 onInitialFiles: (@Sendable ([StatusEntry]) -> Void)? = nil)throws->CommitDialogRead {
        try cancellation?.check()
        let scope=try workingStatusScope(paths)
        func directory(_ argument:String)throws->URL {
            var bytes=try run(["rev-parse",argument],cancellation:cancellation).stdout
            try cancellation?.check()
            // Remove exactly Git's output LF, not whitespace belonging to the
            // directory. Separate results avoid ambiguous embedded-LF framing.
            if bytes.last==10 {bytes.removeLast()}
            guard !bytes.isEmpty,!bytes.contains(0) else {throw CommitDialogReadFailure.malformedRepositoryLayout}
            let path=String(decoding:bytes,as:UTF8.self)
            return path.hasPrefix("/") ? URL(fileURLWithPath:path,isDirectory:true):root.appendingPathComponent(path,isDirectory:true)
        }
        let layout=try CommitDisplayRepositoryLayout(directory:directory("--absolute-git-dir"),common:directory("--git-common-dir"))
        let operation=try layout.operation(cancellation:cancellation)
        func revision(_ value:String)throws->String? {
            let result=try run(["rev-parse","--verify","--quiet",value],successfulExitCodes:0...1,cancellation:cancellation)
            try cancellation?.check()
            guard result.exitCode==0 else{return nil}
            let value=result.text.trimmingCharacters(in:.newlines)
            guard GitLocalReferenceProtocol.validOID(value) else {throw CommitDialogReadFailure.malformedDiff}
            return value
        }
        let head=try revision("HEAD^{commit}")
        let parent:String?
        if let head {parent=try revision(head+"^1^{commit}")} else {parent=nil}
        let compareParent=operation==nil && amend && parent != nil && !amendDiffToLastCommit
        let base=compareParent ? parent:nil
        // One repository actor call owns this read. External processes may
        // still change Git/index/worktree state: this is display data, never a
        // substitute for fresh mutation preflight/index bytes at Commit time.
        var batch = !amend && operation == nil && head != nil ? scope.flatMap(CommitPathBatch.init) : nil
        var current: [StatusEntry]
        if let candidates = batch,
           let bytes = try? workingStatusPorcelain(readPolicy: .automatic, includeIgnored: false, includeUntracked: true,
                                                   paths: candidates.paths, cancellation: cancellation),
           bytes.isEmpty || bytes.last == 0,
           let ordered = candidates.ordered(StatusEntry.parse(bytes), path: \.path),
           ordered.allSatisfy({ entry in
               entry.state == .untracked || ([" ", "M"].contains(entry.index) && [" ", "M"].contains(entry.worktree))
           }) {
            current = ordered
        } else {
            // A combined status can pair a rename across selected paths. Use
            // it only when its rows prove the scopes have no structural action.
            batch = nil
            try cancellation?.check()
            current = try status(readPolicy: .automatic, includeIgnored: false, sourceReporting: false,
                                 paths: scope, cancellation: cancellation)
        }
        try cancellation?.check()
        // Ordinary whole-tree status has its row names before numstat.
        // Scoped and amend views need the projected rows and included-staged
        // inventory first. Neither callback is an accepted dialog snapshot.
        let canShowPorcelain = !amend && scope == nil && operation == nil
        if canShowPorcelain { onInitialFiles?(current) }
        // Porcelain tells us which sides have display rows in an ordinary
        // whole-tree Commit. Amend can show committed changes and a scoped read
        // still needs globally staged paths. Keep all streams for those reads,
        // active operations and conflicts.
        let versioned = current.filter { $0.state != .untracked && $0.state != .ignored }
        let needsFullDiff = scope != nil || amend || operation != nil ||
            versioned.contains { $0.state == .conflicted }
        let needsStagedDiff = needsFullDiff || versioned.contains(where: \.staged)
        let needsUnstagedDiff = needsFullDiff || versioned.contains { $0.worktree != " " }
        // Plain modifications have no added or deleted endpoints for cross-path
        // rename/copy detection. Let porcelain scan the tree once, then diff
        // those exact names. Bound both the argument count and encoded size.
        let modifiedPaths: [String]?
        if !needsFullDiff, (1...64).contains(versioned.count),
           versioned.allSatisfy({ [" ", "M"].contains($0.index) && [" ", "M"].contains($0.worktree) }),
           versioned.reduce(0, { $0 + $1.path.utf8.count + 1 }) <= 16_384 {
            modifiedPaths = versioned.map(\.path)
        } else {
            modifiedPaths = nil
        }
        func diffData(_ arguments:[String],sourceIndexed:Bool=false,detection:[String]?=nil,selectedPaths:[String]?=nil)throws->Data {
            let command=sourceIndexed ? "diff-index":"diff"
            let args=["-c","diff.autoRefreshIndex=false",command,"--no-ext-diff","--no-color","--no-abbrev"]+(detection ?? [diffDetection.copyArgument,diffDetection.renameArgument])+arguments+["--raw","--numstat","-z","--"]+(selectedPaths ?? [])
            return try run(args,environmentOverrides:["GIT_OPTIONAL_LOCKS":"0"],cancellation:cancellation).stdout
        }
        func scopedDiff(_ arguments:[String],sourceIndexed:Bool=false,detection:[String]?=nil)throws->(Data,[CommitFile]) {
            if let modifiedPaths {
                let bytes = try diffData(arguments, sourceIndexed: sourceIndexed, detection: detection, selectedPaths: modifiedPaths)
                return (bytes, try CommitCombinedDiff.parse(bytes, cancellation: cancellation))
            }
            if let batch,
               let bytes = try? diffData(arguments, sourceIndexed: sourceIndexed, detection: detection, selectedPaths: batch.paths),
               let merged = try? CommitCombinedDiff.parse(bytes, cancellation: cancellation),
               merged.allSatisfy({ $0.action == "M" && $0.oldPath == nil }),
               let ordered = batch.ordered(merged, path: \.path) {
                try cancellation?.check()
                return (bytes, ordered)
            }
            try cancellation?.check()
            let queries:[String?]=scope.map{$0.map{Optional($0)}} ?? [nil]
            var bytes=Data(),files:[CommitFile]=[]
            for path in queries {
                try cancellation?.check()
                let data=try diffData(arguments,sourceIndexed:sourceIndexed,detection:detection,selectedPaths:path.map{[$0]})
                bytes.append(data)
                files += try CommitCombinedDiff.parse(data,cancellation:cancellation)
            }
            return(bytes,files)
        }
        let (workingData,scopedWorking)=needsStagedDiff || needsUnstagedDiff
            ? try scopedDiff(base.map{[$0]} ?? head.map{[$0]} ?? ["--cached"],sourceIndexed:head != nil)
            : (Data(),[])
        // Included-staged is global even for selected paths. An unborn GLOBAL
        // read can reuse its whole stream, preserving the existing two walks.
        let stagedData:Data
        if !needsStagedDiff || scope?.isEmpty == true {stagedData=Data()}
        else if head == nil && scope == nil {stagedData=workingData}
        else {stagedData=try diffData(["--cached"]+(base.map{[$0]} ?? head.map{[$0]} ?? []),sourceIndexed:head != nil,detection:["-C","-M"],selectedPaths:modifiedPaths)}
        let staged=try CommitCombinedDiff.parse(stagedData,cancellation:cancellation)
        if scope != nil {
            // Reuse cached bytes, not another global roster/enrichment walk.
            current=try workingStatusIncludingStaged(current,names:staged.flatMap{[$0.path]+($0.oldPath.map{[$0]} ?? [])},readPolicy:.automatic,cancellation:cancellation)
        }
        var unstaged = needsUnstagedDiff ? try scopedDiff([],detection:["-C","-M"]).1 : []
        if let scope {
            // Source diff-files updates staging even outside the selected
            // directory. Read only captured outside cached names, never an
            // unrelated unstaged-only or untracked/generated subtree.
            let outside=GitPathOperationOrder.sorted(GitPathSet(staged.flatMap{[$0.path]+($0.oldPath.map{[$0]} ?? [])}.filter{!workingStatusPath($0,isWithin:scope)}))
            let arguments=["-c","diff.autoRefreshIndex=false","diff","--no-ext-diff","--no-color","--no-abbrev","-C","-M","--raw","--numstat","-z","--"]
            let invocation=commandInvocation(arguments)
            let batches=try SubmoduleUpdateBatchPlan.paths(outside,fixedArguments:[invocation.executable.path]+invocation.arguments,byteLimit:SubmoduleUpdateBatchPlan.platformByteLimit)
            var seen=GitPathSet(unstaged.map(\.path))
            for batch in batches {
                let bytes=try diffData([],detection:["-C","-M"],selectedPaths:batch)
                let batchFiles=try CommitCombinedDiff.parse(bytes,cancellation:cancellation)
                // U and M can coexist for one literal path in a single raw
                // stream. Deduplicate previous scopes, never that multiplicity.
                unstaged += batchFiles.filter{!seen.contains($0.path)}
                seen.formUnion(batchFiles.map(\.path))
            }
        }
        var working=scopedWorking
        let projected=try commitDialogEntries(current:current,amendToParent:compareParent,indexed:staged,working:working,cancellation:cancellation)
        let entries:[StatusEntry]
        let sourceProjectionNeeded=compareParent || current.contains {entry in
            ![FileState.untracked,.ignored,.conflicted].contains(entry.state) &&
            [entry.index,entry.worktree].contains { [Character("A"),"R","C"].contains($0) }
        }
        if (base ?? head) != nil,sourceProjectionNeeded {
            // GetWorkingTreeChanges unions cached default-50 actions FIRST,
            // then whole-tree actions at the user's threshold. Keep its exact
            // C-before-M ordering: Git option order changes copy detection.
            // Reuse both captured streams; reporting adds no repository walk.
            entries=SourceWorkingStatus.applying(try SourceWorkingStatus.parse(stagedData)+SourceWorkingStatus.parse(workingData),to:projected)
        } else {entries=projected}
        if let scope {
            let accepted=GitPathSet(entries.map(\.path))
            var present=GitPathSet(working.map(\.path))
            for file in staged where accepted.contains(file.path) && !workingStatusPath(file.path,isWithin:scope) && present.insert(file.path).inserted {working.append(file)}
        }
        try cancellation?.check()
        if !canShowPorcelain { onInitialFiles?(entries) }
        // Unversioned embedded repositories can be reported as "nested/".
        // They have no index flags or gitlink mode to query; keep their display
        // row unchanged and use the ordinary false defaults below.
        let inventory=try commitDisplayIndex(paths:entries.filter{$0.state != .ignored && $0.state != .untracked}.map(\.path),cancellation:cancellation)
        let flags=entries.filter{$0.state != .ignored}.map{WorkingTreeFile(entry:$0,assumeUnchanged:inventory.flags[$0.path]?.0 ?? false,skipWorktree:inventory.flags[$0.path]?.1 ?? false,modificationDate:nil)}
        let branch=try branch(cancellation:cancellation)
        let hasLFS=try layout.hasDirectory("lfs",under:layout.common,cancellation:cancellation)
        let conflictIsRebase=try layout.isRebase(cancellation:cancellation)
        try cancellation?.check()
        return .init(operation:operation,branch:branch,hasLFS:hasLFS,conflictIsRebase:conflictIsRebase,hasHead:head != nil,hasParent:parent != nil,comparisonBase:base,entries:entries,working:working,staged:staged,unstaged:unstaged,submodules:inventory.submodules,indexFlags:flags)
    }
}
