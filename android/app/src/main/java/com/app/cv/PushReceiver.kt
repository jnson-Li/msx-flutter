package com.app.cv

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.util.Log
import com.app.cv.push.VendorPushReportHelper
import com.engagelab.privates.push.api.NotificationMessage
import com.engagelab.privates.common.component.MTCommonReceiver

// EngageLab 仅处理自己的通知点击；Intercom FCM 点击继续由 Intercom SDK 处理。
class PushReceiver : MTCommonReceiver() {
    companion object {
        // EngageLab 推送链接与 Flutter 内部路由使用同一 Scheme。
        private val INTERNAL_SCHEMES = setOf("msxpro")
    }

    override fun onNotificationClicked(context: Context, message: NotificationMessage) {
        super.onNotificationClicked(context, message)
        VendorPushReportHelper.markReportedIfNew(message.messageId)
        val clickUrl = try {
            message.extras?.getString("click_link") ?: message.extras?.getString("clickUrl") ?: ""
        } catch (error: Exception) {
            Log.w("PushReceiver", "Invalid notification extras: ${error.javaClass.simpleName}")
            ""
        }
        // 外部参数只允许交给已有的内部 URI 鉴权路由，缺失或非法时打开通知中心。
        val requested = Uri.parse(clickUrl)
        val target = if ((requested.scheme in INTERNAL_SCHEMES && requested.host == "app.com") ||
            (requested.scheme in listOf("https", "http") && !requested.host.isNullOrEmpty())) {
            requested
        } else {
            Uri.parse("msxpro://app.com/notifications")
        }
        context.startActivity(Intent(context, MainActivity::class.java).apply {
            putExtra(VendorPushReportHelper.EXTRA_MSX_PUSH_NOTIFICATION, true)
            action = Intent.ACTION_VIEW
            data = target
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
        })
    }
}
