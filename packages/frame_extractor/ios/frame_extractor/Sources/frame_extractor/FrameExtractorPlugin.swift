import CoreImage
import CoreMedia
import Foundation
import ImageIO
import MobileCoreServices
import UniformTypeIdentifiers
#if canImport(Flutter)
import Flutter
#endif

/// FrameSnap extraction engine (iOS).
///
/// Sparse timestamps use [AVAssetImageGenerator] (zero tolerance for exact
/// frames, infinite tolerance for fast keyframe mode, `maximumSize` for
/// decode-time downscaling). Dense mode uses [AVAssetReader] with a BGRA
/// track output, which is far faster than one seek per frame. Encoded bytes
/// are written straight to disk with [CGImageDestination]; only small
/// progress events cross back to Dart.
public class FrameExtractorPlugin: NSObject, FlutterPlugin, FrameExtractorHostApi {

  private let callbackApi: FrameExtractorCallbackApi
  private let jobsLock = NSLock()
  private var jobs: [String: JobState] = [:]

  private final class JobState {
    private let lock = NSLock()
    private var _cancelled = false
    private var _currentPartial: String?
    var cancelled: Bool {
      get { lock.lock(); defer { lock.unlock() }; return _cancelled }
      set { lock.lock(); _cancelled = newValue; lock.unlock() }
    }
    var currentPartial: String? {
      get { lock.lock(); defer { lock.unlock() }; return _currentPartial }
      set { lock.lock(); _currentPartial = newValue; lock.unlock() }
    }
  }

  public init(messenger: FlutterBinaryMessenger) {
    self.callbackApi = FrameExtractorCallbackApi(binaryMessenger: messenger)
    super.init()
  }

  public static func register(with registrar: FlutterPluginRegistrar) {
    let instance = FrameExtractorPlugin(messenger: registrar.messenger())
    FrameExtractorHostApiSetup.setUp(binaryMessenger: registrar.messenger(), api: instance)
  }

  // ------------------------------------------------------------------ setup

  private func err(_ code: String, _ message: String) -> PigeonError {
    PigeonError(code: code, message: message, details: nil)
  }

  private func resolveURL(_ source: String) throws -> URL {
    if source.hasPrefix("file://"), let url = URL(string: source) {
      return url
    }
    if source.hasPrefix("content://") {
      throw err("unsupported_format", "This source type is not available on iOS.")
    }
    return URL(fileURLWithPath: source)
  }

  private func loadAsset(_ source: String) throws -> AVURLAsset {
    let url = try resolveURL(source)
    let asset = AVURLAsset(url: url, options: [AVURLAssetPreferPreciseDurationAndTimingKey: true])
    // Eagerly-touching duration surfaces unreadable files as a thrown error
    // on first access rather than later.
    _ = asset.duration
    if asset.tracks(withMediaType: .video).isEmpty {
      throw err("unsupported_format", "No video track found in this file.")
    }
    return asset
  }

  private func rotationDegrees(for track: AVAssetTrack) -> Int64 {
    let t = track.preferredTransform
    let angle = atan2(t.b, t.a) * 180.0 / Double.pi
    var degrees = Int64(round(angle))
    if degrees < 0 { degrees += 360 }
    return degrees
  }

  private func displaySize(for track: AVAssetTrack) -> CGSize {
    let natural = track.naturalSize
    let transformed = natural.applying(track.preferredTransform)
    return CGSize(width: abs(transformed.width), height: abs(transformed.height))
  }

  /// Never upscales; returns nil when no constraint applies.
  private func targetSize(display: CGSize, options: ExtractOptions) -> CGSize? {
    var scale: CGFloat = 1.0
    if let maxW = options.maxWidth, maxW > 0 {
      scale = min(scale, CGFloat(maxW) / display.width)
    }
    if let maxH = options.maxHeight, maxH > 0 {
      scale = min(scale, CGFloat(maxH) / display.height)
    }
    if scale >= 1.0 { return nil }
    return CGSize(width: max(1, display.width * scale), height: max(1, display.height * scale))
  }

  private func utType(for format: String) -> UTType {
    switch format.lowercased() {
    case "png": return .png
    case "webp": return UTType(filenameExtension: "webp") ?? .jpeg
    default: return .jpeg
    }
  }

  private func encode(_ image: CGImage, toPath path: String, options: ExtractOptions) throws {
    let url = URL(fileURLWithPath: path)
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    guard let destination = CGImageDestinationCreateWithURL(url as CFURL, utType(for: options.format) as CFString, 1, nil) else {
      throw err("io_error", "Could not create the image file.")
    }
    var properties: [CFString: Any] = [:]
    if options.format.lowercased() != "png" {
      let q = max(0.01, min(1.0, Double(options.quality) / 100.0))
      properties[kCGImageDestinationLossyCompressionQuality] = q
    }
    CGImageDestinationAddImage(destination, image, properties as CFDictionary)
    if !CGImageDestinationFinalize(destination) {
      try? FileManager.default.removeItem(at: url)
      throw err("io_error", "Could not write the image file.")
    }
  }

