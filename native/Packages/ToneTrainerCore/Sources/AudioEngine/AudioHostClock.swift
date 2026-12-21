@preconcurrency import AVFoundation
import Darwin

public enum AudioHostClock {
  public static func now() -> UInt64 {
    mach_absolute_time()
  }

  public static func elapsedSeconds(from start: UInt64, to end: UInt64) -> Double? {
    guard end >= start else { return nil }
    return AVAudioTime.seconds(forHostTime: end - start)
  }

  public static func advancing(_ hostTime: UInt64, by seconds: Double) -> UInt64 {
    hostTime &+ AVAudioTime.hostTime(forSeconds: seconds)
  }
}
