import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';

class MSXXcardController extends GetxController {
  final MSXXCardRepository _repository;
  final bool Function()? _isLoggedIn;
  StreamSubscription<MSXUserLoginStatusEvent>? _loginStatusSubscription;
  int _fetchRequestVersion = 0;

  MSXXCardRepository get repository => _repository;

  MSXXcardController({
    MSXXCardRepository? repository,
    bool Function()? isLoggedIn,
  })  : _repository = repository ?? MSXXCardRepository(),
        _isLoggedIn = isLoggedIn;

  // State: loading, error, cards
  var isCardListLoading = true.obs;
  var cardListErrorStatus = Rx<String?>(null);
  var cardList = RxList<dynamic>([]);

  // Redux: selectedBin
  var selectedBin = Rx<dynamic>(null);

  // Redux: currentTransferInfo
  var currentTransferInfo = Rx<Map<String, dynamic>>({
    'sendNumber': '',
    'receiveNumber': '',
    'step': null,
    'payerId': null,
    'receiverId': null,
  });

  // Redux: selectedTokenInfo
  var selectedTokenInfo = Rx<dynamic>(null);

  // Redux: globalTransferOrderNo
  var globalTransferOrderNo = Rx<dynamic>(null);

  // Redux: complianceInfo
  var complianceInfo = Rx<dynamic>(null);

  // Redux: assetStatementKey
  var assetStatementKey = '1'.obs;

  // Redux: tradingRecordKey
  var tradingRecordKey = '1'.obs;

  // Redux: appVersion
  var appVersion = ''.obs;

  // Redux: appPlatform
  var appPlatform = ''.obs;

  // Redux: appSystemVersion
  var appSystemVersion = ''.obs;

  var activeCardIndex = 0.obs;

  void setActiveCardIndex(int index) {
    if (activeCardIndex.value != index) {
      activeCardIndex.value = index;
      clearPrivacyInfo(); // hide CVV when swiping to another card
    }
  }

  @override
  void onInit() {
    super.onInit();
    // 监听全局登录态变更：退出登录时立即清空卡片与隐私数据，重新登录时刷新当前用户卡列表
    _loginStatusSubscription =
        eventBus.on<MSXUserLoginStatusEvent>().listen(_handleLoginStatusChanged);
    fetchCardList();
  }

  @override
  void onClose() {
    _loginStatusSubscription?.cancel();
    _loginStatusSubscription = null;
    super.onClose();
  }

  /// 响应登录与退出登录事件，隔离不同账号的卡片缓存与 CVV 隐私状态
  void _handleLoginStatusChanged(MSXUserLoginStatusEvent event) {
    resetUserState();
    if (event.isLogin) {
      fetchCardList(showLoading: true);
    }
  }

  /// 清空用户私有卡片缓存、隐私信息与请求序列号，使在途旧请求结果自动失效
  void resetUserState() {
    _fetchRequestVersion++;
    cardList.clear();
    activeCardIndex.value = 0;
    cardPrivacyInfo.value = null;
    cardListErrorStatus.value = null;
    isCardListLoading.value = false;
    selectedBin.value = null;
    selectedTokenInfo.value = null;
    globalTransferOrderNo.value = null;
    complianceInfo.value = null;
    currentTransferInfo.value = {
      'sendNumber': '',
      'receiveNumber': '',
      'step': null,
      'payerId': null,
      'receiverId': null,
    };
  }

  /// 拉取用户卡列表：未登录时不请求私有接口，并发或登出期间通过版本号拦截过期响应
  Future<void> fetchCardList({bool showLoading = true}) async {
    final loginChecker = _isLoggedIn;
    if (loginChecker != null && !loginChecker()) {
      resetUserState();
      return;
    }

    final int requestVersion = ++_fetchRequestVersion;
    if (showLoading) {
      isCardListLoading.value = true;
      cardListErrorStatus.value = null;
    }

    try {
      final res = await _repository.getCardListV2({
        'pageIndex': 1,
        'pageSize': 100,
      });

      if (isClosed || requestVersion != _fetchRequestVersion) {
        return;
      }

      // MSXHttpRequest.post already unwraps the response and throws an error if code != 0.
      // Therefore, if we reach here, the request was successful. res is the data object.
      if (res != null) {
        final nextList = (res['list'] as List<dynamic>?) ?? <dynamic>[];
        cardList.value = nextList;
        if (nextList.isEmpty || activeCardIndex.value >= nextList.length) {
          activeCardIndex.value = 0;
        }
        cardListErrorStatus.value = null;
      } else {
        cardList.value = [];
        activeCardIndex.value = 0;
        cardListErrorStatus.value = null;
      }
    } catch (e) {
      if (isClosed || requestVersion != _fetchRequestVersion) {
        return;
      }
      debugPrint(
        '[MSXXcardController] fetchCardList error: ${e.runtimeType}',
      );
      cardListErrorStatus.value = 'timeout_or_error';
    } finally {
      if (!isClosed &&
          requestVersion == _fetchRequestVersion &&
          showLoading) {
        isCardListLoading.value = false;
      }
    }
  }

  void setSelectedBin(dynamic bin) {
    selectedBin.value = bin;
  }

  void setCurrentTransferInfo(Map<String, dynamic> info) {
    currentTransferInfo.value = info;
  }

  void setSelectedTokenInfo(dynamic tokenInfo) {
    selectedTokenInfo.value = tokenInfo;
  }

  void setGlobalTransferOrderNo(dynamic orderNo) {
    globalTransferOrderNo.value = orderNo;
  }

  void setComplianceInfo(dynamic info) {
    complianceInfo.value = info;
  }

  void setAssetStatementKey(String key) {
    assetStatementKey.value = key;
  }

  void setTradingRecordKey(String key) {
    tradingRecordKey.value = key;
  }

  void setAppVersion(String version) {
    appVersion.value = version;
  }

  void setAppPlatform(String platform) {
    appPlatform.value = platform;
  }

  void setAppSystemVersion(String version) {
    appSystemVersion.value = version;
  }

  // --- Privacy Info (CVV/EXP) ---
  var cardPrivacyInfo = Rx<Map<String, dynamic>?>(null);

  Future<String?> verifyCardPrivacy({
    required String cardNo,
    String? cardNumber,
    required String twoFACode,
  }) async {
    try {
      if ((cardNumber == null || cardNumber.isEmpty) && cardNo.isEmpty) {
        return 'Card number is required';
      }

      final res = await _repository.xcardCardPrivacy({
        'cardNo': cardNo,
        'cardNumber': cardNumber,
        'twoFACode': twoFACode,
      });

      // res contains the privacy data (cvv, expireDate, etc.)
      if (res != null) {
        cardPrivacyInfo.value =
            res is Map ? Map<String, dynamic>.from(res) : null;
      }
      return null; // success
    } catch (e) {
      debugPrint('verifyCardPrivacy error: $e');
      if (e is Map && e['msg'] != null) {
        return e['msg'].toString();
      }
      return e.toString();
    }
  }

  void togglePrivacyInfo() {
    if (cardPrivacyInfo.value != null) {
      cardPrivacyInfo.value = null; // hide
    }
  }

  void clearPrivacyInfo() {
    cardPrivacyInfo.value = null;
  }
}
