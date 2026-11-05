import 'dart:io';

import 'package:adjust_sdk/adjust.dart';
import 'package:adjust_sdk/adjust_attribution.dart';
import 'package:adjust_sdk/adjust_config.dart';
import 'package:adjust_sdk/adjust_event.dart';
import 'package:adjust_sdk/adjust_event_failure.dart';
import 'package:adjust_sdk/adjust_event_success.dart';
import 'package:adjust_sdk/adjust_session_failure.dart';
import 'package:adjust_sdk/adjust_session_success.dart';
import 'package:adjust_sdk/adjust_third_party_sharing.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_constants/msx_str_constants.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:sensors_analytics_flutter_plugin/sensors_analytics_flutter_plugin.dart';

import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';

enum MSXAdEventType {
  //记录事件收入 键值对{num:type,String:type} 第一个参数为数字类型
  Revenue,
  //收入事件去重
  DeduplicationId,
  //添加回传参数
  CallbackParameter, //键值对{String:type,String:type}
  //添加合作伙伴参数
  PartnerParameter, //键值对{String:type,String:type}
  //添加回传标识符
  CallbackId, //字符串

  Other // 没参数的
}

class MSXAdjustCode {
  //JuCoin的项目的事件
  String customerSupport = "n1p4f5";
  String deposit = "j4jc4p";
  String initialDeposit = "mue9j7";
  String kycSubmission = "876d7b";
  String loginFailure = "f2pn33";
  String loginSuccess = "yd7u3z";
  String registrationCompleted = "5bdm78";
  String registrationInitiated = "lfqnnt";
  String trade = "oo808l";
  String withdrawal = "8yncb6";
  String accountVerificationInitiated = "654e3m";
  String eventContest = "clwryc"; // 每週競賽的頁面，包括猜升跌和疯狂星期三 （點擊事件）
  String eventLesson = "ljy4q3"; //福利中心小課堂的頁面 （點擊事件）
  String inmailMessage = "5t3w5h"; //点击首页消息信息
  String contract = "rqt2y5"; //打开合约页面（点击事件）
  String contractSubmission = "89mrtx"; //提交合约交易
}

class MSXAdjustCodePackJuCoin {
  //JuCoin的项目的事件
  String customerSupport = "t6d7tm";
  String deposit = "z5bwcv";
  String initialDeposit = "af91pc";
  String kycSubmission = "cx1jrm";
  String loginFailure = "f2pn33"; //新包没换
  String loginSuccess = "av9f4s";
  String registrationCompleted = "f9flen";
  String registrationInitiated = "k83gu1";
  String trade = "uam5el";
  String withdrawal = "egtcpr";
  String accountVerificationInitiated = "wxmqxb";
  String eventContest = "clwryc"; // 每週競賽的頁面，包括猜升跌和疯狂星期三 （點擊事件）  //新包没换
  String eventLesson = "ljy4q3"; //福利中心小課堂的頁面 （點擊事件）                   //新包没换
  String inmailMessage = "ju83i2"; //点击首页消息信息
  String contract = "3dj9hd"; //打开合约页面（点击事件）
  String contractSubmission = "i1gdsb"; //提交合约交易
}

class MSXAdjustName {
  //JuCoin 事件名称
  String customerSupportName = "customerSupport";
  String depositName = "deposit";
  String initialDepositName = "initialDeposit";
  String kycSubmissionName = "kycSubmission";
  String loginFailureName = "loginFailure";
  String loginSuccessName = "loginSuccess";
  String registrationCompletedName = "registrationCompleted";
  String registrationInitiatedName = "registrationInitiated";
  String tradeName = "trade";
  String withdrawalName = "withdrawal";
  String accountVerificationInitiatedName = "accountVerificationInitiated";
  String eventContestName = "eventContest"; // 每週競賽的頁面，包括猜升跌和疯狂星期三 （點擊事件）
  String eventLessonName = "eventLesson"; //福利中心小課堂的頁面 （點擊事件）
  String inmailMessageName = "inmailMessage"; //点击首页消息信息
  String contractName = "contract"; //打开合约页面（点击事件）
  String contractSubmissionName = "contractSubmission"; //提交合约交易

