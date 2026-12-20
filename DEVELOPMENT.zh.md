[English](./DEVELOPMENT.md) | 中文

- [本地开发](#本地开发)
- [测试](#测试)
- [打包 DMG](#打包-dmg)
- [Pull request](#pull-request)
- [发布 GitHub Release](#发布-github-release)
- [总结](#总结)

```mermaid
flowchart TD
  A[修改 project.yml 或 Sources] --> B[xcodegen generate]
  B --> C[本地运行或测试]
  C --> D[打开 pull request]
  D --> E[PR CI alls-green]
  E --> F[Squash 合并到 main]
  F --> G[推送 v*.*.* tag]
  G --> H[Release 工作流上传 ad-hoc DMG]
```

这是原生 macOS 应用。Xcode 工程由 XcodeGen 根据 `project.yml` 生成，生成的 `.xcodeproj` 不提交。

## 本地开发

需要 macOS 14+、Xcode 16+ 和 [XcodeGen](https://github.com/yonaskolb/XcodeGen)。

```bash
xcodegen generate
open ItsTimeToGo.xcodeproj
```

更换开发团队时，同步修改 `project.yml` 里的 `DEVELOPMENT_TEAM`。

## 测试

```bash
xcodebuild -project ItsTimeToGo.xcodeproj -scheme ItsTimeToGo test
```

## 打包 DMG

```bash
./Scripts/build-dmg.sh
```

脚本会生成 Xcode 工程，用 ad-hoc 身份构建 Release 应用，再输出 `build/ItsTimeToGo.dmg`。不要提交 `build/`。

ad-hoc 签名没有 Team ID。当前系统会拒绝这类签名访问 App Group，应用会把数据写到沙盒内的 Application Support。下载后的副本需要在系统设置的「隐私与安全性」里选择「仍要打开」。

## Pull request

打开 pull request 后，[`.github/workflows/pr-ci.yml`](.github/workflows/pr-ci.yml) 会安装 XcodeGen、生成工程并运行测试，由 `alls-green` 汇总。必须通过的检查是 `alls-green`。

## 发布 GitHub Release

合并到 `main` 不会自动发包。确认要发布的版本后，推送 tag，例如 `v1.3.0`。

[`.github/workflows/release.yml`](.github/workflows/release.yml) 会打出 ad-hoc DMG，并创建 GitHub Release。每个 Release 上传两个文件：

- `ItsTimeToGo-1.3.0.dmg`：这一版的归档包
- `ItsTimeToGo.dmg`：固定文件名，给最新下载链接用

最新下载地址：

```text
https://github.com/Samuel-luo/its-time-to-go/releases/latest/download/ItsTimeToGo.dmg
```

## 总结

先改 `project.yml` 或源码，再用 XcodeGen 生成工程。本地测试通过后开 pull request，等 `alls-green` 通过再合并到 `main`。需要安装包时，用 `./Scripts/build-dmg.sh` 打出 ad-hoc DMG。正式对外下载时，推送版本 tag，由 Release 工作流上传 DMG。
