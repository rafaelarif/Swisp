import XCTest
@testable import SwispCore

final class PatternDetectorTests: XCTestCase {

    // MARK: - Compiler Errors

    func testSwiftCompilerError() {
        let text = "/Users/dev/project/main.swift:42:10: error: use of unresolved identifier 'foo'"
        let patterns = PatternDetector.detect(in: text)
        XCTAssertEqual(patterns.count, 1)
        guard case .openFileAtLine(let path, let line, let col, let msg) = patterns[0].action else {
            XCTFail("Expected openFileAtLine action"); return
        }
        XCTAssertEqual(path, "/Users/dev/project/main.swift")
        XCTAssertEqual(line, 42)
        XCTAssertEqual(col, 10)
        XCTAssertEqual(msg, "use of unresolved identifier 'foo'")
    }

    func testCompilerWarning() {
        let text = "/path/to/file.swift:10:5: warning: variable unused"
        let patterns = PatternDetector.detect(in: text)
        XCTAssertEqual(patterns.count, 1)
        guard case .openFileAtLine(_, _, _, let msg) = patterns[0].action else {
            XCTFail("Expected openFileAtLine action"); return
        }
        XCTAssertEqual(msg, "variable unused")
    }

    func testCompilerNote() {
        let text = "/path/to/file.swift:10:5: note: declared here"
        let patterns = PatternDetector.detect(in: text)
        XCTAssertEqual(patterns.count, 1)
    }

    func testCCompilerError() {
        let text = "/src/main.c:15:3: error: implicit declaration of function"
        let patterns = PatternDetector.detect(in: text)
        XCTAssertEqual(patterns.count, 1)
    }

    func testMultipleCompilerErrors() {
        let text = """
        /path/a.swift:1:1: error: first error
        /path/b.swift:2:2: warning: some warning
        """
        let patterns = PatternDetector.detect(in: text)
        XCTAssertGreaterThanOrEqual(patterns.count, 2)
    }

    // MARK: - JSON Detection

    func testSimpleJSONObject() {
        let text = """
        Some output
        {"name": "test", "value": 42}
        More output
        """
        let patterns = PatternDetector.detectJSON(in: text)
        XCTAssertEqual(patterns.count, 1)
        guard case .prettyPrintJSON(let json) = patterns[0].action else {
            XCTFail("Expected prettyPrintJSON action"); return
        }
        XCTAssertTrue(json.contains("\"name\""))
        XCTAssertTrue(json.contains("\"test\""))
    }

    func testJSONArray() {
        let text = "[1, 2, 3]"
        let patterns = PatternDetector.detectJSON(in: text)
        XCTAssertEqual(patterns.count, 1)
    }

    func testInvalidJSON() {
        let text = "{not valid json"
        let patterns = PatternDetector.detectJSON(in: text)
        XCTAssertEqual(patterns.count, 0)
    }

    // MARK: - URL Detection

    func testHTTPURL() {
        let text = "Visit https://github.com/apple/swift for more"
        let patterns = PatternDetector.detectURLs(in: text)
        XCTAssertEqual(patterns.count, 1)
        guard case .openURL(let url) = patterns[0].action else {
            XCTFail("Expected openURL action"); return
        }
        XCTAssertEqual(url, "https://github.com/apple/swift")
    }

    func testHTTPURLWithPath() {
        let text = "See http://example.com/path/to/page?q=hello"
        let patterns = PatternDetector.detectURLs(in: text)
        XCTAssertEqual(patterns.count, 1)
    }

    func testMultipleURLs() {
        let text = "Visit https://a.com and https://b.com"
        let patterns = PatternDetector.detectURLs(in: text)
        XCTAssertEqual(patterns.count, 2)
    }

    func testNoURLs() {
        let text = "No URLs here, just text."
        let patterns = PatternDetector.detectURLs(in: text)
        XCTAssertEqual(patterns.count, 0)
    }

    // MARK: - File Path Detection

    func testAbsoluteFilePath() {
        let text = "See /Users/dev/project/main.swift for details"
        let patterns = PatternDetector.detectFilePaths(in: text)
        XCTAssertGreaterThanOrEqual(patterns.count, 1)
        guard case .revealInFinder(let path) = patterns[0].action else {
            XCTFail("Expected revealInFinder action"); return
        }
        XCTAssertEqual(path, "/Users/dev/project/main.swift")
    }

    // MARK: - Combined Detection

    func testCombinedOutput() {
        let text = """
        /src/main.swift:10:5: error: something broke
        Visit https://docs.swift.org for help
        """
        let patterns = PatternDetector.detect(in: text)
        XCTAssertGreaterThanOrEqual(patterns.count, 2)
    }

    // MARK: - Overlap Removal

    func testOverlappingPatternsResolved() {
        // A compiler error line contains a file path — compiler error should win
        let text = "/Users/dev/main.swift:42:10: error: oops"
        let patterns = PatternDetector.detect(in: text)
        // Should not have duplicate patterns for the same range
        let locations = patterns.map { $0.nsRange.location }
        let unique = Set(locations)
        XCTAssertEqual(locations.count, unique.count, "No overlapping patterns should remain")
    }
}
