<p align="center"><img src="arte/portada-en.webp" width="100%" alt="BloodmarQ. The app’s library with links from Blood, Codex, Zed, opencode, Hex, Ghostty, Raycast and Claude Code"></p>

<p align="center">A link library, browser and X reader in one app. A local assistant searches, saves and organizes with you, and your notes link to what you save.</p>

<p align="center"><a href="https://github.com/SwonDev/BloodmarQ/releases/latest/download/BloodmarQ.dmg"><img src="arte/boton-en.webp" width="290" alt="Download for Mac"></a><br><sub>Free and open source · Apple silicon · macOS 15 or later</sub><br><sub><a href="README.md">Español</a> · <b>English</b> · <a href="README.zh.md">中文</a></sub></p>

<p align="center"><a href="https://swondev.github.io/BloodmarQ/?l=en"><picture><source media="(prefers-reduced-motion: reduce)" srcset="arte/quieto/presentacion-en.webp"><img src="arte/presentacion-en.webp" width="100%" alt="Watch the video, 42 seconds"></picture></a></p>

<p align="center"><picture><source media="(prefers-reduced-motion: reduce)" srcset="arte/quieto/gota-en.webp"><img src="arte/gota-en.webp" width="100%" alt="WebKit’s address is copied, a drop of blood hangs for a few seconds, falls, and the link shows up in the library with its cover"></picture></p>

<p align="center"><picture><source media="(prefers-reduced-motion: reduce)" srcset="arte/quieto/buscar-en.webp"><img src="arte/buscar-en.webp" width="100%" alt="Typing “give a model tools” brings up MCP and Anthropic’s guide to agents; “talk instead of typing” brings up Hex; “make a video game with AI” brings up Clay Engine"></picture></p>

<p align="center"><picture><source media="(prefers-reduced-motion: reduce)" srcset="arte/quieto/copia-en.webp"><img src="arte/copia-en.webp" width="100%" alt="The address answers 404 and, below, the saved copy opens in the app"></picture></p>

<p align="center"><picture><source media="(prefers-reduced-motion: reduce)" srcset="arte/quieto/web-en.webp"><img src="arte/web-en.webp" width="100%" alt="The app’s browser, attached to the library, goes through opencode, Zed and Clay Engine"></picture></p>

<p align="center"><picture><source media="(prefers-reduced-motion: reduce)" srcset="arte/quieto/asis-en.webp"><img src="arte/asis-en.webp" width="100%" alt="It’s asked what’s saved for building an AI search engine. It shows the links that already help, the missing ones, and the prompt ready to copy"></picture></p>

<p align="center"><picture><source media="(prefers-reduced-motion: reduce)" srcset="arte/quieto/mcp-en.webp"><img src="arte/mcp-en.webp" width="100%" alt="The mcp.json file with BloodmarQ’s server, for Claude Code, Codex and Cursor. It can search, save, sort and highlight"></picture></p>

<p align="center"><img src="arte/ceros-en.webp" width="100%" alt="0 accounts, 0 clouds, 0 fees"></p>

<p align="center"><img src="arte/datos-en.webp" width="100%" alt="Your data is yours: on your disk, backed up daily, synced between your Macs over your network, with encrypted passwords, exportable as HTML, CSV or ZIP, and open source"></p>

<p align="center"><img src="arte/mas-en.webp" width="100%" alt="Also included: imports from Raindrop, browsers and CSV; saves PDF, EPUB, photos and video; reads text in images; searches what’s said in videos and podcasts; brings your X bookmarks; reminders; highlights with notes; full links instead of t.co"></p>

<p align="center"><a href="https://swondev.github.io/BloodmarQ/?l=en#primero"><picture><source media="(prefers-reduced-motion: reduce)" srcset="arte/quieto/video-en.webp"><img src="arte/video-en.webp" width="100%" alt="Watch the first video, 40 seconds"></picture></a></p>

<p align="center"><img src="arte/instalar-en.webp" width="100%" alt="Install in three steps: drag the app to Applications, close the warning and click “Open Anyway” in System Settings, Privacy & Security"></p>

<p align="center">System Settings › Privacy &amp; Security › <b>Open Anyway</b>. Only the first time, because Apple hasn’t notarized it yet.</p>

<p align="center"><a href="https://github.com/SwonDev/BloodmarQ/releases/latest/download/BloodmarQ.dmg"><img src="arte/boton-en.webp" width="290" alt="Download for Mac"></a></p>

