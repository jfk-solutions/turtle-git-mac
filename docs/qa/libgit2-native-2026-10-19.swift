// SPDX-License-Identifier: GPL-2.0-or-later
import AppKit
import QuartzCore
import ObjectiveC
import TurtleGitCore

private actor RemoteExportGate{
    private(set) var waiting=false
    private(set) var pauses=0
    private var continuation:CheckedContinuation<Void,Never>?
    private var released=false
    func pause()async{pauses+=1;guard !released else{return};waiting=true;await withCheckedContinuation{continuation=$0}}
    func release(){released=true;continuation?.resume();continuation=nil}
}
@main struct GitLibGit2NativeVerification{
    struct Failure:Error{let message:String}
    static func require(_ value:Bool,_ message:String)throws{if !value{throw Failure(message:message)}}
    static func classOrigin(_ object:AnyObject?)->String {
        guard let object,let kind=object_getClass(object) else{return "nil"}
        let image=class_getImageName(kind).map{URL(fileURLWithPath:String(cString:$0)).lastPathComponent} ?? "unknown"
        let bundle=Bundle(for:kind).bundleURL.lastPathComponent
        return String((String(describing:type(of:object))+"@"+image+"["+bundle+"]").prefix(240))
    }
    @MainActor static func ownershipState()->String {
        let windows=NSApp.windows.sorted{$0.windowNumber<$1.windowNumber}.prefix(40).map {window in
            "\(type(of:window))#\(window.windowNumber){visible=\(window.isVisible),parent=\(window.sheetParent?.windowNumber ?? -1),sheet=\(window.attachedSheet?.windowNumber ?? -1),delegate=\(window.delegate.map{String(describing:type(of:$0))} ?? "nil")}"
        }.joined(separator:";")
        // Runtime/framework identities only: never capture window titles,
        // document paths, text values or first-responder contents.
        let visible=NSApp.windows.filter{$0.isVisible}.sorted{$0.windowNumber<$1.windowNumber}.prefix(8).map{window in
            "#\(window.windowNumber){window=\(classOrigin(window)),content=\(classOrigin(window.contentView)),responder=\(classOrigin(window.firstResponder)),children=\((window.childWindows ?? []).prefix(8).map{$0.windowNumber})}"
        }.joined(separator:";")
        return "clone=\(CloneProgressWindowModel.activeOperations),fetch=\(FetchProgressWindowModel.activeOperations),windows=\(NSApp.windows.count):[\(windows)],visibleOrigins:[\(visible)]"
    }
    @MainActor static func cancelPanel(_ panel:NSSavePanel) {
        print("Libgit2 native panel Cancel scheduled: panel=\(panel.windowNumber); "+ownershipState());fflush(stdout)
        DispatchQueue.main.async {
            print("Libgit2 native panel Cancel entered: panel=\(panel.windowNumber); "+ownershipState());fflush(stdout)
            panel.cancel(nil)
            print("Libgit2 native panel Cancel returned: panel=\(panel.windowNumber); "+ownershipState());fflush(stdout)
        }
    }
    @MainActor static func drained()->Bool {CloneProgressWindowModel.activeOperations==0 && FetchProgressWindowModel.activeOperations==0 && NSApp.windows.allSatisfy{!$0.isVisible && $0.attachedSheet==nil && $0.sheetParent==nil}}
    @MainActor static func wait(_ message:String,_ ready:()->Bool)async throws{for _ in 0..<3000{if ready(){return};try await Task.sleep(nanoseconds:10_000_000)};throw Failure(message:"Timeout: "+message+"; "+ownershipState())}
    @MainActor static func capture(_ controller:NSWindowController,name:String)async throws{
        guard let directory=ProcessInfo.processInfo.environment["TURTLEGIT_LIBGIT2_CAPTURE"],let window=controller.window,let content=window.contentView else{return}
        let folder=URL(fileURLWithPath:directory);try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true)
        let original=window.appearance;defer{window.appearance=original}
        func invalidate(_ view:NSView){view.needsLayout=true;view.needsDisplay=true;view.layer?.setNeedsDisplay();view.subviews.forEach(invalidate)}
        for (nameOfAppearance,suffix) in [(NSAppearance.Name.aqua,"light"),(.darkAqua,"dark")]{
            guard let appearance=NSAppearance(named:nameOfAppearance) else{continue}
            window.appearance=appearance;invalidate(content)
            // Let actual AppKit controls replace appearance-dependent cached
            // layers before caching their native drawing offscreen.
            await Task.yield();try await Task.sleep(nanoseconds:120_000_000)
            invalidate(content);content.layoutSubtreeIfNeeded();content.displayIfNeeded();CATransaction.flush();await Task.yield()
            guard let bitmap=content.bitmapImageRepForCachingDisplay(in:content.bounds) else{print("Optional native content capture unavailable: \(name)-\(suffix)");continue}
            var opaque:CGImage?
            appearance.performAsCurrentDrawingAppearance{
                content.cacheDisplay(in:content.bounds,to:bitmap)
                guard let source=bitmap.cgImage,let space=CGColorSpace(name:CGColorSpace.sRGB),let context=CGContext(data:nil,width:source.width,height:source.height,bitsPerComponent:8,bytesPerRow:source.width*4,space:space,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue) else{return}
                let background=NSColor.windowBackgroundColor.usingColorSpace(.sRGB) ?? .windowBackgroundColor
                context.setFillColor(background.cgColor);context.fill(CGRect(x:0,y:0,width:source.width,height:source.height))
                context.interpolationQuality = .none;context.draw(source,in:CGRect(x:0,y:0,width:source.width,height:source.height));opaque=context.makeImage()
            }
            guard let opaque,let png=NSBitmapImageRep(cgImage:opaque).representation(using:.png,properties:[:]) else{print("Optional native content encoding unavailable: \(name)-\(suffix)");continue}
            try png.write(to:folder.appendingPathComponent(name+"-"+suffix+".png"))
        }
    }
    @MainActor static func main()async throws{
        let root=URL(fileURLWithPath:CommandLine.arguments[1]),git=URL(fileURLWithPath:CommandLine.arguments[2]),helper=URL(fileURLWithPath:CommandLine.arguments[3])
        let mode=CommandLine.arguments.count>4 ? CommandLine.arguments[4]:"backend-prompts"
        switch mode {
        case "native-cancel": try await nativeExportCancellation(root:root)
        case "backend-prompts":
            try await backend(root:root,git:git,helper:helper)
            try await prompts(root:root)
        default: throw Failure(message:"Unknown libgit2 receiver mode: "+mode)
        }
        try await wait("Owned libgit2 native work survived in "+mode){drained()}
        if mode=="backend-prompts" {
            print("PASS libgit2 native family: private backend snapshots/default CLI/actual local clone+fetch; isolated combined Git credentials; source certificate default Cancel, fingerprints, read-only native inspector; injected accepted export with duplicate replies, parent cancellation/reject and actual drain. Native export Cancel has its separate owned receiver. No public remote, Keychain or system trust changes.")
        }
        print("PASS libgit2 native mode: "+mode)
    }
    /// A real Save-panel cancellation owns a separate process and callback chain.
    /// Do not mix its retained view-service lifetime with the injected chooser.
    /// Exact identities below are diagnostic evidence, not class-based ownership.
    @MainActor static func nativeExportCancellation(root:URL)async throws {
        let der=try Data(contentsOf:URL(fileURLWithPath:ProcessInfo.processInfo.environment["TURTLEGIT_CERTIFICATE_FIXTURE"]!))
        let details=try GitCertificateDetails(base64DER:der.base64EncodedString())
        let board=NSPasteboard(name:.init("TurtleGit.Libgit2.NativeCancel."+UUID().uuidString));defer{board.releaseGlobally()}
        let prompt=GitSVNAuthenticationPrompt(kind:.trust,realm:"https://localhost:8443/native-cancel.git",maySave:false,failures:8,hostname:"localhost",issuer:"CN=Private fixture issuer",fingerprint:details.sha256,certificate:der.base64EncodedString())
        var decisions=[GitSVNAuthenticationResponse?]()
        let review=GitSVNPromptWindowController(prompt:prompt,transportName:"Git"){decisions.append($0)}
        review.makeCertificateViewer={GitCertificateDetailsWindowController(details:$0,pasteboard:board)}
        review.window!.alphaValue=0;review.window!.setFrameOrigin(.init(x:-20000,y:-20000));review.showWindow(nil)
        defer{if !review.finished {review.close()}}
        review.remoteOpenButton!.performClick(nil)
        try await wait("Native Cancel inspector was not attached"){review.certificateViewer?.window?.sheetParent===review.window}
        let inspector=review.certificateViewer!,target=root.appendingPathComponent("cancelled-certificate.pem"),gate=RemoteExportGate()
        var panel:NSSavePanel?,reply:((NSApplication.ModalResponse)->Void)?
        weak var content:NSView?
        var responses=[NSApplication.ModalResponse](),panelNumber = -1,contentIdentity="nil",parentNumber = -1
        func lineage(_ phase:String) {
            let matches=NSApp.windows.sorted{$0.windowNumber<$1.windowNumber}.prefix(16).map{window in
                let exactContent=content.map{known in window.contentView.map{root in views(root).contains{$0 === known}} ?? false} ?? false
                return "#\(window.windowNumber){samePanel=\(window === panel),containsOriginalContent=\(exactContent),sheetParent=\(window.sheetParent?.windowNumber ?? -1),attachedSheet=\(window.attachedSheet?.windowNumber ?? -1)}"
            }.joined(separator:";")
            print("Libgit2 native Cancel lineage: phase=\(phase),panel=\(panelNumber),content=\(contentIdentity),parent=\(parentNumber),responses=\(responses.map{$0.rawValue});[\(matches)]; "+ownershipState());fflush(stdout)
        }
        func releasePanelReferences() {
            inspector.presentExport=nil;reply=nil
            panel?.orderOut(nil);panel?.close();panel=nil
        }
        defer{releasePanelReferences();if !inspector.retired {inspector.close()}}
        inspector.format.selectItem(at:1);inspector.exportDestination={_ in target}
        inspector.writeExport={bytes,url in await gate.pause();try bytes.write(to:url,options:.atomic)}
        inspector.presentExport={value,parent,answer in
            panel=value;reply=answer;content=value.contentView
            panelNumber=value.windowNumber;parentNumber=parent.windowNumber
            contentIdentity=content.map{String(describing:ObjectIdentifier($0))} ?? "nil"
            value.alphaValue=0;value.setFrameOrigin(.init(x:-20000,y:-20000))
            value.directoryURL=target.deletingLastPathComponent();value.nameFieldStringValue=target.lastPathComponent
            value.beginSheetModal(for:parent){response in
                responses.append(response);lineage("native-completion")
                answer(response)
            }
            lineage("presented")
        }
        do {
            inspector.exportButton.performClick(nil)
            try await wait("Native cancel export sheet missing"){panel?.sheetParent===inspector.window && reply != nil}
            try require(panel?.sheetParent?.windowNumber==parentNumber && inspector.window?.attachedSheet===panel,"Native Cancel panel lost its exact presenting owner")
            content=panel?.contentView
            contentIdentity=content.map{String(describing:ObjectIdentifier($0))} ?? "nil"
            lineage("before-cancel");cancelPanel(panel!)
            try await wait("Native export Cancel did not complete and release its owner") {
                responses == [.cancel] && inspector.window!.attachedSheet==nil && !inspector.exporting && inspector.exportButton.isEnabled
            }
            lineage("after-completion")
            try require(!FileManager.default.fileExists(atPath:target.path),"Cancelled native export created certificate bytes")
            reply?(.OK);reply?(.cancel)
            try require(!inspector.exporting && !FileManager.default.fileExists(atPath:target.path),"Late cancelled-panel reply started an export")
            try require(await gate.pauses==0,"Native Cancel admitted an export writer")
            releasePanelReferences();lineage("after-panel-reference-release")
            review.abort();review.trustTemporary()
            try await wait("Native Cancel certificate parent did not retire once") {
                decisions.count==1 && review.window?.isVisible==false && inspector.window?.sheetParent==nil && !inspector.exporting
            }
            try require(decisions[0]?.decision == .reject && decisions[0]?.save==false,"Native Cancel changed certificate trust")
            if !inspector.retired {inspector.close()};lineage("before-global-drain")
        } catch {
            if let panel,panel.sheetParent != nil || panel.isVisible {
                cancelPanel(panel)
                do {try await wait("Failed native Cancel completion did not drain"){responses.count==1 && panel.sheetParent==nil}}
                catch {lineage("failure-native-completion-not-drained")}
            }
            reply?(.cancel);await gate.release();releasePanelReferences()
            if !review.finished {review.close()};if !inspector.retired {inspector.close()}
            throw error
        }
    }
    @MainActor static func backend(root:URL,git:URL,helper:URL)async throws{
        let suite="TurtleGit.Libgit2.Native."+UUID().uuidString,prefs=UserDefaults(suiteName:suite)!
        defer{prefs.removePersistentDomain(forName:suite)}
        let source=root.appendingPathComponent("source"),repository=GitRepository(root:source,executable:git)
        try FileManager.default.createDirectory(at:source,withIntermediateDirectories:true)
        _=try await repository.run(["init","-b","main"])
        for (key,value) in [("user.name","Native Git fixture"),("user.email","native@example.invalid"),("commit.gpgsign","false"),("core.hooksPath","/dev/null")]{_=try await repository.run(["config",key,value])}
        try Data("first\n".utf8).write(to:source.appendingPathComponent("file"));try await repository.stage(["file"]);_=try await repository.commit(message:"first")
        let defaults=GitLibGit2Configuration.load(from:prefs,helperURL:helper)
        try require(defaults.enabled && defaults.mask==GitLibGit2Configuration.defaultMask && !defaults.requests(.clone) && !defaults.requests(.fetch),"Source default backend mask changed")
        let grant=RepositoryAccessLease(url:root)
        var options=CloneOptions();options.source=source.path
        let cli=CloneProgressWindowModel(options:options,destination:root.appendingPathComponent("cli"),executable:git,destinationAccess:grant,sourceAccess:nil,keyAccess:nil,preferences:prefs)
        try require(!cli.backend.requests(.clone),"Native Clone ignores private source-default backend")
        prefs.set(true,forKey:"UseLibgit2");prefs.set(6,forKey:"UseLibgit2_mask")
        let selected=GitLibGit2Configuration.load(from:prefs,helperURL:helper)
        let native=CloneProgressWindowModel(options:options,destination:root.appendingPathComponent("native"),executable:git,destinationAccess:grant,sourceAccess:nil,keyAccess:nil,preferences:prefs,backend:selected)
        prefs.set(false,forKey:"UseLibgit2");prefs.set(0,forKey:"UseLibgit2_mask")
        try require(native.backend.requests(.clone) && native.backend.requests(.fetch),"New preferences replaced accepted native backend")
        await cli.run();await native.run()
        try require(cli.success && native.success && !cli.hasPendingWork && !native.hasPendingWork,"Actual native CLI/libgit2 clone failed")
        let cloned=GitRepository(root:root.appendingPathComponent("native"),executable:git)
        try Data("second\n".utf8).write(to:source.appendingPathComponent("file"));try await repository.stage(["file"]);_=try await repository.commit(message:"second")
        let tip=try await repository.run(["rev-parse","HEAD"]).stdout
        var fetch=FetchOptions();fetch.remote="origin"
        let progress=FetchProgressWindowModel(repository:cloned,access:grant,options:fetch,preferences:prefs,backend:selected)
        try require(progress.backend.requests(.fetch),"Fetch lost accepted backend snapshot")
        await progress.run();try require(progress.success,"Actual native selected libgit2 fetch failed")
        let fetched=try await cloned.run(["rev-parse","refs/remotes/origin/main"]).stdout
        try require(fetched==tip,"Native Fetch did not update actual tracking ref")
        cli.invalidate();native.invalidate();progress.invalidate()
    }
    @MainActor static func views(_ root:NSView)->[NSView]{[root]+root.subviews.flatMap(views)}
    @MainActor static func credentialGrid(_ owner:GitSVNPromptWindowController)->NSGridView? {
        guard let content=owner.window?.contentView else{return nil}
        for view in views(content) {
            guard let grid=view as? NSGridView,grid.numberOfRows==2,grid.numberOfColumns==2 else{continue}
            let user=grid.cell(atColumnIndex:1,rowIndex:0).contentView
            let password=grid.cell(atColumnIndex:1,rowIndex:1).contentView
            if user === owner.username,password === owner.password{return grid}
        }
        return nil
    }
    @MainActor static func key(_ owner:NSWindowController,_ character:String,_ code:UInt16)->NSEvent{
        NSEvent.keyEvent(with:.keyDown,location:.zero,modifierFlags:[],timestamp:0,windowNumber:owner.window!.windowNumber,context:nil,characters:character,charactersIgnoringModifiers:character,isARepeat:false,keyCode:code)!
    }
    @MainActor static func prompts(root:URL)async throws{
        var owned=[NSWindowController]()
        var injectedPanels=[NSSavePanel]()
        func retirePanels() {for panel in injectedPanels {panel.orderOut(nil);panel.close()}}
        defer {retirePanels()}
        func own<T:NSWindowController>(_ value:T)->T {owned.append(value);return value}
        defer {for controller in owned.reversed(){controller.close()}}
        let credentials=GitSVNAuthenticationPrompt(kind:.credentials,realm:"https://fixture-user:private-secret@localhost:8443/private.git?token=private-query#private-fragment",username:"fixture-user",maySave:false)
        let encoded=try GitRemoteAuthenticationPrompt.encoded(credentials)
        try require(try GitRemoteAuthenticationPrompt.decode(encoded,enabled:false)==nil,"Git remote native gate ignored")
        try require(try GitSVNAuthenticationPrompt.decode(encoded,enabled:true)==nil,"Remote protocol leaked into SVN gate")
        try require(try GitRemoteAuthenticationPrompt.decode(encoded,enabled:true)==credentials,"Remote combined schema changed")
        var replies:[GitSVNAuthenticationResponse?]=[]
        let owner=own(GitSVNPromptWindowController(prompt:credentials,icon:MenuIcon.turtle.image(size:32),transportName:"Git"){replies.append($0)})
        owner.window!.alphaValue=0;owner.showWindow(nil)
        defer{owner.close()}
        try require(owner.window!.title=="Password - https://fixture-user@localhost:8443/private.git" && owner.username.stringValue=="fixture-user" && owner.save.superview==nil && credentialGrid(owner) != nil && owner.window?.initialFirstResponder===owner.password,"Git credentials source title/aligned rows/focus/no persistence missing")
        owner.window?.makeFirstResponder(owner.password)
        guard let secureEditor=owner.password.currentEditor() as? NSTextView else{throw Failure(message:"Native secure editor did not receive initial password focus")}
        let maximum=String(repeating:"a",count:253)+"😀",oversized=maximum+"b"
        try require(maximum.utf16.count==255 && owner.password.formatter?.isPartialStringValid(maximum,newEditingString:nil,errorDescription:nil)==true && owner.password.formatter?.isPartialStringValid(oversized,newEditingString:nil,errorDescription:nil)==false,"Source secure UTF16 limit split a surrogate pair or accepted oversized paste")
        secureEditor.insertText(maximum,replacementRange:NSRange(location:0,length:(secureEditor.string as NSString).length))
        try await Task.yield()
        try require(secureEditor.string==maximum,"Native secure edit rejected valid 255UTF16 Unicode text")
        secureEditor.insertText("b",replacementRange:NSRange(location:(secureEditor.string as NSString).length,length:0))
        try await Task.yield()
        try require(secureEditor.string==maximum,"Native secure edit accepted more than 255UTF16 units")
        // A programmatic value cannot bypass the same submit boundary.
        secureEditor.string=oversized;owner.password.stringValue=oversized;owner.submit()
        try require(!owner.finished && replies.isEmpty && !owner.errorLabel.stringValue.isEmpty && owner.password.currentEditor() != nil,"Oversized programmatic password was silently truncated/accepted")
        secureEditor.insertText("fixture-password",replacementRange:NSRange(location:0,length:(secureEditor.string as NSString).length));owner.password.stringValue="fixture-password"
        try await capture(owner,name:"git-transport-credentials")
        try require(owner.remoteAcceptButton?.cell as? NSButtonCell === owner.window?.defaultButtonCell && owner.remoteAcceptButton?.performKeyEquivalent(with:key(owner,"\r",36))==true,"Native Return did not activate credential default OK")
        owner.submit()
        try await wait("Combined credentials did not close/answer once"){replies.count==1 && owner.window?.isVisible==false}
        try require(replies[0]?.username=="fixture-user" && replies[0]?.password=="fixture-password" && replies[0]?.save==false && owner.password.stringValue.isEmpty && secureEditor.string.isEmpty,"Combined response/live secure-editor clearing failed")
        // Both callback negotiation states keep the pinned combined form: with
        // no URL username focus Username, then permit a genuinely blank password.
        let empty=own(GitSVNPromptWindowController(prompt:.init(kind:.credentials,realm:"https://localhost/repo.git"),transportName:"Git"){replies.append($0)})
        empty.window?.alphaValue=0;empty.showWindow(nil);defer{empty.close()}
        try require(empty.window?.initialFirstResponder===empty.username && credentialGrid(empty) != nil && empty.save.superview==nil,"No-hint negotiation lost source combined form/username focus")
        empty.password.stringValue="retain-on-invalid-user";empty.submit()
        try require(!empty.finished && replies.count==1 && empty.errorLabel.stringValue=="This field is required and must not be empty." && empty.username.currentEditor() != nil && empty.password.stringValue=="retain-on-invalid-user","Missing username closed form, cleared password or failed to re-focus")
        let unicode="é-e\u{301}-雪";empty.username.currentEditor()?.string=unicode;empty.username.stringValue=unicode;empty.window?.makeFirstResponder(empty.password);empty.password.currentEditor()?.string="";empty.password.stringValue=""
        empty.remoteAcceptButton?.performClick(nil);try await wait("Unicode/blank-password credential reply missing"){replies.count==2}
        try require(replies[1]?.username?.utf8.elementsEqual(unicode.utf8)==true && replies[1]?.password=="" && empty.password.stringValue.isEmpty,"Unicode username/blank password changed")
        let cancelled=own(GitSVNPromptWindowController(prompt:credentials,transportName:"Git"){replies.append($0)})
        cancelled.window?.alphaValue=0;cancelled.showWindow(nil);cancelled.window?.makeFirstResponder(cancelled.password)
        guard let cancelledEditor=cancelled.password.currentEditor() as? NSTextView else{throw Failure(message:"Cancel secure editor missing")}
        cancelledEditor.string="cancelled-private-secret";cancelled.password.stringValue=cancelledEditor.string
        try require(cancelled.window!.performKeyEquivalent(with:key(cancelled,"\u{1b}",53)),"Native Escape was not handled")
        cancelled.abort();try await wait("Escape did not close and answer once"){replies.count==3}
        try require(replies[2]==nil && cancelled.password.stringValue.isEmpty && cancelledEditor.string.isEmpty,"Escape retained live secure editor or sent credentials")
        let forced=own(GitSVNPromptWindowController(prompt:credentials,transportName:"Git"){replies.append($0)})
        forced.window?.alphaValue=0;forced.showWindow(nil);forced.window?.makeFirstResponder(forced.password);let forcedEditor=forced.password.currentEditor();forcedEditor?.string="forced-secret";forced.password.stringValue="forced-secret";forced.close()
        try await wait("Forced credential close did not answer once"){replies.count==4}
        try require(replies[3]==nil && forced.password.stringValue.isEmpty && forcedEditor?.string.isEmpty != false,"Forced close retained secure editor")
        let svn=own(GitSVNPromptWindowController(prompt:.init(kind:.username,realm:"Legacy SVN realm",maySave:true)){_ in})
        svn.window?.alphaValue=0;svn.showWindow(nil);try require(svn.window?.title=="SVN Authentication" && svn.save.superview != nil && svn.password.superview==nil,"Git layout changed legacy SVN username-only form");svn.abort()
        let der=try Data(contentsOf:URL(fileURLWithPath:ProcessInfo.processInfo.environment["TURTLEGIT_CERTIFICATE_FIXTURE"]!)),details=try GitCertificateDetails(base64DER:der.base64EncodedString())
        let validationError="The certificate does not match the requested hostname.\nThe issuer is not trusted.",issuer="CN=Private fixture issuer, O=TurtleGit QA"
        let trust=GitSVNAuthenticationPrompt(kind:.trust,realm:"https://localhost:8443/private.git",maySave:false,failures:8,hostname:"localhost",issuer:issuer,fingerprint:details.sha256,certificate:der.base64EncodedString(),validationError:validationError)
        let legacy=GitSVNAuthenticationPrompt(kind:.trust,realm:"https://localhost:8443/private.git",maySave:false,failures:8,hostname:"localhost",issuer:issuer,fingerprint:details.sha256,certificate:der.base64EncodedString())
        let legacyReview=own(GitSVNPromptWindowController(prompt:legacy,transportName:"Git"){_ in})
        let legacyError=views(legacyReview.window!.contentView!).compactMap{$0 as? NSTextField}.first{$0.accessibilityLabel()=="Certificate validation error"}?.stringValue ?? ""
        try require(legacyError.contains(legacy.realm) && legacy.failureDescriptions.allSatisfy{legacyError.contains($0)},"Older Git trust payload lost generic diagnostic fallback")
        legacyReview.abort()
        let board=NSPasteboard(name:.init("TurtleGit.Libgit2.Certificate."+UUID().uuidString));defer{board.releaseGlobally()}
        var trustReplies:[GitSVNAuthenticationResponse?]=[]
        let review=own(GitSVNPromptWindowController(prompt:trust,icon:MenuIcon.originalImage(resource:"certcheck",size:32),transportName:"Git"){trustReplies.append($0)})
        review.makeCertificateViewer={GitCertificateDetailsWindowController(details:$0,pasteboard:board,images:{MenuIcon.originalImage(resource:$0)})}
        review.window!.alphaValue=0;review.window!.appearance=NSAppearance(named:.darkAqua);review.showWindow(nil);defer{review.close()}
        try require(review.remoteCancelButton != nil && review.remoteCancelButton!.cell as? NSButtonCell === review.window!.defaultButtonCell && review.remoteAcceptButton?.title=="Accept certificate" && review.sha1.stringValue==details.sha1,"Source-shaped Git certificate controls/fingerprints missing")
        let fields=views(review.window!.contentView!).compactMap{$0 as? NSTextField}
        try require(fields.first{$0.accessibilityLabel()=="Issuer"}?.stringValue==issuer && fields.first{$0.accessibilityLabel()=="Certificate validation error"}?.stringValue==trust.realm+"\n"+validationError,"Git trust discarded actual diagnostic/authority/issuer")
        try await capture(review,name:"git-transport-certificate")
        review.remoteOpenButton!.performClick(nil)
        try await wait("Actual certificate inspector was not attached"){review.certificateViewer?.window?.sheetParent===review.window}
        let inspector=own(review.certificateViewer!);inspector.copyButton.performClick(nil)
        try require(board.string(forType:.string)==details.fingerprints && (inspector.certificateView.value(forKey:"editable") as? Bool)==false && (inspector.certificateView.value(forKey:"trustDisplayed") as? Bool)==false,"Inspector changed trust or copied different bytes")
        let target=root.appendingPathComponent("certificate.pem"),gate=RemoteExportGate()
        var answer:((NSApplication.ModalResponse)->Void)?
        inspector.format.selectItem(at:1);inspector.exportDestination={_ in target}
        inspector.writeExport={bytes,url in await gate.pause();try bytes.write(to:url,options:.atomic)}
        do {
        // The original accepted-writer oracle uses the existing presenter and
        // destination injection seams. Do not invoke NSSavePanel.ok (which the
        // native panel rejects) or pretend this unpresented choice is native UI.
        inspector.presentExport={panel,_,reply in
            answer=reply;injectedPanels.append(panel)
            panel.alphaValue=0;panel.setFrameOrigin(NSPoint(x:-20000,y:-20000))
            print("Libgit2 injected accepted export choice retained without presentation; "+ownershipState());fflush(stdout)
        }
        inspector.exportButton.performClick(nil)
        try require(injectedPanels.count==1 && injectedPanels[0].sheetParent==nil && !injectedPanels[0].isVisible && inspector.window!.attachedSheet==nil,"Injected accepted export choice unexpectedly presented a window")
        answer?(.OK);answer?(.OK)
        for _ in 0..<3000{if await gate.waiting{break};try await Task.sleep(nanoseconds:10_000_000)}
        try require(inspector.exporting && injectedPanels[0].sheetParent==nil,"Accepted injected export worker was not retained")
        try require(await gate.pauses==1,"Duplicate injected export reply started more than one writer")
        review.abort();review.trustTemporary();try require(trustReplies.isEmpty,"Parent cancellation replied before accepted export drain")
        await gate.release();try await wait("Git cancelled certificate reply did not drain once"){trustReplies.count==1 && review.window!.attachedSheet==nil && inspector.window!.sheetParent==nil && !inspector.exporting}
        try require(trustReplies[0]?.decision == .reject && trustReplies[0]?.save==false && (try Data(contentsOf:target))==details.encoded(as:.pem),"Cancelled Git review accepted certificate or lost owned export")
        try require(await gate.pauses==1,"Parent cancellation or stale export reply restarted the accepted writer")
        let cancel=own(GitSVNPromptWindowController(prompt:trust,icon:MenuIcon.originalImage(resource:"certcheck",size:32),transportName:"Git"){trustReplies.append($0)});cancel.window!.alphaValue=0;cancel.showWindow(nil);cancel.remoteCancelButton!.performClick(nil)
        try await wait("Actual default Cancel did not reject"){trustReplies.count==2 && !cancel.window!.isVisible};cancel.close()
        // The injected accepted writer has drained. Retire only these exact
        // owned objects and preserve the independent global assertion, including unexpected system utility UI.
        retirePanels()
        print("Libgit2 owned certificate export panel retired: "+ownershipState());fflush(stdout)
        print("Libgit2 prompt teardown before explicit owned close: "+ownershipState());fflush(stdout)
        for controller in owned.reversed(){controller.close()}
        try await wait("Owned libgit2 prompt teardown did not drain") {
            !inspector.exporting && injectedPanels.allSatisfy{!$0.isVisible && $0.sheetParent==nil && $0.attachedSheet==nil} && owned.allSatisfy{owner in owner.window.map{!$0.isVisible && $0.attachedSheet==nil && $0.sheetParent==nil} ?? true}
        }
        print("Libgit2 prompt teardown after paired drain: "+ownershipState());fflush(stdout)
        }catch {
            // Settle only this receiver's unpresented injected choice.
            answer?(.cancel)
            await gate.release()
            retirePanels()
            for controller in owned.reversed(){controller.close()}
            do {try await wait("Failed certificate export owner cleanup") {!inspector.exporting && injectedPanels.allSatisfy{!$0.isVisible && $0.sheetParent==nil && $0.attachedSheet==nil} && owned.allSatisfy{$0.window?.attachedSheet==nil && $0.window?.sheetParent==nil}}}
            catch {fputs("Libgit2 failure cleanup incomplete: \(ownershipState())\n",stderr)}
            throw error
        }
    }
}
