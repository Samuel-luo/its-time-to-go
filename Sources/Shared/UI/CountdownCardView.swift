import SwiftUI

struct CountdownCardView: View {
    let event: CountdownEvent?
    let now: Date
    var displaysResizeHandle = false

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .bottomTrailing) {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.accentColor.opacity(0.28),
                                Color.accentColor.opacity(0.12),
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )

                content(showsPrefix: proxy.size.width >= 220)
                    .padding(20)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)

                if displaysResizeHandle {
                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .padding(10)
                }
            }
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
                        .font(.headline)
                        .lineLimit(1)

                    Text(
                        timerInterval: now ... target,
                        countsDown: true,
                        showsHours: true
                    )
                    .font(.system(size: 34, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .minimumScaleFactor(0.55)
                    .lineLimit(1)

                    if showsPrefix {
                        Text(target, format: .dateTime.month().day().hour().minute())
                            .font(.caption)
                            .foregroundStyle(.secondary)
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
                .foregroundStyle(.secondary)
        }
    }
}
