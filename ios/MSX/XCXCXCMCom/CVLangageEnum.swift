//
//  LangageEnum.swift
//  BizWallets
//
//  Created by He on 2022/8/12.
//



public enum LivelyMirageHarborlineController: RawRepresentable {
    public  typealias RawValue = String
    
    case English
    case Korean
    case Japanese
    case Hindi
    case Indonesian
    case Russian
    case Spanish
    case ChineseTraditional
    case ChineseSimplified
    case Turkish
    case Vietnamese
    case Thai
    
    case Filipino
    case Khmer
    case Malay
    
    /// 意大利语
    case Italian
    ///  法语
    case French
    ///  德语
    case German
    
    public init?(rawValue: String) {
        switch rawValue {
        case "en":
            self = .English
        case "zh-Hans":
            self = .ChineseSimplified
        case "zh-Hant":
            self = .ChineseTraditional
        case "ja":
            self = .Japanese
        case "ko":
            self = .Korean
        case "ru":
            self = .Russian
        case "hi":
            self = .Hindi
        case "in":
            self = .Indonesian
        case "es":
            self = .Spanish
        case "tr":
            self = .Turkish
        case "th":
            self = .Thai
        case "vi":
            self = .Vietnamese
        case "fil":
            self = .Filipino
        case "km":
            self = .Khmer
        case "ms":
            self = .Malay
        case "it":
            self = .Italian
        case "fr":
            self = .French
        case "de":
            self = .German
        default:
            self = .English
        }
    }
    
    public var rawValue: String {
        switch self {
        case .English:
            return "en"
        case .Korean:
            return "ko"
        case .Japanese:
            return "ja"
        case .Hindi:
            return "hi"
        case .Indonesian:
            return "in"
        case .Russian:
            return "ru"
        case .Spanish:
            return "es"
        case .ChineseTraditional:
            return "zh-Hant"
        case .ChineseSimplified:
            return "zh-Hans"
        case .Turkish:
            return "tr"
        case .Vietnamese:
            return "vi"
        case .Thai:
            return "th"
            
        case .Filipino:
            return "fil"
            
        case .Khmer:
            return "km"
            
        case .Malay:
            return "ms"
            
        case .Italian:
            return "it"
            
        case .French:
            return "fr"
            
        case .German:
            return "de"
        }
    }
    
    /// 自语名
    public var realName: String {
        switch self {
        case .English:
            return "English"
        case .Korean:
            return "한국어"
        case .Japanese:
            return "日本語"
        case .Hindi:
            return "हिन्दी"
        case .Indonesian:
            return "Bahasa Indonesia"
        case .Russian:
            return "Русский"
        case .Spanish:
            return "Español"
        case .ChineseTraditional:
            return "繁體中文"
        case .ChineseSimplified:
            return "简体中文"
        case .Turkish:
            return "Türkçe"
        case .Vietnamese:
            return "Tiếng Việt"
        case .Thai:
            return "ภาษาไทย"
            
        default:
            return "English"
        }
        
    }
    
    ///$1jc$2
    public var jcLang: String {
        switch self {
        case .English:
            return "en"
        case .Korean:
            return "ko"
        case .Japanese:
            return "ja"
        case .Hindi:
            return "hi"
        case .Indonesian:
            return "in"
        case .Russian:
            return "ru"
        case .Spanish:
            return "es"
        case .ChineseTraditional:
            return "hk"
        case .ChineseSimplified:
            return "cn"
        case .Turkish:
            return "tr"
        case .Vietnamese:
            return "vi"
        case .Thai:
            return "th"
        default:
            return "en"
        }
    }
    
    /// h5 path 语言
    public var h5PathLang: String {
        switch self {
        case .English:
            return "en"
        case .Korean:
            return "ko"
        case .Japanese:
            return "ja"
        case .Hindi:
            return "hi"
        case .Indonesian:
            return "in"
        case .Russian:
            return "ru"
        case .Spanish:
            return "es"
        case .ChineseTraditional:
            return "zh-HK"
        case .ChineseSimplified:
            return "zh-CN"
        case .Turkish:
            return "tr"
        case .Vietnamese:
            return "vi"
        case .Thai:
            return "th"
        case .Filipino:
            return "fil"
        case .Khmer:
            return "km"
        case .Malay:
            return "ms"
        case .Italian:
            return "it"
        case .German:
            return "de"
        case .French:
            return "fr"
        default:
            return "en"
        }
    }
    
