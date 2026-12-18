# RustyFiles for macOS

The Xcode app embeds TurtleGitRustyFiles.appex under Contents/Extensions. It requires macOS 26 and a RustyFiles build hosting com.rustyfiles.mac.FileActions. Finder Sync remains a separate extension. SwiftPM does not package either extension.

Install both apps in either order. Launch TurtleGit once to make its extension available to macOS. In RustyFiles open Settings → Add-ons, turn on File badges and actions and approve TurtleGit under Manage. Open a working tree in TurtleGit and enable its usual status publisher. For an unwatched folder use the TurtleGit submenu on the folder or background to request registration. Only TurtleGit obtains repository access. Removing approval stops the connection.

The extension uses the Finder app group, publisher lease checks, badge images, shell selection rules, menu preferences and handoff receipts. The cache's read-only status query listener accepts the two same-team extensions. Its permission listener remains app-only. The provider sends watched root paths to the approved host and receives visible paths and menu contexts. It keeps commands in memory for one menu per connection, for up to two minutes. Choosing one consumes the whole menu. The host cannot substitute a command or change the selection.

The shared FileActionProtocol.swift defines v1. The host draws the submenu with the TurtleGit icon when menu icons are enabled. The provider sends 32-pixel PNGs for the menu and badges. The provider limits it to registration, Commit, Log, Diff, Add, status, blame, graphs and browsers, reflog, push, pull, fetch and settings when offered by the existing menu builder. Clipboard commands, modifier variants, Finder first-level placement, cache-off directory emulation and full shell parity are outside v1.

For distribution provision org.turtlegit.macos.rustyfiles with the same app group as Finder. Verify both installation orders on a clean signed system, including approval, removal, publisher exit, status refresh, folder and multi-selection actions, and a cold app launch. An unsigned build or anonymous XPC test cannot establish these results.
