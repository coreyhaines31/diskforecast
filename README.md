<p align="center">
  <img src="DiskForecast/Assets.xcassets/AppIcon.appiconset/icon_256x256@2x.png" width="128" alt="Disk Forecast icon">
</p>

<h1 align="center">Disk Forecast</h1>

<p align="center">Know before your Mac runs out of space. A free menu bar app that forecasts when your disk will be full, shows what's filling it, and reclaims space safely.</p>

<p align="center">
  <a href="https://diskforecast.com">diskforecast.com</a> ·
  <a href="https://github.com/coreyhaines31/diskforecast/releases/latest">Download</a> ·
  <a href="#install">Install</a> ·
  <a href="#first-run">First run</a> ·
  <a href="#command-line">Command line</a> ·
  <a href="#troubleshooting">Troubleshooting</a>
</p>

---

Disk Forecast sits in your menu bar and shows how much space is free. After a few days it knows your pace and tells you when the disk will be full ("Full in ~41 days · using 3.5 GB a day"), shows which folders are growing, and clears what's safe to clear. It's free, the source is on GitHub, and disk analysis stays on your Mac by default.

It's a free alternative to DiskBuddy, DaisyDisk, and CleanMyMac for the job they're most often bought for: getting disk space back.

<p align="center">
  <img src=".github/images/menu-light.png" width="420" alt="The Disk Forecast menu: 142 GB free of 494 GB, full in about 30 days at 4.7 GB a day, a chart of free space with a dashed forecast line, the five folders taking the most space, and Safe to clear: 36 GB">
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset=".github/images/forecast-dark.png">
    <img src=".github/images/forecast-light.png" width="49%" align="top" alt="The Forecast window: a 30-day chart of free space falling toward a projected full date of Nov 11, and What changed since Sep 12, with ~/Library up 22 GB, ~/Downloads up 14 GB, and ~/.ollama up 14 GB">
  </picture>
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset=".github/images/cleanup-dark.png">
    <img src=".github/images/cleanup-light.png" width="49%" align="top" alt="The Cleanup window: Safe to clear lists Xcode DerivedData, Xcode device support, build folders in old projects, app caches, package manager caches, editor and chat app caches, and logs, each with a plain explanation; Worth a look lists Ollama models and disk images, unchecked">
  </picture>
</p>

<p align="center"><sub>Shown with sample data.</sub></p>

## What it does

