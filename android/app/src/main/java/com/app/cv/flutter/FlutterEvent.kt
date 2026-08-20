package com.app.cv.flutter

import android.net.Uri
import com.app.cv.util.EventBusUtil
import com.app.cv.util.MessageEvent

class FlutterEvent {
    companion object {
        const val EVENT_BUS_FLUTTER_KEY = "EVENT_BUS_FLUTTER_KEY";


        // Flutter 解析路由事件
        const val EVENT_BUS_APP_FLUTTER_ROUTER_URI = "EVENT_BUS_APP_FLUTTER_ROUTER_URI";

    }


    fun sendFlutterRouters(uri: Uri) {
        val event = MessageEvent(EVENT_BUS_FLUTTER_KEY)
        event.eventName = EVENT_BUS_APP_FLUTTER_ROUTER_URI
        event.put(EVENT_BUS_APP_FLUTTER_ROUTER_URI)
        val host = uri.host
        val schema = uri.scheme
        event.params = hashMapOf(Pair("uri", uri.toString().replace("$schema://$host", "")))
        EventBusUtil().sendEvent(event)
    }

}