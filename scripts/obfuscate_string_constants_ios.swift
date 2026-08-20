#!/usr/bin/swift
import Foundation


// ### 这个脚本的特点
//
// 1.  **安全性极大提升**：
//     它**只会**触碰包含 `static let` 的行。
//     *   不会修改 `case "abc"`。
//     *   不会修改 `import "abc"`。
//     *   不会修改函数参数 `func(a: "abc")`。
//     *   不会修改 `let normalVar = "abc"` (局部变量)。
//
// 2.  **支持的格式**：
//     只要符合以下正则模式，都会被加密替换：
//     *   `static let KEY = "Value"`
//     *   `public static let KEY = "Value"`
//     *   `private static let KEY = "Value"`
//     *   `internal static let KEY = "Value"`
//
// 3.  **结果示例**：
//
//     *   **修改前**：
//         ```swift
//         class CVConfig {
//             public static let Account_SERVICE_PATH = "account-service://account"
//             static let API_KEY = "123456"
//         }
//         ```
//
//     *   **修改后**：
//         ```swift
//         class CVConfig {
//             public static let Account_SERVICE_PATH = AppConfigSecrets.k_accountservice_abc12
//             static let API_KEY = AppConfigSecrets.k_123456_def34
//         }
//         ```
// ### 使用建议
//
// 1.  把脚本保存为 `scripts/auto_obfuscate_constants.swift`。
// 2.  运行：`swift scripts/auto_obfuscate_constants.swift`。
// 3.  这个脚本非常安全，基本不需要像上一个脚本那样担心 Switch Case 报错，因为它只针对常量定义进行替换。
// =======================================================
// 🔧 配置区域
// =======================================================


class Config {
    // 目标目录 (自动识别根目录，相对路径)
    static let relativeTargetDir = "ios/MSX"

    // 生成的加密文件路径
    static let relativeOutputFile = "ios/AppConfigSecrets.swift"

    // 忽略目录
    static let ignoredFolders = ["Tests", "Pods", "Vendor", "Scripts", "Fastlane"]

    // 忽略文件
    static let ignoredFiles = [
        "AppConfigSecrets.swift",
        "garbage_code_injection.swift",
        "obfuscate_string_constants_ios.swift"
    ]
}

// =======================================================
// 🚀 脚本逻辑
// =======================================================

class ConstantObfuscator {

    // [明文: 变量名]
    var stringMap: [String: String] = [:]
    let fileManager = FileManager.default
    var projectRootPath: String = ""

    // 正则表达式核心：
    // 捕获组 1: 前缀 (例如 "public static let MyKey = ")
    // 捕获组 2: 字符串值 (例如 ""http://api.com"")
    let pattern = "(.*\\bstatic\\s+let\\s+[a-zA-Z0-9_]+\\s*=\\s*)(\"[^\"\\\\]*\")"

    func run() {
        if !setupPaths() { return }

        let targetPath = (projectRootPath as NSString).appendingPathComponent(Config.relativeTargetDir)
        let outputPath = (projectRootPath as NSString).appendingPathComponent(Config.relativeOutputFile)

        print("🚀 开始精准扫描常量 (static let)...")
        let files = scanFiles(at: targetPath)
        print("📊 扫描到 \(files.count) 个文件")

        // 第一步：收集所有符合条件的字符串
        for file in files {
            collectStrings(from: file)
        }

        print("✅ 提取到 \(stringMap.count) 个常量字符串")

        if stringMap.isEmpty {
            print("⚠️ 未发现符合格式的常量，退出。")
            return
        }

        // 第二步：生成 Secrets 文件
        generateSecretFile(at: outputPath)

        // 第三步：精准替换
        print("🔄 开始替换源代码...")
        for file in files {
            replaceConstantsInFile(file)
        }

        print("\n🎉 全部完成！")
        print("👉 加密配置文件: \(outputPath)")
    }

    // -------------------------------------------------------
    // 1. 扫描与收集
    // -------------------------------------------------------

    func collectStrings(from path: String) {
        // [Fix] 显式指定 .utf8 编码以消除警告
        guard let content = try? String(contentsOfFile: path, encoding: .utf8) else { return }
        let regex = try! NSRegularExpression(pattern: pattern)
        let range = NSRange(content.startIndex..., in: content)

        // 遍历所有匹配行
        regex.enumerateMatches(in: content, options: [], range: range) { match, _, _ in
            guard let match = match, match.numberOfRanges == 3 else { return }

            // 获取 Group 2 (字符串部分，带引号)
            if let swiftRange = Range(match.range(at: 2), in: content) {
                let fullString = String(content[swiftRange]) // "abc"
                let rawContent = String(fullString.dropFirst().dropLast()) // abc

                // 排除太短的或者空的
                if !rawContent.isEmpty && rawContent.count > 1 {
                    if stringMap[rawContent] == nil {
                        stringMap[rawContent] = generateVariableName(for: rawContent)
                    }
                }
            }
        }
    }

