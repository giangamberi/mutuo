# Changelog

All notable changes to **Mutuo** are documented here. The format is loosely
based on [Keep a Changelog](https://keepachangelog.com/).

Mutuo started life as a single-file "PDF torrent reader" and grew into a
desktop reading app. `v0.7.0` is the first tagged release and captures the
app as it stands today; earlier work is folded into it below.

## [0.8.2] - 2026-12-10

### Added
- **Multilingual UI (11 languages)** — the app text (UI chrome, not book
  content) is now localized in English, Italian, German, French, Spanish,
  Portuguese (Portugal), Brazilian Portuguese, Simplified Chinese, Japanese,
  Russian and Turkish. The UI follows the OS language by default with a
  per-key English fallback, and Settings → Display → Language overrides it
  ("System" restores OS-following). The profile picker follows the OS
  language as well.
- **"System" app theme** — a fifth theme that follows the OS light/dark
  setting.
- **Profile chip** — the app header shows the active profile (colored ball +
  name) with a dropdown: one-click switch to another profile, ball-color
  picker and password management, no round-trip through the picker page.
- **Profile ball colors** — an 8-color palette per profile, set from the
  profile picker or the in-app chip; the registry stores the palette key and
  the UI owns the hex mapping.

### Changed
- **Favorites merged into My Shelf** — the rail's Favorites tab is gone;
  starring lives on the My Shelf rows and starred books collect in
  My Shelf → Starred. Starred books are now always on the shelf
  (favorites ⊆ shelf): profiles from older builds self-heal on the first
  shelf fetch after the upgrade, and un-shelving a book clears its star so a
  deliberate un-shelve never reappears.
- **README** — the Linux bundle is now published as a release asset (built
  by CI); macOS remains a local build.

## [0.8.1] - 2026-12-07

### Added
- **Fluent design restyle** — the front end and the profile picker follow
  the Windows 11 Fluent design system: flat elevation steps, a display face
  for headings, inline SVG line icons in place of emoji glyphs (the UI is
  emoji-free), and restyled rows, tabs, toasts and settings panels.
- **"Dark blue" theme** — the pre-Fluent blue-tinted dark palette is kept
  as an opt-in theme option.
- **Honest book loading screen** — while a book opens, the loading overlay
  reports the stage the engine is actually in (metadata, pieces, rendering)
  instead of a generic spinner, and clears as soon as the first page draws.
- **Auto-login** — Settings → Profile can pin a profile to open directly on
  launch (the picker flashes briefly, then navigates straight in).
  Password-protected profiles are rejected so a saved preference is never
  silently dead; an explicit `--profile` still wins over the saved choice.

### Changed
- **Profile picker** — the launch picker is more concise.
- **README** — the Linux/macOS section is now accurate: no installer is
  published on those platforms; the app is a portable folder built with
  `./build_bundle.sh` on a machine of the matching OS (PyInstaller cannot
  cross-compile).

### Fixed
- **Favorites: provider PDFs would not open** — a duplicated `kind` key in
  the shared collection renderer made live-PDF rows render as direct-PDF
  rows with an undefined PDF id, so clicking one pointed the viewer at
  `/api/pdf/direct?pid=undefined` (loading, then nothing). Live rows are
  now marked with a `live` flag and always open through the live path.
  My Shelf (grouped view) and the Library were unaffected.

## [0.8.0] - 2026-12-02

### Added
- **Loading indicator for direct PDFs** — if PDF.js takes more than 300 ms to
  render the first page (large files), a loading overlay appears until the
  page is drawn; fast opens never flash it.
- **DHT status** — the engine reports the DHT routing table size
  (`GET /api/engine`); while the table is empty (cold start, or a network
  that blocks DHT — the usual cause of magnet-only torrents sitting at
  0 peers) the library status line shows a "DHT: 0 nodes" hint.
- **Live-search result cache** — plugin searches are cached per
  (plugin, query, config) for one hour, so repeat searches are instant and
  stop re-hitting rate-limited sources (e.g. Google Books' shared keyless
  quota); cached results are marked "(cached)", and `fresh=1` forces a live
  search. Errors are never cached.
- **Storage overview** — Settings → Storage shows per-torrent
  downloaded/total sizes plus saved documents, with a "Delete data" action
  per torrent.
- **e2e Test D** — deterministic plugin-search + cache test against a local
  HTTP stub.
- **Version display** — Settings → Profile shows the running version; the
  profile picker shows it in the footer.
- **Open profile folder** — Settings → Profile → "Open profile folder"
  opens the active profile's data directory in the file manager (desktop
  shell only).
- **Per-profile display settings** — reader and display preferences (theme,
  fonts, list views, rail order, text size, …) are stored per profile, so
  each profile keeps its own look; an existing un-namespaced preference
  migrates to the current profile on first read.
- **Clear search cache** — Settings → Storage → "Clear search cache" drops
  all cached plugin search results.
