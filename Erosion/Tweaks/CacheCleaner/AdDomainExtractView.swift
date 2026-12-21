//
//  AdDomainExtractView.swift
//  Erosion (改造版新增：广告域名提取)
//
//  复用 AdCacheBlockerView 的词典与容器扫描，读取各 App 广告缓存目录及
//  广告配置文件内容，提取其中的 URL/域名，去重后导出为小火箭模块规则
//  (DOMAIN-SUFFIX,xxx,REJECT) 与纯域名清单。只读，不修改任何文件。
//

import SwiftUI
import UIKit

struct AdDomainExtractView: View {
    @State private var isScanning = false
    @State private var progressText = ""
    @State private var results: [(app: String, domains: [String])] = []
    @State private var totalDomains = 0
    @State private var statusText = ""

    var body: some View {
        List {
            Section {
                Text("扫描各 App 的开屏广告缓存目录与广告配置文件，提取其中的广告域名，导出为小火箭去广告模块规则。只读提取，不修改、不锁死任何文件。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Text("提示：已锁死的广告目录已被清空，提取不到内容；请先在「开屏广告缓存精准锁死」页恢复读写，打开各 App 让开屏广告重新下载后，再回来提取。")
                    .font(.footnote)
                    .foregroundStyle(.orange)
                Button {
                    startExtract()
                } label: {
                    Label(isScanning ? "提取中…" : "开始提取广告域名", systemImage: "magnifyingglass")
                }
                .disabled(isScanning)
                if !progressText.isEmpty {
                    Text(progressText).font(.footnote).foregroundStyle(.secondary)
                }
                if !statusText.isEmpty {
                    Text(statusText).font(.footnote)
                }
            } header: {
                HeaderLabel("广告域名提取（改造版）", symbol: "network")
            }

            if totalDomains > 0 {
                Section {
                    Button {
                        shareText(exportFileText(), fileName: exportFileName())
                    } label: {
                        Label("导出文件（分享/存文件）", systemImage: "square.and.arrow.up")
                    }
                    Button {
                        UIPasteboard.general.string = moduleRulesText()
                        statusText = "模块规则已复制到剪贴板"
                    } label: {
                        Label("复制模块规则（辅助）", systemImage: "doc.on.doc")
                    }
                } header: {
                    HeaderLabel("导出（共 \(totalDomains) 个域名）", symbol: "square.and.arrow.up")
                }

                ForEach(results, id: \.app) { group in
                    Section {
                        ForEach(group.domains, id: \.self) { domain in
                            Text(domain).font(.system(.footnote, design: .monospaced))
                        }
                    } header: {
                        HeaderLabel("\(group.app)（\(group.domains.count)）", symbol: "app")
                    }
                }
            }
        }
        .navigationTitle("广告域名提取")
    }

    private func moduleRulesText() -> String {
        var lines: [String] = []
        lines.append("#!name=Erosion 广告域名提取")
        lines.append("#!desc=由 Erosion 改造版从本机各 App 广告缓存提取，去重后生成；导入前请人工过目")
        lines.append("#!category=去广告")
        lines.append("")
        lines.append("[Rule]")
        for group in results {
            lines.append("# ===== \(group.app) =====")
            for domain in group.domains {
                lines.append("DOMAIN-SUFFIX,\(domain),REJECT")
            }
        }
        return lines.joined(separator: "\n") + "\n"
    }

    private func exportFileName() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd-HHmm"
        return "Erosion-AdDomains-\(formatter.string(from: Date())).txt"
    }

    /// 导出文件：纯域名清单 + 小火箭规则两段，供发给助手去重合并
    private func exportFileText() -> String {
        var lines: [String] = []
        lines.append("# Erosion 广告域名提取导出")
        lines.append("# 共 \(totalDomains) 个域名，\(results.count) 个 App")
        lines.append("")
        lines.append("===== 纯域名清单 =====")
        for group in results {
            lines.append("# \(group.app)")
            lines.append(contentsOf: group.domains)
        }
        lines.append("")
        lines.append("===== 小火箭模块规则 =====")
        lines.append(moduleRulesText())
        return lines.joined(separator: "\n") + "\n"
    }

