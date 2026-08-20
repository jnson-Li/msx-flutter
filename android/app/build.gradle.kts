import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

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


val configs = rootProject.extensions.extraProperties["android"] as Map<*, *>
val tPD = rootProject.extra["thirdPartyDependencies"] as Map<*, *>
val sD = rootProject.extra["supportDependencies"] as Map<*, *>
val tests = rootProject.extra["tests"] as Map<*, *>
val nD = rootProject.extra["netDependencies"] as Map<*, *>
val uD = rootProject.extra["uiDependencies"] as Map<*, *>
val pushConfigDebug = rootProject.extra["pushConfigDebug"] as Map<*, *>
val pushConfigRelease = rootProject.extra["pushConfigRelease"] as Map<*, *>
//val xtD = rootProject.extra["xtDeps"] as Map<*, *>
//val pushConfigGoogleRelease = rootProject.extra["googleConfigRelease"] as Map<*, *>

//布尔值转换
val fbUpload = (rootProject.extra["fireBaseUpload"] as? String)?.toBoolean() ?: false

val ext = rootProject.extensions.extraProperties

android {

    namespace = "com.app.cv"
    compileSdk = 36
//    ndkVersion = "27.0.12077973"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }
    packaging {
        jniLibs {
            // 排除不需要的架构，只保留 arm64-v8a
            excludes += listOf("lib/x86_64/**", "lib/armeabi-v7a/**")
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


    defaultConfig {
        applicationId = configs["applicationId"] as String
        minSdk =  configs["minSdkVersion"] as Int       //24
        targetSdk = configs["targetSdkVersion"] as Int  // 35
        versionCode = configs["versionCode"] as Int         //flutter.versionCode
        versionName =  configs["versionName"] as String         //flutter.versionName

        /*添加多dex分包支持（解决引入jar包的冲突）*/
        multiDexEnabled = true
        vectorDrawables.useSupportLibrary = true

        ndk {
            // Flutter 3.35+ 会自动设置 abiFilters，需要先清除
            abiFilters.clear()
            // 设置支持的so库架构，只包含 arm64-v8a
            abiFilters.add("arm64-v8a")
            // abiFilters.add("armeabi-v7a")  // 如需添加其他架构
        }
        manifestPlaceholders += mapOf(
            "APP_NAME" to configs["app_name"] as String,
            "APPLICATION_ID" to configs["applicationId"] as String,
            "JPUSH_PKGNAME" to configs["applicationId"] as String,
            "NETWORK_SECURITY" to "@xml/network_security_config",
            "JPUSH_APPKEY" to pushConfigRelease["JPUSH_APPKEY"] as String,
            "JPUSH_CHANNEL" to pushConfigRelease["JPUSH_CHANNEL"] as String,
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

            storeFile = file("../keystore/mxcm.jks")
            storePassword = "MXCMCoin"
            keyAlias = "MXCMCoin"
            keyPassword = "MXCMCoin"
        }
        create("release") {
            storeFile =file ("../keystore/mxcm.jks")
            storePassword = "MXCMCoin"
            keyAlias = "MXCMCoin"
            keyPassword = "MXCMCoin"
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
//            isShrinkResources = true
            isMinifyEnabled = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )


            buildConfigField("boolean", "DEBUG", "false")
            signingConfig = signingConfigs.getByName("release")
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
                "NETWORK_SECURITY" to "@xml/network_security_config",
                "APP_NAME" to configs["app_name"] as String,
                "APPLICATION_ID" to configs["applicationId"] as String,
            )

        }
    }


    flavorDimensions += listOf("diffPackage")

    productFlavors {
        create("JuTest") {
            dimension = "diffPackage"
            manifestPlaceholders.apply {
                put("APPLICATION_ID", configs["testAppId"] as String)
                put("JPUSH_PKGNAME", configs["testAppId"] as String)
                put("NETWORK_SECURITY", "@xml/network_security_config")
                put("JPUSH_APPKEY", pushConfigDebug["JPUSH_APPKEY"] as String)
                put("JPUSH_CHANNEL", pushConfigDebug["JPUSH_CHANNEL"] as String)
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
            signingConfig = signingConfigs.getByName("release")
        }

        create("JuTestGp") {
            dimension = "diffPackage"
            manifestPlaceholders.apply {
                put("APPLICATION_ID", configs["applicationId"] as String)
                put("JPUSH_PKGNAME", configs["applicationId"] as String)
                put("NETWORK_SECURITY", "@xml/network_security_config")
            }

            applicationId = configs["applicationId"] as String
            resValue("string", "app_name", configs["app_name"] as String)
            buildConfigField("boolean", "IS_TEST", "true")
            buildConfigField("boolean", "RUN_TEST", "true")
            buildConfigField("boolean", "IS_GOOGLE_PLAY", "true")
            signingConfig = signingConfigs.getByName("release")
        }


        create("JuPro") {
            dimension = "diffPackage"
            applicationId = configs["applicationId"] as String
            signingConfig = signingConfigs.getByName("release")
            resValue("string", "app_name", configs["app_name"] as String)
            buildConfigField("boolean", "RUN_TEST", "false")
            buildConfigField("boolean", "IS_TEST", "false")
            buildConfigField("boolean", "IS_GOOGLE_PLAY", "false")
        }

        create("JuProGp") {
            dimension = "diffPackage"
            applicationId = configs["applicationId"] as String
            signingConfig = signingConfigs.getByName("release")
            resValue("string", "app_name", "MSX-GP-Test")
            buildConfigField("boolean", "RUN_TEST", "false")
            buildConfigField("boolean", "IS_TEST", "false")
            buildConfigField("boolean", "IS_GOOGLE_PLAY", "true")
        }
    }

    applicationVariants.all {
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
dependencies {
    implementation(fileTree(mapOf("dir" to "libs", "include" to listOf("*.jar"))))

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
    // 推送相关
//    implementation(tPD["jpush"].toString())
    // 华为推送
    implementation(tPD["hw_psuh"].toString())
    implementation(tPD["hw_psuh_plugin"].toString())
//     FCM 推送
//    implementation(tPD["fb_psuh"].toString())
    implementation(tPD["fcm_plugin"].toString())
    // 魅族推送
    implementation(tPD["mz_push"].toString())
//    // VIVO 推送
    implementation(tPD["vivo_push"].toString())
    // OPPO 推送
    implementation(tPD["oppo_push"].toString())
    // 小米推送 (注释掉)
//    implementation(tPD["xm_push"].toString())
//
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