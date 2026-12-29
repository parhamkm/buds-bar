import AppKit
import Carbon
import SwiftUI

/// Push to Hear (Talking Mode) controller for macOS:
/// - Hold Right Option (>120ms): switches Buds to Ambient + mutes or ducks Mac volume.
/// - Triple-tap Right Option (<0.75s): latches Talking Mode ON (ducked) hands-free.
/// - Single-tap Option while latched: unlocks and restores previous ANC mode & volume.
final class PushToHearController: ObservableObject {
    @Published var enabled: Bool = true
    @Published var duckInsteadOfMute: Bool = true
    @Published var duckPercent: Int = 18
    @Published var isActive: Bool = false
    @Published var isLatched: Bool = false
    @Published var hasAccessibility: Bool = AXIsProcessTrusted()

    weak var buds: BudsController?

    private var flagsMonitor: Any?
    private var optionDownAt: TimeInterval = 0
    private var holdTimer: Timer?
    private var tapTimes: [TimeInterval] = []
    private var unlatchGuardUntil: TimeInterval = 0
    private var savedVolume: Int = 50
    private var savedMuted: Bool = false
    private var savedNoiseMode: Int = 1
    private var hudWindow: NSPanel?
    private var permTimer: Timer?

    init(buds: BudsController) {
        self.buds = buds
        installMonitor()
        permTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
            guard let self else { return }
            let t = AXIsProcessTrusted()
            if t != self.hasAccessibility {
                self.hasAccessibility = t
            }
        }
    }

    func requestAccessibility() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
        let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(opts)
    }

    private func installMonitor() {
        flagsMonitor = NSEvent.addGlobalMonitorForEvents(matching: .flagsChanged) { [weak self] ev in
            guard let self, self.enabled else { return }
            let code = ev.keyCode
            // Right Option (61) or Left Option (58) to unlatch
            if code != 61 && code != 58 { return }
            let isDown = ev.modifierFlags.intersection(.deviceIndependentFlagsMask).contains(.option)
            let now = ProcessInfo.processInfo.systemUptime

            if isDown {
                // Single tap while latched unlocks (with bounce guard)
                if self.isLatched && now > self.unlatchGuardUntil {
                    self.deactivate(reason: "Unlocked")
                    return
                }
                guard code == 61 else { return }
                self.optionDownAt = now

                // Track triple-tap within 0.75s
                self.tapTimes.append(now)
                self.tapTimes = self.tapTimes.filter { now - $0 < 0.75 }
                if self.tapTimes.count >= 3 && !self.isLatched {
                    self.tapTimes.removeAll()
                    self.holdTimer?.invalidate()
                    self.unlatchGuardUntil = now + 0.35
                    self.activate(latched: true)
                    return
                }

                // Momentary hold (>120ms)
                self.holdTimer?.invalidate()
                self.holdTimer = Timer.scheduledTimer(withTimeInterval: 0.12, repeats: false) { [weak self] _ in
                    guard let self, !self.isActive, !self.isLatched else { return }
                    self.activate(latched: false)
                }
            } else {
                self.holdTimer?.invalidate()
                self.holdTimer = nil
                if self.isActive && !self.isLatched {
                    self.deactivate(reason: "Released")
                }
            }
        }
    }

    func toggleManual() {
        if isActive || isLatched {
            deactivate(reason: "Restored")
        } else {
            activate(latched: true)
        }
    }

    func activate(latched: Bool) {
        guard !isActive else { return }
        isActive = true
        isLatched = latched

        let audio = getMacAudioState()
        savedVolume = audio.vol
        savedMuted = audio.muted
        if let b = buds, b.noiseMode >= 0 {
            savedNoiseMode = b.noiseMode
        }

        if let b = buds, b.isConnected {
            b.setMode(2) // Ambient
        }

        if duckInsteadOfMute || latched {
            setMacVolume(duckPercent, muted: false)
        } else {
            setMacVolume(savedVolume, muted: true)
        }

        showHUD(label: latched ? "Talking (Locked) · Ambient + \(duckPercent)%" : (duckInsteadOfMute ? "Push to Hear · Ambient + \(duckPercent)%" : "Push to Hear · Ambient + Muted"))
    }

    func deactivate(reason: String) {
        guard isActive || isLatched else { return }
        isActive = false
        isLatched = false

        setMacVolume(savedVolume, muted: savedMuted)
        if let b = buds, b.isConnected {
            b.setMode(savedNoiseMode)
        }
        hideHUD()
        DispatchQueue.main.async {
            self.buds?.statusText = self.savedNoiseMode == 1 ? "ANC restored" : (self.savedNoiseMode == 2 ? "Ambient" : "Noise Control Off")
        }
    }

    // MARK: - Audio Helpers

    private func getMacAudioState() -> (vol: Int, muted: Bool) {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        p.arguments = ["-e", "get volume settings"]
        let pipe = Pipe()
        p.standardOutput = pipe
        do {
            try p.run()
            p.waitUntilExit()
            let str = String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
            var vol = 50
            var muted = false
            if let r = str.range(of: "output volume:") {
                let tail = str[r.upperBound...].split(separator: ",").first ?? ""
                vol = Int(tail.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 50
            }
            if str.contains("output muted:true") { muted = true }
            return (vol, muted)
        } catch {
            return (50, false)
        }
    }

    private func setMacVolume(_ vol: Int, muted: Bool) {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        p.arguments = ["-e", "set volume output volume \(max(0, min(100, vol))) output muted \(muted ? "true" : "false")"]
        try? p.run()
    }

    // MARK: - Floating Studio Dark HUD

    private func showHUD(label: String) {
        DispatchQueue.main.async {
            if self.hudWindow == nil {
                let panel = NSPanel(
                    contentRect: NSRect(x: 0, y: 0, width: 310, height: 44),
                    styleMask: [.nonactivatingPanel, .borderless],
                    backing: .buffered,
                    defer: false
                )
                panel.isFloatingPanel = true
                panel.level = .statusBar
                panel.backgroundColor = .clear
                panel.isOpaque = false
                panel.hasShadow = true
                panel.ignoresMouseEvents = true
                panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
                self.hudWindow = panel
            }
            let view = NSHostingView(rootView:
                HStack(spacing: 9) {
                    Circle().fill(Color(red: 0.20, green: 0.83, blue: 0.60)).frame(width: 7, height: 7)
                    Text(label)
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundColor(.white)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(Color(red: 0.07, green: 0.09, blue: 0.12).opacity(0.92))
                .overlay(Capsule().stroke(Color.white.opacity(0.14), lineWidth: 1))
                .clipShape(Capsule())
            )
            self.hudWindow?.contentView = view
            if let screen = NSScreen.main {
                let vf = screen.visibleFrame
                let w: CGFloat = 320, h: CGFloat = 44
                self.hudWindow?.setFrame(NSRect(x: vf.midX - w/2, y: vf.maxY - 76, width: w, height: h), display: true)
            }
            self.hudWindow?.alphaValue = 0
            self.hudWindow?.orderFrontRegardless()
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.16
                self.hudWindow?.animator().alphaValue = 1
            }
        }
    }

    private func hideHUD() {
        DispatchQueue.main.async {
            guard let panel = self.hudWindow else { return }
            NSAnimationContext.runAnimationGroup({ ctx in
                ctx.duration = 0.18
                panel.animator().alphaValue = 0
            }, completionHandler: {
                panel.orderOut(nil)
            })
        }
    }
}
