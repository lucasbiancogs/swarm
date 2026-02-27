# Swarm - Terminal Wrapper

A cross-platform terminal emulator built with Flutter, featuring multi-pane layouts, customizable themes, and an animated bee companion.

## Features

- **Multi-pane terminal** — Split horizontally or vertically, resize panes freely
- **Theme system** — Built-in Dark/Light themes, plus import your own custom themes (JSON)
- **Session management** — Sidebar with terminal session list and status indicators
- **Process monitoring** — Tracks running processes, working directory, and idle/active status
- **Animated bee sprite** — Visual indicator for terminal activity (idle, walking, attacking)
- **Keyboard-driven workflow** — Full set of shortcuts for pane navigation and management

## Keyboard Shortcuts

| Shortcut | Action |
|---|---|
| `Cmd+B` | Toggle sidebar |
| `Cmd+E` | Split pane horizontally |
| `Cmd+D` | Split pane vertically |
| `Cmd+W` | Close current pane |
| `Cmd+Option+Arrow` | Navigate between panes |
| `Cmd+=` | Zoom in |
| `Cmd+-` | Zoom out |

## Prerequisites

- [Flutter SDK](https://flutter.dev/docs/get-started/install) (stable channel)
- Dart SDK ^3.9.2
- Xcode (for macOS builds)

## Getting Started

```bash
# Install dependencies
cd terminal_wrapper
flutter pub get

# Run in development mode
flutter run -d macos

# Build for release
flutter build macos --release
```

## Project Structure

```
terminal_wrapper/
├── lib/
│   ├── main.dart                  # Entry point
│   ├── app.dart                   # App state, pane management, shortcuts
│   ├── models/
│   │   ├── terminal_session.dart  # PTY session & process tracking
│   │   ├── terminal_status.dart   # Status enum & TerminalInfo
│   │   └── terminal_theme.dart    # Theme data model
│   ├── services/
│   │   ├── shell_service.dart     # Shell detection & env setup
│   │   ├── preferences_service.dart # User preferences persistence
│   │   └── theme_service.dart     # Theme loading & import/export
│   ├── widgets/
│   │   ├── split_layout.dart      # Resizable pane layout
│   │   ├── terminal_pane.dart     # Individual terminal view
│   │   ├── sidebar.dart           # Session list sidebar
│   │   ├── bee_sprite.dart        # Animated status indicator
│   │   └── theme_selector.dart    # Theme menu & management
│   └── themes/
│       └── builtin_themes.dart    # Dark & Light builtin themes
├── assets/
│   ├── app_icon.png
│   └── sprites/                   # Bee animation sprite sheets
└── pubspec.yaml
```

## Configuration

User preferences and custom themes are stored in `~/.terminal_wrapper/`:

- `preferences.json` — Selected theme and settings
- `themes/` — Custom theme JSON files

## Tech Stack

- **Flutter** — UI framework
- **xterm** (^4.0.0) — Terminal emulation
- **flutter_pty** (^0.4.2) — Pseudo-terminal for shell interaction
- **file_picker** — Theme import UI

## License

All rights reserved.
