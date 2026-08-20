package com.app.cv.util

import android.annotation.SuppressLint
import android.app.Application
import com.tamsiree.rxkit.RxTool


object InitTool {

     lateinit var mContext: Application

    @SuppressLint("RestrictedApi")
    internal fun init(application: Application) {
        mContext = application
        RxTool.init(mContext)
    }

}