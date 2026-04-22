import AppKit
import SwispCore

/// Main window controller — hosts the terminal view and detail panel in a split view.
class MainWindowController: NSWindowController {

    private let terminalVC = TerminalViewController()
    private let detailTextView = NSTextView()
    private var splitView: NSSplitView!

    convenience init() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1200, height: 700),
            styleMask: [.titled, .closable, .resizable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Swisp — Developer Dashboard"
        window.center()
        window.appearance = NSAppearance(named: .darkAqua)
        window.titlebarAppearsTransparent = true
        window.backgroundColor = NSColor(red: 0.08, green: 0.08, blue: 0.12, alpha: 1.0)
        window.minSize = NSSize(width: 600, height: 400)

        self.init(window: window)
        setupUI()
    }

    private func setupUI() {
        guard let contentView = window?.contentView else { return }

        // Split view: terminal (left) + detail panel (right)
        splitView = NSSplitView()
        splitView.isVertical = true
        splitView.dividerStyle = .thin
        splitView.translatesAutoresizingMaskIntoConstraints = false

        // Terminal pane
        let terminalView = terminalVC.view
        terminalView.translatesAutoresizingMaskIntoConstraints = false

        // Detail panel (for JSON pretty-print, error context)
        let detailPanel = createDetailPanel()

        splitView.addArrangedSubview(terminalView)
        splitView.addArrangedSubview(detailPanel)

        contentView.addSubview(splitView)
        NSLayoutConstraint.activate([
            splitView.topAnchor.constraint(equalTo: contentView.topAnchor),
            splitView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
            splitView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            splitView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
        ])

        // Set initial split position
        splitView.setPosition(850, ofDividerAt: 0)

        // Connect terminal to detail panel
        terminalVC.onDetailContent = { [weak self] content in
            self?.showDetailContent(content)
        }
    }

    private func createDetailPanel() -> NSView {
        let container = NSView()
        container.translatesAutoresizingMaskIntoConstraints = false

        // Header
        let header = NSTextField(labelWithString: "Detail Panel")
        header.font = NSFont.systemFont(ofSize: 13, weight: .semibold)
        header.textColor = NSColor(white: 0.6, alpha: 1.0)
        header.translatesAutoresizingMaskIntoConstraints = false

        // Detail text view
        let scrollView = NSScrollView()
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.hasVerticalScroller = true
        scrollView.drawsBackground = false
        scrollView.borderType = .noBorder

        detailTextView.isEditable = false
        detailTextView.isSelectable = true
        detailTextView.backgroundColor = NSColor(red: 0.06, green: 0.06, blue: 0.09, alpha: 1.0)
        detailTextView.textColor = NSColor(red: 0.7, green: 0.85, blue: 0.7, alpha: 1.0)
        detailTextView.font = NSFont.monospacedSystemFont(ofSize: 12, weight: .regular)
        detailTextView.textContainerInset = NSSize(width: 12, height: 12)
        detailTextView.isAutomaticQuoteSubstitutionEnabled = false

        scrollView.documentView = detailTextView

        container.addSubview(header)
        container.addSubview(scrollView)

        NSLayoutConstraint.activate([
            header.topAnchor.constraint(equalTo: container.topAnchor, constant: 12),
            header.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 12),
            header.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -12),

            scrollView.topAnchor.constraint(equalTo: header.bottomAnchor, constant: 8),
            scrollView.bottomAnchor.constraint(equalTo: container.bottomAnchor),
            scrollView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: container.trailingAnchor),
        ])

        // Min width for detail panel
        container.widthAnchor.constraint(greaterThanOrEqualToConstant: 250).isActive = true

        return container
    }

    private func showDetailContent(_ content: String) {
        detailTextView.string = content
    }

    @objc func clearTerminal() {
        terminalVC.clearOutput()
    }
}
