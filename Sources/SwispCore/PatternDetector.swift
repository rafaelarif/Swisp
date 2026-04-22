import Foundation

// MARK: - Pattern Action

/// An action triggered when a detected pattern is clicked.
public enum PatternAction: Equatable, Sendable {
    case openFileAtLine(path: String, line: Int, column: Int, message: String)
    case prettyPrintJSON(json: String)
    case openURL(url: String)
    case revealInFinder(path: String)
}

// MARK: - Detected Pattern

/// A pattern found in terminal output with its location and action.
public struct DetectedPattern: Equatable, Sendable {
    public let nsRange: NSRange
    public let matchedText: String
    public let action: PatternAction
    public let label: String

    public init(nsRange: NSRange, matchedText: String, action: PatternAction, label: String) {
        self.nsRange = nsRange
        self.matchedText = matchedText
        self.action = action
        self.label = label
    }
}

// MARK: - Pattern Detector

/// Scans text for compiler errors, JSON, URLs, and file paths.
public struct PatternDetector {

    private static let compilerErrorPattern =
        "(/[^:\\s]+\\.[a-zA-Z]+):(\\d+):(\\d+):\\s*(error|warning|note):\\s*(.+)"
    private static let urlPattern =
        "https?://[\\w\\-._~:/?#\\[\\]@!$&'()*+,;=%]+"
    private static let filePathPattern =
        "(?:^|\\s)(/(?:[\\w.\\-]+/)*[\\w.\\-]+\\.\\w+)(?:\\s|$|:)"

    public static func detect(in text: String) -> [DetectedPattern] {
        var patterns: [DetectedPattern] = []
        patterns.append(contentsOf: detectCompilerErrors(in: text))
        patterns.append(contentsOf: detectJSON(in: text))
        patterns.append(contentsOf: detectURLs(in: text))
        patterns.append(contentsOf: detectFilePaths(in: text))
        patterns.sort { $0.nsRange.location < $1.nsRange.location }
        return removeOverlaps(patterns)
    }

    public static func detectCompilerErrors(in text: String) -> [DetectedPattern] {
        guard let regex = try? NSRegularExpression(pattern: compilerErrorPattern, options: .anchorsMatchLines) else { return [] }
        let nsText = text as NSString
        let matches = regex.matches(in: text, range: NSRange(location: 0, length: nsText.length))
        return matches.compactMap { match -> DetectedPattern? in
            guard match.numberOfRanges >= 6,
                  let pathRange = Range(match.range(at: 1), in: text),
                  let lineRange = Range(match.range(at: 2), in: text),
                  let colRange = Range(match.range(at: 3), in: text),
                  let sevRange = Range(match.range(at: 4), in: text),
                  let msgRange = Range(match.range(at: 5), in: text)
            else { return nil }
            let path = String(text[pathRange])
            let line = Int(text[lineRange]) ?? 0
            let col = Int(text[colRange]) ?? 0
            let sev = String(text[sevRange])
            let msg = String(text[msgRange])
            return DetectedPattern(
                nsRange: match.range,
                matchedText: nsText.substring(with: match.range),
                action: .openFileAtLine(path: path, line: line, column: col, message: msg),
                label: "\(sev.capitalized): \(path):\(line):\(col)"
            )
        }
    }

    public static func detectJSON(in text: String) -> [DetectedPattern] {
        var patterns: [DetectedPattern] = []
        let lines = text.components(separatedBy: .newlines)
        var lineOffset = 0
        var i = 0
        while i < lines.count {
            let trimmed = lines[i].trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("{") || trimmed.hasPrefix("[") {
                var candidate = lines[i]
                if isValidJSON(candidate.trimmingCharacters(in: .whitespaces)) {
                    let len = (candidate as NSString).length
                    let prettyJSON = prettyPrint(candidate.trimmingCharacters(in: .whitespaces))
                    patterns.append(DetectedPattern(
                        nsRange: NSRange(location: lineOffset, length: len),
                        matchedText: candidate,
                        action: .prettyPrintJSON(json: prettyJSON),
                        label: "JSON Object"
                    ))
                } else {
                    for j in (i+1)..<min(i+100, lines.count) {
                        candidate += "\n" + lines[j]
                        if isValidJSON(candidate.trimmingCharacters(in: .whitespaces)) {
                            let len = (candidate as NSString).length
                            let prettyJSON = prettyPrint(candidate.trimmingCharacters(in: .whitespaces))
                            patterns.append(DetectedPattern(
                                nsRange: NSRange(location: lineOffset, length: len),
                                matchedText: candidate,
                                action: .prettyPrintJSON(json: prettyJSON),
                                label: "JSON Object"
                            ))
                            for k in i...j { lineOffset += (lines[k] as NSString).length + 1 }
                            i = j + 1
                            break
                        }
                    }
                    if i <= lines.count - 1 { /* fall through if not found */ }
                }
            }
            lineOffset += (lines[i] as NSString).length + 1
            i += 1
        }
        return patterns
    }

    public static func detectURLs(in text: String) -> [DetectedPattern] {
        guard let regex = try? NSRegularExpression(pattern: urlPattern) else { return [] }
        let nsText = text as NSString
        let matches = regex.matches(in: text, range: NSRange(location: 0, length: nsText.length))
        return matches.map { match in
            let matched = nsText.substring(with: match.range)
            return DetectedPattern(nsRange: match.range, matchedText: matched, action: .openURL(url: matched), label: "URL: \(matched)")
        }
    }

    public static func detectFilePaths(in text: String) -> [DetectedPattern] {
        guard let regex = try? NSRegularExpression(pattern: filePathPattern, options: .anchorsMatchLines) else { return [] }
        let nsText = text as NSString
        let matches = regex.matches(in: text, range: NSRange(location: 0, length: nsText.length))
        return matches.compactMap { match -> DetectedPattern? in
            guard match.numberOfRanges >= 2 else { return nil }
            let pathRange = match.range(at: 1)
            let path = nsText.substring(with: pathRange)
            return DetectedPattern(nsRange: pathRange, matchedText: path, action: .revealInFinder(path: path), label: "File: \(path)")
        }
    }

    private static func isValidJSON(_ string: String) -> Bool {
        guard let data = string.data(using: .utf8) else { return false }
        return (try? JSONSerialization.jsonObject(with: data)) != nil
    }

    private static func prettyPrint(_ string: String) -> String {
        guard let data = string.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data),
              let pretty = try? JSONSerialization.data(withJSONObject: obj, options: [.prettyPrinted, .sortedKeys]),
              let result = String(data: pretty, encoding: .utf8)
        else { return string }
        return result
    }

    private static func removeOverlaps(_ patterns: [DetectedPattern]) -> [DetectedPattern] {
        var result: [DetectedPattern] = []
        var lastEnd = 0
        for p in patterns {
            if p.nsRange.location >= lastEnd {
                result.append(p)
                lastEnd = p.nsRange.location + p.nsRange.length
            }
        }
        return result
    }
}
