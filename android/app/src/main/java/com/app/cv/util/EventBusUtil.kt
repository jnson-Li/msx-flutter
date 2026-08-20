package com.app.cv.util

import org.greenrobot.eventbus.EventBus


class EventBusUtil {
    fun register(subscriber: Any) {
        EventBus.getDefault().register(subscriber)
    }

    fun unregister(subscriber: Any) {
        EventBus.getDefault().unregister(subscriber)
    }

    fun sendEvent(event: MessageEvent) {
        EventBus.getDefault().post(event)
    }

    fun sendStickyEvent(event: MessageEvent) {
        EventBus.getDefault().postSticky(event)
    }
}