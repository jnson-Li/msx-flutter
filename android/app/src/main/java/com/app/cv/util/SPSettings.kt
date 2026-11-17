package com.app.cv.util

import android.annotation.SuppressLint

@SuppressLint("StaticFieldLeak")
object SPSettings {

    var jcToken: String by Preference("jc_token", "")


    /*夜间模式*/
    var defaultNightMode: Boolean by Preference("default_NightModes", false)

    //设置了指纹
    var hasFinger: Boolean by Preference("hasFinger", false)

    var gesturesInfo: String by Preference("gesturesInfo", "")


    var guideFinger: Boolean by Preference("guideFinger", true)


    /*未绑定谷歌认证的弹窗上次显示时间*/
    var googleApprovePopup: String by Preference("googleApprovePopup", "")


}