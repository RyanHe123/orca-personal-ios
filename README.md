# Orca Personal 构建仓库

本仓库为个人 iPhone 生成未签名的 Orca IPA。它保存一个手动构建入口和四个覆盖文件，不保存完整上游源码、用户对话或账号凭证。

## 固定源码

上游为 [stablyai/orca](https://github.com/stablyai/orca)，基线为 `v1.4.281`，固定提交为 `6d1c1d05c733b7ba27685e586c5b0e9927803654`。实际拉取的提交由 [工作流](.github/workflows/personal-ios-unsigned.yml) 中的 `ref` 指定。

`overlay/` 包含以下文件，路径与上游一致。

- `mobile/app.config.js` 使用独立名称、Bundle ID 和 URL scheme，关闭个人版远程推送权限。
- `mobile/src/notifications/push-registration/push-token.ts` 关闭官方远程推送注册。
- `mobile/src/app-update/app-update-runtime.ts` 关闭官方商店更新检测。
- `mobile/scripts/build-personal-ios-unsigned.sh` 编译并检查 ARM64 iPhone Release，打包未签名 IPA。

覆盖文件复制自已准备的 Orca Personal 源码，没有额外修改手机行为。上游 MIT 许可证保留在 [LICENSE](LICENSE)。

## 构建行为

工作流只响应 `workflow_dispatch`，并要求 `github.event.repository.private == false`。在私有仓库中误点运行会跳过构建任务。推送和定时事件不会启动构建。它把本仓库拉取到 `builder/`，把固定上游源码拉取到 `orca/`，然后逐项复制四个覆盖文件。上游 `.github/workflows` 留在 `orca/` 子目录，不会成为本仓库的自动任务。

构建使用公开仓库免费的标准 `xcode-27` 托管构建机，选择 Xcode 27.1、Node 24.13.0 和 pnpm 12.18.0。依赖使用上游锁文件，不启用 Actions 缓存，不上传 Actions artifacts。

工作流默认权限为 `contents: read`。构建任务需要 `contents: write` 来创建 Release 草稿。只有最后保存产物的步骤设置 `GH_TOKEN`，使用本次任务的 `GITHUB_TOKEN`，不要求个人访问令牌、Apple 密码或 Expo secrets。

成功时，工作流创建 `personal-unsigned-<run_id>-<run_attempt>` 命名的未发布 Release 草稿，目标为此次构建仓库提交，附带以下文件。

- `OrcaPersonal-unsigned.ipa`
- `SHA256SUMS`

IPA 生成前会检查个人 Bundle ID、iPhoneOS 平台、ARM64 架构和内置 `main.jsbundle`。界面资源随应用打包，运行时不依赖 Metro。

`gh release create --draft` 会保留草稿状态，不发布 Release，也不发布到 App Store。登录具有仓库写入权限的账号后，可在 Releases 页面访问草稿及下载产物。普通访客不会获得草稿列表。

## 公开范围与费用

只有得到仓库所有者同意后，才应发布公开构建仓库。本配置不会创建仓库或更改仓库可见性。已有私有仓库的历史记录不应直接公开；可以将核验过的文件发布到新的公开仓库，并使用 GitHub noreply 提交邮箱。

公开后，本仓库的源码、覆盖文件、说明、工作流、提交记录和 Actions 构建日志会公开。它们不包含用户项目、聊天历史、Apple 密码、GitHub 令牌或配对数据。应用名称、Bundle ID 和公开上游源码会出现在构建日志中。

本方案使用公开仓库的免费标准托管构建机，并关闭 Actions artifacts 和缓存。IPA 保存在 GitHub Release 草稿中。GitHub 的 Release 文档规定单文件小于 2 GiB，Release 总大小与下载流量没有配额限制。不要把该任务改为较大型构建机、增加缓存或 artifacts，或手动发布草稿，除非重新确认费用和公开范围。

## 当前验证状态

2026 年 11 月 30 日（UTC+8），[首次成功构建](https://github.com/RyanHe123/orca-personal-ios/actions/runs/46280769183) 完成了 macOS 原生编译、资源打包和未签名 IPA 生成。产物保存在未发布的 Release 草稿 `personal-unsigned-46280769183-1` 中。

下载后的 IPA 已通过 SHA-256 和 ZIP 完整性检查。实际应用名为 `Orca Personal`，Bundle ID 为 `cn.ryanbox.orca.personal`，最低系统版本为 iOS 16.4。主程序与两个内置动态框架均为 ARM64 iOS 设备代码，框架依赖存在，JavaScript 资源随包提供。包内没有额外应用扩展，也没有嵌入签名描述文件。

免费账号重新签名、iPhone 安装，以及真机上的 Relay 和聊天验证尚未完成。构建成功不代表这些运行行为已验证。

原个人版源码已经通过 iOS Hermes 资源导出及 Expo 配置解析。Windows 不能替代 macOS 上的原生编译。上游完整质量检查仍因桌面依赖安装前置条件而未完成。

仓库保持私有时，新增条件会阻止本任务执行；这不依赖未知的账号免费额度。90 分钟超时仅限制任务时长。

## 免费账号安装限制

未签名 IPA 不能直接点击安装到 iPhone。Windows 上的 AltServer 和 AltStore Classic 可用普通 Apple 账号重新签名安装，初次配置需要数据线连接和信任电脑。

免费签名七天到期，需要续签；最多同时启用三个侧载应用，AltStore 自身占一个名额。App Store 安装的官方 Orca 不占该侧载名额。个人版与官方版使用独立存储，需要在个人版内重新扫码配对。

本仓库不保存 Apple 密码、GitHub 令牌或配对数据。

参考资料为 [AltStore Windows 安装](https://faq.altstore.io/altstore-classic/how-to-install-altstore-windows.md)、[AltStore 续签限制](https://faq.altstore.io/altstore-classic/your-altstore)、[GitHub 托管构建机](https://docs.github.com/en/actions/reference/runners/github-hosted-runners)、[GitHub Actions 计费](https://docs.github.com/en/billing/concepts/product-billing/github-actions)、[Release 存储与流量限制](https://docs.github.com/en/repositories/releasing-projects-on-github/about-releases)、[草稿 Release 访问](https://docs.github.com/en/rest/releases/releases#list-releases) 和 [GitHub CLI 草稿参数](https://cli.github.com/manual/gh_release_create)。
