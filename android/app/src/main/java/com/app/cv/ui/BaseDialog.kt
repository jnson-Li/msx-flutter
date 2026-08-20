package com.app.cv.ui

import android.app.Dialog
import android.content.Context
import android.content.DialogInterface

open class BaseDialog : Dialog {

    constructor(context: Context) : super(context)
    constructor(context: Context, themeResId: Int) : super(context, themeResId)
    constructor(
        context: Context,
        cancelable: Boolean,
        cancelListener: DialogInterface.OnCancelListener?
    ) : super(context, cancelable, cancelListener)

    fun showDialog() {
        if (!isShowing) show()
    }

    fun closeDialog() {
        if (isShowing) cancel()
    }
}