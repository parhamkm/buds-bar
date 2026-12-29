import Foundation
import IOBluetooth

/// Minimal, standalone Samsung Galaxy Buds SPP/RFCOMM controller for macOS.
/// Auto-discovers any paired Galaxy Buds device (no hardcoded MAC addresses).
final class BudsController: NSObject, IOBluetoothRFCOMMChannelDelegate, ObservableObject {
    @Published var deviceName: String = "No Galaxy Buds paired"
    @Published var isConnected: Bool = false
    @Published var noiseMode: Int = -1   // 0=Off, 1=ANC, 2=Ambient
    @Published var ancLevel: Int = 1     // 0=Low, 1=High
    @Published var eqPreset: Int = 0     // 0=Normal, 1=Bass, 2=Soft, 3=Dynamic, 4=Clear, 5=Treble
    @Published var voiceDetectOn: Bool = true
    @Published var touchLocked: Bool = false
    @Published var statusText: String = "Ready"

    private let sppUUIDs = [
        "2e73a4ad-332d-41fc-90e2-16bef06523f2",
        "00001101-0000-1000-8000-00805f9b34fb",
        "f8620674-a1ed-41ab-a8b9-de9ad655729d",
        "00001102-0000-1000-8000-00805f9b34fd",
    ]
    private var rfcomm: IOBluetoothRFCOMMChannel?
    private var pendingMode: Int?
    private var pendingRaw: (msgId: UInt8, payload: [UInt8], label: String)?

    static let eqNames = ["Normal", "Bass", "Soft", "Dynamic", "Clear", "Treble"]

    override init() {
        super.init()
        refreshDevice()
    }

    func refreshDevice() {
        if let dev = findBudsDevice() {
            deviceName = dev.name ?? "Galaxy Buds"
            isConnected = dev.isConnected()
            statusText = isConnected ? "Connected" : "Paired (disconnected)"
        } else {
            deviceName = "No Galaxy Buds paired"
            isConnected = false
            statusText = "Pair Galaxy Buds in System Settings"
        }
    }

    // MARK: - Protocol framing (CRC16-CCITT)

    private func crc16CCITT(_ data: Data) -> UInt16 {
        var crc: UInt16 = 0x0000
        for byte in data {
            crc ^= UInt16(byte) << 8
            for _ in 0..<8 {
                crc = (crc & 0x8000 != 0) ? ((crc << 1) ^ 0x1021) : (crc << 1)
            }
        }
        return crc
    }

    private func encodePacket(msgId: UInt8, payload: [UInt8]) -> Data {
        let p = Data(payload)
        let payloadSize = UInt16(1 + p.count + 2) & 0x3FF
        var frame = Data([0xFD, UInt8(payloadSize & 0xFF), UInt8(payloadSize >> 8), msgId])
        frame.append(p)
        let crc = crc16CCITT(Data([msgId]) + p)
        frame.append(UInt8(crc & 0xFF))
        frame.append(UInt8(crc >> 8))
        frame.append(0xDD)
        return frame
    }

    private func writeRaw(_ msgId: UInt8, payload: [UInt8]) -> Bool {
        guard let ch = rfcomm, ch.isOpen() else { return false }
        var packet = encodePacket(msgId: msgId, payload: payload)
        let res = packet.withUnsafeMutableBytes { ptr -> IOReturn in
            guard let base = ptr.baseAddress else { return kIOReturnError }
            return ch.writeSync(base, length: UInt16(ptr.count))
        }
        return res == kIOReturnSuccess
    }

    // MARK: - Controls

    func setMode(_ mode: Int) {
        pendingMode = mode
        if let ch = rfcomm, ch.isOpen() {
            sendPending(on: ch)
            return
        }
        guard let dev = findBudsDevice() else {
            statusText = "No Galaxy Buds paired"
            isConnected = false
            return
        }
        guard dev.isConnected() else {
            statusText = "Connect Buds first"
            isConnected = false
            return
        }
        guard let chID = findChannelID(on: dev) else {
            statusText = "SPP channel unavailable"
            return
        }
        var ch: IOBluetoothRFCOMMChannel?
        let rc = dev.openRFCOMMChannelAsync(&ch, withChannelID: chID, delegate: self)
        if rc == kIOReturnSuccess, let ch = ch {
            rfcomm = ch
            statusText = "Connecting…"
        } else {
            statusText = "RFCOMM open failed (\(rc))"
        }
    }

    func sendControl(msgId: UInt8, payload: [UInt8], label: String) {
        if let ch = rfcomm, ch.isOpen() {
            let ok = writeRaw(msgId, payload: payload)
            statusText = ok ? label : "Write failed"
            return
        }
        guard let dev = findBudsDevice(), dev.isConnected() else {
            statusText = "Buds not connected"
            isConnected = false
            return
        }
        pendingRaw = (msgId, payload, label)
        guard let chID = findChannelID(on: dev) else {
            statusText = "SPP channel unavailable"
            return
        }
        var ch: IOBluetoothRFCOMMChannel?
        let rc = dev.openRFCOMMChannelAsync(&ch, withChannelID: chID, delegate: self)
        if rc == kIOReturnSuccess {
            rfcomm = ch
            statusText = "Connecting…"
        } else {
            pendingRaw = nil
            statusText = "RFCOMM open failed (\(rc))"
        }
    }

