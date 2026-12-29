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

            Spacer(minLength: 12)

            KeyboardDiagram()
                .accessibilityHidden(true)

            Text("Time to clean")
                .font(.system(size: 30, weight: .semibold, design: .rounded))
                .padding(.top, 18)

            Text("Pause typing while you wipe the keys. Your mouse and trackpad stay available.")
                .font(.system(size: 14))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .lineSpacing(2)
                .frame(maxWidth: 365)
                .padding(.top, 6)

            Picker("Cleaning time", selection: Binding(
                get: { controller.length }, set: controller.selectLength
            )) {
                ForEach(CleaningLength.allCases) { option in
                    Text(option.label).tag(option)
                }
            }
            .labelsHidden()
            .pickerStyle(.segmented)
            .controlSize(.large)
            .padding(.top, 22)

            Text(controller.length == .manual
                 ? "Manual stays paused until you unlock."
                 : "Typing resumes automatically when the timer ends.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .padding(.top, 7)

            if controller.showPermissionHelp {
                permissionCard
                    .padding(.top, 14)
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
                        title: "Keyboard unlock",
                        detail: "Hold Esc for three seconds at any time"
                    )
                }
                .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 12))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.primary.opacity(0.09), lineWidth: 1)
                )
                .padding(.top, 14)
            }

            if let errorMessage = controller.errorMessage {
                Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                    .font(.system(size: 12))
                    .foregroundStyle(.orange)
                    .multilineTextAlignment(.center)
                    .padding(.top, 12)
            }

            Spacer(minLength: 12)

            Button(action: controller.lockButtonPressed) {
                Label(
                    controller.accessibilityGranted ? "Start 3-second countdown" : "Enable Keyboard Lock",
                    systemImage: "lock.fill"
                )
                .font(.system(size: 14, weight: .semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)

            Label("No keystrokes are recorded or saved", systemImage: "checkmark.shield")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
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
                    Button("Check Again", action: controller.refreshPermission)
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

            Text(controller.length == .manual
                 ? "Typing will pause until you unlock."
                 : "Typing will pause for \(controller.length.label).")
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
                .padding(.top, 7)

            Button("Cancel", action: controller.cancelCountdown)
                .keyboardShortcut(.cancelAction)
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

            Text(controller.timeLabel)
                .font(.system(size: 30, weight: .medium, design: .rounded))
                .monospacedDigit()
            Text("Click to unlock or hold Escape for three seconds.")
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
            ForEach(Array(rows.enumerated()), id: \.offset) { line, row in
                HStack(spacing: 6) {
                    ForEach(Array(row.enumerated()), id: \.offset) { column, width in
                        let escape = line == 0 && column == 0
                        RoundedRectangle(cornerRadius: 5)
                            .fill(escape ? Color.accentColor : Color.primary.opacity(0.065))
                            .overlay {
                                if escape {
                                    Image(systemName: "escape")
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(.white)
                                }
                            }
                            .frame(width: 32 * width, height: 23)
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
        GeometryReader { frame in
            ZStack {
                Color(red: 0.035, green: 0.046, blue: 0.069).ignoresSafeArea()
                VStack(spacing: 15) {
                    if frame.size.height > 600 && frame.size.width > 420 {
                        KeyboardDiagram()
                            .accessibilityHidden(true)
                            .padding(.bottom, 10)
                    }

                    if frame.size.height > 310 {
                        Label("Typing paused", systemImage: "lock.fill")
                            .font(.title2.weight(.medium))
                            .foregroundStyle(.secondary)
                    }

                    Text(controller.timeLabel)
                        .font(.system(size: controller.remainingSeconds == nil ? 38 : 68,
                                      weight: .medium, design: .rounded))
                        .monospacedDigit()
                        .minimumScaleFactor(0.5)
                        .lineLimit(1)
                        .foregroundStyle(controller.expiresSoon ? Color.orange : Color.white)
                        .accessibilityLabel(controller.remainingSeconds.map {
                            "Typing resumes in \($0) seconds"
                        } ?? "Manual unlock")

                    if frame.size.height > 260 {
                        Text(controller.expiresSoon ? "Hands off the keys. Typing is about to resume." :
                                (controller.remainingSeconds == nil ? "Unlock when you finish cleaning." :
                                 "Typing resumes when the timer ends."))
                            .foregroundStyle(controller.expiresSoon ? Color.orange : Color.secondary)
                            .multilineTextAlignment(.center)
                    }

                    Button(action: controller.unlock) {
                        Label("Unlock Keyboard", systemImage: "lock.open.fill")
                            .font(.system(size: 15, weight: .semibold))
                            .frame(maxWidth: 220)
                            .padding(.vertical, 8)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .layoutPriority(1)

                    if frame.size.height > 215 {
                        Label("Or hold Escape for 3 seconds", systemImage: "escape")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(20)
            }
        }
        .preferredColorScheme(.dark)
    }
}
