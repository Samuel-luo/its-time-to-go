import SwiftUI

/// A full-screen arrival moment: deep space, aurora, drifting stardust and a
/// slow rotating halo around the event time.
struct EventAlertView: View {
    let event: CountdownEvent
    let onDismiss: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var appeared = false
    @State private var closing = false
    @State private var ringRotation = 0.0
    @State private var breathe = false
    @State private var pulse = false
    @State private var hoverClose = false

    var body: some View {
        GeometryReader { proxy in
            let hero = min(max(min(proxy.size.width, proxy.size.height) * 0.46, 300), 520)

            ZStack {
                AlertBackdrop()

                VStack(spacing: 0) {
                    Spacer(minLength: 20)

                    halo(hero: hero)

                    eventName
                        .padding(.top, 30)

                    detail
                        .padding(.top, 12)

                    Spacer(minLength: 22)

                    closeButton
                    hint
                        .padding(.top, 12)
                        .padding(.bottom, max(18, proxy.size.height * 0.03))
                }
                .padding(.horizontal, 32)
                .opacity(appeared ? 1 : 0)
                .scaleEffect(appeared ? 1 : 0.94)
                .offset(y: appeared ? 0 : 16)
                .blur(radius: appeared ? 0 : 8)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .ignoresSafeArea()
        .background(Color.black)
        .contentShape(Rectangle())
        .onTapGesture { dismiss() }
        .onExitCommand { dismiss() }
        .onAppear(perform: animateIn)
    }

    // MARK: - Content

    private func halo(hero: CGFloat) -> some View {
        let timeSize = hero * 0.22

        return ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Palette.cyan.opacity(0.2),
                            Palette.violet.opacity(0.08),
                            .clear
                        ],
                        center: .center,
                        startRadius: 0,
                        endRadius: hero * 0.58
                    )
                )
                .frame(width: hero * 1.08, height: hero * 1.08)
                .blur(radius: 46)
                .scaleEffect(breathe ? 1.06 : 0.94)
                .opacity(breathe ? 0.9 : 0.55)

            Circle()
                .strokeBorder(.white.opacity(0.06), lineWidth: 1)
                .frame(width: hero, height: hero)

            Circle()
                .strokeBorder(
                    AngularGradient(
                        colors: [
                            Palette.cyan,
                            Palette.violet,
                            Palette.magenta,
                            Palette.cyan
                        ],
                        center: .center
                    ),
                    lineWidth: 1.2
                )
                .frame(width: hero, height: hero)
                .rotationEffect(.degrees(ringRotation))
                .shadow(color: Palette.cyan.opacity(0.5), radius: 18)

            Circle()
                .strokeBorder(Palette.cyan.opacity(0.22), lineWidth: 0.8)
                .frame(width: hero * 0.92, height: hero * 0.92)
                .rotationEffect(.degrees(-ringRotation * 0.6))

            ForEach(0..<3, id: \.self) { index in
                Circle()
                    .fill(Palette.orbitColors[index])
                    .frame(width: 5, height: 5)
                    .offset(y: -hero / 2)
                    .rotationEffect(.degrees(Double(index) * 120 + ringRotation))
                    .shadow(color: Palette.orbitColors[index].opacity(0.9), radius: 8)
            }

            Circle()
                .strokeBorder(Palette.cyan.opacity(0.4), lineWidth: 1)
                .frame(width: hero, height: hero)
                .scaleEffect(pulse ? 1.55 : 0.9)
                .opacity(pulse ? 0 : 0.6)

            VStack(spacing: 6) {
                Text(timeText)
                    .font(.system(size: timeSize, weight: .black, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.white, Palette.ice, .white],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .shadow(color: Palette.cyan.opacity(0.45), radius: 30)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)

                Text("倒计时结束")
                    .font(.system(size: 9, weight: .semibold, design: .rounded))
                    .tracking(6)
                    .foregroundStyle(.white.opacity(0.34))
            }
        }
        .frame(width: hero * 1.2, height: hero * 1.2)
    }

    private var eventName: some View {
        Text(event.name.isEmpty ? "未命名事件" : event.name)
            .font(.system(size: 38, weight: .semibold, design: .serif))
            .foregroundStyle(.white)
            .multilineTextAlignment(.center)
            .lineLimit(2)
            .minimumScaleFactor(0.6)
            .shadow(color: .black.opacity(0.55), radius: 24, y: 8)
    }

    private var detail: some View {
        HStack(spacing: 10) {
            Text(event.recurrence.title)
            Text("·").foregroundStyle(.white.opacity(0.25))
            Text(dateText)
        }
        .font(.system(size: 13, weight: .medium, design: .rounded))
        .foregroundStyle(.white.opacity(0.48))
    }

    private var closeButton: some View {
        Button(action: dismiss) {
            HStack(spacing: 8) {
                Text("知道了")
                Image(systemName: "arrow.right")
                    .font(.system(size: 11, weight: .semibold))
            }
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 24)
            .padding(.vertical, 13)
            .background(Capsule().fill(.white.opacity(hoverClose ? 0.16 : 0.09)))
            .overlay(
                Capsule().strokeBorder(
                    LinearGradient(
                        colors: [
                            Palette.cyan.opacity(0.65),
                            Palette.violet.opacity(0.4)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
            )
            .shadow(
                color: Palette.cyan.opacity(hoverClose ? 0.35 : 0.16),
                radius: hoverClose ? 26 : 16
            )
            .scaleEffect(hoverClose ? 1.03 : 1)
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.2)) {
                hoverClose = hovering
            }
        }
        .keyboardShortcut(.cancelAction)
        .help("关闭提示")
    }

    private var hint: some View {
        Text("点击任意位置或按 Esc 关闭")
            .font(.system(size: 11, weight: .medium, design: .rounded))
            .tracking(1)
            .foregroundStyle(.white.opacity(0.28))
    }

    // MARK: - Values

    private var timeText: String {
        event.targetDate.formatted(.dateTime.hour().minute())
    }

    private var dateText: String {
        let calendar = Calendar.current
        if calendar.isDateInToday(event.targetDate) {
            return "今天"
        }
        if calendar.isDateInTomorrow(event.targetDate) {
            return "明天"
        }
        return event.targetDate.formatted(
            .dateTime.year().month().day().weekday(.wide)
        )
    }

    // MARK: - Motion

    private func animateIn() {
        withAnimation(.easeOut(duration: 0.55)) {
            appeared = true
        }

        guard !reduceMotion else { return }

        withAnimation(.linear(duration: 18).repeatForever(autoreverses: false)) {
            ringRotation = 360
        }
        withAnimation(.easeInOut(duration: 2.8).repeatForever(autoreverses: true)) {
            breathe = true
        }
        withAnimation(.easeOut(duration: 3.6).repeatForever(autoreverses: false)) {
            pulse = true
        }
    }

    private func dismiss() {
        guard !closing else { return }
        closing = true

        withAnimation(.easeIn(duration: 0.2)) {
            appeared = false
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            onDismiss()
        }
    }
}

