package com.app.cv.ui.act

import android.content.Intent
import android.os.Bundle
import android.util.Log
import androidx.appcompat.app.AppCompatActivity
import com.app.cv.BuildConfig
import com.app.cv.MainActivity
import com.app.cv.bridge.FlutterChannelManager
import com.app.cv.util.setTopApp
import com.tamsiree.rxkit.RxActivityTool.activityStack
import com.tamsiree.rxkit.RxActivityTool.launchActivity

/**
 * 透明activity处理消息
 */
class DeepLinkActivity : AppCompatActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        handleDeepLink(intent = intent)
        finish()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        handleDeepLink(intent = intent)

    }

    private fun handleDeepLink(intent: Intent?) {
        val action = intent?.action
        val data = intent?.data

        if (Intent.ACTION_VIEW == action && data != null) {
            if(activityStack.isNullOrEmpty()){

                launchActivity(this, BuildConfig.APPLICATION_ID,MainActivity::class.java.name)
            }else{
                setTopApp(this)
            }

            val scheme = data.scheme
            val host = data.host
            val path = data.path
            Log.e("FlutterChannel","scheme:${scheme}host:${host}path:${path}")
            val methodName = if (scheme.equals("http", ignoreCase = true) ||
                scheme.equals("https", ignoreCase = true)
            ) {
                "handlePushLink"
            } else {
                "handleInternalUri"
            }
            FlutterChannelManager.callFlutterMethod(
                methodName = methodName,
                args = mapOf("uri" to data.toString(), "isPresent" to false),
                callback = { result, errorCode, errorMsg ->
                    if (errorCode != null) {
                        Log.e("FlutterChannel", "调用失败: $errorCode - $errorMsg")
                    } else {
                        Log.d("FlutterChannel", "Flutter 返回结果: $result")
                    }
                }
            )

        }
    }

}