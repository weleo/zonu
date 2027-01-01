// Passing the sync number on: its QR code, paper, the clipboard and the camera. In the library of mac/sync.swift, so none
// of this is loaded without sync. The number is never logged and never written to a file here, except to print it as a PDF
// in a test. All but `scan`'s own queue belongs to the main thread.
import AppKit
import AVFoundation
import CoreImage
import Synchronization
import Vision

private func string(_ p: UnsafePointer<UInt8>, _ n: Int) -> String { String(decoding: UnsafeBufferPointer(start: p, count: n), as: UTF8.self) }

/// The length of `text`, or 0 if there is no room for it.
private func give(_ text: String, _ out: UnsafeMutablePointer<UInt8>, _ room: Int) -> Int64 {
    let bytes = Array(text.utf8)
    guard bytes.count <= room else { return 0 }
    for (i, b) in bytes.enumerated() { out[i] = b }
    return Int64(bytes.count)
}

// ---- The code ----

/// The dark and light squares of a QR code, row by row, and how many are in a row.
private func squares(_ text: String) -> (Int, [Bool])? {
    guard let filter = CIFilter(name: "CIQRCodeGenerator") else { return nil }
    filter.setValue(Data(text.utf8), forKey: "inputMessage")
    // Q is as small as L and M for 28 characters, and stands more dirt and folds.
    filter.setValue("Q", forKey: "inputCorrectionLevel")
    guard let image = filter.outputImage else { return nil }
    // Apple leaves one light square around it. The view and the paper make their own margin.
    let n = Int(image.extent.width) - 2
    guard n > 0, image.extent.width == image.extent.height else { return nil }
    var pixels = [UInt8](repeating: 0, count: n * n * 4)
    CIContext(options: [.workingColorSpace: NSNull()]).render(image, toBitmap: &pixels, rowBytes: n * 4, bounds: image.extent.insetBy(dx: 1, dy: 1), format: .RGBA8, colorSpace: nil)
    return (n, (0..<n * n).map { pixels[$0 * 4] < 128 })
}

/// Writes 1 for each dark square and gives the number of squares in a row, or 0.
@c(sync_code) public func code(_ text: UnsafePointer<UInt8>, _ n: Int, _ out: UnsafeMutablePointer<UInt8>, _ room: Int) -> UInt32 {
    guard n >= 0, room >= 0, let (side, dark) = squares(string(text, n)), dark.count <= room else { return 0 }
    for (i, d) in dark.enumerated() { out[i] = d ? 1 : 0 }
    return UInt32(side)
}

private func codes(in image: CGImage) -> [String] {
    let request = VNDetectBarcodesRequest()
    request.symbologies = [.qr]
    try? VNImageRequestHandler(cgImage: image).perform([request])
    return (request.results ?? []).compactMap(\.payloadStringValue)
}

/// The pictures to look at in a file: itself, or the first pages of a PDF.
private func pictures(_ url: URL) -> [CGImage] {
    if let pdf = CGPDFDocument(url as CFURL) {
        return (1...max(1, min(pdf.numberOfPages, 4))).compactMap { n in
            guard let page = pdf.page(at: n) else { return nil }
            let box = page.getBoxRect(.cropBox), by = min(3, 3000 / max(box.width, box.height, 1))
            let (w, h) = (Int(box.width * by), Int(box.height * by))
            guard w > 0, h > 0, let to = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                                                   bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return nil }
            to.setFillColor(.white)
            to.fill(CGRect(x: 0, y: 0, width: w, height: h))
            to.scaleBy(x: by, y: by)
            to.translateBy(x: -box.minX, y: -box.minY)
            to.drawPDFPage(page)
            return to.makeImage()
        }
    }
    guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return [] }
    let small = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: 4000, kCGImageSourceCreateThumbnailWithTransform: true] as CFDictionary
    return CGImageSourceCreateThumbnailAtIndex(source, 0, small).map { [$0] } ?? []
}

/// What the first code in a picture or a PDF says. 0 if there is none, -1 if the file can't be read as either.
@c(sync_look) public func look(_ path: UnsafePointer<UInt8>, _ n: Int, _ out: UnsafeMutablePointer<UInt8>, _ room: Int) -> Int64 {
    guard n >= 0, room >= 0 else { return -1 }
    let all = pictures(URL(fileURLWithPath: string(path, n)))
    if all.isEmpty { return -1 }
    for image in all { if let text = codes(in: image).first { return give(text, out, room) } }
    return 0
}

