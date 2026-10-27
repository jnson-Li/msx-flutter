import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.Base64
import java.util.UUID

plugins {
    id("com.android.application")
    id("kotlin-android")
    id("kotlin-kapt")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")

    id("com.google.gms.google-services")
    id("com.google.firebase.crashlytics")
    id("com.google.firebase.firebase-perf")
    id("com.huawei.agconnect")
}


// 正式签名读取允许缺失，真正的 JuPro/JuProGp Release 任务在执行前验证。
apply(from = rootProject.file("gradle/msx-release-signing.gradle.kts"))
@Suppress("UNCHECKED_CAST")
val msxReleaseSigning = extra["msxReleaseSigning"] as Map<String, String?>

// 客户端常量只允许一个生效定义；先移除注释但保留字符串，避免读取已注释的正式配置。
fun readPushClientConstant(source: String, name: String): String {
    val comments = Regex("""'(?:\\.|[^'\\])*'|//[^\r\n]*|/\*[\s\S]*?\*/""")
    val activeSource = comments.replace(source) { match ->
        if (match.value.startsWith("'")) match.value
        else match.value.replace(Regex("[^\r\n]"), " ")
    }
    val definitions = Regex("""^[ \t]*const\s+${Regex.escape(name)}\s*=\s*'([^']+)'\s*;""", RegexOption.MULTILINE)
        .findAll(activeSource).toList()
    check(definitions.size == 1) { "Missing or duplicate client push configuration: $name" }
    return definitions.single().groupValues[1]
}

// 原生网络栈与 Dart 共用 ENABLE_DEVTOOL，不能只依赖 debuggable（内部 Release 也需抓包）。
val enableDevToolProxy = project.findProperty("dart-defines")?.toString()
    ?.split(",")?.filter { it.isNotBlank() }?.any {
        String(Base64.getDecoder().decode(it), Charsets.UTF_8) == "ENABLE_DEVTOOL=true"
    } ?: false
val networkSecurityResource = if (enableDevToolProxy) {
    "@xml/network_security_devtool"
} else {
    "@xml/network_security_config"
}

// Intercom 独立覆盖优先于业务环境，仅选择 SDK 配置，不改变 API 环境或推送渠道。
val intercomDefines = project.findProperty("dart-defines")?.toString()?.split(",")
    ?.filter { it.isNotBlank() }?.map { String(Base64.getDecoder().decode(it), Charsets.UTF_8) }
    ?.filter { it.contains("=") }?.associate { it.substringBefore("=") to it.substringAfter("=") }
    ?: emptyMap()
val intercomEnvironment = (intercomDefines["MSXEnv"]?.takeIf { it.isNotEmpty() }
    ?: intercomDefines["MCMEnv"] ?: "prd").lowercase(Locale.ROOT)
val intercomWorkspaceOverride = intercomDefines["INTERCOM_WORKSPACE"]?.trim()?.takeIf { it.isNotEmpty() }
    ?: readPushClientConstant(
        rootProject.file("../lib/msx_untils/msx_intercom_config.dart").readText(),
        "intercomWorkspaceOverride"
    ).trim()
check(intercomWorkspaceOverride in setOf("auto", "test", "production")) {
    "INTERCOM_WORKSPACE must be auto, test or production"
}
val intercomProductionWorkspace = intercomWorkspaceOverride == "production" ||
    (intercomWorkspaceOverride == "auto" && intercomEnvironment in setOf("pre", "prd"))
val intercomWorkspacePrefix = if (intercomProductionWorkspace) "intercomProduction" else "intercomTest"

val configs = rootProject.extensions.extraProperties["android"] as Map<*, *>
val tPD = rootProject.extra["thirdPartyDependencies"] as Map<*, *>
val sD = rootProject.extra["supportDependencies"] as Map<*, *>
val tests = rootProject.extra["tests"] as Map<*, *>
val nD = rootProject.extra["netDependencies"] as Map<*, *>
val uD = rootProject.extra["uiDependencies"] as Map<*, *>
val pushConfigDebug = rootProject.extra["pushConfigDebug"] as Map<*, *>
val pushConfigRelease = rootProject.extra["pushConfigRelease"] as Map<*, *>
//val xtD = rootProject.extra["xtDeps"] as Map<*, *>

