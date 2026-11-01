import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_auth_transactions_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_cashback_records_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_transaction_records_controller.dart';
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

  /// 当前登录会话是否已完成过首轮卡列表成功加载（用于区分“尚未加载”与“已加载但无卡”，避免切回 Tab 重复闪骨架屏）
  var hasLoadedCardList = false.obs;

  /// 判断刷新时是否需要展示全屏骨架屏：仅首轮未完成加载且无缓存卡片、或上次加载处于错误态时展示
  bool get shouldShowLoadingSkeleton =>
      (!hasLoadedCardList.value && cardList.isEmpty) ||
      cardListErrorStatus.value != null;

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
    _loginStatusSubscription = eventBus
        .on<MSXUserLoginStatusEvent>()
        .listen(_handleLoginStatusChanged);
    fetchCardList();
  }

  @override
  void onClose() {
    _loginStatusSubscription?.cancel();
    _loginStatusSubscription = null;
    _deleteSubTabControllers();
    super.onClose();
  }

  /// 响应登录与退出登录事件，隔离不同账号的卡片缓存与 CVV 隐私状态
  void _handleLoginStatusChanged(MSXUserLoginStatusEvent event) {
    resetUserState();
    if (event.isLogin) {
      fetchCardList(showLoading: true);
    }
  }

  /// 清理当前卡列表关联的授权交易、交易记录与返现子控制器，防止登出或销毁后残留旧账号分页缓存
  void _deleteSubTabControllers() {
    for (final item in cardList) {
      if (item is Map) {
        final cardNo = (item['card_no'] ?? item['cardNo'])?.toString();
        if (cardNo != null && cardNo.isNotEmpty) {
          if (Get.isRegistered<MSXXCardAuthTransactionsController>(
            tag: cardNo,
          )) {
            Get.delete<MSXXCardAuthTransactionsController>(tag: cardNo);
          }
          if (Get.isRegistered<MSXXCardTransactionRecordsController>(
            tag: cardNo,
          )) {
            Get.delete<MSXXCardTransactionRecordsController>(tag: cardNo);
          }
          if (Get.isRegistered<MSXXCardCashbackRecordsController>(
            tag: cardNo,
          )) {
            Get.delete<MSXXCardCashbackRecordsController>(tag: cardNo);
          }
        }
      }
    }
  }

  /// 清空用户私有卡片缓存、隐私信息与请求序列号，使在途旧请求结果自动失效
  void resetUserState() {
    _fetchRequestVersion++;
    clearPrivacyInfo();
    _deleteSubTabControllers();
    cardList.clear();
    hasLoadedCardList.value = false;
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
        hasLoadedCardList.value = true;
        cardListErrorStatus.value = null;
      } else {
        cardList.value = [];
        activeCardIndex.value = 0;
        hasLoadedCardList.value = true;
        cardListErrorStatus.value = null;
      }
    } catch (e) {
      if (isClosed || requestVersion != _fetchRequestVersion) {
        return;
      }
      debugPrint(
        '[MSXXcardController] fetchCardList error: ${e.runtimeType}',
      );
      // 后台静默刷新（!showLoading）且已完成过首轮加载时保留现有卡片或申卡页面，避免网络抖动清空已渲染视图
      if (showLoading || (!hasLoadedCardList.value && cardList.isEmpty)) {
        cardListErrorStatus.value = 'timeout_or_error';
      }
    } finally {
      if (!isClosed && requestVersion == _fetchRequestVersion && showLoading) {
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

      // 若响应显式包含非成功业务状态码，提取业务错误文案并阻断敏感信息写入
      if (res is Map &&
          res.containsKey('code') &&
          res['code'] != 0 &&
          res['code'] != '0' &&
          res['code'] != 200 &&
          res['code'] != '200') {
        final actionRes = MSXXCardRepository.parseActionResponse(res);
        return actionRes.errorMessage ?? 'Verification failed, please try again';
      }

      // res contains the privacy data (cvv, expireDate, etc.)
      if (res != null) {
        final payload = (res is Map &&
                res['data'] is Map &&
                (res.containsKey('code') || res.containsKey('msg')))
            ? res['data'] as Map
            : (res is Map ? res : null);
        cardPrivacyInfo.value =
            payload != null ? Map<String, dynamic>.from(payload) : null;
      }
      return null; // success
    } catch (e) {
      final actionRes = MSXXCardRepository.mapActionException(
        e,
        operation: 'verifyCardPrivacy',
      );
      return actionRes.errorMessage ?? 'Verification failed, please try again';
    }
  }

  void togglePrivacyInfo() {
    if (cardPrivacyInfo.value != null) {
      cardPrivacyInfo.value = null; // hide
    }
  }

  void clearPrivacyInfo() {
    cardPrivacyInfo.value = null;
    // 同步隐藏当前卡列表关联的交易记录持卡人明文状态，防止切卡或切离底部 Tab 后隐私残留
    for (final item in cardList) {
      if (item is Map) {
        final cardNo = (item['card_no'] ?? item['cardNo'])?.toString();
        if (cardNo != null &&
            cardNo.isNotEmpty &&
            Get.isRegistered<MSXXCardTransactionRecordsController>(
              tag: cardNo,
            )) {
          Get.find<MSXXCardTransactionRecordsController>(tag: cardNo)
              .holderVisible
              .value = false;
        }
      }
    }
  }
}
