import AppKit
import SwispCore

/// Hosts the terminal output NSTextView, command input field, and run/stop controls.
/// Processes raw shell output through ANSIParser and PatternDetector to produce
/// rich, interactive attributed text with clickable links.
class TerminalViewController: NSViewController, NSTextViewDelegate {

    private var outputTextView: NSTextView!
    private var commandField: CommandInputField!
    private var runButton: NSButton!
    private var stopButton: NSButton!
    private var statusLabel: NSTextField!
    private var currentProcess: ShellProcess?

    /// Callback to display content in the detail panel.
    var onDetailContent: ((String) -> Void)?

    override func loadView() {
        self.view = NSView()
        self.view.translatesAutoresizingMaskIntoConstraints = false
        self.view.widthAnchor.constraint(greaterThanOrEqualToConstant: 300).isActive = true
        setupUI()
    }

    // MARK: - UI Setup

    private func setupUI() {
        // Toolbar area with buttons
        let toolbar = createToolbar()

        // Terminal output (scrollable)
        let scrollView = NSScrollView()
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.hasVerticalScroller = true
        scrollView.autohidesScrollers = false
        scrollView.drawsBackground = false
        scrollView.borderType = .noBorder

        outputTextView = NSTextView()
        outputTextView.isEditable = false
        outputTextView.isSelectable = true
        outputTextView.backgroundColor = NSColor(red: 0.08, green: 0.08, blue: 0.12, alpha: 1.0)
        outputTextView.textColor = NSColor(red: 0.82, green: 0.84, blue: 0.88, alpha: 1.0)
        outputTextView.font = NSFont.monospacedSystemFont(ofSize: 13, weight: .regular)
        outputTextView.textContainerInset = NSSize(width: 16, height: 12)
        outputTextView.isAutomaticQuoteSubstitutionEnabled = false
        outputTextView.isAutomaticTextReplacementEnabled = false
        outputTextView.isAutomaticLinkDetectionEnabled = false
        outputTextView.delegate = self

        // Style links
        outputTextView.linkTextAttributes = [
            .foregroundColor: NSColor(red: 0.4, green: 0.7, blue: 1.0, alpha: 1.0),
            .underlineStyle: NSUnderlineStyle.single.rawValue,
            .cursor: NSCursor.pointingHand,
        ]

        scrollView.documentView = outputTextView

        // Command input field
        commandField = CommandInputField()
        commandField.translatesAutoresizingMaskIntoConstraints = false
        commandField.onSubmit = { [weak self] command in
            self?.executeCommand(command)
        }

        // Status bar
        statusLabel = NSTextField(labelWithString: "Ready")
        statusLabel.font = NSFont.monospacedSystemFont(ofSize: 11, weight: .regular)
        statusLabel.textColor = NSColor(red: 0.4, green: 0.7, blue: 0.4, alpha: 1.0)
        statusLabel.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(toolbar)
        view.addSubview(scrollView)
        view.addSubview(commandField)
        view.addSubview(statusLabel)

        NSLayoutConstraint.activate([
            toolbar.topAnchor.constraint(equalTo: view.topAnchor),
            toolbar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            toolbar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            toolbar.heightAnchor.constraint(equalToConstant: 44),

            scrollView.topAnchor.constraint(equalTo: toolbar.bottomAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: commandField.topAnchor, constant: -4),

            commandField.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 12),
            commandField.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -12),
            commandField.bottomAnchor.constraint(equalTo: statusLabel.topAnchor, constant: -4),
            commandField.heightAnchor.constraint(equalToConstant: 32),

            statusLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            statusLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            statusLabel.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -6),
            statusLabel.heightAnchor.constraint(equalToConstant: 18),
        ])

        // Show welcome message
        appendWelcomeMessage()
    }

    private func createToolbar() -> NSView {
        let toolbar = NSView()
        toolbar.translatesAutoresizingMaskIntoConstraints = false
        toolbar.wantsLayer = true
        toolbar.layer?.backgroundColor = NSColor(red: 0.1, green: 0.1, blue: 0.14, alpha: 1.0).cgColor

        // Title label
        let titleLabel = NSTextField(labelWithString: "⌘ Swisp Terminal")
        titleLabel.font = NSFont.systemFont(ofSize: 14, weight: .semibold)
        titleLabel.textColor = NSColor(red: 0.7, green: 0.75, blue: 0.85, alpha: 1.0)
        titleLabel.translatesAutoresizingMaskIntoConstraints = false

        // Run button
        runButton = NSButton(title: "▶ Run", target: self, action: #selector(runClicked))
        runButton.bezelStyle = .rounded
        runButton.translatesAutoresizingMaskIntoConstraints = false
        runButton.contentTintColor = NSColor(red: 0.3, green: 0.8, blue: 0.4, alpha: 1.0)

        // Stop button
        stopButton = NSButton(title: "■ Stop", target: self, action: #selector(stopClicked))
        stopButton.bezelStyle = .rounded
        stopButton.translatesAutoresizingMaskIntoConstraints = false
        stopButton.contentTintColor = NSColor(red: 0.9, green: 0.3, blue: 0.3, alpha: 1.0)
        stopButton.isEnabled = false

        // Clear button
        let clearButton = NSButton(title: "⌫ Clear", target: self, action: #selector(clearClicked))
        clearButton.bezelStyle = .rounded
        clearButton.translatesAutoresizingMaskIntoConstraints = false
        clearButton.contentTintColor = NSColor(red: 0.6, green: 0.6, blue: 0.7, alpha: 1.0)

        toolbar.addSubview(titleLabel)
        toolbar.addSubview(runButton)
        toolbar.addSubview(stopButton)
        toolbar.addSubview(clearButton)

        NSLayoutConstraint.activate([
            titleLabel.centerYAnchor.constraint(equalTo: toolbar.centerYAnchor),
            titleLabel.leadingAnchor.constraint(equalTo: toolbar.leadingAnchor, constant: 16),

            clearButton.centerYAnchor.constraint(equalTo: toolbar.centerYAnchor),
            clearButton.trailingAnchor.constraint(equalTo: toolbar.trailingAnchor, constant: -12),

            stopButton.centerYAnchor.constraint(equalTo: toolbar.centerYAnchor),
            stopButton.trailingAnchor.constraint(equalTo: clearButton.leadingAnchor, constant: -8),

            runButton.centerYAnchor.constraint(equalTo: toolbar.centerYAnchor),
            runButton.trailingAnchor.constraint(equalTo: stopButton.leadingAnchor, constant: -8),
        ])

        return toolbar
    }

    // MARK: - Welcome Message

    private func appendWelcomeMessage() {
        let welcome = """
        ╔═══════════════════════════════════════════════════╗
        ║           Swisp — Developer Dashboard             ║
        ╠═══════════════════════════════════════════════════╣
        ║  Type a command below and press Enter or ▶ Run.   ║
        ║                                                   ║
        ║  Features:                                        ║
        ║  • ANSI color rendering                           ║
        ║  • Click compiler errors to open in editor        ║
        ║  • JSON auto-detection & pretty-print             ║
        ║  • URL highlighting                               ║
        ║                                                   ║
        ║  Shortcuts:   ⌘K = Clear   ↑↓ = History           ║
        ╚═══════════════════════════════════════════════════╝

        """

        let attrs: [NSAttributedString.Key: Any] = [
            .foregroundColor: NSColor(red: 0.5, green: 0.6, blue: 0.8, alpha: 1.0),
            .font: NSFont.monospacedSystemFont(ofSize: 13, weight: .medium),
        ]
        let attrStr = NSAttributedString(string: welcome, attributes: attrs)
        outputTextView.textStorage?.append(attrStr)
    }

    // MARK: - Command Execution

    private func executeCommand(_ command: String) {
        guard !command.isEmpty else { return }

        // Show the command in output
        let promptAttrs: [NSAttributedString.Key: Any] = [
            .foregroundColor: NSColor(red: 0.4, green: 0.9, blue: 0.5, alpha: 1.0),
            .font: NSFont.monospacedSystemFont(ofSize: 13, weight: .bold),
        ]
        let cmdAttrs: [NSAttributedString.Key: Any] = [
            .foregroundColor: NSColor(red: 0.85, green: 0.85, blue: 0.9, alpha: 1.0),
            .font: NSFont.monospacedSystemFont(ofSize: 13, weight: .regular),
        ]
        let prompt = NSAttributedString(string: "❯ ", attributes: promptAttrs)
        let cmdText = NSAttributedString(string: command + "\n", attributes: cmdAttrs)
        outputTextView.textStorage?.append(prompt)
        outputTextView.textStorage?.append(cmdText)

        // Kill existing process if any
        currentProcess?.terminate()

        // Update UI state
        runButton.isEnabled = false
        stopButton.isEnabled = true
        statusLabel.stringValue = "Running: \(command)"
        statusLabel.textColor = NSColor(red: 0.9, green: 0.7, blue: 0.2, alpha: 1.0)

        // Spawn the process
        let process = ShellProcess(command: command)
        currentProcess = process

        process.onStdout = { [weak self] data in
            guard let text = String(data: data, encoding: .utf8), !text.isEmpty else { return }
            DispatchQueue.main.async {
                self?.appendOutput(text, isStderr: false)
            }
        }

        process.onStderr = { [weak self] data in
            guard let text = String(data: data, encoding: .utf8), !text.isEmpty else { return }
            DispatchQueue.main.async {
                self?.appendOutput(text, isStderr: true)
            }
        }

        process.onTermination = { [weak self] exitCode in
            DispatchQueue.main.async {
                self?.processDidTerminate(exitCode: exitCode)
            }
        }

        do {
            try process.start()
        } catch {
            appendOutput("Failed to start process: \(error.localizedDescription)\n", isStderr: true)
            processDidTerminate(exitCode: -1)
        }
    }

    // MARK: - Output Processing

    private func appendOutput(_ raw: String, isStderr: Bool) {
        // Parse ANSI escape sequences
        let segments = ANSIParser.parse(raw)

        // Build attributed string from ANSI segments
        let result = NSMutableAttributedString()
        for segment in segments {
            let attrs = attributesForStyle(segment.style, isStderr: isStderr)
            result.append(NSAttributedString(string: segment.text, attributes: attrs))
        }

        // Now detect patterns in the plain text and add link attributes
        let plainText = result.string
        let patterns = PatternDetector.detect(in: plainText)

        for pattern in patterns {
            guard pattern.nsRange.location + pattern.nsRange.length <= result.length else { continue }

            let linkColor: NSColor
            let linkURL: String

            switch pattern.action {
            case .openFileAtLine(let path, let line, let col, _):
                linkColor = NSColor(red: 1.0, green: 0.4, blue: 0.4, alpha: 1.0) // Red for errors
                linkURL = "swisp://openfile?path=\(path)&line=\(line)&col=\(col)"
            case .prettyPrintJSON(let json):
                linkColor = NSColor(red: 0.4, green: 0.8, blue: 0.9, alpha: 1.0) // Cyan for JSON
                linkURL = "swisp://json"
                // Show in detail panel
                onDetailContent?(json)
            case .openURL(let url):
                linkColor = NSColor(red: 0.4, green: 0.7, blue: 1.0, alpha: 1.0) // Blue for URLs
                linkURL = url
            case .revealInFinder(let path):
                linkColor = NSColor(red: 0.6, green: 0.8, blue: 0.5, alpha: 1.0) // Green for paths
                linkURL = "swisp://reveal?path=\(path)"
            }

            result.addAttributes([
                .link: linkURL,
                .foregroundColor: linkColor,
                .underlineStyle: NSUnderlineStyle.single.rawValue,
                .toolTip: pattern.label,
            ], range: pattern.nsRange)
        }

        outputTextView.textStorage?.append(result)
        outputTextView.scrollToEndOfDocument(nil)
    }

    /// Convert ANSIStyle to NSAttributedString attributes.
    private func attributesForStyle(_ style: ANSIStyle, isStderr: Bool) -> [NSAttributedString.Key: Any] {
        var attrs: [NSAttributedString.Key: Any] = [:]

        // Font
        let size: CGFloat = 13
        if style.bold && style.italic {
            attrs[.font] = NSFont.monospacedSystemFont(ofSize: size, weight: .bold)
            // NSFont doesn't have a monospaced bold-italic easily, so we just use bold
        } else if style.bold {
            attrs[.font] = NSFont.monospacedSystemFont(ofSize: size, weight: .bold)
        } else {
            attrs[.font] = NSFont.monospacedSystemFont(ofSize: size, weight: .regular)
        }

        if style.italic {
            // Apply italic trait via font descriptor
            if let font = attrs[.font] as? NSFont {
                let descriptor = font.fontDescriptor.withSymbolicTraits(.italic)
                attrs[.font] = NSFont(descriptor: descriptor, size: size) ?? font
            }
        }

        // Foreground color
        if let fg = style.foreground {
            attrs[.foregroundColor] = nsColor(from: fg)
        } else if isStderr {
            attrs[.foregroundColor] = NSColor(red: 1.0, green: 0.5, blue: 0.5, alpha: 1.0)
        } else {
            attrs[.foregroundColor] = NSColor(red: 0.82, green: 0.84, blue: 0.88, alpha: 1.0)
        }

        // Background color
        if let bg = style.background {
            attrs[.backgroundColor] = nsColor(from: bg)
        }

        // Underline
        if style.underline {
            attrs[.underlineStyle] = NSUnderlineStyle.single.rawValue
        }

        return attrs
    }

    /// Convert ANSIColor to NSColor.
    private func nsColor(from color: ANSIColor) -> NSColor {
        switch color {
        case .named(let named):
            switch named {
            case .black:         return NSColor(red: 0.15, green: 0.15, blue: 0.18, alpha: 1)
            case .red:           return NSColor(red: 0.95, green: 0.30, blue: 0.30, alpha: 1)
            case .green:         return NSColor(red: 0.30, green: 0.85, blue: 0.40, alpha: 1)
            case .yellow:        return NSColor(red: 0.95, green: 0.85, blue: 0.30, alpha: 1)
            case .blue:          return NSColor(red: 0.35, green: 0.55, blue: 0.95, alpha: 1)
            case .magenta:       return NSColor(red: 0.85, green: 0.40, blue: 0.85, alpha: 1)
            case .cyan:          return NSColor(red: 0.30, green: 0.85, blue: 0.85, alpha: 1)
            case .white:         return NSColor(red: 0.82, green: 0.84, blue: 0.88, alpha: 1)
            case .brightBlack:   return NSColor(red: 0.40, green: 0.40, blue: 0.45, alpha: 1)
            case .brightRed:     return NSColor(red: 1.00, green: 0.45, blue: 0.45, alpha: 1)
            case .brightGreen:   return NSColor(red: 0.45, green: 1.00, blue: 0.55, alpha: 1)
            case .brightYellow:  return NSColor(red: 1.00, green: 1.00, blue: 0.50, alpha: 1)
            case .brightBlue:    return NSColor(red: 0.55, green: 0.70, blue: 1.00, alpha: 1)
            case .brightMagenta: return NSColor(red: 1.00, green: 0.55, blue: 1.00, alpha: 1)
            case .brightCyan:    return NSColor(red: 0.50, green: 1.00, blue: 1.00, alpha: 1)
            case .brightWhite:   return NSColor(red: 1.00, green: 1.00, blue: 1.00, alpha: 1)
            }
        case .palette(let idx):
            return paletteColor(idx)
        case .rgb(let r, let g, let b):
            return NSColor(red: CGFloat(r)/255, green: CGFloat(g)/255, blue: CGFloat(b)/255, alpha: 1)
        }
    }

    /// Approximate the xterm 256-color palette.
    private func paletteColor(_ index: UInt8) -> NSColor {
        let i = Int(index)
        if i < 16 {
            // Standard + bright colors — delegate to named
            let names: [ANSINamedColor] = [
                .black, .red, .green, .yellow, .blue, .magenta, .cyan, .white,
                .brightBlack, .brightRed, .brightGreen, .brightYellow,
                .brightBlue, .brightMagenta, .brightCyan, .brightWhite
            ]
            return nsColor(from: .named(names[i]))
        } else if i < 232 {
            // 216-color cube (6x6x6)
            let idx = i - 16
            let r = idx / 36
            let g = (idx % 36) / 6
            let b = idx % 6
            return NSColor(
                red: r == 0 ? 0 : CGFloat(55 + 40 * r) / 255,
                green: g == 0 ? 0 : CGFloat(55 + 40 * g) / 255,
                blue: b == 0 ? 0 : CGFloat(55 + 40 * b) / 255,
                alpha: 1
            )
        } else {
            // Grayscale ramp (232-255)
            let level = CGFloat(8 + 10 * (i - 232)) / 255
            return NSColor(red: level, green: level, blue: level, alpha: 1)
        }
    }

    // MARK: - Process Lifecycle

    private func processDidTerminate(exitCode: Int32) {
        runButton.isEnabled = true
        stopButton.isEnabled = false
        currentProcess = nil

        let exitColor: NSColor = exitCode == 0
            ? NSColor(red: 0.3, green: 0.8, blue: 0.4, alpha: 1)
            : NSColor(red: 0.95, green: 0.3, blue: 0.3, alpha: 1)

        statusLabel.stringValue = exitCode == 0 ? "✓ Done (exit 0)" : "✗ Failed (exit \(exitCode))"
        statusLabel.textColor = exitColor

        let exitAttrs: [NSAttributedString.Key: Any] = [
            .foregroundColor: exitColor,
            .font: NSFont.monospacedSystemFont(ofSize: 11, weight: .medium),
        ]
        let exitMsg = NSAttributedString(
            string: "\n[Process exited with code \(exitCode)]\n\n",
            attributes: exitAttrs
        )
        outputTextView.textStorage?.append(exitMsg)
        outputTextView.scrollToEndOfDocument(nil)
    }

    // MARK: - Actions

    @objc private func runClicked() {
        if let command = commandField.stringValue.nilIfEmpty {
            executeCommand(command)
        }
    }

    @objc private func stopClicked() {
        currentProcess?.terminate()
    }

    @objc private func clearClicked() {
        clearOutput()
    }

    func clearOutput() {
        outputTextView.textStorage?.setAttributedString(NSAttributedString(string: ""))
    }

    // MARK: - Link Handling (NSTextViewDelegate)

    func textView(_ textView: NSTextView, clickedOnLink link: Any, at charIndex: Int) -> Bool {
        guard let urlString = link as? String else { return false }

        if urlString.hasPrefix("swisp://openfile") {
            // Parse the custom URL and open in VS Code
            if let components = URLComponents(string: urlString),
               let path = components.queryItems?.first(where: { $0.name == "path" })?.value,
               let line = components.queryItems?.first(where: { $0.name == "line" })?.value {
                let col = components.queryItems?.first(where: { $0.name == "col" })?.value ?? "0"
                // Open in VS Code: code --goto file:line:col
                let cmd = "code --goto \"\(path):\(line):\(col)\""
                DispatchQueue.global().async {
                    _ = try? ShellProcess.run(command: cmd)
                }
            }
            return true
        } else if urlString.hasPrefix("swisp://reveal") {
            if let components = URLComponents(string: urlString),
               let path = components.queryItems?.first(where: { $0.name == "path" })?.value {
                NSWorkspace.shared.selectFile(path, inFileViewerRootedAtPath: "")
            }
            return true
        } else if urlString.hasPrefix("http://") || urlString.hasPrefix("https://") {
            if let url = URL(string: urlString) {
                NSWorkspace.shared.open(url)
            }
            return true
        }

        return false
    }
}

// MARK: - String Extension

private extension String {
    var nilIfEmpty: String? {
        isEmpty ? nil : self
    }
}