  // ------------------------------------------------------------------ probe

  public func probe(source: String) throws -> ProbeResult {
    let asset = try loadAsset(source)
    guard let track = asset.tracks(withMediaType: .video).first else {
      throw err("unsupported_format", "No video track found in this file.")
    }
    let durationMs = Int64(round(CMTimeGetSeconds(asset.duration) * 1000))
    let size = displaySize(for: track)
    if durationMs <= 0 || size.width <= 0 || size.height <= 0 {
      throw err("unsupported_format", "This video could not be read. It may use a codec the device decoder does not support.")
    }
    var codec: String? = nil
    var isHdr = false
    if let description = track.formatDescriptions.first as? CMFormatDescription {
      let subtype = CMFormatDescriptionGetMediaSubType(description)
      codec = String(describing: subtype)
      if let ext = CMFormatDescriptionGetExtensions(description) as? [String: Any],
         let primaries = ext[kCMFormatDescriptionExtension_ColorPrimaries as String] as? String,
         (primaries as CFString) == kCMFormatDescriptionColorPrimaries_ITU_R_2020 {
        isHdr = true
      }
    }
    var fileSize: Int64 = 0
    if let attrs = try? FileManager.default.attributesOfItem(atPath: try resolveURL(source).path),
       let size = attrs[.size] as? NSNumber {
      fileSize = size.int64Value
    }
    return ProbeResult(
      durationMs: durationMs,
      width: Int64(size.width),
      height: Int64(size.height),
      rotation: rotationDegrees(for: track),
      fps: Double(track.nominalFrameRate),
      codec: codec,
      bitrate: Int64(track.estimatedDataRate),
      isHdr: isHdr,
      fileSizeBytes: fileSize
    )
  }

  // ------------------------------------------------------------- extractOne

  public func extractOne(request: ExtractOneRequest) throws -> FrameFile {
    let asset = try loadAsset(request.source)
    let image = try generateImage(asset: asset, timestampMs: request.timestampMs, options: request.options)
    try encode(image, toPath: request.outputPath, options: request.options)
    return FrameFile(path: request.outputPath, timestampMs: request.timestampMs, width: Int64(image.width), height: Int64(image.height))
  }

  private func generator(for asset: AVAsset, options: ExtractOptions) -> AVAssetImageGenerator {
    let generator = AVAssetImageGenerator(asset: asset)
    generator.appliesPreferredTrackTransform = true
    generator.requestedTimeTolerance = options.exact ? CMTime.zero : .indefinite
    if let track = asset.tracks(withMediaType: .video).first {
      if let target = targetSize(display: displaySize(for: track), options: options) {
        generator.maximumSize = target
      }
    }
    return generator
  }

  private func generateImage(asset: AVAsset, timestampMs: Int64, options: ExtractOptions) throws -> CGImage {
    let generator = generator(for: asset, options: options)
    let time = CMTime(value: timestampMs, timescale: 1000)
    var actualTime = CMTime.zero
    do {
      return try generator.copyCGImage(at: time, actualTime: &actualTime)
    } catch {
      throw err("decode_failed", "No frame could be decoded at \(timestampMs)ms. The video may be corrupt or DRM-protected.")
    }
  }

  // -------------------------------------------------------------- keyframes

  public func keyframeTimestamps(source: String, startMs: Int64, endMs: Int64) throws -> [Int64] {
    let asset = try loadAsset(source)
    guard let track = asset.tracks(withMediaType: .video).first else {
      throw err("unsupported_format", "No video track found in this file.")
    }
    let reader = try AVAssetReader(asset: asset)
    let output = AVAssetReaderTrackOutput(track: track, outputSettings: nil)
    reader.add(output)
    guard reader.startReading() else {
      throw err("decode_failed", "Could not read this video for a keyframe scan.")
    }
    defer { reader.cancelReading() }
    var result: [Int64] = []
    let start = CMTime(value: startMs, timescale: 1000)
    let end = CMTime(value: endMs, timescale: 1000)
    while let buffer = output.copyNextSampleBuffer() {
      let pts = CMSampleBufferGetPresentationTimeStamp(buffer)
      if CMTimeCompare(pts, end) == .orderedDescending { break }
      if CMTimeCompare(pts, start) == .orderedAscending { continue }
      var isSync = true
      if let attachments = CMSampleBufferGetSampleAttachmentsArray(buffer, createIfNecessary: false) as? [[String: Any]],
         let first = attachments.first,
         let notSync = first[kCMSampleBufferAttachmentKey_NotSync as String] as? Bool {
        isSync = !notSync
      }
      if isSync {
        result.append(Int64(round(CMTimeGetSeconds(pts) * 1000)))
      }
    }
    return result
  }