// ---- The clipboard ----

private let copied = Mutex<(NSPasteboard.Name, Int)?>(nil)

private func pasteboard(_ name: String) -> NSPasteboard { name.isEmpty ? .general : NSPasteboard(name: NSPasteboard.Name(name)) }

/// Copies for this Mac only, not for the clipboard shared with other devices, and asks clipboard managers not to keep it.
/// `board` is empty but in tests.
@c(sync_copy) public func copy(_ text: UnsafePointer<UInt8>, _ n: Int, _ board: UnsafePointer<UInt8>, _ b: Int) -> UInt32 {
    guard n >= 0, b >= 0 else { return 0 }
    // Publish one item with both marks already on it. Concealed asks for secrecy, Transient for no history.
    let item = NSPasteboardItem()
    guard item.setString("", forType: .init("org.nspasteboard.ConcealedType")),
          item.setString("", forType: .init("org.nspasteboard.TransientType")),
          item.setString(string(text, n), forType: .string) else { return 0 }
    let to = pasteboard(string(board, b))
    let count = to.prepareForNewContents(with: .currentHostOnly)
    guard to.writeObjects([item]) else { return 0 }
    copied.withLock { $0 = (to.name, count) }
    return 1
}

/// Empties the clipboard if what was copied last here is still in it.
@c(sync_uncopy) public func uncopy() {
    guard let (name, count) = copied.withLock({ was in let old = was; was = nil; return old }) else { return }
    let board = NSPasteboard(name: name)
    if board.changeCount == count { board.clearContents() }
}

// ---- Paper ----

/// One page: a heading, the number, its code and what to know about it.
private final class Page: NSView {
    let title: String, number: String, about: String, side: Int, dark: [Bool]
    init(_ frame: NSRect, _ title: String, _ number: String, _ about: String, _ side: Int, _ dark: [Bool]) {
        (self.title, self.number, self.about, self.side, self.dark) = (title, number, about, side, dark)
        super.init(frame: frame)
    }
    required init?(coder: NSCoder) { nil }
    override var isFlipped: Bool { true }

    /// Draws `text` and gives the place under it.
    private func put(_ text: String, _ font: NSFont, _ y: CGFloat, _ after: CGFloat) -> CGFloat {
        let words = NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: NSColor.black])
        let box = words.boundingRect(with: NSSize(width: bounds.width, height: 10_000), options: [.usesLineFragmentOrigin, .usesFontLeading])
        words.draw(with: NSRect(x: 0, y: y, width: bounds.width, height: ceil(box.height)), options: [.usesLineFragmentOrigin, .usesFontLeading])
        return y + ceil(box.height) + after
    }

    override func draw(_ dirty: NSRect) {
        var y = put(title, .boldSystemFont(ofSize: 20), 0, 18)
        y = put(number, .monospacedSystemFont(ofSize: 19, weight: .medium), y, 24)
        // 5 points are 1.8 mm a square, plenty for a phone or the camera of a Mac.
        for i in dark.indices where dark[i] {
            NSColor.black.setFill()
            NSRect(x: CGFloat(i % side) * 5, y: y + CGFloat(i / side) * 5, width: 5, height: 5).fill(using: .copy)
        }
        _ = put(about, .systemFont(ofSize: 12), y + CGFloat(side) * 5 + 24, 0)
    }
}

/// `words` are the heading, the number as it is written, and what stands below, each parted from the next by a zero. Gives 1 once it was
/// printed, and 0 if somebody cancelled or it failed. With a `file` the page goes there as a PDF, without a dialog.
@c(sync_print) public func print(_ words: UnsafePointer<UInt8>, _ n: Int, _ file: UnsafePointer<UInt8>, _ f: Int) -> UInt32 {
    guard n >= 0, f >= 0 else { return 0 }
    let parts = string(words, n).components(separatedBy: "\0")
    guard parts.count == 3, let (side, dark) = squares(parts[1].filter { $0 != " " }) else { return 0 }
    return MainActor.assumeIsolated {
        _ = NSApplication.shared
        let info = NSPrintInfo.shared.copy() as! NSPrintInfo
        (info.topMargin, info.bottomMargin, info.leftMargin, info.rightMargin) = (64, 56, 64, 56)
        (info.isVerticallyCentered, info.isHorizontallyCentered) = (false, false)
        let page = Page(NSRect(x: 0, y: 0, width: info.paperSize.width - 120, height: info.paperSize.height - 130), parts[0], parts[1], parts[2], side, dark)
        page.appearance = NSAppearance(named: .aqua)
        if f > 0 {
            info.jobDisposition = .save
            info.dictionary()[NSPrintInfo.AttributeKey.jobSavingURL] = URL(fileURLWithPath: string(file, f))
        }
        let job = NSPrintOperation(view: page, printInfo: info)
        // The queue of the printer shows the name of the job, so the number isn't in there.
        job.jobTitle = parts[0]
        job.showsPrintPanel = f == 0
        job.showsProgressPanel = f == 0
        return job.run() ? 1 : 0
    }
}

