import XCTest
@testable import SwispCore

final class ANSIParserTests: XCTestCase {

    // MARK: - Plain Text (No Escapes)

    func testPlainText() {
        let segments = ANSIParser.parse("Hello world")
        XCTAssertEqual(segments.count, 1)
        XCTAssertEqual(segments[0].text, "Hello world")
        XCTAssertEqual(segments[0].style, .reset)
    }

    func testEmptyString() {
        let segments = ANSIParser.parse("")
        XCTAssertEqual(segments.count, 0)
    }

    // MARK: - Single Color

    func testRedForeground() {
        let segments = ANSIParser.parse("\u{1B}[31mRed text\u{1B}[0m")
        XCTAssertEqual(segments.count, 1)
        XCTAssertEqual(segments[0].text, "Red text")
        XCTAssertEqual(segments[0].style.foreground, .named(.red))
        XCTAssertNil(segments[0].style.background)
        XCTAssertFalse(segments[0].style.bold)
    }

    func testGreenForeground() {
        let segments = ANSIParser.parse("\u{1B}[32mGreen\u{1B}[0m")
        XCTAssertEqual(segments.count, 1)
        XCTAssertEqual(segments[0].text, "Green")
        XCTAssertEqual(segments[0].style.foreground, .named(.green))
    }

    func testBlueForeground() {
        let segments = ANSIParser.parse("\u{1B}[34mBlue\u{1B}[0m")
        XCTAssertEqual(segments[0].style.foreground, .named(.blue))
    }

    // MARK: - Background Colors

    func testGreenBackground() {
        let segments = ANSIParser.parse("\u{1B}[42mGreen bg\u{1B}[0m")
        XCTAssertEqual(segments.count, 1)
        XCTAssertEqual(segments[0].text, "Green bg")
        XCTAssertEqual(segments[0].style.background, .named(.green))
        XCTAssertNil(segments[0].style.foreground)
    }

    func testRedBackground() {
        let segments = ANSIParser.parse("\u{1B}[41mRed bg\u{1B}[0m")
        XCTAssertEqual(segments[0].style.background, .named(.red))
    }

    // MARK: - Bold, Italic, Underline

    func testBold() {
        let segments = ANSIParser.parse("\u{1B}[1mBold\u{1B}[0m")
        XCTAssertEqual(segments.count, 1)
        XCTAssertTrue(segments[0].style.bold)
        XCTAssertFalse(segments[0].style.italic)
        XCTAssertFalse(segments[0].style.underline)
    }

    func testItalic() {
        let segments = ANSIParser.parse("\u{1B}[3mItalic\u{1B}[0m")
        XCTAssertTrue(segments[0].style.italic)
        XCTAssertFalse(segments[0].style.bold)
    }

    func testUnderline() {
        let segments = ANSIParser.parse("\u{1B}[4mUnderline\u{1B}[0m")
        XCTAssertTrue(segments[0].style.underline)
    }

    func testItalicAndUnderline() {
        let segments = ANSIParser.parse("\u{1B}[3;4mStyled\u{1B}[0m")
        XCTAssertEqual(segments.count, 1)
        XCTAssertEqual(segments[0].text, "Styled")
        XCTAssertTrue(segments[0].style.italic)
        XCTAssertTrue(segments[0].style.underline)
        XCTAssertFalse(segments[0].style.bold)
    }

    // MARK: - Bold + Color

    func testBoldBlue() {
        let segments = ANSIParser.parse("\u{1B}[1;34mBold blue\u{1B}[0m")
        XCTAssertEqual(segments.count, 1)
        XCTAssertEqual(segments[0].text, "Bold blue")
        XCTAssertTrue(segments[0].style.bold)
        XCTAssertEqual(segments[0].style.foreground, .named(.blue))
    }

