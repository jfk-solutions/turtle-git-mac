// SPDX-License-Identifier: GPL-2.0-or-later
import Foundation
import XCTest
@testable import TurtleGitCore

final class BrowserGitSignInTests: XCTestCase {
    private func fixture() throws -> URL {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
        addTeardownBlock { try FileManager.default.removeItem(at: directory) }
        return directory
    }

    private func executable(_ name: String, in directory: URL, script: String) throws -> URL {
        let url = directory.appendingPathComponent(name)
        try Data(("#!/bin/sh\n" + script + "\n").utf8).write(to: url)
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: url.path)
        return url
    }

    func testCredentialRoutingUsesHostAcrossRepositoryPaths() async throws {
        let directory = try fixture()
        _ = try executable("git-credential-osxkeychain", in: directory, script: """
        test "$1" = get || exit 1
        context=$(cat)
        case "$context" in *path=*) exit 1;; esac
        case "$context" in *host=github.com*) printf 'password=github-fixture\\n';; esac
        """)
        let helper = try executable("OAuth helper's fixture", in: directory, script: """
        test "$1" = get && test "$GIT_CONFIG_GLOBAL" = /dev/null && test "$GIT_CONFIG_COUNT" = 0 || exit 1
        context=$(cat)
        case "$context" in *host=codeberg.org*) printf 'password=codeberg-fixture\\n';; esac
        """)
        let git = GitRepository(root: directory, askpass: nil)
        var environment = [
            "GIT_EXEC_PATH": directory.path, "GIT_CONFIG_GLOBAL": "/dev/null", "GIT_CONFIG_NOSYSTEM": "1",
            "GIT_CONFIG_PARAMETERS": "", "GIT_CONFIG_COUNT": "2", "GIT_CONFIG_KEY_0": "credential.helper",
            "GIT_CONFIG_VALUE_0": "!f() { printf 'username=other\\npassword=other-fixture\\n'; }; f",
            "GIT_CONFIG_KEY_1": "credential.useHttpPath", "GIT_CONFIG_VALUE_1": "true",
            "GIT_TERMINAL_PROMPT": "0", "GIT_ASKPASS": "/usr/bin/false"
        ]
        BrowserGitSignIn.apply(to: &environment, hosts: [.github, .codeberg], helper: helper)
        for (scheme, host, path, expected) in [
            ("https", "github.com", "alice/private.git", "github-fixture"),
            ("https", "github.com", "another/project.git", "github-fixture"),
            ("https", "codeberg.org", "bob/project.git", "codeberg-fixture"),
            ("https", "github.com.example.invalid", "path", "other-fixture"),
            ("https", "github.com:5555", "path", "other-fixture"),
            ("https", "gitlab.com", "path", "other-fixture"),
            ("http", "github.com", "path", "other-fixture")
        ] {
            let input = Data("protocol=\(scheme)\nhost=\(host)\npath=\(path)\n\n".utf8)
            let result = try await git.run(["credential", "fill"], environmentOverrides: environment, input: input)
            XCTAssertTrue(result.text.contains("password=" + expected + "\n"), "\(scheme)://\(host)/\(path)")
        }
    }

    func testBrowserResultIsValidatedBeforeWritingToKeychain() throws {
        let directory = try fixture()
        let helper = try executable("helper", in: directory, script: """
        test "$1" = get && test "$GIT_CONFIG_GLOBAL" = /dev/null || exit 1
        grep -qx 'host=gitlab.com' || exit 1
        printf 'username=oauth2\\npassword=fixture\\noauth_refresh_token=refresh-fixture\\nhost=unexpected.invalid\\n'
        """)
        let git = try executable("git", in: directory, script: """
        test "$1" = credential-osxkeychain && test "$2" = store || exit 1
        packet=$(cat)
        printf '%s\\n' "$packet" | grep -qx 'host=gitlab.com' || exit 1
        printf '%s\\n' "$packet" | grep -qx 'password=fixture' || exit 1
        printf '%s\\n' "$packet" | grep -qx 'oauth_refresh_token=refresh-fixture' || exit 1
        ! printf '%s\\n' "$packet" | grep -q unexpected
        """)
        try BrowserGitSignIn.authenticate(.gitlab, helper: helper, git: git, cancellation: OperationCancellation())
        XCTAssertThrowsError(try BrowserGitSignIn.authenticate(.github, helper: helper, git: git, cancellation: OperationCancellation())) {
            XCTAssertEqual($0 as? BrowserGitSignInFailure, .authentication)
        }
        let cancelled = OperationCancellation()
        cancelled.cancel()
        XCTAssertThrowsError(try BrowserGitSignIn.authenticate(.gitlab, helper: helper, git: git, cancellation: cancelled)) {
            XCTAssertTrue($0 is OperationCancellationFailure)
        }
    }

    func testPromptDelegatesExistingCredentialsAndKeepsBrowserSecretsOutOfOriginalHelpers() throws {
        let directory = try fixture()
        let marker = directory.appendingPathComponent("stored")
        let helper = try executable("original", in: directory, script: """
        case "$1" in
            get) printf 'username=manual-user\\npassword=manual-fixture\\n';;
            store) cat > "$TURTLEGIT_TEST_CREDENTIAL_MARKER";;
        esac
        """)
        let original = "!exec " + BrowserGitSignIn.shellQuote(helper.path)
        let git = URL(fileURLWithPath: "/usr/bin/git")
        var environment = [
            "PATH": "/usr/bin:/bin", "GIT_CONFIG_GLOBAL": "/dev/null", "GIT_CONFIG_NOSYSTEM": "1",
            "GIT_CONFIG_PARAMETERS": "", "GIT_CONFIG_COUNT": "1", "GIT_CONFIG_KEY_0": "credential.helper",
            "GIT_CONFIG_VALUE_0": original, "GIT_TERMINAL_PROMPT": "0", "TURTLEGIT_TEST_CREDENTIAL_MARKER": marker.path
        ]
        BrowserGitCredentialPrompt.install(in: &environment, enabled: [], git: git, helper: helper, app: helper, directory: directory)
        func request(_ packet: String) -> BrowserGitCredentialPrompt? {
            BrowserGitCredentialPrompt(packet: Data(packet.utf8), environment: environment, workingDirectory: directory)
        }
        let context = "protocol=https\nhost=github.com\npath=owner/project.git\n"
        let prompt = try XCTUnwrap(request(context + "\n"))
        let configured = try XCTUnwrap(prompt.configuredCredentials())
        XCTAssertTrue(String(decoding: configured, as: UTF8.self).contains("password=manual-fixture"))
        XCTAssertTrue(prompt.canOfferBrowser)
        XCTAssertFalse(try XCTUnwrap(request(context + "username=explicit\n\n")).canOfferBrowser)
        XCTAssertNil(request("protocol=http\nhost=github.com\n\n"))
        XCTAssertNil(request("protocol=https\nhost=github.com.example.invalid\n\n"))
        XCTAssertNil(request("protocol=https\nhost=github.com:444\n\n"))
        XCTAssertNotNil(request("protocol=https\nhost=github.com:443\n\n"))
        try XCTUnwrap(request(context + "username=manual-user\npassword=manual-fixture\n\n")).finish("store")
        XCTAssertTrue(try String(contentsOf: marker).contains("password=manual-fixture"))
        try Data().write(to: directory.appendingPathComponent("browser-sign-in-github.com"))
        try XCTUnwrap(request(context + "username=oauth2\npassword=browser-fixture\n\n")).finish("store")
        XCTAssertFalse(try String(contentsOf: marker).contains("browser-fixture"))

        environment["GIT_CONFIG_KEY_0"] = "credential.https://github.com.interactive"
        environment["GIT_CONFIG_VALUE_0"] = "never"
        XCTAssertFalse(try XCTUnwrap(request(context + "\n")).canOfferBrowser)
    }

    func testGitInvokesBrowserOfferOnlyForUnconfiguredKnownHosts() async throws {
        let directory = try fixture()
        let app = try executable("App's fixture", in: directory, script: """
        test "$1" = --internal-browser-git-credential && test "$2" = get || exit 1
        grep -qx 'host=github.com' || exit 1
        printf 'username=oauth2\\npassword=browser-fixture\\n'
        """)
        let git = GitRepository(root: directory, askpass: nil)
        var environment = [
            "GIT_CONFIG_GLOBAL": "/dev/null", "GIT_CONFIG_NOSYSTEM": "1", "GIT_CONFIG_PARAMETERS": "",
            "GIT_CONFIG_COUNT": "1", "GIT_CONFIG_KEY_0": "credential.helper",
            "GIT_CONFIG_VALUE_0": "!f() { printf 'username=original\\npassword=configured-fixture\\n'; }; f",
            "GIT_TERMINAL_PROMPT": "0", "GIT_ASKPASS": "/usr/bin/false"
        ]
        BrowserGitCredentialPrompt.install(in: &environment, enabled: [.gitlab], git: git.executable,
                                          helper: app, app: app, directory: directory)
        for (host, password) in [("github.com", "browser-fixture"), ("github.com.example.invalid", "configured-fixture"),
                                 ("gitlab.com", "configured-fixture")] {
            let input = Data("protocol=https\nhost=\(host)\npath=owner/project.git\n\n".utf8)
            let result = try await git.run(["credential", "fill"], environmentOverrides: environment, input: input)
            XCTAssertTrue(result.text.contains("password=" + password + "\n"), host)
        }
    }

}
