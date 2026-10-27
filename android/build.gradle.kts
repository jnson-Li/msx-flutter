import com.android.build.gradle.BaseExtension
import org.gradle.kotlin.dsl.*
import org.gradle.api.tasks.Delete

apply(from = "${rootProject.projectDir}/config.gradle")

val githubUser = providers.gradleProperty("gpr_user")
    .orElse(providers.gradleProperty("gpr.user"))
    .orElse(providers.environmentVariable("GITHUB_USER"))
    .orNull
    .orEmpty()
val githubToken = providers.gradleProperty("gpr_key")
    .orElse(providers.gradleProperty("gpr.key"))
    .orElse(providers.environmentVariable("GITHUB_TOKEN"))
    .orNull
    .orEmpty()

buildscript {
    // 定义扩展属性
    extra.apply {
        set("kotlin_version", "2.2.20")
    }

    repositories {
        google()
        mavenCentral()
        maven { url = uri("https://jitpack.io") }
        // 华为推送（不需要可删除）
        maven { url = uri("https://developer.huawei.com/repo/") }
        // FCM 推送（不需要可删除）
        maven { url = uri("https://maven.google.com") }


    }

    dependencies {
        classpath("com.android.tools.build:gradle:8.11.1")
        classpath("com.neenbedankt.gradle.plugins:android-apt:1.8")
        classpath("org.jetbrains.kotlin:kotlin-gradle-plugin:2.2.20")
        classpath("com.google.gms:google-services:4.3.15")
        classpath("com.google.firebase:firebase-crashlytics-gradle:2.9.9")
        classpath("com.google.firebase:perf-plugin:1.4.2")
        classpath("com.alibaba:arouter-register:1.0.2")
        // classpath("com.bytedance.btrace:rhea-gradle-plugin:1.0.2")

        // 重复的 Google Services（已存在上方 4.3.15 版本）
        // classpath("com.google.gms:google-services:4.3.10")

        // 华为推送（不需要可删除）
        classpath("com.huawei.agconnect:agcp:1.9.1.300")
    }
}
allprojects {
    repositories {
        google()
        mavenCentral()

        maven { url = uri("https://plugins.gradle.org/m2/") }
        maven { url = uri("https://zendesk.jfrog.io/artifactory/repo") }

        // huawei push need，不需要 huawei 通道，则删除
        maven { url = uri("https://developer.huawei.com/repo/") }

        // fcm push，若不集成 FCM 通道，可直接跳过
        maven { url = uri("https://maven.google.com") }

        mavenCentral()
        google()

        maven { url = uri("https://jitpack.io") }
        maven { url = uri("https://zendesk.jfrog.io/zendesk/repo") }
        maven { url = uri("https://repo1.maven.org/maven2/") }
        maven { url = uri("https://s01.oss.sonatype.org/content/groups/public") }
        maven {
            url = uri("https://maven.pkg.github.com/trustwallet/wallet-core")
            credentials {
                username = githubUser
                password = githubToken
            }
        }
    }
}
//namespace全局配置
subprojects {

    configurations.all {
        exclude(group = "org.jetbrains.kotlin", module = "kotlin-android-extensions-runtime")
    }

    afterEvaluate {
        if (plugins.hasPlugin("com.android.library") || plugins.hasPlugin("com.android.application")) {
            val android = extensions.getByType<BaseExtension>()
            val namespace = android.namespace

            println("project: ${name} Namespace get: $namespace")

            val packageName = namespace ?: android.defaultConfig.applicationId
            ?: file(android.sourceSets["main"].manifest.srcFile)
                .takeIf { it.exists() }
                ?.readText()
                ?.substringAfter("package=\"")
                ?.substringBefore("\"")
            ?: group.toString()

            android.namespace = packageName
            println("Namespace set to: $packageName for project: $name")
        }
    }
}

///firebase配置
subprojects {
    afterEvaluate {
        if (plugins.hasPlugin("com.android.application") || plugins.hasPlugin("com.android.library")) {
            extensions.configure<BaseExtension> {
                buildFeatures.buildConfig = true
            }
        }
    }
}

val newBuildDir = rootProject.layout.buildDirectory.dir("../../build").get()
rootProject.layout.buildDirectory.set(newBuildDir)

subprojects {
    val newSubprojectBuildDir = newBuildDir.dir(project.name)
    project.layout.buildDirectory.set(newSubprojectBuildDir)
}

subprojects {
    evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
