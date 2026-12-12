# Content for the alternative pages, the System Data guide, and the privacy page.
# Competitor facts trace to ~/.config/makerskills/deep-research/archive/2026-10-05-macos-menubar-wifi-and-storage-apps.md.
# Anything that file doesn't support is shown as "—" in the tables. Keep it honest.
#
# Copy rules: never "optimize", "boost", "speed up", or "junk"; say "reclaim" and "explain".
# Say "free, source available" and "source on GitHub", never "open source".

PAGES = [
    # ------------------------------------------------------------------ DiskBuddy
    {
        "slug": "diskbuddy",
        "competitor": "DiskBuddy",
        "title": "DiskBuddy for Mac, compared with a free alternative",
        "description": "DiskBuddy is a capable paid disk app for Mac. Disk Forecast is the free, source-available DiskBuddy alternative that tells you when your disk will be full.",
        "eyebrow": "DiskBuddy alternative",
        "h1": "DiskBuddy shows where the space went. Disk Forecast shows <em>when it runs out.</em>",
        "lede": "DiskBuddy launched in September 2026 and has shipped fast since, adding a finder for local AI models in its 3.0 release. It's a strong paid app. Disk Forecast is the free one that warns you weeks before your disk fills.",
        "tldr": "Pick DiskBuddy if you want the biggest toolbox in one paid app, including duplicates, compression, and a Windows license on the same key. Pick Disk Forecast if you want a countdown to a full disk, System Data explained with Apple's own fixes, and the source on GitHub, for free.",
        "card_title": "DiskBuddy",
        "card_blurb": "The closest match. Paid, fast-moving, and packed with tools.",
        "cta": "Get the forecast, free.",
        "faqs": [
            ("How much does DiskBuddy cost?", "As of November 16, 2026, DiskBuddy's site lists it at $9 once while 400 launch copies last, then $49, with one key for Mac and Windows and no free tier. Check DiskBuddy's site for the current price."),
            ("Does DiskBuddy move files to the Trash?", "Yes. DiskBuddy sends deletions to the Trash, and so does Disk Forecast, unless you choose Delete Immediately."),
            ("Does DiskBuddy tell you when your disk will be full?", "We couldn't find a forecast in DiskBuddy's own materials as of October 2026. In Disk Forecast it's the headline feature: a countdown in the menu bar, built from your own daily history."),
            ("Is Disk Forecast free?", "Yes, at home or at work, with no account. The source is on GitHub and the app collects no telemetry."),
        ],
        "sections": [
            {"id": "why", "html": """
        <h2>What DiskBuddy does well</h2>
        <p>DiskBuddy launched on September 5, 2026, changed hands about a month later, and shipped version 2.0 on September 23 and 3.0 on October 4. It's ambitious. There's an overview, a space map, a tiered cleanup list, duplicates, apps, a monitor, snapshots, activity, compression, a menu bar item, and a finder for local LLM models.</p>
        <p>It sends deletions to the Trash, it scans about 3 million files in roughly 20 seconds by its own numbers, and one license covers a Mac and a Windows PC.</p>
        <h3>Where it stops</h3>
        <p><strong>It's paid, and the price has moved.</strong> Its site now lists $9 for 400 launch copies, then $49, with no free tier or trial.</p>
        <p><strong>It answers “what's using my space?”</strong> We couldn't find anything in its materials that answers “when will I run out?”, which is the question Disk Forecast is built around.</p>
        <p><strong>System Data gets a guide, not a breakdown.</strong> DiskBuddy's site links to an article about System Data, and its Snapshots feature compares a saved scan with today's. Disk Forecast breaks System Data into every part it can measure, explains each in plain English, and fixes it with Apple's own tools.</p>
            """},
            {"id": "compare", "lit": True, "html": """
        <h2>Disk Forecast vs DiskBuddy</h2>
        <p>DiskBuddy facts come from its launch and release posts, September to October 2026, and its site, checked November 16, 2026.</p>
        {{TABLE}}
        <h3>What DiskBuddy does better</h3>
        <p>Breadth. Duplicates, an apps view, compression, activity history, and a Windows version on the same license. If you want one paid app that does all of it, DiskBuddy is a good one.</p>
        <h3>What Disk Forecast does better</h3>
        <p>It tells you ahead of time. Free space and a countdown sit in the menu bar, System Data comes with a plain-English explanation for every part, and the whole thing is free with the source on GitHub.</p>
            """, "table": [
                ("Price", "Free", "$9 for 400 launch copies, then $49"),
                ("Tells you when the disk will be full", "Yes, in the menu bar", "—"),
                ("System Data broken down", "Every part, in plain English, with Apple's fixes", "A guide on its site"),
                ("Cleanup sorted by risk", "Yes", "Yes"),
                ("Deletes go to the Trash", "By default", "Yes"),
                ("Finds local AI models", "Ollama, LM Studio, Hugging Face", "Yes"),
                ("Duplicate finder", "No", "Yes"),
                ("Windows version", "No", "Yes, same license"),
                ("Source available", "Yes, on GitHub", "—"),
                ("Telemetry", "None", "—"),
            ]},
            {"id": "switch", "html": """
        <h2>Trying it takes a minute</h2>
        <ol class="steps">
          <li><b>Install Disk Forecast.</b> <code>brew install --cask coreyhaines31/tap/diskforecast</code>, or download the app from GitHub and drag it to Applications.</li>
          <li><b>Let it learn for 3 days.</b> Free space shows in the menu bar right away. The forecast appears after 3 days of history.</li>
          <li><b>Open System Data….</b> See what macOS has been filing under the gray bar, and fix the parts worth fixing.</li>
          <li><b>Keep DiskBuddy if you use its extras.</b> They don't conflict. Plenty of people will want both.</li>
        </ol>
            """},
        ],
    },
    # ------------------------------------------------------------------ DaisyDisk
    {
        "slug": "daisydisk",
        "competitor": "DaisyDisk",
        "title": "DaisyDisk for Mac, compared with a free alternative",
        "description": "DaisyDisk is the $9.99 disk visualizer for Mac. Disk Forecast is a free, source-available DaisyDisk alternative that tells you when your disk will be full.",
        "eyebrow": "DaisyDisk alternative",
        "h1": "DaisyDisk draws the map. Disk Forecast <em>reads the weather.</em>",
        "lede": "DaisyDisk is the visual standard for seeing what's on a Mac's disk, and $9.99 once is a fair price. It answers “what's using my space?” Disk Forecast answers the question that comes first: “when will I run out?”",
        "tldr": "Keep DaisyDisk if you love exploring your disk as a picture and dragging folders out by hand. Get Disk Forecast for a countdown in the menu bar, a plain-English breakdown of System Data, and a cleanup list sorted by risk. One costs $9.99, the other is free, and they get along fine.",
        "card_title": "DaisyDisk",
        "card_blurb": "The visual standard. A $9.99 picture of your disk, sold on the App Store and direct.",
        "cta": "Know before it's full.",
        "faqs": [
            ("How much does DaisyDisk cost?", "$9.99, one-time. It's sold on the Mac App Store and directly from its developer."),
            ("What's the difference between DaisyDisk's App Store and direct versions?", "The App Store build runs in Apple's sandbox, so it can't scan as an administrator or see hidden and system files. The direct build can. Disk Forecast skips the App Store for the same reason."),
            ("Is DaisyDisk still updated?", "Yes. It shipped an update in July 2026."),
            ("Is Disk Forecast free?", "Yes, at home or at work, with no account. The source is on GitHub and the app collects no telemetry."),
        ],
        "sections": [
            {"id": "why", "html": """
        <h2>What DaisyDisk does well</h2>
        <p>DaisyDisk turns your disk into a picture you can click through. Big folders look big, you drill in, and you drag what you don't want to a collector at the bottom. It's been the visual standard on the Mac for years, and it's still maintained, with an update as recent as July 2026.</p>
        <p>It costs $9.99 once, with no subscription.</p>
        <h3>Where it stops</h3>
        <p><strong>It's a snapshot.</strong> DaisyDisk shows you what's on the disk right now. Most people open it when they're already out of space. Disk Forecast sits in the menu bar the rest of the time and tells you weeks ahead.</p>
        <p><strong>The App Store version sees less.</strong> In Apple's sandbox it can't scan as an administrator or see hidden and system files, which is why DaisyDisk also sells a direct build. Know which one you have.</p>
        <p><strong>The judgment is yours.</strong> A picture shows size, not meaning. Disk Forecast sorts what it finds into “Safe to clear” and “Worth a look,” with a one-line explanation of every item.</p>
            """},
            {"id": "compare", "lit": True, "html": """
        <h2>Disk Forecast vs DaisyDisk</h2>
        <p>DaisyDisk facts come from its own site and App Store listing as of October 2026.</p>
        {{TABLE}}
        <h3>What DaisyDisk does better</h3>
        <p>Exploring. If you want to see your whole disk as one picture and wander through it, nothing on the Mac is nicer to use.</p>
        <h3>What Disk Forecast does better</h3>
        <p>Warning you ahead of time, explaining System Data, and telling you what's safe to clear. It's also free, with the source on GitHub.</p>
            """, "table": [
                ("Price", "Free", "$9.99 one-time"),
                ("Tells you when the disk will be full", "Yes, in the menu bar", "—"),
                ("How it shows your disk", "Lists sorted by size, each item explained", "An interactive picture you click through"),
                ("System Data broken down", "Every part, in plain English, with Apple's fixes", "—"),
                ("Cleanup sorted by risk", "Yes", "—"),
                ("Deletes go to the Trash", "By default", "—"),
                ("Where to get it", "GitHub or Homebrew", "Mac App Store or direct"),
                ("Sees hidden and system files", "Yes", "Direct build only"),
                ("Source available", "Yes, on GitHub", "No"),
                ("Last update", "Actively developed", "July 2026"),
            ]},
            {"id": "switch", "html": """
        <h2>Using them together</h2>
        <ol class="steps">
          <li><b>Install Disk Forecast.</b> <code>brew install --cask coreyhaines31/tap/diskforecast</code>, or download the app from GitHub.</li>
          <li><b>Let the forecast build.</b> Free space shows right away. The countdown appears after 3 days of history.</li>
          <li><b>Clear the safe stuff first.</b> “Safe to clear” in the menu is everything that rebuilds on its own. Click it, confirm, and it's all in the Trash.</li>
          <li><b>Open DaisyDisk for the rest.</b> When you want to hunt for one forgotten 40 GB folder, a picture is still the fastest way to find it.</li>
        </ol>
            """},
        ],
    },
    # ------------------------------------------------------------------ CleanMyMac
    {
        "slug": "cleanmymac",
        "competitor": "CleanMyMac",
        "title": "CleanMyMac, compared with a free storage app for Mac",
        "description": "CleanMyMac costs $39.99 a year or $89.99 once. Disk Forecast is a free, source-available CleanMyMac alternative that warns before your disk fills.",
        "eyebrow": "CleanMyMac alternative",
        "h1": "CleanMyMac is a whole suite. Disk Forecast <em>reclaims space for free.</em>",
        "lede": "CleanMyMac is a big suite that costs $39.99 a year, or $89.99 once, on the Mac App Store. If what you actually need is room on your disk, you don't need to pay for it.",
        "tldr": "Stay with CleanMyMac if you use the whole suite and the price is worth it to you. If you mostly opened it to get disk space back, Disk Forecast does that part for free: it tells you when you'll run out, explains System Data, and sends what it clears to the Trash.",
        "card_title": "CleanMyMac",
        "card_blurb": "The big suite. From $39.99 a year, or $89.99 once.",
        "cta": "Reclaim space, free.",
        "faqs": [
            ("How much does CleanMyMac cost?", "On the Mac App Store (October 2026), CleanMyMac costs $9.99 a month or $39.99 a year, Plus costs $65.99 a year, and CleanMyMac X is a one-time $89.99. MacPaw's own store may differ, so check it for current plans."),
            ("Do I need a Mac cleaner app?", "For disk space, a careful tool helps when you're running low. Beyond that, usually not. macOS manages its own caches and memory, and on an SSD, free space doesn't change how a Mac runs until the disk is nearly full."),
            ("Can I use Disk Forecast and CleanMyMac together?", "Yes. They don't conflict. Disk Forecast only moves or deletes files when you ask it to."),
            ("Is Disk Forecast free?", "Yes, at home or at work, with no account. The source is on GitHub and the app collects no telemetry."),
        ],
        "sections": [
            {"id": "why", "html": """
        <h2>What CleanMyMac is</h2>
        <p>CleanMyMac is MacPaw's long-running Mac suite, with storage cleanup as one part of a larger set of tools. On the Mac App Store it costs $39.99 a year, $65.99 a year for Plus, or $89.99 once for CleanMyMac X (October 2026). Macworld reported a direct price of $47.50 a year for the Basic plan in July 2025, and some users pushed back on that change.</p>
        <p>If you use everything in it, that may be fine. Many people open it for one reason: the disk is full.</p>
        <h3>Do you need a cleaner at all?</h3>
        <p>Regulars on Apple's own support forums have warned against Mac cleaner apps for years, and they have a point. On a modern Mac with APFS and an SSD, there's nothing to tune. A Mac with 100 GB free runs the same as one with 300 GB free.</p>
        <p>The real reasons to clear space are practical: room for a macOS update, a project, a phone backup, a video export. That's what Disk Forecast is for. It tells you when you'll need the room, shows you what's taking it, and reclaims it safely.</p>
            """},
            {"id": "compare", "lit": True, "html": """
        <h2>Disk Forecast vs CleanMyMac</h2>
        <p>CleanMyMac prices come from its Mac App Store listing on October 6, 2026.</p>
        {{TABLE}}
        <h3>What CleanMyMac does better</h3>
        <p>Scope. It's a suite with many tools beyond storage, a polished interface, and a company behind it with a support team.</p>
        <h3>What Disk Forecast does better</h3>
        <p>It costs nothing, warns you before the disk fills, explains System Data in plain English, and uses Apple's own tools for system fixes. The source is on GitHub, so you can see exactly what it moves to the Trash.</p>
            """, "table": [
                ("Price", "Free", "$39.99 a year, or $89.99 once"),
                ("Tells you when the disk will be full", "Yes, in the menu bar", "—"),
                ("System Data broken down", "Every part, in plain English, with Apple's fixes", "—"),
                ("Deletes go to the Trash", "By default", "—"),
                ("System fixes use Apple's own tools", "Yes: tmutil, mdutil, xcrun simctl", "—"),
                ("Account needed", "No", "—"),
                ("Source available", "Yes, on GitHub", "No"),
                ("Telemetry", "None", "—"),
            ]},
            {"id": "switch", "html": """
        <h2>Switching</h2>
        <ol class="steps">
          <li><b>Install Disk Forecast.</b> <code>brew install --cask coreyhaines31/tap/diskforecast</code>, or download the app from GitHub.</li>
          <li><b>Clear what's safe.</b> The menu shows a “Safe to clear” total. Click it, confirm, and it all goes to the Trash.</li>
          <li><b>Look at System Data.</b> Snapshots, simulators, the Spotlight index: each one explained, each fix confirmed first.</li>
          <li><b>Decide on your plan.</b> If storage was the reason you subscribed, you can let it lapse. App Store subscriptions are canceled in your Apple Account settings, and MacPaw's account page handles ones bought directly.</li>
        </ol>
            """},
        ],
    },
    # ------------------------------------------------------------------ GrandPerspective
    {
        "slug": "grandperspective",
        "competitor": "GrandPerspective",
        "title": "GrandPerspective for Mac, compared with a free alternative",
        "description": "GrandPerspective draws a free treemap of your disk. Disk Forecast is the free GrandPerspective alternative that says when your Mac fills up and what to clear.",
        "eyebrow": "GrandPerspective alternative",
        "h1": "GrandPerspective shows the blocks. Disk Forecast <em>says what they are.</em>",
        "lede": "GrandPerspective is a free treemap: every file a rectangle, sized by the space it takes. It's a great way to spot one giant file. It won't tell you what that file is, whether it's safe to remove, or when your disk will fill.",
        "tldr": "Use GrandPerspective for a quick picture of everything on a drive. Use Disk Forecast to keep watch over your Mac's own disk, with a forecast in the menu bar, System Data explained, and a cleanup list sorted by risk. Both are free.",
        "card_title": "GrandPerspective",
        "card_blurb": "The free treemap. Every file a block, and the judgment is up to you.",
        "cta": "Know before it's full.",
        "faqs": [
            ("Is GrandPerspective free?", "Yes. GrandPerspective is a free disk visualizer for the Mac."),
            ("What is a treemap?", "A picture of a folder where every file is a rectangle sized by how much space it takes. Big files jump out, but the rectangles don't say what anything is."),
            ("How is Disk Forecast different?", "It lives in the menu bar, tracks free space every day, and tells you when you'll run out. When you need room, it lists what it found with a plain-English line for each item, sorted by how safe it is to clear."),
            ("Is Disk Forecast free?", "Yes, at home or at work, with no account. The source is on GitHub and the app collects no telemetry."),
        ],
        "sections": [
            {"id": "why", "html": """
        <h2>What GrandPerspective does well</h2>
        <p>GrandPerspective draws a folder or a whole drive as a treemap. Every file is a block, sized by the space it uses, so the giant movie export or the forgotten VM disk jumps out at a glance. It's free and has been around a long time.</p>
        <h3>Where it stops</h3>
        <p><strong>Blocks, not answers.</strong> A treemap shows size. It can't tell you that the big block is Xcode's build cache, that it rebuilds itself, and that clearing it is safe.</p>
        <p><strong>You have to remember to look.</strong> You open it when the disk is already full. Disk Forecast watches every day and tells you weeks ahead.</p>
        <p><strong>System Data stays a mystery.</strong> Snapshots, purgeable space, and simulator runtimes don't show up as tidy blocks. Disk Forecast breaks them out and explains each one.</p>
            """},
            {"id": "compare", "lit": True, "html": """
        <h2>Disk Forecast vs GrandPerspective</h2>
        {{TABLE}}
        <h3>What GrandPerspective does better</h3>
        <p>A whole-drive picture in one window. For finding the single biggest thing on a disk, a treemap is hard to beat.</p>
        <h3>What Disk Forecast does better</h3>
        <p>Everything after you spot the big block: what it is, whether it's safe, how to clear it without regret. Plus the forecast, so you're not doing this in a hurry.</p>
            """, "table": [
                ("Price", "Free", "Free"),
                ("Tells you when the disk will be full", "Yes, in the menu bar", "—"),
                ("How it shows your disk", "Lists sorted by size, each item explained", "A treemap of every file"),
                ("Explains what each item is", "Yes, in plain English", "—"),
                ("System Data broken down", "Every part, with Apple's fixes", "—"),
                ("Cleanup sorted by risk", "Yes", "—"),
                ("Source available", "Yes, on GitHub", "—"),
            ]},
            {"id": "switch", "html": """
        <h2>Using them together</h2>
        <ol class="steps">
          <li><b>Install Disk Forecast.</b> <code>brew install --cask coreyhaines31/tap/diskforecast</code>, or download the app from GitHub.</li>
          <li><b>Start with Safe to clear.</b> Caches, logs, and build folders in old projects, each explained, sent to the Trash after one confirm.</li>
          <li><b>Reach for the treemap when you're hunting.</b> If you're after one mystery file, GrandPerspective is still a great flashlight.</li>
        </ol>
            """},
        ],
    },
    # ------------------------------------------------------------------ OmniDiskSweeper
    # Targets "omnidisksweeper" (450/mo US, KD 5). Facts: omnigroup.com/more (its latest link serves 1.16), and the 1.16
    # app itself (lipo: x86_64 arm64; LSMinimumSystemVersion 11.0; signed by The Omni Group 2025-09-12, notarized), checked 2026-11-16.
    {
        "slug": "omnidisksweeper",
        "competitor": "OmniDiskSweeper",
        "title": "OmniDiskSweeper for Mac, compared with a free alternative",
        "description": "OmniDiskSweeper is the free size list from The Omni Group. Disk Forecast is a free alternative that says when your disk will fill, and why.",
        "eyebrow": "OmniDiskSweeper alternative",
        "h1": "OmniDiskSweeper lists the biggest files. Disk Forecast <em>says when you'll run out.</em>",
        "lede": "OmniDiskSweeper has been the plain, free way to find big files on a Mac for years: every folder, largest first, with a Trash button. Its latest version, 1.16, runs natively on Apple silicon and Intel and needs macOS 11 or later. Here's how it compares with Disk Forecast today.",
        "tldr": "OmniDiskSweeper is a quick, free size list, and version 1.16 runs natively on Apple silicon. Disk Forecast is free too, and adds a countdown to a full disk, System Data explained, and a cleanup list sorted by risk.",
        "card_title": "OmniDiskSweeper",
        "card_blurb": "The classic free size list, from The Omni Group.",
        "cta": "Know before it's full.",
        "faqs": [
            ("Is OmniDiskSweeper free?", "Yes. The Omni Group offers it as a free download from its website, with no purchase or account."),
            ("Does OmniDiskSweeper work on Apple silicon?", "Yes. Version 1.16, the latest download on Omni's site as of November 2026, is a universal app that runs natively on Apple silicon and Intel. It needs macOS 11 or later."),
            ("Is OmniDiskSweeper still updated?", "Yes. The latest version, 1.16, was signed in September 2025. Omni's page links to it as the latest download, alongside older versions for earlier macOS releases."),
            ("Is OmniDiskSweeper safe?", "It's signed and notarized by The Omni Group, and it moves files to the Trash when you ask it to. The risk is the same as with any size list: it shows how big something is, not whether you still need it."),
            ("Is Disk Forecast free?", "Yes, at home or at work, with no account. The source is on GitHub and the app collects no telemetry."),
        ],
        "sections": [
            {"id": "why", "html": """
        <h2>What OmniDiskSweeper does well</h2>
        <p>OmniDiskSweeper does one thing. It scans a drive and shows its folders in columns, sorted largest to smallest, like Finder's column view with sizes attached. Click the biggest folder, then the biggest folder inside that, and you find the 30 GB you forgot about in under a minute. Omni's own description is exactly that: it “shows you the files on your drive, largest to smallest, and lets you quickly Trash or open them.”</p>
        <p>It's free, it comes from The Omni Group, the company behind OmniFocus and OmniGraffle, and the app is signed and notarized. For a long time it was the first answer to “what's filling my Mac?”</p>
        <h3>Where it stops</h3>
        <p><strong>Updated, but still a snapshot.</strong> Version 1.16, signed in September 2025, runs natively on Apple silicon and Intel and needs macOS 11 or later. It still shows sizes as they are right now, with no history of what grew or when.</p>
        <p><strong>Sizes, not meanings.</strong> A list tells you a folder is 18 GB. It can't tell you that the folder is Xcode's DerivedData, that Xcode rebuilds it on the next build, and that clearing it is safe. Disk Forecast puts a one-line explanation next to everything it lists.</p>
        <p><strong>It waits for you.</strong> You open OmniDiskSweeper after macOS has already warned you. Disk Forecast checks free space every hour and tells you weeks ahead.</p>
            """},
            {"id": "compare", "lit": True, "html": """
        <h2>Disk Forecast vs OmniDiskSweeper</h2>
        <p>OmniDiskSweeper facts come from Omni's download page and the 1.16 app itself, checked in November 2026.</p>
        {{TABLE}}
        <h3>What OmniDiskSweeper does better</h3>
        <p>Drilling into any folder on any drive in a plain column view. If all you want is sizes, nothing is simpler, and it costs nothing.</p>
        <h3>What Disk Forecast does better</h3>
        <p>It watches your disk all day, explains what it finds, and breaks down System Data with Apple's own fixes. It's free, with the source on GitHub.</p>
            """, "table": [
                ("Price", "Free", "Free"),
                ("Latest version", "Actively developed", "1.16, signed September 2025"),
                ("Apple silicon", "Native", "Native"),
                ("Tells you when the disk will be full", "Yes, in the menu bar", "—"),
                ("How it shows your disk", "Lists sorted by size, each item explained", "Columns sorted by size"),
                ("System Data broken down", "Every part, in plain English, with Apple's fixes", "—"),
                ("Cleanup sorted by risk", "Yes", "—"),
                ("Deletes go to the Trash", "By default", "Yes"),
                ("Source available", "Yes, on GitHub", "—"),
            ]},
            {"id": "switch", "html": """
        <h2>Switching takes a minute</h2>
        <ol class="steps">
          <li><b>Install Disk Forecast.</b> <code>brew install --cask coreyhaines31/tap/diskforecast</code>, or download the app from GitHub and drag it to Applications.</li>
          <li><b>Look at the top folders.</b> The menu shows the five folders taking the most space, the same first look OmniDiskSweeper gives you, with free space beside it.</li>
          <li><b>Clear what's safe.</b> “Safe to clear” is everything that rebuilds on its own. Click it, confirm, and it all goes to the Trash.</li>
          <li><b>Let the forecast build.</b> After 3 days of history, the menu bar shows when your disk will be full, so next time you're not hunting in a hurry.</li>
        </ol>
            """},
        ],
    },
    # ------------------------------------------------------------------ WinDirStat, WizTree, TreeSize
    # Targets "windirstat for mac" (450/mo US, KD 0), plus "windirstat mac", "wiztree mac", and "treesize mac".
    # Facts, checked 2026-10-06: windirstat.net and its GitHub releases (2.9.2, Windows builds only); diskanalyzer.com/download
    # and /wiztreemac-vs-wiztree (WizTreeMac 1.00, 2026-09-16, macOS 12+, Universal); jam-software.com/treesize (Windows only).
    {
        "slug": "windirstat-mac",
        "competitor": "WinDirStat",
        "footer": "WinDirStat for Mac",
        "title": "WinDirStat for Mac: what to use instead on macOS",
        "description": "WinDirStat, WizTree, and TreeSize on Windows, and what to use on a Mac: WizTree's new Mac app, the treemap apps, and Disk Forecast, which is free.",
        "eyebrow": "WinDirStat for Mac",
        "h1": "WinDirStat for Mac doesn't exist. <em>Here's what does.</em>",
        "lede": "If you came from Windows, you probably reached for WinDirStat, WizTree, or TreeSize when the disk filled up. WinDirStat and TreeSize don't run on macOS. WizTree does now, as of September 2026. Here's what each does on Windows, and the closest tools on a Mac.",
        "tldr": "WinDirStat and TreeSize are Windows only. WizTree released a Mac version, WizTreeMac, in September 2026, free for personal use. For the WinDirStat treemap, GrandPerspective is the free Mac equivalent and DaisyDisk the polished paid one. Disk Forecast does what none of them lead with: it tells you when your Mac's disk will be full and explains what's safe to clear.",
        "card_title": "WinDirStat for Mac",
        "card_blurb": "WinDirStat, WizTree, and TreeSize, and what runs on a Mac.",
        "cta": "Know before it's full.",
        "faqs": [
            ("Is there a WinDirStat for Mac?", "No. WinDirStat is a free, GPL-licensed disk analyzer for Windows, and its October 2026 release, 2.9.2, ships Windows builds only. On a Mac, GrandPerspective draws the same kind of treemap for free."),
            ("Is WizTree available for Mac?", "Yes, since September 16, 2026. WizTreeMac 1.00 needs macOS 12 or later, runs natively on Apple silicon and Intel, and like the Windows version is free for personal use."),
            ("Is there a TreeSize for Mac?", "Not from JAM Software, which lists TreeSize for Windows only: a free edition for private use, plus paid Personal and Professional editions."),
            ("What's the closest thing to WinDirStat on a Mac?", "For the treemap, GrandPerspective or WizTreeMac, both free. For a list of the biggest folders with an explanation of each, Disk Forecast. For a quick look with nothing to install, Finder's Calculate all sizes."),
            ("Is Disk Forecast free?", "Yes, at home or at work, with no account. The source is on GitHub and the app collects no telemetry."),
        ],
        "sections": [
            {"id": "why", "html": """
        <h2>What WinDirStat, WizTree, and TreeSize do on Windows</h2>
        <p><strong>WinDirStat</strong> is the original. It scans a drive and shows three views at once: a folder list, a list of file types, and a treemap where, in its own words, “each rectangle represents a file,” sized by space and colored by type. It's free under the GNU GPL and still maintained; version 2.9.2 shipped in October 2026.</p>
        <p><strong>WizTree</strong> does the same job much faster on NTFS drives, because it reads the drive's Master File Table directly instead of opening every folder. It's free for personal use, and businesses buy a supporter license priced by staff size, from $25 to $500.</p>
        <p><strong>TreeSize</strong>, from JAM Software, adds reports, scheduled scans, and a duplicate finder. TreeSize Free covers private use. Personal is $25.20 per user per year, and Professional starts at $49.</p>
        <h3>What happens on a Mac</h3>
        <p>WinDirStat and TreeSize have no Mac version. WizTree is the exception: Antibody Software released WizTreeMac 1.00 on September 16, 2026, for macOS 12 and later, native on Apple silicon and Intel. Its site says it has almost all of the Windows version's features, including the treemap. APFS has no Master File Table, so on a Mac it uses macOS's bulk folder reading across several threads instead.</p>
            """},
            {"id": "compare", "lit": True, "html": """
        <h2>Disk Forecast vs WinDirStat, WizTree, and TreeSize</h2>
        <p>Facts come from each vendor's own site and WinDirStat's GitHub releases, checked in October 2026.</p>
        {{TABLE}}
        <h3>What the Windows tools do better</h3>
        <p>Treemaps. If you think in rectangles, WinDirStat's picture of a drive is hard to give up. On a Mac, WizTreeMac and GrandPerspective draw the same kind of map, and DaisyDisk draws rings instead.</p>
        <h3>What Disk Forecast does better</h3>
        <p>It's built for the Mac's own disk. It shows free space in the menu bar, tells you when you'll run out, explains each item it finds, and breaks System Data into parts with Apple's own fixes.</p>
            """, "grid": {"head": ["", "Disk Forecast", "WinDirStat", "WizTree", "TreeSize"], "min_width": 720, "rows": [
                ("Runs on macOS", "Yes, macOS 14 or later", "No", "Yes, as WizTreeMac, macOS 12 or later", "No"),
                ("Price", "Free", "Free", "Free for personal use", "Free for private use; paid from $25.20 a year"),
                ("Treemap", "No", "Yes", "Yes", "Yes"),
                ("Tells you when the disk will be full", "Yes, in the menu bar", "—", "—", "—"),
                ("Explains what each item is", "Yes, in plain English", "—", "—", "—"),
                ("System Data broken down", "Every part, with Apple's fixes", "Not a Mac app", "—", "Not a Mac app"),
                ("Source available", "Yes, on GitHub", "Yes, GPL", "—", "—"),
            ]}},
            {"id": "switch", "html": """
        <h2>The closest Mac tools</h2>
        <ul>
          <li><strong>For the treemap:</strong> <a href="/alternatives/grandperspective">GrandPerspective</a> is free, open source, and updated in September 2026. WizTreeMac is free for personal use. <a href="/alternatives/daisydisk">DaisyDisk</a> is $9.99 and draws rings instead of rectangles.</li>
          <li><strong>For finding what to delete:</strong> Disk Forecast lists the biggest folders and a cleanup list with a plain-English line for every item, sorted into “Safe to clear” and “Worth a look.” Everything goes to the Trash.</li>
          <li><strong>With nothing to install:</strong> <strong>System Settings › General › Storage</strong> sorts your disk by category, and Finder's <strong>Calculate all sizes</strong> shows folder sizes in list view. <a href="/how-to-check-storage-on-mac">How to check Mac storage</a> walks through both.</li>
        </ul>
        <h3>One difference to expect on a Mac</h3>
        <p>On APFS, a duplicated file can share space with the original, and macOS keeps purgeable space and local Time Machine snapshots that don't show up as ordinary files. So a Mac analyzer, Finder, and Storage settings can each show a different total. <a href="/disk-space-analyzer-mac">Disk space analyzers for Mac</a> explains why, and how Disk Forecast counts shared space once.</p>
            """},
        ],
    },
    # ------------------------------------------------------------------ Mole
    # Targets "mole mac" (350/mo US), "mole mac cleaner" (200), and "mole cleaner" (50). Facts, checked 2026-10-06:
    # github.com/tw93/Mole README and API (GPL-3.0, 69,455 stars, V1.58.0 on 2026-10-05), and mole.fit (the $19 app).
    {
        "slug": "mole",
        "new_rows": {"Command line for scripts and AI agents": "Yes, it's a command-line tool"},
        "competitor": "Mole",
        "title": "Mole Mac cleaner, compared with a free alternative",
        "description": "Mole is a free, open-source Mac cleaner you run in Terminal, plus a $19 app. Disk Forecast is a free menu bar app that warns weeks before your disk fills.",
        "eyebrow": "Mole alternative",
        "h1": "The Mole Mac cleaner works in Terminal. Disk Forecast <em>works from the menu bar.</em>",
        "lede": "Mole, by tw93, is one of the most popular Mac tools on GitHub, with about 69,000 stars. It's a free, open-source command-line cleaner, plus a separate paid Mac app. Disk Forecast overlaps with part of it, and adds the part Mole doesn't lead with: telling you when you'll run out.",
        "tldr": "Pick Mole if you live in Terminal and want one command that cleans caches, uninstalls apps, and shows live system stats. Pick Disk Forecast if you want a menu bar countdown to a full disk, System Data explained with Apple's own fixes, and every cleanup sent to the Trash. Both are free, and they don't conflict.",
        "card_title": "Mole",
        "card_blurb": "The popular open-source cleaner you run in Terminal.",
        "cta": "Know before it's full.",
        "faqs": [
            ("What is Mole for Mac?", "A command-line Mac cleaner by tw93 on GitHub. Its mo command cleans caches and logs, uninstalls apps with their leftovers, removes build folders, finds old installers, explores disk usage, and shows live system stats. It's licensed under GPL-3.0."),
            ("Is Mole free?", "The command-line tool is free and open source under GPL-3.0. Mole for Mac, a separate native app, is $19 once for two Macs; scanning is free, and each paid tool works twice without a license."),
            ("Is Mole safe?", "Its README describes path checks, protected system locations, a --dry-run preview for every command that deletes, a whitelist, and an operations log. mo analyze moves items to the Trash, while mo purge permanently deletes the build folders you confirm. Run --dry-run first."),
            ("How do I install Mole?", "With Homebrew: brew install mole. It needs macOS 12 or later and runs on Apple silicon and Intel. The Homebrew formula installs the command-line tool only, not the paid app."),
            ("Is Disk Forecast free?", "Yes, at home or at work, with no account. The source is on GitHub and the app collects no telemetry."),
        ],
        "sections": [
            {"id": "why", "html": """
        <h2>What Mole does well</h2>
        <p>Mole puts several Mac utilities into one terminal command, <code>mo</code>. Its README says it combines “CleanMyMac, AppCleaner, DaisyDisk, and iStat Menus style workflows in a single terminal binary.”</p>
        <ul>
          <li><code>mo clean</code> clears caches, logs, temporary files, and leftovers from apps you've removed.</li>
          <li><code>mo uninstall</code> removes an app together with its launch agents and preferences.</li>
          <li><code>mo purge</code> finds build folders like <code>node_modules</code> and <code>target</code>, grouped by project.</li>
          <li><code>mo analyze</code> is a disk explorer in the terminal, and <code>mo status</code> is a live dashboard of CPU, memory, disk, and network.</li>
        </ul>
        <p>It's careful for a cleaner. Every command that deletes takes <code>--dry-run</code>, you can whitelist caches you want to keep, and it logs what it did. It's open source under GPL-3.0, it ships often (version 1.58.0 came out on October 5, 2026), and it runs on macOS 12 or later, on Apple silicon and Intel.</p>
        <h3>Where it stops</h3>
        <p><strong>It runs when you run it.</strong> Mole is a tool you reach for. Nothing in the command-line tool watches the disk between runs, so the first sign of trouble is still macOS saying your disk is almost full.</p>
        <p><strong>Not everything goes to the Trash.</strong> <code>mo analyze</code> moves what you pick to the Trash, but <code>mo purge</code> “permanently deletes only the items you confirm.” Disk Forecast sends everything it clears to the Trash, so you can change your mind until you empty it.</p>
        <p><strong>A different first question.</strong> Mole starts with what it can clean. Disk Forecast starts with when you'll run out, then breaks System Data into local snapshots, simulators, the Spotlight index, Apple Intelligence and Siri models, and Docker, and runs Apple's own tool for each fix after showing you the command.</p>
            """},
            {"id": "compare", "lit": True, "html": """
        <h2>Disk Forecast vs Mole</h2>
        <p>Mole facts come from its GitHub README and releases, and from mole.fit, as of October 2026.</p>
        {{TABLE}}
        <h3>What Mole does better</h3>
        <p>Breadth in one command. An uninstaller, a maintenance command that refreshes caches and system services, live system stats, and scripting from Terminal, Raycast, or Alfred. If you want one tool for all of it, Mole is a strong free choice.</p>
        <h3>What Disk Forecast does better</h3>
        <p>Warning you ahead of time, explaining every item in plain English, and making every cleanup reversible until you empty the Trash, unless you choose to delete right away. It's a Mac app you never have to remember to run.</p>
            """, "table": [
                ("Price", "Free", "Free command-line tool; Mac app $19 once for 2 Macs"),
                ("Where it runs", "Menu bar app", "Terminal, plus a separate paid app"),
                ("Tells you when the disk will be full", "Yes, in the menu bar", "—"),
                ("System Data broken down", "Every part, in plain English, with Apple's fixes", "—"),
                ("Cleanup sorted by risk", "Yes", "—"),
                ("Deletes go to the Trash", "By default", "Some commands; purge deletes permanently"),
                ("Preview before deleting", "Every item listed and explained", "Yes, with --dry-run"),
                ("Uninstalls apps", "No", "Yes"),
                ("Live CPU and memory stats", "No", "Yes"),
                ("Source available", "Yes, on GitHub", "Yes, GPL-3.0 (command-line tool)"),
            ]},
            {"id": "switch", "html": """
        <h2>Using them together</h2>
        <ol class="steps">
          <li><b>Install Disk Forecast.</b> <code>brew install --cask coreyhaines31/tap/diskforecast</code>, or download the app from GitHub.</li>
          <li><b>Let it watch.</b> Free space shows in the menu bar right away, and the forecast appears after 3 days of history.</li>
          <li><b>Clear what's safe when it's time.</b> “Safe to clear” is everything that rebuilds on its own: caches, logs, Xcode DerivedData, and build folders in projects you haven't touched in 30 days. It all goes to the Trash.</li>
          <li><b>Keep Mole for the rest.</b> Uninstalling apps and checking system stats are Mole's jobs, not Disk Forecast's. Run its <code>--dry-run</code> first.</li>
        </ol>
            """},
        ],
    },
    # ------------------------------------------------------------------ plonge
    # No search demand yet ("plonge" is weeks old); the page is for people who arrive from the tool's own
    # audience. Facts, checked 2026-11-23: github.com/mattt/plonge README, docs/rules.md, and the GitHub API
    # (MIT, Go, 316 stars, first commit 2026-11-07, macOS and Linux, Homebrew tap mattt/tap).
    {
        "slug": "plonge",
        "new_rows": {"Command line for scripts and AI agents": "Yes, it's a command-line tool"},
        "competitor": "plonge",
        "checked": "November 2026",
        "title": "plonge cache cleaner, compared with a free Mac app",
        "description": "plonge is a free command-line tool that deletes developer caches safely. Disk Forecast is a free menu bar app that warns weeks before your disk fills.",
        "eyebrow": "plonge alternative",
        "h1": "plonge clears developer caches from Terminal. Disk Forecast <em>tells you when you'll need to.</em>",
        "lede": "plonge, by Mattt, is an open-source command-line tool for clearing build folders and package caches after a few weeks of coding agents and git worktrees. Disk Forecast overlaps with its build-folder cleanup from the menu bar, and adds the part plonge doesn't do: telling you when you'll run out.",
        "tldr": "Pick plonge if you want one command, on macOS or Linux, that you or your coding agent can run to delete developer caches, with strict git checks before anything goes. Pick Disk Forecast if you want a Mac app that counts down to a full disk, explains everything taking space (not only developer files), and sends cleanups to the Trash. Both are free, and they work side by side.",
        "card_title": "plonge",
        "card_blurb": "The careful command for clearing developer caches.",
        "cta": "Know before it's full.",
        "faqs": [
            ("What is plonge?", "A command-line tool by Mattt, written in Go and licensed under MIT. plonge scan lists build folders like node_modules, .build, DerivedData, target, and .venv with their size, project, and last activity. plonge clean deletes the ones in quiet projects, and plonge clean --global runs each package manager's own cleanup."),
            ("Is plonge safe?", "It's one of the most careful tools of its kind. It deletes a build folder only if git ignores it, it holds no tracked files, no running process is using it, and it holds no git repository of its own. Without --apply it only lists what it would delete. What it deletes is gone, though; nothing goes to the Trash."),
            ("How do I install plonge?", "With Homebrew: brew install mattt/tap/plonge. It also installs through mise or go install, and its releases page has builds for macOS and Linux."),
            ("Does plonge work with Claude Code?", "Yes. plonge mcp serves its scan, clean, and disk commands to coding agents, it ships a skill file, and plonge disk --warn-below can run as a session hook. Disk Forecast has its own diskforecast command and a Claude extension."),
            ("Is Disk Forecast free?", "Yes, at home or at work, with no account. The source is on GitHub and the app collects no telemetry."),
        ],
        "sections": [
            {"id": "why", "html": """
        <h2>What plonge does well</h2>
        <p>Its README starts from a real moment: the disk is full, you need space now, and that's a bad time to delete folders by hand. The folder that looks disposable, it says, “actually had work that hadn't been pushed anywhere yet.”</p>
        <ul>
          <li><code>plonge scan</code> lists each build folder with its size, its project, and when the project was last active.</li>
          <li><code>plonge clean</code> shows what it would delete, and <code>plonge clean --apply</code> deletes it. By default only projects that have been quiet for 24 hours qualify.</li>
          <li><code>plonge clean --global</code> runs each package manager's own cleanup, like <code>uv cache prune</code> and <code>pnpm store prune</code>, and says which ones remove only stale data and which clear everything.</li>
          <li><code>plonge mcp</code> lets a coding agent do all of it, with a preview the agent has to show you first.</li>
        </ul>
        <p>The checks are the point. A build folder goes only if git ignores it, nothing in it is tracked, no running process has it open, and it holds no git repository of its own, since a cloned dependency can carry commits nobody pushed. It runs on macOS and Linux, and it's open source under the MIT license.</p>
        <h3>Where it stops</h3>
        <p><strong>It runs when you run it.</strong> plonge can print a warning when a coding session starts, but nothing watches the disk in between or says how many days are left.</p>
        <p><strong>Nothing goes to the Trash.</strong> What <code>--apply</code> removes is gone. Disk Forecast moves cleanups to the Trash unless you choose to delete right away, so you can change your mind.</p>
        <p><strong>Developer files only.</strong> Chat attachments, AI models, old downloads, disk images, and System Data aren't its job. On many Macs, those are most of the disk.</p>
        <p><strong>It finds projects through mise.</strong> By default plonge only scans projects where mise has loaded a config file. Any other project has to be named with <code>--root</code>.</p>
            """},
            {"id": "compare", "lit": True, "html": """
        <h2>Disk Forecast vs plonge</h2>
        <p>plonge facts come from its GitHub README and rule reference, as of November 2026.</p>
        {{TABLE}}
        <h3>What plonge does better</h3>
        <p>Depth on package managers. It knows the cleanup command for mise, uv, pnpm, Go, Cargo, Gradle, Maven, NuGet, and more, and it documents what each one can and can't restore. It also runs on Linux, and several of its safety checks are ones Disk Forecast learned from.</p>
        <h3>What Disk Forecast does better</h3>
        <p>Telling you ahead of time, covering the whole disk, and keeping cleanups reversible. It lists git worktrees with what removing each one would lose, finds projects anywhere in your home folder without being told where to look, and never needs you to remember to run it.</p>
            """, "table": [
                ("Price", "Free", "Free"),
                ("Where it runs", "Menu bar app", "Terminal, on macOS and Linux"),
                ("Tells you when the disk will be full", "Yes, in the menu bar", "—"),
                ("System Data broken down", "Every part it can measure, in plain English, with Apple's fixes", "—"),
                ("Cleans up beyond developer files", "Yes: downloads, disk images, AI models, chat media", "—"),
                ("Build folders in old projects", "Yes, after 30 days without changes", "Yes, after 24 hours without activity"),
                ("Git worktrees left by coding agents", "Listed, with changes and unpushed commits", "Their build folders only"),
                ("Runs each tool's own cleanup command", "For Docker and Xcode simulators", "Yes, for about 20 tools"),
                ("Deletes go to the Trash", "By default", "No, deleted permanently"),
                ("Preview before deleting", "Every item listed and explained", "Yes, nothing is deleted without --apply"),
                ("Finds projects", "Scans your home folder", "From mise's records, or --root"),
                ("Source available", "Yes, on GitHub", "Yes, MIT"),
            ]},
            {"id": "switch", "html": """
        <h2>Using them together</h2>
        <ol class="steps">
          <li><b>Install Disk Forecast.</b> <code>brew install --cask coreyhaines31/tap/diskforecast</code>, or download the app from GitHub.</li>
          <li><b>Let it watch.</b> Free space shows in the menu bar right away, and the forecast appears after 3 days of history.</li>
          <li><b>See what your agents left.</b> Open Cleanup to find worktrees, build folders, and what coding agents downloaded, each with an explanation. It all goes to the Trash.</li>
          <li><b>Keep plonge for package caches.</b> <code>plonge clean --global</code> prunes the shared caches of the tools you use. Read its dry run first.</li>
        </ol>
            """},
        ],
    },
    # ------------------------------------------------------------------ Disk Inventory X
    # Targets "disk inventory x" (300/mo US, KD 0), "disk inventory x alternative", and "disk inventory x apple silicon".
    # Facts, checked 2026-10-06: derlien.com and its release notes (1.3 on 2019-12-08; 1.2 "64 Bit (Intel only)";
    # 1.3 "still not signed nor notarized"), and the 1.3 app itself (lipo: x86_64 only; Gatekeeper: not signed at all).
    {
        "slug": "disk-inventory-x",
        "competitor": "Disk Inventory X",
        "title": "Disk Inventory X on Apple silicon, and a free alternative",
        "description": "Disk Inventory X was last updated in 2019, is Intel only, and isn't notarized. Here's how it runs on Apple silicon today, and the free tools that replace it.",
        "eyebrow": "Disk Inventory X alternative",
        "h1": "Disk Inventory X stopped in 2019. <em>Your Mac didn't.</em>",
        "lede": "Disk Inventory X was the treemap a lot of Mac users learned on. Its last release, 1.3, came out on December 8, 2019, before the first Apple silicon Macs shipped. Here's what that means on a Mac today, and which free tools have taken its place.",
        "tldr": "Disk Inventory X 1.3 is Intel only and was never signed or notarized, so on Apple silicon it runs through Rosetta 2 and needs a manual override to open. GrandPerspective is the free, maintained treemap that replaces it. Disk Forecast is the free app that tells you when your disk will be full and what's safe to clear.",
        "card_title": "Disk Inventory X",
        "card_blurb": "The treemap many Mac users learned on. Last updated in 2019.",
        "cta": "Know before it's full.",
        "faqs": [
            ("Does Disk Inventory X work on Apple silicon?", "Version 1.3 contains Intel code only, so an Apple silicon Mac runs it through Rosetta 2, which Apple says stays available as a general-purpose tool through macOS 27. The app isn't signed or notarized, so macOS blocks it until you allow it in System Settings › Privacy & Security."),
            ("Is Disk Inventory X still updated?", "Its release notes list 1.3, from December 8, 2019, as the latest version, and its website lists macOS 10.13 to 10.15. We couldn't find anything newer."),
            ("Is Disk Inventory X free?", "Yes. It's free and released under the GPL, with a donation link on its website."),
            ("What's the best Disk Inventory X alternative?", "For the same kind of treemap, GrandPerspective: free, open source, and updated in September 2026 for macOS 14 and later. For a forecast and a cleanup list that explains each item, Disk Forecast, also free."),
            ("Is Disk Forecast free?", "Yes, at home or at work, with no account. The source is on GitHub and the app collects no telemetry."),
        ],
        "sections": [
            {"id": "why", "html": """
        <h2>What Disk Inventory X did well</h2>
        <p>Disk Inventory X showed a whole drive as a treemap, with a list of file kinds beside it, so you could see at a glance that most of the disk was video, or one giant disk image. It was free, released under the GPL, and for years it was the first app people recommended when a Mac filled up. It's the Mac cousin of KDirStat and WinDirStat, and its website still links to both.</p>
        <h3>Where it is now</h3>
        <p><strong>No release since 2019.</strong> Its release notes list 1.3, from December 8, 2019, as the latest version. The notes for 1.2 say it became 64-bit, “Intel only.”</p>
        <p><strong>Intel code only.</strong> We checked the 1.3 app: it contains Intel code and nothing else. An Apple silicon Mac runs it through Rosetta 2, and Apple says Rosetta stays available as a general-purpose tool through macOS 27.</p>
        <p><strong>Not signed or notarized.</strong> The 1.3 release notes say so, and Gatekeeper agrees: it rejects the app as unsigned. You can still open it by allowing it in System Settings › Privacy & Security, but that overrides a safety check for an app that hasn't been updated in years.</p>
        <p><strong>Built for older macOS.</strong> Its website lists macOS 10.13 to 10.15. Anything newer is up to you to test.</p>
            """},
            {"id": "compare", "lit": True, "html": """
        <h2>Disk Forecast vs Disk Inventory X</h2>
        <p>Disk Inventory X facts come from its website, its release notes, and the 1.3 app itself, checked in October 2026.</p>
        {{TABLE}}
        <h3>What Disk Inventory X does better</h3>
        <p>The treemap with a file-kind legend, which made it easy to see what type of file was filling a drive. If that's what you miss, GrandPerspective draws the same kind of map and is still maintained.</p>
        <h3>What Disk Forecast does better</h3>
        <p>It's current. It runs natively on Apple silicon and Intel, it's signed and notarized, it warns you before your disk fills, and it explains what each item is and whether it's safe to clear.</p>
            """, "table": [
                ("Price", "Free", "Free"),
                ("Latest version", "Actively developed", "1.3, December 2019"),
                ("Apple silicon", "Native", "Intel only, runs through Rosetta 2"),
                ("Signed and notarized", "Yes", "No"),
                ("Supported macOS", "14 or later", "10.13 to 10.15, per its website"),
                ("Tells you when the disk will be full", "Yes, in the menu bar", "—"),
                ("How it shows your disk", "Lists sorted by size, each item explained", "A treemap with a file-kind legend"),
                ("System Data broken down", "Every part, with Apple's fixes", "—"),
                ("Source available", "Yes, on GitHub", "Yes, GPL"),
            ]},
            {"id": "switch", "html": """
        <h2>Replacing it</h2>
        <ol class="steps">
          <li><b>Install Disk Forecast.</b> <code>brew install --cask coreyhaines31/tap/diskforecast</code>, or download the app from GitHub.</li>
          <li><b>Start with Safe to clear.</b> Caches, logs, and build folders in old projects, each explained, sent to the Trash after one confirm.</li>
          <li><b>Get your treemap back.</b> <a href="/alternatives/grandperspective">GrandPerspective</a> is free, open source, native on Apple silicon, and updated in September 2026. It's the closest thing to Disk Inventory X that's still maintained.</li>
          <li><b>Remove the old app.</b> Drag Disk Inventory X from Applications to the Trash, and you're no longer overriding Gatekeeper to open it.</li>
        </ol>
            """},
        ],
    },
    # ------------------------------------------------------------------ OnyX
    # Targets "onyx mac" (1,000/mo US, KD 24) and "onyx mac cleaner" (600, KD 11), checked 2026-10-13.
    # Facts, checked 2026-10-13 on titanium-software.fr/en/onyx.html: free with donations; one build per macOS version
    # (5.0.6 for Tahoe 26, 4.8.5 for Sequoia 15, 4.6.2 for Sonoma 14, 5.1.1 for macOS 27, Apple silicon only, Oct 11, 2026);
    # "using a version intended for an earlier OS is not recommended"; the feature list quoted below.
    {
        "slug": "onyx",
        "competitor": "OnyX",
        "title": "OnyX for Mac, compared with a free disk space app",
        "description": "OnyX is the free Mac maintenance utility from Titanium Software. What it cleans, and how Disk Forecast differs: a free app that warns before disks fill.",
        "eyebrow": "OnyX alternative",
        "h1": "OnyX maintains your Mac. Disk Forecast <em>watches its disk.</em>",
        "lede": "OnyX, from Titanium Software, has been a free Mac maintenance utility for more than twenty years. People often install it to get disk space back. It can clear caches and logs, but space is one job among many for OnyX, and the only job for Disk Forecast.",
        "tldr": "Use OnyX if you want a free, deep set of maintenance tasks: verifying system files, rebuilding databases and indexes, hidden settings, and cache cleaning, all in one app. Use Disk Forecast if what you want is disk space: a countdown in the menu bar, which folders grew, a cleanup list that explains every item, and everything sent to the Trash. Both are free, and they don't conflict.",
        "card_title": "OnyX",
        "card_blurb": "The free maintenance utility people install to clean up.",
        "footer": "OnyX alternative",
        "cta": "Know before it's full.",
        "faqs": [
            ("What is OnyX for Mac?", "A free maintenance utility from Titanium Software. Its site describes it as a tool to verify the structure of the system files, perform cleaning and maintenance tasks, uninstall applications, configure hidden settings in the Finder, Dock, Safari, and other Apple apps, delete caches, and rebuild databases and indexes."),
            ("Is OnyX free?", "Yes. OnyX is free, and Titanium Software accepts donations."),
            ("Which version of OnyX do I need?", "The one built for your macOS version. As of October 2026, that's OnyX 5.0.6 for macOS Tahoe 26, 4.8.5 for Sequoia 15, 4.6.2 for Sonoma 14, and 5.1.1 for macOS 27. Titanium Software says using a version meant for an earlier macOS is not recommended."),
            ("Does OnyX free up disk space?", "Some. Clearing caches and logs reclaims space for a while, until apps rebuild their caches. It doesn't show which folders are taking the most space, or which ones grew, so for space it works best alongside an app that does."),
            ("Is Disk Forecast free?", "Yes, at home or at work, with no account. The source is on GitHub and the app collects no telemetry."),
        ],
        "sections": [
            {"id": "why", "html": """
        <h2>What OnyX does well</h2>
        <p>OnyX has been around since the early days of Mac OS X, and Titanium Software still builds a separate version for each macOS release, back to 10.2. Its own description lists what it does: “verify the structure of the system files; perform cleaning and computer maintenance tasks; uninstall applications; configure parameters in the Finder, Dock, Safari, and some Apple applications; delete caches; remove certain problematic folders and files; rebuild various databases and indexes.”</p>
        <p>That's a lot of capability for free, and it's useful when something on a Mac is misbehaving: a Spotlight index that won't finish, a Launch Services database that shows duplicate “Open With” entries, a cache that's gone bad. Most of those tasks need your administrator password, which is normal for tools that touch system files.</p>
        <h3>Where it stops</h3>
        <p><strong>Space is a side effect.</strong> Clearing caches and logs reclaims some space, and apps rebuild their caches as you use them. We couldn't find a view in OnyX's own materials that shows which folders take the most space or which ones grew.</p>
        <p><strong>It runs when you run it.</strong> OnyX is a tool you open when you think of it. Nothing tells you ahead of time that the disk is filling, so the first warning is still macOS saying your disk is almost full.</p>
        <p><strong>One version per macOS.</strong> Titanium Software builds OnyX for each release and says not to use one meant for an earlier macOS. After a macOS upgrade, get the matching OnyX before you run it.</p>
            """},
            {"id": "compare", "lit": True, "html": """
        <h2>Disk Forecast vs OnyX</h2>
        <p>OnyX facts come from Titanium Software's site as of October 13, 2026.</p>
        {{TABLE}}
        <h3>What OnyX does better</h3>
        <p>Maintenance. Verifying system files, rebuilding databases and indexes, running macOS's maintenance tasks, and changing hidden settings are OnyX's job, and Disk Forecast does none of it.</p>
        <h3>What Disk Forecast does better</h3>
        <p>Disk space. It warns you weeks before the disk fills, shows which folders grew and when, explains every item it lists in plain English, and sends what you clear to the Trash by default, so you can change your mind until you empty it.</p>
            """, "table": [
                ("Price", "Free", "Free, with donations"),
                ("Where it runs", "Menu bar app", "Window app, opened when needed"),
                ("Tells you when the disk will be full", "Yes, in the menu bar", "—"),
                ("Shows the folders taking the most space", "Yes", "—"),
                ("Clears caches and logs", "Yes, each one explained", "Yes"),
                ("Deletes go to the Trash", "By default", "—"),
                ("Rebuilds databases and indexes", "No", "Yes"),
                ("Hidden settings for Finder, Dock, and Safari", "No", "Yes"),
                ("Versions", "One app for macOS 14 and later", "A separate build for each macOS"),
                ("Source available", "Yes, on GitHub", "—"),
            ]},
            {"id": "switch", "html": """
        <h2>Using them together</h2>
        <ol class="steps">
          <li><b>Install Disk Forecast.</b> <code>brew install --cask coreyhaines31/tap/diskforecast</code>, or download the app from GitHub.</li>
          <li><b>Let it watch.</b> Free space shows in the menu bar right away, and the forecast appears after 3 days of history.</li>
          <li><b>Reclaim space with it when it's time.</b> “Safe to clear” is everything that rebuilds on its own: caches, logs, Xcode DerivedData, and build folders in projects you haven't touched in 30 days. It all goes to the Trash.</li>
          <li><b>Keep OnyX for maintenance.</b> When something misbehaves, like Spotlight or the “Open With” menu, OnyX's rebuild tasks are the right tool. Use the version built for your macOS.</li>
        </ol>
            """},
        ],
    },
]

