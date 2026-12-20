- [本地开发](#本地开发)
- [测试](#测试)
- [Pull request](#pull-request)
- [总结](#总结)

```mermaid
flowchart TD
  A[修改 project.yml 或 Sources] --> B[xcodegen generate]
  B --> C[本地运行或测试]
  C --> D[打开 pull request]
  D --> E[PR CI alls-green]
  E --> F[Squash 合并到 main]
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

## Pull request

打开 pull request 后，[`.github/workflows/pr-ci.yml`](.github/workflows/pr-ci.yml) 会安装 XcodeGen、生成工程并运行测试，由 `alls-green` 汇总。必须通过的检查是 `alls-green`。

## 总结

先改 `project.yml` 或源码，再用 XcodeGen 生成工程。本地测试通过后开 pull request，等 `alls-green` 通过再合并到 `main`。
