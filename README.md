# Erosion 广告域名提取版 · Erosion Ad Domain Extractor

**广告域名提取 / 开屏广告 / 小火箭去广告规则导出**
**Ad domain extractor / splash ad / Shadowrocket adblock rules export**

## 中文说明

这是 Erosion 的改造版，在原有「开屏广告缓存精准锁死」之外，新增**广告域名提取**功能：

- 复用 Erosion 的沙盒容器访问能力，扫描各 App 的开屏广告缓存目录与广告 SDK 目录（穿山甲 BUAdSDK、优量汇 GDTMobSDK、快手 KSAdSDK、百度 Mob 等 50 余个 SDK，及 B站、小红书、淘宝、闲鱼、美团、知乎等 23 个 App 专属开屏目录）。
- 从缓存的配置文件、元数据中提取真实出现过的广告域名（素材下载 URL、点击落地页 URL 等），去重后导出。
- 导出为 `.txt` 文件：纯域名清单 + 小火箭（Shadowrocket）去广告模块规则格式（`DOMAIN-SUFFIX,example.com,REJECT`）两段，可直接合并进自己的去广告模块。入口：「功能修改」页 → 广告域名提取 → 提取 → 导出分享。

注意上限：只能提取**已落盘缓存文件里出现过的域名**，抓不到实时请求域名，也抓不到没下载过开屏广告的 App；结果可能混入 App 自有 CDN 等噪声域名，合并规则前请人工过目。

### 使用条件

- 未签名 IPA，需自签安装（保留 App Group 权限）。
- iOS 支持上限 **27.3 Beta 1**；27.3 Beta 2 起沙盒漏洞被封，本工具失效。升级系统前请三思。
- 包名 `com.jbdotparty.Erosion`，可覆盖安装原版保数据。

### 来源与许可

- 基于 [Kianuni/Erosion-CN](https://github.com/Kianuni/Erosion-CN) 1.0.11 改造，衍生自 [jailbreakdotparty/Erosion](https://github.com/jailbreakdotparty/Erosion)。
- 本仓库遵循 **GPLv3**（见 LICENSE），与上游一致。感谢上游作者。

---

## English

A modified build of Erosion that adds an **ad domain extractor** on top of the original splash-ad cache locker:

- Reuses Erosion's sandbox container access to scan splash-ad cache folders and ad SDK folders (Pangle BUAdSDK, GDTMobSDK, KSAdSDK, Baidu Mob and 50+ SDKs, plus 23 app-specific splash folders such as Bilibili, Xiaohongshu, Taobao, Xianyu, Meituan, Zhihu).
- Extracts ad domains that actually appear in cached config/metadata files (creative download URLs, click landing URLs), deduplicated.
- Exports a `.txt` file with two sections: a plain domain list and Shadowrocket adblock module rules (`DOMAIN-SUFFIX,example.com,REJECT`), ready to merge into your own adblock module. Entry: Tweaks page → Ad Domain Extractor → Extract → Share/Export.

Limits: only domains present in **already-cached files** can be extracted — no live request capture, and apps that never downloaded a splash ad yield nothing. Results may include noise such as the app's own CDN domains; review before merging.

### Requirements

- Unsigned IPA; sign it yourself (keep the App Group entitlement).
- iOS support ceiling: **27.3 Beta 1**. The sandbox exploit is patched from 27.3 Beta 2; think before upgrading.
- Bundle ID `com.jbdotparty.Erosion`; installs over the original keeping data.

### Credits & License

- Based on [Kianuni/Erosion-CN](https://github.com/Kianuni/Erosion-CN) 1.0.11, derived from [jailbreakdotparty/Erosion](https://github.com/jailbreakdotparty/Erosion).
- Licensed under **GPLv3** (see LICENSE), same as upstream. Thanks to the upstream authors.