## Native, lightweight and built for agents

BloodmarQ is a native bookmark library for Mac, built in Blood. It is designed to be lightweight for everyday use and agentic by design: a local assistant can search, save and organize your library and use tools through MCP. AI resource requirements vary with the model you choose and your hardware.

Your library stays on your Mac, with no account or subscription. Search by meaning, read saved content, archive supported pages and sync directly between your Macs. [Compare bookmark managers](https://swondev.github.io/BloodmarQ/compare.html).

## Quick start

You need an Apple silicon Mac with macOS 15 or later.

1. [Download BloodmarQ.dmg](https://github.com/SwonDev/BloodmarQ/releases/latest/download/BloodmarQ.dmg) and drag the app to Applications.
2. The first time, macOS shows a warning because Apple hasn’t notarized it yet: close it and click **Open Anyway** in System Settings › Privacy & Security.
3. Paste `https://github.com/anomalyco/blood` into the bar at the bottom and press Return. The card fills itself with its cover and what it’s about.
4. Type `programming language` in the search box. The link shows up even if its title doesn’t say so.

Searching by meaning works once the 0.3 GB search model has downloaded. The assistant needs its own model, which you pick on first launch.

<details>
<summary><b>Which AI model goes on your Mac</b></summary>
<br>

On first launch you pick a model to start with, in one click: the one recommended for your Mac, or a 3.4 GB one that’s ready sooner and uses less, but makes more mistakes. If you pick the first, the small one downloads too and answers you while the other arrives. If part of it is already on your Mac, even if LM Studio or Ollama put it there, it only downloads the rest. And if you already have Splash running Qwen4, it uses that.

| Your Mac’s memory | M3 or later, with macOS 26.4 or later | With another chip or macOS |
|---|---|---|
| 8 GB | 3.4 GB | 3.4 GB |
| 16 GB | 3.4 GB, or 6.5 GB with M5 or later | 3.4 GB, or 6.5 GB on a Pro, Max or M5 |
| 24 GB | 30 GB | 27 GB |
| 32 GB | 45 GB | 30 GB |
| 36 GB or more | 45 GB | 45 GB |

The large ones always leave 25 GB free on your disk: if they don’t fit, you’re offered a smaller one.

That’s the recommended model. Every Mac also gets a 0.3 GB one for search. On a 16 GB Mac with M3 or later you can also pick the 27 GB one, but it needs about 10 GB of free memory: with other apps open it may not start.

We measured this on an M5 Max and an M5 Pro running macOS 27. We also tested the app, without the model, on macOS 15 and 26 with 8 GB, in virtual machines. For other chips and memory sizes the choice is a calculation: if it’s slow or won’t start on your Mac, pick another model in Settings and <a href="https://github.com/SwonDev/BloodmarQ/issues">let us know</a>.

Later, in <b>Settings › Assistant</b>, you can switch to any model you like, including a GGUF file you already have, and choose the engine: Splash or llama.cpp. Your file is used where it is, without copying or moving it. If the one you pick won’t start, the previous one comes back. The app itself takes 423 MB.

</details>

<details>
<summary><b>The assistant acts without asking. Read this first</b></summary>
<br>

The models are uncensored, and the assistant acts without asking: it can run commands and read or change your files. In <b>Settings › Assistant</b> you can make it ask first.

- A macOS sandbox shuts it out of your Keychain, 1Password, Bitwarden, <code>pass</code>, your SSH, GitHub, npm, AWS, Google Cloud and Azure keys, your terminal history, the sessions in the most common browsers and messaging apps, and your library’s backups. It can’t use Docker or tmux, or change your apps. This is “Protect my secrets”, and it’s on by default.
- The rest of the disk is within its reach.
- It can use, without reading them, the SSH keys loaded in your Mac’s agent, so that <code>git push</code> works. If you’d rather it didn’t, unload them with <code>ssh-add -D</code>.
- What it reads doesn’t give it orders: after reading something others wrote, it won’t make up addresses, fill in forms you didn’t ask for or send anything to a site you haven’t named. From then on, what it runs in the terminal is boxed in: it only reaches known sites or the ones you’ve named, and a new one takes a click from you.
- Emptying the trash can’t be undone, so it only does that if you ask, and it saves a backup first.
- Splash and llama.cpp run in a separate sandbox, with no internet and no access to your home folder beyond the models.

</details>

<details>
<summary><b>Where it connects</b></summary>
<br>

Your library and the model stay on your Mac. We don’t track what you do and we run no servers



| Where | When |
|---|---|
| The sites you save or open | When you save or open them, and once a month to check they’re still there. Links saved from a private tab are never visited |
| YouTube, from Google | Without you opening anything: the details, cover and subtitles of each video you save or already had, once, and the playlists you’ve added, once a day. When you copy a playlist link, how many videos it has. And when you watch a video. It uses no account and a visitor number that changes every day; what you watch uses a different one, which changes every week. Google can still see which connection is asking. Nothing is asked about what you saved privately |
| arXiv and GitHub’s preview images | When you save something from those sites |
| X | If you sign in from the app, and to check whether what you saved is still up |
| DuckDuckGo, or the search engine you choose | When you search in the browser or ask the assistant to |
| GitHub | Once a day to look for a new version, if the engine is missing, and when you ask it to search repositories |
| Hugging Face | To download the models |
| EasyList, Fanboy and uBlock Origin | The ad and tracker lists, only if you use the browser |
| Tor Project | The first time you open a private tab over Tor |
| Your MCP servers | Only the ones you turn on in Settings › Assistant, when the assistant uses them |

</details>

<details>
<summary><b>The fine print</b></summary>
<br>

- It can’t copy pages behind a login, or pages drawn entirely by scripts. Copies and files stop at 5 GB; change it in Settings › Data. The example page is made up; the app is showing its copy.
- PDFs open inside: contents, thumbnails, search, night mode, and highlights with notes. A separate, sandboxed program with no internet access opens them, and the file is never touched.
- With several links selected you can move, tag, share or export them, or make a magazine as a PDF or a web page.
- There are 79 themes in five worlds, each with its own icons and sounds: blood, Sakura, Petals, Undaload and Classic, which has almost no effects. Only the one you use is loaded.
- It runs on WebKit, the engine behind Safari. No extensions and no passkeys.
- Copy from any app, as long as BloodmarQ or its menu bar mini app is open. It waits a few seconds in case you want to cancel, and the cover, summary, tags and collection fill themselves in. It can also save all your open tabs at once (Firefox won’t allow it), and bring in your bookmarks from Safari, Chrome, Firefox and others, folders included. A search you repeat can stay in the sidebar and fills itself.
- Dictate in any app: hold ⌃⌥V, talk and release. You can also talk to the assistant with the microphone in its box. It understands over 70 languages, notices which one you’re speaking and learns from what you correct in BloodmarQ; each pack takes about 40 MB and downloads by itself: yours when you install the app, the rest when it hears them. The microphone is only open while you talk, and the audio is never saved or sent anywhere.
- X doesn’t allow apps to fetch your bookmarks on their own and could limit your account. You decide whether it does, in Settings › Capture.
- Go to <b>System Settings › Privacy &amp; Security</b>, scroll to the bottom and click <b>Open Anyway</b>. macOS asks you to confirm, and maybe for your Mac’s password. The button stays there for an hour: if you don’t see it, open the app again. You only do this once.
- <b>What it doesn’t do:</b> there’s no version for iPhone, Windows or Intel Macs, and you can’t share collections with other people. Passwords don’t sync to your other Macs and aren’t in the daily backup: they have their own, locked with a passphrase.

</details>

## Build from source

BloodmarQ is written in [Blood](https://github.com/anomalyco/blood). You need an Apple silicon Mac, Xcode 26 or later, Rust and a connection.

```sh
git clone https://github.com/SwonDev/BloodmarQ.git
cd BloodmarQ
herramientas/preparar.sh
empaquetado/empaquetar.sh
open empaquetado/salida/BloodmarQ.app
```

The first script fetches the compiler version pinned in [`workspace.blood`](workspace.blood) (0.0.30), without touching yours. The second one fetches the AI engine and builds the app.

Each program is its own module: [the app](apps/bloodmarq/main.blood), [the MCP server](apps/bloodmarq-mcp/main.blood) and, in [`pkg`](pkg), the packages they share.

<p align="center"><img src="arte/icono.png" width="64" alt=""><br><sub>Written in <a href="https://github.com/anomalyco/blood">Blood</a> · <a href="LICENSE">Apache 2.0</a> · <a href="NOTICE.md">Credits</a></sub></p>
