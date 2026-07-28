import SwiftUI

struct AlarmFiringView: View {
    let alarm: Alarm
    var soundManager: SoundManager
    var onDismiss: () -> Void

    @State private var pulseScale: CGFloat = 1.0

    var body: some View {
        ZStack {
            // Full-screen dark gradient background
            LinearGradient(
                colors: [.black, Color(.systemIndigo).opacity(0.7), .black],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 40) {
                Spacer()

                // Pulsing alarm icon
                ZStack {
                    Circle()
                        .fill(.white.opacity(0.08))
                        .frame(width: 200, height: 200)
                        .scaleEffect(pulseScale)
                        .opacity(2.0 - Double(pulseScale))

                    Circle()
                        .fill(.white.opacity(0.12))
                        .frame(width: 140, height: 140)

                    Image(systemName: "alarm.fill")
                        .font(.system(size: 56))
                        .foregroundStyle(.white)
                }

                // Alarm information
                VStack(spacing: 12) {
                    Text(alarm.title)
                        .font(.system(.title, weight: .bold))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)

                    Text(alarm.formattedTime)
                        .font(.system(size: 48, weight: .light, design: .rounded))
                        .foregroundStyle(.white.opacity(0.9))

                    if let calName = alarm.calendarName {
                        Label(calName, systemImage: "calendar")
                            .font(.callout)
                            .foregroundStyle(.white.opacity(0.7))
                    }

                    if alarm.isTimeZoneLocked, let tzID = alarm.lockedTimeZoneID {
                        Text(TimeZone(identifier: tzID)?.abbreviation() ?? tzID)
                            .font(.caption)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(.white.opacity(0.15))
                            .clipShape(Capsule())
                            .foregroundStyle(.white.opacity(0.8))
                    }
                }

                Spacer()

                // Dismiss button
                Button(action: onDismiss) {
                    Text("Dismiss")
                        .font(.title2.bold())
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                }
                .padding(.horizontal, 40)

                Spacer()
                    .frame(height: 60)
            }
        }
        .onAppear {
            startAlarm()
        }
        .onDisappear {
            soundManager.stopSound()
        }
        .statusBarHidden()
    }

    private func startAlarm() {
        // Pulsing animation
        withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) {
            pulseScale = 1.4
        }

        // Play alarm sound on loop
        soundManager.playSound(
            named: alarm.soundName,
            source: alarm.soundSource,
            persistentID: alarm.musicPersistentID,
            loop: true
        )
    }
}