    func setAncLevel(_ level: Int) {
        let lvl = level == 0 ? 0 : 1
        ancLevel = lvl
        sendControl(msgId: 131, payload: [UInt8(lvl)], label: lvl == 1 ? "ANC: High" : "ANC: Low")
    }

    func setEqualizer(_ preset: Int) {
        let p = max(0, min(Self.eqNames.count - 1, preset))
        eqPreset = p
        sendControl(msgId: 134, payload: [UInt8(p)], label: "EQ: \(Self.eqNames[p])")
    }

    func setVoiceDetect(_ on: Bool) {
        voiceDetectOn = on
        sendControl(msgId: 122, payload: [on ? 1 : 0], label: on ? "Voice Detect ON" : "Voice Detect OFF")
    }

    func setTouchLock(_ locked: Bool) {
        touchLocked = locked
        sendControl(msgId: 144, payload: [locked ? 1 : 0], label: locked ? "Touch Locked" : "Touch Unlocked")
    }

    func applyPreset(_ preset: String) {
        switch preset.lowercased() {
        case "focus":
            setMode(1)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.30) {
                self.setAncLevel(1)
                self.setEqualizer(4) // Clear
                self.setTouchLock(false)
                self.statusText = "Focus preset applied"
            }
        case "cinema":
            setMode(1)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.30) {
                self.setAncLevel(1)
                self.setEqualizer(3) // Dynamic
                self.setTouchLock(true)
                self.statusText = "Cinema preset applied"
            }
        case "night":
            setMode(2)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.30) {
                self.setEqualizer(2) // Soft
                self.setTouchLock(false)
                self.statusText = "Night preset applied"
            }
        default:
            break
        }
    }

    // MARK: - Bluetooth Discovery

    private func uuidBytes(_ uuidString: String) -> [UInt8]? {
        let hex = uuidString.replacingOccurrences(of: "-", with: "")
        guard hex.count == 32 else { return nil }
        var bytes: [UInt8] = []
        var idx = hex.startIndex
        for _ in 0..<16 {
            let next = hex.index(idx, offsetBy: 2)
            guard let b = UInt8(hex[idx..<next], radix: 16) else { return nil }
            bytes.append(b)
            idx = next
        }
        return bytes
    }

    private func findBudsDevice() -> IOBluetoothDevice? {
        let paired = (IOBluetoothDevice.pairedDevices() as? [IOBluetoothDevice]) ?? []
        if let connected = paired.first(where: { ($0.name ?? "").lowercased().contains("buds") && $0.isConnected() }) {
            return connected
        }
        return paired.first { ($0.name ?? "").lowercased().contains("buds") }
    }

    private func findChannelID(on device: IOBluetoothDevice) -> BluetoothRFCOMMChannelID? {
        for s in sppUUIDs {
            guard var b = uuidBytes(s) else { continue }
            let uuid = IOBluetoothSDPUUID(bytes: &b, length: b.count)
            if let svc = device.getServiceRecord(for: uuid) {
                var chID: BluetoothRFCOMMChannelID = 0
                if svc.getRFCOMMChannelID(&chID) == kIOReturnSuccess {
                    return chID
                }
            }
        }
        return nil
    }

    private func sendPending(on channel: IOBluetoothRFCOMMChannel) {
        if let mode = pendingMode {
            var packet = encodePacket(msgId: 120, payload: [UInt8(mode)])
            let res = packet.withUnsafeMutableBytes { ptr -> IOReturn in
                guard let base = ptr.baseAddress else { return kIOReturnError }
                return channel.writeSync(base, length: UInt16(ptr.count))
            }
            pendingMode = nil
            DispatchQueue.main.async {
                if res == kIOReturnSuccess {
                    self.noiseMode = mode
                    self.isConnected = true
                    self.statusText = mode == 1 ? "ANC ON" : (mode == 2 ? "Ambient ON" : "Noise Control Off")
                } else {
                    self.statusText = "Write failed (\(res))"
                }
            }
        }
        if let raw = pendingRaw {
            pendingRaw = nil
            let ok = writeRaw(raw.msgId, payload: raw.payload)
            DispatchQueue.main.async {
                self.statusText = ok ? raw.label : "Write failed"
            }
        }
    }

    // MARK: - IOBluetoothRFCOMMChannelDelegate

    func rfcommChannelOpenComplete(_ rfcommChannel: IOBluetoothRFCOMMChannel!, status error: IOReturn) {
        guard error == kIOReturnSuccess, let ch = rfcommChannel else {
            rfcomm = nil
            DispatchQueue.main.async { self.statusText = "RFCOMM error (\(error))" }
            return
        }
        rfcomm = ch
        sendPending(on: ch)
    }

    func rfcommChannelClosed(_ rfcommChannel: IOBluetoothRFCOMMChannel!) {
        rfcomm = nil
        DispatchQueue.main.async { self.refreshDevice() }
    }
}
