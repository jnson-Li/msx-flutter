package com.app.cv

import HostAppInfoApi
import android.annotation.SuppressLint
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.os.Bundle
import android.os.Handler
import android.util.Log
import android.widget.Toast
import androidx.activity.result.contract.ActivityResultContracts
import androidx.credentials.CreatePublicKeyCredentialRequest
import androidx.credentials.CreatePublicKeyCredentialResponse
import androidx.credentials.GetCredentialRequest
import androidx.credentials.GetPublicKeyCredentialOption
import androidx.credentials.PublicKeyCredential
import androidx.credentials.exceptions.GetCredentialCancellationException
import androidx.credentials.CredentialManager
import androidx.credentials.exceptions.CreateCredentialCancellationException
import androidx.lifecycle.lifecycleScope
import com.app.cv.bridge.FlutterChannelManager
import com.app.cv.bridge.MsxSocialShareChannel
import com.app.cv.flutter.DefaultPageDelegate
import com.app.cv.flutter.EngineBindings
import com.app.cv.flutter.EngineBindingsDelegate
import com.app.cv.flutter.FlutterMainPageDelegate
import com.app.cv.flutter.HostAppInfoHandler
import com.app.cv.flutter.HostContainerDelegate
import com.app.cv.flutter.IFlutterMainPageLifecycleDelegate
import com.app.cv.sdks.risk.JcRiskSdk
import com.app.cv.sdks.risk.JcRiskSdk.OnRiskCallBack
import com.app.cv.util.SPSettings
import com.app.cv.util.isNotificationEnabled
import com.tamsiree.rxkit.RxTool
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugins.GeneratedPluginRegistrant
import kotlinx.coroutines.launch

object FlutterRoutes {

    fun startNotificationPage(context: Context, type: String?) {
        goFlutter(context, "/notifications?type=${type}")
    }


    fun startLogin(context: Context) {
        goFlutter(context, "/account/login")
    }

    fun startRegister(context: Context) {
        goFlutter(context, "/account/register")
    }


    fun goFlutter(context: Context, router: String) {
        val intent = Intent(context, MainActivity::class.java)
        intent.putExtra("routerPath", router)
        context.startActivity(intent)
    }
}


class MainActivity : FlutterFragmentActivity(), EngineBindingsDelegate, HostContainerDelegate {
//    private val RISK_TRACE = "[RISK_TOKEN_TRACE]"
    private val hostAppInfoApi = HostAppInfoHandler(this)

    private var flutterMainPageDelegate: IFlutterMainPageLifecycleDelegate? = null

    private val requestCodeShare = 100001
    private val requestCodeDownLoad = 100002

    private var countDown = 5

    private lateinit var engineBindings: EngineBindings

    override fun getAppInfoHandler(): HostAppInfoApi {
        return hostAppInfoApi
    }

    fun isMainRootPage(): Boolean {
        return initRouter == "/";
    }

    private var initRouter = "/"


