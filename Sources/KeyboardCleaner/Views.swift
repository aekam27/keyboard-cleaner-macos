import AppKit
import SwiftUI

struct ContentView: View {
    @ObservedObject var controller: CleanerController

    var body: some View {
        ZStack {
            Color(nsColor: .windowBackgroundColor)
                .ignoresSafeArea()

            switch controller.phase {
            case .ready:
                readyView
            case .countdown(let value):
                countdownView(value: value)
            case .locked:
                lockedInMainWindowView
            }
        }
    }

    private var readyView: some View {
        VStack(spacing: 0) {
            HStack {
                StatusBadge(
                    title: controller.accessibilityGranted ? "Ready" : "Setup required",
                    color: controller.accessibilityGranted ? .green : .orange
                )
                Spacer()
                Text("KEYBOARD CLEANER")
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(1.25)
                    .foregroundStyle(.tertiary)
            }

            Spacer(minLength: 22)

            KeyboardDiagram()

            Text("Clean your keyboard safely")
                .font(.system(size: 28, weight: .semibold))
                .padding(.top, 26)

            Text("Temporarily block every key while you wipe down your keyboard. Your mouse remains available to unlock it.")
                .font(.system(size: 14))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
                .frame(maxWidth: 390)
                .padding(.top, 9)

            if controller.showPermissionHelp {
                permissionCard
                    .padding(.top, 24)
            } else {
                VStack(spacing: 0) {
                    DetailRow(
                        icon: "cursorarrow.click.2",
                        title: "Mouse unlock",
                        detail: "Use the on-screen button when you’re done"
                    )
                    Divider().padding(.leading, 43)
                    DetailRow(
                        icon: "escape",
                        title: "Emergency unlock",
                        detail: "Hold Esc for three seconds at any time"
                    )
                }
                .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 12))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.primary.opacity(0.09), lineWidth: 1)
                )
                .padding(.top, 24)
            }

            if let errorMessage = controller.errorMessage {
                Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                    .font(.system(size: 12))
                    .foregroundStyle(.orange)
                    .multilineTextAlignment(.center)
                    .padding(.top, 12)
            }

            Spacer(minLength: 18)

            Button(action: controller.lockButtonPressed) {
                Label(
                    controller.accessibilityGranted ? "Lock Keyboard" : "Enable Keyboard Lock",
                    systemImage: "lock.fill"
                )
                .font(.system(size: 14, weight: .semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .keyboardShortcut(.defaultAction)

            Label("No keystrokes are recorded or saved", systemImage: "checkmark.shield")
                .font(.system(size: 11))
                .foregroundStyle(.tertiary)
                .padding(.top, 11)
        }
        .padding(.horizontal, 42)
        .padding(.top, 26)
        .padding(.bottom, 24)
    }

    private var permissionCard: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "hand.raised.fill")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(.orange)
                .frame(width: 22)

            VStack(alignment: .leading, spacing: 5) {
                Text("Allow Accessibility access")
                    .font(.system(size: 13, weight: .semibold))
                Text("In Privacy & Security, enable Keyboard Cleaner, then return here.")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 8) {
                    Button("Open Settings", action: controller.openAccessibilitySettings)
                    Button("Check Again") {
                        controller.refreshPermission()
                        if controller.accessibilityGranted {
                            controller.startCountdown()
                        }
                    }
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .padding(.top, 4)
            }
            Spacer(minLength: 0)
        }
        .padding(13)
        .background(Color.orange.opacity(0.07), in: RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.orange.opacity(0.18), lineWidth: 1)
        )
    }

    private func countdownView(value: Int) -> some View {
        VStack(spacing: 0) {
            StatusBadge(title: "Locking", color: .orange)

            Spacer()

            ZStack {
                Circle()
                    .stroke(Color.primary.opacity(0.08), lineWidth: 8)
                Circle()
                    .trim(from: 0, to: CGFloat(value) / 3)
                    .stroke(
                        Color.accentColor,
                        style: StrokeStyle(lineWidth: 8, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                Text("\(value)")
                    .font(.system(size: 68, weight: .medium, design: .rounded))
                    .contentTransition(.numericText())
            }
            .frame(width: 154, height: 154)

            Text("Hands off the keyboard")
                .font(.system(size: 25, weight: .semibold))
                .padding(.top, 28)

            Text("The keyboard will lock when the countdown finishes.")
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
                .padding(.top, 7)

            Button("Cancel", action: controller.cancelCountdown)
                .buttonStyle(.bordered)
                .controlSize(.large)
                .padding(.top, 26)

            Spacer()
        }
        .padding(32)
    }

    private var lockedInMainWindowView: some View {
        VStack(spacing: 18) {
            Image(systemName: "lock.fill")
                .font(.system(size: 27, weight: .medium))
                .foregroundStyle(Color.accentColor)
                .frame(width: 64, height: 64)
                .background(Color.accentColor.opacity(0.10), in: Circle())

            Text("Keyboard is locked")
                .font(.system(size: 26, weight: .semibold))

            Text("Use your mouse to unlock it.")
                .font(.system(size: 13))
                .foregroundStyle(.secondary)

            Button("Unlock Keyboard", action: controller.unlock)
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .padding(.top, 8)
        }
    }
}

private struct StatusBadge: View {
    let title: String
    let color: Color

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(color)
                .frame(width: 7, height: 7)
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color.primary.opacity(0.045), in: Capsule())
        .overlay(Capsule().stroke(Color.primary.opacity(0.07), lineWidth: 1))
    }
}

