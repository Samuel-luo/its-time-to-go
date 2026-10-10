import SwiftUI

struct DesktopWidgetsView: View {
    @ObservedObject var store: EventStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("系统桌面小组件")
                        .font(.title2.bold())
                    Text("桌面小组件由 macOS 管理，需要在系统的小组件面板中手动添加。")
                        .foregroundStyle(.secondary)
                }

                GroupBox("添加方式") {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("在桌面空白处点按右键", systemImage: "1.circle.fill")
                        Label("选择“编辑小组件”", systemImage: "2.circle.fill")
                        Label("搜索“Its Time To Go”并添加", systemImage: "3.circle.fill")
                        Label("编辑小组件，为每个实例选择一个事件", systemImage: "4.circle.fill")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 6)
                }

                if let previewEvent = store.activeEvents.first {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("内容预览")
                            .font(.headline)
                        TimelineView(.periodic(from: .now, by: 1)) { context in
                            CountdownCardView(event: previewEvent, now: context.date)
                        }
                        .frame(width: 280, height: 160)
                    }
                }

                Text("事件名称或时间在 App 中修改后，桌面小组件会自动读取最新内容。")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            .padding(24)
            .frame(maxWidth: 680, alignment: .leading)
        }
        .navigationTitle("桌面小组件")
    }
}