    func testBoldRedBackground() {
        let segments = ANSIParser.parse("\u{1B}[1;41mBold red bg\u{1B}[0m")
        XCTAssertTrue(segments[0].style.bold)
        XCTAssertEqual(segments[0].style.background, .named(.red))
    }

    // MARK: - Bright Colors

    func testBrightRed() {
        let segments = ANSIParser.parse("\u{1B}[91mBright red\u{1B}[0m")
        XCTAssertEqual(segments[0].style.foreground, .named(.brightRed))
    }

    func testBrightCyanBackground() {
        let segments = ANSIParser.parse("\u{1B}[106mBright cyan bg\u{1B}[0m")
        XCTAssertEqual(segments[0].style.background, .named(.brightCyan))
    }

    func testBrightYellow() {
        let segments = ANSIParser.parse("\u{1B}[93mBright yellow\u{1B}[0m")
        XCTAssertEqual(segments[0].style.foreground, .named(.brightYellow))
    }

    // MARK: - 256-Color Mode

    func testPalette256Foreground() {
        let segments = ANSIParser.parse("\u{1B}[38;5;208mOrange\u{1B}[0m")
        XCTAssertEqual(segments.count, 1)
        XCTAssertEqual(segments[0].text, "Orange")
        XCTAssertEqual(segments[0].style.foreground, .palette(208))
    }

    func testPalette256Background() {
        let segments = ANSIParser.parse("\u{1B}[48;5;21mBlue bg\u{1B}[0m")
        XCTAssertEqual(segments[0].style.background, .palette(21))
    }

    func testPalette256Zero() {
        let segments = ANSIParser.parse("\u{1B}[38;5;0mBlack\u{1B}[0m")
        XCTAssertEqual(segments[0].style.foreground, .palette(0))
    }

    func testPalette256Max() {
        let segments = ANSIParser.parse("\u{1B}[38;5;255mWhite\u{1B}[0m")
        XCTAssertEqual(segments[0].style.foreground, .palette(255))
    }

    // MARK: - True Color (24-bit)

    func testTrueColorForeground() {
        let segments = ANSIParser.parse("\u{1B}[38;2;255;105;180mPink\u{1B}[0m")
        XCTAssertEqual(segments.count, 1)
        XCTAssertEqual(segments[0].text, "Pink")
        XCTAssertEqual(segments[0].style.foreground, .rgb(255, 105, 180))
    }

    func testTrueColorBackground() {
        let segments = ANSIParser.parse("\u{1B}[48;2;0;128;255mBlue bg\u{1B}[0m")
        XCTAssertEqual(segments[0].style.background, .rgb(0, 128, 255))
    }

    func testTrueColorBlack() {
        let segments = ANSIParser.parse("\u{1B}[38;2;0;0;0mBlack\u{1B}[0m")
        XCTAssertEqual(segments[0].style.foreground, .rgb(0, 0, 0))
    }

    func testTrueColorWhite() {
        let segments = ANSIParser.parse("\u{1B}[38;2;255;255;255mWhite\u{1B}[0m")
        XCTAssertEqual(segments[0].style.foreground, .rgb(255, 255, 255))
    }

    // MARK: - Reset Behavior

    func testResetMidStream() {
        let segments = ANSIParser.parse("\u{1B}[31mRed\u{1B}[0mNormal")
        XCTAssertEqual(segments.count, 2)
        XCTAssertEqual(segments[0].text, "Red")
        XCTAssertEqual(segments[0].style.foreground, .named(.red))
        XCTAssertEqual(segments[1].text, "Normal")
        XCTAssertEqual(segments[1].style, .reset)
    }

    func testEmptyEscapeIsReset() {
        // ESC[m is equivalent to ESC[0m (reset)
        let segments = ANSIParser.parse("\u{1B}[31mRed\u{1B}[mNormal")
        XCTAssertEqual(segments.count, 2)
        XCTAssertEqual(segments[0].text, "Red")
        XCTAssertEqual(segments[0].style.foreground, .named(.red))
        XCTAssertEqual(segments[1].text, "Normal")
        XCTAssertEqual(segments[1].style, .reset)
    }

