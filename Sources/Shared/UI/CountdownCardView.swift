import SwiftUI

struct WidgetPlate<S: InsettableShape>: View {
    var shape: S

    var body: some View {
        shape
            .fill(.regularMaterial)
            .overlay {
                shape.strokeBorder(Color.white.opacity(0.28), lineWidth: 0.8)
            }
    }
}

struct CountdownCardView: View {
    let event: CountdownEvent?
    let now: Date
    var drawsChrome = true
    var showsResizeCapsule = false
    var style = FloatingWidgetStyle.standard

    private var usesLightText: Bool {
        style.textColor == nil
            && style.chrome == .solid
            && style.backgroundColor.relativeLuminance < 0.42
            && style.colorOpacity > 0.55
    }

    private var primaryText: Color {
        if let textColor = style.textColor {
            return textColor.color
        }
        return usesLightText ? .white : .primary
    }

    private var secondaryText: Color {
        if style.textColor != nil || usesLightText {
            return primaryText.opacity(0.72)
        }
        return .secondary
    }

    var body: some View {
        GeometryReader { proxy in
            content(showsPrefix: proxy.size.width >= 220)
                .padding(16)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                .foregroundStyle(primaryText)
        }
        .background {
            if drawsChrome {
                WidgetChrome(style: style)
            }
        }
        .overlay {
            BorderCornerCapsule()
                .stroke(
                    Color.black.opacity(0.28),
                    style: StrokeStyle(lineWidth: 6.5, lineCap: .round)
                )
                .overlay {
                    BorderCornerCapsule()
                        .stroke(
                            Color.white.opacity(0.96),
                            style: StrokeStyle(lineWidth: 4.5, lineCap: .round)
                        )
                }
                .opacity(showsResizeCapsule ? 1 : 0)
                .animation(.easeOut(duration: 0.15), value: showsResizeCapsule)
                .allowsHitTesting(false)
        }
    }

    @ViewBuilder
    private func content(showsPrefix: Bool) -> some View {
        if let event {
            if event.isDeleted {
                statusContent(title: "事件已删除", detail: "请重新配置")
            } else if !event.isEnabled {
                statusContent(title: event.name, detail: "事件已停用")
            } else if let target = event.nextOccurrence(after: now) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(showsPrefix ? "距离\(event.name)还有" : event.name)
                        .font(.subheadline.weight(.medium))
                        .lineLimit(1)

                    Text(
                        timerInterval: now ... target,
                        countsDown: true,
                        showsHours: true
                    )
                    .font(.system(size: 34, weight: .medium, design: .rounded))
                    .monospacedDigit()
                    .minimumScaleFactor(0.55)
                    .lineLimit(1)

                    if showsPrefix {
                        Text(target, format: .dateTime.month().day().hour().minute())
                            .font(.caption)
                            .foregroundStyle(secondaryText)
                    }
                }
            } else {
                statusContent(title: event.name, detail: "事件已结束")
            }
        } else {
            statusContent(title: "尚未选择事件", detail: "请重新配置")
        }
    }

    private func statusContent(title: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
                .lineLimit(1)
            Text(detail)
                .font(.subheadline)
                .foregroundStyle(secondaryText)
        }
    }
}

private struct WidgetChrome: View {
    var style: FloatingWidgetStyle

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: BorderCornerCapsule.cornerRadius, style: .continuous)
    }

    var body: some View {
        switch style.chrome {
        case .system:
            WidgetPlate(shape: shape)
                .overlay {
                    shape.fill(style.backgroundColor.color.opacity(style.colorOpacity))
                }
        case .liquidGlass:
            LiquidGlassPlate(
                tint: style.backgroundColor.color,
                tintOpacity: style.colorOpacity
            )
        case .blur:
            BlurPlate(style: style)
        case .solid:
            shape
                .fill(style.backgroundColor.color.opacity(style.colorOpacity))
                .overlay {
                    shape.strokeBorder(Color.white.opacity(0.28), lineWidth: 0.8)
                }
        }
    }
}

private struct LiquidGlassPlate: View {
    var tint: Color
    var tintOpacity: Double

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: BorderCornerCapsule.cornerRadius, style: .continuous)
    }

    var body: some View {
        if #available(macOS 26.0, *) {
            let amount = min(max(tintOpacity, 0), 1)
            Color.clear
                .glassEffect(
                    amount > 0.001 ? .regular.tint(tint.opacity(amount)) : .regular,
                    in: shape
                )
        } else {
            shape
                .fill(.ultraThinMaterial)
                .overlay {
                    shape.fill(tint.opacity(min(max(tintOpacity, 0), 1) * 0.45))
                }
                .overlay {
                    shape.strokeBorder(Color.white.opacity(0.35), lineWidth: 0.8)
                }
        }
    }
}

