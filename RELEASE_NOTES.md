## Erosion 广告域名提取版 v1.0.11.1

广告域名提取 / 开屏广告 / 小火箭去广告规则导出

- 新增「广告域名提取」：扫描各 App 开屏广告缓存与广告 SDK 目录，从缓存文件提取真实广告域名，去重后导出 `.txt`（纯域名清单 + 小火箭 `DOMAIN-SUFFIX,...,REJECT` 规则两段）。入口：「功能修改」页 → 广告域名提取 → 提取 → 导出分享。
- 只能提取已落盘缓存里出现过的域名，抓不到实时请求；结果可能含 App 自有 CDN 噪声，合并前请人工过目。
- 未签名 IPA，需自签（保留 App Group 权限）；包名 `com.jbdotparty.Erosion`，可覆盖装保数据。
- iOS 上限 27.3 Beta 1，Beta 2 起漏洞被封失效，升级前三思。
- 基于 Kianuni/Erosion-CN 1.0.11，衍生自 jailbreakdotparty/Erosion，GPLv3。

## Erosion Ad Domain Extractor v1.0.11.1

Ad domain extractor / splash ad / Shadowrocket adblock rules export

- New Ad Domain Extractor: scans splash-ad caches and ad SDK folders, extracts real ad domains from cached files, exports a `.txt` (plain domain list + Shadowrocket `DOMAIN-SUFFIX,...,REJECT` rules). Entry: Tweaks page → Ad Domain Extractor → Extract → Share/Export.
- Only domains in already-cached files; no live capture. May include app CDN noise — review before merging.
- Unsigned IPA, sign it yourself (keep App Group entitlement); bundle ID `com.jbdotparty.Erosion`, installs over the original keeping data.
- iOS ceiling 27.3 Beta 1; exploit patched from Beta 2.
- Based on Kianuni/Erosion-CN 1.0.11, derived from jailbreakdotparty/Erosion, GPLv3.