    @SuppressLint("CheckResult")
    override fun onCreate(savedInstanceState: Bundle?) {
        initRouter = intent.getStringExtra("routerPath") ?: "/"
        flutterMainPageDelegate =
            if (initRouter.split("?").firstOrNull() == "/") {
                FlutterMainPageDelegate(
                    lifecycleScope = lifecycleScope,
                    flutterActivity = this@MainActivity
                ) {
                    return@FlutterMainPageDelegate this@MainActivity
                }
            } else {
                DefaultPageDelegate()
            }
        flutterMainPageDelegate?.onCreate(savedInstanceState)
        engineBindings =
            EngineBindings(
                context = this,
                delegate = this,
                entrypoint = "main",
                initRoute = initRouter
            )
        super.onCreate(savedInstanceState)
        engineBindings.attach()
        // Android 13+ 两类通知共用系统权限；拒绝后不在每次启动重复弹窗。
        if (android.os.Build.VERSION.SDK_INT >= 33 &&
            checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS) != android.content.pm.PackageManager.PERMISSION_GRANTED &&
            !getPreferences(MODE_PRIVATE).getBoolean("pushPermissionRequested", false)) {
            getPreferences(MODE_PRIVATE).edit().putBoolean("pushPermissionRequested", true).apply()
            requestPermissionLauncher.launch(android.Manifest.permission.POST_NOTIFICATIONS)
        }
        initRiskToken()
        handleDeepLink(intent)
    }


    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        FlutterChannelManager.init(flutterEngine)
        MsxSocialShareChannel.register(flutterEngine, this)
        MsxEnvironmentBootstrap.register(flutterEngine, this)
        GeneratedPluginRegistrant.registerWith(flutterEngine);
    }



    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleDeepLink(intent)
    }


    private fun initRiskToken() {
        try {
            JcRiskSdk.initRiskToken((object : OnRiskCallBack {
                override fun callback(riskToken: String) {
                    runOnUiThread(kotlinx.coroutines.Runnable {
//                        Log.i("RiskSdk", "$RISK_TRACE native_callback => len=${riskToken.length}, token=$riskToken")
                        checkRiskToken(riskToken)
                        emitRiskToken()
                    })
                }
            }))
        } catch (_: Exception) {

        }
    }

    private fun checkRiskToken(riskToken: String) {
        //risktoken正常是40位，预留10位防止risktoken变长 重复5次
        if (riskToken.length > 50 && countDown != 0) {
            countDown--
            Handler().postDelayed(kotlinx.coroutines.Runnable {
                initRiskToken()
            }, 2000)
        }
    }

    private fun handleDeepLink(intent: Intent?) {
        val action = intent?.action
        val data = intent?.data

        if (Intent.ACTION_VIEW == action && data != null) {
            Log.d("FlutterChannel", "Dispatch native route")
                FlutterChannelManager.callFlutterMethod(
                    methodName = if (intent.getBooleanExtra("msxPushNotification", false)) "handlePushLink" else "handleInternalUri",
                    args = mapOf("uri" to data.toString(), "isPresent" to false),
                    callback = { result, errorCode, errorMsg ->
                        if (errorCode != null) {
                            Log.e("FlutterChannel", "Native route failed: $errorCode")
                        } else {
                            Log.d("FlutterChannel", "Flutter 返回结果: $result")
                        }
                    }
                )
            // 通知点击参数消费一次，避免 Activity 重建后重复导航。
            if (intent.getBooleanExtra("msxPushNotification", false)) {
                intent.removeExtra("msxPushNotification")
                intent.action = null
                intent.data = null
            }
        }
    }

    override fun applyOverrideConfiguration(overrideConfiguration: Configuration?) {
        if (overrideConfiguration != null) {
            val uiMode = overrideConfiguration.uiMode
            overrideConfiguration.setTo(baseContext.resources.configuration)
            overrideConfiguration.uiMode = uiMode
        }
        super.applyOverrideConfiguration(overrideConfiguration)
    }


    override fun onStart() {
        super.onStart()
        flutterMainPageDelegate?.onStart()
    }

    override fun moveTaskToBackGround(): Boolean? {
        moveTaskToBack(true)
        return true
    }

    override fun onDestroy() {
        super.onDestroy()
        flutterMainPageDelegate?.onDestroy()
        engineBindings.detach()
    }

    override fun onResume() {
        super.onResume()
        flutterMainPageDelegate?.onResume()
    }

    override fun onPause() {
        super.onPause()

        flutterMainPageDelegate?.onPause()
    }

    override fun provideFlutterEngine(context: Context): FlutterEngine {
        return engineBindings.engine
    }



    override fun flutterRouteUpdated(
        action: String?,
        hostUUID: String?,
        uri: String?,
        canPop: Boolean
    ): Boolean? {
        return true
    }



    override fun getLocalAuthType(callback: (Result<Long?>) -> Unit) {
        val hasFinger = false //BiometricPromptManager.from(this).hasEnrolledFingerprints()
        return callback.invoke(
            Result.success(
                if (hasFinger) {
                    1
                } else {
                    null
                }
            )
        )
    }



    override fun passkeysRegister(authOptions: String, callback: (Result<String>) -> Unit) {
        getPassKeyResponseJsonFromGoogle(authOptions, callback)
    }


    private var passkeyBusy = false

    // 创建与认证共享互斥锁；所有退出路径回调 Flutter，避免取消后页面永久等待。
    private fun runPasskey(callback: (Result<String>) -> Unit, operation: suspend () -> String) {
        if (passkeyBusy) {
            callback(Result.failure(IllegalStateException("PASSKEY_BUSY")))
            return
        }
        passkeyBusy = true
        lifecycleScope.launch {
            val result = try {
                Result.success(operation())
            } catch (error: Exception) {
                val cancelled = error is CreateCredentialCancellationException ||
                    error is GetCredentialCancellationException ||
                    error is kotlinx.coroutines.CancellationException
                // 不把平台异常中的凭证、challenge 或账户信息传入日志和 UI。
                Result.failure<String>(IllegalStateException(
                    if (cancelled) "PASSKEY_CANCELLED" else "PASSKEY_FAILED"))
            } finally {
                passkeyBusy = false
            }
            callback(result)
        }
    }

    private fun getPassKeyResponseJsonFromGoogle(authOptions: String, callback: (Result<String>) -> Unit) {
        runPasskey(callback) {
            val response = CredentialManager.create(this@MainActivity).createCredential(
                this@MainActivity, CreatePublicKeyCredentialRequest(authOptions)
            ) as CreatePublicKeyCredentialResponse
            response.registrationResponseJson
        }
    }

    override fun passkeysVerify(authOptions: String, callback: (Result<String>) -> Unit) {
        runPasskey(callback) {
            val request = GetCredentialRequest(listOf(GetPublicKeyCredentialOption(authOptions)))
            val response = CredentialManager.create(this@MainActivity).getCredential(this@MainActivity, request)
            val credential = response.credential as? PublicKeyCredential
                ?: throw IllegalStateException("PASSKEY_INVALID_RESULT")
            credential.authenticationResponseJson
        }
    }

    fun emitRiskToken() {
//        Log.i("RiskSdk", "$RISK_TRACE native_emit_to_flutter => len=${SPSettings.riskToken.length}, token=${SPSettings.riskToken}")
        engineBindings.flutterAppInfoApi.emitRiskToken(SPSettings.riskToken) {}
    }



    override fun setApplicationRotation(allowedRotation: Boolean): Boolean? {
        return true
    }

    override fun notificationPermissionsAccepted(callback: (Result<Boolean?>) -> Unit) {
        val enable = isNotificationEnabled(this)
        callback.invoke(Result.success(enable))
    }




    private val requestPermissionLauncher = registerForActivityResult(
        ActivityResultContracts.RequestPermission()
    ) { isGranted: Boolean ->
        if (isGranted) {
            // 权限被授予
        } else {
            // 权限被拒绝
        }
    }



    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)

    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        try {
//            checkPermissions(requestCode,permissions)
        } catch (e: java.lang.Exception) {
            e.printStackTrace()
            Toast.makeText(RxTool.getContext(),"权限申请回调中发生异常", Toast.LENGTH_LONG).show()
        }
    }


    override fun flutterLoaded(){
        FlutterChannelManager.delayHandlerChannelRouter()
    }
}