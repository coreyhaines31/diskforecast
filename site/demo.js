// The /demo page: the menu mockup and Cleanup window, driven by made-up sample Macs.
// Everything happens in this page: nothing is read from the visitor's Mac, and this script makes no requests or saves anything.
(function () {
  "use strict";

  var DOWNLOAD = "/download";

  var RULES = {
    "stale-builds": ["Build folders in old projects", "node_modules, build, and package folders in projects you haven't changed in 30+ days. Reinstalling or rebuilding brings them back."],
    "finished-worktrees": ["Finished git worktrees", "Extra checkouts with nothing left only in them: no changed files, every commit pushed and already in the repository's main branch, and unused for 2 days. The branch and its commits stay."],
    "agent-leftovers": ["Left behind by coding agents", "What coding agents download and leave: npx packages like MCP servers, browsers for Playwright, and older Claude Code versions. The newest of each and anything in use stay."],
    "package-caches": ["Package manager caches", "Downloads kept by npm, Homebrew, pip, and friends so installs are faster. They fill back up as you install packages."],
    "app-caches": ["App caches", "Files apps keep to load things faster. Apps recreate what they need. macOS's own caches are left alone."],
    "app-support-caches": ["Editor and chat app caches", "Caches that Slack, Discord, and other apps built on web tech keep with their data. Settings, sign-ins, and history aren't touched. Quit the app first."],
    "device-support": ["Xcode device support", "Debug symbols copied from devices you've plugged in. Xcode copies them again when you connect that device."],
    "xcode-derived-data": ["Xcode DerivedData", "Xcode's build products and indexes. Xcode rebuilds them the next time you build."],
    "simulator-caches": ["Simulator caches", "Caches the iOS Simulator rebuilds on its own. Simulators and their apps aren't touched."],
    "logs": ["Logs", "Records apps write about what they did. Useful for troubleshooting, then rarely read again."],
    "ollama": ["Ollama models", "Local AI models downloaded by Ollama. Running ollama pull downloads one again, and ollama rm removes a single model."],
    "git-worktrees": ["Git worktrees", "Extra checkouts of a repository, often left behind by coding agents. Each shows changes and commits that exist only there. The branch and its commits stay."],
    "active-builds": ["Build folders in active projects", "Build and package folders in projects you've changed recently. Safe to remove, but you'll wait for a reinstall or rebuild next time."],
    "downloads": ["Big downloads", "Large files and folders in Downloads. Most were needed once."],
    "disk-images": ["Disk images and installers", "DMG, ISO, and PKG files. Once an app is installed, its installer is usually not needed."],
    "messages-attachments": ["Messages attachments", "Photos, videos, and files from your conversations in Messages. Delete them in Messages, or in System Settings › General › Storage › Messages. Moving them to the Trash yourself would leave broken attachments."]
  };

  // Sizes are in GB, counted the way Finder counts. Every name and path is made up.
  var MACS = [
    {
      id: "air", name: "MacBook Air", size: "256 GB", status: "Nearly full", led: "st", seed: 7,
      capacity: 245.1, free: 11.8, rate: 1.3, trash: 1.4, files: "612,480", secs: 4,
      grew: ["~/Library/Developer", "+6.4 GB"],
      folders: [["~/Pictures/Photos Library.photoslibrary", 52], ["~/Library/Developer", 8.1], ["~/Library/Caches", 1.1], ["~/Downloads", 1.0], ["~/Library/Messages", 0.4], ["~/.npm", 0.1]],
      items: [
        ["xcode-derived-data", 1, [["~/Library/Developer/Xcode/DerivedData", 9.8, "Builds of 6 projects"]]],
        ["device-support", 1, [["~/Library/Developer/Xcode/iOS DeviceSupport", 4.1, "Symbols for 3 iOS versions"]]],
        ["simulator-caches", 1, [["~/Library/Developer/CoreSimulator/Caches", 1.6, ""]]],
        ["package-caches", 1, [["~/.npm/_cacache", 6.1, "npm"], ["~/Library/Caches/Homebrew", 2.1, "Homebrew"], ["~/Library/Caches/pip", 0.9, "pip"]]],
        ["app-caches", 1, [["~/Library/Caches/com.example.notes", 2.6, "Example Notes"], ["~/Library/Caches/com.example.browser", 2.2, "Example Browser"], ["~/Library/Caches/com.example.music", 0.9, "Example Music"]]],
        ["logs", 1, [["~/Library/Logs", 0.6, ""]]],
        ["messages-attachments", 0, [["~/Library/Messages/Attachments", 7.4, "Biggest conversations: Study group, Family"]], "Messages"],
        ["downloads", 0, [["~/Downloads/thesis-footage.zip", 3.8, "Downloaded 5 months ago"], ["~/Downloads/sample-dataset.csv", 2.1, "Downloaded 2 months ago"]]],
        ["disk-images", 0, [["~/Downloads/ExampleApp-2.4.dmg", 1.2, ""], ["~/Downloads/example-driver.pkg", 0.6, ""]]]
      ]
    },
    {
      id: "mini", name: "Mac mini", size: "512 GB", status: "Filling up", led: "ca", seed: 11,
      capacity: 494.4, free: 142, rate: 3.5, trash: 0, files: "1,284,906", secs: 9,
      grew: ["~/code", "+12 GB"],
      folders: [["~/code", 24], ["~/Movies", 22], ["~/.ollama/models", 0], ["~/Library/Developer", 12], ["~/Library/Caches", 2], ["~/.npm", 0.2]],
      items: [
        ["stale-builds", 1, [["~/code/old-portfolio/node_modules", 1.9, "old-portfolio · last changed 4 months ago · reinstall to get it back"], ["~/code/weekend-game/target", 2.1, "weekend-game · last changed 7 months ago · rebuild to get it back"], ["~/code/old-portfolio/.next", 0.6, "old-portfolio · comes back on the next run"]]],
        ["finished-worktrees", 1, [["~/code/example-shop-worktrees/fix-checkout", 1.4, "example-shop · clean · merged into main · unused for 6 days"], ["~/code/example-shop-worktrees/add-search", 0.9, "example-shop · clean · merged into main · unused for 3 days"]]],
        ["agent-leftovers", 1, [["~/.npm/_npx", 0.7, "npx packages, like MCP servers"], ["~/Library/Caches/ms-playwright/chromium-1140", 0.5, "An older browser for Playwright"]]],
        ["xcode-derived-data", 1, [["~/Library/Developer/Xcode/DerivedData", 6.3, "Builds of 4 projects"]]],
        ["package-caches", 1, [["~/.npm/_cacache", 2.4, "npm"], ["~/Library/Caches/Homebrew", 1.1, "Homebrew"]]],
        ["app-caches", 1, [["~/Library/Caches/com.example.browser", 1.4, "Example Browser"], ["~/Library/Caches/com.example.music", 0.9, "Example Music"]]],
        ["logs", 1, [["~/Library/Logs", 0.8, ""]]],
        ["ollama", 0, [["~/.ollama/models", 18, "4 models"]]],
        ["git-worktrees", 0, [["~/code/example-shop-worktrees/agent-refactor", 3.8, "example-shop · 4 changed files · 2 commits no remote has"], ["~/code/example-shop-worktrees/try-new-cart", 3.6, "example-shop · clean · 1 commit no remote has"]]],
        ["active-builds", 0, [["~/code/example-shop/node_modules", 1.3, "example-shop · changed today · reinstall to get it back"], ["~/code/example-shop/.next", 0.8, "example-shop · comes back on the next run"]]]
      ]
    },
    {
      id: "pro", name: "MacBook Pro", size: "1 TB", status: "Healthy", led: "go", seed: 3,
      capacity: 994.7, free: 641, rate: 0, trash: 0.3, files: "2,031,544", secs: 14,
      grew: ["~/Movies/Final Cut Projects", "+2.4 GB"],
      folders: [["~/Pictures/Photos Library.photoslibrary", 148], ["~/Movies/Final Cut Projects", 96], ["~/Music", 41], ["~/Library/Mobile Documents", 33], ["~/Downloads", 6], ["~/Library/Caches", 1.2], ["~/Library/Application Support", 3]],
      items: [
        ["app-caches", 1, [["~/Library/Caches/com.example.music", 1.6, "Example Music"], ["~/Library/Caches/com.example.browser", 1.5, "Example Browser"]]],
        ["app-support-caches", 1, [["~/Library/Application Support/ExampleChat/Cache", 1.1, "Example Chat"], ["~/Library/Application Support/ExampleCall/Cache", 0.7, "Example Call"]]],
        ["logs", 1, [["~/Library/Logs", 0.4, ""]]],
        ["downloads", 0, [["~/Downloads/vacation-4k-export.mov", 9.2, "Downloaded 3 months ago"], ["~/Downloads/brand-assets.zip", 3.1, "Downloaded 6 months ago"]]],
        ["disk-images", 0, [["~/Downloads/ExampleApp-3.1.dmg", 0.9, ""], ["~/Downloads/example-driver.pkg", 0.3, ""]]]
      ]
    }
  ];

  var SAY = {
    systemData: "In the app, System Data… names what's inside System Data, like local Time Machine snapshots and simulator runtimes, and clears each with Apple's own tools after you confirm.",
    rescan: "In the app, Rescan measures your home folder again at full speed. This sample Mac stays as it is.",
    fda: "In the app, this opens Privacy & Security to turn on Full Disk Access. It's optional: it lets Disk Forecast measure Mail, Messages, and other protected folders.",
    settings: "In the app, Settings is where you choose what the menu bar shows, notifications, scanning, and launch at login.",
    updates: "In the app, this checks GitHub for a newer version.",
    quit: "There's nothing to quit here. In the app, Quit closes Disk Forecast until you open it again or log in.",
    suggest: "In the app, Suggest a Rule… opens a GitHub issue filled in with this folder's location and size, so Cleanup can learn what's in it. Nothing is sent until you submit it.",
    prompt: "In the app, this copies a prompt for Claude Code or Codex, so your agent can go over the cleanup list with you using the diskforecast command."
  };

  var state = {};
  var current;
  var openFolder = null;
  var openItems = {};
  var dialogAction = null;

  function $(sel, root) { return (root || document).querySelector(sel); }
  function esc(s) { return String(s).replace(/[&<>"]/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]; }); }

  // Bytes.format from the app: whole numbers from 10 up, one decimal below.
  function fmt(gb) {
    var units = ["MB", "GB", "TB"], v = gb * 1000, u = 0;
    while (Math.abs(v) >= 1000 && u < units.length - 1) { v /= 1000; u++; }
    return (Math.abs(v) >= 10 ? Math.round(v) : v.toFixed(1)) + " " + units[u];
  }

  function phrase(days) {
    if (days < 1) return "Full within a day";
    if (days < 2) return "Full in ~1 day";
    if (days < 60) return "Full in ~" + Math.round(days) + " days";
    if (days < 730) return "Full in ~" + Math.round(days / 30) + " months";
    return "Full in over 2 years";
  }

  function outlook(free, rate) {
    if (rate > 0.1) {
      var days = free / rate;
      return { days: days, text: phrase(days) + " · using " + fmt(rate) + " a day" };
    }
    return { days: null, text: "Steady · about the same free space each day" };
  }

  function isLow(s) { return s.free < s.capacity * 0.1 || s.free < 20; }

  function day(offset) {
    var d = new Date();
    d.setHours(12, 0, 0, 0);
    d.setDate(d.getDate() + offset);
    return d.toLocaleDateString("en-US", { month: "short", day: "numeric" });
  }

  // A small seeded random walk, so each sample Mac draws the same chart every visit.
  function history(m) {
    var seed = m.seed, out = [];
    function rnd() { seed = (seed * 16807) % 2147483647; return seed / 2147483647; }
    for (var i = 0; i <= 30; i++) {
      var noise = i === 30 ? 0 : (rnd() - 0.5) * Math.max(m.rate * 0.8, 0.6);
      out.push(m.free + m.rate * (30 - i) + noise);
    }
    return out;
  }

  function fresh(m) {
    var s = {
      mac: m, capacity: m.capacity, free: m.free, rate: m.rate, trash: m.trash, cleared: 0, hist: history(m),
      items: m.items.map(function (it) {
        return { id: it[0], title: RULES[it[0]][0], text: RULES[it[0]][1], useApp: it[3] || null,
                 safe: !!it[1], on: !!it[1] && !it[3], entries: it[2].map(function (e) { return { path: e[0], gb: e[1], detail: e[2] }; }) };
      })
    };
    return s;
  }

  function itemGB(it) { return it.entries.reduce(function (a, e) { return a + e.gb; }, 0); }
  function liveItems(s) { return s.items.filter(function (it) { return it.entries.length; }); }
  function selectedGB(s) { return liveItems(s).filter(function (it) { return it.on; }).reduce(function (a, it) { return a + itemGB(it); }, 0); }
  function safeGB(s) { return liveItems(s).filter(function (it) { return it.safe; }).reduce(function (a, it) { return a + itemGB(it); }, 0); }

  function inside(path, folder) { return path === folder || path.indexOf(folder + "/") === 0; }

  function folders(s) {
    return s.mac.folders.map(function (f) {
      var known = [];
      var gb = f[1];
      liveItems(s).forEach(function (it) {
        var sum = it.entries.filter(function (e) { return inside(e.path, f[0]); }).reduce(function (a, e) { return a + e.gb; }, 0);
        if (sum > 0) { gb += sum; known.push({ item: it, gb: sum }); }
      });
      known.sort(function (a, b) { return b.gb - a.gb; });
      return { path: f[0], gb: gb, known: known };
    }).sort(function (a, b) { return b.gb - a.gb; }).slice(0, 5);
  }

  // ---------- The menu ----------

  function renderMeter(s) {
    var full = 1 - s.free / s.capacity;
    var a = (-44 + full * 88) * Math.PI / 180;
    var needle = $('#demo-menu line[x1="156"][y1="142"]');
    needle.setAttribute("x2", (156 + 127 * Math.sin(a)).toFixed(2));
    needle.setAttribute("y2", (142 - 127 * Math.cos(a)).toFixed(2));
    $('#demo-menu .fas svg').setAttribute("aria-label", "Disk meter, " + Math.round(full * 100) + " percent full");
    $("#demo-menu .ts").textContent = fmt(s.free) + " free of " + fmt(s.capacity);
  }

  function renderCounter(s) {
    var o = outlook(s.free, s.rate);
    var digits = o.days !== null && o.days < 999.5 ? String(Math.max(0, Math.round(o.days))).padStart(3, "0") : "---";
    $("#demo-menu .drum").innerHTML = digits.split("").map(function (d) { return "<b>" + d + "</b>"; }).join("");
    var p = $("#demo-menu .counter p");
    p.innerHTML = "<b>Days to full</b>" + esc(o.text);
    p.classList.toggle("alarm", isLow(s));
  }

  function renderChart(s) {
    var cap = s.capacity, hist = s.hist.slice();
    hist[30] = s.free;
    var used = hist.map(function (f) { return cap - f; });
    var o = outlook(s.free, s.rate);
    var reaches = o.days !== null && o.days <= 60;
    var future = reaches ? Math.max(o.days, 3) : 30;
    var span = 30 + future;
    var lowest = Math.min.apply(null, used);
    var lower = Math.max(0, lowest - (cap - lowest) * 0.4);
    function x(d) { return (d / span * 298).toFixed(1); }
    function y(v) { return (48 - (v - lower) / (cap - lower) * 38).toFixed(2); }
    var line = used.map(function (v, i) { return (i ? "L" : "M") + x(i) + " " + y(v); }).join("");
    var tx = x(30), ty = y(used[30]);
    var endV = reaches ? cap : Math.min(cap, used[30] + s.rate * future);
    var label = reaches ? "Full " + day(Math.round(o.days)) : day(30);
    var t = 'font-family="-apple-system, system-ui, sans-serif" font-size="9"';
    var svg = $("#demo-menu .chart svg");
    svg.setAttribute("aria-label", "Space used over the last 30 days. " + o.text);
    svg.innerHTML =
      '<line x1="0" y1="10" x2="312" y2="10" stroke="#66686a" stroke-width=".8" stroke-dasharray="3 3"></line>' +
      '<text x="0" y="7" ' + t + ' fill="#66686a">' + fmt(cap) + "</text>" +
      '<path d="' + line + "L" + tx + " 48L0 48Z" + '" fill="#2c2c2d" opacity=".08"></path>' +
      '<path d="' + line + '" fill="none" stroke="#2c2c2d" stroke-width="1.5" stroke-linejoin="round"></path>' +
      '<path d="M' + tx + " " + ty + "L" + x(span) + " " + y(endV) + '" fill="none" stroke="#2f63d3" stroke-width="1.5" stroke-dasharray="4 3"></path>' +
      '<circle cx="' + tx + '" cy="' + ty + '" r="2.6" fill="#2c2c2d"></circle>' +
      (reaches ? '<circle cx="' + x(span) + '" cy="10" r="3" fill="#e0452b"></circle>' : "") +
      '<line x1="0" y1="48" x2="312" y2="48" stroke="#66686a" stroke-width=".6" opacity=".5"></line>' +
      '<text x="0" y="60" ' + t + ' fill="#66686a">' + day(-30) + "</text>" +
      '<text x="' + tx + '" y="60" text-anchor="middle" ' + t + ' fill="#66686a">Today</text>' +
      '<text x="312" y="60" text-anchor="end" ' + t + (reaches ? ' font-weight="600" fill="#e0452b">' : ' fill="#66686a">') + label + "</text>";
  }

  function ni(label, attrs, right) {
    return '<button type="button" class="ni" ' + attrs + '><span class="nico"></span><span class="nt">' + label + '</span><span class="nk">' + (right || "") + "</span></button>";
  }

  function renderMenu(s) {
    $("#demo-menu .ln").textContent = "Grew most this week: " + s.mac.grew[0] + " " + s.mac.grew[1];
    var h = '<div class="nh">Taking the most space</div>';
    folders(s).forEach(function (f) {
      var open = openFolder === f.path;
      h += ni(esc(f.path), 'data-folder="' + esc(f.path) + '" aria-expanded="' + open + '"', '<span class="nv">' + fmt(f.gb) + '</span><span class="sa" aria-hidden="true">›</span>');
      if (open) {
        h += '<div class="nsub">';
        if (f.known.length) {
          h += '<div class="nh">In Cleanup</div>';
          f.known.forEach(function (k) { h += ni(esc(k.item.title) + "…", 'data-focus="' + k.item.id + '"', '<span class="nv">' + fmt(k.gb) + "</span>"); });
        } else {
          h += '<div class="ni off"><span class="nico"></span><span class="nt">Cleanup doesn\'t know what\'s in here</span><span class="nk"></span></div>';
          h += ni("Suggest a Rule…", 'data-say="suggest"');
        }
        h += "<hr>" + ni("Show in Finder", 'data-finder="' + esc(f.path) + '"') + "</div>";
      }
    });
    h += "<hr>";
    var safe = safeGB(s);
    if (safe > 0) h += ni("Safe to clear: " + fmt(safe) + "…", 'data-act="safe"');
    if (s.trash >= 0.001) h += ni("Empty Trash: " + fmt(s.trash) + "…", 'data-act="empty"');
    h += ni("Open Cleanup…", 'data-act="cleanup"') + ni("System Data…", 'data-say="systemData"') + ni("Forecast…", 'data-say="forecast"') + ni("Rescan", 'data-say="rescan"');
    h += "<hr>" + ni("Grant Full Disk Access…", 'data-say="fda"') + ni("Settings…", 'data-say="settings"', "⌘,") +
      ni("Check for Updates…", 'data-say="updates"') + ni("Quit Disk Forecast", 'data-say="quit"', "⌘Q");
    $("#demo-menu .nmenu").innerHTML = h;
  }

  // ---------- Cleanup ----------

  var TOOL = '<svg class="mk-tool" viewBox="0 0 24 24" aria-hidden="true"><path d="M14.7 6.3a4 4 0 0 0-5.4 5.4L4 17l3 3 5.3-5.3a4 4 0 0 0 5.4-5.4l-2.5 2.5-2.5-2.5z"/></svg>';

  function row(it) {
    var open = !!openItems[it.id];
    var h = '<div class="mk-crow' + (open ? " open" : "") + '" id="item-' + it.id + '">' +
      '<button type="button" class="mk-chevb" data-open="' + it.id + '" aria-expanded="' + open + '" aria-label="Show what\'s in ' + esc(it.title) + '"><i class="mk-chev"></i></button>';
    h += it.useApp ? TOOL : '<button type="button" role="checkbox" class="mk-box' + (it.on ? " on" : "") + '" data-check="' + it.id + '" aria-checked="' + it.on + '" aria-label="' + esc(it.title) + '"></button>';
    h += '<div class="txt"><b>' + esc(it.title) + "</b><span>" + esc(it.text) + "</span>";
    if (it.useApp) h += '<button type="button" class="mk-pill" data-app="' + esc(it.useApp) + '">Open ' + esc(it.useApp) + "</button>";
    if (open) {
      h += '<ul class="mk-ents">' + it.entries.map(function (e) {
        return "<li><span>" + esc(e.path) + (e.detail ? "<small>" + esc(e.detail) + "</small>" : "") + "</span><b>" + fmt(e.gb) + "</b></li>";
      }).join("") + "</ul>";
    }
    return h + '</div><span class="sz">' + fmt(itemGB(it)) + "</span></div>";
  }

  function renderCleanup(s) {
    var live = liveItems(s);
    var safe = live.filter(function (it) { return it.safe; });
    var look = live.filter(function (it) { return !it.safe; });
    function sum(list) { return fmt(list.reduce(function (a, it) { return a + itemGB(it); }, 0)); }
    var h = '<div class="mk-titlebar"><div class="mk-lights"><i></i><i></i><i></i></div><div class="title">Cleanup</div></div>' +
      '<div class="mk-hdr"><div><b>Reclaim space</b><span>' + s.mac.files + " files measured in " + s.mac.secs + ' s. Everything goes to the Trash unless you choose to delete it.</span></div><button type="button" class="mk-pill" data-say="rescan">Rescan</button></div>' +
      '<div class="mk-list">';
    if (safe.length) h += '<div class="mk-sec"><span>Safe to clear</span><span>' + sum(safe) + "</span></div>" + safe.map(row).join("");
    if (look.length) h += '<div class="mk-sec"><span>Worth a look</span><span>' + sum(look) + "</span></div>" + look.map(row).join("");
    if (!live.length) h += '<p class="mk-empty">Nothing left to clear on this sample Mac.</p>';
    var sel = selectedGB(s);
    h += '</div><div class="mk-foot"><span>' + (sel > 0 ? fmt(sel) + " selected" : "Nothing selected") + "</span>" +
      (s.trash >= 0.001 ? '<button type="button" class="mk-pill" data-act="empty">Empty Trash (' + fmt(s.trash) + ")…</button>" : "") +
      '<button type="button" class="mk-pill" data-say="prompt">Copy Agent Prompt</button>' +
      '<button type="button" class="mk-pill blue" data-act="move"' + (sel > 0 ? "" : " disabled") + ">Move to Trash…</button></div>";
    $("#demo-cleanup").innerHTML = h;
  }

  function renderEffect(s) {
    var sel = selectedGB(s);
    var now = outlook(s.free, s.rate);
    var pct = function (free) { return Math.round((1 - free / s.capacity) * 100) + "% full"; };
    var h = '<h3>' + esc(s.mac.grew[0]) + ' · ' + s.mac.grew[1] + ' this week</h3>';
    h += '<div class="fx"><span>Now</span><b>' + fmt(s.free) + " free · " + pct(s.free) + "</b><em" + (isLow(s) ? ' class="alarm"' : "") + ">" + esc(now.text.split(" · ")[0]) + "</em></div>";
    if (sel > 0) {
      var after = outlook(s.free + sel, s.rate);
      var low = (s.free + sel) < s.capacity * 0.1 || (s.free + sel) < 20;
      h += '<div class="fx after"><span>After clearing ' + fmt(sel) + "</span><b>" + fmt(s.free + sel) + " free · " + pct(s.free + sel) + "</b><em" + (low ? ' class="alarm"' : "") + ">" + esc(after.text.split(" · ")[0]) + "</em></div>";
      if (now.days !== null) {
        var gain = Math.round(after.days) - Math.round(now.days);
        h += "<p><strong>" + (gain > 0 ? "+" + gain + " day" + (gain === 1 ? "" : "s") : "About the same") + "</strong> before the disk is full" +
          (after.days <= 365 ? ", moving the full date from " + day(Math.round(now.days)) + " to " + day(Math.round(after.days)) : "") +
          " at " + fmt(s.rate) + " a day.</p>";
      } else {
        h += "<p>This Mac is steady, so the forecast doesn't change. Clearing gives you " + fmt(sel) + " more free space today.</p>";
      }
      h += '<p class="fine">Space returns only after emptying the Trash or deleting immediately.</p>';
    } else if (s.trash > s.mac.trash) {
      h += '<p>Files moved to the Trash still take up space. <button class="demo-reset" data-act="empty">Empty Trash (' + fmt(s.trash) + ')</button></p>';
    } else if (s.cleared > 0) {
      h += "<p>Reclaimed " + fmt(s.cleared) + " on this sample Mac.</p>";
    } else {
      h += "<p>Check items in Cleanup to see what clearing them would do to the forecast.</p>";
    }
    if (s.cleared > 0 || s.trash !== s.mac.trash) h += '<button type="button" class="demo-reset" data-act="reset">Reset this sample Mac</button>';
    h += '<div><a class="demo-jump" href="#demo-cleanup">Review cleanup list ↓</a></div>';
    $("#demo-effect").innerHTML = h;
  }

  function render() {
    var s = state[current];
    renderMeter(s);
    renderCounter(s);
    renderChart(s);
    renderMenu(s);
    renderCleanup(s);
    renderEffect(s);
    document.querySelectorAll(".demo-mac").forEach(function (b) { b.setAttribute("aria-selected", String(b.dataset.mac === current)); b.tabIndex = b.dataset.mac === current ? 0 : -1; });
  }

  // ---------- Talking back ----------

  var toastTimer;
  function say(text) {
    var t = $("#demo-toast");
    t.innerHTML = "<p>" + esc(text) + '</p><a href="' + DOWNLOAD + '">Get the app</a>';
    t.hidden = false;
    clearTimeout(toastTimer);
    toastTimer = setTimeout(function () { t.hidden = true; }, 7000);
  }

  function ask(kind) {
    var s = state[current];
    var d = $("#demo-dialog");
    var h;
    if (kind === "empty") {
      h = '<img src="/images/icon.svg" alt="" width="54" height="54"><b>Permanently delete the ' + fmt(s.trash) + " in the Trash?</b><p>This can't be undone.</p>" +
        '<div class="mk-btns"><button type="button" class="red" value="empty">Empty Trash</button><button type="button" class="pri" value="cancel">Cancel</button></div>';
    } else {
      var list = liveItems(s).filter(function (it) { return kind === "safe" ? it.safe : it.on; });
      var total = list.reduce(function (a, it) { return a + itemGB(it); }, 0);
      h = '<img src="/images/icon.svg" alt="" width="54" height="54"><b>Move ' + fmt(total) + " to the Trash?</b>" +
        "<p>You can put anything back from the Trash until you empty it. Delete Immediately frees the space now, but can't be undone.</p>" +
        '<div class="mk-sum">' + list.map(function (it) { return "<span>" + esc(it.title) + "</span><span>" + fmt(itemGB(it)) + "</span>"; }).join("") + "</div>" +
        '<div class="mk-btns"><button type="button" class="pri" value="trash">Move to Trash</button><button type="button" value="cancel">Cancel</button><button type="button" class="red" value="delete">Delete Immediately</button></div>';
      dialogAction = list;
    }
    d.innerHTML = '<div class="mk-alert" role="document">' + h + "</div>";
    d.dataset.kind = kind;
    if (d.showModal) d.showModal(); else d.setAttribute("open", "");
    $(".mk-btns .pri", d).focus();
  }

  function answer(value) {
    var d = $("#demo-dialog");
    var kind = d.dataset.kind;
    if (d.close) d.close(); else d.removeAttribute("open");
    if (value === "cancel" || !value) return;
    var s = state[current];
    var before = outlook(s.free, s.rate);
    if (kind === "empty") {
      var freed = s.trash;
      s.free += freed; s.cleared += freed; s.trash = 0;
      return done(s, before, "Emptied the Trash on the sample Mac: " + fmt(freed) + " freed.");
    }
    var total = dialogAction.reduce(function (a, it) { return a + itemGB(it); }, 0);
    dialogAction.forEach(function (it) { it.entries = []; it.on = false; });
    if (value === "delete") {
      s.free += total; s.cleared += total;
      done(s, before, "Deleted " + fmt(total) + " on the sample Mac.");
    } else {
      s.trash += total;
      render();
      $("#demo-effect").focus();
      say("Moved " + fmt(total) + " to the Trash on the sample Mac. Space comes back when the Trash is emptied, so try Empty Trash next. Nothing on your Mac was touched.");
    }
  }

  function done(s, before, text) {
    render();
    $("#demo-effect").focus();
    var after = outlook(s.free, s.rate);
    var change = before.days !== null ? " The forecast went from ~" + Math.round(before.days) + " to ~" + Math.round(after.days) + " days." : "";
    say(text + change + " Nothing on your Mac was touched.");
  }

  // ---------- Wiring ----------

  function select(id) {
    current = id;
    openFolder = null;
    openItems = {};
    if (!state[id]) state[id] = fresh(MACS.filter(function (m) { return m.id === id; })[0]);
    render();
  }

  function onClick(e) {
    var b = e.target.closest("button, .mcard");
    if (!b) return;
    var s = state[current];
    var data = b.dataset || {};
    if (b.classList.contains("mcard") || data.say === "forecast") {
      $("#demo-effect").focus();
      return;
    }
    if (data.mac) return select(data.mac);
    if (data.folder !== undefined) {
      openFolder = openFolder === data.folder ? null : data.folder;
      renderMenu(s);
      var again = document.querySelector('#demo-menu [data-folder="' + CSS.escape(data.folder) + '"]');
      if (again) again.focus();
      return;
    }
    if (data.focus) {
      openItems[data.focus] = true;
      renderCleanup(s);
      var el = document.getElementById("item-" + data.focus);
      el.classList.add("flash");
      $("[data-open]", el).focus({ preventScroll: true });
      el.scrollIntoView({ block: "center" });
      return;
    }
    if (data.finder) return say("In the app, Show in Finder opens " + data.finder + " in a Finder window.");
    if (data.app) return say("In the app, this opens " + data.app + ", where you remove attachments so your conversations don't end up with broken files.");
    if (data.say) return say(SAY[data.say]);
    if (data.open) {
      openItems[data.open] = !openItems[data.open];
      renderCleanup(s);
      var chev = $('#demo-cleanup [data-open="' + data.open + '"]');
      if (chev) chev.focus();
      return;
    }
    if (data.check) {
      s.items.forEach(function (it) { if (it.id === data.check) it.on = !it.on; });
      renderCleanup(s);
      renderEffect(s);
      $('#demo-cleanup [data-check="' + data.check + '"]').focus();
      return;
    }
    if (data.act === "safe" || data.act === "move") return ask(data.act);
    if (data.act === "empty") return ask("empty");
    if (data.act === "cleanup") {
      var win = $("#demo-cleanup");
      win.focus({ preventScroll: true });
      win.scrollIntoView({ block: "start" });
      return;
    }
    if (data.act === "reset") {
      delete state[current];
      select(current);
      $("#demo-effect").focus();
      say("The sample Mac is back to where it started.");
    }
  }

  function init() {
    var tabs = $("#demo-macs");
    tabs.innerHTML = MACS.map(function (m) {
      return '<button type="button" role="tab" class="demo-mac" data-mac="' + m.id + '"><i class="led ' + m.led + '" aria-hidden="true"></i><b>' + m.name + "</b><span>" + m.size + " · " + m.status + "</span></button>";
    }).join("");
    tabs.addEventListener("keydown", function (e) {
      if (e.key !== "ArrowRight" && e.key !== "ArrowLeft") return;
      var ids = MACS.map(function (m) { return m.id; });
      var next = ids[(ids.indexOf(current) + (e.key === "ArrowRight" ? 1 : ids.length - 1)) % ids.length];
      select(next);
      $('.demo-mac[data-mac="' + next + '"]').focus();
    });
    document.querySelector(".demo").addEventListener("click", onClick);
    var d = $("#demo-dialog");
    d.addEventListener("click", function (e) {
      var b = e.target.closest("button");
      if (b) answer(b.value);
      else if (e.target === d) answer("cancel");
    });
    d.addEventListener("cancel", function (e) { e.preventDefault(); answer("cancel"); });
    $("#demo-toast").addEventListener("click", function (e) { if (!e.target.closest("a")) e.currentTarget.hidden = true; });
    select("mini");
    document.querySelector(".demo").classList.add("ready");
  }

  init();
})();
