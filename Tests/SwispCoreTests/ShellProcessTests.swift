import XCTest
@testable import SwispCore

final class ShellProcessTests: XCTestCase {

    func testEchoCommand() throws {
        let result = try ShellProcess.run(command: "echo 'Hello Swisp'")
        XCTAssertEqual(result.stdout.trimmingCharacters(in: .whitespacesAndNewlines), "Hello Swisp")
        XCTAssertEqual(result.exitCode, 0)
    }

    func testStderrCapture() throws {
        let result = try ShellProcess.run(command: "echo 'error msg' >&2")
        XCTAssertTrue(result.stderr.contains("error msg"))
        XCTAssertEqual(result.exitCode, 0)
    }

    func testNonZeroExitCode() throws {
        let result = try ShellProcess.run(command: "exit 42")
        XCTAssertEqual(result.exitCode, 42)
    }

    func testMultilineOutput() throws {
        let result = try ShellProcess.run(command: "echo 'line1'; echo 'line2'; echo 'line3'")
        let lines = result.stdout.components(separatedBy: .newlines).filter { !$0.isEmpty }
        XCTAssertEqual(lines.count, 3)
        XCTAssertEqual(lines[0], "line1")
        XCTAssertEqual(lines[1], "line2")
        XCTAssertEqual(lines[2], "line3")
    }

    func testEnvironmentVariable() throws {
        let result = try ShellProcess.run(
            command: "echo $MY_TEST_VAR",
            environment: ["MY_TEST_VAR": "hello123"]
        )
        XCTAssertTrue(result.stdout.contains("hello123"))
    }

    func testAsyncCallbacks() throws {
        let process = ShellProcess(command: "echo 'async test'")

        let expectation = XCTestExpectation(description: "Process should terminate")
        var receivedOutput = ""

        process.onStdout = { data in
            if let text = String(data: data, encoding: .utf8) {
                receivedOutput += text
            }
        }

        process.onTermination = { exitCode in
            XCTAssertEqual(exitCode, 0)
            expectation.fulfill()
        }

        try process.start()
        wait(for: [expectation], timeout: 5)
        XCTAssertTrue(receivedOutput.contains("async test"))
    }

    func testIsRunningProperty() throws {
        let process = ShellProcess(command: "sleep 2")
        XCTAssertFalse(process.isRunning)

        let startedExpectation = XCTestExpectation(description: "Process started")
        let doneExpectation = XCTestExpectation(description: "Process done")

        process.onStdout = { _ in }
        process.onTermination = { _ in
            doneExpectation.fulfill()
        }

        try process.start()

        // Brief delay to let it start
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            XCTAssertTrue(process.isRunning)
            process.terminate()
            startedExpectation.fulfill()
        }

        wait(for: [startedExpectation, doneExpectation], timeout: 5)
        XCTAssertFalse(process.isRunning)
    }

    func testEmptyCommand() throws {
        let result = try ShellProcess.run(command: "true")
        XCTAssertEqual(result.exitCode, 0)
        XCTAssertTrue(result.stdout.isEmpty || result.stdout.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
    }
}
