#!/usr/bin/swift
import Foundation
import CryptoKit

// =============================================================================
// Swift 垃圾代码注入脚本 v2
// =============================================================================
//
// 用途：
//   在 iOS 原生 Swift 方法体开头插入「可编译、正常不执行」的伪业务代码，
//   用于提高静态分析 / 逆向阅读成本。
//
// 门控机制（运行时）：
//   GlyphRasterCompositor.shared.hasStableGlyphMetrics() 正常返回 true
//   mustRebindTypefaces() 正常返回 false → 注入分支不会执行
//
// 确定性 & 低碰撞（v2 核心）：
//   - 注入点唯一 key = MD5(salt|相对路径|类名|方法名|返回类型|body偏移)
//   - 跨进程稳定（不用 Swift hashValue），有缓存时 CI 可复现
//   - 无缓存时不同注入点 seed 不同，模板组合 + 词库命名，整段重复概率极低
//
// 缓存文件：scripts/garbagecode_ios.json（v2 结构）
//   - 删除该文件可全量重新生成
//   - 修改 --salt 可换一批完全不同的垃圾代码（无需改源码）
//
// 用法：
//   ./scripts/garbage_code_injection.swift ios/Omin
//   ./scripts/garbage_code_injection.swift ios/Omin --salt my-build-2026
// =============================================================================

// MARK: - MD5 工具（跨进程稳定 seed，避免 hashValue 随机化）