HUB = {
    "title": "Mac disk space apps compared: DiskBuddy, DaisyDisk and more",
    "description": "Honest comparisons of DaisyDisk, CleanMyMac, GrandPerspective, Mole, and more, and where Disk Forecast fits: the free Mac app that warns before disks fill.",
    "h1": "Every way to see what's filling your Mac, <em>compared.</em>",
    "lede": "The Mac storage apps people search for, what each does well, and where it stops. Sometimes the other app is the right one, and we say so.",
    "glance": [
        ("You want…", "Use"),
        ("A beautiful picture of your disk, paid for once", "DaisyDisk"),
        ("A free treemap and nothing else", "GrandPerspective"),
        ("Windows' WizTree, on a Mac", "WizTreeMac"),
        ("A cleaner and system stats in Terminal", "Mole"),
        ("One careful command for developer caches, on Mac or Linux", "plonge"),
        ("Just to remove an app and its leftovers", "AppCleaner"),
        ("Free maintenance: rebuild indexes, hidden settings", "OnyX"),
        ("Duplicates, compression, and a Windows license too", "DiskBuddy"),
        ("A broad suite of Mac tools, by the year or once", "CleanMyMac"),
        ("To know when you'll run out, before you do", "Disk Forecast"),
        ("System Data explained and fixed with Apple's own tools", "Disk Forecast"),
    ],
    "cta": "Know before it's full.",
    "html": """
        <h2>How we compare</h2>
        <p>Every page here draws on the competitor's own site, store listing, and release posts as of October 2026, and says plainly what the other app does better. Where we couldn't confirm a feature either way, the table shows “—” instead of guessing. If something is out of date, <a href="https://github.com/coreyhaines31/diskforecast/issues">open an issue</a> and we'll fix it.</p>
        <p>The short version of the category: <strong>DaisyDisk</strong> is the beautiful one. <strong>GrandPerspective</strong> is the free treemap. <strong>DiskBuddy</strong> is the new, fast-moving one with the most tools. <strong>CleanMyMac</strong> is the big suite, from $39.99 a year or $89.99 once. <strong>Mole</strong> is the open-source cleaner for Terminal. <strong>OnyX</strong> is the free maintenance utility. <strong>OmniDiskSweeper</strong> is the free classic list, now native on Apple silicon. <strong>Disk Inventory X</strong> is the free classic treemap, Intel only and unchanged for years. Disk Forecast is free with its source on GitHub, and it's built for the question none of them lead with: when will I run out?</p>
        <p>To see them all at once, start with <a href="/alternatives/compare">every app side by side</a>. Coming from Windows? <a href="/alternatives/windirstat-mac">WinDirStat for Mac</a> covers what runs here.</p>
    """,
}