  Map<String, String> setAdjustMap(String token) {
    if (token == MSXAdjustManager._singleton.jcAdjustToken) {
      return {
        customerSupportName: MSXAdjustCode().customerSupport,
        depositName: MSXAdjustCode().deposit,
        initialDepositName: MSXAdjustCode().initialDeposit,
        kycSubmissionName: MSXAdjustCode().kycSubmission,
        loginFailureName: MSXAdjustCode().loginFailure,
        loginSuccessName: MSXAdjustCode().loginSuccess,
        registrationCompletedName: MSXAdjustCode().registrationCompleted,
        registrationInitiatedName: MSXAdjustCode().registrationInitiated,
        tradeName: MSXAdjustCode().trade,
        withdrawalName: MSXAdjustCode().withdrawal,
        accountVerificationInitiatedName:
            MSXAdjustCode().accountVerificationInitiated,
        eventContestName: MSXAdjustCode().eventContest,
        eventLessonName: MSXAdjustCode().eventLesson,
        inmailMessageName: MSXAdjustCode().inmailMessage,
        contractName: MSXAdjustCode().contract,
        contractSubmissionName: MSXAdjustCode().contractSubmission,
      };
    } else {
      return {
        customerSupportName: MSXAdjustCodePackJuCoin().customerSupport,
        depositName: MSXAdjustCodePackJuCoin().deposit,
        initialDepositName: MSXAdjustCodePackJuCoin().initialDeposit,
        kycSubmissionName: MSXAdjustCodePackJuCoin().kycSubmission,
        loginFailureName: MSXAdjustCodePackJuCoin().loginFailure,
        loginSuccessName: MSXAdjustCodePackJuCoin().loginSuccess,
        registrationCompletedName: MSXAdjustCodePackJuCoin().registrationCompleted,
        registrationInitiatedName: MSXAdjustCodePackJuCoin().registrationInitiated,
        tradeName: MSXAdjustCodePackJuCoin().trade,
        withdrawalName: MSXAdjustCodePackJuCoin().withdrawal,
        accountVerificationInitiatedName:
            MSXAdjustCodePackJuCoin().accountVerificationInitiated,
        eventContestName: MSXAdjustCodePackJuCoin().eventContest,
        eventLessonName: MSXAdjustCodePackJuCoin().eventLesson,
        inmailMessageName: MSXAdjustCodePackJuCoin().inmailMessage,
        contractName: MSXAdjustCodePackJuCoin().contract,
        contractSubmissionName: MSXAdjustCodePackJuCoin().contractSubmission,
      };
    }
  }

  Map<String, String> setOldAdjustMap() {
    return {
      customerSupportName: MSXAdjustCode().customerSupport,
      depositName: MSXAdjustCode().deposit,
      initialDepositName: MSXAdjustCode().initialDeposit,
      kycSubmissionName: MSXAdjustCode().kycSubmission,
      loginFailureName: MSXAdjustCode().loginFailure,
      loginSuccessName: MSXAdjustCode().loginSuccess,
      registrationCompletedName: MSXAdjustCode().registrationCompleted,
      registrationInitiatedName: MSXAdjustCode().registrationInitiated,
      tradeName: MSXAdjustCode().trade,
      withdrawalName: MSXAdjustCode().withdrawal,
      accountVerificationInitiatedName:
          MSXAdjustCode().accountVerificationInitiated,
      eventContestName: MSXAdjustCode().eventContest,
      eventLessonName: MSXAdjustCode().eventLesson,
      inmailMessageName: MSXAdjustCode().inmailMessage,
      contractName: MSXAdjustCode().contract,
      contractSubmissionName: MSXAdjustCode().contractSubmission,
    };
  }
}

//会话回传给adjust成功回调
typedef void SessionSuccessCallback(AdjustSessionSuccess successData);

SessionSuccessCallback? sessionSuccessCallback;

//会话回传给adjust失败回调
typedef void SessionFailureCallback(AdjustSessionFailure failureData);

SessionFailureCallback? sessionFailureCallback;

//事件回传给adjust成功
typedef void EventSuccessCallback(AdjustEventSuccess successData);

EventSuccessCallback? eventSuccessCallback;

//事件回传给adjust 失败
typedef void EventFailureCallback(AdjustEventFailure failureData);