// MARK: - Backdrop

private struct AlertBackdrop: View {
    var body: some View {
        ZStack {
            Color.black

            LinearGradient(
                colors: [
                    Color(red: 0.03, green: 0.04, blue: 0.09),
                    Color(red: 0.06, green: 0.02, blue: 0.1),
                    .black
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            AuroraBlob(
                color: Palette.cyan,
                size: 720,
                offset: CGSize(width: -420, height: -280),
                duration: 9
            )
            AuroraBlob(
                color: Palette.violet,
                size: 780,
                offset: CGSize(width: 430, height: 250),
                duration: 11
            )
            AuroraBlob(
                color: Palette.magenta,
                size: 520,
                offset: CGSize(width: 0, height: 390),
                duration: 8
            )

            Starfield()

            RadialGradient(
                colors: [.clear, .black.opacity(0.62)],
                center: .center,
                startRadius: 200,
                endRadius: 1000
            )
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

private struct AuroraBlob: View {
    let color: Color
    let size: CGFloat
    let offset: CGSize
    let duration: Double

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var drifting = false

    var body: some View {
        Circle()
            .fill(
                RadialGradient(
                    colors: [color.opacity(0.32), color.opacity(0.08), .clear],
                    center: .center,
                    startRadius: 0,
                    endRadius: size * 0.5
                )
            )
            .frame(width: size, height: size)
            .blur(radius: size * 0.12)
            .offset(
                x: offset.width + (drifting ? 42 : -42),
                y: offset.height + (drifting ? -28 : 28)
            )
            .animation(
                .easeInOut(duration: duration).repeatForever(autoreverses: true),
                value: drifting
            )
            .onAppear {
                guard !reduceMotion else { return }
                drifting = true
            }
    }
}

private struct Starfield: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: reduceMotion)) { timeline in
            Canvas { context, size in
                let time = timeline.date.timeIntervalSinceReferenceDate
                let count = 120

                for index in 0..<count {
                    let seedX = Self.random(index * 13 + 1)
                    let seedY = Self.random(index * 37 + 7)
                    let speed = 2.0 + Self.random(index * 7 + 3) * 5.0
                    let radius = 0.4 + Self.random(index * 17 + 5) * 1.6

                    let x = seedX * size.width + sin(time * 0.15 + Double(index)) * 10
                    let rawY = seedY * size.height - time * speed
                    let wrappedY = rawY.truncatingRemainder(dividingBy: size.height)
                    let y = wrappedY < 0 ? wrappedY + size.height : wrappedY
                    let twinkle = 0.25 + 0.75 * (0.5 + 0.5 * sin(time * 1.4 + Double(index) * 1.7))

                    let rect = CGRect(x: x, y: y, width: radius, height: radius)
                    context.fill(
                        Path(ellipseIn: rect),
                        with: .color(.white.opacity(0.35 * twinkle))
                    )
                }
            }
        }
        .allowsHitTesting(false)
    }

    private static func random(_ seed: Int) -> Double {
        let value = sin(Double(seed) * 12.9898) * 43758.5453
        return value - floor(value)
    }
}

private enum Palette {
    static let cyan = Color(red: 0.36, green: 0.91, blue: 1.0)
    static let violet = Color(red: 0.62, green: 0.49, blue: 1.0)
    static let magenta = Color(red: 1.0, green: 0.42, blue: 0.83)
    static let ice = Color(red: 0.75, green: 0.96, blue: 1.0)

    static let orbitColors: [Color] = [cyan, violet, magenta]
}