# ---------------------------------------------------------------------- Guides
# Each guide renders with the same template: TL;DR, prose, a shortcut section with one homepage mockup,
# its FAQ (also its FAQPage JSON-LD), related guides, and the download CTA.
# Keyword research: ~/code/diskforecast/docs/seo/keywords-2026-10-06.md, section 1.

# Targets "how to clear system data on mac" (3,500/mo US, KD 0), plus "how to delete/reduce/get rid of system data on mac" and
# "system data mac". What it is and why it's big live at /what-is-system-data-on-mac.
SYSTEM_DATA = {
    "path": "/system-data",
    "title": "How to clear System Data on Mac (and reduce it safely)",
    "description": "How to clear, reduce, and delete System Data on Mac step by step with Apple's own tools: snapshots, simulators, caches, Docker, and what to leave alone.",
    "eyebrow": "Guide",
    "h1": "How to clear System Data on Mac.",
    "lede": "System Data is the gray bar in Storage settings that keeps growing and won't say why. Here's what's inside it, which parts you can reclaim, and the exact steps, using only Apple's own tools.",
    "tldr": "System Data is a catch-all, not one thing. The big parts are usually local Time Machine snapshots, Xcode simulator runtimes, caches, and purgeable space. Restart first, then check snapshots and simulators: that's where the most space hides. Leave purgeable space alone, since macOS frees it on its own, and never delete folders under /System or /private/var by hand.",
    "faqs": [
        ("Why is System Data so big on my Mac?", "Because it's where macOS counts everything it doesn't file under a named category, and the What is System Data on Mac guide explains each part. Local Time Machine snapshots alone can take 30 to 60 GB, and Xcode simulator runtimes, caches, the Spotlight index, Apple Intelligence models, and Docker's disk image all land there too."),
        ("Is it safe to delete System Data?", "Some of it. Caches, old simulator runtimes, and local Time Machine snapshots can be removed with Apple's own tools. Purgeable space should be left for macOS to manage, and you should never delete files under /System or /private/var by hand."),
        ("Why does System Data keep coming back?", "Most of it is supposed to. Caches refill as you use apps, Time Machine makes a new local snapshot every hour, and Spotlight rebuilds its index. Clearing it buys room; it doesn't stop the growth. That's why a forecast helps."),
        ("Does restarting reduce System Data?", "Often, a little. A restart clears temporary files and swap, and gives Storage settings a chance to recalculate. It's the free first step."),
        ("How do I get rid of System Data on my Mac?", "Not all at once, and not for good. Remove local Time Machine snapshots with tmutil, delete simulator runtimes you don't use with xcrun simctl, clear caches, and prune Docker. Each step uses the owning tool, and most of System Data comes back slowly as you use your Mac."),
        ("How do I reduce System Data on Mac without breaking anything?", "Stick to the steps that use Apple's or each tool's own commands, and leave purgeable space, /System, and /private/var alone. Back up to Time Machine regularly so local snapshots don't pile up, and remove old simulator runtimes after Xcode updates."),
        ("Can an app clear System Data for me?", "Disk Forecast breaks System Data into its parts, explains each in plain English, and runs Apple's own tool for each fix after you confirm. It's free, with the source on GitHub."),
    ],
    "html": """
        <h2>First, look at what you have</h2>
        <p>Open <strong>System Settings › General › Storage</strong>. The colored bar at the top splits your disk into categories, and System Data is usually the gray slice near the end. Hover over it to see its size.</p>
        <p>Storage settings won't tell you what's inside, and its number can lag behind reality. Give it a minute after opening, and don't panic if it jumps around. For what counts as System Data, how much is normal, and why it grows, see <a href="/what-is-system-data-on-mac">what is System Data on Mac</a>.</p>
        <div class="callout"><p><strong>What System Data is not.</strong> It isn't your documents, photos, or apps, which have their own categories, and it isn't other accounts' files, which are counted in <a href="/other-users-and-shared-mac">Other Users &amp; Shared</a>. And it isn't “wasted.” Most of it is macOS doing its job, just more of it than you'd like.</p></div>

        <h2 style="margin-top:56px">What's inside System Data</h2>
        <ul>
          <li><strong>Local Time Machine snapshots.</strong> If you use Time Machine, macOS keeps hourly snapshots on your Mac between backups. They can take 30 to 60 GB. macOS counts them as purgeable and removes them after 24 hours or when space runs low, but Storage settings may show them in the meantime.</li>
          <li><strong>Purgeable space.</strong> Files macOS has already marked as reclaimable, like iCloud copies it can download again. It's freed on demand, so it isn't really in your way.</li>
          <li><strong>Simulators and runtimes.</strong> If you've ever installed Xcode, iOS and watchOS simulator runtimes can take tens of gigabytes, including ones for versions you no longer test on.</li>
          <li><strong>Caches and logs.</strong> Apps and package managers keep downloaded and generated files so they don't have to fetch or build them again. They come back on their own.</li>
          <li><strong>Apple Intelligence models.</strong> On Macs that support it, the on-device models live on your disk. <a href="/ai-models/apple-intelligence">How much space Apple Intelligence takes</a>.</li>
          <li><strong>The Spotlight index.</strong> Your search index, which can grow out of date and larger than it needs to be.</li>
          <li><strong>Docker and virtual machines.</strong> Docker keeps its images and build cache in one large disk image, and VM apps do something similar.</li>
        </ul>

        <h2 style="margin-top:56px">How to clear System Data on Mac, step by step</h2>
        <p>In order of how much space each step usually frees for the least risk. Commands go in Terminal. Read each one before you run it.</p>
        <ol class="steps">
          <li><b>Restart your Mac.</b> It clears temporary files and swap, and Storage settings recalculates. Free, and sometimes enough.</li>
          <li><b>Remove local Time Machine snapshots.</b> List them, then delete by date:
<pre><code>tmutil listlocalsnapshots /
sudo tmutil deletelocalsnapshots 2026-10-05-093012</code></pre>
          Replace the date with one from the list. Time Machine keeps taking new ones, and macOS removes each after 24 hours anyway, so this is for when you need the room right now. Recent macOS versions no longer let you turn local snapshots off with <code>tmutil disablelocal</code>. <a href="/time-machine-local-snapshots">Time Machine local snapshots</a> has every <code>tmutil</code> command.</li>
          <li><b>Delete simulator runtimes you don't use.</b> Remove simulators for runtimes no installed Xcode supports:
<pre><code>xcrun simctl delete unavailable</code></pre>
          To remove whole runtimes, list them and delete by identifier, or use <strong>Xcode › Settings › Components</strong>:
<pre><code>xcrun simctl runtime list
xcrun simctl runtime delete &lt;identifier&gt;</code></pre></li>
          <li><b>Clear caches.</b> Quit your apps, then in Finder choose <strong>Go › Go to Folder</strong> and open <code>~/Library/Caches</code>. Move folders for apps you know to the Trash; they'll rebuild. Do the same for Xcode's build data in <code>~/Library/Developer/Xcode/DerivedData</code>. Package managers clear their own caches:
<pre><code>npm cache clean --force
pnpm store prune
pip cache purge</code></pre>
          Each tool downloads what it needs again on the next install.</li>
          <li><b>Prune Docker.</b> If you use Docker, its own command removes stopped containers, unused networks, dangling images, and build cache:
<pre><code>docker system prune</code></pre>
          Add <code>-a</code> to also remove images no container is using. You'll download them again the next time you need them. <a href="/clear-cache/docker">Docker system prune, explained</a> covers every flag.</li>
          <li><b>Turn off Apple Intelligence, if you don't use it.</b> In <strong>System Settings › Apple Intelligence &amp; Siri</strong>, switch it off, and macOS can remove the on-device models. Turn it back on any time; they'll download again. <a href="/ai-models/apple-intelligence">What turning it off does</a> has the details.</li>
          <li><b>Rebuild the Spotlight index.</b> If it's grown large, rebuilding often shrinks it:
<pre><code>sudo mdutil -E /</code></pre>
          Search results will be incomplete for a while as it re-indexes.</li>
          <li><b>Leave purgeable space alone.</b> macOS frees it the moment something needs the room. Apps that “free” it for you are only doing what macOS would have done anyway. <a href="/purgeable-space-mac">What purgeable space is</a> explains when clearing it is worth it.</li>
        </ol>

        <h2 style="margin-top:56px">How to reduce System Data and keep it down</h2>
        <p>You can't get rid of System Data for good. Most of it is macOS and your tools doing their jobs, and it comes back as you work. You can slow it down:</p>
        <ul>
          <li><strong>Back up to Time Machine regularly.</strong> Local snapshots pile up on a laptop that rarely sees its backup drive. Regular backups let macOS clear them.</li>
          <li><strong>Clean up after Xcode updates.</strong> Each update tends to bring a new simulator runtime and leave the old one behind. Run <code>xcrun simctl runtime list</code> after updating and delete the ones you don't test on.</li>
          <li><strong>Watch the trend, not the total.</strong> A big System Data that holds steady is fine. One that grows a gigabyte a day needs a look before your disk is full, not after.</li>
        </ul>
        <p>If System Data isn't your biggest category, the rest of the disk is the better place to start: <a href="/free-up-space-on-mac">the free up space checklist</a> covers everything else, and <a href="/how-to-clear-cache-on-mac">how to clear cache on Mac</a> covers caches in detail.</p>

        <h2 style="margin-top:56px">What not to touch</h2>
        <ul>
          <li><strong>Anything under /System.</strong> It's on a sealed, read-only volume for a reason.</li>
          <li><strong>/private/var/vm.</strong> That's swap and the sleep image, managed by macOS. Deleting files there by hand can crash your Mac.</li>
          <li><strong>Random folders in /Library.</strong> If you don't know what installed it, look it up before you remove it.</li>
          <li><strong>Apps that promise a performance miracle.</strong> On an SSD, free space doesn't change how a Mac runs until the disk is nearly full. Reclaim space when you need room, not for a mystery gain.</li>
        </ul>
    """,
    "shortcut": """
          <h2>Or do it in one window.</h2>
          <p>Disk Forecast breaks System Data into the parts above, explains each one, and runs Apple&#39;s own tool for each fix after you confirm. It&#39;s free.</p>
    """,
    "card_title": "How to clear System Data",
    "card_blurb": "The step-by-step guide, using only Apple's own tools.",
    "footer": "Clear System Data",
    "related": ["/what-is-system-data-on-mac", "/free-up-space-on-mac", "/how-to-clear-cache-on-mac"],
    "mockup": "system-data",
    "cta": "Know before it's full.",
}

# Targets "how to clear cache on mac" (17,000/mo US, KD 1), plus "clear cache on mac", "how to clear cache and cookies on mac",
# "how to clear cache on macbook air/pro", and "is it safe to delete cache files on mac". Most searchers mean the browser.
CACHE = {
    "path": "/how-to-clear-cache-on-mac",
    "title": "How to clear cache on Mac: Safari, Chrome, and app caches",
    "description": "How to clear cache on Mac: Safari, Chrome, and Firefox in under a minute, then app caches in ~/Library/Caches and developer caches like npm and Xcode.",
    "eyebrow": "Guide",
    "h1": "How to clear cache on Mac, <em>safely.</em>",
    "lede": "Most people mean the browser cache, so that comes first: Safari, Chrome, and Firefox, each in under a minute. Then the caches that take real disk space: your apps, macOS itself, and developer tools.",
    "tldr": "In Safari, turn on <strong>Settings › Advanced › Show features for web developers</strong>, then choose <strong>Develop › Empty Caches</strong>. In Chrome, press Command-Shift-Delete, check <strong>Cached images and files</strong>, and click <strong>Delete data</strong>. For app caches, quit the app and move its folder in <code>~/Library/Caches</code> to the Trash. Leave macOS's own caches alone.",
    "card_title": "How to clear cache on Mac",
    "card_blurb": "Safari, Chrome, and Firefox first, then app and developer caches.",
    "footer": "Clear cache on Mac",
    "related": ["/free-up-space-on-mac", "/how-to-check-storage-on-mac", "/system-data"],
    "faqs": [
        ("How do I clear cache on a MacBook Air or MacBook Pro?", "The same way as on any Mac. MacBook Air, MacBook Pro, iMac, and Mac mini all run macOS, so the Safari, Chrome, Firefox, and ~/Library/Caches steps in this guide work on each one."),
        ("Is it safe to delete cache files on Mac?", "For the caches in your own Library folder, yes. A cache is a copy an app can make again, so the cost is a slower first launch while it rebuilds. Quit the app first, move the folders inside ~/Library/Caches to the Trash, and keep the Caches folder itself."),
        ("Is it safe to delete all cache files on Mac?", "Not all at once, and not the system ones. Your own app caches are fine to clear with the apps quit. Leave /Library/Caches and /System/Library/Caches to macOS, and never delete the Caches folder itself."),
        ("Will clearing the cache sign me out or delete my passwords?", "Clearing the browser cache won't. Clearing cookies signs you out of most sites. Saved passwords live in your keychain, which the Passwords app shows on macOS 15 and later, not in any cache."),
        ("Why does the cache come back after I clear it?", "Because that's its job. Apps and browsers rebuild their caches as you use them, so clearing them reclaims space for a while rather than for good. Disk Forecast shows how fast your disk is filling, so you know when it's worth doing again."),
        ("Will clearing cache fix a slow Mac?", "Rarely. Clearing a browser cache can fix a site that loads wrong, and clearing an app's cache can fix an app that misbehaves. On an SSD, free space only matters to how a Mac runs when the disk is nearly full."),
    ],
    "html": """
        <h2>How to clear browser cache on Mac</h2>
        <p>Your browser cache holds copies of images, scripts, and pages from sites you've visited, so they load faster next time. Clearing it fixes pages that look stale or broken, and usually reclaims a few hundred megabytes to a couple of gigabytes. It doesn't sign you out. Cookies do that, and they're a separate checkbox.</p>

        <h3>Safari</h3>
        <ol class="steps">
          <li><b>Show the Develop menu.</b> Choose <strong>Safari › Settings › Advanced</strong> and turn on <strong>Show features for web developers</strong>. Older versions of Safari call it Show Develop menu in menu bar.</li>
          <li><b>Empty the cache.</b> Choose <strong>Develop › Empty Caches</strong>, or press Option-Command-E. Your history, cookies, and logins stay put.</li>
        </ol>

        <h3>Chrome</h3>
        <ol class="steps">
          <li><b>Open Delete browsing data.</b> Press Command-Shift-Delete, or choose <strong>Chrome › Delete Browsing Data</strong>. Older versions call it Clear Browsing Data.</li>
          <li><b>Pick the cache only.</b> Set <strong>Time range</strong> to <strong>All time</strong>, check <strong>Cached images and files</strong>, and uncheck the rest unless you want those gone too.</li>
          <li><b>Click Delete data.</b> Chrome keeps your logins as long as cookies stay unchecked.</li>
        </ol>

        <h3>Firefox</h3>
        <ol class="steps">
          <li><b>Open Clear Data.</b> Choose <strong>Firefox › Settings › Privacy &amp; Security</strong>, scroll to <strong>Cookies and Site Data</strong>, and click <strong>Clear Data</strong>.</li>
          <li><b>Pick cached files.</b> Check <strong>Temporary cached files and pages</strong> (older versions say Cached Web Content), uncheck cookies, and click <strong>Clear</strong>.</li>
        </ol>

        <h2 style="margin-top:56px">How to clear cache and cookies on Mac</h2>
        <p>Clearing cookies signs you out of most sites, so do it on purpose: a site that keeps misbehaving, a Mac you're handing to someone else, or a clean start.</p>
        <ul>
          <li><strong>Safari:</strong> choose <strong>Safari › Clear History</strong>, pick <strong>all history</strong>, and click <strong>Clear History</strong>. That removes history, cookies, and cached data together. To keep your history, use <strong>Safari › Settings › Privacy › Manage Website Data</strong> and click <strong>Remove All</strong> instead.</li>
          <li><strong>Chrome:</strong> in Delete browsing data, check both <strong>Cookies and other site data</strong> and <strong>Cached images and files</strong>.</li>
          <li><strong>Firefox:</strong> in Clear Data, check both <strong>Cookies and site data</strong> and <strong>Temporary cached files and pages</strong>.</li>
        </ul>

        <h2 style="margin-top:56px">How to clear app caches on Mac</h2>
        <p>Every app keeps its cache in your Library folder, and this is where the gigabytes usually are. On the Mac this guide was written on, <code>~/Library/Caches</code> held 17 GB. Chrome's disk cache lives here too, in the <code>Google</code> folder, alongside folders like <code>Homebrew</code>, <code>pip</code>, and <code>com.spotify.client</code>.</p>
        <ol class="steps">
          <li><b>Quit the apps whose caches you'll clear.</b> A running app can rewrite its cache while you work, or trip over it when it disappears.</li>
          <li><b>Open the Caches folder.</b> In Finder, choose <strong>Go › Go to Folder</strong> (Command-Shift-G), type <code>~/Library/Caches</code>, and press Return.</li>
          <li><b>Sort by size.</b> Choose <strong>View › as List</strong>, then <strong>View › Show View Options</strong> and turn on <strong>Calculate all sizes</strong>. Click the Size column.</li>
          <li><b>Move the big folders to the Trash.</b> Start with apps you recognize. Move the folders inside Caches, never the Caches folder itself.</li>
          <li><b>Empty the Trash a day later.</b> Use your Mac as usual first. If an app acts up, put its folder back. Otherwise, empty the Trash and the space is yours.</li>
        </ol>
        <p>A few apps keep their cache somewhere else. Microsoft Teams, for one, keeps it inside its own containers: see <a href="/clear-cache/teams">how to clear Teams cache on Mac</a>.</p>
        <p>Want to know what else is filling the disk before you start? <a href="/how-to-check-storage-on-mac">Check your Mac's storage</a> first; caches are often only part of the story.</p>

        <h2 style="margin-top:56px">Is it safe to delete cache files on Mac?</h2>
        <p>For the caches in your own Library folder, yes. A cache is, by definition, a copy an app can make again. The cost is time: the app is slower the first time it rebuilds, and a music or video app may download things again.</p>
        <ul>
          <li><strong>Clear the contents, not the folder.</strong> Leave <code>~/Library/Caches</code> itself in place. Apps expect it to exist.</li>
          <li><strong>Skip Apple's folders.</strong> Folders that start with <code>com.apple.</code> belong to macOS and Apple's apps. macOS manages them and rebuilds them right away, so you gain little.</li>
          <li><strong>Don't expect it to last.</strong> Caches refill as you use your apps. Clear them when you need the room or an app misbehaves, not as a weekly chore.</li>
        </ul>

        <h2 style="margin-top:56px">System caches: leave them to macOS</h2>
        <p>macOS keeps its own caches in <code>/Library/Caches</code> and <code>/System/Library/Caches</code>. Leave both alone. The system folder is protected by System Integrity Protection, and on most Macs <code>/Library/Caches</code> is small anyway; on the Mac this guide was written on, it was 7 MB.</p>
        <p>If you suspect a bad system cache, start up in safe mode, which Apple says deletes some system caches as part of its checks. On a Mac with Apple silicon, shut down, press and hold the power button until the startup options appear, select your disk, then hold Shift and click <strong>Continue in Safe Mode</strong>. Restart normally afterward, and macOS rebuilds what it needs.</p>

        <h2 style="margin-top:56px">Developer caches: npm, Docker, and Xcode</h2>
        <p>If you write code, this is where cache gets big. Package managers keep every version they've ever downloaded, and Xcode keeps build products for every project you've opened. On the Mac this guide was written on, npm's cache alone was 23 GB.</p>
        <p>Each tool clears its own cache, and downloads what it needs again on the next install:</p>
<pre><code>npm cache clean --force
pnpm store prune
yarn cache clean
pip cache purge
brew cleanup --prune=all</code></pre>
        <p>Docker keeps images and build cache inside its disk image. Its own command removes what nothing is using:</p>
<pre><code>docker builder prune
docker system prune</code></pre>
        <p>For Xcode, quit it, then move the folders inside <code>~/Library/Developer/Xcode/DerivedData</code> to the Trash; Xcode rebuilds them on the next build. Folders in <code>~/Library/Developer/Xcode/iOS DeviceSupport</code> come back when you plug that device in again. Simulator runtimes are bigger still, and they count toward System Data; <a href="/system-data">the System Data guide</a> covers removing them with <code>xcrun simctl</code>.</p>
        <p>Every tool has its own page with the real path on a Mac, its flags, and what rebuilds: <a href="/clear-cache/npm">npm</a>, <a href="/clear-cache/yarn">Yarn</a>, <a href="/clear-cache/pip">pip</a>, <a href="/clear-cache/homebrew">Homebrew</a>, <a href="/clear-cache/docker">Docker</a>, <a href="/clear-cache/xcode">Xcode</a>, and more in <a href="/clear-cache">clear cache by tool</a>.</p>
    """,
    "shortcut": """
          <h2>Or reclaim every cache in one window.</h2>
          <p>Disk Forecast finds app caches, package manager caches, Xcode DerivedData and device support, and logs, and explains each one. They rebuild themselves, so they come checked. macOS&#39;s own caches are left alone, and everything goes to the Trash. It&#39;s free.</p>
    """,
    "mockup": "cleanup",
    "cta": "Know before it's full.",
}

