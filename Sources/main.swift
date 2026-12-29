import AppKit
import SwiftUI

struct PopoverView: View {
    @ObservedObject var buds: BudsController
    @ObservedObject var pth: PushToHearController
    var onQuit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 9)
                        .fill(buds.isConnected ? Color.primary.opacity(0.92) : Color.primary.opacity(0.14))
                        .frame(width: 30, height: 30)
                    Image(systemName: "earbuds")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(buds.isConnected ? Color(NSColor.windowBackgroundColor) : .secondary)
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text(buds.deviceName)
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .lineLimit(1)
                    HStack(spacing: 5) {
                        Circle()
                            .fill(buds.isConnected ? Color.green : Color.orange)
                            .frame(width: 5.5, height: 5.5)
                        Text(buds.statusText)
                            .font(.system(size: 9.5, weight: .medium))
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }
                }
                Spacer()
                Button(action: { buds.refreshDevice() }) {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                .help("Refresh Bluetooth status")
            }

            // Noise Control Selector
            HStack(spacing: 6) {
                modePill("Off", mode: 0, icon: "speaker.slash")
                modePill("ANC", mode: 1, icon: "ear.trianglebadge.exclamationmark")
                modePill("Ambient", mode: 2, icon: "waveform")
            }

            // ANC Level + Quick Presets
            HStack(spacing: 6) {
                Text("ANC")
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundColor(.secondary)
                Spacer()
                chipButton("Low", active: buds.ancLevel == 0) { buds.setAncLevel(0) }
                chipButton("High", active: buds.ancLevel == 1) { buds.setAncLevel(1) }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(Color.primary.opacity(0.04))
            .clipShape(RoundedRectangle(cornerRadius: 10))

            // Equalizer Grid
            VStack(alignment: .leading, spacing: 6) {
                Text("EQUALIZER")
                    .font(.system(size: 8.5, weight: .bold))
                    .foregroundColor(.secondary)
                    .tracking(0.8)
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 6) {
                    ForEach(0..<BudsController.eqNames.count, id: \.self) { i in
                        chipButton(BudsController.eqNames[i], active: buds.eqPreset == i) {
                            buds.setEqualizer(i)
                        }
                    }
                }
            }

            // Toggles
            VStack(spacing: 8) {
                HStack {
                    Image(systemName: "person.wave.2")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                        .frame(width: 14)
                    Text("Voice Detect")
                        .font(.system(size: 11, weight: .medium))
                    Spacer()
                    Toggle("", isOn: Binding(get: { buds.voiceDetectOn }, set: { buds.setVoiceDetect($0) }))
                        .toggleStyle(.switch)
                        .controlSize(.mini)
                        .labelsHidden()
                }
                Divider().opacity(0.45)
                HStack {
                    Image(systemName: "hand.tap")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                        .frame(width: 14)
                    Text("Lock Touchpad")
                        .font(.system(size: 11, weight: .medium))
                    Spacer()
                    Toggle("", isOn: Binding(get: { buds.touchLocked }, set: { buds.setTouchLock($0) }))
                        .toggleStyle(.switch)
                        .controlSize(.mini)
                        .labelsHidden()
                }
            }
            .padding(10)
            .background(Color.primary.opacity(0.04))
            .clipShape(RoundedRectangle(cornerRadius: 10))

            // Push to Hear card
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(pth.isActive ? Color.green : (pth.enabled ? Color.accentColor : Color.secondary.opacity(0.4)))
                        .frame(width: 6, height: 6)
                    Text("Push to Hear")
                        .font(.system(size: 11, weight: .semibold))
                    Spacer()
                    Toggle("", isOn: $pth.enabled)
                        .toggleStyle(.switch)
                        .controlSize(.mini)
                        .labelsHidden()
                }
                if !pth.hasAccessibility {
                    Button(action: { pth.requestAccessibility() }) {
                        HStack(spacing: 4) {
                            Image(systemName: "lock.open.fill").font(.system(size: 9))
                            Text("Enable Accessibility for Right ⌥")
                                .font(.system(size: 9.5, weight: .medium))
                            Spacer()
                        }
                        .foregroundColor(.orange)
                    }
                    .buttonStyle(.plain)
                } else {
                    HStack(spacing: 6) {
                        chipButton("Duck \(pth.duckPercent)%", active: pth.duckInsteadOfMute) { pth.duckInsteadOfMute = true }
                        chipButton("Mute", active: !pth.duckInsteadOfMute) { pth.duckInsteadOfMute = false }
                        chipButton(pth.isActive ? "Stop" : "Talk", active: pth.isActive) { pth.toggleManual() }
                    }
                    Text("Hold Right ⌥ to hear · Triple-tap to lock")
                        .font(.system(size: 8.8))
                        .foregroundColor(.secondary)
                }
            }
            .padding(10)
            .background(Color.primary.opacity(0.04))
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(pth.isActive ? Color.green.opacity(0.45) : Color.clear, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 10))

            // Presets row
            HStack(spacing: 6) {
                presetPill("Focus") { buds.applyPreset("focus") }
                presetPill("Cinema") { buds.applyPreset("cinema") }
                presetPill("Night") { buds.applyPreset("night") }
            }

            Divider().opacity(0.4)

            HStack {
                Text("100% local · Bluetooth SPP")
                    .font(.system(size: 9.5))
                    .foregroundColor(.secondary)
                Spacer()
                Button("Quit", action: onQuit)
                    .buttonStyle(.plain)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(.secondary)
            }
        }
        .padding(14)
        .frame(width: 288)
        .onAppear { buds.refreshDevice() }
    }

    private func modePill(_ title: String, mode: Int, icon: String) -> some View {
        let active = buds.noiseMode == mode
        return Button(action: { buds.setMode(mode) }) {
            VStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .semibold))
                Text(title)
                    .font(.system(size: 10, weight: .semibold))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(active ? Color.accentColor.opacity(0.20) : Color.primary.opacity(0.05))
            .foregroundColor(active ? .accentColor : .primary)
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(active ? Color.accentColor.opacity(0.45) : Color.clear, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
    }

    private func chipButton(_ title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 10, weight: .semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 4.5)
                .background(active ? Color.primary.opacity(0.88) : Color.primary.opacity(0.06))
                .foregroundColor(active ? Color(NSColor.windowBackgroundColor) : .primary)
                .clipShape(RoundedRectangle(cornerRadius: 7))
        }
        .buttonStyle(.plain)
    }

    private func presetPill(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 10, weight: .medium))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 5)
                .background(Color.primary.opacity(0.05))
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var popover: NSPopover!
    private let buds = BudsController()
    private lazy var pth = PushToHearController(buds: buds)

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let btn = statusItem.button {
            if let img = NSImage(systemSymbolName: "earbuds", accessibilityDescription: "Buds Bar") {
                img.isTemplate = true
                btn.image = img
            } else {
                btn.title = "🎧"
            }
            btn.target = self
            btn.action = #selector(togglePopover)
        }
        popover = NSPopover()
        popover.behavior = .transient
        popover.contentViewController = NSHostingController(
            rootView: PopoverView(buds: buds, pth: pth, onQuit: { NSApp.terminate(nil) })
        )
    }

    @objc private func togglePopover() {
        guard let btn = statusItem.button else { return }
        if popover.isShown {
            popover.performClose(nil)
        } else {
            buds.refreshDevice()
            NSApp.activate(ignoringOtherApps: true)
            popover.show(relativeTo: btn.bounds, of: btn, preferredEdge: .minY)
        }
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
