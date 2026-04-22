import Foundation

/// A thin wrapper around `Foundation.Process` that spawns a shell command,
/// captures stdout/stderr via pipes, and provides async callbacks for output.
public final class ShellProcess {

    /// Called on a background thread whenever stdout data arrives.
    public var onStdout: ((Data) -> Void)?
    /// Called on a background thread whenever stderr data arrives.
    public var onStderr: ((Data) -> Void)?
    /// Called when the process terminates, with the exit code.
    public var onTermination: ((Int32) -> Void)?

    private let process = Process()
    private let stdoutPipe = Pipe()
    private let stderrPipe = Pipe()
    private let stdinPipe = Pipe()

    /// Create a new shell process.
    ///
    /// - Parameters:
    ///   - command: The shell command string to execute (passed to /bin/zsh -c).
    ///   - environment: Optional environment variables to merge with the current env.
    ///   - currentDirectory: Optional working directory for the process.
    public init(
        command: String,
        environment: [String: String]? = nil,
        currentDirectory: String? = nil
    ) {
        process.executableURL = URL(fileURLWithPath: "/bin/zsh")
        process.arguments = ["-l", "-c", command]

        var env = ProcessInfo.processInfo.environment
        if let extra = environment {
            env.merge(extra) { _, new in new }
        }
        process.environment = env

        if let dir = currentDirectory {
            process.currentDirectoryURL = URL(fileURLWithPath: dir)
        }

        process.standardOutput = stdoutPipe
        process.standardError = stderrPipe
        process.standardInput = stdinPipe
    }

    /// Whether the process is currently running.
    public var isRunning: Bool {
        return process.isRunning
    }

    /// Start the process and begin reading output.
    public func start() throws {
        // Set up readability handlers for async output
        stdoutPipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            if !data.isEmpty {
                self?.onStdout?(data)
            }
        }

        stderrPipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            if !data.isEmpty {
                self?.onStderr?(data)
            }
        }

        process.terminationHandler = { [weak self] proc in
            // Clean up handlers
            self?.stdoutPipe.fileHandleForReading.readabilityHandler = nil
            self?.stderrPipe.fileHandleForReading.readabilityHandler = nil
            self?.onTermination?(proc.terminationStatus)
        }

        try process.run()
    }

    /// Send input text to the process's stdin.
    public func sendInput(_ string: String) {
        guard let data = string.data(using: .utf8) else { return }
        stdinPipe.fileHandleForWriting.write(data)
    }

    /// Terminate the process.
    public func terminate() {
        if process.isRunning {
            process.terminate()
        }
    }

    /// Interrupt the process (SIGINT).
    public func interrupt() {
        if process.isRunning {
            process.interrupt()
        }
    }

    /// Run a command synchronously and return (stdout, stderr, exitCode).
    /// Useful for short commands where you want the result immediately.
    public static func run(
        command: String,
        environment: [String: String]? = nil,
        currentDirectory: String? = nil
    ) throws -> (stdout: String, stderr: String, exitCode: Int32) {
        let proc = ShellProcess(
            command: command,
            environment: environment,
            currentDirectory: currentDirectory
        )

        var stdoutData = Data()
        var stderrData = Data()
        let group = DispatchGroup()

        group.enter()
        proc.onStdout = { data in stdoutData.append(data) }
        proc.onStderr = { data in stderrData.append(data) }
        proc.onTermination = { _ in group.leave() }

        try proc.start()
        group.wait()

        let stdout = String(data: stdoutData, encoding: .utf8) ?? ""
        let stderr = String(data: stderrData, encoding: .utf8) ?? ""
        return (stdout, stderr, proc.process.terminationStatus)
    }
}
