package com.app.cv.flutter

import HostAppInfoApi
import android.content.Intent
import android.os.Build
import androidx.core.net.toUri
import com.app.cv.BuildConfig
import com.tamsiree.rxkit.RxTool
import android.provider.Settings
import com.app.cv.util.EventBusUtil
import com.app.cv.util.MessageEvent

class HostAppInfoHandler(private val delegate: HostContainerDelegate) : HostAppInfoApi {

    override fun flutterRouteUpdated(
        action: String?, hostUUID: String?, uri: String?, canPop: Boolean
    ): Boolean? {
        return delegate.flutterRouteUpdated(action, hostUUID, uri, canPop)
    }


    override fun passkeysRegister(authOptions: String, callback: (Result<String>) -> Unit) {
        delegate.passkeysRegister(authOptions, callback)
    }

    override fun passkeysVerify(authOptions: String, callback: (Result<String>) -> Unit) {
        delegate.passkeysVerify(authOptions, callback)
    }

    override fun getLocalAuthType(callback: (Result<Long?>) -> Unit) {
        return delegate.getLocalAuthType(callback)
    }


    override fun notificationPermissionsAccepted(callback: (Result<Boolean?>) -> Unit) {
        return delegate.notificationPermissionsAccepted(callback)
    }


    override fun setApplicationRotation(allowedRotation: Boolean): Boolean? {
        return delegate.setApplicationRotation(allowedRotation)
    }


    override fun sendNotification(event: String, params: Map<String, String>): Boolean? {
        val eventbus = MessageEvent(event)
        params.forEach {
            eventbus.bundle.putString(it.key, it.value)
        }
        EventBusUtil().sendEvent(eventbus)
        return true
    }

    override fun moveTaskToBackGround(): Boolean? {
        return delegate.moveTaskToBackGround()
    }

    override fun appIsAuditing(): Boolean? {
        return false
    }

    override fun androidGooglePlayUpdate(downloadLink: String) {
        try {
            val intent = Intent(Intent.ACTION_VIEW)
            intent.setData(("market://details?id=" + BuildConfig.APPLICATION_ID).toUri())
            intent.setPackage("com.google.vending") //这里对应的是谷歌商店，跳转别的商店改成对应的即可
            if (intent.resolveActivity(RxTool.getContext().getPackageManager()) != null) {
                RxTool.getContext().startActivity(intent)
            } else { //没有应用市场，通过浏览器跳转到Google Play
                val intent1 = Intent(Intent.ACTION_VIEW, downloadLink.toUri())
                intent1.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                RxTool.getContext().startActivity(intent1)
            }
        } catch (e: java.lang.Exception) {
            e.printStackTrace()
        }

    }

    override fun toSystemSettingPage() {
        try {
            val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                Intent(Settings.ACTION_BIOMETRIC_ENROLL)
            } else {
                Intent(Settings.ACTION_SECURITY_SETTINGS)
            }
            intent.flags = Intent.FLAG_ACTIVITY_NEW_TASK
            RxTool.getContext().startActivity(intent)
        } catch (e: Exception) {
            val intent = Intent(Settings.ACTION_SECURITY_SETTINGS)
            intent.flags = Intent.FLAG_ACTIVITY_NEW_TASK
            RxTool.getContext().startActivity(intent);
        }
    }

    override fun flutterLoaded() {
        return delegate.flutterLoaded()
    }

}

interface HostContainerDelegate {
    fun flutterRouteUpdated(
        action: String?, hostUUID: String?, uri: String?, canPop: Boolean
    ): Boolean?

    fun setApplicationRotation(allowedRotation: Boolean): Boolean?

    // 通知权限是否接受
    fun notificationPermissionsAccepted(callback: (Result<Boolean?>) -> Unit)

    fun moveTaskToBackGround(): Boolean?

    fun passkeysRegister(authOptions: String, callback: (Result<String>) -> Unit)
    fun passkeysVerify(authOptions: String, callback: (Result<String>) -> Unit)

    fun getLocalAuthType(callback: (Result<Long?>) -> Unit)

    fun flutterLoaded()
}