private struct DetailRow: View {
    let icon: String
    let title: String
    let detail: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Color.accentColor)
                .frame(width: 30, height: 30)
                .background(Color.accentColor.opacity(0.09), in: RoundedRectangle(cornerRadius: 7))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                Text(detail)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 10)
    }
}

private struct KeyboardDiagram: View {
    private let rows: [[CGFloat]] = [
        Array(repeating: 1, count: 9),
        [1.25, 1, 1, 1, 1, 1, 1, 1.25],
        [1.55, 1, 1, 1, 1, 1, 1.55],
        [1.2, 1.2, 4.15, 1.2, 1.2]
    ]

    var body: some View {
        VStack(spacing: 6) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                HStack(spacing: 6) {
                    ForEach(Array(row.enumerated()), id: \.offset) { _, width in
                        RoundedRectangle(cornerRadius: 5)
                            .fill(Color.primary.opacity(0.065))
                            .frame(width: 32 * width, height: 27)
                            .overlay(
                                RoundedRectangle(cornerRadius: 5)
                                    .stroke(Color.primary.opacity(0.11), lineWidth: 1)
                            )
                    }
                }
            }
        }
        .padding(20)
        .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.primary.opacity(0.09), lineWidth: 1)
        )
    }
}

struct CleaningOverlayView: View {
    @ObservedObject var controller: CleanerController

    var body: some View {
        ZStack {
            Color(red: 0.035, green: 0.042, blue: 0.052)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                HStack(spacing: 7) {
                    Circle()
                        .fill(Color(red: 0.33, green: 0.80, blue: 0.98))
                        .frame(width: 7, height: 7)
                    Text("KEYBOARD LOCKED")
                        .font(.system(size: 10, weight: .semibold))
                        .tracking(1.2)
                }
                .foregroundStyle(.secondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Color.white.opacity(0.055), in: Capsule())
                .overlay(Capsule().stroke(Color.white.opacity(0.08), lineWidth: 1))

                KeyboardDiagram()
                    .padding(.top, 34)

                Text("Your keyboard is paused")
                    .font(.system(size: 34, weight: .semibold))
                    .padding(.top, 32)

                Text("Clean it now. Every key press is being ignored until you unlock.")
                    .font(.system(size: 15))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.top, 9)

                Button(action: controller.unlock) {
                    Label("Unlock Keyboard", systemImage: "lock.open.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .frame(width: 220)
                        .padding(.vertical, 7)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .padding(.top, 30)

                HStack(spacing: 7) {
                    Text("esc")
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 4)
                        .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 5))
                        .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color.white.opacity(0.10)))
                    Text("Hold for 3 seconds to unlock")
                }
                .font(.system(size: 11))
                .foregroundStyle(.tertiary)
                .padding(.top, 18)
            }
            .padding(52)
        }
        .preferredColorScheme(.dark)
    }
}
