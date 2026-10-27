package com.app.cv

import android.util.Log
import com.engagelab.privates.push.platform.google.callback.MTGoogleCallbackImp
import com.google.firebase.messaging.FirebaseMessagingService
import com.google.firebase.messaging.RemoteMessage
import io.intercom.android.sdk.push.IntercomPushClient

// FCM 统一入口：Token 同步给两个 SDK，消息按来源只交给一个接收器。
class PushMessagingService : FirebaseMessagingService() {
    private val intercom = IntercomPushClient()
    private lateinit var engagelab: MTGoogleCallbackImp

    override fun onCreate() {
        super.onCreate()
        engagelab = MTGoogleCallbackImp(this)
    }

    override fun onNewToken(token: String) {
        // 两个 Token 注册互不阻塞；只记录操作上下文，不输出 Token 或异常原文。
        try {
            intercom.sendTokenToIntercom(application, token)
        } catch (error: Exception) {
            Log.w("PushMessagingService", "Intercom token registration failed: ${error.javaClass.simpleName}")
        }
        try {
            engagelab.onNewToken(token)
        } catch (error: Exception) {
            Log.w("PushMessagingService", "EngageLab token registration failed: ${error.javaClass.simpleName}")
        }
    }

    override fun onMessageReceived(message: RemoteMessage) {
        if (intercom.isIntercomPush(message.data)) {
            intercom.handlePush(application, message.data)
        } else if (message.data.containsKey("MTMessageExtra") || message.data.containsKey("JMessageExtra")) {
            engagelab.onMessageReceived(message)
        } else {
            // 未识别的业务来源不交给另一个 SDK，避免重复或错误通知。
            Log.w("PushMessagingService", "Ignored FCM message from unknown provider")
        }
    }
}
