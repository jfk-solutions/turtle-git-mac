import AppKit
import TurtleGitCore

@main struct P4MergeLayoutVerification {
    @MainActor static func main() async throws {
        NSApplication.shared.setActivationPolicy(.prohibited)
        let folder=URL(fileURLWithPath:CommandLine.arguments[1]),suite="TurtleGit.P4Layout."+UUID().uuidString
        let prefs=UserDefaults(suiteName:suite)!
        defer {prefs.removePersistentDomain(forName:suite)}
        prefs.set(true,forKey:"TurtleGit.Comparison.CurvedInterface")
        MergeGeneralPreferences(firstDifference:false,firstConflict:false).save(to:prefs)
        DialogGeometry.install(preferences:prefs)
        defer {DialogGeometry.install(preferences:.standard)}
        try await verifyTwoFileEditor(folder: folder, preferences: prefs)
        let base=folder.appendingPathComponent("Base.swift"),theirs=folder.appendingPathComponent("Incoming.swift"),mine=folder.appendingPathComponent("Settings.swift"),output=folder.appendingPathComponent("Merged.swift")
        let a="struct Settings {\n    let title = \"Harbor\"\n    let refreshInterval = 30\n\n    func welcome() {\n        print(\"Welcome\")\n    }\n}\n"
        let b=a.replacingOccurrences(of:"refreshInterval = 30",with:"refreshInterval = 60\n    let retryCount = 3")
        let c=a.replacingOccurrences(of:"refreshInterval = 30",with:"refreshInterval = 15").replacingOccurrences(of:"print(\"Welcome\")",with:"print(\"Welcome back\")")
        for (url,text) in [(base,a),(theirs,b),(mine,c),(output,c)] {try text.write(to:url,atomically:true,encoding:.utf8)}
        let working=try WorkingTextMerge(base:base,theirs:theirs,mine:mine,merged:output)
        let owner=TextConflictWindowController(repository:GitRepository(root:folder),access:nil,path:"Merged.swift",workingMerge:working,preferences:prefs,deferInitialLoad:true)
        let model=owner.model,window=owner.window!
        model.chooseStandaloneOutput={_,_ in output};model.saveFolderAccess.requireScope=false
        do {
            window.alphaValue=0;window.setFrameOrigin(NSPoint(x:-20000,y:-20000));window.orderFront(nil);model.beginTransferredDocument()
            try await MergeConflictInspectionVerification.wait {model.document != nil && !model.busy && model.nativeEditorReady && model.p4Scroll(.base) != nil}
            window.contentView?.layoutSubtreeIfNeeded()
            try await MergeConflictInspectionVerification.wait {window.toolbar?.isVisible != true}
            let sources:[P4MergePane:String]=[.base:a,.theirs:b,.mine:c]
            for (pane,value) in sources {
                let editor=model.p4Scroll(pane)?.documentView as? NSTextView
                try MergeConflictInspectionVerification.require(editor?.string == value,"P4 source \(pane) contains padding or another source")
            }
            let result=model.p4Scroll(.result)!.documentView as! NSTextView
            let bottom=result.convert(result.bounds,to:nil)
            for pane in [P4MergePane.theirs,.base,.mine] {
                let scroll=model.p4Scroll(pane)!,frame=scroll.convert(scroll.bounds,to:nil)
                try MergeConflictInspectionVerification.require(bottom.maxY<frame.minY,"Result is not below all three sources")
            }
            let connections=MergeConflictInspectionVerification.descendants(window.contentView,CurvedDiffConnectionView.self)
            try MergeConflictInspectionVerification.require(connections.count==2 && connections.allSatisfy{$0.leftRanges != nil && $0.rightRanges != nil},"Source connection character coordinates missing")
            try MergeConflictInspectionVerification.require(connections.contains{view in zip(view.leftRanges ?? [],view.rightRanges ?? []).contains{$0.length != $1.length}},"Unequal source block heights were flattened")
            guard let chunk=model.p4Chunks.first(where:{$0.conflict}) else {throw MergeConflictInspectionVerification.Failure(description:"Missing conflict fixture")}
            model.p4SelectedChunk = -1
            let conflictTarget=model.p4NavigationTarget(1,conflictsOnly:true)
            try MergeConflictInspectionVerification.require(conflictTarget != nil,"Unresolved conflict navigation unavailable")
            model.p4Navigate(1,conflictsOnly:true)
            try MergeConflictInspectionVerification.require(model.p4SelectedChunk==conflictTarget,"Conflict navigation did not select its target")
            try MergeConflictInspectionVerification.require(model.p4Scroll(.base)?.borderType == .noBorder && model.p4Scroll(.base)?.scrollerStyle == .overlay,"Source edges reserve a scrollbar or bezel gap: border=\(String(describing:model.p4Scroll(.base)?.borderType.rawValue)) style=\(String(describing:model.p4Scroll(.base)?.scrollerStyle.rawValue))")
            func selector(_ base:String,_ theirs:String,_ mine:String)->P4SourceSelectorLayout {
                let zero=NSRange(location:0,length:0)
                return P4SourceSelectorLayout(chunk:MergeSourceChunk(id:0,sourceRows:0..<1,baseRange:zero,theirsRange:zero,mineRange:zero,base:base,theirs:theirs,mine:mine,conflict:false))
            }
            let same=selector("old","new","new")
            try MergeConflictInspectionVerification.require(same.equivalents(.theirs)==[.theirs,.mine],"Identical variants do not share an equality group")
            try MergeConflictInspectionVerification.require(selector("old","new","old").sources == [.base,.mine,.theirs],"Equal Base/Yours choices are not adjacent")
            try MergeConflictInspectionVerification.require(selector("","new","new").badge(.theirs)=="+" && selector("old","","").badge(.mine)=="−" && same.badge(.mine)==nil,"Addition/deletion badges describe selection instead of source changes")
            try MergeConflictInspectionVerification.require(selector("old","new\n","new\r\n").equivalents(.theirs)==[.theirs],"Equality erased line-ending differences")
            let initial=model.resultPresentation
            try MergeConflictInspectionVerification.require(model.hasUnresolvedConflicts && !result.string.contains("<<<<<<<") && result.string.contains("refreshInterval = 30") && result.string.contains("refreshInterval = 60") && result.string.contains("refreshInterval = 15"),"Unresolved candidates or retained conflict status missing")
            model.confirmUnresolvedSave={_ in false}
            var saveRejected=false
            model.save(markResolved:false,completion:{_ in saveRejected=true})
            try await MergeConflictInspectionVerification.wait {saveRejected && !model.busy}
            try MergeConflictInspectionVerification.require(model.hasUnresolvedConflicts && String(contentsOf:output,encoding:.utf8)==c,"Projected display bypassed unresolved save checks")
            if CommandLine.arguments.count>2 {try await MergeConflictInspectionVerification.capture(window,directory:URL(fileURLWithPath:CommandLine.arguments[2]).appendingPathComponent("unresolved"))}
            let candidate=(result.string as NSString).range(of:"refreshInterval = 30")
            result.setSelectedRange(candidate);result.insertText("refreshInterval = 45",replacementRange:candidate)
            try await MergeConflictInspectionVerification.wait {model.result.contains("refreshInterval = 45") && !model.hasUnresolvedConflicts}
            try MergeConflictInspectionVerification.require(model.result.contains("refreshInterval = 60") && model.result.contains("refreshInterval = 15"),"Editing a displayed candidate lost alternatives")
            model.undo()
            try await MergeConflictInspectionVerification.wait {model.resultPresentation==initial && model.nativeEditorReady}
            let allButtons=MergeConflictInspectionVerification.descendants(window.contentView,NSButton.self)
            let choices=allButtons.filter {($0.accessibilityLabel() ?? "").hasSuffix(", chunk 1")}
            try MergeConflictInspectionVerification.require(choices.count==3 && Set(choices.map{$0.frame.minY}).count==1,"Source choices are scattered instead of aligned")
            func lineAlignmentFailure() -> String? {
                guard let result = model.p4Scroll(.result)?.documentView as? NSTextView,
                      let manager=result.layoutManager,let container=result.textContainer else {return "Missing result layout"}
                manager.ensureLayout(for:container)
                window.contentView?.layoutSubtreeIfNeeded()
                let controls=MergeConflictInspectionVerification.descendants(window.contentView,NSButton.self)
                for (index,chunk) in model.p4Chunks.enumerated() {
                    guard let raw=model.p4ResultRange(chunk) else {continue}
                    let range=model.p4DisplayRange(raw)
                    let glyph=manager.glyphRange(forCharacterRange:NSRange(location:range.location,length:0),actualCharacterRange:nil)
                    let line=range.location==result.string.utf16.count || manager.numberOfGlyphs==0 ? manager.extraLineFragmentRect:manager.lineFragmentUsedRect(forGlyphAt:min(glyph.location,manager.numberOfGlyphs-1),effectiveRange:nil)
                    let expected=result.convert(NSPoint(x:0,y:line.midY+result.textContainerOrigin.y),to:nil).y
                    let chunkControls = controls.filter { ($0.accessibilityLabel() ?? "").hasSuffix(", chunk \(index+1)") }
                    guard chunkControls.count == 3 else { return "Missing source selectors for chunk \(index+1)" }
                    for control in chunkControls {
                        let actual=control.convert(NSPoint(x:control.bounds.midX,y:control.bounds.midY),to:nil).y
                        if abs(actual-expected) >= 0.75 {
                            return "Source selector is not centered on its first result line: chunk \(index+1), actual \(actual), expected \(expected), line height \(line.height)"
                        }
                    }
                }
                return nil
            }
            func requireLineAlignment() async throws {
                var failure: String?
                do {
                    try await MergeConflictInspectionVerification.wait {
                        failure = lineAlignmentFailure()
                        return failure == nil
                    }
                } catch {
                    throw MergeConflictInspectionVerification.Failure(description: failure ?? String(describing: error))
                }
            }
            try await requireLineAlignment()
            guard let chunkIndex = model.p4Chunks.firstIndex(where: { $0.id == chunk.id }) else {
                throw MergeConflictInspectionVerification.Failure(description: "Conflict chunk was not in the displayed sequence")
            }
            let chunkNumber = chunkIndex + 1
            @MainActor func clickSource(_ label: String, included: Bool = false) async throws -> NSButton {
                var button: NSButton?
                try await MergeConflictInspectionVerification.wait {
                    window.contentView?.layoutSubtreeIfNeeded()
                    guard model.nativeEditorReady else { return false }
                    button = MergeConflictInspectionVerification.descendants(window.contentView, NSButton.self).first {
                        $0.accessibilityLabel() == "\(label), chunk \(chunkNumber)" &&
                            $0.window === window && $0.isEnabled && $0.state == (included ? .on : .off)
                    }
                    return button != nil
                }
                guard let button else { throw MergeConflictInspectionVerification.Failure(description: "Source button unavailable for \(label)") }
                button.performClick(nil)
                return button
            }
            _ = try await clickSource("Base")
            try await MergeConflictInspectionVerification.wait { model.resultPresentation.selectedInputs(for: chunk) == [.base] }
            try MergeConflictInspectionVerification.require(model.result.contains("refreshInterval = 30") && !model.result.contains("<<<<<<<"), "Middle Base button did not restore the common text")
            model.undo()
            try await MergeConflictInspectionVerification.wait { model.resultPresentation == initial && model.nativeEditorReady }
            let button = try await clickSource("Theirs")
            try await MergeConflictInspectionVerification.wait {model.resultPresentation != initial}
            try MergeConflictInspectionVerification.require(model.result.contains("refreshInterval = 60") && !model.result.contains("<<<<<<<"),"Theirs chunk not applied")
            let selectedIndex=model.p4SelectedChunk
            model.p4SelectedChunk = -1
            try MergeConflictInspectionVerification.require(model.p4NavigationTarget(1,conflictsOnly:true) == nil,"Resolved conflict remains in conflict navigation")
            try MergeConflictInspectionVerification.require(model.p4NavigationTarget(1) != nil,"Resolved differences disappeared from change navigation")
            model.p4SelectedChunk=selectedIndex
            let chosen=model.resultPresentation
            button.performClick(nil)
            try MergeConflictInspectionVerification.require(model.resultPresentation==chosen,"Stale source-button receipt mutated a newer result")
            _ = try await clickSource("Theirs", included: true)
            try await MergeConflictInspectionVerification.wait {model.resultPresentation.selectedInputs(for:chunk).isEmpty && model.nativeEditorReady}
            try MergeConflictInspectionVerification.require(!model.result.contains("refreshInterval = 60") && !model.result.contains("refreshInterval = 15"),"Excluded candidate text remained in result")
            window.contentView?.layoutSubtreeIfNeeded()
            try await requireLineAlignment()
            if CommandLine.arguments.count>2 {try await MergeConflictInspectionVerification.capture(window,directory:URL(fileURLWithPath:CommandLine.arguments[2]).appendingPathComponent("none-selected"))}
            model.undo()
            try await MergeConflictInspectionVerification.wait {model.resultPresentation==chosen && model.nativeEditorReady}
            _ = try await clickSource("Yours")
            try await MergeConflictInspectionVerification.wait {model.result.contains("refreshInterval = 15")}
            try MergeConflictInspectionVerification.require(model.result.contains("refreshInterval = 60"),"Combining inputs discarded first source")
            model.undo()
            try await MergeConflictInspectionVerification.wait {model.resultPresentation==chosen}
            model.redo()
            try await MergeConflictInspectionVerification.wait {model.resultPresentation.selectedInputs(for:chunk)==[.theirs,.mine]}
            if let equivalentChunk=model.p4Chunks.first(where:{$0.base.utf8.elementsEqual($0.theirs.utf8) && !$0.base.isEmpty}) {
                let before=model.resultPresentation
                model.p4Toggle(.base,chunk:equivalentChunk,expected:before)
                try await MergeConflictInspectionVerification.wait {model.resultPresentation != before && model.nativeEditorReady}
                let equalButtons=MergeConflictInspectionVerification.descendants(window.contentView,NSButton.self).filter{($0.toolTip ?? "").contains("identical to")}
                try MergeConflictInspectionVerification.require(equalButtons.count>=2,"Equality choices lack accessible source relation")
                model.p4Toggle(.theirs,chunk:equivalentChunk,expected:model.resultPresentation)
                try await MergeConflictInspectionVerification.wait {!model.resultPresentation.selectedInputs(for:equivalentChunk).contains(.base) && !model.resultPresentation.selectedInputs(for:equivalentChunk).contains(.theirs)}
                model.undo();model.undo()
                try await MergeConflictInspectionVerification.wait {model.resultPresentation==before && model.nativeEditorReady}
            }
            model.confirmingQuit=true
            let blocked=model.resultPresentation;model.p4Toggle(.base,chunk:chunk,expected:blocked)
            try MergeConflictInspectionVerification.require(model.resultPresentation==blocked,"Closing owner accepted chunk action")
            model.confirmingQuit=false
            model.p4UseFile(.base)
            try await MergeConflictInspectionVerification.wait {model.result==a}
            model.undo()
            try await MergeConflictInspectionVerification.wait {model.resultPresentation.selectedInputs(for:chunk)==[.theirs,.mine]}
            // Result editing remains the real undoable editor, including selections.
            result.setSelectedRange(NSRange(location:0,length:0));result.insertText("// reviewed\n",replacementRange:NSRange(location:0,length:0))
            try await MergeConflictInspectionVerification.wait {model.result.hasPrefix("// reviewed")}
            model.undo()
            try await MergeConflictInspectionVerification.wait {!model.result.hasPrefix("// reviewed")}
            let retained=model.result
            prefs.set(false,forKey:"TurtleGit.Comparison.CurvedInterface")
            try await MergeConflictInspectionVerification.wait {MergeConflictInspectionVerification.descendants(window.contentView,CurvedDiffConnectionView.self).isEmpty}
            try MergeConflictInspectionVerification.require(model.result==retained && window.attachedSheet==nil,"Classic switch reloaded or changed result")
            prefs.set(true,forKey:"TurtleGit.Comparison.CurvedInterface")
            try await MergeConflictInspectionVerification.wait {MergeConflictInspectionVerification.descendants(window.contentView,CurvedDiffConnectionView.self).count==2 && model.nativeEditorReady}
            if CommandLine.arguments.count>2 {
                try await MergeConflictInspectionVerification.capture(window,directory:URL(fileURLWithPath:CommandLine.arguments[2]))
            }
            model.p4UseFile(.theirs)
            try await MergeConflictInspectionVerification.wait {model.result==b}
            model.save(markResolved:false)
            MergeConflictInspectionVerification.diagnostics={"save busy=\(model.busy) dirty=\(model.dirty) error=\(model.error ?? "none") sheet=\(String(describing:window.attachedSheet))"}
            try await MergeConflictInspectionVerification.wait {!model.busy && !model.dirty}
            MergeConflictInspectionVerification.diagnostics={""}
            try MergeConflictInspectionVerification.require(try String(contentsOf:output,encoding:.utf8)==b,"Chosen result was not saved to output")
            try MergeConflictInspectionVerification.require(try String(contentsOf:base,encoding:.utf8)==a && String(contentsOf:theirs,encoding:.utf8)==b && String(contentsOf:mine,encoding:.utf8)==c,"Input file changed")
            owner.close()
            try await MergeConflictInspectionVerification.wait {!model.mergeToolHasPendingWork}
            try MergeConflictInspectionVerification.require(!window.isVisible && window.attachedSheet==nil,"Owned window survived close")
            print("PASS P4Merge layout: raw sources, bottom result, unequal curved bands, inline source toggles, combined order, undo/redo, stale/closing gates, manual edit, classic switch, save and cleanup")
        } catch {
            owner.close();NSApp.windows.forEach{window in if let sheet=window.attachedSheet{window.endSheet(sheet,returnCode:.abort);sheet.close()};window.close()}
            try? await MergeConflictInspectionVerification.wait {!model.mergeToolHasPendingWork}
            throw error
        }
    }

