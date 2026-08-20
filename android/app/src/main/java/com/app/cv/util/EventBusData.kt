package com.app.cv.util

class EventBusData {
    object EventCode {

        /**
         * 用户切换了夜间模式和日间模式 变动了的通知
         */
        const val C_NIGHT_CHANGE = "C_NIGHT_CHANGE"

        /**
         * 登录，退出登录的通知
         */
        const val LOGIN_STATUS = "LOGIN_STATUS"

        /**
         * 切换了语言的通知
         */
        const val C_LAN = "C_LAN"

    }
}