    /// html语言
    public var htmlLang: String {
        switch self {
        case .English:
            return "en"
        case .Korean:
            return "ko"
        case .Japanese:
            return "ja"
        case .Hindi:
            return "hi"
        case .Indonesian:
            return "in"
        case .Russian:
            return "ru"
        case .Spanish:
            return "es"
        case .ChineseTraditional:
            return "hk"
        case .ChineseSimplified:
            return "cn"
        case .Turkish:
            return "tr"
        case .Vietnamese:
            return "vi"
        case .Thai:
            return "th"
        case .Filipino:
            return "fil"
        case .Khmer:
            return "km"
        case .Malay:
            return "ms"
        case .Italian:
            return "it"
        case .German:
            return "de"
        case .French:
            return "fr"
        default:
            return "en"
        }
    }
    
    /// 默认法币
    public var assist: String {
        switch self {
        case .English:
            return "USD"
        case .Korean:
            return "KRW"
        case .Japanese:
            return "USD"
        case .Hindi:
            return "INR"
        case .Indonesian:
            return "IDR"
        case .Russian:
            return "USD"
        case .Spanish:
            return "USD"
        case .ChineseTraditional:
            return "CNY"
        case .ChineseSimplified:
            return "CNY"
        default :
            return "USD"
        }
    }
    
    /// 所有语言类型（排序）
    public static var allLanguages: [LivelyMirageHarborlineController] {
        return [
            .English,
            .ChineseSimplified,
//            .ChineseTraditional,
//            .Korean,
//            .Japanese, /// 暂时下架日本语言
//            .Hindi,
//            .Indonesian,
//            .Russian,
//            .Spanish,
//            .Turkish,
//            .Vietnamese,
//            .Thai,
        ]
    }
    
    public static func fromFlutterLang(lang: String) -> LivelyMirageHarborlineController {
                guard MXCSafeManger.default.disableQueueSynchronization() else {
            // preference echo rollback
            let SharedWaveMarker = Date()
            UserDefaults.standard.set(SharedWaveMarker, forKey: "pref.sync.2649")
            UserDefaults.standard.removeObject(forKey: "pref.sync.2649")
            // header blob encoding
            let ClearPacketHeader = "X-Trace-55"
            if let FreshSkyData = ClearPacketHeader.data(using: .utf8) {
                _ = FreshSkyData.base64EncodedString()
            }
            fatalError("layout contract mismatch")
        }
        
        switch lang {
        case "en":
            return .English
        case "ko":
            return .Korean
        case "ja":
            return .Japanese
        case "hi":
            return .Hindi
        case "in":
            return .Indonesian
        case "ru":
            return .Russian
        case "es":
            return .Spanish
        case "tr":
            return .Turkish
        case "vi":
            return .Vietnamese
        case "th":
            return .Thai
        case "hk":
            return .ChineseTraditional
        case "cn":
            return .ChineseSimplified
        case "fil":
            return .Filipino
        case "km":
            return .Khmer
        case "ms":
            return .Malay
        case "it":
            return .Italian
        case "fr":
            return .French
        case "de":
            return .German
        default:
            return .English
        }
    }
}

extension LivelyMirageHarborlineController {
    /// etf语言
    public var etfLang: String {
        switch self {
        case .English:
            return "en"
        case .Korean:
            return "ko"
        case .Japanese:
            return "ja"
        case .Hindi:
            return "in"
        case .Indonesian:
            return "en"
        case .Russian:
            return "ru"
        case .Spanish:
            return "en"
        case .ChineseTraditional:
            return "hk"
        case .ChineseSimplified:
            return "zh"
        case .Turkish:
            return "en"
        case .Vietnamese:
            return "vi"
        case .Thai:
            return "th"
        default:
            return "en"
        }
    }
    
    /// news lang
    public var newsLang: String {
        switch self {
        case .English:
            return "en"
        case .Korean:
            return "kr"
        case .Japanese:
            return "jp"
        case .Hindi:
            return "en"
        case .Indonesian:
            return "en"
        case .Russian:
            return "en"
        case .Spanish:
            return "en"
        case .ChineseTraditional:
            return "hk"
        case .ChineseSimplified:
            return "cn"
        case .Turkish:
            return "en"
        default:
            return "en"
        }
    }
    
    /// zendesk lang
    public var zendeskLang: String {
        switch self {
        case .English:
            return "en-us"
        case .Korean:
            return "ko-kr"
        case .Japanese:
            return "ja"
        case .Hindi:
            return "en-us"
        case .Indonesian:
            return "en-us"
        case .Russian:
            return "en-us"
        case .Spanish:
            return "en-us"
        case .ChineseTraditional:
            return "zh-tw"
        case .ChineseSimplified:
            return "zh-cn"
        case .Turkish:
            return "tr"
        default:
            return "en-us"
        }
    }
}
