import Foundation
import os

/// Albums' log on disk, albums.log in the App Group container. The app and
/// the share extension both write to it, so it has what each did, in the
/// order it happened. After something went wrong it is what to read, and it
/// is still there after either one has quit unexpectedly. Each line also goes
/// to the system log, where Albums logged before it had this file.
///
/// A line is stamped on the thread that writes it and goes to the file on a
/// serial queue of its own, so the main thread never waits for the disk. Each
/// line goes to the file as it comes, which keeps it if the process crashes.
/// The file is synchronized at most once a second, which keeps it if the
/// phone restarts too.
///
/// After its stamp, each line says which process wrote it, "app" or
/// "extension". The file is opened with O_APPEND, so each line goes at the
/// end even when the other process has written since, and neither process
/// writes over the other's lines.
///
/// Past 5 MB the file moves to albums.log.old and a new one starts. One old
/// file is kept.
///
/// This is Tuner's ios/App/LogFile.swift with what two processes sharing one
/// file need: the process after each stamp, O_APPEND, the App Group and
/// `flush()`. Ammy's Ammy/LogFile.swift is another copy. A fix to one may
/// belong in the others.
///
/// Log sharing (LogSharing.swift) gets every line that `write` takes, with
/// its private values taken out, once the person has said it may. The share
/// extension adds its lines to the same outbox, in the App Group container.
enum LogFile {
    private static let maxBytes: UInt64 = 5 * 1024 * 1024
    private static let queue = DispatchQueue(label: "com.local.albums.log", qos: .utility)
    /// Without an App Group, each process keeps a log of its own, in the
    /// folder `AppGroup.containerURL` falls back to.
    private static let url = AppGroup.containerURL.appending(path: "albums.log")
    private static let oldURL = url.appendingPathExtension("old")
    /// Which process wrote a line, after its stamp.
    private static let process = Bundle.main.bundleURL.pathExtension == "appex" ? "extension" : "app"
    private static let systemLog = Logger(subsystem: "com.local.albums", category: process)

    // These are used on `queue` only.
    private static let stamp = DateFormatter(fixedFormat: "yyyy-MM-dd HH:mm:ss.SSS")
    private static var file: FileHandle?
    private static var syncPending = false
    /// The lines that couldn't be written since the last one that could, and
    /// why the last of them couldn't.
    private static var lost = 0
    private static var lostError: NSError?

    /// One line, stamped with `date`. The first call of a run puts the run's
    /// first line in ahead of it. Log sharing gets the line too, with its
    /// private values taken out, so `message` is a `LogMessage`, which marks
    /// them (LogMessage.swift).
    static func write(_ message: LogMessage, at date: Date = .now) {
        _ = header
        enqueue(message.full, shared: LogSharing.isWriting ? message.shared : nil, at: date)
        systemLog.notice("\(message.full, privacy: .public)")
    }

    /// A line for this log alone, which log sharing never gets: what log
    /// sharing itself did, and what the person pressed on its page.
    static func writeUnshared(_ text: String, at date: Date = .now) {
        _ = header
        enqueue(text, at: date)
        systemLog.notice("\(text, privacy: .public)")
    }

    /// Returns once every line written before the call is in the file. Log
    /// sharing waits for it before it ends a background task. iOS may suspend
    /// the app as soon as that task ends, and a line still on the queue would
    /// then wait until the app runs again, or be lost if iOS ends the app
    /// first.
    static func waitUntilWritten() async {
        await withCheckedContinuation { continuation in
            queue.async { continuation.resume() }
        }
    }

    /// Writes each line of `new` that differs from the same line of `old`,
    /// after "[screen]". A screen calls this from `onChange(of:initial:)` with
    /// `initial: true`. Its first call gets the first value as both, and then
    /// every line goes in.
    static func writeChanges(from old: [LogMessage], to new: [LogMessage]) {
        let first = old == new
        for (index, line) in new.enumerated() where first || index >= old.count || line != old[index] {
            write("[screen] \(line)")
        }
    }

    /// Whole milliseconds since `start`, for a line that says how long
    /// something took.
    static func milliseconds(since start: ContinuousClock.Instant) -> Int {
        Int((ContinuousClock.now - start) / .milliseconds(1))
    }

    /// Returns once every line written so far is in the file and the file is
    /// synchronized. The share extension calls this before it closes, because
    /// iOS can suspend or end its process soon after. Never call it on `queue`.
    static func flush() {
        queue.sync {
            try? file?.synchronize()
        }
    }

    /// Copies albums.log and albums.log.old into the app's Documents folder,
    /// which the Files app shows under On My iPhone, because nothing on the
    /// phone can open the App Group container. The app calls this each time
    /// it goes to the background, so the copy is as new as that.
    static func copyToDocuments() {
        queue.async {
            try? file?.synchronize()
            let manager = FileManager.default
            for source in [url, oldURL] where manager.fileExists(atPath: source.path(percentEncoded: false)) {
                let target = URL.documentsDirectory.appending(path: source.lastPathComponent)
                do {
                    if manager.fileExists(atPath: target.path(percentEncoded: false)) {
                        try manager.removeItem(at: target)
                    }
                    try manager.copyItem(at: source, to: target)
                    write("[app] copied \(source.lastPathComponent, privacy: .public) to Documents")
                } catch {
                    write("[app] couldn't copy \(source.lastPathComponent, privacy: .public) to Documents. \(error)")
                }
            }
        }
    }