# Targets "how to free up disk space on mac" (3,700/mo US, KD 0), plus "how to free up space on mac", "how to clear storage on mac",
# "how to get more storage on mac", and "your startup disk is almost full". "Optimize" appears once, only as Apple's setting name.
FREE_UP = {
    "path": "/free-up-space-on-mac",
    "title": "How to free up disk space on Mac: the complete checklist",
    "description": "How to free up disk space on Mac, in order: the quick wins, the big folders, the developer files, and what to do when your startup disk is almost full.",
    "eyebrow": "Guide",
    "h1": "How to free up disk space on Mac, <em>in order.</em>",
    "lede": "A checklist that starts with the steps that reclaim the most space for the least effort, and ends with the ones only some Macs need. Every step uses something built into macOS, or the tool that made the files.",
    "tldr": "Empty the Trash, then clear out <code>~/Downloads</code> and old installers. Delete apps you don't use. Turn on Apple's own recommendations in <strong>System Settings › General › Storage</strong>. Then go after the big folders: old iPhone backups, caches, developer files, and System Data. Restart when you're done.",
    "card_title": "How to free up space on Mac",
    "card_blurb": "The complete checklist, from emptying the Trash to System Data.",
    "footer": "Free up space on Mac",
    "related": ["/how-to-check-storage-on-mac", "/how-to-clear-cache-on-mac", "/what-is-system-data-on-mac"],
    "faqs": [
        ("What's the fastest way to free up space on a Mac?", "Empty the Trash, then sort your Downloads folder by size and move old installers and big files to the Trash. Restart afterward. Those three steps take five minutes and often reclaim several gigabytes."),
        ("Why is my Mac storage full when I don't have many files?", "Usually because of things you didn't save yourself: local Time Machine snapshots, caches, old iPhone backups, Xcode simulators, or a Docker disk image. Most of that shows up as System Data in Storage settings."),
        ("How much free space should a Mac have?", "There's no official number. A good rule is to keep at least 10 percent of the disk free, and more before a major macOS upgrade, which needs tens of gigabytes to install."),
        ("What does Store in iCloud do?", "It keeps your Desktop and Documents folders, photos, and messages in iCloud, and keeps only recent files and smaller photo versions on your Mac when space runs low. You can download the originals at any time. It needs enough iCloud storage for everything you store."),
        ("Is it safe to use a Mac cleaner app?", "It depends on what the app deletes and whether you can undo it. Look for one that explains each item, uses Apple's own tools for system files, and moves files to the Trash instead of deleting them. Disk Forecast does all three, and it's free."),
        ("Does freeing up space make a Mac run better?", "Only if the disk was nearly full. macOS needs free space for swap, updates, and temporary files, so a Mac with a few gigabytes left can stall. Beyond that, more free space doesn't change much."),
    ],
    "html": """
        <h2>First, see what's taking up space</h2>
        <p>Open <strong>System Settings › General › Storage</strong> and wait for the bar to finish calculating. It splits your disk into categories like Applications, Documents, Photos, and System Data. The biggest category tells you which steps below matter most for your Mac. For more ways to look, including Finder and Terminal, see <a href="/how-to-check-storage-on-mac">how to check Mac storage</a>.</p>

        <h2 style="margin-top:56px">Quick wins: how to free up space on Mac in 5 minutes</h2>
        <ol class="steps">
          <li><b>Empty the Trash.</b> Files you've deleted still take space until you do (<a href="/empty-trash-mac">how to empty the Trash, and what to do when it won't</a>). Choose <strong>Finder › Empty Trash</strong>, or press Command-Shift-Delete in Finder. Photos and Mail have their own: <strong>Recently Deleted</strong> in Photos keeps items for up to 30 days unless you delete them there too.</li>
          <li><b>Clear out Downloads.</b> Open <code>Downloads</code> in Finder, choose <strong>View › as List</strong>, and click the Size column. Old installers (<code>.dmg</code> and <code>.pkg</code> files) and zip files you've already opened are safe to move to the Trash.</li>
          <li><b>Delete apps you don't use.</b> In Storage settings, click the info button next to <strong>Applications</strong> to see them sorted by size. Drag the ones you don't need from the Applications folder to the Trash. Big creative apps and games often take 10 GB or more each.</li>
          <li><b>Turn on Apple's recommendations.</b> At the top of Storage settings: <strong>Store in iCloud</strong> keeps your files, photos, and messages in iCloud and only recent ones on your Mac. <strong>Optimize Storage</strong> removes Apple TV movies and shows you've already watched, and keeps only recent Mail attachments. <strong>Empty Trash Automatically</strong> erases items that have been in the Trash for more than 30 days.</li>
          <li><b>Restart.</b> A restart clears temporary files and swap, and gives macOS a chance to remove old local snapshots. Storage settings also recalculates.</li>
        </ol>

        <h2 style="margin-top:56px">How to clear storage on Mac: the big folders</h2>
        <ol class="steps">
          <li><b>Delete old iPhone and iPad backups.</b> Backups made through Finder live in <code>~/Library/Application Support/MobileSync/Backup</code> and can be tens of gigabytes each. In Storage settings, click the info button next to <strong>iOS Files</strong> to see them and delete the ones for devices you no longer have. <a href="/taking-up-space/iphone-backups">Where iPhone backups are stored</a> has both ways to delete them.</li>
          <li><b>Trim Messages attachments.</b> In Messages, choose <strong>Messages › Settings › General</strong> and set <strong>Keep Messages</strong> to 1 Year or 30 Days. Or click the info button next to <strong>Messages</strong> in Storage settings and delete the largest attachments. See <a href="/taking-up-space/messages">Messages taking up space</a>.</li>
          <li><b>Send cloud files back to the cloud.</b> iCloud Drive and Dropbox keep downloaded copies on your Mac. Remove the downloads and the files stay online: see <a href="/taking-up-space/icloud-drive">iCloud Drive</a> and <a href="/taking-up-space/dropbox">Dropbox</a>.</li>
          <li><b>Clear caches.</b> Apps keep gigabytes of cached files in <code>~/Library/Caches</code>, and they rebuild what they need. <a href="/how-to-clear-cache-on-mac">How to clear cache on Mac</a> covers browsers, apps, and what to leave alone.</li>
          <li><b>Find large files.</b> In a Finder window, press Command-F, click <strong>This Mac</strong>, change <strong>Kind</strong> to <strong>Other › File Size</strong>, and search for files greater than 1 GB. Old screen recordings, videos, and disk images are the usual finds.</li>
          <li><b>Move big media to an external drive.</b> A Photos library, video projects, or a music collection can live on an external SSD. Copy it, confirm the copy opens, then remove the original.</li>
          <li><b>Reclaim System Data.</b> If System Data is the biggest slice, it's usually local Time Machine snapshots, simulator runtimes, or Docker. <a href="/system-data">How to clear System Data</a> walks through each with Apple's own tools.</li>
        </ol>

        <h2 style="margin-top:56px">If you write code</h2>
        <p>Developer Macs fill up differently. Build folders like <code>node_modules</code>, Xcode's DerivedData, simulator runtimes, package manager caches, Docker images, and local AI models add up fast. To list the <code>node_modules</code> folders in your home folder by size:</p>
<pre><code>find ~ -name node_modules -type d -prune -exec du -sh {} + 2>/dev/null | sort -h | tail -20</code></pre>
        <p>Delete the ones in projects you haven't touched in a while; <code>npm install</code> brings them back. For <a href="/ai-models/ollama">Ollama models</a>, <code>ollama list</code> shows what you have and <code>ollama rm &lt;model&gt;</code> removes one; <a href="/ai-models">delete local AI models</a> covers Ollama, LM Studio, and Hugging Face.</p>
        <p>Package managers and build tools keep caches of their own, and each has a command to clear it. <a href="/clear-cache">Clear cache by tool</a> has a page for npm, Docker, Xcode, pip, and six more, and <a href="/taking-up-space/developer-files">developer files taking up space</a> covers DerivedData, simulators, node_modules, and Docker.raw on one page.</p>
        <p>Not sure which folder is the big one? <a href="/taking-up-space">What's taking up space</a> goes folder by folder, including the <a href="/taking-up-space/sleepimage">sleepimage</a> file people often find first.</p>

        <h2 style="margin-top:56px">Your startup disk is almost full: what to do now</h2>
        <p>When free space gets critically low, macOS shows a warning: “Your disk is almost full,” or on older versions, “Your startup disk is almost full.” Its <strong>Manage</strong> button opens Storage settings. Take it seriously. With too little room, apps can't save, updates won't install, Messages warns that incoming messages may be lost, and macOS can't grow swap when memory runs short.</p>
        <ol class="steps">
          <li><b>Make room right away.</b> Empty the Trash and move your biggest downloads to the Trash, then empty it again. Even 10 GB gets you out of the danger zone.</li>
          <li><b>Restart.</b> Swap and temporary files are cleared, and macOS gets a chance to release purgeable space it was holding.</li>
          <li><b>Work through the checklist.</b> Start with whichever category is biggest in Storage settings.</li>
        </ol>

        <h2 style="margin-top:56px">How to get more storage on Mac</h2>
        <p>On most Macs, internal storage can't be upgraded after you buy it. You can still get more room:</p>
        <ul>
          <li><strong>iCloud.</strong> Store in iCloud keeps the originals online and recent files on your Mac. It needs enough iCloud storage for everything you store.</li>
          <li><strong>An external SSD.</strong> Fast enough to keep a Photos library, video projects, or virtual machines on it, and inexpensive per gigabyte.</li>
          <li><strong>Time Machine on an external drive.</strong> Backing up regularly lets macOS clear its local snapshots instead of holding them for the next backup.</li>
        </ul>

        <h2 style="margin-top:56px">What not to delete</h2>
        <ul>
          <li><strong>Anything under /System.</strong> It's on a sealed, read-only volume, and macOS needs all of it.</li>
          <li><strong>Folders in ~/Library/Application Support you don't recognize.</strong> That's where apps keep their data, not their caches. Look up a folder before you remove it.</li>
          <li><strong>Commands from forums that start with <code>sudo rm</code>.</strong> If a step deletes files as administrator, make sure you know exactly which ones.</li>
        </ul>
    """,
    "shortcut": """
          <h2>Get the warning weeks ahead, not at 2 GB.</h2>
          <p>Disk Forecast checks your free space every hour and, after 3 days, tells you when you&#39;ll run out. Its <strong>What changed</strong> list shows which folders grew since any day in the chart. When it&#39;s time, it shows what&#39;s safe to clear and moves it to the Trash. It&#39;s free.</p>
    """,
    "mockup": "forecast",
    "cta": "Know before it's full.",
}

# Targets "how to check mac storage" (7,600/mo US, KD 0), plus "how to check storage on mac", "how to check disk space on mac",
# "how to see what's taking up space on mac", "memory vs storage on mac", and "how to find large files on mac".
CHECK = {
    "path": "/how-to-check-storage-on-mac",
    "title": "How to check Mac storage: 5 ways built into macOS",
    "description": "How to check Mac storage in System Settings, About This Mac, Finder, Disk Utility, and Terminal, then see what's taking up space and find large files.",
    "eyebrow": "Guide",
    "h1": "How to check Mac storage, <em>five ways.</em>",
    "lede": "The fastest way takes three clicks. The others show different numbers, and it helps to know why, especially when your Mac says it's full and Finder disagrees.",
    "tldr": "Choose <strong>Apple menu › System Settings › General › Storage</strong>. The bar at the top shows what's used by category and what's available. For folder sizes, use Finder's <strong>Calculate all sizes</strong>. For exact numbers, run <code>df -h /System/Volumes/Data</code> in Terminal.",
    "card_title": "How to check Mac storage",
    "card_blurb": "Five built-in ways, plus how to find what's taking up space.",
    "footer": "Check Mac storage",
    "related": ["/free-up-space-on-mac", "/what-is-system-data-on-mac", "/how-to-clear-cache-on-mac"],
    "faqs": [
        ("How do I check storage on a MacBook Air or MacBook Pro?", "Choose Apple menu › System Settings › General › Storage. It works the same on every Mac running macOS 13 or later, laptops included. On older versions, it's Apple menu › About This Mac › Storage."),
        ("How do I see what's taking up space on my Mac?", "Storage settings groups it by category; click the info button next to a category to see the files. For folders, open your home folder in Finder in list view, turn on Calculate all sizes in View Options, and sort by size."),
        ("Why does my Mac show more free space than Terminal?", "Finder and Storage settings count purgeable space, like local snapshots and iCloud files macOS can download again, as available. The df command only counts space that's free right now. Finder also uses gigabytes where df -h uses gibibytes."),
        ("What's the difference between memory and storage on a Mac?", "Memory, or RAM, is the short-term workspace apps use while they run, and it empties when you quit them or restart. Storage is the SSD that keeps your files when the Mac is off. About This Mac shows your memory; Storage settings shows your storage."),
        ("Why does Storage settings take so long to load?", "It measures every category when you open it, which can take a minute on a full disk. Let it finish before you trust the numbers, and give it another moment after you delete something."),
    ],
    "html": """
        <h2>1. How to check storage on Mac in System Settings</h2>
        <p>This is Apple's main storage view, and the one to start with.</p>
        <ol class="steps">
          <li><b>Open Storage settings.</b> Choose <strong>Apple menu › System Settings</strong>, click <strong>General</strong> in the sidebar, then click <strong>Storage</strong>. Or press Command-Space and type “Storage.”</li>
          <li><b>Read the bar.</b> Wait for it to finish calculating. Each color is a category, like Applications, Documents, Photos, macOS, and System Data. The number above it is how much is available.</li>
          <li><b>Look inside a category.</b> Scroll down and click the info button next to a category to see its files, sorted by size, with the option to delete them.</li>
        </ol>
        <p>One category won't open up this way: System Data, the gray slice near the end. <a href="/what-is-system-data-on-mac">What is System Data on Mac</a> explains what's in it.</p>

        <h2 style="margin-top:56px">2. About This Mac</h2>
        <p>Choose <strong>Apple menu › About This Mac</strong>, then click <strong>More Info</strong>. That opens <strong>System Settings › General › About</strong>, where the Storage row shows something like “142 GB available of 494 GB.” Click <strong>Storage Settings</strong> there to jump to the full view above. On macOS 12 and earlier, About This Mac had its own Storage tab.</p>

        <h2 style="margin-top:56px">3. Finder</h2>
        <ul>
          <li><strong>The status bar.</strong> Choose <strong>View › Show Status Bar</strong>, and every Finder window shows how much space is available at the bottom.</li>
          <li><strong>Get Info.</strong> Choose <strong>Go › Computer</strong>, select <strong>Macintosh HD</strong>, and press Command-I. The window shows capacity, available, and used.</li>
          <li><strong>Folder sizes.</strong> Open a folder in list view (<strong>View › as List</strong>), choose <strong>View › Show View Options</strong>, and turn on <strong>Calculate all sizes</strong>. Click the Size column to sort. Start with your home folder: this is the quickest way to see which folders are big.</li>
        </ul>

        <h2 style="margin-top:56px">4. Disk Utility</h2>
        <p>Open <strong>Applications › Utilities › Disk Utility</strong>, and select <strong>Macintosh HD</strong> in the sidebar. You'll see used, free, and capacity for the whole disk, including other volumes in the same container. Disk Utility won't break usage down by category, but it's the place to check an external drive too.</p>

        <h2 style="margin-top:56px">5. Terminal: how to check disk space on Mac precisely</h2>
        <p>For exact numbers, open Terminal and run:</p>
<pre><code>df -h /System/Volumes/Data</code></pre>
        <p>Read the <strong>Avail</strong> column. Use <code>/System/Volumes/Data</code>, not <code>/</code>: since macOS Catalina, <code>/</code> is the read-only system volume, so <code>df -h /</code> shows only a few gigabytes used even when your disk is full. To list the biggest folders in your home folder:</p>
<pre><code>du -sh ~/* 2>/dev/null | sort -h</code></pre>
        <p>The biggest are at the bottom. Run the same command on <code>~/Library/*</code> to go one level deeper; it's where caches, app data, and developer files live. The first time, macOS may ask whether Terminal can access folders like Documents and Desktop. Allow it, or those folders are skipped.</p>

        <h2 style="margin-top:56px">Why the numbers don't match</h2>
        <ul>
          <li><strong>Purgeable space.</strong> Finder and Storage settings count space macOS can free on demand, like local snapshots and iCloud files it can download again, as available. <code>df</code> doesn't. On the Mac this guide was written on, <code>df</code> showed 32 GB available while macOS counted 270 GB available for important files.</li>
          <li><strong>GB versus GiB.</strong> Finder counts 1 GB as a billion bytes. <code>df -h</code> counts in gibibytes, about 7 percent larger, so a 994 GB disk shows as 926Gi.</li>
          <li><strong>Timing.</strong> Storage settings measures when you open it and can lag behind what you just deleted. Give it a minute.</li>
        </ul>

        <h2 style="margin-top:56px">How to see what's taking up space on Mac</h2>
        <p>Start with the biggest category in Storage settings. If it's Applications, Documents, or Photos, its info button lists the files (and <a href="/taking-up-space/photos">where photos are stored</a> covers shrinking the Photos library). If it's System Data, the space is in places Storage settings doesn't name, and <a href="/system-data">the System Data guide</a> shows how to reclaim it. If nothing stands out, sort your home folder by size in Finder, and look inside <code>~/Library</code>, <code>~/Downloads</code>, and any code or video folders.</p>

        <h2 style="margin-top:56px">How to find large files on Mac</h2>
        <ol class="steps">
          <li><b>In Storage settings.</b> Click the info button next to <strong>Documents</strong> to see large files and downloads, sorted by size.</li>
          <li><b>In Finder.</b> Press Command-F, click <strong>This Mac</strong>, change <strong>Kind</strong> to <strong>Other</strong>, choose <strong>File Size</strong>, and set it to “is greater than 1 GB.”</li>
          <li><b>In Terminal.</b> Spotlight's index answers in seconds:
<pre><code>mdfind 'kMDItemFSSize > 1000000000'</code></pre>
          Or search your home folder directly, which is slower but includes files Spotlight skips:
<pre><code>find ~ -type f -size +1G 2>/dev/null</code></pre></li>
        </ol>
        <p>Found more than you expected? <a href="/free-up-space-on-mac">The free up space checklist</a> goes through what's safe to remove, in order.</p>

        <h2 style="margin-top:56px">Memory vs storage on Mac</h2>
        <p>They're easy to mix up because both are measured in gigabytes.</p>
        <ul>
          <li><strong>Memory (RAM)</strong> is the workspace apps use while they run. It empties when you quit apps or restart. About This Mac shows how much you have, and <strong>Activity Monitor › Memory</strong> shows how much is in use.</li>
          <li><strong>Storage</strong> is the SSD that keeps your files, apps, and macOS itself when the Mac is off. Everything in this guide checks storage.</li>
          <li><strong>They meet in swap.</strong> When memory runs short, macOS moves some of it to storage. That's why a nearly full disk can bring up “Your system has run out of application memory,” even on a Mac with plenty of RAM.</li>
        </ul>
    """,
    "shortcut": """
          <h2>Or keep it in your menu bar.</h2>
          <p>Disk Forecast shows your free space in the menu bar all day. Click it to see when you&#39;ll run out, the five folders taking the most space, and how much is safe to clear. The Forecast window shows which folders grew this week or this month. It&#39;s free.</p>
    """,
    "mockup": "menu",
    "cta": "Know before it's full.",
}

