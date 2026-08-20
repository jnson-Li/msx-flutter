package com.app.cv.flutter

import android.app.Activity
import android.content.Context
import android.os.Bundle
import androidx.lifecycle.LifecycleCoroutineScope
import com.app.cv.MainActivity
import com.app.cv.util.EventBusUtil
import com.app.cv.util.UriUtils
import org.greenrobot.eventbus.EventBus
import org.greenrobot.eventbus.Subscribe
import org.greenrobot.eventbus.ThreadMode
import com.app.cv.util.MessageEvent


interface IFlutterMainPageLifecycleDelegate {

    fun onCreate(savedInstanceState: Bundle?)

    fun onStart()

    fun onPause()

    fun onResume()

    fun onDestroy()
}

class DefaultPageDelegate : IFlutterMainPageLifecycleDelegate {
    override fun onCreate(savedInstanceState: Bundle?) {
    }

    override fun onStart() {
    }

    override fun onPause() {
    }

    override fun onResume() {
    }

    override fun onDestroy() {
    }

}

class FlutterMainPageDelegate(
    private val lifecycleScope: LifecycleCoroutineScope,
    private val flutterActivity: MainActivity,
    private val getContextCall: () -> Context,
) : IFlutterMainPageLifecycleDelegate{

    companion object {
        var mainActivityNotificationPopShowed = false
        const val GOOGLE_PLAY_UPDATE_REQUEST_CODE = 666
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        showNotificationEnableTip()
        if (getContextCall is Activity) {
            UriUtils(getContextCall).parseAppDeepLink(getContextCall.intent)

        }
    }

    @Subscribe(threadMode = ThreadMode.MAIN)
    fun onEventBusCome(event: MessageEvent) {
        //flutterActivity.receiveEvent(event)
    }

    override fun onStart() {
        if (!EventBus.getDefault().isRegistered(this)) {
            EventBusUtil().register(this)
        }
    }

    override fun onPause() {
    }


    override fun onResume() {

    }


    override fun onDestroy() {
        if (EventBus.getDefault().isRegistered(this)) {
            EventBusUtil().unregister(this)
        }
    }

    private fun showNotificationEnableTip() {
        if (mainActivityNotificationPopShowed) {
            return
        }
        mainActivityNotificationPopShowed = true

    }


}