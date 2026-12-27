# OpenTodo for macOS

A native SwiftUI desktop client for self-hosted [OpenTodo](https://github.com/OpenTodoApp/OpenTodo) servers.

Built with pure SwiftUI (zero Electron, zero external dependencies), designed with a calm macOS aesthetic: a seamless neutral frame, a single inset floating curved sheet, borderless task lists, and a slide-over inspector.

## Features

- **Connect to any self-hosted OpenTodo (`v1.x`) server** via REST API (`/api/v1/`)
- **Live sync** over Server-Sent Events (`/api/v1/sync/events`) with optimistic updates
- **Instant startup** backed by a local JSON cache (`~/Library/Application Support/OpenTodo/cache.json`)
- **macOS Keychain storage** for your `ot_…` API token
- **Smart views & grouping:** Inbox, Today, Upcoming, All, Projects, Sections, and `#Labels`
- **Slide-over task inspector:** edit title, schedule (`Today`, `Tomorrow`, `Next Week`, or calendar date), project, priority (`P1`–`P4`), Markdown notes, and subtasks
- **Light & Dark mode** following macOS appearance automatically
- **Keyboard shortcuts:** `⌘N` New Task, `⇧⌘N` New Project, `⌘K` Search, `⌘R` Sync Now, `⌘,` Server Settings

## Requirements

- macOS 14.0 (Sonoma) or later
- Xcode 16+ / Swift 6.0+ (to build from source)
- A running [OpenTodo](https://github.com/OpenTodoApp/OpenTodo) server (`v1.x`)

## Build & Run

```bash
git clone https://github.com/flyingsotong/opentodo-mac.git
cd opentodo-mac
./build.sh
open OpenTodo.app
```

To install permanently, drag `OpenTodo.app` into `/Applications`.

## Connecting to Your OpenTodo Server

1. Open your OpenTodo web app and go to **Settings → Integrations → API tokens**.
2. Create a new token with **Full** scope (starts with `ot_`).
3. Launch **OpenTodo.app**, enter your server URL (e.g. `https://todo.example.com`) and API token, and click **Connect**.

You can revisit connection settings or trigger a manual sync anytime by clicking the server status indicator in the top-right corner (or pressing `⌘,`).

## License

MIT — see [LICENSE](LICENSE). This is an independent native macOS client that talks to OpenTodo over its public HTTP API; it is not affiliated with the upstream OpenTodo project.