EventFailureCallback? eventFailureCallback;

class MSXAdjustManager {
  static bool _attRequestInProgress = false;
  MSXAdjustManager._internal();

  factory MSXAdjustManager() => _singleton;

  static final MSXAdjustManager _singleton = MSXAdjustManager._internal();

  String appToken = "";

  String jcAdjustToken = "";

  String juCoinAdjustToken = "";

  late AdjustConfig? adjustConfig;

  String _adid = "";
  String _idfa = "";
  String _idfv = "";
  String _amazonAdId = "";
  String _googleAdId = "";

  String _userId = '';
  String _uidPubKey = "";

  /// 用于排查线上问题，不影响埋点业务逻辑
  final String _adjustEventName = "adjustLogEvent";

  String getAdid() => _adid;

  void setAdid(String adid) {
    _adid = adid;
  }

  String getIdfa() => _idfa;

  void setIdfa(String idfa) {
    _idfa = idfa;
  }

  /// 在首页首帧后请求 ATT，避免应用启动页期间打断启动流程。
  Future<void> requestTrackingAuthorizationIfNeeded() async {
    if (!Platform.isIOS || _attRequestInProgress) return;

    _attRequestInProgress = true;
    try {
      final status = await Adjust.getAppTrackingAuthorizationStatus();
      if (status != 0) return;

      final authorizationStatus =
          await Adjust.requestAppTrackingAuthorization();
      if (authorizationStatus == 3) {
        setIdfa(await Adjust.getIdfa() ?? '');
      }
    } catch (e) {
      logger.e('ATT 授权请求失败：${e.runtimeType}');
    } finally {
      _attRequestInProgress = false;
    }
  }

  String getIdfv() => _idfv;

  void setIdfv(String idfv) {
    _idfv = idfv;
  }

  String getAmazonAdId() => _amazonAdId;

  void setAmazonAdId(String amazonAdId) {
    _amazonAdId = amazonAdId;
  }

  String getGoogleAdId() => _googleAdId;

  void setGoogleAdId(String googleAdId) {
    _googleAdId = googleAdId;
  }

  String getUidPubKey() => _uidPubKey;

  void setUidPubKey(String uidPubKey) {
    _uidPubKey = uidPubKey;
  }

  Map<String, String> _eventMap = {};

  get eventMap {
    return _eventMap;
  }

  void setAdjustMap(Map<String, String> map) {
    _eventMap = map;
  }

  Map<String, String> _oldEventMap = {};

  get oldEventMap {
    return _oldEventMap;
  }

  void setOldAdjustMap(Map<String, String> map) {
    _oldEventMap = map;
  }

  void init(AdjustEnvironment adJustEnvironment) async {
    appToken = jcAdjustToken;

    PackageInfo packageInfo = await PackageInfo.fromPlatform();

    if (packageInfo.packageName == MSXStringConstants.newPackagesName) {
      appToken = juCoinAdjustToken;
    }

    setAdjustMap(MSXAdjustName().setAdjustMap(appToken));
    setOldAdjustMap(MSXAdjustName().setOldAdjustMap());
    // XCMToast.success(appToken);



    adjustConfig = new AdjustConfig(appToken, adJustEnvironment);

    // iOS 使用 IDFA 能力；系统只会在用户允许 ATT 后提供 IDFA。
    adjustConfig?.logLevel =
        Platform.isIOS ? AdjustLogLevel.error : AdjustLogLevel.verbose;
    adjustConfig?.isCostDataInAttributionEnabled = !Platform.isIOS;
    if (Platform.isIOS) {
      adjustConfig?.isIdfaReadingEnabled = false;
      adjustConfig?.isAdServicesEnabled = false;
      adjustConfig?.isSkanAttributionEnabled = false;
      Adjust.trackThirdPartySharing(AdjustThirdPartySharing(false));
      Adjust.removeGlobalPartnerParameters();
    }
    adjustConfig?.attributionCallback =
        (AdjustAttribution attributionChangedData) {
    };
    if (adjustConfig != null) {
      Adjust.initSdk(adjustConfig!);
      try {
        await getAdjustRequiredId();
      } catch (e) {
        logger.e('初始化统计设备标识失败：${e.runtimeType}');
      }

      ///Adjust适配神策
      String distinctId = await SensorsAnalyticsFlutterPlugin.getDistinctId ?? '';
      Adjust.addGlobalCallbackParameter("sensors_distinct_id", distinctId);
      if (!Platform.isIOS) {
        Adjust.addGlobalPartnerParameter('sensors_distinct_id', distinctId);
      }
      String loginId = await SensorsAnalyticsFlutterPlugin.getLoginId() ?? '';
      Adjust.addGlobalCallbackParameter('sensors_is_login', loginId.isNotEmpty ? 'true' : 'false');
      if (!Platform.isIOS) {
        Adjust.addGlobalPartnerParameter('sensors_is_login', loginId.isNotEmpty ? 'true' : 'false');
      }
    }
  }

