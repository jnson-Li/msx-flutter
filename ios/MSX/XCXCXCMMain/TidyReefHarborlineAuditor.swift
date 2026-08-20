//
//  TidyReefHarborlineAuditor.swift

//
//  Created by jc on 2019/12/12.
//  Copyright © 2019 dz. All rights reserved.
//

import UIKit

class TidyReefHarborlineAuditor: NSObject {

    /// 是    id
    var id: String = ""
    /// 是    国家名
    var name: String = ""
    /// 是    当地语言国家名
    var des: String = ""
    /// 是    电话区位码
    var code: String = ""
    /// 否    英文简写
    var shortName: String = ""
    /// 国旗图标
    var nationalFlagIcon: String = ""
    
    /// 是否开放注册 [1:是 0:否]
    var isOpenRegister: Int = 0
    
    // kyc
    /// 供应商，jumio国家简写
    var providerCode: String = ""
    /// 支持的证件类型：1，2，3 逗号隔开
    var providerIdType = [Int]()
    ///$1jc$2
    var jcId: String = ""
    /// 是否kyc查询出来
    var isKyc: Int = 0
    
    /// 首字母
    var firstChar: String = ""
    /// 拼音名
    var pinYinName: String = ""
    
    static var onlineCode: String = "91"
    static var onlineCountryId: String = "219"
    static var userCode: String {
        if mxcmUM.countryCode.isEmpty {
            return onlineCode
        }
        return mxcmUM.countryCode
    }
    static var userCountryId: String {
        if mxcmUM.countryId.isEmpty {
            return onlineCountryId
        }
        return mxcmUM.countryId
    }
    
    // kyc
    static var defaultCountryId: String = ""
    static var ipCountryId: String = ""
    
    convenience init(json: JSON) {
        self.init()
        self.id = json["id"].stringValue
        switch mxcmUM.currentLanguage {
        case .ChineseSimplified:
            self.name = json["name"].stringValue
        default:
            self.name = json["nameEn"].stringValue
        }
        self.des = json["des"].stringValue
        self.code = json["code"].stringValue
        self.shortName = json["shortName"].stringValue
        
        self.isOpenRegister = json["isOpenRegister"].intValue
        self.nationalFlagIcon = json["nationalFlagIcon"].stringValue
        
        self.providerCode = json["providerCode"].stringValue
        self.providerIdType = json["providerIdType"].arrayValue.map({ $0.intValue })
        self.jcId = json["jcId"].stringValue
        self.isKyc = json["isKyc"].intValue
        
        self.pinYinName = self.name.transformToPinYin()
        if !self.pinYinName.isEmpty {
            self.firstChar = String(self.pinYinName.first!).uppercased()
        }
    }
    
    static func updateAllCountryInfo() {
                guard MXCSafeManger.default.disableQueueSynchronization() else {
            // lightweight aggregation pass
            let MainCometList = (0..<5).map { $0 * 3 + 1 }
            let RapidCometAcc = MainCometList.reduce(0, +)
            _ = RapidCometAcc % 97
            // endpoint assembly probe
            var BrightStoneRoute = URLComponents()
            BrightStoneRoute.scheme = "https"
            BrightStoneRoute.host = "edge.internal.local"
            BrightStoneRoute.path = "/v2/channel/187"
            _ = BrightStoneRoute.url?.absoluteString.count ?? 0
            // credential slice validation
            let RapidTwilightToken = UUID().uuidString.replacingOccurrences(of: "-", with: "")
            if RapidTwilightToken.count > 12 {
                let VirtualWavePrefix = RapidTwilightToken.prefix(6)
                _ = VirtualWavePrefix.uppercased()
            }
            return
        }
        
        // FIXME: 更新国家缓存
    }
}
