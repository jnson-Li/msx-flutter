package com.app.cv.util


import android.annotation.SuppressLint
import android.app.ActivityManager
import android.app.ActivityManager.RunningAppProcessInfo
import android.app.AppOpsManager
import android.app.NotificationManager
import android.content.Context
import android.content.Context.ACTIVITY_SERVICE
import android.os.Build


/**
 * 将本应用置顶到最前端
 * 当本应用位于后台时，则将它切换到最前端
 *
 * @param context
 */
fun setTopApp(context: Context) {
    if (!isRunningForeground(context)) {
        /**获取ActivityManager */
        val activityManager = context.getSystemService(ACTIVITY_SERVICE) as ActivityManager

        /**获得当前运行的task(任务) */
        val taskInfoList = activityManager.getRunningTasks(100)
        for (taskInfo in taskInfoList) {
            /**找到本应用的 task，并将它切换到前台 */
            if (taskInfo.topActivity?.packageName == context.packageName) {
                activityManager.moveTaskToFront(taskInfo.id, 0)
                break
            }
        }
    }
}


/**
 * 判断本应用是否已经位于最前端
 *
 * @param context
 * @return 本应用已经位于最前端时，返回 true；否则返回 false
 */
fun isRunningForeground(context: Context): Boolean {
    val activityManager = context.getSystemService(ACTIVITY_SERVICE) as ActivityManager
    val appProcessInfoList = activityManager.runningAppProcesses
    /**枚举进程 */
    for (appProcessInfo in appProcessInfoList) {
        if (appProcessInfo.importance == RunningAppProcessInfo.IMPORTANCE_FOREGROUND) {
            if (appProcessInfo.processName == context.applicationInfo.processName) {
                return true
            }
        }
    }
    return false
}


///*拦截到用户token失效，则退出当前账号，清空用户信息等操作*/
fun interceptorTokenFailure(isJump: Boolean = true) {
//    SPSettings.jcUserInfo = ""
    SPSettings.jcToken = ""
//    SPSettings.allCoinToken = ""
    SPSettings.hasFinger = false
    SPSettings.guideFinger = true
    SPSettings.gesturesInfo = ""

//    SPSettings.lastTimeToken = ""
    //JCCookieManager.clearToken()
    EventBusUtil().sendStickyEvent(MessageEvent(EventBusData.EventCode.LOGIN_STATUS).put(false))

}

@SuppressLint("NewApi") //@RequiresApi(api = Build.VERSION_CODES.KITKAT)
fun isNotificationEnabled(context: Context): Boolean {
    //判断是否开启通知权限
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
        //8.0手机以上
        if ((context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager).importance == NotificationManager.IMPORTANCE_NONE) {
            return false
        }
    }
    val CHECK_OP_NO_THROW = "checkOpNoThrow"
    val OP_POST_NOTIFICATION = "OP_POST_NOTIFICATION"

    val mAppOps = context.getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
    val appInfo = context.applicationInfo
    val pkg = context.applicationContext.packageName
    val uid = appInfo.uid

    try {
        var appOpsClass = Class.forName(AppOpsManager::class.java.name)
        val checkOpNoThrowMethod = appOpsClass.getMethod(
            CHECK_OP_NO_THROW, Integer.TYPE, Integer.TYPE,
            String::class.java
        )
        val opPostNotificationValue = appOpsClass.getDeclaredField(OP_POST_NOTIFICATION)
        val value = opPostNotificationValue[Int::class.java] as Int
        return checkOpNoThrowMethod.invoke(
            mAppOps,
            value,
            uid,
            pkg
        ) as Int == AppOpsManager.MODE_ALLOWED
    } catch (e: Exception) {
        e.printStackTrace()
    }
    return false
}


