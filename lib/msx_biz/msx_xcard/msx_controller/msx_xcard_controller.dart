import 'package:msx/msx_performance/msx_sentry_home_performance.dart';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_activation_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_auth_transactions_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_cashback_records_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_transaction_records_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';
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

  /// 当前激活卡片的 B2C 实名认证状态（none / reviewing / rejected / approved）与原因
  final RxString activeCardB2cStatus = ''.obs;
  final RxString activeCardB2cReason = ''.obs;

  /// 当前激活卡片的 V2 绑卡状态（1=成功, 2=处理中, 3=失败, 4=需换绑邮箱）与失败原因
  final RxnInt activeCardBindStatus = RxnInt(null);
  final RxString activeCardBindFailReason = ''.obs;
  Timer? _statusPollTimer;
  int _statusCheckVersion = 0;

  void setActiveCardIndex(int index) {
    if (activeCardIndex.value != index) {
      activeCardIndex.value = index;
      clearPrivacyInfo(); // hide CVV when swiping to another card
      // 切卡时先失效上一张卡的在途轮询并清空旧横幅状态，避免旧卡响应脏写新卡片或闪烁旧状态
      _stopStatusPolling();
      _clearActiveCardStatusState();
      unawaited(checkActiveCardBindAndB2cStatus());
    }
  }

  /// 绑卡或开卡实名流程变更后刷新首页卡列表并按需重置选中第一张卡（对齐 Web 返回 `/xcard` 重新拉取 `getCardListV2`）：
  /// - `backgroundOnly: true` 用于尚停留在子页面时的后台静默预刷新；
  /// - 前台返回首页时立即清理旧横幅状态与轮询定时器，确保重拉最新卡列表及 B2C/绑卡状态时不闪烁过期提示；
  /// - 若当前内存卡列表仍为空，则开启 `showLoading: true` 展示骨架屏，并在仍无卡时同步刷新激活引导页配置与实名状态。
  Future<void> refreshAfterBindOrOpenCard({
    bool resetToFirstCard = true,
    bool backgroundOnly = false,
  }) async {
    if (resetToFirstCard) {
      if (activeCardIndex.value != 0) {
        activeCardIndex.value = 0;
      }
      clearPrivacyInfo();
    }
    if (!backgroundOnly) {
      _stopStatusPolling();
      _clearActiveCardStatusState();
    }
    final showLoading = backgroundOnly ? false : cardList.isEmpty;
    await fetchCardList(showLoading: showLoading);
    if (!isClosed &&
        !backgroundOnly &&
        cardList.isEmpty &&
        Get.isRegistered<MSXXCardActivationController>()) {
      final activationCtrl = Get.find<MSXXCardActivationController>();
      unawaited(activationCtrl.fetchCardType());
      unawaited(activationCtrl.fetchIdentityAuthStatus());
    }
  }

  /// 通知已注册的常驻 `MSXXcardController` 同步最新绑卡/开卡卡列表
  static void notifyBindFlowUpdated({
    bool resetToFirstCard = true,
    bool backgroundOnly = false,
  }) {
    if (!Get.isRegistered<MSXXcardController>()) return;
    final controller = Get.find<MSXXcardController>();
    unawaited(
      controller.refreshAfterBindOrOpenCard(
        resetToFirstCard: resetToFirstCard,
        backgroundOnly: backgroundOnly,
      ),
    );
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
    _stopStatusPolling();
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
    _stopStatusPolling();
    clearPrivacyInfo();
    _deleteSubTabControllers();
    cardList.clear();
    hasLoadedCardList.value = false;
    activeCardIndex.value = 0;
    activeCardB2cStatus.value = '';
    activeCardB2cReason.value = '';
    activeCardBindStatus.value = null;
    activeCardBindFailReason.value = '';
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
    return await MSXSentryHomePerformance.observePageData(
        'xcard_list', () => _sentryFetchCardList(showLoading: showLoading),
        pages: {'/main/wallet'});
  }

  Future<void> _sentryFetchCardList({bool showLoading = true}) async {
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
        if (nextList.isNotEmpty) {
          unawaited(checkActiveCardBindAndB2cStatus());
        } else {
          _stopStatusPolling();
          _clearActiveCardStatusState();
        }
      } else {
        cardList.value = [];
        activeCardIndex.value = 0;
        hasLoadedCardList.value = true;
        cardListErrorStatus.value = null;
        _stopStatusPolling();
        _clearActiveCardStatusState();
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
      if (!isClosed && requestVersion == _fetchRequestVersion) {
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
        return MSXGlobalTransferStrings.tr(
          Get.context,
          'xcard_err_card_number_required',
        );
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
        return actionRes.errorMessage ??
            MSXGlobalTransferStrings.tr(
              Get.context,
              'xcard_err_verify_failed_retry',
            );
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
      return actionRes.errorMessage ??
          MSXGlobalTransferStrings.tr(
            Get.context,
            'xcard_err_verify_failed_retry',
          );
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

  /// 清空当前激活卡片的 B2C 实名与 V2 绑卡展示状态
  void _clearActiveCardStatusState() {
    activeCardB2cStatus.value = '';
    activeCardB2cReason.value = '';
    activeCardBindStatus.value = null;
    activeCardBindFailReason.value = '';
  }

  /// 停止当前激活卡片的 5 秒状态轮询定时器，并递增版本号使在途请求失效
  void _stopStatusPolling() {
    _statusCheckVersion++;
    _statusPollTimer?.cancel();
    _statusPollTimer = null;
  }

  /// 校验当前选中的激活卡片是否仍与发起状态查询时的卡片一致，防止切卡竞态脏写
  bool _matchesActiveCard({
    required String expectedCardNo,
    required dynamic expectedCardId,
  }) {
    if (cardList.isEmpty || activeCardIndex.value >= cardList.length) {
      return false;
    }
    final current = cardList[activeCardIndex.value];
    if (current is! Map) return false;
    final currentCardNo =
        (current['card_no'] ?? current['cardNo'] ?? '').toString().trim();
    final currentCardId = current['id'];
    return currentCardNo == expectedCardNo &&
        currentCardId?.toString() == expectedCardId?.toString();
  }

  static final RegExp _plainCardDigitsRegExp = RegExp(r'^\d{16}$');

  /// 只读查询 B2C 认证状态（严格对齐 Web `ShowCards.jsx`）：
  /// 1. `id` 与 `cardNumber` 互斥：有卡片 `id` 时仅传 `{'id': cardId}`，绝不同时附带卡列表中的脱敏掩码卡号（避免触发后端 `12215 卡类型异常`）；
  /// 2. 仅在无 `id` 且 `cardNumber` 为 16 位纯数字明文时回退传 `{'cardNumber': cleanCardNumber}`；
  /// 3. 记录脱敏异常类型并标记错误态，避免静默吞掉网络或鉴权异常。
  Future<_CardStatusQueryOutcome> _queryB2cAuthSafely({
    required String cardNumber,
    required dynamic cardId,
  }) async {
    final hasId = cardId != null && cardId.toString().trim().isNotEmpty;
    final cleanCardNumber = cardNumber.replaceAll(' ', '');
    final hasPlain16Digits = _plainCardDigitsRegExp.hasMatch(cleanCardNumber);
    if (!hasId && !hasPlain16Digits) {
      return const _CardStatusQueryOutcome.ok(null);
    }
    try {
      final payload = hasId
          ? <String, dynamic>{'id': cardId}
          : <String, dynamic>{'cardNumber': cleanCardNumber};
      final res = await _repository.xcardCardV2B2cAuth(payload);
      return _CardStatusQueryOutcome.ok(res);
    } catch (e) {
      debugPrint(
        '[MSXXcardController] queryB2cAuthStatus error: ${e.runtimeType}',
      );
      return const _CardStatusQueryOutcome.error();
    }
  }

  /// 只读查询卡片绑定进度：调用幂等查询封装 `queryCardV2BindStatus`（对应 Web `ShowCards.jsx`
  /// `requestBindStatus`，仅读取 `{ statusInformation, email }`，发起绑卡写操作走 `/v2/created`）
  Future<_CardStatusQueryOutcome> _queryBindStatusSafely({
    required String cardNo,
    required dynamic cardId,
  }) async {
    if (cardNo.isEmpty || cardNo.contains('*')) {
      return const _CardStatusQueryOutcome.ok(null);
    }
    try {
      final res = await _repository.queryCardV2BindStatus(
        cardNo: cardNo,
        id: cardId,
      );
      return _CardStatusQueryOutcome.ok(res);
    } catch (e) {
      debugPrint(
        '[MSXXcardController] queryBindStatus error: ${e.runtimeType}',
      );
      return const _CardStatusQueryOutcome.error();
    }
  }

  /// 单飞只读查询当前选中卡片的 `b2c-auth-status` 与幂等绑卡进度 `queryCardV2BindStatus`：
  /// 1. 通过 `_statusCheckVersion` 与当前卡片标识双重校验拦截切卡/登出后的过期在途响应；
  /// 2. 网络抖动报错时记录脱敏日志并保留上一次已知状态，不误关横幅与轮询；
  /// 3. 仅在当次查询完成后按需调度下一次单次 `Timer`，杜绝慢网下并发重叠轮询。
  Future<void> checkActiveCardBindAndB2cStatus({
    Duration pollInterval = const Duration(seconds: 5),
  }) async {
    return await MSXSentryHomePerformance.observePageData(
        'xcard_status',
        () =>
            _sentryCheckActiveCardBindAndB2cStatus(pollInterval: pollInterval),
        pages: {'/main/wallet'});
  }

  Future<void> _sentryCheckActiveCardBindAndB2cStatus({
    Duration pollInterval = const Duration(seconds: 5),
  }) async {
    if (isClosed ||
        cardList.isEmpty ||
        activeCardIndex.value >= cardList.length) {
      _stopStatusPolling();
      _clearActiveCardStatusState();
      return;
    }
    final activeCard = cardList[activeCardIndex.value];
    if (activeCard is! Map) {
      _stopStatusPolling();
      return;
    }

    _statusPollTimer?.cancel();
    _statusPollTimer = null;
    final int checkVersion = ++_statusCheckVersion;

    final cardNo = (activeCard['card_no'] ?? activeCard['cardNo'] ?? '')
        .toString()
        .trim();
    final cardNumber = (activeCard['cardNumber'] ??
            activeCard['card_number'] ??
            cardNo)
        .toString()
        .trim();
    final cardId = activeCard['id'];

    final results = await Future.wait<_CardStatusQueryOutcome>([
      _queryB2cAuthSafely(cardNumber: cardNumber, cardId: cardId),
      _queryBindStatusSafely(cardNo: cardNo, cardId: cardId),
    ]);

    if (isClosed ||
        checkVersion != _statusCheckVersion ||
        !_matchesActiveCard(
          expectedCardNo: cardNo,
          expectedCardId: cardId,
        )) {
      return;
    }

    final b2cOutcome = results[0];
    final bindOutcome = results[1];

    if (!b2cOutcome.hasError) {
      final b2cRes = b2cOutcome.data;
      if (b2cRes is Map) {
        activeCardB2cStatus.value =
            (b2cRes['status'] ?? '').toString().trim().toLowerCase();
        activeCardB2cReason.value = (b2cRes['reason'] ?? '').toString().trim();
      } else {
        activeCardB2cStatus.value = '';
        activeCardB2cReason.value = '';
      }
    }

    if (!bindOutcome.hasError) {
      final bindRes = bindOutcome.data;
      if (bindRes is Map) {
        final rawStatus = bindRes['statusInformation'] ??
            bindRes['status'] ??
            bindRes['bindStatus'];
        activeCardBindStatus.value = rawStatus is int
            ? rawStatus
            : int.tryParse(rawStatus?.toString() ?? '');
        activeCardBindFailReason.value =
            (bindRes['reason'] ?? bindRes['msg'] ?? '').toString().trim();
      } else {
        activeCardBindStatus.value = null;
        activeCardBindFailReason.value = '';
      }
    }

    final shouldPoll = activeCardB2cStatus.value == 'reviewing' ||
        activeCardBindStatus.value == 2;
    if (shouldPoll) {
      _statusPollTimer = Timer(pollInterval, () {
        if (!isClosed && checkVersion == _statusCheckVersion) {
          unawaited(
            checkActiveCardBindAndB2cStatus(pollInterval: pollInterval),
          );
        }
      });
    } else {
      _statusPollTimer?.cancel();
      _statusPollTimer = null;
    }
  }

  /// 调用 `POST /api/xcard/card/v2/change-email` 为当前处于状态 4 的卡片更换绑定邮箱
  Future<MSXXCardActionResult> changeBindEmail(String newEmail) async {
    if (cardList.isEmpty || activeCardIndex.value >= cardList.length) {
      return const MSXXCardActionResult.failure();
    }
    final activeCard = cardList[activeCardIndex.value];
    if (activeCard is! Map) {
      return const MSXXCardActionResult.failure();
    }
    final cardNo = (activeCard['card_no'] ?? activeCard['cardNo'] ?? '')
        .toString()
        .trim();
    final cardId = activeCard['id'];
    try {
      final res = await _repository.xcardCardV2ChangeEmail({
        'cardNo': cardNo,
        if (cardId != null) 'id': cardId,
        'newEmail': newEmail.trim(),
      });
      await checkActiveCardBindAndB2cStatus();
      return MSXXCardActionResult.success(data: res);
    } catch (e) {
      return MSXXCardRepository.mapActionException(e);
    }
  }
}

/// 单次只读卡片状态查询结果，区分“接口正常返回（含空数据）”与“请求异常”以保留已展示的轮询状态
class _CardStatusQueryOutcome {
  final bool hasError;
  final dynamic data;

  const _CardStatusQueryOutcome.ok(this.data) : hasError = false;

  const _CardStatusQueryOutcome.error()
      : hasError = true,
        data = null;
}
