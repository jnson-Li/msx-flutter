package com.app.cv.ui

import android.content.Context
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.view.Window
import com.app.cv.R

class LoadingDialog(private val mContext: Context) : BaseDialog(mContext, R.style.TransparentDialog) {
    private fun init() {
        requestWindowFeature(Window.FEATURE_NO_TITLE)
        setCancelable(true)
        setCanceledOnTouchOutside(false)
        createView()
    }

    private fun createView() {
        val rootView: View = LayoutInflater.from(mContext).inflate(R.layout.dialog_loading, null)
        this.setContentView(
            rootView,
            ViewGroup.LayoutParams(
                ViewGroup.LayoutParams.WRAP_CONTENT,
                ViewGroup.LayoutParams.WRAP_CONTENT
            )
        )
    }

    init {
        init()
    }
}
