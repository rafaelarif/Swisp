# Swisp — Developer Dashboard for macOS

A native macOS terminal wrapper that sits on top of the shell, parsing ANSI-colored output, detecting actionable patterns like compiler errors and JSON, and providing click-to-action links — all rendered in a polished dark-themed AppKit interface.

![macOS](https://img.shields.io/badge/platform-macOS_13+-blue)
![Swift](https://img.shields.io/badge/Swift-5.9+-orange)
![Tests](https://img.shields.io/badge/tests-70%20passing-brightgreen)
![License](https://img.shields.io/badge/license-MIT-lightgrey)

---

## Features

### 🎨 ANSI Color Rendering
Full SGR escape sequence support — your terminal output looks just as colorful as it does in iTerm or Terminal.app.

| Feature | Support |
|---|---|
| Standard colors (30–37, 40–47) | ✅ |
| Bright colors (90–97, 100–107) | ✅ |
| 256-color palette (`38;5;N`) | ✅ |
| 24-bit true color (`38;2;R;G;B`) | ✅ |
| Bold, italic, underline | ✅ |
| Individual & full reset codes | ✅ |

### 🔍 Smart Pattern Detection
Swisp scans your terminal output in real-time and highlights actionable patterns:

| Pattern | Example | Action |
|---|---|---|
| **Compiler errors** | `/src/main.swift:42:10: error: ...` | Click to open in VS Code |
| **Compiler warnings** | `/src/main.swift:10:5: warning: ...` | Click to open in VS Code |
| **JSON objects** | `{"name": "test", "value": 42}` | Auto-pretty-print in detail panel |
| **URLs** | `https://docs.swift.org` | Click to open in browser |
| **File paths** | `/Users/dev/project/main.swift` | Click to reveal in Finder |

### ⌨️ Developer-Friendly UI
- **Dark theme** with vibrant dark appearance and monospace fonts
- **Split-view layout** — terminal output on the left, detail panel on the right
- **Command history** — navigate with ↑/↓ arrow keys
- **Toolbar** with Run, Stop, and Clear buttons
- **Keyboard shortcuts** — `⌘K` to clear, `⌘Q` to quit

---

## Getting Started

### Prerequisites

- **macOS 13+** (Ventura or later)
- **Swift 5.9+** (included with Xcode 15+)
- No external dependencies — pure Swift + Foundation + AppKit

### Build & Run

```bash
# Clone the repository
git clone <repo-url>
cd Swisp

# Build the project
swift build

# Launch the app
swift run Swisp
```

### Run Tests

```bash
swift test
```

All **70 tests** should pass:
- 47 ANSI parser tests
- 15 pattern detector tests
- 8 shell process tests

---

## Architecture

```
Swisp/
├── Package.swift                          # SPM manifest
├── Sources/
│   ├── Swisp/                             # macOS executable (AppKit UI)
│   │   ├── main.swift                     # NSApplication entry point
│   │   ├── AppDelegate.swift              # Menu bar + window lifecycle
│   │   ├── MainWindowController.swift     # Split-view window (terminal + detail)
│   │   ├── TerminalViewController.swift   # Output rendering + link handling
│   │   └── CommandInputField.swift        # Input field with history
│   └── SwispCore/                         # Pure-logic library (no AppKit)
│       ├── ANSIParser.swift               # ANSI SGR tokenizer
│       ├── PatternDetector.swift          # Regex-based pattern detection
│       └── ShellProcess.swift             # Process + Pipe wrapper
└── Tests/
    └── SwispCoreTests/
        ├── ANSIParserTests.swift          # 47 tests
        ├── PatternDetectorTests.swift     # 15 tests
        └── ShellProcessTests.swift        # 8 tests
```

### Design Principles

| Principle | How |
|---|---|
| **Testability** | Core logic lives in `SwispCore` with zero AppKit imports, making it fully unit-testable |
| **Separation of concerns** | Parsing (ANSI), detection (patterns), execution (shell), and rendering (AppKit) are independent |
| **No external deps** | Built entirely on Foundation + AppKit — no third-party packages |

---

## How It Works

### 1. Command Execution
When you type a command and press Enter, `ShellProcess` spawns a `/bin/zsh -l -c "<command>"` process with `Pipe`s attached to stdout and stderr. Output arrives asynchronously via `readabilityHandler`.

### 2. ANSI Parsing
Raw output bytes are decoded to UTF-8 and fed through `ANSIParser.parse(_:)`, which tokenizes ANSI SGR escape sequences (`ESC[...m`) into `ANSISegment` structs — each containing the visible text and its style (foreground/background color, bold, italic, underline).

### 3. Pattern Detection
The plain text (with ANSI codes stripped) is scanned by `PatternDetector.detect(in:)` using regex patterns for compiler errors, JSON, URLs, and file paths. Overlapping matches are resolved automatically.

### 4. Rendering
`TerminalViewController` builds an `NSAttributedString` from the ANSI segments (mapping colors to `NSColor`) and overlays `.link` attributes on detected patterns. Clicking a link triggers the appropriate action via `NSTextViewDelegate`.

---

## Customization

### Change the Default Editor

By default, compiler error links open in **VS Code** (`code --goto file:line:col`). To change this, modify the link handler in `TerminalViewController.swift`:

```swift
// For Xcode:
let cmd = "xed --line \(line) \"\(path)\""

// For Sublime Text:
let cmd = "subl \"\(path):\(line):\(col)\""

// For Neovim in a new terminal:
let cmd = "open -a Terminal nvim +\(line) \"\(path)\""
```

### Color Scheme

Terminal colors are defined in `TerminalViewController.nsColor(from:)`. Modify the named color values to match your preferred palette (e.g., Solarized, Dracula, Nord).

---

## Limitations

> **This is a developer dashboard, not a full terminal emulator.**

- Does not support interactive programs that require a PTY (e.g., `vim`, `top`, `ssh`)
- Optimized for running build commands, scripts, and inspecting their output
- No tab completion (uses the system shell for command execution)

For a full terminal emulator, consider [SwiftTerm](https://github.com/migueldeicaza/SwiftTerm).

---

## License

MIT