- **Last-used profile** — the profile picker remembers the last opened
  profile, pins it to the top of the list, and marks it "last used".
- **Command-line arguments** — `Mutuo.exe --profile <name>` opens a
  profile directly (skips the picker; password-protected profiles still
  prompt) and `Mutuo.exe --open <file>` queues a `.torrent` file to be
  added to the profile that is selected.
- **Update checks** — once a day at startup the desktop shell checks the
  latest release and offers to open the download page if a newer version
  exists; Settings → Profile → "Check for updates" runs the same check
  on demand.
- **Installer: remove user data on uninstall** — when
  `%APPDATA%\Mutuo` exists the uninstaller offers a checkbox to delete all
  user data (profiles, downloads, settings).
- **Installer: .torrent association** — an opt-in installer task associates
  `.torrent` files with Mutuo (`Mutuo.exe --open <file>`); uninstalling
  removes only the association Mutuo set.
- **Clear startup errors** — if the desktop shell cannot start (missing
  WebView2 runtime, window backend failure), it now shows a message with
  the error details instead of dying with a bare traceback, saves the full
  report to `startup-error.log` in the data directory, and links to
  Microsoft's WebView2 download page when that is the problem.

### Changed
- Built-in search plugins (arXiv, Google Books, OpenAlex, Gutenberg) now
  start active on a fresh profile; personal plugins still start off. An
  explicit toggle always wins.
- Launch auto-resume is deferred 500 ms so the library list paints before
  the last book reopens.
- Opening a direct PDF from the sidebar no longer issues an extra
  `/api/pdfs` request (the size comes from the last refresh).

## [0.7.2] - 2026-11-27

### Added
- **Discover tab** — one search box fans out to the local library and
  every active provider in parallel; results render as per-source
  expandable rows. Clicking a source header opens that provider's own
  tab carrying the query and its results (cached, no re-fetch when the
  results already match the query).
- **Row actions in Discover** — every result row gets the same
  favorite (★) / shelf (📖) / save (⬇) buttons as provider rows.
- **Keyboard navigation** — ↑/↓/Home/End move a highlighted row,
  Enter opens it; active whenever no field is focused, no modal is open
  and no book is open.
- **Non-blocking toasts** — the 41 error `alert()` dialogs are replaced
  by bottom-right toasts (red and longer-lived for errors); the profile
  save toast uses the same component.
- **"Server unreachable" banner** — a strip under the header after two
  consecutive failed polls; clears as soon as the server answers.
- **Onboarding empty state** — with no book open the list takes the
  full width (no more empty viewer strip), and an empty list shows the
  hint: drop a .torrent or .pdf, or paste a link — nothing downloads
  until you open a file.
- **Book loading overlay** — opening a book shows a loading overlay
  with live swarm stats; opening another book stops the previous one
  (it stays in recents).

### Changed
- **Faster interaction** — `refresh()` now fetches all 13 registries in
  parallel instead of 13 sequential round-trips; the poll cadence is
  adaptive (1 s while any torrent can still move, 4 s when settled).
- Row action buttons dim while their request is in flight and ignore
  repeat clicks.
- Torrent rows show `state · progress · seeds · peers · ⏸` instead of
  a truncated status string.
- **Safe server lifecycle (Windows)** — the desktop shell kills the
  server process tree (`taskkill /T`; the spawned `python.exe` is a
  launcher whose child owns the port), attributes the port by pidfile
  + cmdline so a foreign port owner is never killed (startup refuses
  instead), and verifies the profile name in the readiness check.
- PDF covers are rendered to cached files instead of data URIs in
  `pdfs.json` (one-time startup migration, 25-per-request cap, hard
  browser cache).
- Switching provider tabs resets the search/filter text while each
  provider's own search history is kept.
- Keyboard focus rings on all interactive elements; styled scrollbars.

### Fixed
- Discover's collapse toggle did nothing (selector mismatch after the
  grouped-Discover rewrite).
- HTML-escaped provider names rendered literally (`&amp;`) in the
  header status in three places.
- Corrupt `catalog.json` / `providers.json` now recover instead of
  failing startup; all JSON registries save atomically.
- Full-file RAM buffering removed from streamed PDF downloads.
- Pending file-include state cleaned up on torrent removal; orphaned
  torrents removed on provider delete / plugin clear.

## [0.7.1] - 2026-11-19

### Added
- **OPDS catalog browsing** — add any OPDS feed (e.g. Standard Ebooks,
  ManyBooks) as a catalog and browse its shelves and folders. `opds.py`
  parses both Atom and OPDS 2.0 JSON feeds; books open in the in-site
  readers (PDF, EPUB, text, HTML).
- **Catalog search** — feeds that expose a `rel="search"` link get a real
  search box (the `{searchTerms}` placeholder is filled in client-side);
  results open in the in-site reader.