# Targets "what is system data on mac" (3,600/mo US, KD 1), plus "why is system data so big mac", "system data on mac is huge",
# "how much system data is normal on mac", and "why does system data keep increasing on mac". The how-to lives at /system-data.
WHAT_IS = {
    "path": "/what-is-system-data-on-mac",
    "title": "What is System Data on Mac? A plain-English explanation",
    "description": "What System Data on Mac is, how much is normal, why it gets so big and keeps increasing, and how it relates to the old Other storage category.",
    "eyebrow": "Guide",
    "h1": "What is System Data on Mac, <em>really?</em>",
    "lede": "It's the gray slice in Storage settings that's bigger than you expect and won't say why. Here's what's in it, how much is normal, and why it keeps growing.",
    "tldr": "System Data is macOS's catch-all: everything Storage settings can't file under a named category like Applications, Documents, or Photos. On most Macs it's mostly local Time Machine snapshots, caches, simulator runtimes, Docker and virtual machine disk images, Apple Intelligence models, and the Spotlight index. Tens of gigabytes is common. It keeps increasing because most of what's in it grows as you use your Mac.",
    "card_title": "What is System Data on Mac?",
    "card_blurb": "What's inside it, how much is normal, and why it keeps growing.",
    "footer": "What is System Data",
    "related": ["/system-data", "/free-up-space-on-mac", "/how-to-check-storage-on-mac"],
    "faqs": [
        ("What is System Data in Mac storage?", "It's the category in System Settings › General › Storage for everything macOS doesn't file under a named category. That includes local Time Machine snapshots, caches, logs, simulator runtimes, virtual machine and Docker disk images, Apple Intelligence models, and the Spotlight index."),
        ("How much System Data is normal on a Mac?", "Apple doesn't publish a number. Tens of gigabytes is common on a Mac that's been in use for a while. Past 100 GB, look for local Time Machine snapshots, Xcode simulator runtimes, Docker, or virtual machines."),
        ("Why is my System Data so high on Mac?", "Usually one of three things: local Time Machine snapshots waiting for a backup, developer tools like Xcode simulators and Docker, or caches that grew over months. Purgeable space can also make it look bigger than the space you'd actually get back."),
        ("Why does System Data keep increasing?", "Because most of what's in it is supposed to grow. Time Machine takes a new local snapshot every hour, caches refill as you use apps, and Xcode and Docker add runtimes and images with each update. Clearing it reclaims space; it doesn't stop the growth."),
        ("Is System Data the same as Other storage?", "Yes, more or less. macOS Big Sur and earlier called the catch-all category Other. Apple renamed it System Data in macOS Monterey. Either way, it doesn't include macOS itself, which has its own category."),
        ("Can I delete System Data?", "Not with one button, and not by deleting folders under /System. You reclaim it one part at a time with Apple's own tools: tmutil for snapshots, xcrun simctl for simulators, and so on. The System Data guide walks through each step."),
    ],
    "html": """
        <h2>What System Data is</h2>
        <p>Open <strong>System Settings › General › Storage</strong> and the bar at the top splits your disk into categories: Applications, Documents, Photos, Messages, macOS, and more. Each named category is something macOS can recognize and count. <strong>System Data is everything else.</strong> It's a catch-all, not a single folder, which is why Storage settings can't show you what's inside it the way it can for Documents.</p>
        <p>It's also not the operating system. macOS itself has its own category, simply called macOS, on recent versions. System Data is what builds up around it: files macOS, your apps, and your tools create while you use the Mac. Other people's accounts on the same Mac aren't in it either; they have their own category, <a href="/other-users-and-shared-mac">Other Users &amp; Shared</a>.</p>
        <div class="callout"><p><strong>The short definition.</strong> System Data is space used by files that aren't apps, aren't your documents or media, and aren't macOS itself. Most of it is temporary, rebuildable, or both.</p></div>

        <h2 style="margin-top:56px">What's inside System Data on Mac</h2>
        <ul>
          <li><strong>Local Time Machine snapshots.</strong> If you back up with Time Machine, macOS keeps hourly snapshots on your Mac between backups, so you can restore files even when the backup drive isn't connected. They're the most common reason System Data is huge. <a href="/time-machine-local-snapshots">Here's how to list and delete them</a>.</li>
          <li><strong>Purgeable space.</strong> Space macOS has already marked as reclaimable, like iCloud files it can download again. It frees it on its own when something needs the room. <a href="/purgeable-space-mac">Purgeable space, explained</a>.</li>
          <li><strong>Caches and logs.</strong> Copies apps keep so they don't have to download or rebuild things, plus records of what they did. Some land in named categories, but much of it counts here.</li>
          <li><strong>Simulators and runtimes.</strong> If you've installed Xcode, each iOS, watchOS, or visionOS simulator runtime can take several gigabytes.</li>
          <li><strong>Docker and virtual machines.</strong> Docker keeps all its images, containers, and build cache in one disk image (<a href="/clear-cache/docker">here's how to prune it</a>). Parallels, UTM, and VMware save whole computers as single files.</li>
          <li><strong>Apple Intelligence and Siri models.</strong> On Macs that support it, the on-device models take several gigabytes. <a href="/ai-models/apple-intelligence">Apple Intelligence storage</a> explains what turning it off does.</li>
          <li><strong>The Spotlight index.</strong> The database behind search. Usually small, occasionally not.</li>
        </ul>

        <h2 style="margin-top:56px">How much System Data is normal on a Mac?</h2>
        <p>Apple doesn't publish a number, and it varies a lot with how you use your Mac. As a rough guide:</p>
        <ul>
          <li><strong>A Mac used for everyday work:</strong> often 10 to 40 GB, mostly caches, snapshots, and models.</li>
          <li><strong>A developer's Mac:</strong> often 50 to 150 GB, because simulator runtimes, Docker, and build caches all count here.</li>
          <li><strong>Over 100 GB on a Mac that isn't used for development:</strong> look at local Time Machine snapshots first, especially on a laptop that's rarely connected to its backup drive.</li>
        </ul>
        <p>What matters more than the size is the trend. A big System Data that holds steady is fine. A small one that grows a gigabyte a day isn't.</p>

        <h2 style="margin-top:56px">Why is System Data so big on my Mac?</h2>
        <p>When System Data on a Mac is huge, it's almost always one of these:</p>
        <ol class="steps">
          <li><b>Snapshots waiting for a backup.</b> macOS counts local snapshots as purgeable and removes them after 24 hours or when space runs low, but until then Storage settings may show them as tens of gigabytes. Check with <code>tmutil listlocalsnapshots /</code> in Terminal.</li>
          <li><b>Developer tools.</b> Xcode downloads a new simulator runtime with most updates and keeps the old ones. Docker's disk image grows with every image you pull or build.</li>
          <li><b>Files Storage settings can't place.</b> App data in <code>~/Library</code> that isn't clearly a document, like a chat app's local database, or a game's downloaded content, often lands in System Data.</li>
        </ol>
        <p>Purgeable space can also make System Data look bigger than it is: space macOS would give back the moment you needed it is still drawn in the bar. <a href="/how-to-check-storage-on-mac">How to check Mac storage</a> explains why different tools show different numbers.</p>

        <h2 style="margin-top:56px">Why does System Data keep increasing on Mac?</h2>
        <p>Because most of what's in it is designed to grow. Time Machine takes a new local snapshot every hour. Caches refill as you browse and use apps. Spotlight indexes every new file. Xcode adds runtimes, Docker adds images, and macOS downloads new models with updates. Clearing System Data reclaims space, but it doesn't change the pace it comes back at.</p>
        <p>That's why it helps to watch the trend instead of the total. If System Data and everything else together fill your disk by 2 GB a week, you have months. If it's 2 GB a day, you have a problem, and it's better to know before macOS warns you that your disk is almost full.</p>

        <h2 style="margin-top:56px">System Data vs the old “Other” storage</h2>
        <p>If you remember a big gray “Other” in About This Mac, it's the same idea. macOS Big Sur and earlier called the catch-all category Other. Apple renamed it System Data in macOS Monterey; what it holds didn't change much. On macOS 13 and later, both live in <strong>System Settings › General › Storage</strong> instead of About This Mac.</p>

        <h2 style="margin-top:56px">Can you delete System Data?</h2>
        <p>Parts of it, safely, with Apple's own tools. There's no single button, and you should never delete folders under <code>/System</code> or <code>/private/var</code> by hand. The usual order is: restart, remove local snapshots with <code>tmutil</code>, delete simulator runtimes you don't use with <code>xcrun simctl</code>, clear caches, and prune Docker. <a href="/system-data">How to clear System Data on Mac</a> has every step and command.</p>
    """,
    "shortcut": """
          <h2>See your own System Data, explained.</h2>
          <p>Disk Forecast breaks System Data on your Mac into its parts, sizes each one, says what it is, and runs Apple&#39;s own fix when you confirm. Then it forecasts when your disk will be full, and its <strong>What changed</strong> list shows how much grew inside your home folder and how much outside it, where System Data lives. It&#39;s free.</p>
    """,
    "mockup": "system-data",
    "cta": "Know before it's full.",
}

# Targets "purgeable space mac" (200/mo US, KD 2), "mac purgeable space" (150), "how to clear purgeable space on mac" (100),
# "what is purgeable space on mac" (100), "macos purgeable space" (100), "remove purgeable space mac" (70), and
# "what does purgeable mean on mac" (60). Measured on this Mac with df and URLResourceValues (available vs important usage).
PURGEABLE = {
    "path": "/purgeable-space-mac",
    "title": "Purgeable space on Mac: what it is and how to clear it",
    "description": "What purgeable space on Mac is, why Finder counts it as available, how macOS frees it on its own, and how to clear it when a tool needs real free space.",
    "eyebrow": "Guide",
    "h1": "Purgeable space on Mac, <em>explained.</em>",
    "lede": "Finder says you have plenty of room. Terminal says you're nearly full. Both are right, and the difference is purgeable space: storage macOS has already promised to give back.",
    "tldr": "Purgeable space is storage used by files macOS can delete on its own when it needs room: local Time Machine snapshots, downloaded copies of iCloud files, and caches. Finder and Storage settings count it as available, because macOS frees it the moment an app asks. You rarely need to clear it. When a tool insists on real free space, restart, then delete local snapshots with <code>tmutil</code>.",
    "card_title": "Purgeable space on Mac",
    "card_blurb": "What it is, why Finder counts it as free, and when to clear it.",
    "footer": "Purgeable space",
    "related": ["/time-machine-local-snapshots", "/what-is-system-data-on-mac", "/how-to-check-storage-on-mac"],
    "faqs": [
        ("What is purgeable space on Mac?", "Storage used by files macOS can delete by itself when it needs room, because they can be recreated or downloaded again: local Time Machine snapshots, downloaded copies of iCloud files, and caches. Finder counts it as available."),
        ("What does purgeable mean on a Mac?", "That macOS may remove the file without asking when space runs low. Purgeable files are in use until then, but macOS has already decided they're expendable."),
        ("How do I clear purgeable space on my Mac?", "You usually don't need to: macOS frees it when an app needs room. If a tool demands real free space, restart, delete local Time Machine snapshots with tmutil deletelocalsnapshots, and use Remove Download on big iCloud Drive files."),
        ("Why is purgeable space so large on my Mac?", "Usually local Time Machine snapshots, or iCloud files downloaded with Optimize Mac Storage on. macOS doesn't list what's in it. On one Mac with no snapshots at all, it was still over 200 GB."),
        ("Why does Finder show more free space than Terminal?", "Finder counts purgeable space as available, and df counts only space that's free right now. On one Mac, df showed 32 GB available while macOS counted 270 GB available for important files."),
        ("Is it safe to remove purgeable space?", "It's safe, but it rarely helps. macOS removes it as soon as something needs the room. Deleting it early only means downloading or rebuilding those files sooner."),
    ],
    "html": """
        <h2>What is purgeable space on Mac?</h2>
        <p>Some files on your Mac exist for convenience. They can be recreated, or downloaded again, so macOS marks them as purgeable: it may delete them, without asking, when it needs the room. Purgeable space is the total of those files. The idea arrived in macOS Sierra in 2016, alongside the storage recommendations Storage settings still shows.</p>
        <p>On a typical Mac, three things make up most of it:</p>
        <ul>
          <li><strong>Local Time Machine snapshots.</strong> Hourly snapshots of your disk, kept between backups. They can hold tens of gigabytes of files you've already deleted.</li>
          <li><strong>Downloaded iCloud files.</strong> With Optimize Mac Storage on, the copies of iCloud Drive files on your Mac can be removed and downloaded again later.</li>
          <li><strong>Caches.</strong> Some caches, from apps and from macOS itself, are marked as safe to delete under pressure.</li>
        </ul>
        <p>macOS doesn't publish a list of what it counts, and it doesn't show you one either.</p>

        <h2 style="margin-top:56px">Why Finder counts purgeable space as available</h2>
        <p>Finder and Storage settings show available space as free space plus purgeable space. That's on purpose: if you copy a big file, macOS makes room by purging, so in practice the space is yours. Terminal's <code>df</code> shows only what's free right now. To see both:</p>
<pre><code>df -h /System/Volumes/Data</code></pre>
        <p>Then compare its <strong>Avail</strong> column with Finder: choose <strong>Go › Computer</strong>, select <strong>Macintosh HD</strong>, and press Command-I. On the Mac this guide was written on, <code>df</code> showed 32 GB available while macOS counted 270 GB available for important files. That's about 235 GB of purgeable space, with no Time Machine snapshots on the disk at all.</p>

        <h2 style="margin-top:56px">How macOS reclaims it</h2>
        <p>When an app asks for more space than is free, a background service in macOS deletes purgeable files until there's enough, starting with what's least useful. Local snapshots go oldest first, iCloud downloads are removed, and caches are cleared. It usually happens within seconds, and you won't see it.</p>
        <p>Time Machine's own tool shows the mechanism. <code>tmutil thinlocalsnapshots</code> takes an amount to reclaim and an urgency from 1 to 4, which is how macOS asks for space with more or less force.</p>

        <h2 style="margin-top:56px">How to clear purgeable space on Mac</h2>
        <p>Most of the time, don't. It's already counted as free, and deleting it early only means downloading or rebuilding those files sooner. Clear it when a tool reads raw free space and refuses to run, like a large installer, a virtual machine asking for a fixed-size disk, or a script that checks <code>df</code>.</p>
        <ol class="steps">
          <li><b>Restart.</b> Temporary files and swap are cleared, and macOS takes the chance to purge.</li>
          <li><b>Delete local Time Machine snapshots.</b> They're usually the biggest part. List them, then delete by date:
<pre><code>tmutil listlocalsnapshots /
tmutil deletelocalsnapshots 2026-10-05-093012</code></pre>
          <a href="/time-machine-local-snapshots">Time Machine local snapshots</a> has every command and what each removes.</li>
          <li><b>Remove iCloud downloads.</b> In iCloud Drive, Control-click big files or folders and choose <strong>Remove Download</strong>. See <a href="/taking-up-space/icloud-drive">iCloud Drive taking up space</a>.</li>
        </ol>
        <p>What you can't do is empty purgeable space with a single button. macOS doesn't offer one. Apps that promise to remove it usually fill the disk with a temporary file until macOS purges, which macOS would have done anyway the moment you needed the room.</p>

        <h2 style="margin-top:56px">Where local snapshots fit in</h2>
        <p>On a Mac that backs up with Time Machine, snapshots are often most of the purgeable space, and also the part that makes System Data look huge in Storage settings. They're also the only part you can list and delete by name. If your purgeable number grows overnight and drops after a backup, snapshots are why. For the rest of System Data, see <a href="/what-is-system-data-on-mac">what is System Data on Mac</a>.</p>
    """,
    "shortcut": """
          <h2>Disk Forecast and purgeable space</h2>
          <p>Disk Forecast shows purgeable space as the first row of its System Data window, sized the way macOS reports it: what&#39;s available for important files, minus what&#39;s free right now. There&#39;s no button to clear it, on purpose, since macOS frees it when it&#39;s needed. Its free-space number counts purgeable space as available, like Finder, so the forecast doesn&#39;t cry wolf. The snapshots row next to it lists each snapshot and removes them with <code>tmutil</code> after you confirm. It&#39;s free.</p>
    """,
    "mockup": "system-data",
    "cta": "Know before it's full.",
}

# Targets "delete time machine snapshots" (80/mo US, KD 1), "how to delete time machine snapshots" (50), "time machine local
# snapshots" (40), "time machine snapshots" (40), "delete local time machine snapshots" (40), and "tmutil deletelocalsnapshots" (20).
# Commands from man tmutil on macOS 26.6. Only tmutil listlocalsnapshots / and listlocalsnapshotdates / were run (both empty;
# Time Machine has no destination on this Mac), plus diskutil apfs listSnapshots, read-only.
SNAPSHOTS = {
    "path": "/time-machine-local-snapshots",
    "title": "Time Machine local snapshots: how to delete them on Mac",
    "description": "What Time Machine local snapshots are, how to list them with tmutil, how to delete one or all of them, and why they come back every hour while backups are on.",
    "eyebrow": "Guide",
    "h1": "Time Machine local snapshots, <em>and how to delete them.</em>",
    "lede": "If you back up with Time Machine, your Mac quietly keeps snapshots of itself on its own disk. They're why deleted files don't free space right away, and often why System Data is huge. Here's how to see them and remove them.",
    "tldr": "List them with <code>tmutil listlocalsnapshots /</code>. Delete one with <code>tmutil deletelocalsnapshots</code> and its date, like <code>2026-10-05-093012</code>, or all of them on the startup disk with <code>tmutil deletelocalsnapshots /</code>. Add <code>sudo</code> if macOS refuses. Your backups on the backup disk aren't touched. macOS removes each snapshot after 24 hours, or sooner when space runs low, and makes a new one every hour while automatic backups are on.",
    "card_title": "Time Machine local snapshots",
    "card_blurb": "List and delete them with tmutil, and why they come back.",
    "footer": "Time Machine snapshots",
    "related": ["/purgeable-space-mac", "/system-data", "/what-is-system-data-on-mac"],
    "faqs": [
        ("How do I delete Time Machine local snapshots?", "Run tmutil listlocalsnapshots / in Terminal, then tmutil deletelocalsnapshots with a date from the list, like 2026-10-05-093012. To delete every local snapshot on the startup disk, run tmutil deletelocalsnapshots /. Add sudo if macOS says you don't have permission."),
        ("Is it safe to delete Time Machine local snapshots?", "Yes. They're extra copies on your Mac's own disk. Your backups on the Time Machine disk aren't touched. You lose the ability to restore from the last few hours while the backup disk is away."),
        ("Why do Time Machine snapshots keep coming back?", "Time Machine takes a new local snapshot every hour while automatic backups are on. macOS removes each after 24 hours, or sooner when space runs low. Turning off automatic backups stops new ones."),
        ("Can I turn off Time Machine local snapshots?", "Not on their own. The old tmutil disablelocal command no longer works on recent macOS. Turning off automatic backups stops them, along with the backups."),
        ("Where are Time Machine local snapshots stored?", "On your startup disk, as APFS snapshots of the data volume. They aren't files in a folder, which is why Finder can't show them. tmutil listlocalsnapshots / lists them by name."),
        ("Do local snapshots count as System Data?", "Yes. Storage settings counts them in System Data, and macOS counts them as purgeable, so Finder includes them in available space."),
    ],
    "html": """
        <h2>What are Time Machine local snapshots?</h2>
        <p>When Time Machine is set up, it takes a snapshot of your startup disk every hour and keeps it on that disk. A snapshot is a frozen view of every file as it was at that moment. It lets you restore something from this morning even when the backup drive is at home, and it gives Time Machine a consistent copy to back up from.</p>
        <p>Snapshots are cheap to make, but they hold on to the past. Delete a 20 GB video after a snapshot was taken, and the snapshot still has it, so the space doesn't come back until that snapshot goes. That's the usual reason a Mac that “should” have free space doesn't.</p>
        <ul>
          <li><strong>How long they last.</strong> macOS removes each local snapshot after 24 hours, and sooner when space runs low.</li>
          <li><strong>Where they're counted.</strong> In System Data in Storage settings, and as purgeable space, so Finder treats them as available.</li>
          <li><strong>What they aren't.</strong> A backup. They're on the same disk as your files, so they can't save you from a failed drive.</li>
        </ul>

        <h2 style="margin-top:56px">How to list local snapshots</h2>
<pre><code>tmutil listlocalsnapshots /
tmutil listlocalsnapshotdates /</code></pre>
        <p>The first lists snapshots by name, like <code>com.apple.TimeMachine.2026-10-05-093012.local</code>. The second lists only the dates, in the <code>YYYY-MM-DD-HHMMSS</code> form the delete command takes. Both only read. On the Mac this guide was written on, Time Machine has no backup disk set up, and both came back empty: no backup disk, no local snapshots.</p>
        <p>To see every APFS snapshot on the data volume, including ones other apps made, there's also <code>diskutil apfs listSnapshots /System/Volumes/Data</code>.</p>

        <h2 style="margin-top:56px">How to delete Time Machine snapshots</h2>
        <ol class="steps">
          <li><b>Delete one.</b> Use a date from the list:
<pre><code>tmutil deletelocalsnapshots 2026-10-05-093012</code></pre>
          The manual says a date deletes the local snapshots with that date on all mounted disks.</li>
          <li><b>Delete all of them on the startup disk.</b> Give it the disk instead of a date:
<pre><code>tmutil deletelocalsnapshots /</code></pre></li>
          <li><b>Or thin them by size.</b> Ask Time Machine to reclaim an amount, in bytes, with an urgency from 1 to 4. This asks for 10 GB at the highest urgency:
<pre><code>tmutil thinlocalsnapshots / 10000000000 4</code></pre>
          macOS picks which snapshots to remove to get there.</li>
        </ol>
        <p>If <code>tmutil</code> answers with a permissions error, run the same command with <code>sudo</code> in front and enter your password. Your backups on the Time Machine disk are separate, and none of these commands touch them.</p>

        <h2 style="margin-top:56px">Why they come back</h2>
        <p>Because Time Machine makes a new one every hour. Deleting snapshots reclaims space now; it doesn't change the schedule. Recent versions of macOS dropped the old <code>tmutil disablelocal</code> command, so there's no switch for local snapshots alone. You can:</p>
        <ul>
          <li><strong>Back up more often.</strong> Connect the backup disk regularly, and macOS has less reason to keep snapshots around.</li>
          <li><strong>Let macOS handle it.</strong> When space runs low, it thins snapshots on its own. They're purgeable for a reason.</li>
          <li><strong>Turn off automatic backups.</strong> In <strong>System Settings › General › Time Machine</strong>. No backups means no snapshots, which is a bad trade on most Macs.</li>
        </ul>
        <p>Snapshots are only one part of System Data. For the rest, see <a href="/system-data">how to clear System Data</a>, and for why Finder shows them as free space, <a href="/purgeable-space-mac">purgeable space on Mac</a>.</p>
    """,
    "shortcut": """
          <h2>Disk Forecast and local snapshots</h2>
          <p>Disk Forecast lists your local snapshots by name in its System Data window. Its <strong>Remove local snapshots…</strong> button shows you the exact <code>tmutil deletelocalsnapshots</code> command for each date, and runs it only after you confirm. If macOS refuses, it asks for your administrator password and runs the same commands. Your backups on the backup disk aren&#39;t touched. It&#39;s free.</p>
    """,
    "mockup": "system-data",
    "cta": "Know before it's full.",
}

# Targets "other users and shared mac storage" (600/mo US, KD 0) and its variants: "what is other users and shared on mac" (200),
# "how to delete other users and shared on mac" (100), "other users and shared mac storage delete" (100), ~1,450 in all.
# Facts from macOS 26.6: the category name and what it measures come from StorageManagement's OtherUsersStorageExtension
# (other accounts' home folders, /Users/Shared/, /Users/Deleted Users/); the delete-account labels from UsersGroups.appex.
OTHER_USERS = {
    "path": "/other-users-and-shared-mac",
    "title": "Other Users & Shared Mac storage: what's in it",
    "description": "What Other Users & Shared means in Mac Storage settings, how to check what's in it, and how to delete other accounts and shared files without losing anything.",
    "eyebrow": "Guide",
    "h1": "Other Users &amp; Shared on Mac storage, <em>explained.</em>",
    "lede": "It's a newer category in Storage settings, and it can't be opened like Documents or Applications. Here's what macOS counts in it, how to see it yourself, and what's safe to remove.",
    "tldr": "Other Users &amp; Shared is the space used by everything in <code>/Users</code> that isn't your own home folder: other people's accounts on this Mac, the <code>/Users/Shared</code> folder, and <code>/Users/Deleted Users</code>, where macOS keeps disk images of deleted accounts. To reclaim it, sign in as the other user and clean up, delete accounts nobody uses in <strong>System Settings › Users &amp; Groups</strong>, or remove what you recognize in the Shared folder.",
    "card_title": "Other Users & Shared",
    "card_blurb": "Other accounts, the Shared folder, and deleted users' images.",
    "footer": "Other Users & Shared",
    "related": ["/how-to-check-storage-on-mac", "/what-is-system-data-on-mac", "/purgeable-space-mac"],
    "faqs": [
        ("What is Other Users & Shared on Mac storage?", "It's the Storage settings category for files in /Users that aren't in your home folder: other accounts' home folders, the /Users/Shared folder, and /Users/Deleted Users, which holds disk images of deleted accounts."),
        ("How do I delete Other Users & Shared on my Mac?", "There's no single button. Delete accounts nobody uses in System Settings › Users & Groups, remove old disk images from /Users/Deleted Users, and move files you recognize out of /Users/Shared. Another person's files are theirs to clean up."),
        ("Why is Other Users & Shared so big when I'm the only user?", "Look in /Users/Shared and /Users/Deleted Users first. Apps sometimes keep shared data in /Users/Shared, and a deleted account's saved home folder can be tens of gigabytes. Storage settings also measures when you open it, so give it a minute."),
        ("Is it safe to delete the Shared folder on Mac?", "Not the folder itself; macOS expects /Users/Shared to exist. Files inside it are safe to remove if you know what they are. Some apps keep their shared data there, so look before you delete."),
        ("What happens to files when I delete a user on Mac?", "macOS asks. You can save the home folder in a disk image, which goes to /Users/Deleted Users, leave the home folder where it is, or delete it. Only deleting it reclaims the space."),
    ],
    "html": """
        <h2>What is Other Users &amp; Shared on Mac?</h2>
        <p>Open <strong>System Settings › General › Storage</strong> on a recent version of macOS, and one of the categories is <strong>Other Users &amp; Shared</strong>. It counts the space used by folders in <code>/Users</code> that aren't yours. On macOS 26.6, the part of Storage settings that measures it looks at three places:</p>
        <ul>
          <li><strong>Other accounts' home folders.</strong> Everyone else who has a login on this Mac, with their documents, photos, apps' data, and caches.</li>
          <li><strong>/Users/Shared.</strong> A folder every account can read and write. People drop files there to share them, and some apps keep shared data or downloads there.</li>
          <li><strong>/Users/Deleted Users.</strong> When you delete an account and choose to save its home folder in a disk image, the image goes here and stays until you remove it.</li>
        </ul>
        <p>Your own home folder isn't in it. That's counted in Documents, Applications, Photos, and the other categories.</p>

        <h2 style="margin-top:56px">How to check what's in it</h2>
        <p>Storage settings shows the total but won't list the files. In Finder, choose <strong>Go › Go to Folder</strong>, type <code>/Users</code>, and press Return to see every account and the Shared folder. To measure them in Terminal:</p>
<pre><code>ls /Users
du -sh /Users/Shared
sudo du -sh /Users/*</code></pre>
        <p>Other people's home folders are private, so the last line needs your administrator password, and Terminal may still be blocked from some of their folders without Full Disk Access. On the Mac this guide was written on, <code>/Users</code> holds one account and the Shared folder, which was 3.5 MB, and there's no Deleted Users folder. If yours has more, that's where your number comes from.</p>

        <h2 style="margin-top:56px">What's safe to delete</h2>
        <h3>Other accounts</h3>
        <p>Those files belong to someone. The safe way to reclaim space is to sign in as that user and clean up the way you would on your own account. For an account nobody uses anymore, open <strong>System Settings › Users &amp; Groups</strong>, click the info button next to it, and click <strong>Delete User…</strong>. macOS asks what to do with the home folder:</p>
        <ul>
          <li><strong>Save the home folder in a disk image.</strong> It moves into <code>/Users/Deleted Users</code>, which is still Other Users &amp; Shared.</li>
          <li><strong>Don't change the home folder.</strong> The folder stays in <code>/Users</code>, and so does the space.</li>
          <li><strong>Delete the home folder.</strong> The only choice that reclaims the space. Copy anything worth keeping first.</li>
        </ul>
        <h3>The Shared folder</h3>
        <p>Keep <code>/Users/Shared</code> itself; macOS expects it. Inside, delete what you recognize: old installers, files someone shared and forgot. If a folder is named after an app, it may be that app's shared data, so check before you remove it. On the Mac this guide was written on, it held <code>Relocated Items</code> folders, where macOS upgrades put files they moved aside, and <code>SC Info</code>, which Apple's media apps use. Look through a Relocated Items folder before deleting it, and leave SC Info alone.</p>
        <h3>Deleted Users</h3>
        <p>Each disk image here is a former account's whole home folder. Double-click one to open it and check what's inside. Once you're sure nothing is needed, move the image to the Trash and empty it.</p>

        <h2 style="margin-top:56px">If you're the only user</h2>
        <p>Then Other Users &amp; Shared should be small. If it isn't, check <code>/Users/Shared</code> and <code>/Users/Deleted Users</code> with the commands above; one of them almost always explains it. Storage settings measures when you open it and can lag behind, so give it a minute, or a restart, before you trust a number that looks wrong. For categories that are big for other reasons, see <a href="/what-is-system-data-on-mac">what is System Data on Mac</a> and <a href="/how-to-check-storage-on-mac">how to check Mac storage</a>.</p>
    """,
    "shortcut": """
          <h2>Disk Forecast and Other Users &amp; Shared</h2>
          <p>Disk Forecast scans your own home folder, not other accounts or <code>/Users/Shared</code>, so it won&#39;t list or delete anything in this category. What it does see is the whole disk&#39;s free space, every hour, which includes everything every account uses. After 3 days, it tells you when the disk will be full, so another account filling it up doesn&#39;t catch you out. It&#39;s free.</p>
    """,
    "mockup": "forecast",
    "cta": "Know before it's full.",
}