    @MainActor private static func verifyTwoFileEditor(folder: URL, preferences: UserDefaults) async throws {
        typealias Check = MergeConflictInspectionVerification
        let left = folder.appendingPathComponent("Before.swift"), right = folder.appendingPathComponent("Working.swift")
        let shared = (1...72).map { "// Common line \($0)\n" }.joined()
        let originalLeft = "let value = 1\n" + shared + "let final = true\n"
        let originalRight = "let value = 2\n" + shared + "let final = false\n"
        try Data(originalLeft.utf8).write(to: left)
        try Data(originalRight.utf8).write(to: right)
        let owner = FileComparisonWindowController(comparison: try WorkingFileComparison(base: left, destination: right), permissions: [], preferences: preferences)
        let model = owner.model, window = owner.window!
        model.saveFolderAccess.requireScope = false
        window.setContentSize(NSSize(width: 1120, height: 760))
        window.alphaValue = 0; window.setFrameOrigin(NSPoint(x: -20000, y: -20000)); window.orderFront(nil)
        defer { owner.close() }
        model.load()

        func panes(base: Bool) async throws -> (NSScrollView, NSTextView) {
            Check.diagnostics = {
                let sources = model.comparisonSourceEditors(), editors = model.connectionEditors()
                @MainActor func describe(_ pane: NSScrollView?) -> String {
                    guard let pane else { return "missing" }
                    return "\(pane.convert(pane.bounds, to: nil)), editable=\((pane.documentView as? NSTextView)?.isEditable == true)"
                }
                return "document=\(model.document != nil), busy=\(model.busy), error=\(model.error ?? "none"), selected=\(String(describing: model.separateEditorBase)), top=\(describe(sources.0)) / \(describe(sources.1)), editor=\(describe(base ? editors.0 : editors.1))"
            }
            defer { Check.diagnostics = { "" } }
            try await Check.wait {
                window.contentView?.layoutSubtreeIfNeeded()
                let (left, right) = model.comparisonSourceEditors()
                let registered = model.connectionEditors(), bottom = base ? registered.0 : registered.1
                guard !model.busy, !model.filtering, model.error == nil, model.separateEditorBase == base,
                      let left, let right, let bottom, let editor = bottom.documentView as? NSTextView,
                      model.ownsEditor(bottom, base: base), bottom.window === window,
                      left !== bottom, right !== bottom, left.bounds.height > 70, right.bounds.height > 70,
                      bottom.bounds.height > 65 else { return false }
                let position = bottom.convert(bottom.bounds, to: nil)
                return position.maxY < left.convert(left.bounds, to: nil).minY &&
                    position.maxY < right.convert(right.bounds, to: nil).minY && editor.isEditable
            }
            let (left, right) = model.connectionEditors()
            let bottom = (base ? left : right)!
            return (bottom, bottom.documentView as! NSTextView)
        }

        let board = NSPasteboard(name: .init("TurtleGit.P4Layout.\(UUID().uuidString)"))
        defer { board.releaseGlobally() }
        func transferOtherBlock(intoLeft: Bool, needle: String, expected: String) async throws {
            let (_, editor) = try await panes(base: intoLeft)
            guard let input = editor as? MergePaneInputTextView,
                  let block = editor as? MergeBlockSelecting,
                  let provider = editor as? ComparisonContextMenuProviding else {
                throw Check.Failure(description: "Bottom editor does not provide comparison commands")
            }
            try await Check.wait { input.paneInputAllowed && model.canTransfer(toBase: intoLeft) }
            let range = (editor.string as NSString).range(of: needle)
            try Check.require(range.location != NSNotFound, "Changed line missing from bottom editor")
            editor.setSelectedRange(NSRange(location: range.location, length: 0))
            block.selectContextBlock(at: range.location)
            let menu = provider.comparisonContextMenu(defaults: preferences, pasteboard: board)
            let title = intoLeft ? "Use right block" : "Use other block"
            guard let item = menu.items.first(where: { $0.title == title }), item.isEnabled, let action = item.action else {
                throw Check.Failure(description: "Bottom editor could not choose the other block: \(title)")
            }
            try Check.require(NSApp.sendAction(action, to: item.target, from: item), "Block transfer did not dispatch")
            try await Check.wait { model.draftText(base: intoLeft) == expected && model.canUndo }
        }

        func gutterButton(intoLeft: Bool, needle: String) async throws -> NSButton {
            let (_, editor) = try await panes(base: intoLeft)
            let range = (editor.string as NSString).range(of: needle)
            try Check.require(range.location != NSNotFound, "Gutter test row missing from bottom editor")
            editor.scrollRangeToVisible(range)
            let title = intoLeft ? "Use right block" : "Use left block"
            var matched: NSButton?
            try await Check.wait {
                window.contentView?.layoutSubtreeIfNeeded()
                guard let manager = editor.layoutManager else { return false }
                let glyph = manager.glyphIndexForCharacter(at: range.location)
                let row = manager.lineFragmentUsedRect(forGlyphAt: glyph, effectiveRange: nil)
                let center = editor.convert(NSPoint(x: row.midX, y: row.midY + editor.textContainerOrigin.y), to: nil).y
                matched = Check.descendants(window.contentView, NSButton.self).first {
                    $0.toolTip == title && $0.isEnabled && abs($0.convert($0.bounds, to: nil).midY - center) < 1
                }
                return matched != nil
            }
            guard let matched else { throw Check.Failure(description: "No gutter button aligned to edit row") }
            return matched
        }

        let rightChoice = try await gutterButton(intoLeft: false, needle: "let final = false")
        let rightWithLastChange = originalRight.replacingOccurrences(of: "final = false", with: "final = true")
        rightChoice.performClick(nil)
        try await Check.wait { model.draftText(base: false) == rightWithLastChange && model.canUndo }
        try Check.require(model.draftText(base: true) == originalLeft, "Right gutter wrote to the upper source")
        model.undo()
        try await Check.wait { model.draftText(base: false) == originalRight }
        model.redo()
        try await Check.wait { model.draftText(base: false) == rightWithLastChange }
        model.undo()
        try await Check.wait { model.draftText(base: false) == originalRight }
        rightChoice.performClick(nil)
        try Check.require(model.draftText(base: false) == originalRight, "A gutter button survived replacement of its alignment")

        try await transferOtherBlock(intoLeft: false, needle: "value = 2", expected: originalRight.replacingOccurrences(of: "value = 2", with: "value = 1"))
        model.undo()
        try await Check.wait { model.draftText(base: false) == originalRight }
        model.setSeparateEditor(true)
        let leftChoice = try await gutterButton(intoLeft: true, needle: "let value = 1")
        let leftWithFirstChange = originalLeft.replacingOccurrences(of: "value = 1", with: "value = 2")
        leftChoice.performClick(nil)
        try await Check.wait { model.draftText(base: true) == leftWithFirstChange && model.canUndo }
        model.undo()
        try await Check.wait { model.draftText(base: true) == originalLeft }
        try await transferOtherBlock(intoLeft: true, needle: "value = 1", expected: leftWithFirstChange)
        model.undo()
        try await Check.wait { model.draftText(base: true) == originalLeft }
        model.setSeparateEditor(false)
        let (_, rightEditor) = try await panes(base: false)
        let (leftSource, rightSource) = model.comparisonSourceEditors()
        try Check.require([leftSource, rightSource].allSatisfy { ($0?.documentView as? NSTextView)?.isEditable == false }, "A top diff pane accepted editing")
        try Check.require((rightSource?.documentView as? NSTextView)?.string.contains("value = 2") == true, "The top right pane lost the right file")
        try Check.require(window.makeFirstResponder(rightEditor), "Bottom editor did not accept focus")
        let insertion = "// draft\n"
        rightEditor.insertText(insertion, replacementRange: NSRange(location: 0, length: 0))
        try await Check.wait { model.draftText(base: false) == insertion + originalRight && model.canUndo }
        model.undo()
        try await Check.wait { model.draftText(base: false) == originalRight && model.canRedo }
        model.redo()
        try await Check.wait { model.draftText(base: false) == insertion + originalRight }
        model.setSeparateEditor(nil)
        try await Check.wait { model.separateEditorBase == nil && model.connectionEditors().1?.documentView !== rightEditor }
        try Check.require(model.dirty && model.draftText(base: false) == insertion + originalRight, "Hide editor discarded the draft")
        try Check.require(Check.descendants(window.contentView, NSButton.self).allSatisfy {
            $0.toolTip != "Use left block" && $0.toolTip != "Use right block"
        }, "Block buttons remained after hiding the separate editor")
        try Check.require(try Data(contentsOf: right) == Data(originalRight.utf8), "An unsaved draft wrote to disk")
        model.setSeparateEditor(false)
        _ = try await panes(base: false)
        // A click in the upper, opposite source must not redirect Save.
        model.activatePane(base: true)
        model.save()
        try await Check.wait { !model.busy && !model.dirty && model.error == nil }
        try Check.require(try Data(contentsOf: left) == Data(originalLeft.utf8) && Data(contentsOf: right) == Data((insertion + originalRight).utf8), "Save wrote to the wrong side or lost the draft")

        model.setSeparateEditor(true)
        _ = try await panes(base: true)
        model.configureMergeToolReadOnly(true)
        try await Check.wait { model.separateEditorBase == nil && model.connectionEditors().0?.documentView != nil && model.connectionEditors().1?.documentView != nil }
        model.setSeparateEditor(false)
        try Check.require(model.separateEditorBase == nil, "Read-only comparison opened an editable pane")
        owner.close()
        try await Check.wait { !model.mergeToolHasPendingWork && !window.isVisible && window.attachedSheet == nil }
        print("PASS P4Merge two-file comparison: editable pane below both sources, row-aligned native block buttons and context transfer in both directions, scrolling, stale-button refusal, undo and redo, hide and reopen, save target, read-only gate and cleanup")
    }
}
