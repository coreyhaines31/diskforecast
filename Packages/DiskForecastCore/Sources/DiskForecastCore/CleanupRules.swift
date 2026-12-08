import Foundation

struct CleanupRule {
    let id: String
    let title: String
    let explanation: String
    let group: CleanupGroup
    var action: CleanupAction = .trash
    var minimumBytes: Int64 = CleanupCatalog.minimumEntryBytes
    let candidates: (CleanupCatalog, ScanResult) -> [CleanupCatalog.Candidate]
}

extension CleanupCatalog {
    /// Most specific first, so a broad rule (like everything in Downloads) never lists what a
    /// specific one (like a disk image in Downloads) already explained.
    var rules: [CleanupRule] {
        [
            CleanupRule(
                id: "stale-builds", title: "Build folders in old projects",
                explanation: "node_modules, build, and package folders in projects you haven't changed in "
                    + "\(staleAfterDays)+ days. Reinstalling or rebuilding brings them back.",
                group: .safeToClear
            ) { catalog, scan in catalog.artifacts(scan, tier: .stale) },
            CleanupRule(
                id: "idle-build-output", title: "Build output not in use",
                explanation: "Folders a framework fills as it runs and makes again by itself, like .next, .turbo, "
                    + "and DerivedData, in projects you've changed recently. Nothing has written to them for a "
                    + "day, and there's nothing to reinstall: the next dev run or build makes them again.",
                group: .safeToClear
            ) { catalog, scan in catalog.artifacts(scan, tier: .idleOutput) },
            CleanupRule(
                id: "worktree-leftovers", title: "Leftover worktree data",
                explanation: "Git's records for worktrees whose folder is gone, including any submodule copies. "
                    + "git worktree prune removes the same thing.",
                group: .safeToClear
            ) { catalog, scan in catalog.leftoverWorktreeData(scan) },
            CleanupRule(
                id: "finished-worktrees", title: "Finished git worktrees",
                explanation: "Extra checkouts with nothing left only in them: no changed files, every commit "
                    + "pushed and already in the repository's main branch, no submodules, nothing git ignores "
                    + "except build and package folders, and unused for 2 days. Its records in the repository go "
                    + "with it, as with git worktree remove; the branch and its commits stay.",
                group: .safeToClear
            ) { catalog, scan in catalog.worktrees(scan, finished: true) },
            CleanupRule(
                id: "ollama", title: "Ollama models",
                explanation: "Local AI models downloaded by Ollama. Running ollama pull downloads one again, "
                    + "and ollama rm removes a single model.",
                group: .worthALook
            ) { catalog, _ in catalog.fixed([".ollama/models"]) },
            CleanupRule(
                id: "lm-studio", title: "LM Studio models",
                explanation: "Local AI models downloaded in LM Studio. You can download any of them again "
                    + "from LM Studio.",
                group: .worthALook
            ) { catalog, scan in
                [".lmstudio/models", ".cache/lm-studio/models"].flatMap { folder in
                    catalog.children(of: folder, in: scan).flatMap { publisher in
                        catalog.children(of: String(publisher.path.dropFirst(catalog.home.count + 1)), in: scan)
                    }
                }
            },
            CleanupRule(
                id: "huggingface", title: "Hugging Face models",
                explanation: "Models and datasets cached by Hugging Face tools. They download again the next time "
                    + "a script asks for them.",
                group: .worthALook
            ) { catalog, scan in catalog.children(of: ".cache/huggingface/hub", in: scan) { $0.hasPrefix(".") } },
            CleanupRule(
                id: "cotypist-models", title: "Cotypist models",
                explanation: "Language models Cotypist downloaded to suggest text as you type, each listed by "
                    + "name. Each is a download of a gigabyte or more: to get one back, choose it again in "
                    + "Cotypist's settings and it downloads again. Disk Forecast can't tell which model Cotypist "
                    + "has selected, so only remove ones you've switched away from; one Cotypist has open stays "
                    + "where it is. Cotypist's settings and history aren't touched.",
                group: .worthALook
            ) { catalog, scan in catalog.cotypistModels(scan) },
            CleanupRule(
                id: "screen-recordings", title: "Screen recordings",
                explanation: "Screen and audio history that Screenpipe or Rewind records so you can search it. "
                    + "Moving it to the Trash erases that history, so quit the app first. Lowering the app's "
                    + "own retention setting keeps recent days instead.",
                group: .worthALook
            ) { catalog, _ in
                let apps = [
                    (".screenpipe/data", "Screenpipe"),
                    ("Library/Application Support/com.memoryvault.MemoryVault", "Rewind")
                ]
                return apps.map { CleanupCatalog.Candidate(path: catalog.path($0.0), name: $0.1) }
            },
            CleanupRule(
                id: "dayflow", title: "Dayflow recordings",
                explanation: "Screen recordings and timelapses Dayflow keeps so you can look back at your day, one "
                    + "entry per day. Moving a day to the Trash erases the video you can watch and search back "
                    + "through for it. Its timeline cards stay, but Dayflow's database still points at the missing "
                    + "files, so those cards show no video. Lowering the Recordings or Timelapses limit in Dayflow's "
                    + "Settings › Storage removes the oldest days Dayflow's own way. Today's recordings and Dayflow's "
                    + "database, backups, and settings aren't listed.",
                group: .worthALook
            ) { catalog, scan in catalog.dayflowRecordings(scan) },
            CleanupRule(
                id: "screen-studio", title: "Screen Studio projects",
                explanation: "Each project keeps its raw screen, camera, and microphone recordings so you can "
                    + "edit it again. Once you've exported the video, the project is often no longer needed, "
                    + "but moving it to the Trash means you can't change that video later.",
                group: .worthALook
            ) { catalog, scan in
                catalog.children(of: "Screen Studio Projects", in: scan) { !$0.hasSuffix(".screenstudio") }
                    .map { project in
                        let changed = CleanupCatalog.files(in: project.path, recursive: true).map(\.modified).max()
                        return CleanupCatalog.Candidate(
                            path: project.path,
                            detail: changed.map { "Last changed \(Age.phrase(from: $0, to: catalog.now))" },
                            name: ((project.path as NSString).lastPathComponent as NSString).deletingPathExtension
                        )
                    }
            },
            CleanupRule(
                id: "whatsapp", title: "WhatsApp media",
                explanation: "Photos, videos, and voice messages WhatsApp keeps on this Mac. A known sync bug can "
                    + "fill this with copies no chat uses, so it grows far past what WhatsApp's own storage "
                    + "screen shows. Remove media in WhatsApp's storage settings. If it stays this big, "
                    + "logging out of WhatsApp on this Mac and back in clears it; chats sync again from your phone.",
                group: .worthALook, action: .useApp(name: "WhatsApp", bundleID: "net.whatsapp.WhatsApp"),
                minimumBytes: CleanupCatalog.minimumWhatsAppBytes
            ) { catalog, scan in
                let container = catalog.path("Library/Group Containers/group.net.whatsapp.WhatsApp.shared")
                // Only read WhatsApp's database when the item will be listed.
                let listed = (scan.allocatedSize(of: container) ?? 0) >= CleanupCatalog.minimumWhatsAppBytes
                return [CleanupCatalog.Candidate(
                    path: container,
                    detail: listed ? WhatsAppChats.detail(container: container, scan: scan) : nil,
                    name: "WhatsApp"
                )]
            },
            CleanupRule(
                id: "messages-attachments", title: "Messages attachments",
                explanation: "Photos, videos, and files from your conversations in Messages. Delete them in "
                    + "Messages, or in System Settings › General › Storage › Messages, which lists the largest. "
                    + "Moving them to the Trash yourself would leave broken attachments in your conversations.",
                group: .worthALook, action: .useApp(name: "Messages", bundleID: "com.apple.MobileSMS"),
                minimumBytes: CleanupCatalog.minimumChatMediaBytes
            ) { catalog, scan in
                let messages = catalog.path("Library/Messages")
                let attachments = messages + "/Attachments"
                // Only read Messages' database when the item will be listed.
                let listed = (scan.allocatedSize(of: attachments) ?? 0) >= CleanupCatalog.minimumChatMediaBytes
                return [CleanupCatalog.Candidate(
                    path: attachments,
                    detail: listed ? MessagesChats.detail(messages: messages, scan: scan) : nil,
                    name: "Messages"
                )]
            },
            CleanupRule(
                id: "signal-attachments", title: "Signal attachments",
                explanation: "Photos, videos, and files from your Signal conversations. Signal keeps them "
                    + "encrypted and only on your devices, so they can't be downloaded again. Delete the "
                    + "conversations or messages you don't need in Signal; moving these files to the Trash "
                    + "would leave broken attachments.",
                group: .worthALook,
                action: .useApp(name: "Signal", bundleID: "org.whispersystems.signal-desktop"),
                minimumBytes: CleanupCatalog.minimumChatMediaBytes
            ) { catalog, _ in
                [CleanupCatalog.Candidate(
                    path: catalog.path("Library/Application Support/Signal/attachments.noindex"), name: "Signal"
                )]
            },
            CleanupRule(
                id: "telegram", title: "Telegram media",
                explanation: "Photos, videos, and files Telegram saved from your chats. They stay in Telegram's "
                    + "cloud, so clearing them here only means downloading again what you open. In Telegram, "
                    + "Settings › Data and Storage › Storage Usage shows which chats use the most and clears them.",
                group: .worthALook, action: .useApp(name: "Telegram", bundleID: "ru.keepcoder.Telegram"),
                minimumBytes: CleanupCatalog.minimumChatMediaBytes
            ) { catalog, scan in
                catalog.children(of: "Library/Group Containers/6N38VWS5BX.ru.keepcoder.Telegram/stable", in: scan) {
                    !$0.hasPrefix("account-")
                }
                .map { account in
                    CleanupCatalog.Candidate(path: account.path + "/postbox/media", name: "Telegram")
                }
            },
            CleanupRule(
                id: "telegram-desktop", title: "Telegram Desktop media",
                explanation: "Photos, videos, and files Telegram Desktop saved from your chats. They stay in "
                    + "Telegram's cloud, so clearing them only means downloading again what you open. In Telegram "
                    + "Desktop, Settings › Advanced › Manage local storage clears them.",
                group: .worthALook, action: .useApp(name: "Telegram Desktop", bundleID: "com.tdesktop.Telegram"),
                minimumBytes: CleanupCatalog.minimumChatMediaBytes
            ) { catalog, scan in
                // One user_data folder per account: user_data, user_data#2, and so on.
                catalog.children(of: "Library/Application Support/Telegram Desktop/tdata", in: scan) {
                    !$0.hasPrefix("user_data")
                }
                .map { CleanupCatalog.Candidate(path: $0.path, name: "Telegram Desktop") }
            },
            CleanupRule(
                id: "xcode-derived-data", title: "Xcode DerivedData",
                explanation: "Xcode's build products and indexes. Xcode rebuilds them the next time you build.",
                group: .safeToClear
            ) { catalog, scan in catalog.children(of: "Library/Developer/Xcode/DerivedData", in: scan) },
            CleanupRule(
                id: "device-support", title: "Xcode device support",
                explanation: "Debug symbols copied from devices you've plugged in. Xcode copies them again when you "
                    + "connect that device.",
                group: .safeToClear
            ) { catalog, scan in
                ["iOS DeviceSupport", "watchOS DeviceSupport", "tvOS DeviceSupport", "visionOS DeviceSupport"]
                    .flatMap { catalog.children(of: "Library/Developer/Xcode/" + $0, in: scan) }
            },
            CleanupRule(
                id: "simulator-caches", title: "Simulator caches",
                explanation: "Caches the iOS Simulator rebuilds on its own. Simulators and their apps aren't touched.",
                group: .safeToClear
            ) { catalog, _ in catalog.fixed(["Library/Developer/CoreSimulator/Caches"]) },
            CleanupRule(
                id: "simulator-devices", title: "Simulators",
                explanation: "Each simulator's installed apps and their data. Delete the ones you don't use with "
                    + "simctl from System Data, which shows when each was last used and keeps any that's running. "
                    + "Runtimes and the caches CoreSimulator shares are listed there separately.",
                group: .worthALook, action: .useTool("simctl")
            ) { catalog, scan in catalog.simulatorDevices(scan) },
            CleanupRule(
                id: "xcode-archives", title: "Xcode archives",
                explanation: "Builds you archived for release. Keep the ones you still need to read crash reports for.",
                group: .worthALook
            ) { catalog, scan in catalog.children(of: "Library/Developer/Xcode/Archives", in: scan) },
            CleanupRule(
                id: "agent-leftovers", title: "Left behind by coding agents",
                explanation: "What coding agents download and leave: npx packages like MCP servers, browsers for "
                    + "Playwright, Puppeteer, and agent-browser, older Claude Code versions, and temp files from "
                    + "Claude Code sessions idle for 2 days. The newest of each and anything in use stay.",
                group: .safeToClear
            ) { catalog, scan in catalog.agentLeftovers(scan) },
            CleanupRule(
                id: "temp-files", title: "Temporary files nothing is using",
                explanation: "Files and folders that apps, scripts, and test runs left in your temporary folder "
                    + "and nothing has changed in \(Int(UserTemp.idleDays)) days. macOS's own and anything "
                    + "still open stay.",
                group: .safeToClear
            ) { catalog, _ in catalog.idleTempFiles() },
            CleanupRule(
                id: "agent-history", title: "Old coding agent conversations",
                explanation: "Claude Code and Codex conversations nobody has opened in \(staleAfterDays)+ days. "
                    + "Claude Code removes its own after 30 days unless its cleanupPeriodDays setting says otherwise; "
                    + "Codex keeps everything. "
                    + "Moving them to the Trash means claude --resume and codex resume can't pick them up again.",
                group: .worthALook
            ) { catalog, scan in catalog.agentHistory(scan) },
            CleanupRule(
                id: "package-caches", title: "Package manager caches",
                explanation: "Downloads kept by npm, Bun, Cargo, Gradle, pip, and friends so installs are "
                    + "faster. They fill back up as you install packages.",
                group: .safeToClear
            ) { catalog, scan in
                // Not the pnpm store: projects share its files, so deleting it frees far less than its
                // size. pnpm store prune is the right tool.
                catalog.fixed([
                    ".npm/_cacache", ".bun/install/cache",
                    ".cargo/registry", ".gradle/caches", ".gradle/wrapper/dists"
                ]) + catalog.children(of: ".cache", in: scan) {
                    ["huggingface", "lm-studio", "puppeteer"].contains($0)
                }
            },
            CleanupRule(
                id: "pnpm-store", title: "pnpm store",
                explanation: "Every package pnpm has installed, shared by your projects, so removing the folder "
                    + "frees far less than its size and breaks their installs. pnpm's own prune removes only "
                    + "what no project uses.",
                group: .worthALook, action: .useTool("pnpm"), minimumBytes: CleanupCatalog.minimumToolCacheBytes
            ) { catalog, _ in catalog.fixed(["Library/pnpm/store", ".local/share/pnpm/store"]) },
            CleanupRule(
                id: "go-modules", title: "Go module cache",
                explanation: "Every Go module downloaded for your projects. Go makes these files read-only, so "
                    + "its own command is the way to remove them. The next build downloads what it needs again.",
                group: .worthALook, action: .useTool("go"), minimumBytes: CleanupCatalog.minimumToolCacheBytes
            ) { catalog, _ in catalog.fixed(["go/pkg/mod"]) },
            CleanupRule(
                id: "disk-images", title: "Disk images and installers",
                explanation: "DMG, ISO, and PKG files. Once an app is installed, its installer is usually not needed. "
                    + "Disk images an app or tool runs from, like a virtual machine's or a simulator's, aren't listed.",
                group: .worthALook
            ) { catalog, scan in catalog.diskImages(scan) },
            CleanupRule(
                id: "docker", title: "Docker disk image",
                explanation: "Everything Docker stores: images, containers, and volumes, in one file. Reclaim "
                    + "space with Docker's own cleanup in System Data, not by deleting the file.",
                group: .worthALook, action: .useTool("docker")
            ) { catalog, _ in catalog.fixed(["Library/Containers/com.docker.docker/Data/vms"]) },
            CleanupRule(
                id: "virtual-machines", title: "Virtual machines",
                explanation: "Whole computers saved as files by Parallels, UTM, or VMware. Each is usually "
                    + "many gigabytes.",
                group: .worthALook
            ) { catalog, scan in
                ["Parallels", "Virtual Machines.localized", "Library/Containers/com.utmapp.UTM/Data/Documents"]
                    .flatMap { catalog.children(of: $0, in: scan) }
            },
            CleanupRule(
                id: "quiet-builds", title: "Build folders in quiet projects",
                explanation: "Build and package folders in projects with no commit, checkout, or Claude Code "
                    + "conversation in a week, though files there changed in the last \(staleAfterDays) days. "
                    + "Safe to remove; you'll wait for a reinstall or rebuild when you're back.",
                group: .worthALook
            ) { catalog, scan in catalog.artifacts(scan, tier: .quiet) },
            CleanupRule(
                id: "active-builds", title: "Build folders in active projects",
                explanation: "Build and package folders in projects you've changed recently. Safe to remove, but "
                    + "you'll wait for a reinstall or rebuild next time.",
                group: .worthALook
            ) { catalog, scan in catalog.artifacts(scan, tier: .active) },
            CleanupRule(
                id: "held-builds", title: "Build folders with work in them",
                explanation: "Folders named like build or package folders that hold something a rebuild "
                    + "wouldn't bring back: a git checkout with its own history, files git tracks, or files git "
                    + "doesn't ignore. Each says which. Look inside before removing one.",
                group: .worthALook
            ) { catalog, scan in catalog.heldArtifacts(scan) },
            CleanupRule(
                id: "git-worktrees", title: "Git worktrees",
                explanation: "Extra checkouts of a repository, often left behind by coding agents like Claude Code, "
                    + "Codex, and Conductor. Each shows changes and commits that exist only there; files git "
                    + "ignores, like .env, aren't counted. Its records in the repository go with it, as with git "
                    + "worktree remove; the branch and its commits stay.",
                group: .worthALook
            ) { catalog, scan in catalog.worktrees(scan, finished: false) },
            CleanupRule(
                id: "cursor-snapshots", title: "Cursor snapshots",
                explanation: "Copies of your projects that Cursor keeps for its Agent, by project or store, with "
                    + "when each last changed. They aren't a cache: they can hold the checkpoints that restore "
                    + "earlier states of an Agent chat's edits, and uploads Cursor hasn't finished. What removing "
                    + "one loses isn't known for sure, so Disk Forecast only explains them and doesn't move them "
                    + "to the Trash. Cursor manages this storage itself, and its updates have added limits to it. "
                    + "Your code, settings, sign-ins, and chats aren't here.",
                group: .worthALook, action: .useApp(name: "Cursor", bundleID: "com.todesktop.230313mzl4w4u92")
            ) { catalog, scan in catalog.cursorSnapshots(scan) },
            CleanupRule(
                id: "orphaned-workspaces", title: "Editor data for deleted projects",
                explanation: "What VS Code, Cursor, and similar editors saved about projects that are no longer on "
                    + "your Mac, like open tabs and, in Cursor, chat history.",
                group: .worthALook
            ) { catalog, scan in catalog.orphanedWorkspaces(scan) },
            CleanupRule(
                id: "app-support-caches", title: "Editor and chat app caches",
                explanation: "Caches that VS Code, Cursor, Slack, Discord, Figma, and other apps built on web tech "
                    + "keep with their data. Settings, sign-ins, and history aren't touched. Quit the app first.",
                group: .safeToClear
            ) { catalog, scan in catalog.appSupportCaches(scan) },
            CleanupRule(
                id: "app-caches", title: "App caches",
                explanation: "Files apps keep to load things faster. Apps recreate what they need. macOS's own caches "
                    + "are left alone.",
                group: .safeToClear
            ) { catalog, scan in
                catalog.children(of: "Library/Caches", in: scan) {
                    $0.hasPrefix("com.apple.") || $0 == "CloudKit" || $0 == "ms-playwright"
                }
            },
            CleanupRule(
                id: "logs", title: "Logs",
                explanation: "Records apps write about what they did. Useful for troubleshooting, then rarely "
                    + "read again.",
                group: .safeToClear
            ) { catalog, scan in catalog.children(of: "Library/Logs", in: scan) },
            CleanupRule(
                id: "duplicate-folders", title: "Folders stored twice",
                explanation: "Large folders that look like copies of another folder: the same file names and "
                    + "exact sizes, and matching contents in their largest files. Smaller files aren't compared "
                    + "byte for byte, so open both before removing one. Each says where the other is, and its "
                    + "size is what removing it frees. Copies that share their storage, as copies Finder makes "
                    + "on the same disk do, cost nothing and aren't listed.",
                group: .worthALook, minimumBytes: CleanupCatalog.minimumDuplicateBytes
            ) { catalog, scan in catalog.duplicateFolders(scan) },
            CleanupRule(
                id: ScreenCapture.recordingsItem, title: "Screen recordings with their original names",
                explanation: "Screen recordings still named the way macOS, iOS, or a capture app named them, like "
                    + "Screen Recording 2026-12-07 at 10.00.00, on the Desktop or in Documents, Downloads, Movies, "
                    + "or Pictures, and older than a week. The name only says how each was made, not whether you "
                    + "still need it, so play one before removing it. Camera videos like IMG_1234.MOV and "
                    + "recordings you renamed aren't listed.",
                group: .worthALook, minimumBytes: 0
            ) { catalog, scan in catalog.screenRecordings(scan) },
            CleanupRule(
                id: ScreenCapture.screenshotsItem, title: "Screenshots with their original names",
                explanation: "Screenshots still named the way macOS or a capture app named them, like Screenshot "
                    + "2026-12-07 at 10.00.00, on the Desktop or in Documents, Downloads, Movies, or Pictures, and "
                    + "older than a week. Each is small, so they're only listed once they add up to 20 MB. The "
                    + "name doesn't say whether you still need one, so look before removing it.",
                group: .worthALook, minimumBytes: 0
            ) { catalog, scan in catalog.screenshots(scan) },
            CleanupRule(
                id: ScreenCapture.filedItem, title: "Screenshots and recordings in your own folders",
                explanation: "Default-named screenshots and screen recordings you've moved into a folder of your "
                    + "own, which may be reference material for a project. They're listed apart from ones left "
                    + "where captures land, and each says which folder it's in. Nothing in a git repository or "
                    + "an app's library is listed.",
                group: .worthALook, minimumBytes: 0
            ) { catalog, scan in catalog.filedScreenCaptures(scan) },
            CleanupRule(
                id: "downloads", title: "Big downloads",
                explanation: "Large files and folders in Downloads. Most were needed once.",
                group: .worthALook, minimumBytes: CleanupCatalog.minimumDownloadBytes
            ) { catalog, scan in catalog.downloads(scan) }
        ]
    }
}
