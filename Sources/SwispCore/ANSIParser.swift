import Foundation

// MARK: - ANSI Color Representation

/// Represents a color parsed from an ANSI escape sequence.
/// Supports named 4-bit colors, 256-color palette, and 24-bit true color.
public enum ANSIColor: Equatable, Sendable, CustomStringConvertible {
    /// Standard 4-bit ANSI colors (0-7 normal, 8-15 bright)
    case named(ANSINamedColor)
    /// 256-color palette index (0-255)
    case palette(UInt8)
    /// 24-bit true color
    case rgb(UInt8, UInt8, UInt8)

    public var description: String {
        switch self {
        case .named(let c): return c.rawValue
        case .palette(let i): return "palette(\(i))"
        case .rgb(let r, let g, let b): return "rgb(\(r),\(g),\(b))"
        }
    }
}

/// The 16 standard ANSI named colors.
public enum ANSINamedColor: String, Equatable, Sendable, CaseIterable {
    case black, red, green, yellow, blue, magenta, cyan, white
    case brightBlack, brightRed, brightGreen, brightYellow
    case brightBlue, brightMagenta, brightCyan, brightWhite
}

// MARK: - ANSI Style

/// Describes the visual style (colors + text attributes) active at a given point
/// in the ANSI-parsed output.
public struct ANSIStyle: Equatable, Sendable {
    public var foreground: ANSIColor?
    public var background: ANSIColor?
    public var bold: Bool
    public var italic: Bool
    public var underline: Bool

    public init(
        foreground: ANSIColor? = nil,
        background: ANSIColor? = nil,
        bold: Bool = false,
        italic: Bool = false,
        underline: Bool = false
    ) {
        self.foreground = foreground
        self.background = background
        self.bold = bold
        self.italic = italic
        self.underline = underline
    }

    /// The default (reset) style — no colors, no attributes.
    public static let reset = ANSIStyle()
}

// MARK: - ANSI Segment

/// A contiguous run of text sharing the same ANSI style.
public struct ANSISegment: Equatable, Sendable {
    public let text: String
    public let style: ANSIStyle

    public init(text: String, style: ANSIStyle) {
        self.text = text
        self.style = style
    }
}

// MARK: - ANSI Parser

/// Parses raw terminal output containing ANSI SGR escape sequences into
/// an array of styled `ANSISegment` values.
///
/// Supported sequences:
/// - Standard colors: 30-37 (fg), 40-47 (bg)
/// - Bright colors: 90-97 (fg), 100-107 (bg)
/// - 256-color: 38;5;N (fg), 48;5;N (bg)
/// - True color: 38;2;R;G;B (fg), 48;2;R;G;B (bg)
/// - Bold (1), Italic (3), Underline (4)
/// - Reset (0) and individual attribute resets (22, 23, 24, 39, 49)
public struct ANSIParser {

    // Regex matching ANSI CSI SGR sequences: ESC [ <params> m
    // Also handles ESC [ m (empty params = reset)
    private static let escapePattern: String = "\u{1B}\\[([0-9;]*)m"

    /// Parse a raw string containing ANSI escape codes into styled segments.
    ///
    /// - Parameter raw: The raw terminal output string.
    /// - Returns: An array of `ANSISegment` values. Empty segments (with no text)
    ///   are omitted.
    public static func parse(_ raw: String) -> [ANSISegment] {
        guard let regex = try? NSRegularExpression(pattern: escapePattern) else {
            // If the regex fails to compile (should never happen), return raw text
            return [ANSISegment(text: raw, style: .reset)]
        }

        let nsRange = NSRange(raw.startIndex..., in: raw)
        let matches = regex.matches(in: raw, range: nsRange)

        var segments: [ANSISegment] = []
        var currentStyle = ANSIStyle.reset
        var lastIndex = raw.startIndex

        for match in matches {
            guard let fullRange = Range(match.range, in: raw),
                  let paramsRange = Range(match.range(at: 1), in: raw)
            else { continue }

            // Capture text before this escape sequence
            let textBefore = String(raw[lastIndex..<fullRange.lowerBound])
            if !textBefore.isEmpty {
                segments.append(ANSISegment(text: textBefore, style: currentStyle))
            }

            // Parse the SGR parameters
            let paramsString = String(raw[paramsRange])
            currentStyle = applySGRParams(paramsString, to: currentStyle)

            lastIndex = fullRange.upperBound
        }

        // Capture any remaining text after the last escape
        let remaining = String(raw[lastIndex...])
        if !remaining.isEmpty {
            segments.append(ANSISegment(text: remaining, style: currentStyle))
        }

        return segments
    }

