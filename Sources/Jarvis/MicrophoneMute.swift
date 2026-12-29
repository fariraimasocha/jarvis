import CoreAudio
import Foundation

/// Keeps the microphone unmuted while recording.
///
/// macOS's "Hey Siri" listener (corespeechd) mutes the built-in microphone whenever it stops listening, and it
/// does so at any moment. A muted microphone still records, but only silence. Pressing the dictation key is a clear
/// wish to be heard, so the mute is lifted for exactly that long.
@MainActor
final class MicrophoneMute {
    private var device = AudioDeviceID(kAudioObjectUnknown)
    private var listener: AudioObjectPropertyListenerBlock?
    private var wasOverridden = false

    func suspend() {
        guard listener == nil, let input = Self.defaultInput() else { return }
        device = input
        unmute()
        let listener: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
            // The listener is registered on the main queue.
            MainActor.assumeIsolated { self?.unmute() }
        }
        var address = Self.mute
        AudioObjectAddPropertyListenerBlock(device, &address, .main, listener)
        self.listener = listener
    }

    /// Mutes the microphone again if it was muted before, unless another app is listening to it now.
    func resume() {
        guard let listener else { return }
        var address = Self.mute
        AudioObjectRemovePropertyListenerBlock(device, &address, .main, listener)
        self.listener = nil
        if wasOverridden, !Self.isUsedByAnotherProcess() { set(true) }
        wasOverridden = false
    }

    private func unmute() {
        guard Self.read(Self.mute, of: device, as: UInt32(0)) == 1 else { return }
        set(false)
        wasOverridden = true
    }

    private func set(_ muted: Bool) {
        var value: UInt32 = muted ? 1 : 0
        var address = Self.mute
        AudioObjectSetPropertyData(device, &address, 0, nil, UInt32(MemoryLayout<UInt32>.size), &value)
    }

    private static let mute = AudioObjectPropertyAddress(
        mSelector: kAudioDevicePropertyMute, mScope: kAudioDevicePropertyScopeInput,
        mElement: kAudioObjectPropertyElementMain)

    private static func global(_ selector: AudioObjectPropertySelector) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(
            mSelector: selector, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
    }

    private static func defaultInput() -> AudioDeviceID? {
        read(global(kAudioHardwarePropertyDefaultInputDevice), of: system, as: AudioDeviceID(kAudioObjectUnknown))
    }

    private static func isUsedByAnotherProcess() -> Bool {
        var address = global(kAudioHardwarePropertyProcessObjectList)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(system, &address, 0, nil, &size) == noErr, size > 0 else { return false }
        var processes = [AudioObjectID](repeating: 0, count: Int(size) / MemoryLayout<AudioObjectID>.size)
        guard AudioObjectGetPropertyData(system, &address, 0, nil, &size, &processes) == noErr else { return false }
        return processes.contains {
            read(global(kAudioProcessPropertyIsRunningInput), of: $0, as: UInt32(0)) == 1
                && read(global(kAudioProcessPropertyPID), of: $0, as: pid_t(0)) != getpid()
        }
    }

    private static let system = AudioObjectID(kAudioObjectSystemObject)

    private static func read<Value: BitwiseCopyable>(
        _ address: AudioObjectPropertyAddress, of object: AudioObjectID, as initial: Value
    ) -> Value? {
        var address = address
        var value = initial
        var size = UInt32(MemoryLayout<Value>.size)
        return AudioObjectGetPropertyData(object, &address, 0, nil, &size, &value) == noErr ? value : nil
    }
}