//布尔值转换
val fbUpload = (rootProject.extra["fireBaseUpload"] as? String)?.toBoolean() ?: false

val ext = rootProject.extensions.extraProperties
// CI 的 split-per-abi 构建由 Flutter Gradle 插件负责 ABI 拆分；普通本地包继续只保留 arm64。
val splitPerAbi = project.findProperty("split-per-abi")?.toString()?.toBoolean() == true
// Fastlane Store 强制开启优化；内部包由 optimize 参数决定，CI 默认关闭。
val ciAndroidOptimize = System.getenv("CI_ANDROID_OPTIMIZE")?.toBoolean() == true
val isCiBuild = System.getenv("CI")?.toBoolean() == true
// Fastlane/CI 通过 Gradle 属性覆盖构建号；未传入时继续使用 android/config.gradle 的本地默认值。
val buildNumberOverride = project.findProperty("build-number")?.toString()?.toIntOrNull()
val buildNameOverride = project.findProperty("build-name")?.toString()?.takeIf { it.isNotBlank() }

android {

    namespace = "com.app.cv"
    compileSdk = 36
    // jni 插件要求 NDK 28.2；NDK 新版本向后兼容旧版本。
    ndkVersion = "28.2.13676358"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }
    packaging {
        jniLibs {
            // 普通单包只保留 arm64；拆分包必须保留各自 ABI 的原生库，否则对应 APK 无法运行。
            if (!splitPerAbi) {
                excludes += listOf("lib/x86_64/**", "lib/armeabi-v7a/**")
            }
        }
    }
    packagingOptions {
        // 保留原有的 doNotStrip 配置
        doNotStrip("**/lib*Risk*.so")
        // 当遇到 libc++_shared.so 冲突时，使用第一个被发现的
        pickFirst ("**/libc++_shared.so")
    }
    buildFeatures {
        buildConfig = true
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }


    bundle {
        language {
            enableSplit = false
        }
        density {
            enableSplit = true
        }
        abi {
            enableSplit = false
        }
    }


    repositories {
        flatDir {
            dirs("libs")
        }
    }


    // 从同一 Dart 配置读取客户端 SDK 参数，原生后台进程启动不依赖 Flutter 引擎。
    val intercomConfig = rootProject.file("../lib/msx_untils/msx_intercom_config.dart").readText()
    fun intercomValue(name: String): String =
        readPushClientConstant(intercomConfig, name)

    defaultConfig {
        buildConfigField("String", "INTERCOM_APP_ID", "\"${intercomValue("${intercomWorkspacePrefix}AppId")}\"")
        buildConfigField("String", "INTERCOM_ANDROID_API_KEY", "\"${intercomValue("${intercomWorkspacePrefix}AndroidApiKey")}\"")
        // 两套均为可随客户端分发的配置，原生进程启动时按已保存环境选择。
        buildConfigField("String", "MSX_BUILD_ENV", "\"${if (intercomDefines["MSX_PACKAGE_PURPOSE"] == "store") "prd" else intercomEnvironment}\"")
        // 与 VS Code 的每次 Debug 构建序号一致；其他入口为本次构建生成标识，不改 versionCode。
        val debugBuildIdentity = intercomDefines["MSX_LOCAL_BUILD_SEQUENCE"]?.takeIf { it.isNotEmpty() }
            ?: UUID.randomUUID().toString()
        buildConfigField("String", "MSX_DEBUG_BUILD_ID", "\"${debugBuildIdentity}\"")
        buildConfigField("String", "MSX_WORKSPACE_OVERRIDE", "\"${intercomWorkspaceOverride}\"")
        for (workspace in listOf("Test", "Production")) {
            val field = workspace.uppercase(Locale.ROOT)
            buildConfigField("String", "INTERCOM_${field}_APP_ID", "\"${intercomValue("intercom${workspace}AppId")}\"")
            buildConfigField("String", "INTERCOM_${field}_API_KEY", "\"${intercomValue("intercom${workspace}AndroidApiKey")}\"")
        }
        applicationId = configs["applicationId"] as String
        minSdk =  configs["minSdkVersion"] as Int       //24
        targetSdk = configs["targetSdkVersion"] as Int  // 35
        versionCode = buildNumberOverride ?: configs["versionCode"] as Int         //flutter.versionCode
        versionName = buildNameOverride ?: configs["versionName"] as String         //flutter.versionName

        /*添加多dex分包支持（解决引入jar包的冲突）*/
        multiDexEnabled = true
        vectorDrawables.useSupportLibrary = true

        ndk {
            // Flutter 3.35+ 会自动设置 abiFilters，需要先清除
            abiFilters.clear()
            if (!splitPerAbi) {
                // 普通本地包设置支持的 so 库架构，只包含 arm64-v8a。
                abiFilters.add("arm64-v8a")
            }
        }
        manifestPlaceholders += mapOf(
            "APP_NAME" to configs["app_name"] as String,
            "APPLICATION_ID" to configs["applicationId"] as String,
            "ENGAGELAB_PRIVATES_APPKEY" to intercomValue("mtpushAppKey"),
            "ENGAGELAB_PRIVATES_CHANNEL" to intercomValue("mtpushDevelopmentChannel"),
            "ENGAGELAB_PRIVATES_PROCESS" to ":push",
            "NETWORK_SECURITY" to networkSecurityResource,


            // 若不集成厂商通道，可直接跳过以下配置
            "MEIZU_APPKEY" to pushConfigRelease["MEIZU_APPKEY"] as String,
            "MEIZU_APPID" to pushConfigRelease["MEIZU_APPID"] as String,
            "XIAOMI_APPID" to pushConfigRelease["XIAOMI_APPID"] as String,
            "XIAOMI_APPKEY" to pushConfigRelease["XIAOMI_APPKEY"] as String,
            "OPPO_APPKEY" to pushConfigRelease["OPPO_APPKEY"] as String,
            "OPPO_APPID" to pushConfigRelease["OPPO_APPID"] as String,
            "OPPO_APPSECRET" to pushConfigRelease["OPPO_APPSECRET"] as String,
            "VIVO_APPKEY" to pushConfigRelease["VIVO_APPKEY"] as String,
            "VIVO_APPID" to pushConfigRelease["VIVO_APPID"] as String,
            "HONOR_APPID" to pushConfigRelease["HONOR_APPID"] as String
        )


        javaCompileOptions {
            annotationProcessorOptions {
                arguments += mutableMapOf(
                    "resourcePackageName" to (android.defaultConfig.applicationId ?: "")
                )
            }
        }

        testInstrumentationRunner = "androidx.test.runner.AndroidJUnitRunner"
    }

    signingConfigs {
        getByName("debug") {
            // Debug 签名使用 Android 插件生成的默认 debug.keystore，无需正式 keystore 凭据。
        }
        create("release") {
            // 不用空密码或 debug 证书替代正式签名；缺失项由正式任务的前置校验报告。
            storeFile = rootProject.file(msxReleaseSigning.getValue("storeFile")!!)
            storePassword = msxReleaseSigning["storePassword"]
            keyAlias = msxReleaseSigning["keyAlias"]
            keyPassword = msxReleaseSigning["keyPassword"]
        }

    }

    buildTypes {
        getByName("release") {
            setProperty("archivesBaseName", "app")
            // 不显示Log
            buildConfigField("boolean", "LOG_DEBUG", "false")
            isDebuggable = false
            //Zipalign优化
//            isZipAlignEnabled = true
            // Store 在本地和 CI 都压缩资源；本地其他 Release 保留原有 R8 默认行为。
            isShrinkResources = ciAndroidOptimize
            isMinifyEnabled = !isCiBuild || ciAndroidOptimize
            // AAB 可携带原生符号供 Play Console 诊断；预编译且已剥离的库无法补回符号。
            if (ciAndroidOptimize) ndk.debugSymbolLevel = "SYMBOL_TABLE"
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )


            buildConfigField("boolean", "DEBUG", "false")
            // buildType 优先于 flavor；清空此层签名，让测试包使用 debug、正式包使用 release。
            signingConfig = null
            //To enable Crashlytics mapping file upload for specific build types:
            (this as ExtensionAware).extensions.configure<com.google.firebase.crashlytics.buildtools.gradle.CrashlyticsExtension> {
                isMappingFileUploadEnabled = fbUpload
            }

        }

        getByName("debug") {
            setProperty("archivesBaseName", "app")
            buildConfigField("boolean", "LOG_DEBUG", "true")
            isDebuggable = true

            signingConfig = signingConfigs.getByName("debug")
            buildConfigField("boolean", "DEBUG", "true")
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
            buildConfigField("boolean", "DEBUG", "true")
            buildConfigField("boolean", "RUN_TEST", "true")

            manifestPlaceholders += mapOf(
                "NETWORK_SECURITY" to "@xml/network_security_devtool",
                "APP_NAME" to configs["app_name"] as String,
                "APPLICATION_ID" to configs["applicationId"] as String,
            )

        }

        // 内部功能测试固定关闭 R8，避免第三方插件库分别混淆后产生重复类；预发分发包使用 release。
        create("internal") {
            initWith(getByName("release"))
            isDebuggable = false
            isMinifyEnabled = false
            isShrinkResources = false
            // initWith 会复制 buildType 配置；内部包同样按 flavor 选择证书。
            signingConfig = null
        }
    }


    flavorDimensions += listOf("diffPackage")

    productFlavors {
        create("JuTest") {
            dimension = "diffPackage"
            manifestPlaceholders.apply {
                put("APPLICATION_ID", configs["testAppId"] as String)

                put("NETWORK_SECURITY", networkSecurityResource)


                put("MEIZU_APPKEY", pushConfigDebug["MEIZU_APPKEY"] as String)
                put("MEIZU_APPID", pushConfigDebug["MEIZU_APPID"] as String)
                put("OPPO_APPKEY", pushConfigDebug["OPPO_APPKEY"] as String)
                put("OPPO_APPID", pushConfigDebug["OPPO_APPID"] as String)
                put("OPPO_APPSECRET", pushConfigDebug["OPPO_APPSECRET"] as String)
                put("VIVO_APPKEY", pushConfigDebug["VIVO_APPKEY"] as String)
                put("VIVO_APPID", pushConfigDebug["VIVO_APPID"] as String)
                put("HONOR_APPID", pushConfigDebug["HONOR_APPID"] as String)
            }

            applicationId = configs["testAppId"] as String
            resValue("string", "app_name", configs["app_name"] as String)
            buildConfigField("boolean", "IS_TEST", "true")
            buildConfigField("boolean", "RUN_TEST", "true")
            buildConfigField("boolean", "IS_GOOGLE_PLAY", "false")
            // 测试包可由 CI 独立构建，不依赖正式发布 keystore。
            signingConfig = signingConfigs.getByName("debug")
        }

        create("JuTestGp") {
            dimension = "diffPackage"
            manifestPlaceholders.apply {
                put("APPLICATION_ID", configs["testAppId"] as String)

                put("NETWORK_SECURITY", networkSecurityResource)
            }

            applicationId = configs["testAppId"] as String
            resValue("string", "app_name", configs["app_name"] as String)
            buildConfigField("boolean", "IS_TEST", "true")
            buildConfigField("boolean", "RUN_TEST", "true")
            buildConfigField("boolean", "IS_GOOGLE_PLAY", "true")
            // Google Play 测试 flavor 同样使用默认 debug 证书；正式 flavor 仍使用 release。
            signingConfig = signingConfigs.getByName("debug")
        }


        create("JuPro") {
            dimension = "diffPackage"
            // 正式渠道使用正式包名，与测试包独立安装和分发。
            applicationId = configs["applicationId"] as String
            manifestPlaceholders["APPLICATION_ID"] = configs["applicationId"] as String
            signingConfig = signingConfigs.getByName("release")
            resValue("string", "app_name", configs["app_name"] as String)
            buildConfigField("boolean", "RUN_TEST", "false")
            buildConfigField("boolean", "IS_TEST", "false")
            buildConfigField("boolean", "IS_GOOGLE_PLAY", "false")
        }

        create("JuProGp") {
            dimension = "diffPackage"
            // Google Play 正式渠道与普通正式渠道使用同一正式包身份。
            applicationId = configs["applicationId"] as String
            manifestPlaceholders["APPLICATION_ID"] = configs["applicationId"] as String
            signingConfig = signingConfigs.getByName("release")
            resValue("string", "app_name", configs["app_name"] as String)
            buildConfigField("boolean", "RUN_TEST", "false")
            buildConfigField("boolean", "IS_TEST", "false")
            buildConfigField("boolean", "IS_GOOGLE_PLAY", "true")
        }
    }

     applicationVariants.all {
        // Debug/profile keep default names (app-jutest-debug.apk) so Flutter/Android Studio
        // can find them. Timestamped names are only for release artifacts.
        if (buildType.name != "release") {
            return@all
        }
        outputs.all {
            if (this is com.android.build.gradle.internal.api.BaseVariantOutputImpl) {
                val date = SimpleDateFormat("yyyyMMdd_HHmmss", Locale.CHINA).format(Date())
                val configs = rootProject.extensions.extraProperties["android"] as? Map<*, *>
                val versionName = configs?.get("versionName") as? String ?: "unknown"
                outputFileName = outputFile?.name?.replace(".apk", "-$date-$versionName.apk") ?: outputFileName
            }
        }
    }



    sourceSets {
        getByName("main") {
            res.srcDirs("src/main/res", "src/main/res-night")
            jniLibs.srcDirs("libs", "src/main/jniLibs")
        }
    }

    // 解决打包出现的错误
    lint {
        abortOnError = false
        checkReleaseBuilds = false
        disable.add("MissingTranslation")
    }


}
// 正式任务图就绪后才将本地 key.properties 注入正式签名配置，测试任务不读取本地密钥文件。
gradle.taskGraph.whenReady {
    if (allTasks.any { it.name == "validateMsxReleaseSigning" }) {
        android.signingConfigs.getByName("release").apply {
            storeFile = rootProject.file(msxReleaseSigning.getValue("storeFile")!!)
            storePassword = msxReleaseSigning["storePassword"]
            keyAlias = msxReleaseSigning["keyAlias"]
            keyPassword = msxReleaseSigning["keyPassword"]
        }
    }
}

