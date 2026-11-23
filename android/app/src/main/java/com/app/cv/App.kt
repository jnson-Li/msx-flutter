package com.app.cv

import android.app.Activity
import android.app.Application
import android.content.Context
import android.content.ContextWrapper
import android.os.Bundle
import androidx.appcompat.app.AppCompatDelegate
import androidx.multidex.MultiDex
import androidx.multidex.MultiDexApplication
import com.app.cv.util.InitTool
import com.app.cv.util.SPSettings
import com.blankj.utilcode.util.ProcessUtils
import io.flutter.embedding.engine.FlutterEngineGroup
import java.lang.ref.WeakReference
import io.maido.intercom.IntercomFlutterPlugin
import io.intercom.android.sdk.Intercom
import com.engagelab.privates.push.api.MTPushPrivatesApi
import com.engagelab.privates.core.api.MTCorePrivatesApi
import com.google.firebase.messaging.FirebaseMessaging
import com.google.firebase.perf.metrics.AppStartTrace
import io.intercom.android.sdk.push.IntercomPushClient
import android.util.Log

lateinit var mApplication: Application

// 与 iOS 一样在原生进程启动时固定环境；Flutter 热重启不得视为进程重启。
object MsxEnvironmentBootstrap {
    val processId: String = java.util.UUID.randomUUID().toString()
    lateinit var environment: String
    private fun prefs(context: android.content.Context) =
        context.getSharedPreferences("msx_environment", android.content.Context.MODE_PRIVATE)
    private val identity: String get() = if (BuildConfig.DEBUG)
        "debug:${BuildConfig.APPLICATION_ID}:${BuildConfig.MSX_BUILD_ENV}:${BuildConfig.MSX_DEBUG_BUILD_ID}"
        else "${BuildConfig.VERSION_NAME}+${BuildConfig.VERSION_CODE}:${BuildConfig.MSX_BUILD_ENV}"

    fun initialize(context: android.content.Context) {
        val stored = prefs(context)
        val value = stored.getString("environment", null)
        // 同一构建恢复保存值，新 Debug 构建覆盖安装则采用新包参数，先于 SDK 初始化。
        environment = if (BuildConfig.MSX_ALLOW_ENV_SWITCH &&
            stored.getString("package", null) == identity &&
            value in setOf("develop", "test", "pre", "prd")) value!! else BuildConfig.MSX_BUILD_ENV
    }

    fun register(engine: io.flutter.embedding.engine.FlutterEngine, context: android.content.Context) {
        io.flutter.plugin.common.MethodChannel(engine.dartExecutor.binaryMessenger, "msx/environment")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getState" -> result.success(mapOf("processId" to processId,
                        "environment" to environment, "canSwitch" to BuildConfig.MSX_ALLOW_ENV_SWITCH, "package" to identity))
                    "terminate" -> {
                        // 仅内部包可执行；先返回桥接结果，再结束整个进程以重建原生 SDK。
                        if (!BuildConfig.MSX_ALLOW_ENV_SWITCH) {
                            result.error("environment_switch_disabled", null, null)
                        } else {
                            result.success(true)
                            android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
                                android.os.Process.killProcess(android.os.Process.myPid())
                            }, 100L)
                        }
                    }
                    "stage" -> {
                        val value = call.arguments as? String
                        if (!BuildConfig.MSX_ALLOW_ENV_SWITCH || value !in setOf("develop", "test", "pre", "prd")) {
                            result.error("invalid_environment", null, null)
                        } else {
                            result.success(prefs(context).edit().putString("environment", value)
                                .putString("package", identity).commit())
                        }
                    }
                    "clearAccount" -> {
                        SPSettings.jcToken = ""
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
        io.flutter.plugin.common.MethodChannel(engine.dartExecutor.binaryMessenger, "msx/push")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getRegistrationId" -> result.success(MTCorePrivatesApi.getRegistrationId(context) ?: "")
                    else -> result.notImplemented()
                }
            }
    }
}