- **Cross-provider search** — opening a book's detail page in a catalog
  automatically searches your other providers for the same title; the
  results render below the feed and open directly.
- **Continue reading on launch** — the app reopens your last book at the
  saved page (Settings → "Resume on launch", on by default).
- **Global search** — the search box in the Library and Catalogs tabs
  searches the whole library (torrents, direct PDFs, saved texts, EPUBs and
  files) by name/title/author via `GET /api/search`, with an optional
  full-text pass over saved text documents that returns a snippet.
- **Clear all** button in the Recent tab (cached files are kept).
- **Linux & macOS installers** — a GitHub Actions workflow
  (`.github/workflows/release.yml`) now builds all three platforms and
  attaches them to the release on a `v*` tag. `build_bundle.sh` packages the
  onedir bundle (`.tar.gz` on Linux, `.app` zip on macOS).
- **Startup update check** — on launch the app quietly checks the latest
  GitHub release and offers to open it if a newer version exists.
- **Plugin authoring guide** — `plugins/README.md` documents the full plugin
  API (entry points, result items, `CONFIG`, `covers()`, `resolve()`).

### Changed
- **OPDS feed parsing hardened** — XHTML-wrapped titles, feed-typed
  navigation links, and image-typed covers are now classified correctly;
  covers come from `<opds:image>` or a thumbnail link.
- **Catalog covers** — grid cards show covers, with a placeholder fallback
  for 403/hanging cover URLs.
- `desktop.py` is now cross-platform: the data dir is
  `~/Library/Application Support/Mutuo` on macOS and `~/.local/share/Mutuo`
  on Linux, and stale-port cleanup uses `lsof` on POSIX.

## [0.7.0] - 2026-11-16

The first tagged release. Everything below shipped together as **Mutuo**, the
renamed PDF torrent reader.

### Added

#### Core reader
- FastAPI app that streams PDFs directly from a BitTorrent download, with a
  PDF.js viewer driven by HTTP Range requests.
- JSON-file-backed torrent catalog and a `feed.json` magnet list.
- Deterministic e2e test for reading a partially-downloaded PDF.

#### Desktop app & packaging
- **Desktop shell** — a `pywebview` window wrapping the web UI, with local
  per-user **profiles** (each profile has its own data folder).
- **Windows installer** — Inno Setup package plus a profile settings UI.
- **Renamed to Mutuo** — from "PDF Torrent Reader"; data dir migrates
  automatically from the old location.
- **License** added.

#### Built-in plugins & providers
- **Live plugin providers** — plugins with a `search()` get their own
  searchable sidebar tab; results appear as you type.
- **Gutenberg** — live search of Project Gutenberg.
- **arXiv**, **Google Books**, and **OpenAlex** built-in plugins.
- **Local-provider metadata filters** for the built-in feeds.

#### Reading
- **In-site readers** for plain text and HTML, plus a **Reading view**
  (To Read / Reading / Complete) and **Favorites**.
- **My Shelf** — a reading view that remembers your position in each book.
- **In-site EPUB reading**, local text saving, and a text-reader toolbar.
- **In-text search** in the plain-text reader.
- **Catalogue grid view**, per-state list settings, and shelf covers.

#### Torrents & downloads
- **Drag-and-drop** `.torrent` files (multiple at once).
- **Torrent list** as buttons with a loading page and live swarm stats.
- **Per-torrent actions** and **per-file include/exclude**.
- **Opt-in downloads** and per-file delete (keep the torrent).
- **Online PDF links** (e.g. arXiv) in the top link field.
- **Download-for-later** on live search results, with a saved badge and an
  open-folder button on downloaded PDFs.

#### Settings & UI
- **App theming**, size controls, and settings polish.
- **Tab position** setting, close-book button, **PDF metadata editing**, and
  **plugin management**.
- Providers/Plugins toggle moved to the top bar; Plugins promoted to a main
  rail tab.

### Changed
- **Bundle trimmed** — only built-in (git-tracked) plugins are bundled; the
  PDF.js bundle drops source maps, the demo PDF, and unused locales; unused
  PIL AVIF/WebP codecs are removed. Installer shrank from ~29.6 MB to
  ~25.8 MB.
- **README** rewritten to be more inviting, with an installation tutorial.

### Fixed
- 500 error on `.torrent` drop (coerce libtorrent `bytes`/`announce_entry`).
- Mojibake — text files now read as UTF-8, not the OS default encoding.
- Unclickable file links (event delegation instead of per-link `onclick`).
- Stale UI caching — no-cache headers on `index.html`.
- Shelf row/control overlap for short titles.
- Live-list flicker; Gutendex timeouts now bounded.
- Replaced deprecated `@app.on_event` with FastAPI lifespan.

### Removed
- The DCM plugin.

[Unreleased]: https://github.com/giangamberi/mutuo/compare/v0.7.0...HEAD
[0.7.0]: https://github.com/giangamberi/mutuo/releases/tag/v0.7.0