dependencies {
    implementation(fileTree(mapOf("dir" to "libs", "include" to listOf("*.jar"))))

    // flutter_user_certificates_android 的 Kotlin 插件类会被 Flutter 自动注册；
    // 显式声明模块，确保 GeneratedPluginRegistrant.java 编译时能拿到该类。
    implementation(project(":flutter_user_certificates_android"))

    testImplementation(tests["junit"].toString())
    androidTestImplementation(tests["test_junit"].toString())
    androidTestImplementation(tests["espresso_core"].toString())

    // Androidx 支持库
    implementation(sD["appcompat"].toString())
    implementation(sD["multidex"].toString())
//    implementation(sD["splashscreen"].toString())
//    implementation(sD["constraintlayout"].toString())
//
//    // 客服
    implementation(nD["zendesk_messaging"].toString())//不引用，客服页面适配会有问题
//
//    // Webview通信框架
//    implementation(tPD["DSBridge"].toString())
//

//
//    // Google Play 相关
    implementation(sD["installreferrer"].toString())
    implementation(sD["play_services_ads_identifier"].toString())
//
//    // 认证、加密和凭证管理
    implementation(sD["credentials"].toString())
    implementation(sD["credentials_play_services_auth"].toString())
//
    implementation("io.intercom.android:intercom-sdk:18.9.6")
    // EngageLab 与 RN 锁定同一版本；Google FCM 由宿主统一分流。
    implementation("com.engagelab:engagelab:5.4.2")
    implementation("com.engagelab.plugin:google:5.4.2")
    implementation("com.google.firebase:firebase-messaging:25.0.1")
    implementation("com.engagelab.plugin:huawei:5.4.2")
    implementation(tPD["hw_psuh"].toString())
    implementation("com.engagelab.plugin:meizu:5.4.2")
    implementation("com.engagelab.plugin:meizu_th_push:5.4.2")
    implementation("com.engagelab.plugin:oppo:5.4.2")
    implementation("com.engagelab.plugin:oppo_th_push:5.4.2")
    implementation("com.engagelab.plugin:vivo:5.4.2")
    implementation("commons-codec:commons-codec:1.6")

//    // Java 8+ 兼容
    coreLibraryDesugaring(sD["desugar_jdk_libs"].toString())


//    // Guava
    implementation("com.google.guava:guava:31.0.1-android")
//
//    // Wallet core
    api("com.trustwallet:wallet-core:4.2.15")
//
//    // 顶象 SDK (AAR)
    implementation(fileTree(mapOf("dir" to "libs", "include" to listOf("*.aar"))))
    implementation(files("libs/dx-risk-v7_7_3r_8e7e3b5f.aar"))

    implementation(tPD["rxTool"].toString())
    implementation("org.greenrobot:eventbus:3.3.1")
//    implementation(tPD["immersionbar"].toString())
//    implementation(tPD["immersionbar_ktx"].toString())
    implementation(tPD["utilcode"].toString())

//    implementation(nD["rxhttp"].toString())
//    implementation(nD["rxhttp_compiler"].toString())
//    implementation(nD["okhttp3"].toString())
//    implementation(nD["okhttp3_loginterceptor"].toString())



//
//    // UI 相关 popWindow
    implementation(uD["popup"].toString())
//
//    // 网络相关
////    implementation(project(xtD["fwNetwork"].toString()))
////    implementation(project(xtD["fwRxwebsocket"].toString()))
}

