# Mutuo

A desktop app for reading PDFs and books that are being downloaded over
BitTorrent. The file opens as soon as the pieces for the pages you view are
verified — not after the whole download finishes.

The name is Latin for *"I lend"*: the reader works on the file while the
torrent is still downloading. One app, one local download pool. Your shelf,
favorites, and reading position are stored on your machine only — no
account, no database, no setup.

**Install:** [Windows installer](https://github.com/giangamberi/mutuo/releases)
— or from source: `pip install -r requirements.txt`, then
`python desktop.py` (Python 3.10–3.13).

Full release history: [CHANGELOG](CHANGELOG.md).

## Contents

- [Overview](#overview)
- [Quick start](#quick-start)
- [Profiles](#profiles)
- [Where your data lives](#where-your-data-lives)
- [Privacy](#privacy)
- [How it works](#how-it-works)
- [Installation](#installation)
- [Testing](#testing)
- [Design notes and known limits](#design-notes-and-known-limits)
- [Legal](#legal)
- [Customization](#customization)
- [License](#license)

## Overview

- **Read from a link.** Paste an `https://…pdf` URL or a `magnet:` URI in
  the header and it becomes a book, streamed page by page.
- **Discover.** One search box queries your whole library at once — the
  local files and every active search tab, in parallel — with the results
  grouped by source.
- **Built-in search.** Tabs for arXiv papers, Google Books, OpenAlex works,
  and Project Gutenberg, with covers; results open directly in the reader.
- **Book catalogs.** Browse OPDS catalogs — Standard Ebooks, Project
  Gutenberg, a library's catalog — and open the books they list (PDF,
  EPUB, text).
- **Multiple readers.** PDF (PDF.js), plain text, EPUB (epub.js), and web
  pages in the same window, with font/theme/spacing controls for text.
- **A shelf that persists.** To Read / Reading / Complete, tags, favorites,
  recently opened books, and reading-position restore (PDF page, text
  scroll position, EPUB location).
- **Offline copies.** Any text, EPUB, or web page can be saved to disk and
  read without a connection.
- **Plugins.** A `.py` file in `plugins/` becomes a new search tab (or a
  one-shot fetch) — no restart, no build step.

Mutuo is intended for content you are authorized to access — your own
documents, your notes, and open-access material. Torrents are a transport
for files you control; the app is not a distribution service for
third-party copyrighted material.

## Quick start

**Windows:** download the installer from the
[releases page](https://github.com/giangamberi/mutuo/releases), run it,
launch Mutuo, pick a profile, and read.

**From source:**

1. `pip install -r requirements.txt` (Python 3.10–3.13)
2. `python desktop.py`, then pick a profile (or create one)
3. Open the **Discover** tab and search — it queries your library and
   every active search tab (arXiv, Google Books, OpenAlex, Gutenberg) in
   parallel — and click a result. Or paste a PDF link in the header to
   read a file directly.

Your place is saved when the window closes and restored on the next launch.

## Profiles

A **profile** is a named, self-contained set of your data — your catalog,
downloads, shelves, reading positions, favorites, and plugin settings. Use
one per context (for example `work` and `personal`) and switch between them
without affecting the others.

- **Create** one on the profile picker at launch (a name, plus an optional
  password).
- **Switch** from the **Switch profile** button in the header — the current
  server stops and a new one starts for the chosen profile.
- **Rename** a profile or change its password from **Settings → Edit
  profile…**.
- **Delete** one from the profile picker (the trash icon next to its name).

Profiles exist on this machine only. The optional profile password is
hashed with PBKDF2-HMAC-SHA256 (per-profile salt) and gates selecting the
profile — a convenience lock, not a security boundary.

## Where your data lives

All mutable data is stored in a per-user data folder, separate from the app
files, so updates never touch your library:

| Platform    | Data folder |
|-------------|-------------|
| Windows     | `%APPDATA%\Mutuo` |
| macOS       | `~/Library/Application Support/Mutuo` |
| Linux       | `~/.local/share/Mutuo` |
| From source | the repo root |

Inside it, each profile is its own folder (`profiles/<name>/`) holding the
JSON registries (`catalog.json`, `shelf.json`, `favorites.json`, …) and the
downloaded content (`downloads/`, `.pdfs/`, `.texts/`, …). The shared,
read-only app files (`static/`, `plugins/`) stay in the install folder.

**Back up or move** your library by copying the data folder (or a single
`profiles/<name>/` folder). **Reset** a profile by deleting its folder.

## Privacy

Mutuo is a local app. There is **no account, no telemetry, and no
analytics** — nothing about what you read is recorded or sent anywhere.
Network traffic is limited to the torrents themselves, the API calls your
plugins make to their sources, and — in the desktop shell — one check at
startup for a newer release, which stays silent if it cannot reach GitHub.
The server binds to `127.0.0.1` and trusts the local user.

## How it works

```
Front end (PDF.js)                    FastAPI (app.py)                libtorrent 2.x (engine thread)
     |  GET /api/pdf?ih=..&f=0            |                                  |
     |  Range: bytes=0-65535  --------->  |  parse range                     |
     |  (PDF.js header fetch)             |  wait_for_range(0, 65536) ------->  verify pieces 0..N
     |  (blocks until pieces verified)    |                                  |  (auto_managed + DHT/peers)
     |  206 Partial Content  <----------- |  fetch_range = disk read <------- |  (verified bytes on disk)
     |  ... more ranges ...               |                                  |
```

- **`torrent_engine.py`** runs one `lt.session` in a daemon thread. Each
  torrent is stored under `downloads/<info_hash>/`. It polls state every
  250 ms, re-asserts piece priorities for whatever ranges are being read,
  and signals a condition variable when verified bytes become available.
- **`app.py`** is a small FastAPI app. `/api/pdf` maps an HTTP range to the
  torrent pieces it covers, blocks until they are verified, then reads them
  from disk and returns a `206`. Everything else PDF.js needs (`200`,
  `416`, `Accept-Ranges`) is handled too. It also serves the readers
  (text/EPUB/HTML proxies), the plugin API, and the profile-scoped
  registries (shelf, favorites, saved texts/EPUBs/files).
- **`catalog.py`** is the list of PDFs — persisted to `catalog.json`,
  synced from an optional `feed.json`. It also holds **providers**
  (`providers.json`): named torrent lists, each with its own feed. The UI
  shows one tab per provider; the "Local" tab is the built-in catalog.
- **`desktop.py`** is the native shell (pywebview / system WebView2). It
  shows a profile picker, spawns the FastAPI server scoped to
  `profiles/<name>/`, and navigates the same window to the app.
- **`static/index.html`** is a single-page UI: a rail (Library / My Shelf
  / Recent / Catalogs / Plugins / Settings), a provider tab bar
  + file browser, and the readers. No build step, no framework.

## Installation

Use the installer for a standard setup; build from source for the latest
code.

### Option A — Windows installer

1. Download the latest **`Mutuo-Setup-*.exe`** (e.g.
   `Mutuo-Setup-0.8.0.exe`) from the
   [releases](https://github.com/giangamberi/mutuo/releases) page.
2. Run it — it installs to `Program Files\Mutuo` and creates Start Menu +
   desktop shortcuts.
3. Launch **Mutuo**, pick (or create) a profile, and start reading.

No Python or command line required. Your data lives in `%APPDATA%\Mutuo`,
so updates never touch it.

### Option B — Linux / macOS (portable bundle)

There is no installer on these platforms — the app is a portable folder.
The **Linux** bundle is published as a release asset (built by CI); the
macOS bundle is not published — build it with `./build_bundle.sh` **on a
macOS machine** (PyInstaller can't cross-compile), then unpack and run:

```bash
# Linux  (Mutuo-0.8.1-linux-x86_64.tar.gz — from the releases page)
tar xzf Mutuo-*-linux-*.tar.gz
./Mutuo/Mutuo

# macOS  (Mutuo-0.8.1-macos-arm64.zip — contains Mutuo/Mutuo.app)
unzip Mutuo-*-macos-*.zip
open Mutuo/Mutuo.app
```

- **Linux** needs the WebKit2GTK runtime for the window:
  `sudo apt install gir1.2-webkit2-4.1` (Debian/Ubuntu) or
  `sudo dnf install WebKit2GTK4` (Fedora).
- **macOS** uses the system WebView — no extra dependencies. The app is
  unsigned, so the first launch needs a right-click → Open.

### Option C — From source

You need **Python 3.10–3.13** (3.14 has no `libtorrent` Windows wheel) and,
for the desktop window, the **WebView2 runtime** (preinstalled on Windows
10/11). If it is missing — e.g. on Windows 10 LTSC or a stripped image —
`desktop.py` exits at startup with a message that links to Microsoft's
download page, and saves the full report to `startup-error.log` in the
data directory.

```bash
git clone https://github.com/giangamberi/mutuo.git
cd mutuo
python -m venv .venv
.venv\Scripts\activate          # Windows (PowerShell)
# source .venv/bin/activate     # macOS / Linux
pip install -r requirements.txt
python desktop.py
```

Pick (or create) a profile; the window opens the app. Closing the window
stops the server.

**Prefer a plain browser tab?** Skip the window and run the server directly:

```bash
python -m uvicorn app:app --host 127.0.0.1 --port 8080
# open http://127.0.0.1:8080
```

Binds to localhost (single machine, no auth). Add PDFs by pasting a
`magnet:?xt=urn:btih:...` URI or an `https://…pdf` link in the header, or
by putting entries in `feed.json` and clicking **Sync feed**.

### feed.json format

```json
[
  {"name": "Acme Q3 report", "magnet": "magnet:?xt=urn:btih:...", "files": ["report.pdf"]},
  {"name": "Handbook",      "magnet": "magnet:?xt=urn:btih:..."}
]
```

`files` is optional — when omitted, every PDF in the torrent is offered.
The path may also be a URL; `POST /api/sync` fetches and merges it.

### Providers

The sidebar has one tab per **provider** — a named torrent list. The
**Local** tab is the built-in catalog (`catalog.json` + `feed.json`).
Click **+ provider** to add another (e.g. "Archive.org", "My papers");
each provider points at its own feed (a URL or local file in `feed.json`
format) and gets its own tab.

- A provider's feed is merged into the catalog at startup and on **Sync
  feed** (the header button syncs the active tab). Torrents are tagged with
  the provider they came from, so each tab shows only its own list.
- Per-tab ⋯ menu: enable/disable syncing, sync now, remove the provider
  (its already-added torrents stay in the catalog and session).
- Magnets pasted or `.torrent` files dropped while a tab is active are
  filed under that provider.
- Providers persist to `providers.json` (runtime state, like `catalog.json`).

### Plugins

A plugin is a single `.py` file in `plugins/` — no restart, no build step.
It can define:

- **`search(query, config)`** — a *live* search. The plugin gets its own
  searchable tab in the sidebar; results appear as you type.
- **`fetch(query)`** — a *one-shot* run (the ▶ Run button) for sources that
  aren't a live search.
- **`covers(items)`** — optional cover images for the result list.
- **`resolve(ids)`** — optional second stage for two-step sources (list
  first, then fetch the actual PDFs).

Each result is a dict: `{"name", "url"}` (a PDF to open), `{"name",
"magnet"}` (a torrent to track), or `{"name", "path"}` (a local file), with
an optional `"kind"` (`pdf`/`html`/`text`/`epub`) and `"meta"` subtitle. A
`CONFIG` list exposes settings (sort, language, …) that the UI renders and
passes back to `search()`.

Built-in plugins: `gutenberg.py`, `arxiv.py`, `google_books.py`,
`openalex.py`. They start active on a fresh profile, so their search tabs
are ready from the first launch; personal plugins start off. An explicit
toggle in the Plugins tab always sticks. Personal plugins are gitignored
and excluded from the installer. **Full guide with a complete example:
[`plugins/README.md`](plugins/README.md).**

### Building the installer yourself

**Windows:**

```powershell
.\build_installer.ps1
```

1. PyInstaller builds a onedir bundle (`dist\Mutuo\`) — only built-in
   plugins are bundled.
2. Inno Setup packages it into `installer\output\Mutuo-Setup-<ver>.exe`.

Prereqs: PyInstaller in the venv (`pip install pyinstaller`) and
**Inno Setup 7** (download from the official site; the `6` line on winget
is 6.7+, which changed its Pascal API and its license — the script targets
7.x). Inno Setup 6.7+ and 7 are free for personal use; commercial use
requires a purchased license.

**Linux / macOS:** `./build_bundle.sh` — must run on the target platform
(PyInstaller can't cross-compile). There is no CI build: release binaries
are built locally like this and attached to the GitHub release page
manually.

## Testing

```bash
python e2e_test.py
```

- **Test A** (deterministic, no network): verifies the file, then
  exercises the HTTP layer end-to-end — `200` full, `206` head/tail
  ranges, `416` invalid range, and the catalog add/list round-trip.
- **Test C** (deterministic, no network): partial reads — a present range
  is served immediately while a missing one blocks until the read timeout.
- **Test D** (deterministic, no network): plugin live search + result cache
  — a temporary plugin queries a local HTTP stub; a repeated search is
  served from the cache while a new query and `fresh=1` hit upstream.
- **Test B** (best-effort): a real cross-session magnet download over DHT
  on localhost. Skipped (not failed) if the network blocks DHT.

## Design notes and known limits

- **Partial downloads are the point.** Only pieces covering the ranges you
  view are verified. Opening a 20 MB PDF typically pulls a few MB before
  first paint. Pieces stay on disk afterward, so re-reading is instant.
- **No auth / no multi-tenancy.** Deliberate: it's one machine, and
  profiles are a convenience, not a security boundary. If you ever point it
  at a network, add auth and treat it as a *distributor* (that materially
  changes the legal posture).
- **libtorrent 2.x binding is quirky.** Several methods you'd expect
  (`handle.file_storage()`, `file_slice()`, `piece_passed()`,
  `update_piece_priorities`) don't exist in the Python bindings; see the API
  notes at the top of `torrent_engine.py` for the working equivalents.
- **NAT/outbound UDP.** Magnet metadata and DHT discovery need outbound UDP
  (or reachable trackers/peers). Behind a restrictive NAT the metadata fetch
  can be slow; adding known peers/trackers to the magnet helps.
- **Disk.** Verified files accumulate under `downloads/`. Delete old
  info-hash dirs to reclaim space.

## Legal

Mutuo is a **neutral torrent client and reader**. It does not host, index,
search for, or distribute any content — it only reads files you point it at.
You are solely responsible for what you download and for having the legal
right to access it (e.g. your own documents, public-domain works,
Creative-Commons material). Use it in accordance with the laws that apply to
you.

## Customization

- **Add a provider** for your own collections — a feed URL or a local
  `feed.json`, and it gets its own tab.
- **Write a plugin** — about 30 lines of Python
  (`search(query, config)`) and you have a live search tab with covers and
  settings.
- **Take it with you** — the portable bundle is a single folder; copy it to
  another machine and the reading setup goes with it.

Built with FastAPI, libtorrent 2.x, and a single-file front end. No
database, no framework, no build step.

## License

[MIT No Attribution](LICENSE) — use it, change it, and share it freely.