// ---- The camera ----

/// The picture that is shown, twice as large as in the window.
private let wide = 480, high = 300

/// Looks for a code in what the camera sees. Nothing of it is kept but the last small picture, and that only while it runs.
private final class Scanner: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate, @unchecked Sendable {
    enum State: Int64 { case starting = 0, denied = -1, missing = -2, running = -3, stopped = -4 }
    let session = AVCaptureSession(), queue = DispatchQueue(label: "nu.zo.scan", qos: .userInitiated), context = CIContext()
    let lock = NSLock()
    var state = State.starting, over = false, found: String?, last: String?, picture: [UInt8]?, drawn = DispatchTime(uptimeNanoseconds: 0), watches: [(NotificationCenter, NSObjectProtocol)] = []
    weak var window: NSWindow?

    func wake() {
        DispatchQueue.main.async {
            guard let app = NSApp, let event = NSEvent.otherEvent(with: .applicationDefined, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0,
                                                                  context: nil, subtype: 0, data1: 0, data2: 0) else { return }
            app.postEvent(event, atStart: false)
        }
    }
    func become(_ s: State) { lock.withLock { if !over { state = s } }; wake() }

    func start() {
        // Hidden, closed, asleep or with somebody else at the Mac, nobody sees that it runs. The library stops it by itself then, as
        // Zonu may not get a turn.
        window = NSApp?.keyWindow
        listen([(NSApplication.didHideNotification, nil), (NSApplication.willTerminateNotification, nil)]
            + (window.map { [(NSWindow.didMiniaturizeNotification, $0), (NSWindow.willCloseNotification, $0)] } ?? []))
        listen([(NSWorkspace.willSleepNotification, nil), (NSWorkspace.sessionDidResignActiveNotification, nil)], NSWorkspace.shared.notificationCenter)
        AVCaptureDevice.requestAccess(for: .video) { yes in
            guard yes else { return self.become(.denied) }
            self.queue.async(execute: self.open)
        }
    }
    /// On the queue, as `stop`. Whoever left while macOS was still asking never sees the camera go on.
    private func open() {
        if lock.withLock({ over }) { return }
        guard let camera = AVCaptureDevice.default(for: .video), let input = try? AVCaptureDeviceInput(device: camera), session.canAddInput(input) else { return become(.missing) }
        let output = AVCaptureVideoDataOutput()
        output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        output.setSampleBufferDelegate(self, queue: queue)
        guard session.canAddOutput(output) else { return become(.missing) }
        session.sessionPreset = .high
        session.addInput(input)
        session.addOutput(output)
        watch(camera)
        if lock.withLock({ over }) { return }
        session.startRunning()
        if session.isRunning { become(.running) } else { end(.missing) }
    }
    /// Another app, the lid or a pulled cable may end it at any time. It doesn't start again by itself.
    func watch(_ camera: AVCaptureDevice?) {
        listen([(AVCaptureSession.wasInterruptedNotification, session), (AVCaptureSession.runtimeErrorNotification, session),
                (AVCaptureSession.didStopRunningNotification, session)]
            + (camera.map { [(AVCaptureDevice.wasDisconnectedNotification, $0)] } ?? []))
    }
    /// Ends with the first of these.
    func listen(_ events: [(Notification.Name, Any?)], _ center: NotificationCenter = .default) {
        let all = events.map { name, from in (center, center.addObserver(forName: name, object: from, queue: nil) { [weak self] _ in self?.end(.stopped) }) }
        // Whoever left in the meantime has nothing to hear.
        if lock.withLock({ if !over { watches += all }; return over }) { all.forEach { $0.removeObserver($1) } }
    }
    /// Lets go of the camera and of all it saw but `reading`, which somebody still has to fetch. Only the first end counts.
    func end(_ s: State, reading: String? = nil) {
        let old: [(NotificationCenter, NSObjectProtocol)]? = lock.withLock {
            if over { return nil }
            (over, state, found, last, picture) = (true, s, reading, nil, nil)
            defer { watches = [] }
            return watches
        }
        guard let old else { return }
        old.forEach { $0.removeObserver($1) }
        // Not at once: the session waits for its last picture, and that one may be what called.
        // An interrupted session can resume by itself even though it isn't running right now.
        queue.async { self.session.stopRunning() }
        wake()
    }
    func stop() {
        end(.stopped)
        lock.withLock { found = nil }
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sample: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard !lock.withLock({ over }), let buffer = sample.imageBuffer else { return }
        let request = VNDetectBarcodesRequest()
        request.symbologies = [.qr]
        try? VNImageRequestHandler(cvPixelBuffer: buffer).perform([request])
        let text = request.results?.compactMap(\.payloadStringValue).first
        // This may be a number, so nothing more has to be seen. Any other code is only told.
        if let text, text.filter({ $0 != " " && $0 != "-" }).utf8.count == 28 { return end(.stopped, reading: text) }
        let now = DispatchTime.now(), due = now.uptimeNanoseconds - drawn.uptimeNanoseconds > 60_000_000
        let small = due ? shrink(CIImage(cvPixelBuffer: buffer)) : nil
        if due { drawn = now }
        lock.withLock {
            if over { return }
            // Each code is told once, however long it is held there.
            if let text, text != last { (found, last) = (text, text) }
            if let small { picture = small }
        }
        if text != nil || due { wake() }
    }
    /// Fills the frame and is turned over like a mirror, as people know it from their Mac.
    private func shrink(_ image: CIImage) -> [UInt8] {
        let e = image.extent, by = max(CGFloat(wide) / e.width, CGFloat(high) / e.height)
        let scaled = image.transformed(by: CGAffineTransform(scaleX: -by, y: by))
        let at = CGRect(x: scaled.extent.midX - CGFloat(wide) / 2, y: scaled.extent.midY - CGFloat(high) / 2, width: CGFloat(wide), height: CGFloat(high))
        var out = [UInt8](repeating: 0, count: wide * high * 4)
        context.render(scaled, toBitmap: &out, rowBytes: wide * 4, bounds: at, format: .RGBA8, colorSpace: CGColorSpace(name: CGColorSpace.sRGB))
        return out
    }
}