    /// The first line of every run says what is running. Its own stamp says
    /// when. Log sharing's outbox is put in step with the setting first, so
    /// it's there for the first line that goes to it.
    private static let header: Void = {
        LogSharing.apply()
        let info = Bundle.main.infoDictionary ?? [:]
        let version = info["CFBundleShortVersionString"] as? String ?? "unknown"
        let commit = info["GitCommit"] as? String ?? "local"
        let system = ProcessInfo.processInfo.operatingSystemVersionString
        let options = ProcessInfo.processInfo.arguments.dropFirst()
        let given = options.isEmpty ? "none" : options.joined(separator: " ")
        enqueue("==== Albums \(version), commit \(commit), \(process), \(timeZone()), iOS \(system), options: \(given)", at: .now)
    }()

    /// "UTC-06:00 America/Chicago". Tuner's log gives the offset the same way.
    private static func timeZone() -> String {
        DateFormatter(fixedFormat: "'UTC'xxx").string(from: .now) + " " + TimeZone.current.identifier
    }

    private static func enqueue(_ text: String, shared: String? = nil, at date: Date) {
        queue.async {
            let stamped = stamp.string(from: date) + "  " + process + "  "
            append(stamped + text + "\n")
            if let shared {
                LogSharing.add(stamped + shared)
            }
        }
    }

    /// On `queue` only.
    private static func append(_ line: String) {
        do {
            let handle = try file ?? openFile()
            file = handle
            if lost > 0, let lostError {
                try writeLost(lostError, to: handle)
            }
            try handle.write(contentsOf: Data(line.utf8))
            synchronizeSoon()
            // Full. The next line opens the file again, and openFile moves a
            // full one aside first.
            if try handle.offset() > maxBytes {
                closeFile()
            }
        } catch {
            // There is nowhere to report a log that can't be written. This
            // line is lost, and the next one tries the file again and says how
            // many were lost, as Issun's LogFileWriter.cs does.
            lost += 1
            lostError = error as NSError
            closeFile()
        }
    }

    /// The line that says how many lines before it couldn't be written, in
    /// the words of Issun's log, with the last one's reason. Log sharing gets
    /// the error's domain and code without its message, which can hold the
    /// path of the app's folder. On `queue` only.
    private static func writeLost(_ error: NSError, to handle: FileHandle) throws {
        let note = stamp.string(from: .now) + "  " + process + "  [log] \(lost == 1 ? "1 line" : "\(lost) lines") before this one couldn't be written to this file: "
        try handle.write(contentsOf: Data((note + error.localizedDescription + "\n").utf8))
        lost = 0
        if LogSharing.isWriting {
            LogSharing.add(note + "\(error.domain) \(error.code)")
        }
    }

    /// Synchronizes the file a second from now, unless that is already due.
    /// On `queue` only.
    private static func synchronizeSoon() {
        guard !syncPending else { return }
        syncPending = true
        queue.asyncAfter(deadline: .now() + 1) {
            syncPending = false
            try? file?.synchronize()
            // If the file was deleted or moved while open, later lines would
            // go where nobody can read them. Closing it here makes the next
            // line create the file again.
            if file != nil, !FileManager.default.fileExists(atPath: url.path(percentEncoded: false)) {
                closeFile()
            }
        }
    }

    /// Opens the file to add to, moving a full one aside first. With
    /// O_APPEND, every write goes at the end of the file, however far the
    /// other process has written.
    private static func openFile() throws -> FileHandle {
        let manager = FileManager.default
        let path = url.path(percentEncoded: false)
        let size = (try? manager.attributesOfItem(atPath: path))?[.size] as? NSNumber
        if let size, size.uint64Value > maxBytes {
            try? manager.removeItem(at: oldURL)
            try? manager.moveItem(at: url, to: oldURL)
        }
        // Without an App Group the file is in Application Support, which may
        // not exist yet.
        try manager.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let descriptor = open(path, O_WRONLY | O_APPEND | O_CREAT, 0o644)
        guard descriptor >= 0 else {
            throw CocoaError(.fileWriteUnknown)
        }
        return FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
    }

    private static func closeFile() {
        try? file?.close()
        file = nil
    }
}

extension DateFormatter {
    /// A formatter for one fixed format, such as a log's time stamps. A fixed
    /// format needs a fixed locale, or the phone's own settings, such as
    /// 12-hour time, can change it (Apple's Technical Q&A QA1480).
    convenience init(fixedFormat: String) {
        self.init()
        locale = Locale(identifier: "en_US_POSIX")
        dateFormat = fixedFormat
    }
}

extension LogSharing {
    /// Albums' part of log sharing. It says that it shares rather than
    /// asking, as Ammy does, and keeps a number for its copy. The outbox and
    /// the copy's number are in the App Group, so the share extension adds to
    /// the app's outbox under the same number. The text is the one in
    /// logs/NOTES.md in the site's repository.
    static let app = App(
        name: "Albums",
        address: "albums/ios",
        text: "Help improve Albums by sharing its log with the developer. The log says what Albums did and what went wrong. Albums takes out names, albums, addresses, and file locations first. You can change this later in Settings.",
        numbersItsCopy: true,
        folder: { AppGroup.containerURL },
        defaultsSuite: { AppGroup.identifier }
    )
}