  // ------------------------------------------------------------------ batch

  public func startExtract(request: ExtractBatchRequest) throws -> String {
    let state = JobState()
    jobsLock.lock(); jobs[request.jobId] = state; jobsLock.unlock()
    DispatchQueue.global(qos: .userInitiated).async { [weak self] in
      guard let self else { return }
      defer {
        self.jobsLock.lock(); self.jobs.removeValue(forKey: request.jobId); self.jobsLock.unlock()
      }
      do {
        try self.runBatch(request, state: state)
      } catch let error as PigeonError {
        self.emit(jobId: request.jobId, type: "error", index: -1, total: Int64(request.timestampsMs.count), path: nil, timestampMs: -1, code: error.code, message: error.message, paths: [])
      } catch {
        self.emit(jobId: request.jobId, type: "error", index: -1, total: Int64(request.timestampsMs.count), path: nil, timestampMs: -1, code: "internal_error", message: "\(error)", paths: [])
      }
    }
    return request.jobId
  }

  public func openAppSettings() throws {
    guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
    UIApplication.shared.open(url)
  }

  public func copyFilesToFolder(folder: String, filePaths: [String]) throws -> Int64 {
    let folderURL: URL
    if folder.hasPrefix("file://"), let url = URL(string: folder) {
      folderURL = url
    } else {
      folderURL = URL(fileURLWithPath: folder)
    }
    try FileManager.default.createDirectory(at: folderURL, withIntermediateDirectories: true)
    var copied: Int64 = 0
    for path in filePaths {
      let source = URL(fileURLWithPath: path)
      guard FileManager.default.fileExists(atPath: source.path) else { continue }
      var target = folderURL.appendingPathComponent(source.lastPathComponent)
      var counter = 1
      while FileManager.default.fileExists(atPath: target.path) {
        let stem = source.deletingPathExtension().lastPathComponent
        target = folderURL.appendingPathComponent("\(stem)_\(counter)").appendingPathExtension(source.pathExtension)
        counter += 1
      }
      try FileManager.default.copyItem(at: source, to: target)
      copied += 1
    }
    return copied
  }

  public func cancelExtract(jobId: String) throws {
    jobsLock.lock(); let state = jobs[jobId]; jobsLock.unlock()
    state?.cancelled = true
    if let partial = state?.currentPartial {
      try? FileManager.default.removeItem(atPath: partial)
    }
  }

  private func emit(jobId: String, type: String, index: Int64, total: Int64, path: String?, timestampMs: Int64, code: String?, message: String?, paths: [String]) {
    let event = ExtractEventMessage(jobId: jobId, type: type, index: index, total: total, path: path, timestampMs: timestampMs, code: code, message: message, paths: paths)
    Task { try? await callbackApi.onExtractEvent(event: event) }
  }

  private func runBatch(_ request: ExtractBatchRequest, state: JobState) throws {
    let total = request.timestampsMs.count
    try FileManager.default.createDirectory(atPath: request.outputDir, withIntermediateDirectories: true)
    if total == 0 {
      emit(jobId: request.jobId, type: "done", index: 0, total: 0, path: nil, timestampMs: -1, code: nil, message: nil, paths: [])
      return
    }
    let lock = NSLock()
    var donePaths: [String] = []
    var lastEmit = Date.distantPast
    func recordProgress(index: Int, path: String, ts: Int64) {
      lock.lock()
      donePaths.append(path)
      let now = Date()
      var snapshot: [String]? = nil
      if now.timeIntervalSince(lastEmit) >= 0.033 || index == total - 1 {
        lastEmit = now
        snapshot = donePaths
      }
      lock.unlock()
      if let snapshot {
        emit(jobId: request.jobId, type: "progress", index: Int64(index), total: Int64(total), path: path, timestampMs: ts, code: nil, message: nil, paths: snapshot)
      }
    }

    var completedSequentially = false
    if request.options.sequential {
      do {
        try extractSequential(request, state: state, onFrame: recordProgress)
        completedSequentially = !state.cancelled
      } catch {
        completedSequentially = false
      }
    }

    if !completedSequentially && !state.cancelled {
      let asset = try loadAsset(request.source)
      let concurrency = max(1, min(6, Int(request.options.concurrency)))
      let chunkSize = max(1, (total + concurrency - 1) / concurrency)
      let chunks = stride(from: 0, to: total, by: chunkSize).map { Array($0..<min($0 + chunkSize, total)) }
      DispatchQueue.concurrentPerform(iterations: chunks.count) { chunkIndex in
        let generator = self.generator(for: asset, options: request.options)
        for idx in chunks[chunkIndex] {
          if state.cancelled { break }
          let outPath = (request.outputDir as NSString).appendingPathComponent(request.fileNames[idx])
          state.currentPartial = outPath
          let time = CMTime(value: request.timestampsMs[idx], timescale: 1000)
          var actual = CMTime.zero
          guard let image = try? generator.copyCGImage(at: time, actualTime: &actual) else { continue }
          try? self.encode(image, toPath: outPath, options: request.options)
          if state.cancelled {
            try? FileManager.default.removeItem(atPath: outPath)
            break
          }
          recordProgress(index: idx, path: outPath, ts: request.timestampsMs[idx])
        }
      }
    }

    if state.cancelled {
      lock.lock(); let paths = donePaths; lock.unlock()
      emit(jobId: request.jobId, type: "cancelled", index: -1, total: Int64(total), path: nil, timestampMs: -1, code: nil, message: nil, paths: paths)
      return
    }
    lock.lock(); let paths = donePaths; lock.unlock()
    emit(jobId: request.jobId, type: "done", index: Int64(total), total: Int64(total), path: nil, timestampMs: -1, code: nil, message: nil, paths: paths)
  }

