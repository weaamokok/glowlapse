import Accelerate
import AVFoundation
import Flutter

/// The channel side: every call runs on one serial queue, so frames arrive
/// at the writer in order and the main thread never waits on the encoder.
public class FrameVideoPlugin: NSObject, FlutterPlugin {
  private let queue = DispatchQueue(label: "frame_video.writer")
  private var video: Mp4Video?

  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "frame_video", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(FrameVideoPlugin(), channel: channel)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    queue.async { [self] in
      let reply: Any?
      do {
        switch call.method {
        case "start":
          video?.cancel()
          video = try Mp4Video(
            url: URL(fileURLWithPath: args["path"] as! String),
            width: args["width"] as! Int,
            height: args["height"] as! Int,
            fps: Int32(args["fps"] as! Int),
            bitRate: args["bitRate"] as! Int
          )
        case "addFrame":
          guard let video else { throw WriteFailure.notStarted }
          let rgba = (args["rgba"] as! FlutterStandardTypedData).data
          try video.append(rgba, repeat: args["repeat"] as? Int ?? 1)
        case "finish":
          guard let video else { throw WriteFailure.notStarted }
          self.video = nil
          try video.finish()
        case "cancel":
          video?.cancel()
          video = nil
        default:
          DispatchQueue.main.async { result(FlutterMethodNotImplemented) }
          return
        }
        reply = nil
      } catch {
        video?.cancel()
        video = nil
        reply = FlutterError(code: "write_failed", message: "\(error)", details: nil)
      }
      DispatchQueue.main.async { result(reply) }
    }
  }
}

enum WriteFailure: Error {
  case notStarted
  case wrongFrameSize(expected: Int, got: Int)
  case noPixelBuffer
  case writer(Error?)
}

/// One MP4 being written: H.264, a fixed frame rate, no audio.
final class Mp4Video {
  private let writer: AVAssetWriter
  private let input: AVAssetWriterInput
  private let adaptor: AVAssetWriterInputPixelBufferAdaptor
  private let url: URL
  private let width: Int
  private let height: Int
  private let fps: Int32
  private var frame: Int64 = 0

  init(url: URL, width: Int, height: Int, fps: Int32, bitRate: Int) throws {
    self.url = url
    self.width = width
    self.height = height
    self.fps = fps
    try? FileManager.default.removeItem(at: url)
    writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
    input = AVAssetWriterInput(mediaType: .video, outputSettings: [
      AVVideoCodecKey: AVVideoCodecType.h264,
      AVVideoWidthKey: width,
      AVVideoHeightKey: height,
      AVVideoCompressionPropertiesKey: [
        AVVideoAverageBitRateKey: bitRate,
        AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
      ],
    ])
    input.expectsMediaDataInRealTime = false
    adaptor = AVAssetWriterInputPixelBufferAdaptor(
      assetWriterInput: input,
      sourcePixelBufferAttributes: [
        kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
        kCVPixelBufferWidthKey as String: width,
        kCVPixelBufferHeightKey as String: height,
      ]
    )
    writer.add(input)
    guard writer.startWriting() else { throw WriteFailure.writer(writer.error) }
    writer.startSession(atSourceTime: .zero)
  }

  func append(_ rgba: Data, repeat count: Int) throws {
    let expected = width * height * 4
    guard rgba.count == expected else {
      throw WriteFailure.wrongFrameSize(expected: expected, got: rgba.count)
    }
    let buffer = try pixelBuffer(from: rgba)
    for _ in 0..<count {
      while !input.isReadyForMoreMediaData {
        if writer.status == .failed { throw WriteFailure.writer(writer.error) }
        Thread.sleep(forTimeInterval: 0.002)
      }
      let time = CMTime(value: frame, timescale: fps)
      guard adaptor.append(buffer, withPresentationTime: time) else {
        throw WriteFailure.writer(writer.error)
      }
      frame += 1
    }
  }

  func finish() throws {
    input.markAsFinished()
    let done = DispatchSemaphore(value: 0)
    writer.finishWriting { done.signal() }
    done.wait()
    guard writer.status == .completed else { throw WriteFailure.writer(writer.error) }
  }

  func cancel() {
    if writer.status == .writing { writer.cancelWriting() }
    try? FileManager.default.removeItem(at: url)
  }

  /// Copies an RGBA frame into a BGRA buffer, the format the encoder takes.
  private func pixelBuffer(from rgba: Data) throws -> CVPixelBuffer {
    var made: CVPixelBuffer?
    if let pool = adaptor.pixelBufferPool {
      CVPixelBufferPoolCreatePixelBuffer(nil, pool, &made)
    }
    if made == nil {
      CVPixelBufferCreate(nil, width, height, kCVPixelFormatType_32BGRA, nil, &made)
    }
    guard let buffer = made else { throw WriteFailure.noPixelBuffer }

    CVPixelBufferLockBaseAddress(buffer, [])
    defer { CVPixelBufferUnlockBaseAddress(buffer, []) }
    var bytes = rgba
    try bytes.withUnsafeMutableBytes { source in
      guard let base = CVPixelBufferGetBaseAddress(buffer) else { throw WriteFailure.noPixelBuffer }
      var from = vImage_Buffer(
        data: source.baseAddress,
        height: vImagePixelCount(height),
        width: vImagePixelCount(width),
        rowBytes: width * 4
      )
      var to = vImage_Buffer(
        data: base,
        height: vImagePixelCount(height),
        width: vImagePixelCount(width),
        rowBytes: CVPixelBufferGetBytesPerRow(buffer)
      )
      let rgbaToBgra: [UInt8] = [2, 1, 0, 3]
      vImagePermuteChannels_ARGB8888(&from, &to, rgbaToBgra, vImage_Flags(kvImageNoFlags))
    }
    return buffer
  }
}
