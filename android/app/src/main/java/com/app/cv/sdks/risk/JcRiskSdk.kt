package com.app.cv.sdks.risk

import com.app.cv.App
import com.app.cv.util.SPSettings.lastTimeRistToken
import com.app.cv.util.SPSettings.riskToken
import com.dx.mobile.risk.DXRisk
import com.dx.mobile.risk.PrivacyFlag
import com.dx.mobile.risk.RiskApp
import com.dx.mobile.risk.RiskSdk


object JcRiskSdk {
    interface OnRiskCallBack{
        fun callback(riskToken:String)
    }
    private const val APPID="a6b7ec2ee1a2e0dee81b2a6c715222eb"

    var riskSdk: RiskSdk? = null
    private const val VALID_DAYS = 7
    private const val VALID_MS = VALID_DAYS * 24 * 60 * 60 * 1000L  // 7天毫秒
    fun initRiskToken(callBack: OnRiskCallBack){
        Thread {
            riskToken =getToken()
            callBack.callback(riskToken)
        }.start()
    }

    fun getToken(): String {
        // 先取缓存
        val localToken = getValidToken()
        if (localToken != null) {
            return localToken
        }

        // 过期或没有 -> 请求新的 token
        val newToken = requestTokenFromRiskServer()

        // 保存
        saveToken(newToken)

        return newToken
    }

    /**
     * 保存token和有效期
     */
    fun saveToken(token:String){
        //40长度限制
        if(riskToken.length <= 40) {
            riskToken = token
            lastTimeRistToken = System.currentTimeMillis()
        }
    }

    /**
     * 是否过期
     */
    private fun isExpired(): Boolean {
        val time = lastTimeRistToken
        if (time == 0L) return true

        val duration = System.currentTimeMillis() - time

        return duration.compareTo(VALID_MS)>0
    }

    /**
     * 获取 token，如果过期返回 null
     */
    fun getValidToken(): String? {
        val token = riskToken
        return if (isExpired()) null else token
    }

    /**
     * 网络获取
     */
    fun requestTokenFromRiskServer(): String {
        if(riskSdk!=null) {
            val app: RiskApp = riskSdk!!.getRiskApp(APPID)
            app.setAllowPrivacyList(PrivacyFlag.ALL)
            val params =
                HashMap<String, String>()
            params.put(DXRisk.KEY_URL, "https://constid.aisecurius.com/udid/m1")
            //此配置关闭SDK缓存，表示每次调用接口都是强制采集信息
//            params.put("PRIVATE_CLEAR_TOKEN", "true")
            app.init(params);
            val token = app.getToken();
            return token
        }
        return ""
    }
}
