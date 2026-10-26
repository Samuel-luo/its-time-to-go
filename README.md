# Its Time To Go

一个原生 macOS 倒计时应用，用于在置顶悬浮小组件中展示距离事件发生的剩余时间。

## 当前功能

- 创建、编辑、停用和删除倒计时事件
- 支持单次、每天和每周重复
- 单次事件结束后进入事件列表的「已完成」分组
- 从 App 中添加任意多个置顶悬浮小组件
- 拖动悬浮小组件主体调整位置
- 仅从悬浮小组件右下角调整大小
- 自动保存悬浮小组件的位置、尺寸和显示状态
- 右键悬浮小组件：非循环事件删除该组件；循环事件本轮结束后进入下一轮；事件已删除或不可用时也可右键移除
- 删除事件会同时删除已关联的所有悬浮小组件

## 悬浮小组件

悬浮小组件基于 `NSPanel`，通过 App 中的“添加悬浮小组件”按钮创建。它显示在普通窗口上方：

- 除右下角外的区域都用于拖动
- 右下角是唯一的缩放区域
- 事件内容和关联关系仍在 App 中管理
- 右键组件：非循环事件删除该组件；循环事件本轮结束后右键进入下一轮；事件已删除或不可用时也可右键移除
- 循环事件本轮结束后会显示“本轮已结束”，超过周期 10% 后自动进入下一轮

本应用不提供系统桌面小组件（WidgetKit）。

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

项目当前在 `project.yml` 中配置了开发团队。更换团队时需要同步修改 `DEVELOPMENT_TEAM`。App 使用以下 App Group 存放数据：

```text
$(TeamIdentifierPrefix)com.luoshuneng.ItsTimeToGo
```

构建时会自动将 `$(TeamIdentifierPrefix)` 展开为当前开发团队 ID。

如果使用自己的 Bundle ID，只需要修改：

- `project.yml`

## 数据与同步

事件和悬浮组件状态保存在 App Group 容器中的版本化 JSON 文件里。

- App 负责读写数据
- 悬浮小组件在 App 进程内立即同步

事件通过 UUID 关联，悬浮小组件不会保存事件名称副本。因此修改名称或时间不会破坏已有的关联。

## 工程结构

```text
Sources/
├── App/               # 主应用、事件管理和悬浮窗口
└── Shared/            # 模型、存储和倒计时视图
```

Xcode 工程由 `project.yml` 生成，生成的 `.xcodeproj` 不提交。
