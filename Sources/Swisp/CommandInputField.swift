import AppKit

/// A styled command input field with command history support.
/// Press Enter to submit, Up/Down arrows to navigate history.
class CommandInputField: NSTextField, NSTextFieldDelegate {

    /// Called when the user presses Enter with the current command text.
    var onSubmit: ((String) -> Void)?

    private var commandHistory: [String] = []
    private var historyIndex: Int = -1
    private var currentInput: String = ""

    override init(frame: NSRect) {
        super.init(frame: frame)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    private func setup() {
        self.delegate = self
        self.isBordered = false
        self.focusRingType = .none
        self.drawsBackground = true
        self.backgroundColor = NSColor(red: 0.1, green: 0.1, blue: 0.15, alpha: 1.0)
        self.textColor = NSColor(red: 0.9, green: 0.92, blue: 0.95, alpha: 1.0)
        self.font = NSFont.monospacedSystemFont(ofSize: 13, weight: .regular)
        self.placeholderAttributedString = NSAttributedString(
            string: "  ❯ Type a command and press Enter…",
            attributes: [
                .foregroundColor: NSColor(white: 0.35, alpha: 1.0),
                .font: NSFont.monospacedSystemFont(ofSize: 13, weight: .regular),
            ]
        )

        // Round the corners
        self.wantsLayer = true
        self.layer?.cornerRadius = 6
        self.layer?.borderWidth = 1
        self.layer?.borderColor = NSColor(white: 0.2, alpha: 1.0).cgColor
    }

    // MARK: - NSTextFieldDelegate

    func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
        if commandSelector == #selector(insertNewline(_:)) {
            let command = stringValue.trimmingCharacters(in: .whitespaces)
            if !command.isEmpty {
                commandHistory.append(command)
                historyIndex = commandHistory.count
                onSubmit?(command)
                stringValue = ""
            }
            return true
        }

        if commandSelector == #selector(moveUp(_:)) {
            navigateHistory(direction: -1)
            return true
        }

        if commandSelector == #selector(moveDown(_:)) {
            navigateHistory(direction: 1)
            return true
        }

        return false
    }

    // MARK: - History Navigation

    private func navigateHistory(direction: Int) {
        guard !commandHistory.isEmpty else { return }

        if historyIndex == commandHistory.count {
            currentInput = stringValue
        }

        historyIndex += direction

        if historyIndex < 0 {
            historyIndex = 0
        } else if historyIndex >= commandHistory.count {
            historyIndex = commandHistory.count
            stringValue = currentInput
            return
        }

        stringValue = commandHistory[historyIndex]
    }
}
