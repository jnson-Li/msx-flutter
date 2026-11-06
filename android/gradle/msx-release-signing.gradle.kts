import java.util.Properties
import java.io.File

// 相对于每位开发者的用户目录，不依赖用户名或项目检出位置。
val defaultSigningStorePath = "~/.config/msx-fastlane/android/msx.jks"
fun resolveSigningStorePath(path: String): String =
    if (path.startsWith("~/")) File(System.getProperty("user.home"), path.substring(2)).path
    else path

// 仅显式开启时生成待交接签名的 AAB；非法值不能静默改变发布签名行为。
val unsignedSetting = System.getenv("MSX_ANDROID_UNSIGNED_AAB")?.trim().orEmpty()
check(unsignedSetting in setOf("", "true", "false")) {
    "MSX_ANDROID_UNSIGNED_AAB must be true or false"
}
val unsignedAab = unsignedSetting == "true"
extra["msxUnsignedAab"] = unsignedAab

fun loadReleaseSigning(): Map<String, String?> {
    val signingProperties = Properties().apply {
        val propertiesFile = rootProject.file("key.properties")
        if (propertiesFile.exists()) propertiesFile.inputStream().use { load(it) }
    }
    fun signingValue(propertyName: String, environmentName: String): String? =
        System.getenv(environmentName)?.takeIf { it.isNotBlank() }
            ?: signingProperties.getProperty(propertyName)?.takeIf { it.isNotBlank() }

    return mapOf(
        "storeFile" to resolveSigningStorePath(
            signingValue("storeFile", "MSX_ANDROID_KEYSTORE_PATH") ?: defaultSigningStorePath),
        "storePassword" to signingValue("storePassword", "MSX_ANDROID_STORE_PASSWORD"),
        "keyAlias" to (signingValue("keyAlias", "MSX_ANDROID_KEY_ALIAS") ?: "MSXCoin"),
        "keyPassword" to signingValue("keyPassword", "MSX_ANDROID_KEY_PASSWORD")
    )
}

// Android 插件会在配置阶段固定签名参数，因此本地配置必须提前就绪。
// 缺失/损坏的配置只在正式校验任务中报错，测试包仍使用 debug 签名；无签名模式不读取文件。
val releaseSigning = mutableMapOf(
    "storeFile" to resolveSigningStorePath(
        System.getenv("MSX_ANDROID_KEYSTORE_PATH")?.takeIf { it.isNotBlank() }
            ?: defaultSigningStorePath),
    "storePassword" to if (unsignedAab) null else System.getenv("MSX_ANDROID_STORE_PASSWORD")?.takeIf { it.isNotBlank() },
    "keyAlias" to (System.getenv("MSX_ANDROID_KEY_ALIAS")?.takeIf { it.isNotBlank() }
        ?: "MSXCoin"),
    "keyPassword" to if (unsignedAab) null else System.getenv("MSX_ANDROID_KEY_PASSWORD")?.takeIf { it.isNotBlank() }
)
val signingLoadFailure = if (unsignedAab) null else runCatching {
    releaseSigning.putAll(loadReleaseSigning())
}.exceptionOrNull()
extra["msxReleaseSigning"] = releaseSigning

// 将验证作为正式 Release 变体任务的依赖，而不是依据命令行任务名提前抛错。
// 聚合任务或其他任务间接依赖正式 Release 时同样触发；普通配置和测试任务不执行。
val validateReleaseSigning = tasks.register("validateMsxReleaseSigning") {
    doLast {
        if (signingLoadFailure != null) {
            // 不透传 Properties 异常内容，避免将凭据值或文件内容带入日志。
            throw GradleException("Invalid Android release signing configuration in key.properties")
        }
        val requiredFields = mapOf(
            "storePassword" to "MSX_ANDROID_STORE_PASSWORD",
            "keyPassword" to "MSX_ANDROID_KEY_PASSWORD"
        )
        val missing = requiredFields.filterKeys { releaseSigning[it].isNullOrBlank() }
            .map { "${it.key} (${it.value})" }.toMutableList()
        if (!rootProject.file(releaseSigning.getValue("storeFile")!!).isFile) {
            missing.add("storeFile (MSX_ANDROID_KEYSTORE_PATH)")
        }
        if (missing.isNotEmpty()) {
            // 只报告字段名，不输出密码、别名值或证书路径。
            throw GradleException("Missing Android release signing configuration: ${missing.joinToString()}")
        }
    }
}
gradle.taskGraph.whenReady {
    // 按实际任务图约束无签名开关，兼容聚合入口，同时拒绝混入 APK 或测试构建。
    if (unsignedAab) {
        val formalBundle = Regex("bundleMSXPro(?:Play)?Release", RegexOption.IGNORE_CASE)
        val otherPackage = Regex("(?:assemble|install|package|bundle).*(?:Debug|Profile|Release|Internal)", RegexOption.IGNORE_CASE)
        check(allTasks.any { formalBundle.matches(it.name) } &&
            allTasks.none { it.project == project && otherPackage.matches(it.name) && !formalBundle.matches(it.name) }) {
            "Unsigned mode only supports formal Release AAB"
        }
    }
}
tasks.configureEach {
    if (!unsignedAab && Regex("MSXPro(?:Play)?Release", RegexOption.IGNORE_CASE).containsMatchIn(name)) {
        dependsOn(validateReleaseSigning)
    }
}