    private func shareText(_ text: String, fileName: String) {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        do {
            try text.write(to: url, atomically: true, encoding: .utf8)
            presentShareSheet(with: url)
        } catch {
            statusText = "写文件失败：\(error.localizedDescription)"
        }
    }

    private func startExtract() {
        guard !isScanning else { return }
        isScanning = true
        results = []
        totalDomains = 0
        statusText = ""
        progressText = "正在扫描 App 容器…"

        DispatchQueue.global(qos: .userInitiated).async {
            let token = AdScanCancellationFlag()
            let appRaw = fsHandlers.getDirPaths(FSURL.appContainers.path)
            let groupRaw = fsHandlers.getDirPaths(FSURL.appGroup.path)
            var targets: [(rawPath: String, isGroup: Bool)] = []
            var seen = Set<String>()
            for rawPath in appRaw {
                let norm = CSStoreEngine.normalizeVarPath(rawPath)
                if seen.insert(norm).inserted { targets.append((rawPath, false)) }
            }
            for rawPath in groupRaw {
                let norm = CSStoreEngine.normalizeVarPath(rawPath)
                if seen.insert(norm).inserted { targets.append((rawPath, true)) }
            }

            var denied: Set<String> = []
            let selfBID = Bundle.main.bundleIdentifier ?? "com.jbdotparty.Erosion"
            var grouped: [(app: String, domains: [String])] = []
            var allDomains = Set<String>()

            for (index, target) in targets.enumerated() {
                if index % 10 == 0 {
                    let text = "扫描容器 \(index)/\(targets.count)…"
                    DispatchQueue.main.async { self.progressText = text }
                }
                guard let entry = AdCacheBlockerView.scanContainerForAdTargets(
                    rawPath: target.rawPath,
                    isAppGroup: target.isGroup,
                    selfBID: selfBID,
                    deniedContainers: &denied,
                    cancelFlag: token
                ), !entry.items.isEmpty else { continue }

                // 读取广告缓存内容需要容器访问授权（与扫描同一机制，只读）
                let wasActive = wq.hasActiveAccess(path: entry.containerURL.path)
                guard wq.grantAccess(path: entry.containerURL.path, requireWrite: false).0 else { continue }
                var found = Set<String>()
                for item in entry.items {
                    AdDomainExtractor.collectDomains(from: item.url, isDirectory: item.isDirectory, into: &found)
                }
                if !wasActive {
                    wq.releaseAccess(path: entry.containerURL.path)
                }

                let fresh = found.subtracting(allDomains).sorted()
                if !fresh.isEmpty {
                    allDomains.formUnion(fresh)
                    grouped.append((app: entry.displayTitle, domains: fresh))
                }
            }

            let finalGrouped = grouped
            let finalTotal = allDomains.count
            DispatchQueue.main.async {
                self.results = finalGrouped
                self.totalDomains = finalTotal
                self.isScanning = false
                self.progressText = ""
                self.statusText = finalTotal > 0
                    ? "提取完成：\(finalGrouped.count) 个 App，共 \(finalTotal) 个域名"
                    : "没提取到域名。可能广告目录已锁死被清空，或各 App 还没下载开屏广告。"
            }
        }
    }
}