- **Forecasts when your disk fills.** Free space is checked every hour and saved once a day. The forecast follows your typical daily change over the last two weeks, so one big download or cleanup doesn't throw it off.
- **Shows the trend.** A small chart at the top of the menu, and a Forecast window with 2-week, 30-day, and 4-month views, the projected full date, and the lowest point.
- **Says what changed.** After each scan it saves folder sizes, so it can show which folders grew since any day in the chart, down to the subfolder that did it.
- **Explains System Data.** Local Time Machine snapshots, purgeable space, swap, the Spotlight index, simulators, Apple Intelligence and Siri models, and Docker. Each part you can clear has a fix that uses Apple's or the tool's own command.
- **Reclaims space safely.** Caches (including the ones VS Code, Cursor, Slack, and Figma keep with their data), logs, Xcode leftovers, package manager caches, what coding agents leave behind (npx packages like MCP servers, Playwright and agent-browser browsers, older Claude Code versions, and temp files from Claude Code sessions idle for 2 days, which can reach tens of gigabytes), files in your own temporary folder that nothing has changed in 3 days, build folders in old projects, build output that makes itself again on the next run (like `.next` and DerivedData) once nothing has written to it for a day, git worktrees with nothing left only in them (clean, pushed, already merged, no submodules, nothing git ignores except build folders, and unused for 2 days), and git's records of deleted worktrees are listed as **Safe to clear**. Big downloads, disk images, VMs, local AI models, editor data for deleted projects, build folders that hold something a rebuild wouldn't bring back (a git checkout inside, files git tracks, or files git doesn't ignore), the other git worktrees left by coding agents (each with what removing it would lose: changed files, commits no remote has), and large folders that look like copies of another (the same file names and exact sizes, with the largest files' contents compared; APFS clones cost nothing and aren't listed) are **Worth a look** and never selected for you. Files go to the Trash, where a cleanup can be undone, or, if you choose **Delete Immediately**, are deleted right away. Anything a running app still has open is left alone, with the app named so you can quit it.
- **Warns you before the disk fills.** A notification when the forecast says full within a week, or space runs low, naming what grew most this week and how much emptying the Trash would get back. At most once a day, and you can turn it off in Settings. It checks free space every five minutes, and every minute while space is low or falling fast. If free space is falling fast enough to run out within the hour, it says so right away (at most every 15 minutes). And when free space falls under 5 GB, and again under 1 GB, it tells you once each time, even if it already warned you that day.
- **Helps keep room for your next project.** Choose a free-space target (50 GB by default) and get up to a week's notice before crossing it. Trash gets its own reminder at 10 GB, even when the disk has plenty of room. **My Cleanup Plan…** in the menu prepares a short list of rebuildable categories, starting with Trash and stopping when there's enough estimated space to cover the target and a week at your recent pace. Tool-managed stores stay separate. A weekly check-in appears only with at least 10 GB to reclaim or substantial folder growth. Maintenance prompts are limited to one a day; dismiss a suggestion or snooze until Saturday morning. Urgent warnings remain independent.
- **Offers optional weekly maintenance.** In Settings › Maintenance, explicitly choose idle build output, Xcode DerivedData, or logs and a minimum inactivity period (7–90 days). Preview eligibility before enabling. Starting a week later, at a completed scan while plugged in and the app is in the background, eligible files move to Trash with the existing safety checks and a final inactivity check. The last 30 runs stay in the cleanup plan's History, including skips. Nothing is permanently deleted automatically; Settings explains Finder's separate 30-day Trash policy.
- **Works from Terminal.** The [`diskforecast` command](#command-line) gives you, or an AI agent, the forecast, what changed, and the cleanup list.
- **Counts accurately.** APFS clones and hard links are counted once, so totals match what the disk really spends.
- **Zero telemetry.** Checking for updates is the only time it goes online, unless you turn on worktree pull requests or agent analysis (below).

## Install

Requires macOS 14 Sonoma or later, on Apple silicon or Intel.

**Homebrew:**

```sh
brew install --cask coreyhaines31/tap/diskforecast
open -a "Disk Forecast"
```

**Or download:** get `DiskForecast-<version>.dmg` from [Releases](https://github.com/coreyhaines31/diskforecast/releases/latest), open it, and drag **Disk Forecast** to **Applications**. Then open it from Applications.

**Or ask your coding agent.** Paste this into Claude Code, Codex, or another agent that can run commands on your Mac:

```text
Install Disk Forecast, a free macOS menu bar app (https://github.com/coreyhaines31/diskforecast), on this Mac:

1. Check that macOS is 14 or later with `sw_vers -productVersion`. If it's older, stop and tell me.
2. If Homebrew is installed (`command -v brew`), run:
   brew install --cask coreyhaines31/tap/diskforecast
   Otherwise, install the latest release from GitHub:
   url=$(curl -fsSL https://api.github.com/repos/coreyhaines31/diskforecast/releases/latest | grep -o 'https://[^"]*\.dmg' | head -1)
   curl -fsSL -o /tmp/DiskForecast.dmg "$url"
   mnt=$(mktemp -d) && hdiutil attach -nobrowse -quiet /tmp/DiskForecast.dmg -mountpoint "$mnt"
   cp -R "$mnt/Disk Forecast.app" /Applications/ && hdiutil detach -quiet "$mnt" && rm /tmp/DiskForecast.dmg
3. Check it's notarized: `spctl --assess --type exec -v "/Applications/Disk Forecast.app"` should say "Notarized Developer ID".
4. Open it: `open -a "Disk Forecast"`.
5. Open the Full Disk Access settings for me:
   open "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles"
   Then tell me to turn on Disk Forecast there (it's optional), that its tape reel icon with my free space is now in the menu bar, and that from now on I can ask you why my disk is filling up or what's safe to clear. You'll use the `diskforecast` command (see `diskforecast --help`; if it isn't on the PATH, it's at "/Applications/Disk Forecast.app/Contents/MacOS/diskforecast").

6. Ask me whether future agent sessions should know about it. Only if I say yes, append this to your own global instructions file (~/.claude/CLAUDE.md for Claude Code, ~/.codex/AGENTS.md for Codex), unless it's already there, and tell me which file you changed:

   ## Disk space
   Disk Forecast is installed. For disk questions, or on "No space left on device", run `diskforecast status`, then `diskforecast cleanup` (see `diskforecast --help`; if it isn't on the PATH, it's at "/Applications/Disk Forecast.app/Contents/MacOS/diskforecast"). Only move things to the Trash when I say so.

Apart from that, don't change any other settings and don't delete anything.
```

The app is signed with a Developer ID and notarized by Apple, so it opens without warnings. It updates itself through [Sparkle](https://sparkle-project.org). It isn't on the App Store because the App Store's sandbox can't measure the whole disk.

## First run

1. **Open the app.** It has no Dock icon. Look for a tape reel icon with your free space (like **142 GB**) in the menu bar, near the clock.
2. **Choose how much it can see.** A window asks for **Full Disk Access**. It's optional:
   - **Open System Settings** → turn on **Disk Forecast** under Privacy & Security › Full Disk Access (click **+** and choose it from Applications if it isn't listed) → come back. The app notices on its own.
   - **Continue with home folder only** to measure just your home folder. Folders macOS guards, like Mail, Messages, and other apps' containers, are skipped and show up as unexplained space.
3. **Allow Desktop, Documents, and Downloads if macOS asks.** Without Full Disk Access, macOS asks once for each of these folders. Click **Allow** so they're included.
4. **Wait for the first scan.** The menu shows **Measuring… N files** while it works. A home folder with a few million files takes one to two minutes. After that it scans twice a day on its own.
5. **Leave Launch at login on.** It's on from the first launch, so the daily readings keep coming after a restart. You can turn it off in **Settings… › General**.

What to expect over the first days:

| When | What you'll see |
|---|---|
| Right away | Free space, the folders taking the most space, and how much is Safe to clear |
| Day 2 | The chart has its first line |
| Day 3 | The forecast: "Full in ~41 days", "Steady", or "Free space growing" |
| After scans on two different days | **What changed** in the Forecast window, and "Grew most this week" in the menu |

## Using it

Click the menu bar item:

- **Free space and the forecast** at the top, with a **Low on space** warning when you're under 10% (or 20 GB) free. Click the warning to open Cleanup.
- **The chart.** Click it, or choose **Forecast…**, to open the Forecast window.
- **Taking the most space:** the five biggest folders. Each one lists what Cleanup knows inside it, which opens Cleanup at that item, and Show in Finder. When Cleanup doesn't know a folder, **Suggest a Rule…** opens a GitHub issue filled in with its location and size, for you to edit and send.
- **Safe to clear: 12 GB…** moves everything in the Safe to clear group to the Trash, after a confirmation that lists what's included.
- **Open Cleanup…** to review both groups and pick exactly what to move. **Copy Agent Prompt** copies what you picked as instructions for a coding agent like Claude Code or Codex instead: only those paths, each checked first, with git checks before a checkout goes.
- **System Data…** to see what macOS counts as System Data and fix the parts you can.
- **Rescan** to measure again now.

**Getting the space back.** Moving files to the Trash doesn't free space until the Trash is emptied. The menu shows what's in the Trash (**Empty Trash: 8.4 GB…**), and emptying it from there works even on items Finder gives up on, like folders whose path is too long. Emptying needs Full Disk Access. If the disk is too full to use the Trash at all, the result offers **Delete Instead**.

**System Data fixes** run real commands, like `tmutil deletelocalsnapshots` or `xcrun simctl runtime delete`. Each one shows the exact command and asks you to confirm. Some ask for your administrator password.

**Settings:**

- **General:** Launch at login · what the menu bar shows (free space, percent free, or icon only) · automatic update checks.
- **Maintenance:** Free-space target · Trash reminder threshold · useful weekly check-ins · notification permission · optional automatic maintenance by category and inactivity period.
- **Scanning:** Full Disk Access status · how long a project must be untouched before its build folders count as Safe to clear (30 days by default) · Rescan Now.
- **Agent:** Choose a signed-in Claude Code or Codex CLI and turn on automatic analysis. For another agent, choose a trusted executable that reads a prompt from standard input and writes advice to standard output. It runs with your permissions. Use absolute paths inside scripts because the app doesn't load your shell profile.

### Ask an agent when space runs low

At **10% free or less** (the default threshold), the running app uses its bundled `diskforecast scan --wait`, `changes` and `cleanup --target` to ask for a plan to get back to 11% free. It scans your home folder with the app's existing access and exclusions. Click the notification or open **Settings › Agent › Open Last Report** to review the answer. Disk Forecast doesn't carry out the suggestions. This is a periodic check, not a hard limit. Set it to 12% free for earlier notice.

The rule runs once per crossing, even across restarts. It resets when a reading goes above your threshold. To retry after a failure, switch it off and on. The agent may send disk usage, paths and cleanup details to its provider and incur charges.

## Command line

The `diskforecast` command reads the forecast, what changed, and the cleanup list from Terminal, so you, a script, or an AI agent like Claude Code or Codex can answer "why is my disk full?" and reclaim space without clicking through the menu. There's a friendlier walkthrough at [diskforecast.com/command-line](https://diskforecast.com/command-line).

```sh
diskforecast status                 # free space, the forecast, and what's safe to clear
diskforecast status --need 5GB      # is there room for 5 GB, with 20 GB still free after it?
diskforecast changes --days 30      # which folders grew, down to the subfolder that did it
diskforecast cleanup                # what you can reclaim, with an ID and an explanation for each
diskforecast cleanup --summary --path ~/code/app   # just the totals for one project, no paths
diskforecast trash xcode-derived-data package-caches        # shows what would move
diskforecast trash xcode-derived-data package-caches --yes  # moves it to the Trash
diskforecast undo                   # puts back everything the last trash run moved
diskforecast purge 20261207-143012-3fa9c1        # shows what deleting that trash batch would free
diskforecast purge 20261207-143012-3fa9c1 --yes  # deletes just that batch from the Trash, for good
```

- **`status`** shows free space (and how much of it is purgeable, which is why it can read higher than `df`), the forecast, a low-space warning, and how much is Safe to clear. With `--need 5GB` (or `500MB`, `1.5TB`) it checks whether that much fits and still leaves 20 GB free, says how much to clear if it doesn't, and exits with status 3 when there isn't room, so an agent can check before a large download, install, or build.
- **`changes`** compares the folder sizes saved after each scan, over the last 7 days or `--days N`. It also shows how much changed outside your home folder (System Data, other accounts, and apps).
- **`cleanup`** lists the same items as the Cleanup window, grouped into **Safe to clear** and **Worth a look**, each with an ID, its size, and why it's listed.
  - For agents, any of these options returns a bounded `cleanupReport` instead of the whole list: `--summary` (totals per group and item, no paths), `--group safeToClear|worthALook`, `--id <item>`, `--path <folder>` (only entries at or under it), `--min-size 1GB`, `--older-than 30d` (only entries known to be that old, like default-named screenshots), `--eligible` (only what `trash` could move now: not reclaimed with a tool, and not open in a running app), `--limit N` (50 by default), and `--cursor <nextCursor>`. `--group`, `--id`, and `--candidate` take a comma-separated list or can be repeated.
  - The report always has `total` (the whole list) and `matched` (what the filters kept) as counts and bytes, so nothing is left out silently: `omitted` counts the matched entries not on this page, and `nextCursor` gets the next page. Pages run largest first, then by path, and a cursor only works on the `snapshot` it came from. After a scan or a trash run, the cursor is refused rather than skipping or repeating entries.
  - Each entry is a candidate with an `id` like `stale-builds:3f9a0c1d2e4b`, the same in every scan that lists that path under that item. `--candidate <id>` fetches just those, and `missing` names any that aren't on the list anymore.
  - `scannedAt`, `ageSeconds`, `scanning`, and `stale` say how fresh the list is. When it's more than 12 hours old or a scan is running, `nextAction` says what to run first (`diskforecast scan --wait`).
  - Without any of these options, `cleanup --json` returns the full list exactly as before.
- **`trash`** takes item IDs or paths from the cleanup list. Without `--yes` it only shows what it would move. It refuses anything that isn't on the list, and like the app it only ever moves things to the Trash. Empty the Trash to get the space back.
- **`undo`** puts back everything the last trash run moved, whether it ran from Terminal or the Cleanup window. If an app has already made a new folder in the same place, that item stays in the Trash.
- **`purge`** deletes one trash batch from the Trash for good, so the space comes back without emptying anything else in the Trash. Each `trash --yes` run prints its batch ID, and its `--json` has `batch` and `items` (where each thing was and where it is in the Trash). Disk Forecast keeps that record in `~/Library/Application Support/Disk Forecast/Trash Batches` for 30 days, so a later command can name the batch. Without `--yes` it lists each item, whether it's ready, and `estimatedBytes`. It refuses the whole batch if anything in it was put back, renamed, or replaced since it moved, leaves what a running app has open, and can't be undone. Disk Forecast does the deleting with its own access, so the terminal doesn't need Full Disk Access. The result shows `deletedBytes` (what the items measured) next to `measuredFreedBytes` (how much free space actually grew), since the two can differ.
- **`scan`** measures again (`--wait` waits until it's done), and **`open forecast`**, **`open cleanup`**, **`open system-data`**, or **`open settings`** shows a window.
  - Each scan has a job ID, and `status --json` and `scan --json` report it under `scan`: its phase (`measuring`, `listing`, `done`, or `cancelled`), elapsed seconds, when it last made progress, and how many files, bytes, and folders it has measured. Asking for a scan while one is running joins it (`"attached": true`) instead of starting another.
  - `--timeout 5m` (or `90`, `90s`, `1h`) waits at most that long. If the scan is still going, it prints where it got to and exits 4, and `diskforecast scan --wait --job <id>` picks up where it left off without starting a new scan. `--job <id>` on its own just reports that scan.
  - `--jsonl` prints a JSON line every couple of seconds while the scan runs (`{"event":"progress","scan":{…}}`), then one with the result (`{"event":"result","response":{…}}`).
  - `--cancel` stops a running scan. Nothing it measured is saved, so the last complete scan, its cleanup list, and the folder sizes `changes` compares stay as they were.
  - `diskforecast scan <id or path>…` measures just those cleanup items or entries again, in seconds, for an urgent cleanup that can't wait for the whole home folder. Moving them still goes through `trash`, which checks each one again first.
- Every `--json` answer (except `open`) has `freshness`: `fresh`, `stale` (the last complete scan is over 12 hours old), or `none`, with when it was measured and whether a new scan is running. `cleanup` also notes a stale list, and entries measured again on their own carry `measuredAt`. A refusal because a scan or cleanup is already running has `"busy": true`.
- **`reclaim <id>`** is for items a tool owns, like the pnpm store, Go's module cache, or Docker. Without `--yes` it shows the exact command, what it needs, and what it removes and keeps. With `--yes` it runs that command directly (never through a shell) and reports how much free space actually grew. It never starts Docker or anything else that isn't already running, and it never deletes Docker's disk image, which holds your volumes.
- **`capabilities`** shows the running app's version, this command's version, the protocol version they speak, and every operation they support. When they don't match it says so, and with `--json` every answer carries `appVersion` and `protocolVersion`.
- Add `--json` to any command for output a script or agent can read. If Disk Forecast isn't running, the command opens it in the background.
- The command exits 0 when it worked, 1 for an error, 3 when `status --need` finds there isn't room, and 4 when `scan --timeout`, `--job`, or `--jsonl` finds the scan still going when its wait runs out, or Disk Forecast busy with a cleanup.

**When the disk is too full for the Trash:** moving to the Trash needs a little free space, so on a full disk `trash --yes` can fail with "No space left on device" (ENOSPC). Its `--json` then has `"diskFull": true`, and whatever did move is listed with its batch. To get room back, purge a batch that's already in the Trash with `diskforecast purge <batch> --yes`, then run `trash` again. If that still isn't enough, stop and tell the user. The command never deletes outright: deleting an already-reviewed selection without the Trash is the user's decision, made in Disk Forecast's Cleanup window (**Delete Immediately**, or **Delete Instead** after a move fails). Agents shouldn't fall back to `rm`.

### For agents: the local API

Everything below is in `--json` output. New fields are only ever added; older apps leave them out.

- `diskforecast capabilities --json` → `capabilities`: `appVersion`, `cliVersion`, `protocolVersion`, `cliProtocolVersion`, `operations` (each with `name`, `usage`, `changesThings`, `needsConfirmation`), `trashPurge` (`true` when the command can delete one named trash batch with `diskforecast purge <batch> --yes`; emptying the whole Trash stays in the app, where the person does it), and `mismatches` (plain sentences, empty when everything matches).
- Each `cleanup` item has `maintenance`:
  - `kind`: `trash` (use `diskforecast trash`), `toolCommand` (the owning tool's own command), or `openApp` (the person removes things in that app).
  - `prerequisites`: each with `kind` (`executable`, `daemon`, `app`), `name`, `state` (`met`, `missing`, `unknown`), `path` where found, and `detail`. A daemon that isn't running, like Docker, is `missing`. Disk Forecast never starts it.
  - `inspect`: a read-only command as an argument list, like `["pnpm","store","path"]` or `["docker","system","df"]`.
  - `operation`: `argv` (run it directly, not through a shell), `runWith` (the `diskforecast reclaim` command that runs it and measures the result), `effect` (`trash`, `prune`, `clear`, `open`), `scope`, `consequences`, `reversible`, and `needsConfirmation` (always `true`: show the person and ask first). Missing when there's nothing safe to run.
  - `reclaim`: `logicalBytes` (what it takes up), `estimate` (`eligible` with `estimatedBytes`, or `unknown`), and a `note`. A pnpm store's size is not an estimate: a prune removes only what nothing uses, so it is `unknown`.
- `diskforecast reclaim <id> --yes --json` → `reclaim`: `executable`, `exitStatus`, `output` (its last 2,000 characters), `freeBytesBefore`, `freeBytesAfter`, and `measuredReclaimedBytes`, which is how much free space actually grew (anything else writing at the same time counts too).

**Installing the command:** Homebrew links it for you. If you installed from the DMG, open **Settings… › General** and click **Install…** next to **diskforecast command** (macOS asks for your password), or link it yourself:

```sh
sudo mkdir -p /usr/local/bin
sudo ln -sf "/Applications/Disk Forecast.app/Contents/MacOS/diskforecast" /usr/local/bin/diskforecast
```

If you installed with Homebrew before the command existed, run `brew reinstall --cask diskforecast` once to link it.

**Telling your agents it's there:** in the same section, **Note for Claude Code** and **Note for Codex** add a short "Disk space" note to `~/.claude/CLAUDE.md` or `~/.codex/AGENTS.md`, so future sessions reach for `diskforecast status` and `diskforecast cleanup` instead of a slow `du` scan. **Add…** shows the exact text and file first, and only appends it to the end; **Remove** takes out just that note. It's the same note the install prompt above offers to add.

**For AI agents:** paste this into Claude Code or Codex, or add it to your `CLAUDE.md` or `AGENTS.md`:

```text
When my Mac is low on disk space, use the `diskforecast` command (run `diskforecast --help`). Start with `diskforecast status` and `diskforecast changes --days 30` to explain what's filling the disk, then `diskforecast cleanup` to see what can be reclaimed. Show me what you'd move and ask before running `diskforecast trash <id> --yes`. Never delete files directly.
```

### Use Disk Forecast from Claude Desktop

Download [`diskforecast.mcpb`](https://github.com/coreyhaines31/diskforecast/releases/latest/download/diskforecast.mcpb) and double-click it (or drag it onto Claude Desktop) to install the Disk Forecast extension. Then ask Claude things like *why is my disk full?*, *what filled it up this month?*, or *what can I safely clean up?*

The extension runs the `diskforecast` tool from your installed Disk Forecast app, so install Disk Forecast first. It only reads: Claude can't move or delete anything through it. The source is in [`mcpb/`](mcpb/); `cd mcpb && npm install && npm run pack` builds `mcpb/dist/diskforecast.mcpb`, and `npm test` calls every tool on your Mac.

## Privacy and safety

- Disk Forecast reads file sizes and names, not what's in your documents. To explain a few cleanup items it reads small records apps keep, like which project an editor's data belongs to or, when WhatsApp or Messages media is listed, the names of the chats it came from (a chat with no name is just "An unnamed chat"). Those names appear in the cleanup list, so if you use the `diskforecast` CLI or the Claude extension, your assistant sees them too.
- By default the only network request is the update check, which fetches a small feed from this repo's GitHub releases. You can turn automatic checks off in Settings. If you turn on **Show worktrees' pull requests** in Settings › Scanning (it's off by default), Disk Forecast also runs your own `gh` command to ask GitHub for the pull requests of each repository your git worktrees come from; it sends the repository names, never your branch names or files. **Settings › Agent** separately opts into sharing scan reports with your chosen agent.
- Files go to the Trash unless you choose to delete them, and every deletion asks first. It refuses anything outside your home folder, your home folder itself, and the standard folders in it (like Documents or Library).
- It never scans cloud drives (iCloud Drive, Dropbox, Google Drive), so it never downloads cloud-only files.
- Its history lives in `~/Library/Application Support/Disk Forecast/`.

## Troubleshooting

**I can't see it in the menu bar.**
On a MacBook with a notch, macOS hides menu bar items that don't fit. Quit an app or two, or ⌘-drag other icons out of the way. Then ⌘-drag Disk Forecast where you want it. If it's not running, open it from Applications.

**It's been "Measuring…" for a long time.**
macOS may be waiting on a permission prompt (Desktop, Documents, or Downloads). Look for the prompt and answer it. Folders still waiting after a few seconds are skipped and measured on their own, so the rest of the scan finishes.

**Its numbers don't match Finder or Storage settings.**
- **Purgeable space:** Finder and Storage settings count purgeable space as available. The System Data window shows how much of it there is.
- **Clones and hard links:** Disk Forecast counts these once, so a folder full of APFS clones can look smaller here than in Finder. That's the space the disk actually uses.
- **Home folder only:** without Full Disk Access, guarded folders aren't measured.

**I cleared space but free space didn't go up.**
Empty the Trash. If it still doesn't go up, local Time Machine snapshots may be holding the deleted files. You can see and remove them in **System Data…**.

**It says "Forecast ready in 2 days".**
It needs three daily readings. Keep it running (leave Launch at login on) and the forecast appears.

**How do I update?**
It checks for updates on its own. You can also choose **Check for Updates…** from the menu, or run `brew upgrade --cask diskforecast`.

**How do I uninstall it?**
Quit it from the menu, then either:

```sh
brew uninstall --cask --zap diskforecast
```

or move **Disk Forecast** from Applications to the Trash, then remove `~/Library/Application Support/Disk Forecast` and `~/Library/Preferences/app.diskforecast.DiskForecast.plist`. Remove it from Full Disk Access in System Settings too, if you added it. If you linked the command yourself, also run `sudo rm /usr/local/bin/diskforecast`.

Something else? [Open an issue](https://github.com/coreyhaines31/diskforecast/issues/new/choose).

## Building from source

Requires Xcode 16 or later and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```sh
git clone https://github.com/coreyhaines31/diskforecast.git
cd diskforecast
brew install xcodegen swiftlint
xcodegen generate                 # creates DiskForecast.xcodeproj from project.yml
```

Run the tests (no signing needed):

```sh
xcodebuild -project DiskForecast.xcodeproj -scheme DiskForecast \
  -derivedDataPath build/DerivedData CODE_SIGNING_ALLOWED=NO test
swiftlint --strict
```

Build an app you can run on your own Mac, signed locally instead of with a team:

```sh
xcodebuild -project DiskForecast.xcodeproj -scheme DiskForecast \
  -derivedDataPath build/DerivedData DEVELOPMENT_TEAM="" CODE_SIGN_IDENTITY="-" build
open "build/DerivedData/Build/Products/Debug/Disk Forecast.app"
```

In Xcode, open `DiskForecast.xcodeproj`, choose your own team (or "Sign to Run Locally") under Signing & Capabilities, and run.

A development build uses the same app ID and data folder as the installed app, so quit one before running the other. Full Disk Access is granted per copy of the app.

**Where things live:**

- `Packages/DiskForecastCore`: the scanner, forecast, cleanup catalog, Trash rules, folder snapshots, and System Data parsers, with unit tests. Most logic changes happen here.
- `DiskForecast/`: the app. The menu, windows, and settings (AppKit and SwiftUI).
- `site/`: the website at diskforecast.com, generated by `python3 site/_build/render.py`.
- `Scripts/`: the release script and the icon renderer.

See [CONTRIBUTING.md](CONTRIBUTING.md) before opening a pull request. Maintainers: releases are covered in [RELEASING.md](RELEASING.md).

## License

[FSL-1.1-MIT](LICENSE) © Corey Haines. Free to use and modify, including at work. You can't resell it or build a competing product from it. Each release becomes MIT two years after it ships.

The Disk Forecast name and icon are covered by the [trademark policy](TRADEMARK.md).