  //会话回传
  void setSessionCallbackEvent() {
    //成功
    adjustConfig?.sessionSuccessCallback =
        (AdjustSessionSuccess sessionSuccessData) {

      if (sessionSuccessData.message != null) {
      }
      if (sessionSuccessData.timestamp != null) {
      }
      if (sessionSuccessData.adid != null) {
      }
      if (sessionSuccessData.jsonResponse != null) {
      }
    };

    //失败
    adjustConfig?.sessionFailureCallback =
        (AdjustSessionFailure sessionFailureData) {

      if (sessionFailureData.message != null) {
      }
      if (sessionFailureData.timestamp != null) {
      }
      if (sessionFailureData.adid != null) {
      }
      if (sessionFailureData.willRetry != null) {
      }
      if (sessionFailureData.jsonResponse != null) {
      }
    };
  }

  //事件回传
  void setEventCallbackEvent() {
    adjustConfig?.eventSuccessCallback = (AdjustEventSuccess eventSuccessData) {

      if (eventSuccessData.eventToken != null) {
      }
      if (eventSuccessData.message != null) {
      }
      if (eventSuccessData.timestamp != null) {
      }
      if (eventSuccessData.adid != null) {
      }
      if (eventSuccessData.callbackId != null) {
      }
      if (eventSuccessData.jsonResponse != null) {
      }
    };

    adjustConfig?.eventFailureCallback = (AdjustEventFailure eventFailureData) {

      if (eventFailureData.eventToken != null) {
      }
      if (eventFailureData.message != null) {
      }
      if (eventFailureData.timestamp != null) {
      }
      if (eventFailureData.adid != null) {
      }
      if (eventFailureData.callbackId != null) {
      }
      if (eventFailureData.willRetry != null) {
      }
      if (eventFailureData.jsonResponse != null) {
      }
    };
  }

  Future<void> getAdjustRequiredId() async {
    //Adjust 设备 ID
    await Adjust.getAdid().then((adid) {
      setAdid(adid ?? '');
    });

    //供应商 ID (IDFV) 是 Apple 设备的独特标识
    if (Platform.isIOS) {
      await Adjust.getIdfv().then((idfv) {
        setIdfv(idfv ?? "");
      });
    }

    //Google Play 服务广告 ID (GPS ADID) 是安卓设备的独特标识符
    if (Platform.isAndroid) {
      await Adjust.getGoogleAdId().then((googleAdId) {
        setGoogleAdId(googleAdId ?? '');
      });
    }

    //Amazon 广告 ID (Amazon MSXAd ID) 是安卓设备的独特标识符
    if (Platform.isAndroid) {
      await Adjust.getAmazonAdId().then((amazonAdId) {
        setAmazonAdId(amazonAdId ?? "");
      });
    }

    //登录成功去给后端传adjust的adid参数
    if (MSXUserInfoManager().isLogin()) {
      MSXHomeRepository().setAdjustParams();
    }
  }

