# Lunmi iOS 工程

完整复制当前 `LunmiBrafer/` 文件夹到 Mac 后，在 Xcode 打开 `LunmiBrafer.xcodeproj`，选择 `LunmiBrafer` scheme 和已安装的 iPhone 模拟器运行。工程自带主业务和登录注册的加密 H5 资源，只需 Xcode 和对应 iOS SDK。启动后访问项目后端需要联网。

真机运行与签名归档需要有效的 Apple Developer Team、证书及匹配当前 App ID 的描述文件。接收方通过 Xcode 的 Signing & Capabilities 配置自己的签名。

更新 H5 时，在完整仓库维护 `lunmi_h5/` 或 `SurgeTracerRooted/`，再从 `lunmi_h5/` 执行 `pnpm sync:ios` 和 `pnpm check:ios-sync`。重新复制更新后的 iOS 工程即可交付。
