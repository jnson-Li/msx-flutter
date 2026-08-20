//
//  AuroraStraitHandler.swift

//
//  Created by jc on 2019/12/12.
//  Copyright © 2019 dz. All rights reserved.
//

import UIKit

class AuroraStraitHandler: NSObject {

    // 用户基本信息
    /// 是    登录状态码 1：登录正常 2：需要Google登录验证 3：需要异地登录验证 4：需要2和3的验证 5：需要设置资金安全密码
    var code: Int = 0
    /// 是    用户ID
    var userId: String = ""
    /// 是    用户名
    var userName: String = ""
    /// 否    手机号码对应国家码
    var countryCode: String = ""
    /// 否    手机号
    var mobile: String = ""
    /// 否    邮箱
    var email: String = ""
    /// 否    实名认证姓名，未认证时为空
    var realName: String = ""
    
    var regTime: String = ""
    
    /// 否    登录密码强度0-5
    var loginPwdLevel: Int = 0
    /// 否    资金密码强度0-5
    var safePwdLevel: Int = 0
    /// 否    是否设置登录密码： 0：否，1：是
    var loginPwd: Int = 0
    /// 否    是否设置资金密码： 0：否，1：是
    var safePwd: Int = 0
    /// 是    上级推荐人ID
    var recommendId: Int = 0
    /// 是    邀请码
    var recommendCode: String = ""
    /// 是    vip级别
    var vipLevel: Int = 0
    /// 是    vip级别名称
    var vipLevelName: String = ""
    // 用户认证信息
    /// 否    是否手机认证： 0：否，1：是
    var mobileAuth: Int = 0
    /// 否    是否邮箱认证： 0：否，1：是
    var emailAuth: Int = 0
    /// 否    是否开启GoogleAuth： 0：否，1：是
    var googleAuth: Int = 0
    /// 否    实名认证等级 0:未认证 2:实名认证 3:企业认证
    var authLevel: Int = 0
    /// 否    初级实名认证状态 0:未提交 1:审核失败 2:通过
    var initialAuth: Int = 0
    /// 否    高级实名认证状态 0:未提交 1:审核失败 2:通过
    var realAuth: Int = 0
    // 用户安全信息
    /// 是    上次登录IP
    var lastLoginIp: String = ""
    /// 是    上次登录时间
    var lastLoginTime: String = ""
    /// 否    登录验证策略： 1.密码（默认） 2.密码+Google验证码 3.密码+异地登录验证 4. 密码+Google验证码+异地登录验证
    var loginAuth: Int = 1
    
    /// 修改手机审核状态  0未提交，1审核中，2审核通过，3审核不通过
    var mobileAuthStatus: Int = 0
    /// 失败原因
    var mobileStatusMemo: String = ""
    /// 修改Google审核状态  0未提交，1审核中，2审核通过，3审核不通过
    var googleAuthStatus: Int = 0
    
    /// 修改email审核状态  0未提交，1审核中，2审核通过，3审核不通过
    var emailAuthStatus: Int = 0
    
    /// 合约状态：0-未开通；1-已开通
    var futuresOpenStatus: String = "0"
    
    var openId: String = ""
    var allCoinToken = "" // 全币种token
    var allCoinOpenCode = "" //  全币种userID
    
    /// 是否绑定矿池
    var miningOpenStatus: Int = 0
    
    /// 账户级别 1:主账户 2:子账户
    var userAccountLevel: Int = 1
    /// 子账户 ID
    var accountId: String = ""
    
    /// 用户头像
    var headImgUrl: String?
    /// 用户昵称
    var nickName: String?
    
    static var shared = AuroraStraitHandler()
    
    convenience init(json: JSON) {
        self.init()
        self.code = json["code"].intValue
        self.userId = json["userId"].stringValue
        self.userName = json["userName"].stringValue
        self.countryCode = json["countryCode"].stringValue
        self.mobile = json["mobile"].stringValue
        self.email = json["email"].stringValue
        self.realName = json["realName"].stringValue
        self.loginPwdLevel = json["loginPwdLevel"].intValue
        self.safePwdLevel = json["safePwdLevel"].intValue
        self.loginPwd = json["loginPwd"].intValue
        self.safePwd = json["safePwd"].intValue
        self.recommendId = json["recommendId"].intValue
        self.recommendCode = json["recommendCode"].stringValue
        self.vipLevel = json["vipLevel"].intValue
        self.vipLevelName = json["vipLevelName"].stringValue
        self.mobileAuth = json["mobileAuth"].intValue
        self.emailAuth = json["emailAuth"].intValue
        self.googleAuth = json["googleAuth"].intValue
        self.authLevel = json["authLevel"].intValue
        self.initialAuth = json["initialAuth"].intValue
        self.realAuth = json["realAuth"].intValue
        self.lastLoginIp = json["lastLoginIp"].stringValue
        self.lastLoginTime = json["lastLoginTime"].stringValue
        self.loginAuth = json["loginAuth"].intValue
        self.openId = json["openId"].stringValue
        self.mobileAuthStatus = json["mobileAuthStatus"].intValue
        self.mobileStatusMemo = json["mobileStatusMemo"].stringValue
        self.googleAuthStatus = json["googleAuthStatus"].intValue
        self.emailAuthStatus = json["emailAuthStatus"].intValue
        self.regTime = json["regTime"].stringValue
        self.futuresOpenStatus = json["futuresOpenStatus"].stringValue
        self.miningOpenStatus = json["miningOpenStatus"].intValue
        self.userAccountLevel = json["userAccountLevel"].intValue
        self.accountId = json["accountId"].stringValue
        self.headImgUrl = json["headImgUrl"].string
        self.nickName = json["nickName"].string
    }
    
}
