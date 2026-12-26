// Plays PCM audio through a chosen speaker and records from the microphone.
import AVFoundation
import Flutter

final class AudioHandler {
  private static let silenceDb = -96.0
  private static let maxSeconds = 30.0
  private static let fullScale = 32767.0

  private var player: AVAudioPlayer?
  private var engine: AVAudioEngine?
  private var recordRate = 48000.0
  private let lock = NSLock()
  private var captured = Data()
  private var latestLevel = AudioHandler.silenceDb

  /// Loudness of the latest block, in dB below full scale.
  var level: Double {
    lock.lock()
    defer { lock.unlock() }
    return latestLevel
  }

  func play(samples: Data, sampleRate: Int, channels: Int, usesEarpiece: Bool) throws {
    stopPlayback()
    let session = AVAudioSession.sharedInstance()
    // Changing the category during a recording would end the recording.
    if engine == nil {
      if usesEarpiece {
        try session.setCategory(.playAndRecord, mode: .default, options: [])
        try session.setActive(true)
        try session.overrideOutputAudioPort(.none)
        let hasEarpiece = session.currentRoute.outputs.contains {
          $0.portType == .builtInReceiver
        }
        guard hasEarpiece else {
          throw UnsupportedHardwareError(
            message: "The earpiece is not in use. Disconnect headphones and try again.")
        }
      } else {
        try session.setCategory(.playback, mode: .default, options: [])
        try session.setActive(true)
      }
    }
    let file = Self.wavFile(samples: samples, sampleRate: sampleRate, channels: channels)
    let player = try AVAudioPlayer(data: file, fileTypeHint: AVFileType.wav.rawValue)
    guard player.play() else {
      throw UnsupportedHardwareError(message: "The test sound could not be played.")
    }
    self.player = player
  }

  func stopPlayback() {
    player?.stop()
    player = nil
  }

  func startRecording() throws {
    stopCapture()
    stopPlayback()
    let session = AVAudioSession.sharedInstance()
    // Measurement mode turns off the processing that would remove test tones.
    try session.setCategory(.playAndRecord, mode: .measurement, options: [.defaultToSpeaker])
    try session.setActive(true)
    guard session.isInputAvailable else {
      throw UnsupportedHardwareError(message: "This device has no usable microphone.")
    }
    let engine = AVAudioEngine()
    let input = engine.inputNode
    let format = input.outputFormat(forBus: 0)
    guard format.sampleRate > 0, format.channelCount > 0 else {
      throw UnsupportedHardwareError(message: "The microphone could not be opened.")
    }
    recordRate = format.sampleRate
    lock.lock()
    captured = Data()
    latestLevel = Self.silenceDb
    lock.unlock()
    input.installTap(onBus: 0, bufferSize: 2048, format: format) { [weak self] buffer, _ in
      self?.append(buffer)
    }
    engine.prepare()
    do {
      try engine.start()
    } catch {
      input.removeTap(onBus: 0)
      throw error
    }
    self.engine = engine
  }

  private func append(_ buffer: AVAudioPCMBuffer) {
    guard let channel = buffer.floatChannelData?[0], buffer.frameLength > 0 else { return }
    var samples = [Int16]()
    samples.reserveCapacity(Int(buffer.frameLength))
    var sum = 0.0
    for index in 0..<Int(buffer.frameLength) {
      let value = Double(max(-1, min(1, channel[index])))
      sum += value * value
      samples.append(Int16(value * Self.fullScale))
    }
    let loudness = (sum / Double(buffer.frameLength)).squareRoot()
    lock.lock()
    defer { lock.unlock() }
    latestLevel = loudness > 0 ? max(Self.silenceDb, 20 * log10(loudness)) : Self.silenceDb
    if Double(captured.count / 2) < recordRate * Self.maxSeconds {
      samples.withUnsafeBufferPointer { captured.append($0) }
    }
  }

  func stopRecording() -> [String: Any] {
    stopCapture()
    lock.lock()
    defer { lock.unlock() }
    return [
      "samples": FlutterStandardTypedData(bytes: captured),
      "sampleRate": Int(recordRate),
    ]
  }

  private func stopCapture() {
    engine?.inputNode.removeTap(onBus: 0)
    engine?.stop()
    engine = nil
  }

  /// AVAudioPlayer needs a file format, so this adds a standard WAV header.
  private static func wavFile(samples: Data, sampleRate: Int, channels: Int) -> Data {
    var file = Data()
    func append<T: FixedWidthInteger>(_ value: T) {
      withUnsafeBytes(of: value.littleEndian) { file.append(contentsOf: $0) }
    }
    let bytesPerFrame = channels * 2
    file.append(contentsOf: Array("RIFF".utf8))
    append(UInt32(36 + samples.count))
    file.append(contentsOf: Array("WAVEfmt ".utf8))
    append(UInt32(16))
    append(UInt16(1))
    append(UInt16(channels))
    append(UInt32(sampleRate))
    append(UInt32(sampleRate * bytesPerFrame))
    append(UInt16(bytesPerFrame))
    append(UInt16(16))
    file.append(contentsOf: Array("data".utf8))
    append(UInt32(samples.count))
    file.append(samples)
    return file
  }
}