private let scanner = Mutex<Scanner?>(nil)

/// Switches the camera on, which makes macOS ask the first time, or off.
@c(sync_scan) public func scan(_ on: UInt32) {
    let new = on == 1 ? Scanner() : nil
    let old = scanner.withLock { s in let old = s; s = new; return old }
    old?.stop()
    new?.start()
}

/// The length of a code that has just been seen. Otherwise 0 while the camera starts, -1 if Zonu may not use it, -2 if there is
/// none, -3 while it runs, and -4 once it was stopped: by a code that may be a number, or by something else.
@c(sync_scanned) public func scanned(_ out: UnsafeMutablePointer<UInt8>, _ room: Int) -> Int64 {
    guard room >= 0, let s = scanner.withLock({ $0 }) else { return -2 }
    let (state, found) = s.lock.withLock { let f = s.found; s.found = nil; return (s.state, f) }
    if let found { let n = give(found, out, room); if n > 0 { return n } }
    return state.rawValue
}

/// The newest picture of the camera, 480 by 300, if there is one that wasn't fetched yet.
@c(sync_frame) public func frame(_ out: UnsafeMutablePointer<UInt8>, _ room: Int) -> UInt32 {
    guard room == wide * high * 4, let s = scanner.withLock({ $0 }), let p = s.lock.withLock({ let p = s.picture; s.picture = nil; return p }) else { return 0 }
    p.withUnsafeBufferPointer { out.update(from: $0.baseAddress!, count: room) }
    return 1
}

/// Whether somebody can see what the camera sees: Zonu isn't hidden, and its window is there.
@c(sync_seen) public func seen() -> UInt32 {
    MainActor.assumeIsolated {
        guard let app = NSApp, !app.isHidden else { return 0 }
        let current = scanner.withLock { $0 }
        guard let window = current == nil ? app.keyWindow : current?.window else { return 0 }
        return window.isVisible && !window.isMiniaturized ? 1 : 0
    }
}

/// How far apart the two clicks of a double click may be, in milliseconds.
@c(sync_twice) public func twice() -> UInt32 { UInt32(min(max(NSEvent.doubleClickInterval, 0.25), 5) * 1000) }
