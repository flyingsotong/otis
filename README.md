![Otis — A calm, native macOS client for self-hosted OpenTodo](docs/cover.png)

# Otis

A native SwiftUI macOS & iOS client for self-hosted [OpenTodo](https://github.com/OpenTodoApp/OpenTodo) servers.

Built with pure SwiftUI (zero Electron, zero external dependencies), designed with a calm macOS aesthetic: a seamless neutral frame, a single inset floating curved sheet, borderless task lists, and a slide-over inspector.

### Screenshots

![Otis for macOS — Light Mode](docs/screenshot-light.png)

*Dark mode with the slide-over task inspector:*

![Otis for macOS — Dark Mode with Inspector](docs/screenshot-dark.png)

## Features

- **Connect to any self-hosted OpenTodo (`v1.x`) server** via REST API (`/api/v1/`)
- **Live sync** over Server-Sent Events (`/api/v1/sync/events`) with optimistic updates
- **Instant startup** backed by a local JSON cache (`~/Library/Application Support/Otis/cache.json`)
- **macOS Keychain storage** for your `ot_…` API token
- **Smart views & grouping:** Inbox, Today, Upcoming, All, Projects, Sections, and `#Labels`
- **Slide-over task inspector:** edit title, schedule (`Today`, `Tomorrow`, `Next Week`, or calendar date), project, priority (`P1`–`P4`), Markdown notes, and subtasks
- **Offline outbox queue** — edits made offline are queued and replayed automatically on reconnect
- **iOS Today Widget & Share Extension** — Home Screen / Lock Screen Today widget and one-tap Safari/Share Sheet capture into Inbox
- **Light & Dark mode** following system appearance automatically
- **Keyboard shortcuts:** `⌘N` New Task, `⇧⌘N` New Project, `⌘K` Search, `⌘R` Sync Now, `⌘,` Server Settings

## Requirements

- macOS 14.0 (Sonoma) or later
- Xcode 16+ / Swift 6.0+ (to build from source)
- A running [OpenTodo](https://github.com/OpenTodoApp/OpenTodo) server (`v1.x`)

## Build & Run

### macOS
```bash
git clone https://github.com/flyingsotong/otis.git
cd otis
./build.sh
open Otis.app
```

To install permanently, drag `Otis.app` into `/Applications`.

### iOS (iPhone & iPad)
1. Open `Otis.xcodeproj` in Xcode 16+ (or regenerate with `xcodegen generate`).
2. Select the **OtisIOS** scheme, choose your Apple Developer team under **Signing & Capabilities** (on `OtisIOS`, `OtisWidget`, and `OtisShareExtension`), plug in your iPhone, and press **⌘R**.

## Connecting to Your OpenTodo Server

1. Open your OpenTodo web app and go to **Settings → Integrations → API tokens**.
2. Create a new token with **Full** scope (starts with `ot_`).
3. Launch **Otis.app**, enter your server URL (e.g. `https://todo.example.com`) and API token, and click **Connect**.

You can revisit connection settings or trigger a manual sync anytime by clicking the server status indicator in the top-right corner (or pressing `⌘,`).

## Feedback

Bug reports, ideas, or questions? Email [alan@fractals.sg](mailto:alan@fractals.sg) or open a GitHub issue.

## License

MIT — see [LICENSE](LICENSE). Otis is an independent native macOS client that talks to OpenTodo over its public HTTP API; it is not affiliated with the upstream OpenTodo project.

---

<p align="left">
  <img src="Resources/fractals-logo.png" alt="Fractals Collective" height="16" /><br />
  <sub>© 2026 Fractals Collective. Made deliberately small in Singapore.</sub>
</p>