# In reading order: the hub and every footer list them this way.
# ------------------------------------------------------------------ Empty the Trash
# Targets "how to empty trash on mac" (1,200/mo US, KD 0), "empty trash mac" (450, KD 1), "where is trash on mac" (400,
# KD 0), and "trash not emptying mac". Checked on macOS 26.6 on 2026-10-13: Terminal gets "Operation not permitted" on
# ~/.Trash without Full Disk Access; Finder's "Remove items from the Trash after 30 days" was on (FXRemoveOldTrashItems).
TRASH = {
    "path": "/empty-trash-mac",
    "title": "How to empty the Trash on Mac, and when it won't empty",
    "description": "How to empty the Trash on a Mac, where the Trash is, how to empty it automatically after 30 days, and what to do when it won't empty or space doesn't come back.",
    "eyebrow": "Guide",
    "h1": "How to empty the Trash on Mac, <em>and get the space back.</em>",
    "lede": "Deleting a file on a Mac only moves it to the Trash. The space comes back when you empty it. Here's how, where the Trash is, how to make it empty itself, and what to do when it won't.",
    "tldr": "Click the Trash at the right end of the Dock, then click <strong>Empty</strong> in the top-right corner of the window. Or press <strong>Shift-Command-Delete</strong> in Finder. To have macOS do it for you, turn on <strong>Finder › Settings › Advanced › Remove items from the Trash after 30 days</strong>. If free space doesn't go up afterward, local Time Machine snapshots may still be holding the files.",
    "card_title": "Empty the Trash",
    "card_blurb": "Where it is, emptying it on a schedule, and when it won't empty.",
    "footer": "Empty the Trash",
    "related": ["/free-up-space-on-mac", "/time-machine-local-snapshots", "/purgeable-space-mac"],
    "faqs": [
        ("How do I empty the Trash on my Mac?", "Click the Trash icon in the Dock, then click Empty in the top-right corner of the window. You can also choose Finder › Empty Trash, or press Shift-Command-Delete. macOS asks you to confirm first."),
        ("Where is the Trash on a Mac?", "At the right end of the Dock, or the bottom if your Dock is on the side. The files themselves are in a hidden folder in your home folder, ~/.Trash, and each external drive keeps its own."),
        ("Can I make the Trash empty automatically?", "Yes. In Finder, choose Finder › Settings, click Advanced, and turn on Remove items from the Trash after 30 days. Anything that's been in the Trash for 30 days is deleted for good."),
        ("Why won't my Trash empty?", "Usually an app still has one of the files open. Quit that app, or restart, and try again. A locked file won't delete either: select it, choose File › Get Info, and turn off Locked. If Finder says a pathname is too long, the folder is nested deeper than Finder can delete, which happens with node_modules and git worktrees; drag it out of the Trash and delete it from Terminal, or let Disk Forecast empty the Trash."),
        ("I emptied the Trash but didn't get any space back. Why?", "Local Time Machine snapshots can keep deleted files on the disk until macOS removes the snapshot. Purgeable space can also make the number in Finder move slowly. Give it a few minutes, then check local snapshots."),
        ("Can I get files back after emptying the Trash?", "Only from a backup, like Time Machine. Before you empty it, you can put anything back: select it in the Trash and choose File › Put Back."),
    ],
    "html": """
        <h2>How to empty the Trash on Mac</h2>
        <ol class="steps">
          <li><b>Open the Trash.</b> Click the Trash icon at the right end of the Dock. It looks full when there's something in it.</li>
          <li><b>Look before you empty.</b> Everything in this window will be deleted for good. To keep something, select it and choose <strong>File › Put Back</strong>, which returns it to where it was.</li>
          <li><b>Click Empty.</b> It's in the top-right corner of the window. macOS asks you to confirm.</li>
        </ol>
        <p>Two faster ways do the same thing: Control-click the Trash in the Dock and choose <strong>Empty Trash</strong>, or press <strong>Shift-Command-Delete</strong> in Finder. Add Option, <strong>Option-Shift-Command-Delete</strong>, to skip the confirmation.</p>
        <p>To delete one item without emptying everything, open the Trash, Control-click the item, and choose <strong>Delete Immediately</strong>.</p>

        <h2 style="margin-top:56px">Where is the Trash on a Mac?</h2>
        <p>In the Dock, at the right end, or at the bottom if your Dock sits on the side of the screen. It can't be removed from the Dock.</p>
        <p>The files themselves live in a hidden folder in your home folder, <code>~/.Trash</code>. Each external drive keeps its own Trash too, in a hidden folder at the top of the drive, so files you delete from a USB drive still take space on that drive until you empty the Trash. On the Mac this guide was written on, Terminal got “Operation not permitted” trying to read <code>~/.Trash</code>: macOS guards it, so use Finder rather than Terminal.</p>

        <h2 style="margin-top:56px">Empty the Trash automatically</h2>
        <p>macOS can delete anything that's been in the Trash for 30 days, so it never fills up quietly:</p>
        <ol class="steps">
          <li><b>Open Finder settings.</b> In Finder, choose <strong>Finder › Settings</strong>, then click <strong>Advanced</strong>.</li>
          <li><b>Turn it on.</b> Select <strong>Remove items from the Trash after 30 days</strong>.</li>
        </ol>
        <p>Storage settings offers the same thing as <strong>Empty Trash Automatically</strong>, under Recommendations in <strong>System Settings › General › Storage</strong>. Either way, you still have 30 days to change your mind about anything you delete.</p>

        <h2 style="margin-top:56px">When the Trash won't empty</h2>
        <ul>
          <li><strong>“The operation can't be completed because the item is in use.”</strong> An app still has the file open. Quit the app it belongs to and try again. If you can't tell which one, restart and empty the Trash first thing. A program can even be running from inside the Trash, like a tool an AI agent started from a <code>node_modules</code> folder you deleted.</li>
          <li><strong>“Can't move it to the Trash because its pathname is too long.”</strong> The folder is nested deeper than Finder can handle, which happens with <code>node_modules</code> and git worktrees. Drag it out of the Trash to your home folder, then delete it in Terminal with <code>rm -r ~/</code> followed by its name. Terminal can't reach it while it's still in the Trash.</li>
          <li><strong>A locked file.</strong> Select it in the Trash, choose <strong>File › Get Info</strong>, and turn off <strong>Locked</strong>.</li>
          <li><strong>You don't have permission.</strong> The file belongs to another user or to the system. In <strong>File › Get Info</strong>, open <strong>Sharing &amp; Permissions</strong>, click the lock, and give yourself Read &amp; Write.</li>
          <li><strong>An external drive.</strong> Its Trash only empties while it's connected. Plug it back in, then empty the Trash.</li>
        </ul>

        <h2 style="margin-top:56px">Emptied the Trash, and still no space?</h2>
        <p>Emptying the Trash deletes the files, but two things can keep the space from showing up right away:</p>
        <ul>
          <li><strong>Local Time Machine snapshots.</strong> If Time Machine is on, macOS keeps snapshots of your disk, and a snapshot holds onto files that existed when it was taken. The space comes back when the snapshot is removed. <a href="/time-machine-local-snapshots">How to delete local snapshots</a> shows how to see them and remove them.</li>
          <li><strong>Purgeable space.</strong> Finder counts space macOS can free on demand as available, so the number can look the same before and after. <a href="/purgeable-space-mac">Purgeable space, explained</a>.</li>
        </ul>
        <p>Other apps keep their own trash too. Photos keeps deleted photos in <strong>Recently Deleted</strong> for 30 days, and Mail keeps deleted messages in its Trash mailbox. Emptying the Finder Trash doesn't touch either one.</p>
    """,
    "shortcut": """
          <h2>Disk Forecast and the Trash</h2>
          <p>Disk Forecast shows what&#39;s in your Trash in its menu, like <strong>Empty Trash: 8.4 GB…</strong>, and empties it after you confirm. It works on what Finder gives up on, like folders whose path is too long and locked files. Anything an app still has open stays, and Disk Forecast names the app so you can quit it. Everything you clear goes to the Trash first, unless you choose <strong>Delete Immediately</strong>. It&#39;s free.</p>
    """,
    "mockup": "cleanup",
    "cta": "Know before it's full.",
}

# ------------------------------------------------------------------ Is 256 GB enough
# Targets "is 256gb enough for macbook air" (400/mo US, KD 0), "is 256gb enough for macbook" (100), "macbook storage
# upgrade" (100), "is 512gb enough for macbook" (20). Measured 2026-10-13 on a MacBook Pro (M4 Pro, 1 TB, macOS 26.6):
# APFS System 12.6 GB, Preboot 9.0 GB, Recovery 1.3 GB, VM 23.6 GB; /Applications 36 GB for 75 apps; ~/Library/Caches
# 18 GB; each iOS simulator runtime 17.1 and 17.5 GB; Disk Forecast history 283.5 GB free on Oct 5, 6.3 GB on Oct 8.
# Apple: the M5 MacBook Air (March 3, 2026) starts at 512 GB; MacBook Airs from the M1 (2020) to the M4 (2025) started at 256 GB.
STORAGE_SIZE = {
    "path": "/is-256gb-enough-for-mac",
    "title": "Is 256GB enough for a MacBook? Real numbers for 2026",
    "description": "Is 256GB enough for a MacBook Air? What macOS, apps, and caches really take, who's fine with 256GB, and who needs 512GB or more, with numbers from a real Mac.",
    "eyebrow": "Guide",
    "h1": "Is 256 GB enough for a Mac? <em>It depends on how fast you fill it.</em>",
    "lede": "For email, documents, the web, and photos kept in iCloud, yes. For coding, video, music, local AI, or games, it fills up fast. Here's what really takes the space, measured on a real Mac, and how to tell which group you're in.",
    "tldr": "256 GB is enough if your files mostly live in iCloud or other cloud services and you don't make video, code, or run local AI models. macOS takes about 23 GB before you add anything, and caches, apps, and swap add tens of gigabytes more. If you're buying now, 512 GB is the safer choice: it's where the MacBook Air starts since the M5 model in March 2026, and a MacBook's storage can't be upgraded later.",
    "card_title": "Is 256 GB enough?",
    "card_blurb": "What macOS, apps, and caches really take, and who needs more.",
    "footer": "Is 256 GB enough?",
    "related": ["/how-to-check-storage-on-mac", "/free-up-space-on-mac", "/memory-vs-storage-mac"],
    "faqs": [
        ("Is 256 GB enough for a MacBook Air?", "For browsing, email, documents, streaming, and photos stored in iCloud, yes. For coding, video editing, music production, local AI models, or games, 512 GB or more is the safer choice."),
        ("How much space does macOS take?", "On the Mac this guide was written on, macOS 26.6's own volumes took about 23 GB: 12.6 GB for the system, 9 GB for Preboot, and 1.3 GB for Recovery. Swap files and caches come on top of that and change from day to day."),
        ("Is 512 GB enough for a MacBook?", "For most people, including many developers, yes. Video editors, people with large Photos libraries kept on the Mac, and anyone running several local AI models or iOS simulators should look at 1 TB."),
        ("Can I upgrade the storage on a MacBook later?", "No. On MacBooks with Apple silicon, the storage is part of the logic board. You can add an external SSD, but you can't make the internal drive bigger."),
        ("Is it worth paying for more storage on a Mac?", "If your disk would otherwise fill within the Mac's life, yes, because you can't add it later. Check how fast your current Mac fills: Disk Forecast shows it as a daily rate."),
        ("Does iCloud help with a 256 GB Mac?", "Yes. With Optimize Mac Storage on, iCloud Drive and Photos keep older files in the cloud and download them when you open them. You need enough iCloud storage to hold everything."),
    ],
    "html": """
        <h2>What fills a Mac before your own files</h2>
        <p>A Mac's disk is never empty, even on day one. These numbers come from the MacBook Pro this guide was written on, running macOS 26.6:</p>
        {{TABLE:base}}
        <p>So before you save a single file, a couple of dozen gigabytes are gone, and a busy Mac can have another 50 to 80 GB in apps, caches, and swap. On a 256 GB Mac, that's a third of the disk.</p>

        <h2 style="margin-top:56px">Who 256 GB is enough for</h2>
        <ul>
          <li><strong>Web, email, documents, and streaming.</strong> Browsers and Office files are small, and music and video streams instead of downloading.</li>
          <li><strong>Photos and files in iCloud.</strong> With <strong>Optimize Mac Storage</strong> on in Photos and iCloud Drive, older originals stay in the cloud and download when you open them.</li>
          <li><strong>A second Mac.</strong> A Mac that's mainly for travel or meetings, with your big files on another one.</li>
        </ul>

        <h2 style="margin-top:56px">Who should get 512 GB or more</h2>
        <ul>
          <li><strong>Developers.</strong> Xcode's simulator runtimes are about 17 GB each, and on the Mac this guide was written on, package manager caches and old build folders took over 100 GB.</li>
          <li><strong>Video, photo, and music work.</strong> A Final Cut Pro library grows with every project, and Logic Pro's full sound library alone is tens of gigabytes.</li>
          <li><strong>Local AI.</strong> One Ollama model is 2 to 40 GB, and people rarely keep just one. See <a href="/ai-models/ollama">how to remove Ollama models</a>.</li>
          <li><strong>Games.</strong> Many big games are 50 GB or more each.</li>
          <li><strong>A Photos library kept on the Mac.</strong> Without iCloud's Optimize Mac Storage, every original photo and video is on the disk.</li>
        </ul>
        <p>For any of these, 1 TB is a better fit than 512 GB if you can afford it, because a MacBook's storage can't be upgraded after you buy it.</p>

        <h2 style="margin-top:56px">The better question: how fast do you fill it?</h2>
        <p>A Mac that fills by 100 MB a day will be fine at 256 GB for years. One that fills by 3 GB a day won't last a semester. The Mac this guide was written on went from 283 GB free to 6 GB free in three days, when an AI coding agent made dozens of copies of a large project. That would have filled a 256 GB Mac on the first afternoon.</p>
        <p>Your current Mac is the best evidence you have. Check how much it uses now with <a href="/how-to-check-storage-on-mac">how to check Mac storage</a>, and watch how that number moves over a week or two. If you're already short on room, <a href="/free-up-space-on-mac">free up space on Mac</a> covers what's safe to clear.</p>

        <h2 style="margin-top:56px">Making 256 GB work</h2>
        <ul>
          <li><strong>Turn on Optimize Mac Storage</strong> for iCloud Drive in <strong>System Settings › Apple Account › iCloud</strong>, and in <strong>Photos › Settings › iCloud</strong>.</li>
          <li><strong>Keep big archives on an external SSD.</strong> Old video projects, finished work, and installers you might need again.</li>
          <li><strong>Empty the Trash on a schedule.</strong> <a href="/empty-trash-mac">Have macOS empty it after 30 days</a>.</li>
          <li><strong>Clear caches when they grow.</strong> They rebuild, but they don't need to sit there between uses. See <a href="/how-to-clear-cache-on-mac">how to clear cache on Mac</a>.</li>
        </ul>
    """,
    "tables": {"base": {"head": ["What", "On the Mac we measured"], "rows": [
        ("macOS itself (System, Preboot, and Recovery volumes)", "22.9 GB"),
        ("Swap files, while busy, on a Mac with 48 GB of memory", "23.6 GB"),
        ("75 apps in /Applications", "36 GB"),
        ("App caches in ~/Library/Caches", "18 GB"),
        ("One iOS simulator runtime, for Xcode", "17 GB"),
    ]}},
    "shortcut": """
          <h2>See how fast your Mac fills</h2>
          <p>Disk Forecast checks your free space every hour and, after 3 days, shows how much you use on a typical day and when the disk will be full. Its <strong>What changed</strong> list shows which folders grew. Run it on the Mac you have now, and you&#39;ll know whether 256 GB, 512 GB, or 1 TB fits the way you work. It&#39;s free.</p>
    """,
    "mockup": "forecast",
    "cta": "Know before it's full.",
}

# ------------------------------------------------------------------ Other storage
# Targets "how to delete other storage on mac" (150/mo US, KD 0), "how to clear other storage on mac" (150), "what is
# other storage on mac" (90), "how to get rid of other storage on mac" (90), "macbook other storage" (60). Its own
# parent topic, so it isn't folded into /what-is-system-data-on-mac. Fact: macOS Monterey (12, 2021) renamed Storage's
# "Other" to "System Data" (Macworld, Apple Community threads), and "System" to "macOS".
OTHER_STORAGE = {
    "path": "/other-storage-mac",
    "title": "Other storage on Mac: what it is and how to delete it",
    "description": "What happened to Other storage on Mac, what was in it, and how to clear it now that macOS calls it System Data, with safe steps for Monterey and later.",
    "eyebrow": "Guide",
    "h1": "Other storage on Mac <em>is now called System Data.</em>",
    "lede": "If you're looking for “Other” in your Mac's storage bar and can't find it, it was renamed. If you can still see it, your Mac runs macOS Big Sur or earlier. Either way, here's what's in it and how to reclaim it safely.",
    "tldr": "macOS Monterey renamed <strong>Other</strong> to <strong>System Data</strong> in 2021, and renamed <strong>System</strong> to <strong>macOS</strong>. It's the same catch-all: caches, logs, local Time Machine snapshots, app support files, disk images, and anything macOS doesn't file under a named category. To reclaim it, empty the Trash, clear caches, remove old iPhone backups and disk images, and delete local snapshots with Apple's own <code>tmutil</code>. Don't delete folders in <code>/System</code> or <code>/Library</code> by hand.",
    "card_title": "Other storage",
    "card_blurb": "The old name for System Data, and how to clear it.",
    "footer": "Other storage",
    "related": ["/what-is-system-data-on-mac", "/system-data", "/how-to-check-storage-on-mac"],
    "faqs": [
        ("What is Other storage on a Mac?", "Older versions of macOS used Other for files that didn't fit a named category: caches, logs, app support files, disk images, archives, local Time Machine snapshots, and system files outside the macOS volume. Since macOS Monterey, the same category is called System Data."),
        ("Why can't I find Other storage on my Mac?", "Because macOS Monterey renamed it System Data in 2021. Open System Settings › General › Storage and look for the System Data bar."),
        ("How do I delete Other storage on a Mac?", "There's no single button. Empty the Trash, clear app caches, remove old iPhone backups and disk images you don't need, and delete local Time Machine snapshots with tmutil. Leave the folders in /System and /Library alone."),
        ("Is it safe to delete Other storage?", "Parts of it. Caches, old installers, iPhone backups you no longer need, and local snapshots can go. System files, app support folders you don't recognize, and anything in /System can't, or shouldn't."),
        ("Why is Other storage so big?", "Usually local Time Machine snapshots, caches, simulator runtimes for Xcode, or a Docker disk image. The same things make System Data big today."),
    ],
    "html": """
        <h2>What happened to Other storage on Mac?</h2>
        <p>Until macOS Big Sur, the storage bar in <strong>About This Mac › Storage</strong> had a gray category called <strong>Other</strong>. With macOS Monterey in 2021, Apple renamed it <strong>System Data</strong>, and renamed the old <strong>System</strong> category to <strong>macOS</strong>. Nothing about how it's counted changed with the name.</p>
        {{TABLE:names}}
        <p>So every guide that tells you to clear Other storage is describing System Data. On macOS Ventura and later, the storage bar lives in <strong>System Settings › General › Storage</strong>.</p>

        <h2 style="margin-top:56px">What was in Other storage</h2>
        <p>Other was everything macOS didn't put in a named category:</p>
        <ul>
          <li><strong>Caches</strong> from apps and browsers, in <code>~/Library/Caches</code>.</li>
          <li><strong>Logs</strong> and crash reports.</li>
          <li><strong>App support files</strong> in <code>~/Library/Application Support</code>, like chat histories, game saves, and app databases.</li>
          <li><strong>Disk images and archives</strong>: <code>.dmg</code>, <code>.zip</code>, and installers in Downloads.</li>
          <li><strong>Local Time Machine snapshots</strong>, if Time Machine was on.</li>
          <li><strong>Developer files</strong>, like Xcode's DerivedData and simulators.</li>
        </ul>
        <p>That's the same list System Data holds today. <a href="/what-is-system-data-on-mac">What is System Data on Mac</a> goes through each part, how big it usually is, and why it keeps growing.</p>

        <h2 style="margin-top:56px">How to delete Other storage, now System Data</h2>
        <ol class="steps">
          <li><b>Empty the Trash.</b> Deleted files still count until you do. <a href="/empty-trash-mac">How to empty the Trash</a>.</li>
          <li><b>Clear caches.</b> Apps rebuild what they need. <a href="/how-to-clear-cache-on-mac">How to clear cache on Mac</a> covers which caches are safe.</li>
          <li><b>Remove old iPhone backups.</b> In Finder, select your iPhone, click <strong>Manage Backups</strong>, and delete the ones you don't need. <a href="/taking-up-space/iphone-backups">Where iPhone backups are stored</a>.</li>
          <li><b>Delete installers and disk images.</b> Sort Downloads by size and move old <code>.dmg</code> and <code>.pkg</code> files to the Trash.</li>
          <li><b>Remove local Time Machine snapshots.</b> Run <code>tmutil listlocalsnapshots /</code> to see them. <a href="/time-machine-local-snapshots">How to delete local snapshots</a> covers the rest.</li>
        </ol>
        <p>The step-by-step version, with Apple's own commands for simulators, the Spotlight index, and more, is <a href="/system-data">how to clear System Data on Mac</a>.</p>

        <h2 style="margin-top:56px">What not to delete</h2>
        <p>Don't remove folders from <code>/System</code>, <code>/Library</code>, or <code>/private</code> by hand, and don't delete folders in <code>~/Library/Application Support</code> you don't recognize. That's where apps keep their data, not their caches. Clearing what rebuilds itself is safe. Clearing what an app needs isn't.</p>
    """,
    "tables": {"names": {"head": ["Big Sur and earlier", "Monterey and later"], "rows": [
        ("Other", "System Data"),
        ("System", "macOS"),
        ("About This Mac › Storage", "System Settings › General › Storage (Ventura and later)"),
    ]}},
    "shortcut": """
          <h2>Disk Forecast and System Data</h2>
          <p>Disk Forecast breaks System Data into the parts it can measure, explains each one, and runs Apple&#39;s own tool for each fix after you confirm. It needs macOS 14 Sonoma or later. It&#39;s free.</p>
    """,
    "mockup": "system-data",
    "cta": "Know before it's full.",
}

