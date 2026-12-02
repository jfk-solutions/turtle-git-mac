# Local acceptance checklist

Use this checklist for the exact local candidate supplied with its build record.
Check **About → version and build number** first: source fixes and separately
packaged candidates do not update an installed copy automatically. Record the
build number, macOS version and repository size with any result.

Start with a disposable repository. The [offline review sample](app-store/turtlegit-review-demo-v1.zip)
provides branches, staged and unstaged changes, untracked files and a separate
merge conflict. Its README describes the initial state and reset procedure.

## Commit and history

- In the workspace sidebar, click the blank area after **Check for modifications**.
  The status window should open just as it does when clicking the label.
- Open Classic Commit. Type a message, select/check files and toggle Amend. The
  message area, list headers and footer should stay in place while work loads.
  Check the author/date, unversioned, whole-project and message-only options, and
  the Commit / ReCommit / Commit & Push choices.
- Switch to Git Gui-style staging using the compact selector. Both file lists
  should be recognizable when empty. Double-click a file to stage or unstage it;
  selection, counters and patch preview should follow the action without shifting
  the lists. Return to Classic and check the preserved message and repository.
- On the first open in each layout, any early file rows should stay read-only
  while the dialog is preparing. Check that they become usable when loading
  finishes and that F5 retains the current list until the new read succeeds.
- Select several changed files or folders in Finder and open **Commit…** from
  that selection. Check that the selected changes appear and that a file already
  staged elsewhere in the repository is still included. Try it in both Commit
  layouts. The same [performance record](COMMIT-REFRESH-PERFORMANCE.md#multiple-selected-files-and-directories)
  covers the measured multi-selection path and the separate rename case.
- Open Log. Select commits and inspect their graph lanes, message and changed
  files. Open a file comparison using Return or double-click. Resize the columns
  and repeat in light and dark appearance.
- In Compare/Merge, inspect context-menu and toolbar-overflow icons, the compact
  presentation selector and Encoding choice. An accepted choice should apply
  once; Cancel should leave the document unchanged.
- In **P4Merge-style** two-file Diff, open **Edit file → Edit right file** and
  confirm the two sources remain above the editable pane. In builds with block
  arrows, use the arrow beside one change and undo it. Repeat with **Edit left
  file** and check that only the lower editor's file is changed. In a three-way merge,
  check the **Theirs**, **Base** and **Yours** buttons beside a result chunk.
  [Merge editor guide](MERGE-TOOL.md#choose-a-comparison-interface)

## Git authentication while cloning

- Start an HTTPS clone in a disposable destination using a test remote that
  requires authentication. A credential helper can satisfy the request before
  TurtleGit's prompt appears. Use a test login that triggers the prompt without
  changing your regular credential settings.
- Paste a disposable value into the username field with **⌘V**. Check that the
  field shows the pasted text. Proceed to the password prompt with the test
  username, then check that **⌘V** updates the masked field. Use the test
  credentials only with the intended test remote.
- While the password prompt is waiting, switch to another app and return to
  TurtleGit using the Dock or **⌘Tab**. The prompt should appear in front of Clone
  progress with the field ready to use. Check **Cancel** while the prompt is in
  front. Use the Clone progress controls to close any result window.

## Finder and standalone windows

- If using the local `.pkg`, check that Installer's final screen shows the
  Finder setup steps. Open TurtleGit from Applications and confirm the build
  number in About.
- On a fresh macOS user account, open the installed app and check that the
  first wizard screen shows **Finder setup**. Click **Manage Finder
  Extension…** and enable TurtleGit for Finder in macOS. On an existing setup,
  open **First Start Wizard…** from the app menu to review the same screen.
  [Finder setup guide](GETTING-STARTED.md#enable-finder-after-installation)
- With TurtleGit closed and its Finder extension enabled, choose **Add to
  TurtleGit…** on a disposable existing repository. If access is required, the
  chooser should start at that folder. Allow access. Registration should enable
  the repository menu and status badges without opening a workspace.
- In the test repository, have a clean tracked file, a modified tracked file
  and an untracked file. Open the folder while status is loading and keep it open
  until the three badges appear. Modify and restore the tracked test file while
  the folder remains visible to check live updates. Then reopen the folder and
  check the same states in list and icon view.
- With the app closed again, invoke **Commit…** from that folder. The Commit
  dialog should open directly. Note separately the time until the window appears
  and until its changed-file list is ready; use the owner's large repository for
  a read-only timing observation as well.
- Copy a repository URL, invoke **Clone…** inside a chosen parent, and inspect the
  suggested destination. For `rough.git`, it should end in `parent/rough`. After a
  successful disposable clone, check its Finder menus and badges without another
  registration step.
- Inspect the icon during cold launch and in the Dock. Open About and Settings
  directly: neither should open an otherwise absent workspace. Finder Services
  should expose **Open in TurtleGit**, without duplicating every Git command.
- Open Settings, inspect the Remote list, and exercise Apply, Cancel, close and
  reopen. Use only a disposable remote when testing changes. Closed dialogs must
  not reappear or apply a delayed reply.

## Documentation and cleanup

Open bundled Help and the [homepage](https://jfk-solutions.github.io/turtle-git-mac/).
Check the Getting Started images, light/dark examples, support, privacy and
Impressum links. Port authorship belongs in About and Credits, without dominating
the homepage.

Close test windows and remove only the disposable repositories, registrations and
permissions created for the check. Restore any background-refresh preference you
changed. Report an unexpected result with the build number, exact steps and
expected/actual behavior; do not include credentials or private repository data.

This checklist covers the original reported user journeys. It does not replace
[full source-parity tracking](PORTING.md), hosted CI, supported-platform checks or
[the later App Store requirements](APP-STORE-SUBMISSION-DRAFT.md). Local owner
testing comes before publication; no upload or Store submission is implied.
