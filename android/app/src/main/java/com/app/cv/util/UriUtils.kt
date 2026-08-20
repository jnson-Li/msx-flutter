package com.app.cv.util

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.util.Log
import com.app.cv.App
import com.app.cv.FlutterRoutes
import com.app.cv.MainActivity
import com.app.cv.aconstant.UserInfoManager
import com.app.cv.flutter.FlutterEvent

/**
 * @ProjectName : JC
 * @Time : 2022/4/25 14:08
 * @Description : Uri 统一协议 跳转 工具类
 */
enum class UriType(val typeString: String) {
    NATIVE("mxcmappinternal")
}

interface IUriUtils {
    /*打开原生页面*/
    fun openNative(uri: Uri, name: String? = "", showError: Boolean = true)


    fun open(uri: String, name: String? = null, showError: Boolean = true) {
        Log.i("uri地址：", uri)
        try {
            val mUri = Uri.parse(uri.trim())
            when {
                mUri.scheme?.startsWith(UriType.NATIVE.typeString) == true -> {
                    openNative(mUri, name, showError)
                }

                else -> {
                    if (showError) {
                       // Toast.makeText(RxTool.getContext(),RxTool.getContext().getString(R.string.can_not_scan_code), Toast.LENGTH_LONG).show()

                    }
                }
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }
}


class UriUtils(val context: Context, val name: String? = "") : IUriUtils {



    fun parseUri(data: Uri) {
        if (data.scheme?.startsWith("http") == true || (data.host == "app.com" && data.scheme == "mxcmappinternal")) {
            UriUtils(context).open(data.toString(), showError = false)
        } else if (data.host?.startsWith("wwww.jcwork.com") == true ||
            data.host?.startsWith("www.jcwork.cn") == true
        ) {
            UriUtils(context).open(data.toString(), showError = false)
        }
    }

    fun parseAppDeepLink(intent: Intent) {
        //外部链接跳转过来解析
        /** 测试链接
         * adb shell am start \
        -W -a android.intent.action.VIEW \
        -d "juappinternal://juapp.com/transfer?type=1\&type=2" com.app.xt.test

        adb shell am start \
        -W -a android.intent.action.VIEW \
        -d "http://www.jc-qa.com/transfer" com.app.xt.test

        adb shell am start \
        -W -a android.intent.action.VIEW \
        -d "https://www.jc.com/zh-CN/transfer?type=1\&type=2" com.app.xt.test

         * */
        val data: Uri? = intent.data
        if (data != null) {
//            Log.d("appDeepLink", data.toString())
            parseUri(data)
        }
    }

    override fun openNative(uri: Uri, name: String?, showError: Boolean) {
        parse(context, uri, name, showError)
    }



}


/*解析Uri,并处理不同场景*/
private fun parse(context: Context, uri: Uri, name: String? = "", showError: Boolean = true) {
    Log.i("uri地址：", uri.path.toString())
    val topIsFlutter = App.topActivityWeak?.get() is MainActivity

    when (uri.path) {

        // 登录
        "/account/login" -> {
            if (topIsFlutter) {
                FlutterEvent().sendFlutterRouters(uri)
            } else {
                FlutterRoutes.startLogin(context)
            }
        }
        // 注册
        "/account/register" -> {
            if (topIsFlutter) {
                FlutterEvent().sendFlutterRouters(uri)
            } else {
                FlutterRoutes.startRegister(context)
            }
        }
        /*消息中心*/
        "/notifications" -> {
            if (UserInfoManager.isLogin()) {
                val type = uri.getQueryParameter("type")
                if (topIsFlutter) {
                    FlutterEvent().sendFlutterRouters(uri)
                } else {
                    FlutterRoutes.startNotificationPage(context, type)
                }
            } else {
                FlutterRoutes.startLogin(context)
            }
        }


        else -> {
            if (showError) {
                //跳转到不支持页面，不支持页面迁移到Flutter页面显示
                FlutterEvent().sendFlutterRouters(uri)
            }
        }
    }
}