# ------------------------------------------------------------------ Memory vs storage
# Targets "memory vs storage on mac" (250/mo US, KD 0). Measured 2026-10-13 on a MacBook Pro with 48 GB of memory and a
# 1 TB disk, macOS 26.6: vm.swapusage total 22,528 MB, the VM volume 23.6 GB.
MEMORY_VS_STORAGE = {
    "path": "/memory-vs-storage-mac",
    "title": "Memory vs storage on Mac: what's the difference?",
    "description": "Memory vs storage on a Mac, in plain English: what each one does, how to check both, why a full disk can cause memory warnings, and which one to buy more of.",
    "eyebrow": "Guide",
    "h1": "Memory vs storage on Mac, <em>in plain English.</em>",
    "lede": "Both are measured in gigabytes, and macOS warns you about both, so they're easy to mix up. Memory is the desk you work on. Storage is the filing cabinet. Here's how they differ, and how one can run out because of the other.",
    "tldr": "<strong>Memory</strong> (RAM, which Apple calls unified memory) holds the apps and files you have open right now, and empties when you restart. <strong>Storage</strong> (the SSD) keeps everything you've saved, even when the Mac is off. Check memory in <strong>Activity Monitor › Memory</strong>, and storage in <strong>System Settings › General › Storage</strong>. When memory runs short, macOS borrows storage as swap, so a nearly full disk can cause memory warnings too.",
    "card_title": "Memory vs storage",
    "card_blurb": "What each one does, and how a full disk causes memory warnings.",
    "footer": "Memory vs storage",
    "related": ["/is-256gb-enough-for-mac", "/how-to-check-storage-on-mac", "/free-up-space-on-mac"],
    "faqs": [
        ("What's the difference between memory and storage on a Mac?", "Memory, or RAM, holds what's open right now and empties when the Mac restarts. Storage, the SSD, keeps your files, apps, and macOS itself, even when the Mac is off. Memory is usually 8 GB or more, and storage 256 GB or more, so storage is the much bigger number."),
        ("How do I check memory and storage on my Mac?", "Choose Apple menu › About This Mac to see how much memory the Mac has. Open Activity Monitor and click Memory to see how much is in use. For storage, open System Settings › General › Storage."),
        ("Why does my Mac say it has run out of application memory?", "Usually because apps need more memory than the Mac has, and macOS can't write enough of it to swap on the disk. A nearly full disk makes that more likely. Quit apps you aren't using, and free up disk space."),
        ("Does deleting files free up memory?", "Not directly. Deleting files frees storage. But if your disk was nearly full, the extra room lets macOS use swap again, which can stop memory warnings."),
        ("Should I buy more memory or more storage?", "More memory if you keep many apps, browser tabs, or big projects open at once. More storage if you keep large files, like video, photo libraries, or developer tools, on the Mac. On Apple silicon Macs, you can't add either later."),
    ],
    "html": """
        <h2>Memory vs storage, side by side</h2>
        {{TABLE:compare}}
        <p>Memory is fast and temporary: it's where the apps you have open, and the files they're working on, live while you use them. Storage is slower and permanent: it's where everything waits until you open it again. A Mac with 16 GB of memory and 512 GB of storage can have 16 GB of things open at once, and keep 512 GB of things saved.</p>

        <h2 style="margin-top:56px">How to check each one</h2>
        <h3>Memory</h3>
        <ol class="steps">
          <li><b>See how much you have.</b> Choose <strong>Apple menu › About This Mac</strong>. It's listed as <strong>Memory</strong>.</li>
          <li><b>See how it's being used.</b> Open <strong>Activity Monitor</strong> from Applications › Utilities and click <strong>Memory</strong>. The <strong>Memory Pressure</strong> graph at the bottom matters more than the numbers: green is fine, yellow is busy, red means the Mac needs more than it has.</li>
        </ol>
        <h3>Storage</h3>
        <p>Open <strong>System Settings › General › Storage</strong>. The bar shows how much is used and by what. <a href="/how-to-check-storage-on-mac">How to check Mac storage</a> covers four more ways, including Terminal.</p>

        <h2 style="margin-top:56px">Where they meet: swap</h2>
        <p>When open apps need more memory than the Mac has, macOS moves some of it out to the disk, into swap files, and brings it back when it's needed. That's normal, and it's why a Mac doesn't crash when memory fills up. But it means memory can take storage.</p>
        <p>On the MacBook Pro this guide was written on, with 48 GB of memory, macOS had 22.5 GB of swap files on the disk after a long day of work. On a Mac with less memory, or more apps open, it can be more. Swap goes away when you restart.</p>
        <p>This is why the two warnings are connected. If the disk is nearly full, macOS has nowhere to put swap, and you can see “Your system has run out of application memory” even though the real problem is storage. Free up disk space and the warning usually stops. <a href="/free-up-space-on-mac">How to free up space on Mac</a> is the checklist.</p>

        <h2 style="margin-top:56px">Which one should you buy more of?</h2>
        <ul>
          <li><strong>More memory</strong> if you keep many apps and browser tabs open, edit large photos or video, run virtual machines, or use <a href="/ai-models">local AI models</a>. Memory pressure that's often yellow or red is the sign.</li>
          <li><strong>More storage</strong> if you keep a Photos library, video projects, music libraries, games, or developer tools on the Mac. A disk that keeps filling is the sign. <a href="/is-256gb-enough-for-mac">Is 256 GB enough?</a> goes through who needs what.</li>
        </ul>
        <p>On Macs with Apple silicon, memory and storage are both part of the chip or logic board. Neither can be upgraded after you buy the Mac, so choose with a few years in mind.</p>
    """,
    "tables": {"compare": {"head": ["", "Memory (RAM)", "Storage (SSD)"], "rows": [
        ("What it holds", "What's open right now", "Everything you've saved, plus apps and macOS"),
        ("When you restart", "Empties", "Keeps everything"),
        ("Typical size on a Mac", "8 GB and up; 16 GB on new Macs since 2024", "256 GB and up"),
        ("Where to check it", "Activity Monitor › Memory", "System Settings › General › Storage"),
        ("When it runs out", "Apps slow down; macOS uses swap", "“Your disk is almost full”; updates fail"),
    ]}},
    "shortcut": """
          <h2>Keep storage from running out</h2>
          <p>Disk Forecast shows your free storage in the menu bar and, after 3 days, when the disk will be full, so swap always has room. When it&#39;s time, it shows what&#39;s safe to clear and moves it to the Trash. It&#39;s free.</p>
    """,
    "mockup": "menu",
    "cta": "Know before it's full.",
}

# ------------------------------------------------------------------ Command line
# No measurable search volume ("check disk space mac terminal", "du command mac", "claude code disk space" are all 0 in
# Ahrefs US, 2026-10-13). It's the page AI answers, agents, the homepage, and the README point to for the diskforecast
# command (shipped in 1.3.0). Commands and output match DiskForecastCLI/main.swift.
COMMAND_LINE = {
    "path": "/command-line",
    "title": "Disk Forecast command line: disk space for AI agents",
    "description": "The diskforecast command: see when your Mac's disk will be full, which folders grew, and what to reclaim, from Terminal or through Claude Code or Codex.",
    "eyebrow": "For AI agents",
    "h1": "Check and reclaim disk space <em>from Terminal, or from your agent.</em>",
    "lede": "Disk Forecast comes with a <code>diskforecast</code> command. You, a script, or an AI agent like Claude Code or Codex can get the forecast, see what grew, and move what's safe to clear to the Trash, using the same data as the menu bar.",
    "tldr": "Install Disk Forecast with Homebrew and the <code>diskforecast</code> command is on your PATH. <code>diskforecast status</code> shows free space and the forecast, <code>diskforecast changes --days 30</code> shows which folders grew, and <code>diskforecast cleanup</code> lists what can be reclaimed. <code>diskforecast trash &lt;id&gt;</code> shows what it would move, and <code>--yes</code> moves it to the Trash. Add <code>--json</code> to any command.",
    "card_title": "Command line",
    "card_blurb": "The diskforecast command, for you, scripts, and AI agents.",
    "footer": "Command line",
    "related": ["/how-to-check-storage-on-mac", "/free-up-space-on-mac", "/how-to-clear-cache-on-mac"],
    "faqs": [
        ("How do I install the diskforecast command?", "Install Disk Forecast with Homebrew: brew install --cask coreyhaines31/tap/diskforecast. Homebrew links the command onto your PATH. If you installed from the DMG, open Settings › General in Disk Forecast and click Install, or link it once with sudo ln -sf \"/Applications/Disk Forecast.app/Contents/MacOS/diskforecast\" /usr/local/bin/diskforecast."),
        ("Can Claude Code or Codex use Disk Forecast?", "Yes. Any agent that runs shell commands can. Ask it why your disk is filling up, or add a line to your CLAUDE.md or AGENTS.md telling it to use diskforecast when space is low."),
        ("Can an agent delete my files with it?", "No. diskforecast trash only moves items that are on Disk Forecast's cleanup list, only to the Trash, and only shows what it would move until it's given --yes. Nothing is deleted until you empty the Trash yourself, and diskforecast undo puts back the last run."),
        ("Does the command need the app running?", "It talks to the Disk Forecast app, and opens it in the background if it isn't running. The app keeps the history the forecast is built from."),
        ("How do I check disk space on a Mac from Terminal without an app?", "df -h / shows free space on the startup disk, and du -sh ~/* | sort -h lists the folders in your home folder by size. They show the current state, not how fast it's changing."),
    ],
    "html": """
        <h2>The commands</h2>
        {{TABLE:commands}}
        <p>Add <code>--json</code> to any command for output a script or agent can parse. If Disk Forecast isn't running, the command opens it in the background first.</p>
        <p><code>--need</code> takes a size like <code>5GB</code>, <code>500MB</code>, or <code>1.5TB</code>. The command exits 0 when it worked, 1 for an error, and 3 when <code>status --need</code> finds there isn't room, so an agent can check before a large download, install, or build.</p>
<pre><code>$ diskforecast status
142 GB free of 494 GB (29% free)
Full in ~30 days · using 4.7 GB a day
Safe to clear: 36 GB. See it with: diskforecast cleanup</code></pre>

        <h2 style="margin-top:56px">Install it</h2>
        <p>Homebrew installs the app and links the command for you:</p>
<pre><code>brew install --cask coreyhaines31/tap/diskforecast</code></pre>
        <p>If you installed Disk Forecast from the DMG, open <strong>Settings… › General</strong> and click <strong>Install…</strong> next to <strong>diskforecast command</strong>. macOS asks for your password. Or link it yourself in Terminal:</p>
<pre><code>sudo mkdir -p /usr/local/bin
sudo ln -sf "/Applications/Disk Forecast.app/Contents/MacOS/diskforecast" /usr/local/bin/diskforecast</code></pre>
        <p>The command needs Disk Forecast 1.3 or later, and the Install button 1.4 or later, on macOS 14 Sonoma or later. Settings also has a <strong>Copy</strong> button for the agent prompt below.</p>

        <h2 style="margin-top:56px">Let your agent use it</h2>
        <p>Paste this into Claude Code or Codex, or add it to your <code>CLAUDE.md</code> or <code>AGENTS.md</code> so it applies every time:</p>
<pre class="wrap"><code>When my Mac is low on disk space, use the `diskforecast` command (run `diskforecast --help`). Start with `diskforecast status` and `diskforecast changes --days 30` to explain what's filling the disk, then `diskforecast cleanup` to see what can be reclaimed. Show me what you'd move and ask before running `diskforecast trash &lt;id&gt; --yes`. Never delete files directly.</code></pre>
        <p>Then ask in plain words: “why is my disk almost full?”, “what grew this month?”, or “clear what's safe, but show me first.”</p>

        <h2 style="margin-top:56px">Use it in Claude Desktop</h2>
        <p>Not using Claude Code? Download <a href="https://github.com/coreyhaines31/diskforecast/releases/latest/download/diskforecast.mcpb">diskforecast.mcpb</a> and double-click it, or drag it onto Claude Desktop, and choose Install. Claude can then read your forecast, what grew, and the cleanup list. The extension only reads: moving anything to the Trash stays in the app. <a href="/#claude">More about the extension</a>.</p>

        <h2 style="margin-top:56px">Why it's safe to hand to an agent</h2>
        <ul>
          <li><strong>Only what's on the list.</strong> <code>trash</code> takes item IDs and paths from the cleanup list, and refuses everything else, including your Documents, Desktop, and anything outside your home folder.</li>
          <li><strong>Preview first.</strong> Without <code>--yes</code>, it only shows what it would move and how much space that is.</li>
          <li><strong>Trash, never gone.</strong> Everything goes to the Trash. You decide when to empty it.</li>
          <li><strong>Private.</strong> The command talks to the app over a socket only your user account can open, and nothing leaves your Mac.</li>
        </ul>

        <h2 style="margin-top:56px">Without the app: built-in Terminal commands</h2>
        <p>macOS has its own tools for a quick look. They show the disk right now, not where it's heading:</p>
<pre><code>df -h /                          # free space on the startup disk
du -sh ~/* 2&gt;/dev/null | sort -h   # folders in your home folder, biggest last
tmutil listlocalsnapshots /       # local Time Machine snapshots</code></pre>
        <p><a href="/how-to-check-storage-on-mac">How to check Mac storage</a> explains each one, and why <code>df</code> and Finder can disagree.</p>
    """,
    "tables": {"commands": {"head": ["Command", "What it does"], "min_width": 640, "rows": [
        ("<code>diskforecast status</code>", "Free space, the forecast, a low-space warning, and how much is safe to clear"),
        ("<code>diskforecast status --need 5GB</code>", "Whether 5 GB fits and still leaves 20 GB free, and how much to clear if it doesn't"),
        ("<code>diskforecast changes --days 30</code>", "Which folders grew or shrank, down to the subfolder, and how much changed outside your home folder"),
        ("<code>diskforecast cleanup</code>", "What you can reclaim, grouped into Safe to clear and Worth a look, with an ID and explanation for each"),
        ("<code>diskforecast trash &lt;id or path&gt;</code>", "Shows what would move to the Trash; add <code>--yes</code> to move it"),
        ("<code>diskforecast undo</code>", "Puts back everything the last trash run moved, from Terminal or the app"),
        ("<code>diskforecast scan --wait</code>", "Measures your home folder again and waits until it's done"),
        ("<code>diskforecast open forecast</code>", "Opens a window: forecast, cleanup, system-data, or settings"),
    ]}},
    "shortcut": """
          <h2>What it looks like with an agent</h2>
          <p>Ask Claude Code why your disk is full. It reads the forecast and what changed, and tells you what&#39;s safe to clear before it moves anything.</p>
    """,
    "mockup": "cli",
    "cta": "Know before it's full.",
}

GUIDES = [CHECK, FREE_UP, CACHE, WHAT_IS, SYSTEM_DATA, PURGEABLE, SNAPSHOTS, OTHER_USERS, TRASH, STORAGE_SIZE, OTHER_STORAGE, MEMORY_VS_STORAGE, COMMAND_LINE]

GUIDES_HUB = {
    "path": "/guides",
    "title": "Mac storage guides: check, clear, and reclaim disk space",
    "description": "Plain-English guides to Mac storage: how to check it, free up disk space, clear cache, and understand and clear System Data with macOS's own tools.",
    "h1": "Mac storage guides, <em>in plain English.</em>",
    "lede": "How to see what's filling your Mac, what's safe to clear, and how to reclaim it with the tools built into macOS. Every step is something you can do yourself, for free.",
    "cta": "Know before it's full.",
}

# ---------------------------------------------------------------------- Privacy
PRIVACY = {
    "path": "/privacy",
    "title": "Disk Forecast privacy policy: nothing leaves your Mac",
    "description": "The Disk Forecast app collects nothing; unless you turn on an optional setting, its only network request is checking GitHub for updates. The website uses Headstream for visit analytics and UserProof to see how visitors use it.",
    "h1": "Privacy policy",
    "html": """
        <p><strong>Last updated November 7, 2026.</strong></p>
        <h2>The Disk Forecast app</h2>
        <p>The app collects nothing about you. There's no account, no analytics, and no telemetry.</p>
        <p>To do its job it reads file and folder names and sizes on your Mac, and keeps a small daily history of free space for the forecast. It doesn't read what's inside your files, and it never scans cloud drives like Google Drive, Dropbox, or OneDrive. All of that stays on your Mac. Nothing about your files, folders, or disk is ever sent anywhere.</p>
        <p>Unless you turn on the setting below, the app's only network request is Sparkle's check for updates, which fetches a small update feed from the latest GitHub release. GitHub sees that request like any other web request, including your IP address. You can turn automatic checks off in Settings › General.</p>
        <p>If you turn on <strong>Show worktrees' pull requests</strong> in Settings › Scanning (it's off by default), Disk Forecast asks GitHub for the pull requests of repositories that have git worktrees, through the <code>gh</code> command you installed and signed in to. That sends those repositories' names to GitHub. Branch names and files are not sent.</p>
        <h2>diskforecast.com</h2>
        <p>This website uses the TracerKit tag manager and Headstream for visit analytics, and UserProof to see how visitors use the site (clicks, scrolling and page interactions, not anything you type). TracerKit and Headstream set first-party cookies and browser storage with random visitor and session ids so they can tell new visits from returning ones; UserProof sets no cookies and keeps random ids in your browser's storage. No ad tracking, no personal data sold or shared. The site is static pages hosted on Vercel, which keeps standard server logs. The homepage asks GitHub's public API for the repository's star count from your browser, which sees that request like any other web request. The site's fonts are served from this site, not from Google Fonts.</p>
        <h2>Downloads</h2>
        <p>The app is downloaded from GitHub Releases, or through Homebrew, which downloads it from GitHub. Their privacy policies cover those downloads.</p>
        <h2>Questions</h2>
        <p>Open an issue on <a href="https://github.com/coreyhaines31/diskforecast/issues">GitHub</a>. The source is public, so you can check every claim on this page yourself.</p>
    """,
}

ABOUT = {
    "path": "/about",
    "title": "About Disk Forecast and Corey Haines",
    "description": "Why Corey Haines built Disk Forecast, the free Mac app that warns you before your disk fills, and the other free Mac apps he makes.",
    "h1": "About Disk Forecast",
    "html": """
        <h2>Who makes it</h2>
        <p>I'm Corey Haines. I run Conversion Factory, a marketing agency for B2B SaaS companies, and I write Swipe Files, a newsletter where I break down real-world marketing strategies. I also make small Mac apps for problems I keep running into myself, and Disk Forecast is one of them. You can read more about me at <a href="https://corey.co/">corey.co</a>, along with <a href="https://corey.co/projects">everything I've built</a>.</p>
        <p>I care a lot about productivity and efficiency, and about making the most of my time. Small apps like this one are how I win a little of it back.</p>
        <h2>Why I built Disk Forecast</h2>
        <p>I build a lot of side projects, and my Mac kept filling up without warning. Storage settings lumped most of it into System Data and stopped there, and the tools that explain it cost $10 to $49. When I finally looked, 99 GB of my disk was build folders from projects I hadn't touched in a month. So I built the app I wanted: it warns me weeks ahead, explains where the space went, and asks before anything is deleted. And it's free, with the <a href="https://github.com/coreyhaines31/diskforecast">source on GitHub</a>.</p>
        <h2>The name</h2>
        <p>Disk Forecast does what it says: it forecasts when your Mac's disk will be full, from how your free space has changed day to day.</p>
        <h2>More free Mac apps</h2>
        <p>Disk Forecast is one of a few small, free Mac apps I make. These go well with it:</p>
        <ul>
          <li><a href="https://spareformac.com/">Spare</a>: see what's using your Mac.</li>
          <li><a href="https://midnightoil.app/">Midnight Oil</a>: keep your Mac awake.</li>
          <li><a href="https://coatcheckformac.com/">Coat Check</a>: reach the menu bar icons the notch hides.</li>
        </ul>
    """,
}

# ---------------------------------------------------------------------- Roundups
# Comparison and category pages that cover several apps at once. Each renders with the guide template;
# its html can hold {{TABLE:name}} placeholders for the tables in its "tables". "in_guides" also lists it on /guides.
# Competitor facts were checked against each vendor's site, store listing, GitHub, or the app itself in October 2026.
# Targets "free mac cleaner" (500/mo US, KD 0), "best mac cleaner" (350), and "best free mac cleaner" (200).
# "Speed up" and "junk" appear only as quoted category claims, to debunk them. Facts, checked 2026-10-06:
# grandperspectiv.sourceforge.net (3.8.1, macOS 14+), omnigroup.com/more, github.com/tw93/Mole, freemacsoft.net/appcleaner (3.7, macOS 15+).
BEST_FREE = {
    "path": "/best-free-mac-cleaner",
    "title": "Best free Mac cleaner: 6 honest picks for 2026",
    "description": "The best free Mac cleaner apps for 2026, compared honestly: Disk Forecast, GrandPerspective, OmniDiskSweeper, Mole, AppCleaner, and macOS Storage settings.",
    "eyebrow": "Roundup",
    "h1": "The best free Mac cleaner <em>tells you what it deletes.</em>",
    "lede": "Most Mac cleaner apps sell a feeling. Here's what a cleaner should actually do on a modern Mac, what it can't do, and six free options, each with what it's good at.",
    "tldr": "On a Mac with an SSD, a cleaner is for one thing: reclaiming disk space when you need it. Pick one that explains every item, moves files to the Trash, and uses Apple's own tools for system files. Disk Forecast does all three and warns you before you run out. GrandPerspective and OmniDiskSweeper find big files, Mole cleans from Terminal, AppCleaner uninstalls apps, and Storage settings is already on your Mac.",
    "card_title": "Best free Mac cleaner",
    "card_blurb": "Six honest picks, and what a cleaner should and shouldn't do.",
    "footer": "Best free Mac cleaner",
    "in_guides": True,
    "related": ["/is-cleanmymac-safe", "/disk-space-analyzer-mac", "/free-up-space-on-mac"],
    "faqs": [
        ("What is the best free Mac cleaner?", "It depends on the job. To reclaim space with an explanation of every item, and a warning before your disk fills, Disk Forecast. For a picture of a whole drive, GrandPerspective. For Terminal users, Mole. To uninstall apps, AppCleaner. All four are free."),
        ("Do Mac cleaners actually work?", "They reclaim disk space, and that's real when you need room for an update, a project, or a backup. Claims that they make a Mac faster mostly don't hold up on an SSD: macOS manages its own memory and caches, and free space only matters when the disk is nearly full."),
        ("Is it safe to use a free Mac cleaner?", "It is when the app explains what it deletes, moves files to the Trash, and uses Apple's tools for system files. Be wary of anything that deletes permanently without a preview, or asks for your password without saying why."),
        ("Does macOS have a built-in cleaner?", "Sort of. System Settings › General › Storage shows what's using space and offers recommendations like Store in iCloud and Empty Trash Automatically. It doesn't explain System Data or developer files."),
        ("Do I need CleanMyMac?", "Not for disk space. The free tools on this page cover reclaiming space. CleanMyMac bundles more, like malware scans and an app updater, from $39.99 a year."),
    ],
    "html": """
        <h2>What a Mac cleaner should do</h2>
        <p>Modern Macs use APFS on an SSD. There's nothing to defragment, macOS manages its own memory and caches, and a Mac with 100 GB free runs the same as one with 300 GB free. Free space only matters when it's nearly gone.</p>
        <p>So a good cleaner does three things:</p>
        <ul>
          <li><strong>Explains every item.</strong> “2.1 GB of caches” isn't enough. You should know which app made them and whether they rebuild.</li>
          <li><strong>Lets you undo.</strong> Files go to the Trash, not straight to oblivion.</li>
          <li><strong>Uses Apple's tools for system files.</strong> Local snapshots, simulators, and the Spotlight index each have their own command. A cleaner should run those, not delete folders under <code>/private/var</code>.</li>
        </ul>

        <h2 style="margin-top:56px">What it can't promise</h2>
        <p>The category loves two phrases: “speed up your Mac” and “remove junk.” On an SSD, clearing caches doesn't make a Mac faster; the next launch of each app is usually a little slower while its cache rebuilds. And much of what gets cleared is your apps' working files. Clear space because you need the room, not for a promised performance gain.</p>

        <h2 style="margin-top:56px">The 6 best free Mac cleaners</h2>
        {{TABLE:picks}}

        <h3 style="margin-top:40px">1. Disk Forecast</h3>
        <p>Free, source available, for macOS 14 or later. It shows free space in the menu bar and, after 3 days of history, when your disk will be full. Its cleanup list sorts what it finds into “Safe to clear,” like caches, logs, and old build folders, and “Worth a look,” like big downloads, AI models, and virtual machines. Every item has a one-line explanation, and everything goes to the Trash unless you choose to delete it. It saves folder sizes after each scan, so it can show which folders grew since any day, and its <code>diskforecast</code> command gives the same answers to scripts and AI agents like Claude Code. Its System Data window explains snapshots, simulators, and the rest, and runs Apple's own tool for each fix after showing you the command. It doesn't draw a treemap, uninstall apps, or find duplicates.</p>

        <h3>2. GrandPerspective</h3>
        <p>A free treemap of any folder or drive: every file a rectangle, sized by its space. It's open source under the GPL, updated in September 2026 for macOS 14 and later, and native on Apple silicon. It's free from its website, or $2.99 on the Mac App Store. It shows sizes, not meanings. <a href="/alternatives/grandperspective">GrandPerspective compared</a>.</p>

        <h3>3. OmniDiskSweeper</h3>
        <p>The Omni Group's free column view of folder sizes, largest first, with a button to send what you pick to the Trash. It's quick to learn. Version 1.16, from September 2025, runs natively on Apple silicon and Intel. <a href="/alternatives/omnidisksweeper">OmniDiskSweeper compared</a>.</p>

        <h3>4. Mole</h3>
        <p>A free, open-source command-line cleaner by tw93, licensed under GPL-3.0. One command, <code>mo</code>, cleans caches, uninstalls apps, explores disk usage, and shows live system stats, with a <code>--dry-run</code> preview for anything that deletes. Note that <code>mo purge</code> deletes permanently. A separate Mac app costs $19. <a href="/alternatives/mole">Mole compared</a>.</p>

        <h3>5. AppCleaner</h3>
        <p>From FreeMacSoft, free with a donation option. Drop an app on its window, and it finds the files that app left around your Mac so you can remove them together. It's an uninstaller, and a good one. Version 3.7 needs macOS 15 or later.</p>

        <h3>6. Storage settings in macOS</h3>
        <p>Already on your Mac: <strong>System Settings › General › Storage</strong>. It sorts your disk by category, lets you delete large files and old iPhone backups, and offers a few recommendations. It can't tell you what's inside System Data; <a href="/system-data">the System Data guide</a> covers that.</p>

        <h2 style="margin-top:56px">Paid cleaners, briefly</h2>
        <p><strong>CleanMyMac</strong> is MacPaw's suite of cleanup, malware scanning, and app tools, from $39.99 a year or $89.99 once. <a href="/is-cleanmymac-safe">Is CleanMyMac safe?</a> covers what it deletes and what it costs. <strong>DaisyDisk</strong> is a $9.99 analyzer that draws your disk as rings.</p>

        <h2 style="margin-top:56px">How to choose</h2>
        <ul>
          <li><strong>You want a warning before the disk fills:</strong> Disk Forecast.</li>
          <li><strong>You want to see a whole drive at once:</strong> GrandPerspective.</li>
          <li><strong>You live in Terminal:</strong> Mole.</li>
          <li><strong>You're removing an app:</strong> AppCleaner.</li>
        </ul>
    """,
    "tables": {"picks": {"head": ["App", "Good at", "Price", "Apple silicon"], "min_width": 600, "rows": [
        ("Disk Forecast", "Knowing when you'll run out, then reclaiming space safely", "Free", "Native"),
        ("GrandPerspective", "A treemap of a whole drive", "Free, or $2.99 on the App Store", "Native"),
        ("OmniDiskSweeper", "A plain list of folder sizes", "Free", "Native"),
        ("Mole", "Cleaning, uninstalling, and stats from Terminal", "Free; $19 for the Mac app", "Native"),
        ("AppCleaner", "Removing an app and its leftover files", "Free", "—"),
        ("Storage settings", "A first look, built into macOS", "Built in", "Native"),
    ]}},
    "shortcut": """
          <h2>A cleaner that explains itself.</h2>
          <p>Disk Forecast lists what&#39;s safe to clear, says what each item is, and moves it to the Trash after one confirm. Then it tells you when you&#39;ll need to do it again. It&#39;s free.</p>
    """,
    "mockup": "cleanup",
    "cta": "Know before it's full.",
}

