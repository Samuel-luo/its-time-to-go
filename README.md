# Its Time To Go

一个原生 macOS 倒计时应用，用于在系统桌面小组件和置顶悬浮小组件中展示距离事件发生的剩余时间。

## 当前功能

- 创建、编辑、停用和删除倒计时事件
- 支持单次、每天和每周重复
- 同一种 WidgetKit 小组件可添加多个实例，并分别选择不同事件
- 在 App 中修改事件后同步刷新桌面小组件
- 从 App 中添加任意多个置顶悬浮小组件
- 拖动悬浮小组件主体调整位置
- 仅从悬浮小组件右下角调整大小
- 自动保存悬浮小组件的位置、尺寸和显示状态
- 删除事件后，桌面与悬浮小组件统一显示“事件已删除”

## 两类小组件

### 系统桌面小组件

桌面小组件基于 WidgetKit，由用户通过 macOS 的“编辑小组件”面板手动添加。每个实例可以选择一个已在 App 中创建的事件。

macOS 不允许 App 主动添加、移动或删除系统桌面小组件。

### 悬浮小组件

悬浮小组件基于 `NSPanel`，通过 App 中的“添加悬浮小组件”按钮创建。它显示在普通窗口上方：

- 除右下角外的区域都用于拖动
- 右下角是唯一的缩放区域
- 事件内容和关联关系仍在 App 中管理

## 环境要求

- macOS 14 或更高版本
- Xcode 16 或更高版本
- [XcodeGen](https://github.com/yonaskolb/XcodeGen)

## 生成并运行工程

```bash
xcodegen generate
open ItsTimeToGo.xcodeproj
```

运行单元测试：

```bash
xcodebuild -project ItsTimeToGo.xcodeproj -scheme ItsTimeToGo test
```

项目当前在 `project.yml` 中配置了开发团队。更换团队时需要同步修改 `DEVELOPMENT_TEAM`。App 和 Widget Extension 使用以下 App Group：

```text
$(TeamIdentifierPrefix)com.luoshuneng.ItsTimeToGo
```

构建时会自动将 `$(TeamIdentifierPrefix)` 展开为当前开发团队 ID，确保 macOS 沙盒允许主应用与 Widget Extension 访问同一容器。

如果使用自己的 Bundle ID，只需要修改：

- `project.yml`

## 数据与同步

事件和悬浮组件状态保存在 App Group 容器中的版本化 JSON 文件里。

- App 负责写入数据
- Widget Extension 读取共享数据
- App 修改事件后请求 WidgetKit 重新加载时间线
- 悬浮小组件在 App 进程内立即同步

事件通过 UUID 关联，小组件不会保存事件名称副本。因此修改名称或时间不会破坏已有的小组件关联。

## 工程结构

```text
Sources/
├── App/               # 主应用、事件管理和悬浮窗口
├── Shared/            # 两个 Target 共用的模型、存储和倒计时视图
└── WidgetExtension/   # WidgetKit 配置与时间线
```

Xcode 工程由 `project.yml` 生成，生成的 `.xcodeproj` 不提交。