    // MARK: - Nested Styles

    func testNestedBoldAndRed() {
        let segments = ANSIParser.parse("\u{1B}[1m\u{1B}[31mBold red\u{1B}[0m")
        XCTAssertEqual(segments.count, 1)
        XCTAssertEqual(segments[0].text, "Bold red")
        XCTAssertTrue(segments[0].style.bold)
        XCTAssertEqual(segments[0].style.foreground, .named(.red))
    }

    func testColorChangeMidText() {
        // Red then green, no reset between — style should stack
        let segments = ANSIParser.parse("\u{1B}[31mRed \u{1B}[32mGreen\u{1B}[0m")
        XCTAssertEqual(segments.count, 2)
        XCTAssertEqual(segments[0].text, "Red ")
        XCTAssertEqual(segments[0].style.foreground, .named(.red))
        XCTAssertEqual(segments[1].text, "Green")
        XCTAssertEqual(segments[1].style.foreground, .named(.green))
    }

    // MARK: - Edge Cases

    func testNoTextBetweenEscapes() {
        let segments = ANSIParser.parse("\u{1B}[31m\u{1B}[0m")
        XCTAssertEqual(segments.count, 0, "Should produce no visible segments when there's no text between escapes")
    }

    func testMixedContentPlainAndANSI() {
        let segments = ANSIParser.parse("Start \u{1B}[33myellow\u{1B}[0m end")
        XCTAssertEqual(segments.count, 3)
        XCTAssertEqual(segments[0].text, "Start ")
        XCTAssertEqual(segments[0].style, .reset)
        XCTAssertEqual(segments[1].text, "yellow")
        XCTAssertEqual(segments[1].style.foreground, .named(.yellow))
        XCTAssertEqual(segments[2].text, " end")
        XCTAssertEqual(segments[2].style, .reset)
    }

    func testMultipleColorsInSequence() {
        let input = "\u{1B}[31mRed\u{1B}[32mGreen\u{1B}[34mBlue\u{1B}[0m"
        let segments = ANSIParser.parse(input)
        XCTAssertEqual(segments.count, 3)
        XCTAssertEqual(segments[0].style.foreground, .named(.red))
        XCTAssertEqual(segments[1].style.foreground, .named(.green))
        XCTAssertEqual(segments[2].style.foreground, .named(.blue))
    }

    func testAllStandardForegroundColors() {
        let colors: [(Int, ANSINamedColor)] = [
            (30, .black), (31, .red), (32, .green), (33, .yellow),
            (34, .blue), (35, .magenta), (36, .cyan), (37, .white),
        ]
        for (code, expected) in colors {
            let segments = ANSIParser.parse("\u{1B}[\(code)mtext\u{1B}[0m")
            XCTAssertEqual(segments[0].style.foreground, .named(expected),
                           "Failed for color code \(code)")
        }
    }

    func testAllStandardBackgroundColors() {
        let colors: [(Int, ANSINamedColor)] = [
            (40, .black), (41, .red), (42, .green), (43, .yellow),
            (44, .blue), (45, .magenta), (46, .cyan), (47, .white),
        ]
        for (code, expected) in colors {
            let segments = ANSIParser.parse("\u{1B}[\(code)mtext\u{1B}[0m")
            XCTAssertEqual(segments[0].style.background, .named(expected),
                           "Failed for background code \(code)")
        }
    }

    // MARK: - Individual Attribute Resets

    func testBoldResetCode22() {
        let segments = ANSIParser.parse("\u{1B}[1mBold\u{1B}[22mNormal\u{1B}[0m")
        XCTAssertEqual(segments.count, 2)
        XCTAssertTrue(segments[0].style.bold)
        XCTAssertFalse(segments[1].style.bold)
    }