  private func extractSequential(_ request: ExtractBatchRequest, state: JobState, onFrame: (Int, String, Int64) -> Void) throws {
    let asset = try loadAsset(request.source)
    guard let track = asset.tracks(withMediaType: .video).first else {
      throw err("unsupported_format", "No video track found in this file.")
    }
    let reader = try AVAssetReader(asset: asset)
    let settings: [String: Any] = [
      kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
    ]
    let output = AVAssetReaderTrackOutput(track: track, outputSettings: settings)
    output.alwaysCopiesSampleData = false
    reader.add(output)
    let firstTime = CMTime(value: request.timestampsMs.first ?? 0, timescale: 1000)
    reader.startSession(atSourceTime: firstTime, startTime: firstTime, endTime: asset.duration)
    guard reader.startReading() else {
      throw err("decode_failed", "Sequential decode could not start.")
    }
    defer { reader.cancelReading() }

    let context = CIContext()
    let rotation = rotationDegrees(for: track)
    let orientation: CGImagePropertyOrientation
    switch rotation {
    case 90: orientation = .right
    case 180: orientation = .down
    case 270: orientation = .left
    default: orientation = .up
    }
    let size = displaySize(for: track)
    let target = targetSize(display: size, options: request.options)

    var targetIdx = 0
    while targetIdx < request.timestampsMs.count && !state.cancelled {
      guard let buffer = output.copyNextSampleBuffer() else { break }
      let pts = CMSampleBufferGetPresentationTimeStamp(buffer)
      guard let pixelBuffer = CMSampleBufferGetImageBuffer(buffer) else { continue }
      let ciImage = CIImage(cvPixelBuffer: pixelBuffer).oriented(orientation)
      while targetIdx < request.timestampsMs.count && CMTime(value: request.timestampsMs[targetIdx], timescale: 1000) <= pts {
        guard let cgImage = context.createCGImage(ciImage, from: ciImage.extent) else { break }
        let finalImage = target.flatMap { resize(cgImage, to: $0) } ?? cgImage
        let outPath = (request.outputDir as NSString).appendingPathComponent(request.fileNames[targetIdx])
        state.currentPartial = outPath
        try encode(finalImage, toPath: outPath, options: request.options)
        if state.cancelled {
          try? FileManager.default.removeItem(atPath: outPath)
          break
        }
        onFrame(targetIdx, outPath, request.timestampsMs[targetIdx])
        targetIdx += 1
      }
    }
    if targetIdx == 0 && !state.cancelled {
      throw err("decode_failed", "Sequential decode produced no frames.")
    }
    // Tail targets past the last sample: fill with sparse seeks.
    if targetIdx < request.timestampsMs.count && !state.cancelled {
      let generator = generator(for: asset, options: request.options)
      while targetIdx < request.timestampsMs.count && !state.cancelled {
        let outPath = (request.outputDir as NSString).appendingPathComponent(request.fileNames[targetIdx])
        state.currentPartial = outPath
        let time = CMTime(value: request.timestampsMs[targetIdx], timescale: 1000)
        var actual = CMTime.zero
        let image = try generator.copyCGImage(at: time, actualTime: &actual)
        try encode(image, toPath: outPath, options: request.options)
        onFrame(targetIdx, outPath, request.timestampsMs[targetIdx])
        targetIdx += 1
      }
    }
  }

  private func resize(_ image: CGImage, to size: CGSize) -> CGImage? {
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    guard let context = CGContext(data: nil, width: Int(size.width), height: Int(size.height), bitsPerComponent: 8, bytesPerRow: 0, space: colorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
      return nil
    }
    context.interpolationQuality = .high
    context.draw(image, in: CGRect(origin: .zero, size: size))
    return context.makeImage()
  }
}