class App : MultiDexApplication(),
    Application.ActivityLifecycleCallbacks {//, Thread.UncaughtExceptionHandler

    private var isRunInBackground: Boolean = true

    lateinit var engines: FlutterEngineGroup


    companion object {
        //用户信息
        var topActivityWeak: WeakReference<Activity>? = null
        var activityCount: Int = 0
        var isBackGround: Boolean = false

        var fromBgToForeground = false//是否是从后台运行切回来的

        lateinit var appPackageName: String
            private set
    }

    override fun attachBaseContext(base: Context?) {
        super.attachBaseContext(base)
        MultiDex.install(this)
    }

    override fun onCreate() {
        super.onCreate()
        if (!ProcessUtils.isMainProcess()) return
        // Firebase 在 ContentProvider 阶段注册启动计时，在首个 Activity 创建前移除该回调。
        // Flutter Profile 继承 Debug 的可调试标志，按构建类型区分。
        if (BuildConfig.BUILD_TYPE == "debug") {
            AppStartTrace.getInstance().unregisterActivityLifecycleCallbacks()
        }
        // 后台 FCM 可以直接启动应用进程：必须在 Flutter 引擎之前初始化 Intercom。
        MsxEnvironmentBootstrap.initialize(this)
        val productionWorkspace = BuildConfig.MSX_WORKSPACE_OVERRIDE == "production" ||
            (BuildConfig.MSX_WORKSPACE_OVERRIDE == "auto" &&
                MsxEnvironmentBootstrap.environment in setOf("pre", "prd"))
        val intercomAppId = if (productionWorkspace) BuildConfig.INTERCOM_PRODUCTION_APP_ID else BuildConfig.INTERCOM_TEST_APP_ID
        val intercomApiKey = if (productionWorkspace) BuildConfig.INTERCOM_PRODUCTION_API_KEY else BuildConfig.INTERCOM_TEST_API_KEY
        IntercomFlutterPlugin.initSdk(this, intercomAppId, intercomApiKey)
        Intercom.client().setLauncherVisibility(Intercom.Visibility.GONE)
        Intercom.client().setInAppMessageVisibility(Intercom.Visibility.GONE)
        MTCorePrivatesApi.configDebugMode(this, false)
        MTPushPrivatesApi.init(this)
        // 已有 FCM Token 不一定触发 onNewToken；启动时也同步给 Intercom。
        FirebaseMessaging.getInstance().token.addOnSuccessListener { token ->
            try {
                IntercomPushClient().sendTokenToIntercom(this, token)
            } catch (error: Exception) {
                Log.w("PushStartup", "Intercom token sync failed: ${error.javaClass.simpleName}")
            }
        }.addOnFailureListener { error ->
            Log.w("PushStartup", "FCM token unavailable: ${error.javaClass.simpleName}")
        }
        mApplication = this
        appPackageName = packageName
        InitTool.init(this)
        AppCompatDelegate.setDefaultNightMode(
            if (SPSettings.defaultNightMode) {
                AppCompatDelegate.MODE_NIGHT_YES
            } else {
                AppCompatDelegate.MODE_NIGHT_NO
            }
        )
        AppCompatDelegate.setCompatVectorFromResourcesEnabled(true)
        /*各类的初始化操作*/
        registerActivityLifecycleCallbacks(this)
        engines = FlutterEngineGroup(this)
    }


    override fun onActivityCreated(activity: Activity, p1: Bundle?) {}


    override fun onActivityStarted(activity: Activity) {
        topActivityWeak = WeakReference(activity)
        activityCount++
        if (isRunInBackground) {
            isRunInBackground = false

        }
    }

    override fun onActivityResumed(p0: Activity) {
    }

    override fun onActivityPaused(activity: Activity) {

    }

    override fun onActivityStopped(activity: Activity) {
        if (activity == topActivityWeak?.get()) {
            topActivityWeak = null
        }
        activityCount--
        try {
            if (activityCount == 0) {
                isRunInBackground = true


                fromBgToForeground = true

            }
        } catch (e: Exception) {

        }
    }

    override fun onActivitySaveInstanceState(activity: Activity, outState: Bundle) {

    }

    override fun onActivityDestroyed(p0: Activity) {}

}

object AppContext : ContextWrapper(mApplication)//ContextWrapper对Context上下文进行包装