    func testItalicResetCode23() {
        let segments = ANSIParser.parse("\u{1B}[3mItalic\u{1B}[23mNormal\u{1B}[0m")
        XCTAssertTrue(segments[0].style.italic)
        XCTAssertFalse(segments[1].style.italic)
    }

    func testUnderlineResetCode24() {
        let segments = ANSIParser.parse("\u{1B}[4mUnder\u{1B}[24mNormal\u{1B}[0m")
        XCTAssertTrue(segments[0].style.underline)
        XCTAssertFalse(segments[1].style.underline)
    }

    func testForegroundResetCode39() {
        let segments = ANSIParser.parse("\u{1B}[31mRed\u{1B}[39mDefault\u{1B}[0m")
        XCTAssertEqual(segments[0].style.foreground, .named(.red))
        XCTAssertNil(segments[1].style.foreground)
    }

    func testBackgroundResetCode49() {
        let segments = ANSIParser.parse("\u{1B}[42mGreen\u{1B}[49mDefault\u{1B}[0m")
        XCTAssertEqual(segments[0].style.background, .named(.green))
        XCTAssertNil(segments[1].style.background)
    }

    // MARK: - Complex Compound Sequences

    func testForegroundAndBackground() {
        let segments = ANSIParser.parse("\u{1B}[31;42mRed on green\u{1B}[0m")
        XCTAssertEqual(segments[0].style.foreground, .named(.red))
        XCTAssertEqual(segments[0].style.background, .named(.green))
    }

    func testBoldItalicUnderlineColor() {
        let segments = ANSIParser.parse("\u{1B}[1;3;4;36mFancy\u{1B}[0m")
        XCTAssertTrue(segments[0].style.bold)
        XCTAssertTrue(segments[0].style.italic)
        XCTAssertTrue(segments[0].style.underline)
        XCTAssertEqual(segments[0].style.foreground, .named(.cyan))
    }

    // MARK: - Trailing Text Without Reset

    func testTrailingTextNoReset() {
        let segments = ANSIParser.parse("\u{1B}[33mYellow text")
        XCTAssertEqual(segments.count, 1)
        XCTAssertEqual(segments[0].text, "Yellow text")
        XCTAssertEqual(segments[0].style.foreground, .named(.yellow))
    }

    // MARK: - Multiline

    func testMultilineOutput() {
        let input = "\u{1B}[31mError: something\u{1B}[0m\n\u{1B}[33mWarning: another\u{1B}[0m"
        let segments = ANSIParser.parse(input)
        XCTAssertEqual(segments.count, 3) // red, newline, yellow
        XCTAssertTrue(segments[0].text.contains("Error"))
        XCTAssertTrue(segments[2].text.contains("Warning"))
    }

    // MARK: - applySGRParams Internal Tests

    func testApplySGRParamsReset() {
        let style = ANSIStyle(foreground: .named(.red), bold: true)
        let result = ANSIParser.applySGRParams("0", to: style)
        XCTAssertEqual(result, .reset)
    }

    func testApplySGRParamsEmptyIsReset() {
        let style = ANSIStyle(foreground: .named(.blue), italic: true)
        let result = ANSIParser.applySGRParams("", to: style)
        XCTAssertEqual(result, .reset)
    }

    func testApplySGRParamsCompound() {
        let result = ANSIParser.applySGRParams("1;31;42", to: .reset)
        XCTAssertTrue(result.bold)
        XCTAssertEqual(result.foreground, .named(.red))
        XCTAssertEqual(result.background, .named(.green))
    }

    func testApplySGRParams256Color() {
        let result = ANSIParser.applySGRParams("38;5;100", to: .reset)
        XCTAssertEqual(result.foreground, .palette(100))
    }

    func testApplySGRParamsTrueColor() {
        let result = ANSIParser.applySGRParams("38;2;10;20;30", to: .reset)
        XCTAssertEqual(result.foreground, .rgb(10, 20, 30))
    }
}