    // MARK: - SGR Parameter Interpretation

    /// Apply a semicolon-separated SGR parameter string to the current style.
    ///
    /// Handles compound sequences like "1;31" (bold + red foreground)
    /// as well as extended color sequences like "38;5;208" or "38;2;255;105;180".
    internal static func applySGRParams(_ params: String, to style: ANSIStyle) -> ANSIStyle {
        var result = style

        // Empty params string means reset (ESC[m is equivalent to ESC[0m)
        if params.isEmpty {
            return .reset
        }

        let codes = params.split(separator: ";").compactMap { Int($0) }
        var i = 0

        while i < codes.count {
            let code = codes[i]

            switch code {
            // --- Reset ---
            case 0:
                result = .reset

            // --- Text attributes ---
            case 1:
                result.bold = true
            case 3:
                result.italic = true
            case 4:
                result.underline = true

            // --- Attribute resets ---
            case 22:
                result.bold = false
            case 23:
                result.italic = false
            case 24:
                result.underline = false

            // --- Standard foreground colors (30-37) ---
            case 30...37:
                result.foreground = .named(standardColor(code - 30))

            // --- Default foreground ---
            case 39:
                result.foreground = nil

            // --- Standard background colors (40-47) ---
            case 40...47:
                result.background = .named(standardColor(code - 40))

            // --- Default background ---
            case 49:
                result.background = nil

            // --- Bright foreground colors (90-97) ---
            case 90...97:
                result.foreground = .named(brightColor(code - 90))

            // --- Bright background colors (100-107) ---
            case 100...107:
                result.background = .named(brightColor(code - 100))

            // --- Extended foreground color (38;5;N or 38;2;R;G;B) ---
            case 38:
                if i + 1 < codes.count {
                    if codes[i + 1] == 5 && i + 2 < codes.count {
                        // 256-color mode
                        result.foreground = .palette(UInt8(clamping: codes[i + 2]))
                        i += 2
                    } else if codes[i + 1] == 2 && i + 4 < codes.count {
                        // True color mode
                        result.foreground = .rgb(
                            UInt8(clamping: codes[i + 2]),
                            UInt8(clamping: codes[i + 3]),
                            UInt8(clamping: codes[i + 4])
                        )
                        i += 4
                    }
                }

            // --- Extended background color (48;5;N or 48;2;R;G;B) ---
            case 48:
                if i + 1 < codes.count {
                    if codes[i + 1] == 5 && i + 2 < codes.count {
                        // 256-color mode
                        result.background = .palette(UInt8(clamping: codes[i + 2]))
                        i += 2
                    } else if codes[i + 1] == 2 && i + 4 < codes.count {
                        // True color mode
                        result.background = .rgb(
                            UInt8(clamping: codes[i + 2]),
                            UInt8(clamping: codes[i + 3]),
                            UInt8(clamping: codes[i + 4])
                        )
                        i += 4
                    }
                }

            default:
                break // Ignore unrecognized codes
            }

            i += 1
        }

        return result
    }

    // MARK: - Color Lookup

    /// Map a 0-7 index to a standard (non-bright) named ANSI color.
    private static func standardColor(_ index: Int) -> ANSINamedColor {
        switch index {
        case 0: return .black
        case 1: return .red
        case 2: return .green
        case 3: return .yellow
        case 4: return .blue
        case 5: return .magenta
        case 6: return .cyan
        case 7: return .white
        default: return .white
        }
    }

    /// Map a 0-7 index to a bright named ANSI color.
    private static func brightColor(_ index: Int) -> ANSINamedColor {
        switch index {
        case 0: return .brightBlack
        case 1: return .brightRed
        case 2: return .brightGreen
        case 3: return .brightYellow
        case 4: return .brightBlue
        case 5: return .brightMagenta
        case 6: return .brightCyan
        case 7: return .brightWhite
        default: return .brightWhite
        }
    }
}