# Targets "disk space analyzer" (700/mo US, KD 2, TP 25k), "mac disk space analyzer" (300), and "disk space analyzer mac" (150).
# Facts, checked 2026-10-06: each app's site, store listing, or GitHub, as cited on its own page. DaisyDisk: daisydiskapp.com
# (4.34.2, July 10, 2026). Clone and hard-link counting: Packages/DiskForecastCore/.../DiskScanner.swift.
ANALYZER = {
    "path": "/disk-space-analyzer-mac",
    "title": "Disk space analyzer for Mac: free and paid, compared",
    "description": "What a disk space analyzer for Mac does, how treemaps, rings, and lists differ from a forecast, the APFS gotchas, and the free and paid apps worth using.",
    "eyebrow": "Guide",
    "h1": "Disk space analyzer for Mac: <em>maps, lists, and forecasts.</em>",
    "lede": "A disk space analyzer answers “what's using my space?” Here are the three ways analyzers show it, what they get wrong on APFS, and the Mac apps worth using, free and paid.",
    "tldr": "An analyzer scans your disk and shows where the space went: as a treemap (GrandPerspective, WizTreeMac), as rings (DaisyDisk), or as a sorted list (OmniDiskSweeper, Finder, Disk Forecast). A monitor watches free space over time, and a forecast says when it runs out. On APFS, clones, hard links, purgeable space, and local snapshots make different apps disagree. Disk Forecast counts clones and hard links once.",
    "card_title": "Disk space analyzers for Mac",
    "card_blurb": "Treemaps, rings, and lists, the APFS gotchas, and which app to use.",
    "footer": "Disk space analyzers",
    "in_guides": True,
    "related": ["/how-to-check-storage-on-mac", "/best-free-mac-cleaner", "/alternatives/compare"],
    "faqs": [
        ("What is the best disk space analyzer for Mac?", "For a picture of the disk, DaisyDisk is the most polished at $9.99, and GrandPerspective is the best free one. For a list with every item explained, plus a warning before the disk fills, Disk Forecast, which is free."),
        ("Is there a free disk space analyzer for Mac?", "Yes, several. GrandPerspective, WizTreeMac for personal use, OmniDiskSweeper, Mole, and Disk Forecast are free, and Finder's Calculate all sizes is built in."),
        ("Why do disk analyzers show different sizes than Finder?", "Because of APFS. Clones share space, hard links put one file at several paths, purgeable space counts as free in Finder but used in Terminal, and local snapshots hold space no folder shows. Each app handles those differently."),
        ("Does macOS have a built-in disk space analyzer?", "Storage settings, in System Settings › General › Storage, breaks your disk into categories, and Finder shows folder sizes in list view once you turn on Calculate all sizes. Neither draws a map or explains System Data."),
        ("Can a disk analyzer see System Data?", "Only partly. Local Time Machine snapshots and purgeable space aren't ordinary files, so a folder scan can't show them. Disk Forecast's System Data window lists them separately, with Apple's own tools to reclaim them."),
    ],
    "html": """
        <h2>What a disk space analyzer does</h2>
        <p>An analyzer walks every folder on a disk, adds up the sizes, and draws the result so the biggest things stand out. There are three common pictures:</p>
        <ul>
          <li><strong>Treemap.</strong> Every file is a rectangle sized by its space, nested inside its folder's rectangle. It's great for spotting one huge file. GrandPerspective and WizTreeMac draw treemaps, as WinDirStat does on Windows.</li>
          <li><strong>Sunburst.</strong> Folders become rings around a center, each slice sized by its space, and you click inward to drill down. DaisyDisk is the best-known one.</li>
          <li><strong>List.</strong> Folders sorted largest first. Less striking, but easier to read exact numbers from. OmniDiskSweeper, Finder's Calculate all sizes, and <code>du</code> in Terminal all work this way.</li>
        </ul>

        <h2 style="margin-top:56px">Analyzer, monitor, or forecast?</h2>
        <p>An analyzer is a snapshot of what's on the disk right now. Most people open one after macOS has already said the disk is almost full.</p>
        <p>A <strong>monitor</strong> watches free space over time, so you see the trend, not just the total. A <strong>forecast</strong> takes that history and projects it forward: “Full in ~41 days.”</p>
        <p>Disk Forecast is a monitor and forecast first. It checks free space every hour and, after 3 days of history, shows a countdown in the menu bar. When you need room, it lists the folders taking the most space, which folders grew since last week or last month, and a cleanup list with each item explained. It doesn't draw a treemap or a sunburst. If you want one, use it alongside GrandPerspective or DaisyDisk.</p>

        <h2 style="margin-top:56px">APFS gotchas: why analyzers disagree</h2>
        <p>Run three analyzers on the same Mac and you can get three totals. APFS, the file system on every modern Mac, is why.</p>
        <ul>
          <li><strong>Clones.</strong> When you duplicate a file in Finder, the copy shares the original's blocks until one of them changes. Two 10 GB files can use 10 GB. An analyzer that adds up file sizes counts 20.</li>
          <li><strong>Hard links.</strong> One file can live at several paths. pnpm, for one, links packages from its store into each project. Count every path and the file counts several times.</li>
          <li><strong>Purgeable space.</strong> Space macOS has marked as reclaimable, like iCloud files it can download again. Finder counts it as available, and <code>df</code> counts it as used.</li>
          <li><strong>Local snapshots.</strong> Time Machine's local snapshots keep the blocks of files you've since deleted. They aren't files in any folder, so an analyzer can't show them, but they still take space. <code>tmutil listlocalsnapshots /</code> lists them.</li>
        </ul>
        <p>Disk Forecast counts allocated space, what the disk actually spends, and counts shared space once. A hard-linked file counts at its first link. An APFS clone counts in full the first time its clone family appears, and after that only for the bytes it doesn't share. Purgeable space and local snapshots appear in its System Data window, where it runs Apple's <code>tmutil</code> to remove snapshots after you confirm.</p>

        <h2 style="margin-top:56px">Disk space analyzers for Mac, free and paid</h2>
        {{TABLE:apps}}
        <p>Each app has a full comparison: <a href="/alternatives/daisydisk">DaisyDisk</a>, <a href="/alternatives/grandperspective">GrandPerspective</a>, <a href="/alternatives/windirstat-mac">WizTreeMac and the Windows tools</a>, <a href="/alternatives/omnidisksweeper">OmniDiskSweeper</a>, <a href="/alternatives/disk-inventory-x">Disk Inventory X</a>, <a href="/alternatives/diskbuddy">DiskBuddy</a>, and <a href="/alternatives/mole">Mole</a>. Or see them all at once in <a href="/alternatives/compare">every Mac disk app compared</a>.</p>

        <h2 style="margin-top:56px">Which one to use</h2>
        <ul>
          <li><strong>You want to see where the space went, once:</strong> GrandPerspective for free, or DaisyDisk for the nicest picture.</li>
          <li><strong>You want to know before it's full:</strong> Disk Forecast, in the menu bar all day.</li>
          <li><strong>You want nothing new on your Mac:</strong> Storage settings and Finder. <a href="/how-to-check-storage-on-mac">How to check Mac storage</a> shows five built-in ways.</li>
        </ul>
    """,
    "tables": {"apps": {"head": ["App", "Price", "How it shows your disk", "Apple silicon", "Latest version"], "min_width": 720, "rows": [
        ("Disk Forecast", "Free", "Sorted lists, each item explained, plus a forecast", "Native", "Actively developed"),
        ("DaisyDisk", "$9.99 one-time", "Interactive rings", "Native", "4.34.2, July 2026"),
        ("GrandPerspective", "Free, or $2.99 on the App Store", "Treemap", "Native", "3.8.1, September 2026"),
        ("WizTreeMac", "Free for personal use", "Treemap and file list", "Native", "1.00, September 2026"),
        ("DiskBuddy", "$9 for launch copies, then $49", "Space map and lists", "—", "3.0, October 2026"),
        ("Mole", "Free; $19 for the Mac app", "Disk explorer in Terminal", "Native", "1.58.0, October 2026"),
        ("OmniDiskSweeper", "Free", "Columns sorted by size", "Native", "1.16, September 2025"),
        ("Disk Inventory X", "Free", "Treemap", "Intel only", "1.3, December 2019"),
        ("Storage settings and Finder", "Built in", "Categories and folder sizes", "Native", "Part of macOS"),
    ]}},
    "shortcut": """
          <h2>The analyzer that watches the weather.</h2>
          <p>Disk Forecast shows your free space in the menu bar, tells you when you&#39;ll run out, and lists the five folders taking the most space. It counts shared APFS space once. It&#39;s free.</p>
    """,
    "mockup": "menu",
    "cta": "Know before it's full.",
}

# Targets "is cleanmymac safe" (150/mo US, KD 0), "cleanmymac review" (250), and "is cleanmymac worth it" (40).
# Facts, checked 2026-10-06: the CleanMyMac Mac App Store listing (id1339170533: version 5.7.1, in-app prices, features),
# macpaw.com/cleanmymac ("Notarized by Apple", "from $3.33/month"), macpaw.com/how-to/is-cleanmymac-safe, macworld.com/article/352922
# (the July 2025 price change), and the 5.7.1 DMG from download.macpaw.com (Gatekeeper: Notarized Developer ID, MacPaw Way Ltd; arm64 + x86_64).
# macpaw.com/store returns 403 to scripts, so the table uses App Store prices. Keep it fair: no claims beyond these sources.
CLEANMYMAC_SAFE = {
    "path": "/is-cleanmymac-safe",
    "title": "Is CleanMyMac safe? An honest review for 2026",
    "description": "Is CleanMyMac safe? It's notarized and made by MacPaw, so it isn't malware. Here's what it deletes, what it costs in 2026, and what you can do for free.",
    "eyebrow": "Review",
    "h1": "Is CleanMyMac safe? <em>Yes. Here's what it costs.</em>",
    "lede": "CleanMyMac comes up in every thread about a full Mac, usually next to someone asking whether it's safe. It is. Here's what it is, what it deletes, what it costs, and when a free tool does the same job.",
    "tldr": "CleanMyMac is safe to install. It's made by MacPaw, it's sold on the Mac App Store, and the app from MacPaw's site is signed and notarized by Apple. It removes caches, logs, app leftovers, and the files you pick, after you review them. On the Mac App Store it's $39.99 a year, $65.99 a year for Plus, or $89.99 once for CleanMyMac X. If you mostly want disk space back, free tools do that part.",
    "card_title": "Is CleanMyMac safe?",
    "card_blurb": "What it deletes, what it costs in 2026, and the free options.",
    "footer": "Is CleanMyMac safe?",
    "related": ["/alternatives/cleanmymac", "/best-free-mac-cleaner", "/free-up-space-on-mac"],
    "faqs": [
        ("Is CleanMyMac safe to use?", "Yes. It's made by MacPaw, sold on the Mac App Store, and the version on MacPaw's site is signed and notarized by Apple. As with any cleaner, review what it selects before you click, because some of it, like language files or mail attachments, you may want to keep."),
        ("Is CleanMyMac a virus or malware?", "No. Apple notarizes the app MacPaw distributes, which means Apple scanned it for known malware, and the Mac App Store version passes Apple's review. Fake cleaner pop-ups on websites are a different thing."),
        ("Is CleanMyMac worth it?", "If you use most of the suite, like the malware scans, the app updater, and the uninstaller, it can be. If you mainly open it because your disk is full, free tools reclaim the same space for nothing."),
        ("How much is CleanMyMac?", "On the Mac App Store as of October 2026: $9.99 a month or $39.99 a year, Plus at $15.99 a month or $65.99 a year, and a one-time CleanMyMac X purchase at $89.99. MacPaw's own site advertises plans from $3.33 a month. Prices vary by region and change over time."),
        ("Is there a free version of CleanMyMac?", "There's a free trial, and the App Store download itself is free, with plans sold as in-app purchases. The free options on this page cover disk space without a subscription."),
        ("Can I use CleanMyMac and Disk Forecast together?", "Yes. They don't conflict. Disk Forecast only moves or deletes files when you ask it to."),
    ],
    "html": """
        <h2>Is CleanMyMac malware?</h2>
        <p>No. CleanMyMac is made by MacPaw, a long-running Mac developer, and it's sold on the Mac App Store, where apps go through Apple's review. We also downloaded version 5.7.1 from MacPaw's site in October 2026: it's signed with MacPaw's Developer ID and notarized by Apple, which means Apple scanned it for known malware before it could run. It runs natively on Apple silicon and Intel, and needs macOS 11 or later.</p>
        <p>Most of the doubt comes from the category. Fake cleaner pop-ups and scary “your Mac is infected” warnings on websites have nothing to do with MacPaw, but they make every cleaner look suspect.</p>

        <h2 style="margin-top:56px">What CleanMyMac deletes</h2>
        <p>MacPaw says its cleanup targets “cache files, outdated logs, broken downloads, unused language files, application leftovers,” and stays away from “core macOS system files, user documents, and files needed for macOS operation.” A Safety Database of rules and exceptions decides what's eligible, and you review the results and can deselect anything before it's removed.</p>
        <p>The rest of the suite, per its App Store listing: malware scans powered by Moonlock, background process management, an uninstaller and app updater, cloud storage cleanup, and a finder for duplicates, similar photos, and large files.</p>
        <h3>What to watch for</h3>
        <ul>
          <li><strong>Review before you click.</strong> Caches rebuild on their own. Language files, mail attachments, and leftovers from an app you still use are worth a second look.</li>
          <li><strong>Know where files go.</strong> We couldn't confirm from MacPaw's materials whether cleanup moves files to the Trash or removes them outright, so treat it as permanent until you've checked.</li>
          <li><strong>Read the performance claims carefully.</strong> MacPaw's site says it can “make your slow Mac fast again.” On an SSD, clearing caches doesn't make a Mac faster, and free space only matters when the disk is nearly full. Managing background processes can help a Mac that's genuinely overloaded, but so can Activity Monitor, which is built in.</li>
        </ul>

        <h2 style="margin-top:56px">What CleanMyMac costs</h2>
        {{TABLE:prices}}
        <p>Prices are from the Mac App Store listing on October 6, 2026, in US dollars. MacPaw's own site advertises plans “from $3.33/month,” and Macworld reported direct prices of $47.50 a year for Basic and $71.40 for Plus after MacPaw's July 2025 price change. There's a free trial. Check MacPaw's store for the plans in your region.</p>

        <h2 style="margin-top:56px">Is CleanMyMac worth it?</h2>
        <p>It depends on how much of it you use. If you want malware scans, an app updater, an uninstaller, and cleanup in one polished app with a company and a support team behind it, the price buys that. If you opened it because the disk was full, you'd be paying for the one part free tools already cover.</p>

        <h2 style="margin-top:56px">What you can do for free</h2>
        <ul>
          <li><strong>Storage settings.</strong> <strong>System Settings › General › Storage</strong> shows what's using space and lets you delete large files and old backups. <a href="/free-up-space-on-mac">The free up space checklist</a> goes step by step.</li>
          <li><strong>Disk Forecast.</strong> A free menu bar app that tells you when your disk will be full, lists what's safe to clear with an explanation of each item, and moves it to the Trash. Its System Data window runs Apple's own tools after showing you the command. It doesn't scan for malware or uninstall apps.</li>
          <li><strong>AppCleaner.</strong> A free uninstaller from FreeMacSoft that removes an app along with its leftover files.</li>
        </ul>
        <p>More options, including GrandPerspective and Mole, are in <a href="/best-free-mac-cleaner">the best free Mac cleaner roundup</a>, and <a href="/alternatives/cleanmymac">CleanMyMac compared with Disk Forecast</a> goes feature by feature.</p>
    """,
    "tables": {"prices": {"head": ["Plan", "Price on the Mac App Store"], "rows": [
        ("CleanMyMac, monthly", "$9.99"),
        ("CleanMyMac, yearly", "$39.99"),
        ("CleanMyMac Plus, monthly", "$15.99"),
        ("CleanMyMac Plus, yearly", "$65.99"),
        ("CleanMyMac X, one-time purchase", "$89.99"),
    ]}},
    "shortcut": """
          <h2>Reclaim space without a subscription.</h2>
          <p>Disk Forecast lists what&#39;s safe to clear, explains every item, and moves it to the Trash after one confirm. It&#39;s free, and the source is on GitHub.</p>
    """,
    "mockup": "cleanup",
    "cta": "Reclaim space, free.",
}

# Targets the "X vs Y" searches: "daisydisk vs cleanmymac" (60/mo US), "cleanmymac vs daisydisk" (10),
# "daisydisk vs grandperspective" (20), "grandperspective vs daisydisk" (10), and "omnidisksweeper vs daisydisk" (10).
# Facts are the ones cited on each app's own page above, checked 2026-10-06.
COMPARE = {
    "path": "/alternatives/compare",
    "title": "DaisyDisk vs CleanMyMac, and every Mac disk app compared",
    "description": "DaisyDisk vs CleanMyMac, DaisyDisk vs GrandPerspective, OmniDiskSweeper vs DaisyDisk, and nine Mac disk apps in one table, with what each one is best at.",
    "eyebrow": "Comparison",
    "h1": "DaisyDisk vs CleanMyMac, <em>and every other Mac disk app.</em>",
    "lede": "One table for every Mac storage app we've compared, then a short, fair answer for the matchups people search for most.",
    "tldr": "DaisyDisk is the best picture of your disk, for $9.99 once. CleanMyMac is a paid suite, from $39.99 a year or $89.99 once, where disk cleanup is one part of many. GrandPerspective is the free treemap. OmniDiskSweeper is the free size list, native on Apple silicon since 1.16. Disk Forecast is free, and it's built around the question the others don't lead with: when will your disk be full?",
    "card_title": "Every app, side by side",
    "card_blurb": "DaisyDisk vs CleanMyMac, and every other matchup, in one table.",
    "footer": "Compare all apps",
    "related": ["/disk-space-analyzer-mac", "/best-free-mac-cleaner", "/is-cleanmymac-safe"],
    "faqs": [
        ("Which is better, DaisyDisk or CleanMyMac?", "They do different jobs. DaisyDisk shows what's on your disk as an interactive picture, for $9.99 once. CleanMyMac is a paid suite with cleanup, malware scans, and app tools, from $39.99 a year or $89.99 once. For seeing and clearing disk space alone, DaisyDisk is the better buy."),
        ("Is DaisyDisk better than GrandPerspective?", "DaisyDisk is more polished and easier to explore, and it costs $9.99. GrandPerspective draws a plainer treemap for free, and its source is open. Both are maintained and run natively on Apple silicon."),
        ("Should I use OmniDiskSweeper or DaisyDisk?", "Both run natively on Apple silicon. Pick DaisyDisk, $9.99 once, for an interactive picture of your disk. Pick OmniDiskSweeper for a plain list of folder sizes, free. For a warning before the disk fills, add Disk Forecast."),
        ("Which Mac disk apps are free?", "Disk Forecast, GrandPerspective, OmniDiskSweeper, Disk Inventory X, and Mole's command-line tool are free, and WizTreeMac is free for personal use. DaisyDisk, DiskBuddy, and CleanMyMac are paid."),
        ("Is Disk Forecast free?", "Yes, at home or at work, with no account. The source is on GitHub and the app collects no telemetry."),
    ],
    "html": """
        <h2>Every app, side by side</h2>
        <p>Prices, versions, and platforms come from each vendor's own site, store listing, or GitHub, and in a few cases from the app itself, as of October 2026. Each app's own page says where every fact comes from.</p>
        {{TABLE:all}}

        <h2 style="margin-top:56px">DaisyDisk vs CleanMyMac</h2>
        <p>These two get compared because both help when a Mac is full, but they're different kinds of app. <strong>DaisyDisk</strong> is an analyzer. It scans a disk, draws it as rings you click through, and lets you drag what you don't want to a collector to delete. It costs $9.99 once, and it's sold on the Mac App Store and directly. The App Store build can't see hidden and system files; the direct one can.</p>
        <p><strong>CleanMyMac</strong> is MacPaw's suite. Disk cleanup is one part, alongside malware scans, an uninstaller and app updater, and a finder for duplicates and large files. On the Mac App Store it's $39.99 a year, $65.99 for Plus, or $89.99 once for CleanMyMac X.</p>
        <p><strong>Pick DaisyDisk</strong> if you want to see where the space went and decide for yourself, and pay once. <strong>Pick CleanMyMac</strong> if you'll use most of the suite. If you only need the disk space back, both are optional: <a href="/is-cleanmymac-safe">Is CleanMyMac safe?</a> lists the free routes.</p>

        <h2 style="margin-top:56px">DaisyDisk vs GrandPerspective</h2>
        <p>Both draw your disk as a picture, and both are maintained: DaisyDisk shipped 4.34.2 in July 2026, and GrandPerspective shipped 3.8.1 in September 2026. <strong>DaisyDisk</strong> uses rings you click through, and it's the more pleasant of the two to explore. <strong>GrandPerspective</strong> uses a treemap, every file a rectangle sized by its space, and is free from its website, or $2.99 on the Mac App Store. Its source is open under the GPL.</p>
        <p><strong>Pick DaisyDisk</strong> if you'll explore your disk often and want it to feel good. <strong>Pick GrandPerspective</strong> if you want the same answer for free.</p>

        <h2 style="margin-top:56px">OmniDiskSweeper vs DaisyDisk</h2>
        <p><strong>OmniDiskSweeper</strong> is a free list of folders sorted by size, from The Omni Group. It's the plainest tool here, and that's its appeal. Version 1.16, from September 2025, runs natively on Apple silicon and Intel. <strong>DaisyDisk</strong> is native too, updated in 2026, and costs $9.99.</p>
        <p><strong>Pick DaisyDisk</strong> if you want to explore your disk as a picture. <strong>Pick OmniDiskSweeper</strong> if a free, plain list of sizes is all you need.</p>

        <h2 style="margin-top:56px">Where Disk Forecast fits</h2>
        <p>Every other app in the table answers “what's using my space?” Disk Forecast starts one step earlier. It sits in the menu bar, checks free space every hour, and after 3 days says when your disk will be full and which folders grew. When it's time to reclaim space, it explains every item, sends what you clear to the Trash, and breaks System Data into its parts with Apple's own fixes. It's free, with the source on GitHub. It doesn't draw a map, so it pairs well with DaisyDisk or GrandPerspective.</p>
    """,
    "tables": {"all": {"head": ["App", "Price", "How it shows your disk", "Apple silicon", "Latest version", "Source available"], "min_width": 760, "rows": [
        ("Disk Forecast", "Free", "Sorted lists, each item explained, plus a forecast", "Native", "Actively developed", "Yes, on GitHub"),
        ("DaisyDisk", "$9.99 one-time", "Interactive rings", "Native", "4.34.2, July 2026", "No"),
        ("CleanMyMac", "From $39.99 a year, or $89.99 once (App Store)", "—", "Native", "5.7.1, October 2026", "No"),
        ("GrandPerspective", "Free, or $2.99 on the App Store", "Treemap", "Native", "3.8.1, September 2026", "Yes, GPL"),
        ("OmniDiskSweeper", "Free", "Columns sorted by size", "Native", "1.16, September 2025", "—"),
        ("Disk Inventory X", "Free", "Treemap", "Intel only", "1.3, December 2019", "Yes, GPL"),
        ("WizTreeMac", "Free for personal use", "Treemap and file list", "Native", "1.00, September 2026", "—"),
        ("Mole", "Free; $19 for the Mac app", "Disk explorer in Terminal", "Native", "1.58.0, October 2026", "Command-line tool, GPL-3.0"),
        ("DiskBuddy", "$9 for launch copies, then $49", "Space map and lists", "—", "3.0, October 2026", "—"),
    ]}},
    "shortcut": """
          <h2>The one that tells you when.</h2>
          <p>Disk Forecast learns how fast your disk fills and shows the countdown in your menu bar, so the next full disk isn&#39;t a surprise. It&#39;s free.</p>
    """,
    "mockup": "forecast",
    "cta": "Know before it's full.",
}

ROUNDUPS = [BEST_FREE, ANALYZER, CLEANMYMAC_SAFE, COMPARE]