    // -------------------------------------------------------
    // 2. 替换逻辑 (按行处理，更安全)
    // -------------------------------------------------------

    func replaceConstantsInFile(_ path: String) {
        // [Fix] 显式指定 .utf8 编码以消除警告
        guard let content = try? String(contentsOfFile: path, encoding: .utf8) else { return }

        var newLines: [String] = []
        let lines = content.components(separatedBy: .newlines)
        var modified = false
        let regex = try! NSRegularExpression(pattern: pattern)

        for line in lines {
            let range = NSRange(location: 0, length: line.utf16.count)

            // 检查这一行是否匹配 static let ... = "..."
            if let match = regex.firstMatch(in: line, options: [], range: range) {
                // 提取原来的字符串
                if let r2 = Range(match.range(at: 2), in: line) {
                    let fullQuotedString = String(line[r2]) // "abc"
                    let rawKey = String(fullQuotedString.dropFirst().dropLast()) // abc

                    // 如果这个字符串在我们的地图里
                    if let varName = stringMap[rawKey] {
                        // 替换逻辑：保留前缀(Group1)，替换后缀(Group2)
                        if let r1 = Range(match.range(at: 1), in: line) {
                            let prefix = String(line[r1]) // public static let xxx =
                            let newLine = "\(prefix)AppConfigSecrets.\(varName)"
                            newLines.append(newLine)
                            modified = true
                            continue // 处理下一行
                        }
                    }
                }
            }
            // 如果没匹配或没替换，保留原样
            newLines.append(line)
        }

        if modified {
            let newContent = newLines.joined(separator: "\n")
            try? newContent.write(toFile: path, atomically: true, encoding: .utf8)
            print("  📝 修改: \(URL(fileURLWithPath: path).lastPathComponent)")
        }
    }

    // -------------------------------------------------------
    // 3. 生成加密文件
    // -------------------------------------------------------

    func generateSecretFile(at path: String) {
        var output = """
        import Foundation

        /// 🔒 自动生成的字符串加密配置
        struct AppConfigSecrets {

            @inline(__always)
            static func r(_ data: [UInt8], _ k: UInt8) -> String {
                let d = data.map { $0 ^ k }
                return String(bytes: d, encoding: .utf8) ?? ""
            }

        """

        let sortedKeys = stringMap.keys.sorted()

        for key in sortedKeys {
            let varName = stringMap[key]!
            let salt = UInt8.random(in: 1...255)
            let bytes = Array(key.utf8)
            let encryptedBytes = bytes.map { $0 ^ salt }
            let hexArray = encryptedBytes.map { String(format: "0x%02X", $0) }.joined(separator: ", ")

            output += """

                /// "\(key)"
                static var \(varName): String { r([\(hexArray)], \(salt)) }
            """
        }

        output += "\n}\n"

        try? output.write(toFile: path, atomically: true, encoding: .utf8)
    }

    // -------------------------------------------------------
    // 辅助工具
    // -------------------------------------------------------

    func generateVariableName(for str: String) -> String {
        let safeChars = str.components(separatedBy: CharacterSet.alphanumerics.inverted).joined()
        let prefix = String(safeChars.prefix(15))
        let hash = djb2Hash(str)
        if prefix.isEmpty { return "k_\(hash)" }
        return "k_\(prefix)_\(hash)"
    }

    func djb2Hash(_ str: String) -> String {
        var hash: Int = 5381
        for scalar in str.unicodeScalars {
            hash = ((hash << 5) &+ hash) &+ Int(scalar.value)
        }
        return String(format: "%x", abs(hash))
    }

    func setupPaths() -> Bool {
        let currentDir = fileManager.currentDirectoryPath
        if fileManager.fileExists(atPath: (currentDir as NSString).appendingPathComponent("ios")) {
            projectRootPath = currentDir; return true
        }
        let parentDir = (currentDir as NSString).deletingLastPathComponent
        if fileManager.fileExists(atPath: (parentDir as NSString).appendingPathComponent("ios")) {
            projectRootPath = parentDir; return true
        }
        print("❌ 错误：请在项目根目录或 scripts 目录下运行。")
        return false
    }

    func scanFiles(at path: String) -> [String] {
        var results: [String] = []
        guard let enumerator = fileManager.enumerator(atPath: path) else { return [] }
        while let element = enumerator.nextObject() as? String {
            let fullPath = (path as NSString).appendingPathComponent(element)
            var isDir: ObjCBool = false
            if fileManager.fileExists(atPath: fullPath, isDirectory: &isDir), !isDir.boolValue {
                if fullPath.hasSuffix(".swift") {
                    let shouldIgnore = Config.ignoredFolders.contains { fullPath.contains("/\($0)/") } ||
                                       Config.ignoredFiles.contains { fullPath.hasSuffix($0) }
                    if !shouldIgnore { results.append(fullPath) }
                }
            }
        }
        return results
    }
}

// 执行
ConstantObfuscator().run()