private struct BlurPlate: View {
    var style: FloatingWidgetStyle

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: BorderCornerCapsule.cornerRadius, style: .continuous)
    }

    var body: some View {
        let radius = min(max(style.blurRadius, 0), 40)
        shape
            .fill(material(for: radius))
            .overlay {
                shape.fill(Color.white.opacity(radius / 40 * 0.28))
            }
            .overlay {
                shape.fill(style.backgroundColor.color.opacity(style.colorOpacity))
            }
            .overlay {
                shape.strokeBorder(Color.white.opacity(0.28), lineWidth: 0.8)
            }
    }

    private func material(for radius: Double) -> Material {
        switch radius {
        case ..<8:
            .ultraThin
        case ..<16:
            .thin
        case ..<24:
            .regular
        case ..<32:
            .thick
        default:
            .ultraThick
        }
    }
}

extension WidgetColor {
    var color: Color {
        Color(.sRGB, red: red, green: green, blue: blue, opacity: opacity)
    }
}

private struct BorderCornerCapsule: Shape {
    static let cornerRadius: CGFloat = 22

    func path(in rect: CGRect) -> Path {
        let inset: CGFloat = 3.5
        let innerRect = rect.insetBy(dx: inset, dy: inset)
        guard innerRect.width > 1, innerRect.height > 1 else { return Path() }

        let source = RoundedRectangle(
            cornerRadius: max(Self.cornerRadius - inset, 1),
            style: .continuous
        )
        .path(in: innerRect)
        let samples = Self.samples(along: source)
        guard
            let total = samples.last?.distance,
            total > 0,
            let nearest = samples.min(by: { lhs, rhs in
                lhs.point.distanceSquared(to: CGPoint(x: rect.maxX, y: rect.maxY))
                    < rhs.point.distanceSquared(to: CGPoint(x: rect.maxX, y: rect.maxY))
            })
        else {
            return Path()
        }

        let halfLength: CGFloat = 14
        return source.trimmedPath(
            from: max(nearest.distance - halfLength, 0) / total,
            to: min(nearest.distance + halfLength, total) / total
        )
    }

    private static func samples(along path: Path) -> [Sample] {
        var samples: [Sample] = []
        var cursor = CGPoint.zero
        var distance: CGFloat = 0

        path.forEach { element in
            let end: CGPoint
            switch element {
            case .move(let point):
                cursor = point
                samples.append(Sample(point: point, distance: distance))
                return
            case .line(let point):
                end = point
                samples.append(contentsOf: linearSamples(from: cursor, to: end, distance: &distance))
            case .quadCurve(let point, let control):
                end = point
                samples.append(
                    contentsOf: curveSamples(
                        from: cursor,
                        control1: control,
                        control2: control,
                        to: end,
                        distance: &distance
                    )
                )
            case .curve(let point, let control1, let control2):
                end = point
                samples.append(
                    contentsOf: curveSamples(
                        from: cursor,
                        control1: control1,
                        control2: control2,
                        to: end,
                        distance: &distance
                    )
                )
            case .closeSubpath:
                return
            }
            cursor = end
        }
        return samples
    }

    private static func linearSamples(
        from start: CGPoint,
        to end: CGPoint,
        distance: inout CGFloat
    ) -> [Sample] {
        distance += hypot(end.x - start.x, end.y - start.y)
        return [Sample(point: end, distance: distance)]
    }

    private static func curveSamples(
        from start: CGPoint,
        control1: CGPoint,
        control2: CGPoint,
        to end: CGPoint,
        distance: inout CGFloat
    ) -> [Sample] {
        var samples: [Sample] = []
        var previous = start
        for step in 1 ... 12 {
            let progress = CGFloat(step) / 12
            let point = cubicPoint(
                progress,
                start: start,
                control1: control1,
                control2: control2,
                end: end
            )
            distance += hypot(point.x - previous.x, point.y - previous.y)
            samples.append(Sample(point: point, distance: distance))
            previous = point
        }
        return samples
    }

    private static func cubicPoint(
        _ progress: CGFloat,
        start: CGPoint,
        control1: CGPoint,
        control2: CGPoint,
        end: CGPoint
    ) -> CGPoint {
        let inverse = 1 - progress
        return CGPoint(
            x: inverse * inverse * inverse * start.x
                + 3 * inverse * inverse * progress * control1.x
                + 3 * inverse * progress * progress * control2.x
                + progress * progress * progress * end.x,
            y: inverse * inverse * inverse * start.y
                + 3 * inverse * inverse * progress * control1.y
                + 3 * inverse * progress * progress * control2.y
                + progress * progress * progress * end.y
        )
    }
}

private struct Sample {
    var point: CGPoint
    var distance: CGFloat
}

private extension CGPoint {
    func distanceSquared(to other: CGPoint) -> CGFloat {
        let dx = x - other.x
        let dy = y - other.y
        return dx * dx + dy * dy
    }
}