flutter {
    source = "../.."
}

// 包用途沿用当前 MSXEnv / ENABLE_DEVTOOL 配置：内部 Release 也保持测试渠道。
// 无显式 MSXEnv 时与 Dart 的 MCMEnv 默认 prd 一致，测试 flavor 仍不会归入正式渠道。
val pushDefines = project.findProperty("dart-defines")?.toString()?.split(",")
    ?.filter { it.isNotBlank() }?.map { String(Base64.getDecoder().decode(it), Charsets.UTF_8) }
    ?.filter { it.contains("=") }?.associate { it.substringBefore("=") to it.substringAfter("=") }
    ?: emptyMap()
val pushEnvironment = (pushDefines["MSXEnv"]?.takeIf { it.isNotEmpty() }
    ?: pushDefines["MCMEnv"] ?: "prd").lowercase(Locale.ROOT)
val pushClientSource = rootProject.file("../lib/msx_untils/msx_intercom_config.dart").readText()
fun pushChannelValue(name: String): String =
    readPushClientConstant(pushClientSource, name)
androidComponents.onVariants { variant ->
    val formalPackage = variant.buildType == "release" &&
        variant.productFlavors.any { it.second == "JuPro" || it.second == "JuProGp" } &&
        pushEnvironment == "prd" && pushDefines["ENABLE_DEVTOOL"] != "true" &&
        pushDefines["MSX_PACKAGE_PURPOSE"].let { it == null || it.isEmpty() || it == "store" }
    requireNotNull(variant.buildConfigFields).put("MSX_ALLOW_ENV_SWITCH",
        com.android.build.api.variant.BuildConfigField("boolean",
            (!formalPackage && pushDefines["MSX_PACKAGE_PURPOSE"] != "store").toString(),
            "Internal environment selection"))
    variant.manifestPlaceholders.put("ENGAGELAB_PRIVATES_CHANNEL", pushChannelValue(
        if (formalPackage) "mtpushProductionChannel" else "mtpushDevelopmentChannel"
    ))
}