nonisolated enum AdDomainExtractor {
    private static let skipExtensions: Set<String> = [
        "png", "jpg", "jpeg", "gif", "webp", "heic", "heif", "bmp", "ico",
        "mp4", "mov", "m4v", "mp3", "m4a", "aac", "wav", "ttf", "otf", "woff", "woff2",
        "zip", "gz", "tar", "dylib", "framework", "car", "nib", "storyboardc"
    ]

    private static let notDomains: Set<String> = [
        "localhost", "example.com", "example.org", "example.net",
        "w3.org", "www.w3.org", "schemas.android.com", "ns.adobe.com",
        "purl.org", "www.apple.com", "apple.com"
    ]

    private static let fileExtensionTLDs: Set<String> = [
        "png", "jpg", "jpeg", "gif", "webp", "json", "plist", "xml", "html", "htm",
        "js", "css", "txt", "db", "sqlite", "dat", "bin", "log", "tmp", "cache",
        "mp4", "mov", "mp3", "zip", "gz", "md", "swift", "m", "h", "c", "cpp"
    ]

    static func collectDomains(from url: URL, isDirectory: Bool, into found: inout Set<String>, depth: Int = 0) {
        let fm = FileManager.default
        if !isDirectory {
            extractFromFile(url, into: &found)
            return
        }
        guard depth <= 4 else { return }
        guard let children = try? fm.contentsOfDirectory(
            at: url,
            includingPropertiesForKeys: [.isDirectoryKey, .fileSizeKey],
            options: [.skipsHiddenFiles]
        ) else { return }
        for child in children {
            let values = try? child.resourceValues(forKeys: [.isDirectoryKey, .fileSizeKey])
            if values?.isDirectory == true {
                collectDomains(from: child, isDirectory: true, into: &found, depth: depth + 1)
            } else {
                let size = values?.fileSize ?? 0
                if size > 0 && size <= 3 * 1024 * 1024 {
                    extractFromFile(child, into: &found)
                }
            }
        }
    }

    private static func extractFromFile(_ url: URL, into found: inout Set<String>) {
        let ext = url.pathExtension.lowercased()
        if skipExtensions.contains(ext) { return }
        guard let data = try? Data(contentsOf: url), !data.isEmpty else { return }
        // 文本/plist/json 直接按 UTF-8；二进制 plist/数据库等按 Latin-1 扫字符串
        let text = String(data: data, encoding: .utf8)
            ?? String(data: data, encoding: .isoLatin1)
            ?? ""
        guard !text.isEmpty else { return }
        for domain in domains(in: text) {
            found.insert(domain)
        }
    }

    static func domains(in text: String) -> [String] {
        var result: [String] = []
        // 1) URL 中的 host
        if let regex = try? NSRegularExpression(
            pattern: #"https?://([A-Za-z0-9](?:[A-Za-z0-9-]*[A-Za-z0-9])?(?:\.[A-Za-z0-9](?:[A-Za-z0-9-]*[A-Za-z0-9])?)+)"#
        ) {
            let range = NSRange(text.startIndex..., in: text)
            for match in regex.matches(in: text, range: range) {
                if match.numberOfRanges > 1, let r = Range(match.range(at: 1), in: text) {
                    if let d = sanitize(String(text[r])) { result.append(d) }
                }
            }
        }
        // 2) 裸域名（配置文件里常见不带 scheme 的 host）
        if let regex = try? NSRegularExpression(
            pattern: #"(?<![A-Za-z0-9_.-])([a-z0-9](?:[a-z0-9-]*[a-z0-9])?(?:\.[a-z0-9](?:[a-z0-9-]*[a-z0-9])?){1,4}\.(?:com|cn|net|org|io|top|xyz|cc|me|tv|info|biz|site|online|club|vip|app|dev|co|hk|tw|jp|kr|us|uk|de|fr|ru|su|pw|link|live|fun|store|tech|asia|mobi|name|pro|wang|xin|shop|ltd|group|today|world|media|network|digital|global|cloud|run|host|page|website|space|press|wiki|zone|one|icu|best|monster|quest|sbs|cfd|bond|cyou))(?![A-Za-z0-9-])"#,
            options: [.caseInsensitive]
        ) {
            let range = NSRange(text.startIndex..., in: text)
            for match in regex.matches(in: text, range: range) {
                if match.numberOfRanges > 1, let r = Range(match.range(at: 1), in: text) {
                    if let d = sanitize(String(text[r])) { result.append(d) }
                }
            }
        }
        return result
    }

    private static func sanitize(_ raw: String) -> String? {
        var d = raw.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: "."))
        if d.hasPrefix("www.") { d = String(d.dropFirst(4)) }
        guard d.contains(".") else { return nil }
        let labels = d.split(separator: ".").map(String.init)
        guard labels.count >= 2, labels.allSatisfy({ !$0.isEmpty && $0.count <= 63 }) else { return nil }
        guard let tld = labels.last, tld.count >= 2, tld.allSatisfy({ $0.isLetter }) else { return nil }
        if fileExtensionTLDs.contains(tld) { return nil }
        if notDomains.contains(d) { return nil }
        // 纯 IP 不要
        if labels.allSatisfy({ $0.allSatisfy({ $0.isNumber }) }) { return nil }
        return d
    }
}
