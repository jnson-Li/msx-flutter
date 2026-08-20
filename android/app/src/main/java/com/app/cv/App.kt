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
import com.dx.mobile.risk.DXRisk
import io.flutter.embedding.engine.FlutterEngineGroup
import java.lang.ref.WeakReference
import com.dx.mobile.risk.RiskSdk
import com.app.cv.sdks.risk.JcRiskSdk

lateinit var mApplication: Application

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
        try {
//            JpusSdk.init(mApplication,BuildConfig.DEBUG)
//            DXRisk.setup(this)

            // 必须在主线程初始化
            JcRiskSdk.riskSdk = RiskSdk.setupInstance(this)

        } catch (_: Exception) {
        }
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