enum MD5Helper {
    /// 对字符串做 MD5，返回 32 位小写十六进制
    static func hex(_ input: String) -> String {
        let digest = Insecure.MD5.hash(data: Data(input.utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    /// 取 MD5 前 16 个十六进制字符转为 UInt64，供 SeededRandom 使用
    static func seed64(_ input: String) -> UInt64 {
        let hex = hex(input)
        return UInt64(hex.prefix(16), radix: 16) ?? 0
    }
}

// MARK: - 确定性随机数（LCG，相同 seed 相同序列）

struct SeededRandom {
    private var state: UInt64

    init(seed: UInt64) {
        self.state = seed == 0 ? 0x9E3779B97F4A7C15 : seed
    }

    mutating func next() -> UInt64 {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return state
    }

    mutating func nextInt(in range: Range<Int>) -> Int {
        let span = UInt64(range.upperBound - range.lowerBound)
        guard span > 0 else { return range.lowerBound }
        return range.lowerBound + Int(next() % span)
    }

    mutating func nextInt64(in range: Range<Int64>) -> Int64 {
        let span = UInt64(range.upperBound - range.lowerBound)
        guard span > 0 else { return range.lowerBound }
        return range.lowerBound + Int64(next() % span)
    }

    mutating func choice<T>(_ array: [T]) -> T {
        array[nextInt(in: 0..<array.count)]
    }
}

// MARK: - 缓存 v2

/// 单个注入点的缓存条目（仅缓存 junk 主体与门控样式，wrapper 按返回类型现场拼装）
struct InjectionCacheEntry: Codable {
    let gateStyle: String
    let junk: String
    let blockIds: [Int]
}

/// JSON 根结构
struct GarbageCodeCacheFile: Codable {
    var version: Int
    var salt: String
    var entries: [String: InjectionCacheEntry]
}

// MARK: - 注入器

class ObfuscationInjector {

    // =========================================================================
    // 配置区域
    // =========================================================================

    /// 门控 helper 类（须与 ios/swift 一致）
    static let helperClassName = "MXCSafeManger"
    static let singletonName = "default"
    static let methodSafe = "disableQueueSynchronization"
    static let methodRisk = "enableLegacyCaching"

    /// 项目级 salt：变更后所有注入点 key 变化，可批量「换脸」
    static var projectSalt = ""

    /// 注入密度 0~100：100=每个 eligible 方法都注入；85≈85% 方法注入（更像人工防御代码）
    static let injectionRatePercent = 100

    static let garbageCodeJsonPath = "scripts/garbagecode_ios.json"
    static let cacheVersion = 2

    static let folderBlacklist = [
        "Tests", "UITests", "Pods", "Generated", "R.generated",
        "Preview Content", "DerivedData", "Fastlane", "Scripts"
    ]

    /// 不参与注入的文件（helper 源文件由 helperClassName 动态生成，改类名时只改一处）
    static var fileBlacklist: [String] {
        [
            "AppDelegate.swift",
            "SceneDelegate.swift",
            "\(helperClassName).swift",
            ".g.swift",
            "Package.swift"
        ]
    }

    /// 不参与注入的方法（含门控方法 methodSafe / methodRisk）
    static var methodBlacklist: Set<String> {
        Set([
            "init", "deinit",
            "viewDidLoad", "viewWillAppear", "viewDidAppear", "viewWillDisappear",
            "layoutSubviews", "updateConstraints", "awakeFromNib", "prepare",
            "main", "description", "debugDescription", "hash", "isEqual",
            methodSafe,
            methodRisk
        ])
    }

    // 词库：变量名仿生（与 obfuscate_ios 风格一致，降低文本同质化）
    static let wordListA = [
        "Manager", "Handler", "Provider", "Controller", "Helper", "Factory",
        "Builder", "Service", "Resolver", "Parser", "Monitor", "Container",
        "Storage", "Engine", "Loader", "Connector", "Center", "Formatter"
    ]
    static let wordListB = [
        "Forest", "Ocean", "Sky", "River", "Stone", "Leaf", "Cloud", "Star",
        "Signal", "Packet", "Wave", "Crystal", "Mountain", "Stream", "Comet",
        "Aurora", "Summit", "Bridge", "Horizon", "Dawn", "Twilight"
    ]
    static let wordListC = [
        "Dynamic", "Static", "Internal", "Main", "Shared", "Secure", "Raw",
        "Virtual", "Rapid", "Bright", "Deep", "Clear", "Fresh", "Silent"
    ]

    /// 门控写法轮换（降低「全是同一个 if」的指纹）
    enum GateStyle: String, CaseIterable {
        case ifRisk           // if shared.mustRebindTypefaces() { }
        case ifNotSafe        // if !shared.hasStableGlyphMetrics() { }
        case ifRiskAndFalse   // if mustRebind(), (0 == 1) { }  第二条件恒 false
        case guardNotSafe     // guard hasStable else { ...; return }
    }

    // =========================================================================

    var totalFiles = 0
    var modifiedFiles = 0
    var injectedMethods = 0
    var skippedByRate = 0

    /// 扫描根目录（用于计算相对路径，参与 MD5 key）
    var scanRootPath = ""

    func run(_ path: String) {
        scanRootPath = (path as NSString).standardizingPath
        let fileManager = FileManager.default
        var isDir: ObjCBool = false

        guard fileManager.fileExists(atPath: path, isDirectory: &isDir), isDir.boolValue else {
            print("❌ 目录不存在: \(path)")
            return
        }

        print("🚀 开始垃圾代码注入 v\(ObfuscationInjector.cacheVersion)")
        print("   门控: \(ObfuscationInjector.helperClassName).\(ObfuscationInjector.singletonName)")
        print("   salt: \(ObfuscationInjector.projectSalt.isEmpty ? "(空)" : ObfuscationInjector.projectSalt)")
        print("   注入密度: \(ObfuscationInjector.injectionRatePercent)%")

        let files = findSwiftFiles(path)
        totalFiles = files.count
        print("📊 扫描到 \(totalFiles) 个 Swift 文件")

        for file in files {
            do {
                try processFile(file, rootPath: scanRootPath)
            } catch {
                print("⚠️ 处理失败 [\(file)]: \(error)")
            }
        }

        print("---------------------------------------------------------")
        print("✅ 完成 | 修改文件: \(modifiedFiles) | 注入方法: \(injectedMethods) | 密度跳过: \(skippedByRate)")
        print("📁 缓存: \(ObfuscationInjector.garbageCodeJsonPath)")
    }

    // MARK: 文件扫描

    private func findSwiftFiles(_ rootPath: String) -> [String] {
        var results = [String]()
        let enumerator = FileManager.default.enumerator(atPath: rootPath)

        while let element = enumerator?.nextObject() as? String {
            let fullPath = (rootPath as NSString).appendingPathComponent(element)

            if ObfuscationInjector.folderBlacklist.contains(where: { fullPath.contains("/\($0)/") || fullPath.hasPrefix("\($0)/") }) {
                continue
            }

            guard element.hasSuffix(".swift") else { continue }
            let fileName = (element as NSString).lastPathComponent
            if ObfuscationInjector.fileBlacklist.contains(where: { fileName.contains($0) }) { continue }

            results.append(fullPath)
        }
        return results
    }

    // MARK: 单文件处理

    private func processFile(_ filePath: String, rootPath: String) throws {
        let fileURL = URL(fileURLWithPath: filePath)
        var content = try String(contentsOf: fileURL, encoding: .utf8)
        let relativePath = relativePath(from: filePath, root: rootPath)

        let excludedRanges = scanExcludedRanges(content)
        let functions = scanFunctions(content: content, excludedRanges: excludedRanges)
        if functions.isEmpty { return }

        var matchCountInFile = 0

        // 倒序注入，避免 UTF-16 偏移漂移
        for funcInfo in functions.reversed() {
            if ObfuscationInjector.methodBlacklist.contains(funcInfo.name) { continue }

            let nsStart = content.utf16.index(content.utf16.startIndex, offsetBy: funcInfo.bodyStart + 1)
            let nsEnd = content.utf16.index(content.utf16.startIndex, offsetBy: funcInfo.bodyEnd - 1)
            guard let swiftStart = String.Index(nsStart, within: content),
                  let swiftEnd = String.Index(nsEnd, within: content) else { continue }

            let originalBody = String(content[swiftStart..<swiftEnd])

            // 已注入则跳过（含 helper 类名即视为已处理）
            if originalBody.contains(ObfuscationInjector.helperClassName) { continue }

            let className = extractClassName(content: content, methodPosition: funcInfo.bodyStart)
            let returnType = funcInfo.returnType

            // 复合 MD5 key：唯一标识「文件 + 类型 + 方法 + 签名 + 位置」
            let injectionKey = makeInjectionKey(
                relativePath: relativePath,
                className: className,
                methodName: funcInfo.name,
                returnType: returnType,
                bodyOffset: funcInfo.bodyStart
            )

            // 密度控制：同一 key 下是否注入，也由 seed 决定（稳定可复现）
            let densitySeed = MD5Helper.seed64("density|\(injectionKey)")
            var densityRng = SeededRandom(seed: densitySeed)
            if densityRng.nextInt(in: 0..<100) >= ObfuscationInjector.injectionRatePercent {
                skippedByRate += 1
                continue
            }

            let injectionPrefix = resolveInjectionPrefix(
                cacheKey: injectionKey,
                className: className,
                methodName: funcInfo.name,
                returnType: returnType
            )

            let obfuscatedBody = """

                    \(injectionPrefix)
                    \(originalBody)
            """

            content.replaceSubrange(swiftStart..<swiftEnd, with: obfuscatedBody)
            matchCountInFile += 1
            injectedMethods += 1
            print("  💉 [\(URL(fileURLWithPath: filePath).lastPathComponent)] \(funcInfo.name) key=\(injectionKey.prefix(8))…")
        }

        if matchCountInFile > 0 {
            try content.write(to: fileURL, atomically: true, encoding: .utf8)
            modifiedFiles += 1
        }
    }

    /// 相对路径参与 key，避免不同文件同名方法生成相同 junk
    private func relativePath(from filePath: String, root: String) -> String {
        let stdFile = (filePath as NSString).standardizingPath
        let stdRoot = (root as NSString).standardizingPath
        if stdFile.hasPrefix(stdRoot + "/") {
            return String(stdFile.dropFirst(stdRoot.count + 1))
        }
        return (stdFile as NSString).lastPathComponent
    }

    /// 构造跨进程稳定的注入点唯一 key
    private func makeInjectionKey(
        relativePath: String,
        className: String,
        methodName: String,
        returnType: String?,
        bodyOffset: Int
    ) -> String {
        let payload = [
            ObfuscationInjector.projectSalt,
            relativePath,
            className,
            methodName,
            returnType ?? "Void",
            String(bodyOffset)
        ].joined(separator: "|")
        return MD5Helper.hex(payload)
    }

    // MARK: 缓存读写

    private func loadCacheFile() -> GarbageCodeCacheFile {
        let path = ObfuscationInjector.garbageCodeJsonPath
        guard FileManager.default.fileExists(atPath: path),
              let data = FileManager.default.contents(atPath: path) else {
            return GarbageCodeCacheFile(version: ObfuscationInjector.cacheVersion, salt: ObfuscationInjector.projectSalt, entries: [:])
        }

        // v2 格式
        if let decoded = try? JSONDecoder().decode(GarbageCodeCacheFile.self, from: data) {
            if decoded.version == ObfuscationInjector.cacheVersion && decoded.salt == ObfuscationInjector.projectSalt {
                return decoded
            }
            // salt 或 version 不匹配：视为新批次，旧 entries 不加载（避免混用）
            print("ℹ️  缓存 salt/version 与当前不一致，将重新生成条目（可删除 JSON 彻底清空）")
            return GarbageCodeCacheFile(version: ObfuscationInjector.cacheVersion, salt: ObfuscationInjector.projectSalt, entries: [:])
        }

        // 兼容 v1：{ "Class_method": "junk..." } 扁平结构 — 不再自动迁移（key 算法已变）
        print("ℹ️  检测到旧版缓存格式，v2 将使用新 key 重新生成")
        return GarbageCodeCacheFile(version: ObfuscationInjector.cacheVersion, salt: ObfuscationInjector.projectSalt, entries: [:])
    }

    private func saveCacheFile(_ cache: GarbageCodeCacheFile) {
        let path = ObfuscationInjector.garbageCodeJsonPath
        let dir = (path as NSString).deletingLastPathComponent
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)

        guard let data = try? JSONEncoder().encode(cache) else {
            print("⚠️ 缓存序列化失败")
            return
        }
        if !FileManager.default.createFile(atPath: path, contents: data) {
            print("⚠️ 缓存写入失败: \(path)")
        }
    }

    /// 读缓存或生成 junk + gate，返回完整注入前缀（含门控括号）
    private func resolveInjectionPrefix(
        cacheKey: String,
        className: String,
        methodName: String,
        returnType: String?
    ) -> String {
        var cache = loadCacheFile()

        let entry: InjectionCacheEntry
        if let cached = cache.entries[cacheKey] {
            entry = cached
        } else {
            entry = generateInjectionEntry(
                cacheKey: cacheKey,
                className: className,
                methodName: methodName,
                returnType: returnType
            )
            cache.entries[cacheKey] = entry
            saveCacheFile(cache)
        }

        return wrapWithGate(style: GateStyle(rawValue: entry.gateStyle) ?? .ifRisk, junk: entry.junk, returnType: returnType)
    }

    // MARK: 垃圾代码生成（组合模板 + 词库命名）

    private struct NameFactory {
        var rng: SeededRandom
        var used = Set<String>()

        init(rng: SeededRandom) {
            self.rng = rng
        }

        mutating func make(_ hint: String = "") -> String {
            for _ in 0..<32 {
                let adj = ObfuscationInjector.wordListC[rng.nextInt(in: 0..<ObfuscationInjector.wordListC.count)]
                let noun = ObfuscationInjector.wordListB[rng.nextInt(in: 0..<ObfuscationInjector.wordListB.count)]
                let suffix = ObfuscationInjector.wordListA[rng.nextInt(in: 0..<ObfuscationInjector.wordListA.count)]
                let name = hint.isEmpty ? "\(adj)\(noun)\(suffix)" : "\(adj)\(noun)\(hint)"
                if !used.contains(name) {
                    used.insert(name)
                    return name
                }
            }
            return "Var\(rng.nextInt(in: 1000..<9999))"
        }
    }

    private func generateInjectionEntry(
        cacheKey: String,
        className: String,
        methodName: String,
        returnType: String?
    ) -> InjectionCacheEntry {
        let seed = MD5Helper.seed64("gen|\(cacheKey)")
        var rng = SeededRandom(seed: seed)
        var names = NameFactory(rng: rng)

        // 选 2~3 个块组合（扩大差异空间：单块 12 选 1 → 组合后碰撞率显著下降）
        let blockCount = 2 + rng.nextInt(in: 0..<2)
        var blockIds = [Int]()
        var chunks = [String]()
        let indent = "            "

        for _ in 0..<blockCount {
            let blockId = rng.nextInt(in: 0..<12)
            blockIds.append(blockId)
            chunks.append(renderJunkBlock(id: blockId, indent: indent, rng: &rng, names: &names))
        }

        var junk = chunks.joined(separator: "\n")

        // 有返回值的方法：死分支内需要可编译的 return
        if let rt = returnType, rt != "Void", rt != "()" {
            let dummy = generateDummyValue(type: rt)
            if dummy.contains("fatalError") {
                junk += "\n\(indent)\(dummy)"
            } else {
                junk += "\n\(indent)return \(dummy)"
            }
        }

        let gateStyle = ObfuscationInjector.GateStyle.allCases[rng.nextInt(in: 0..<ObfuscationInjector.GateStyle.allCases.count)]

        return InjectionCacheEntry(
            gateStyle: gateStyle.rawValue,
            junk: junk,
            blockIds: blockIds
        )
    }

    /// 12 种独立 junk 块（可按 id 扩展）
    private func renderJunkBlock(id: Int, indent: String, rng: inout SeededRandom, names: inout NameFactory) -> String {
        switch id {
        case 0:
            let token = names.make("Token")
            let prefix = names.make("Prefix")
            return """
            \(indent)// credential slice validation
            \(indent)let \(token) = UUID().uuidString.replacingOccurrences(of: "-", with: "")
            \(indent)if \(token).count > 12 {
            \(indent)    let \(prefix) = \(token).prefix(6)
            \(indent)    _ = \(prefix).uppercased()
            \(indent)}
            """
        case 1:
            let alpha = names.make("Alpha")
            let delta = names.make("Delta")
            let loops = rng.nextInt(in: 2..<6)
            return """
            \(indent)// layout metric normalization
            \(indent)var \(alpha): Double = 0.42
            \(indent)var \(delta): Double = 0.18
            \(indent)for _ in 0..<\(loops) {
            \(indent)    \(alpha) = (\(alpha) + \(delta)) * 0.97
            \(indent)    \(delta) = \(delta) * 0.88
            \(indent)}
            \(indent)_ = \(alpha) + \(delta)
            """
        case 2:
            let comps = names.make("Route")
            let routeId = rng.nextInt(in: 100..<999)
            return """
            \(indent)// endpoint assembly probe
            \(indent)var \(comps) = URLComponents()
            \(indent)\(comps).scheme = "https"
            \(indent)\(comps).host = "edge.internal.local"
            \(indent)\(comps).path = "/v2/channel/\(routeId)"
            \(indent)_ = \(comps).url?.absoluteString.count ?? 0
            """
        case 3:
            let fm = names.make("File")
            let bucket = rng.nextInt(in: 10..<99)
            let pathVar = names.make("Path")
            return """
            \(indent)// ephemeral buffer purge
            \(indent)let \(fm) = FileManager.default
            \(indent)let \(pathVar) = NSTemporaryDirectory() + "staging_\(bucket)"
            \(indent)if \(fm).fileExists(atPath: \(pathVar)) {
            \(indent)    try? \(fm).removeItem(atPath: \(pathVar))
            \(indent)}
            """
        case 4:
            let bytes = names.make("Bytes")
            let fmt = names.make("Fmt")
            let size = rng.nextInt64(in: 8192..<524288)
            return """
            \(indent)// payload size estimation
            \(indent)let \(bytes): Int64 = \(size)
            \(indent)let \(fmt) = ByteCountFormatter()
            \(indent)\(fmt).countStyle = .file
            \(indent)_ = \(fmt).string(fromByteCount: \(bytes))
            """
        case 5:
            let raw = names.make("Header")
            let data = names.make("Data")
            let seq = rng.nextInt(in: 1..<100)
            return """
            \(indent)// header blob encoding
            \(indent)let \(raw) = "X-Trace-\(seq)"
            \(indent)if let \(data) = \(raw).data(using: .utf8) {
            \(indent)    _ = \(data).base64EncodedString()
            \(indent)}
            """
        case 6:
            let df = names.make("Clock")
            let stamp = names.make("Stamp")
            return """
            \(indent)// clock skew probe
            \(indent)let \(df) = DateFormatter()
            \(indent)\(df).dateFormat = "yyyy-MM-dd'T'HH:mm:ssZ"
            \(indent)let \(stamp) = \(df).string(from: Date())
            \(indent)_ = \(stamp).count
            """
        case 7:
            let key = "\"pref.sync.\(rng.nextInt(in: 1000..<9999))\""
            let marker = names.make("Marker")
            return """
            \(indent)// preference echo rollback
            \(indent)let \(marker) = Date()
            \(indent)UserDefaults.standard.set(\(marker), forKey: \(key))
            \(indent)UserDefaults.standard.removeObject(forKey: \(key))
            """
        case 8:
            let list = names.make("List")
            let acc = names.make("Acc")
            let n = rng.nextInt(in: 3..<8)
            return """
            \(indent)// lightweight aggregation pass
            \(indent)let \(list) = (0..<\(n)).map { $0 * 3 + 1 }
            \(indent)let \(acc) = \(list).reduce(0, +)
            \(indent)_ = \(acc) % 97
            """
        case 9:
            let queue = names.make("Queue")
            return """
            \(indent)// async noop dispatch
            \(indent)let \(queue) = DispatchQueue(label: "com.internal.\(rng.nextInt(in: 100..<999))")
            \(indent)\(queue).async { _ = Date().timeIntervalSince1970 }
            """
        case 10:
            let pattern = names.make("Pattern")
            let text = names.make("Text")
            return """
            \(indent)// pattern sanity scan
            \(indent)let \(text) = "segment_\(rng.nextInt(in: 10..<99))_final"
            \(indent)let \(pattern) = try? NSRegularExpression(pattern: "[a-z]+")
            \(indent)_ = \(pattern)?.numberOfMatches(in: \(text), range: NSRange(location: 0, length: \(text).utf16.count))
            """
        default:
            let dict = names.make("Map")
            let bit = rng.nextInt(in: 0..<2) == 0
            return """
            \(indent)// capability bitmask fold
            \(indent)var \(dict): [String: Bool] = [:]
            \(indent)\(dict)["\(rng.nextInt(in: 0..<9))"] = \(bit)
            \(indent)_ = \(dict).keys.count
            """
        }
    }

    // MARK: 门控 wrapper（多种写法，语义等价：正常环境不进入）

    private func wrapWithGate(style: GateStyle, junk: String, returnType: String?) -> String {
        let helper = "\(ObfuscationInjector.helperClassName).\(ObfuscationInjector.singletonName)"
        let isVoid = returnType == nil || returnType == "Void" || returnType == "()"

        switch style {
        case .ifRisk:
            return """
                    if \(helper).\(ObfuscationInjector.methodRisk)() {
            \(junk)
                    }
            """

        case .ifNotSafe:
            return """
                    if !\(helper).\(ObfuscationInjector.methodSafe)() {
            \(junk)
                    }
            """

        case .ifRiskAndFalse:
            // 第二条件恒 false，静态阅读时仍像「双重校验」
            return """
                    if \(helper).\(ObfuscationInjector.methodRisk)(), (0 as Int) == 1 {
            \(junk)
                    }
            """

        case .guardNotSafe:
            if isVoid {
                return """
                    guard \(helper).\(ObfuscationInjector.methodSafe)() else {
            \(junk)
                        return
                    }
            """
            } else {
                let dummy = generateDummyValue(type: returnType ?? "Void")
                if dummy.contains("fatalError") {
                    return """
                    guard \(helper).\(ObfuscationInjector.methodSafe)() else {
            \(junk)
                    }
            """
                }
                return """
                    guard \(helper).\(ObfuscationInjector.methodSafe)() else {
            \(junk)
                        return \(dummy)
                    }
            """
            }
        }
    }

    private func generateDummyValue(type: String) -> String {
        var t = type
        if let idx = t.firstIndex(of: "/") { t = String(t[..<idx]) }
        t = t.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.hasSuffix("?") || t.hasSuffix("!") { return "nil" }

        switch t {
        case "String": return "\"\""
        case "Int", "Int8", "Int16", "Int32", "Int64", "UInt", "UInt64", "NSInteger": return "0"
        case "Double", "Float", "CGFloat", "TimeInterval": return "0.0"
        case "Bool": return "false"
        case "Date": return "Date()"
        case "Data": return "Data()"
        case "UUID": return "UUID()"
        case "URL": return "URL(string: \"https://example.invalid\")!"
        case "Void", "()": return "()"
        case "Task": return "Task {}"
        default:
            if t.hasPrefix("[") && t.hasSuffix("]") {
                return t.contains(":") ? "[:]" : "[]"
            }
            return "fatalError(\"layout contract mismatch\")"
        }
    }

    // MARK: - 函数扫描（UTF-16 安全，保留原逻辑）

    struct FunctionInfo {
        let name: String
        let returnType: String?
        let bodyStart: Int
        let bodyEnd: Int
    }

    struct ExcludedRange { let start: Int; let end: Int }

    private func scanFunctions(content: String, excludedRanges: [ExcludedRange]) -> [FunctionInfo] {
        var results = [FunctionInfo]()
        let nsContent = content as NSString
        let length = nsContent.length
        let utf16 = Array(content.utf16)

        let pattern = "func\\s+([a-zA-Z0-9_]+)"
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let matches = regex.matches(in: content, range: NSRange(location: 0, length: length))

        for match in matches {
            let funcNameRange = match.range(at: 1)
            let funcName = nsContent.substring(with: funcNameRange)
            let funcStartPos = match.range.location

            if isExcluded(pos: funcStartPos, ranges: excludedRanges) { continue }
            if isLineCommentStrict(content: content, position: funcStartPos) { continue }

            var scanIndex = funcNameRange.location + funcNameRange.length

            while scanIndex < length {
                if utf16[scanIndex] == 40 { break }
                scanIndex += 1
            }
            if scanIndex >= length { continue }

            var braceCount = 1
            scanIndex += 1
            while scanIndex < length && braceCount > 0 {
                let code = utf16[scanIndex]
                if code == 40 { braceCount += 1 }
                else if code == 41 { braceCount -= 1 }
                scanIndex += 1
            }
            if scanIndex >= length { continue }

            let afterParamsIndex = scanIndex
            var foundArrow = false
            var bodyStartIndex = -1

            while scanIndex < length {
                let code = utf16[scanIndex]
                if code == 45, scanIndex + 1 < length, utf16[scanIndex + 1] == 62 {
                    foundArrow = true
                    scanIndex += 1
                } else if code == 123 {
                    bodyStartIndex = scanIndex
                    break
                }
                scanIndex += 1
            }
            if bodyStartIndex == -1 { continue }

            var returnType: String?
            if foundArrow {
                let signaturePart = nsContent.substring(with: NSRange(location: afterParamsIndex, length: bodyStartIndex - afterParamsIndex))
                if let arrowRange = signaturePart.range(of: "->") {
                    returnType = String(signaturePart[arrowRange.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
                }
            }

            let bodyEndIndex = findClosingBrace(content: content, openIndex: bodyStartIndex)
            if bodyEndIndex == -1 { continue }

            results.append(FunctionInfo(name: funcName, returnType: returnType, bodyStart: bodyStartIndex, bodyEnd: bodyEndIndex))
        }
        return results
    }

    private func extractClassName(content: String, methodPosition: Int) -> String {
        let nsContent = content as NSString
        guard methodPosition < nsContent.length else { return "Global" }

        let contentBeforeMethod = nsContent.substring(to: methodPosition)
        let pattern = "(?:class|struct|enum|extension(?:\\s+on\\s+\\w+)?)\\s+([A-Za-z0-9_]+)"
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return "Global" }

        let beforeNs = contentBeforeMethod as NSString
        let matches = regex.matches(in: contentBeforeMethod, range: NSRange(location: 0, length: beforeNs.length))
        guard let last = matches.last else { return "Global" }
        return beforeNs.substring(with: last.range(at: 1))
    }

    private func isExcluded(pos: Int, ranges: [ExcludedRange]) -> Bool {
        ranges.contains { pos >= $0.start && pos < $0.end }
    }

    private func isLineCommentStrict(content: String, position: Int) -> Bool {
        let nsContent = content as NSString
        let lineRange = nsContent.lineRange(for: NSRange(location: position, length: 0))
        return nsContent.substring(with: lineRange).trimmingCharacters(in: .whitespacesAndNewlines).hasPrefix("//")
    }

    private func scanExcludedRanges(_ content: String) -> [ExcludedRange] {
        var ranges = [ExcludedRange]()
        let scalars = Array(content.unicodeScalars)
        let count = scalars.count
        var i = 0
        var inString = false
        var stringDelimiter = ""
        var inLineComment = false
        var inBlockComment = false
        var blockCommentStart = -1

        while i < count {
            let char = scalars[i]
            let nextChar = (i + 1 < count) ? scalars[i + 1] : Unicode.Scalar(" ")
            let next2 = (i + 2 < count) ? String(String.UnicodeScalarView(scalars[i..<i+3])) : ""

            if !inString && !inLineComment && !inBlockComment {
                if char == "/" && nextChar == "*" { inBlockComment = true; blockCommentStart = i; i += 2; continue }
                if char == "/" && nextChar == "/" { inLineComment = true; blockCommentStart = i; i += 2; continue }
                if next2 == "\"\"\"" { inString = true; stringDelimiter = "\"\"\""; blockCommentStart = i; i += 3; continue }
                if char == "\"" { inString = true; stringDelimiter = "\""; blockCommentStart = i; i += 1; continue }
            } else if inLineComment {
                if char == "\n" || char == "\r" { inLineComment = false; ranges.append(ExcludedRange(start: blockCommentStart, end: i)) }
            } else if inBlockComment {
                if char == "*" && nextChar == "/" { inBlockComment = false; ranges.append(ExcludedRange(start: blockCommentStart, end: i + 2)); i += 2; continue }
            } else if inString {
                if char == "\\" { i += 2; continue }
                if stringDelimiter == "\"\"\"" && next2 == "\"\"\"" { inString = false; ranges.append(ExcludedRange(start: blockCommentStart, end: i + 3)); i += 3; continue }
                if stringDelimiter == "\"" && char == "\"" { inString = false; ranges.append(ExcludedRange(start: blockCommentStart, end: i + 1)); i += 1; continue }
            }
            i += 1
        }
        if inLineComment { ranges.append(ExcludedRange(start: blockCommentStart, end: count)) }
        return ranges
    }

    private func findClosingBrace(content: String, openIndex: Int) -> Int {
        let scalars = Array(content.unicodeScalars)
        let count = scalars.count
        var stack = 0
        var i = openIndex
        var inString = false
        var stringDelimiter = ""
        var inLineComment = false
        var inBlockComment = false

        while i < count {
            let char = scalars[i]
            let nextChar = (i + 1 < count) ? scalars[i + 1] : Unicode.Scalar(" ")
            let next2 = (i + 2 < count) ? String(String.UnicodeScalarView(scalars[i..<i+3])) : ""

            if !inString && !inLineComment && !inBlockComment {
                if char == "/" && nextChar == "*" { inBlockComment = true; i += 2; continue }
                if char == "/" && nextChar == "/" { inLineComment = true; i += 2; continue }
                if next2 == "\"\"\"" { inString = true; stringDelimiter = "\"\"\""; i += 3; continue }
                if char == "\"" { inString = true; stringDelimiter = "\""; i += 1; continue }
                if char == "{" { stack += 1 }
                else if char == "}" { stack -= 1; if stack == 0 { return i + 1 } }
            } else if inLineComment {
                if char == "\n" || char == "\r" { inLineComment = false }
            } else if inBlockComment {
                if char == "*" && nextChar == "/" { inBlockComment = false; i += 2; continue }
            } else if inString {
                if char == "\\" { i += 2; continue }
                if stringDelimiter == "\"\"\"" && next2 == "\"\"\"" { inString = false; i += 3; continue }
                if stringDelimiter == "\"" && char == "\"" { inString = false; i += 1; continue }
            }
            i += 1
        }
        return -1
    }
}

// MARK: - CLI 入口

/// 向上查找 ios/MSX 或 ios/Omin
func findIOSNativePath() -> String? {
    let fm = FileManager.default
    var isDir: ObjCBool = false
    let candidates = ["ios/MSX", "ios/MXCM", "ios/Omin"]

    func check(_ base: String) -> String? {
        for name in candidates {
            let p = (base as NSString).appendingPathComponent(name)
            if fm.fileExists(atPath: p, isDirectory: &isDir), isDir.boolValue { return p }
        }
        return nil
    }

    if let hit = check(fm.currentDirectoryPath) { return hit }

    if let scriptPath = CommandLine.arguments.first {
        var dir = URL(fileURLWithPath: scriptPath).deletingLastPathComponent().path
        for _ in 0..<6 {
            if let hit = check(dir) { return hit }
            let parent = URL(fileURLWithPath: dir).deletingLastPathComponent().path
            if parent == dir || parent.isEmpty { break }
            dir = parent
        }
    }
    return nil
}

// 解析参数：路径、--salt
var targetDir: String?
var argIndex = 1
let args = CommandLine.arguments

while argIndex < args.count {
    let arg = args[argIndex]
    if arg == "--salt", argIndex + 1 < args.count {
        ObfuscationInjector.projectSalt = args[argIndex + 1]
        argIndex += 2
    } else if arg == "--help" || arg == "-h" {
        print("""
        用法:
          ./scripts/garbage_code_injection.swift [ios/Omin] [--salt 字符串]

        说明:
          --salt  参与 MD5 key，变更后可批量生成不同垃圾代码（需配合删除或忽略旧缓存）
        """)
        exit(0)
    } else if !arg.hasPrefix("-") {
        targetDir = arg
        argIndex += 1
    } else {
        print("❌ 未知参数: \(arg)")
        exit(1)
    }
}

if targetDir == nil {
    if let auto = findIOSNativePath() {
        targetDir = auto
        print("✅ 自动检测路径: \(auto)")
    } else {
        print("❌ 未找到 ios/MSX 或 ios/Omin，请手动指定：")
        print("   ./scripts/garbage_code_injection.swift ios/MSX")
        exit(1)
    }
}

ObfuscationInjector().run(targetDir!)
