# Linux 类型检查

这里的内容**不参与 iOS 构建**，只用于在没有 macOS 的环境里对工程做全量类型检查。

```bash
./tools/typecheck/run.sh
```

它会：

1. 用 `shims/` 里的桩模块编译出 `SwiftUI` / `UIKit` / `Combine` / `Security` / `UniformTypeIdentifiers`；
2. 把 `OpenCodeMobile/` 复制到 `.typecheck/src/app`，补上 Linux 缺失的 `FoundationNetworking`、`#selector` 等平台差异；
3. 对全部 `.swift` 执行 `swiftc -typecheck`。

## 桩模块是什么

`shims/SwiftUI.swift` 等文件用**与真实框架相同的签名**声明视图、修饰符、属性包装器、结果构建器，并保留 `@MainActor` 隔离：

- `View` 协议是 `@MainActor`，所以视图 body 的类型检查环境与 Xcode 一致；
- `@State` / `@Binding` / `@StateObject` / `@ObservedObject` / `@EnvironmentObject` / `@Environment` 都有对应的 `wrappedValue` / `projectedValue`；
- `ViewBuilder` 支持 1–10 个 child、`if` / `switch` / `for`；
- `ButtonStyle` / `ViewModifier` / `UIViewControllerRepresentable` 按真实协议形状声明。

所有 `body` 都是 `Never`（`fatalError`），不产生任何渲染逻辑，因此只能做类型检查，不能运行。

## 它查得出来什么

- 类型不匹配、参数标签写错、泛型推导失败
- 协议一致性缺失、`Identifiable` / `Equatable` 约束不满足
- 访问了不存在的方法或属性（例如 `Dictionary.prettyPrinted` 这种写错接收者的调用）
- 跨 `@MainActor` 边界的同步访问、`Sendable` 闭包里的可变捕获
- 缺 `import`（`ObservableObject` / `@Published` 属于 Combine）

## 它查不出来什么

- API 可用性（iOS 15 vs 16）、SF Symbol 名称、运行时行为
- 真实布局与渲染——这些只能在 Xcode / 真机上验证
- 桩与真实框架的细微签名差异。桩是按 Apple 文档和实际用法写的，但不是 SDK 的完整镜像；如果某处真实 SDK 与桩不一致，以真实 SDK 为准

## 目前状态

40 个文件、0 error、0 warning（Swift 5.10.1）。

这套检查发现并修掉了三个真实问题：

1. `ChatStore.swift` / `SessionListStore.swift` 用了 `ObservableObject`、`@Published` 却没 `import Combine`；
2. `ToolCallRow` 对 `[String: AnyJSON]` 调 `.prettyPrinted`，而该方法只定义在 `AnyJSON` 上；
3. `ToastCenter` 在 `Task` 的并发闭包里直接捕获 `weak self` 后再取用，触发「captured var in concurrently-executing code」。
