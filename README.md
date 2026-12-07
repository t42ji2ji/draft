# Draft

Draft is a quiet, native Markdown editor for macOS. It keeps every document as a plain-text file, saves while you type, and lets the interface step out of the way when you want to focus.

Draft 是一款安靜、原生的 macOS Markdown 編輯器。每篇文件都是純文字檔，會在輸入時自動儲存，也能讓側欄與工具列退場，留下文字本身。

[Website](https://draft.dorara.app) · [Download the latest release](https://github.com/t42ji2ji/draft/releases/latest/download/Draft.dmg)

## Features

- Library, document outline, hashtags, live word count, and autosave
- Focus and typewriter modes, syntax highlighting, and style checks in English and Chinese
- Paper palettes, ruled/grid/dotted/manuscript backgrounds, and bundled iA Writer typefaces
- Live Markdown preview with math, tables, footnotes, task lists, GitHub alerts, definition lists, emoji shortcodes, and Mermaid diagrams
- HTML and PDF export
- An optional assistant powered by Claude Code or Codex on your Mac; proposed edits stay reviewable until you apply them
- Let your own Claude Code, Codex, or other MCP client read and write your library (Settings › Copy Setup Commands)
- English and Traditional Chinese interface

## Requirements

- macOS 14 or later
- Apple silicon
- Claude Code or Codex is only required for the optional assistant

## Install

Download `Draft.dmg` from the [latest release](https://github.com/t42ji2ji/draft/releases/latest), open it, and drag Draft to Applications.

## Build from source

Draft is a Swift Package with no external package dependencies. Xcode and its command-line tools are required.

```sh
swift build
./build.sh
open build/Draft.app
```

The release and notarization scripts expect the maintainer's signing identity and keychain profile; a local build does not.

## Documentation

Implementation notes live in [`docs/`](docs/), including the [preview renderer](docs/preview.md), [assistant](docs/assistant.md), [library window](docs/library-window.md), and [sync](docs/sync.md).

## License

[GPL-3.0](LICENSE). Bundled third-party components and typefaces are listed in [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md).