  //设置特殊事件
  void setAdjustEvent(String eventCode, MSXAdEventType eventType,
      {Map? map, String? eventKey}) async{
    try {
      String sendEventCode = eventCode;
      late AdjustEvent ae;
      if (appToken == juCoinAdjustToken) {
        bool found = false;
        for (var entry in oldEventMap.entries) {
          if (eventCode == entry.value) {
            sendEventCode = eventMap[entry.key];
            ae = new AdjustEvent(sendEventCode);
            found = true;
            break;
          }
        }
        if (!found) {
          ae = AdjustEvent(sendEventCode);
        }
      } else {
        ae = new AdjustEvent(sendEventCode);
      }

      MSXEventsTrackUtil.track(_adjustEventName, properties: {
        'desc' : '_userId 开始赋值',
        'hasCachedUser' : _userId.isNotEmpty,
        'hasUser' : MSXUserInfoManager().userId?.isNotEmpty == true,
        'eventCode' : eventCode,
      });
      /// 用户切换了需要重置 _uidPubKey
      if(_userId != MSXUserInfoManager().userId) {
        _userId = MSXUserInfoManager().userId ?? '';
        _uidPubKey = '';
      }
      if (_userId.isNotEmpty) {
        var urlEncodedText =  await getPubKeyToEncode(_userId);
        MSXEventsTrackUtil.track(_adjustEventName, properties: {
          'desc' : 'urlEncodedText 获取',
          'hasUser' : _userId.isNotEmpty,
          'encodedIdLength' : urlEncodedText?.length ?? 0,
          'eventCode' : eventCode,
        });
        if (urlEncodedText != null) {
          ae.addCallbackParameter('tmpId', urlEncodedText);
          MSXEventsTrackUtil.track(_adjustEventName, properties: {
            'desc' : 'tmpId 添加回调',
            'hasUser' : _userId.isNotEmpty,
            'encodedIdLength' : urlEncodedText.length,
            'eventCode' : eventCode,
          });
        }
      }

      if (eventType == MSXAdEventType.Revenue) {
        map?.forEach((key, value) {
          ae.setRevenue(key, value);
        });
      } else if (eventType == MSXAdEventType.DeduplicationId) {
      } else if (eventType == MSXAdEventType.CallbackId) {
      } else if (eventType == MSXAdEventType.CallbackParameter) {
      } else if (eventType == MSXAdEventType.PartnerParameter) {}
      Adjust.trackEvent(ae);
    } catch (e) {
      logger.e('发送统计事件失败：${e.runtimeType}');
    }
  }


  Future<String?> getPubKeyToEncode(String uid) async{
    MSXEventsTrackUtil.track(_adjustEventName, properties: {
      'desc' : 'getUidPubKey 获取',
      'hasUser' : uid.isNotEmpty,
      'hasPublicKey' : _uidPubKey.isNotEmpty,
    });
    if(getUidPubKey().isNotEmpty){
      try {
        return pubkeyToEncode(uid);
      } catch (e) {
        MSXEventsTrackUtil.track(_adjustEventName, properties: {
          'desc' : 'getUidPubKey 加解密失败',
          'hasUser' : uid.isNotEmpty,
          'errorType' : e.runtimeType.toString(),
        });
      }
    } else {
      try {
        var publicKey = await MSXSecurityCenterRepository().getUidPublicKey();
        MSXEventsTrackUtil.track(_adjustEventName, properties: {
          'desc' : 'getUidPubKey 接口获取成功',
          'hasUser' : uid.isNotEmpty,
          'hasPublicKey' : publicKey?.key?.isNotEmpty == true,
        });
        if(publicKey?.key?.isNotEmpty == true){
          setUidPubKey(publicKey?.key ?? '');
          return pubkeyToEncode(uid);
        }
      } catch (e) {
        MSXEventsTrackUtil.track(_adjustEventName, properties: {
          'desc' : 'getUidPubKey 接口获取失败',
          'hasUser' : uid.isNotEmpty,
          'errorType' : e.runtimeType.toString(),
        });
      }
    }

    return null;
  }

  Future<String?> pubkeyToEncode(String uid) async{
    final String newPwd = uid.rsaEncryptBy(getUidPubKey()) ?? uid.rsaEncryptBy('ras-err') ?? "";
    String urlEncodedText = Uri.encodeComponent(newPwd);
    return urlEncodedText;
  }

  //设置adjust 配置为全局的情况下配置的参数
  Map<String, String> adjustGlobalConfigParams(String? eventCode) {
    Map<String, String> params = {};
    if (eventCode != null) {
      eventMap.forEach((key, value) {
        if (eventCode == value) {
          params["event_name"] = key;
          params["event_token"] = value;
          return;
        }
      });
    }
    params["adid"] = _adid;
    return params;
  }
}
