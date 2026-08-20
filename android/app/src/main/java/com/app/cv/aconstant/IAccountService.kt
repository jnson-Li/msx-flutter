package com.app.cv.aconstant

import com.app.cv.util.SPSettings


object UserInfoManager {


    /**
     * 同步获取用户是否登录
     * 获取的是 APP 内存的缓存的用户信息
     */
    fun isLogin(): Boolean {
        return SPSettings.jcToken.isNotEmpty()
    }

}