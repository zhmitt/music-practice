#!/usr/bin/env swift

import CoreAudio
import Foundation

func defaultInputDevice(
  address: inout AudioObjectPropertyAddress
) -> AudioDeviceID? {
  var value = AudioDeviceID(kAudioObjectUnknown)
  var size = UInt32(MemoryLayout<AudioDeviceID>.size)
  guard
    AudioObjectGetPropertyData(
      AudioObjectID(kAudioObjectSystemObject),
      &address,
      0,
      nil,
      &size,
      &value
    ) == noErr
  else {
    return nil
  }
  return value
}

func deviceName(_ deviceID: AudioDeviceID) -> String? {
  var address = AudioObjectPropertyAddress(
    mSelector: kAudioObjectPropertyName,
    mScope: kAudioObjectPropertyScopeGlobal,
    mElement: kAudioObjectPropertyElementMain
  )
  let storage = UnsafeMutableRawPointer.allocate(
    byteCount: MemoryLayout<UnsafeRawPointer?>.size,
    alignment: MemoryLayout<UnsafeRawPointer?>.alignment
  )
  defer { storage.deallocate() }
  storage.initializeMemory(
    as: UnsafeRawPointer?.self,
    repeating: nil,
    count: 1
  )
  var size = UInt32(MemoryLayout<UnsafeRawPointer?>.size)
  guard
    AudioObjectGetPropertyData(
      deviceID,
      &address,
      0,
      nil,
      &size,
      storage
    ) == noErr,
    let reference = storage.load(as: UnsafeRawPointer?.self)
  else {
    return nil
  }
  return Unmanaged<CFString>.fromOpaque(reference)
    .takeUnretainedValue() as String
}

func inputDevices() -> [(AudioDeviceID, String)] {
  var address = AudioObjectPropertyAddress(
    mSelector: kAudioHardwarePropertyDevices,
    mScope: kAudioObjectPropertyScopeGlobal,
    mElement: kAudioObjectPropertyElementMain
  )
  var size: UInt32 = 0
  guard
    AudioObjectGetPropertyDataSize(
      AudioObjectID(kAudioObjectSystemObject),
      &address,
      0,
      nil,
      &size
    ) == noErr
  else {
    return []
  }

  let count = Int(size) / MemoryLayout<AudioDeviceID>.size
  var devices = Array(repeating: AudioDeviceID(0), count: count)
  guard
    AudioObjectGetPropertyData(
      AudioObjectID(kAudioObjectSystemObject),
      &address,
      0,
      nil,
      &size,
      &devices
    ) == noErr
  else {
    return []
  }

  return devices.compactMap { deviceID in
    var streamAddress = AudioObjectPropertyAddress(
      mSelector: kAudioDevicePropertyStreams,
      mScope: kAudioDevicePropertyScopeInput,
      mElement: kAudioObjectPropertyElementMain
    )
    var streamSize: UInt32 = 0
    guard
      AudioObjectGetPropertyDataSize(
        deviceID,
        &streamAddress,
        0,
        nil,
        &streamSize
      ) == noErr,
      streamSize > 0,
      let name = deviceName(deviceID)
    else {
      return nil
    }
    return (deviceID, name)
  }
}

var defaultAddress = AudioObjectPropertyAddress(
  mSelector: kAudioHardwarePropertyDefaultInputDevice,
  mScope: kAudioObjectPropertyScopeGlobal,
  mElement: kAudioObjectPropertyElementMain
)

let devices = inputDevices()
let arguments = CommandLine.arguments.dropFirst()
if arguments.isEmpty || arguments.first == "list" {
  let current = defaultInputDevice(address: &defaultAddress)
  for (deviceID, name) in devices {
    print("\(deviceID == current ? "*" : " ") \(deviceID)\t\(name)")
  }
  exit(EXIT_SUCCESS)
}

guard arguments.first == "set", arguments.count >= 2 else {
  FileHandle.standardError.write(
    Data("usage: audio_input_route.swift [list|set <exact name>]\n".utf8)
  )
  exit(EXIT_FAILURE)
}

let requestedName = arguments.dropFirst().joined(separator: " ")
guard let selected = devices.first(where: { $0.1 == requestedName }) else {
  FileHandle.standardError.write(
    Data("input device not found: \(requestedName)\n".utf8)
  )
  exit(EXIT_FAILURE)
}

var selectedID = selected.0
let size = UInt32(MemoryLayout<AudioDeviceID>.size)
guard
  AudioObjectSetPropertyData(
    AudioObjectID(kAudioObjectSystemObject),
    &defaultAddress,
    0,
    nil,
    size,
    &selectedID
  ) == noErr
else {
  FileHandle.standardError.write(
    Data("failed to select input device: \(requestedName)\n".utf8)
  )
  exit(EXIT_FAILURE)
}
print(requestedName)
