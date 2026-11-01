import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';
import 'package:msx/msx_common/msx_context_extension.dart';

/// 充卡金额校验错误类型枚举（将业务状态与多语言文案解耦，避免 Controller 依赖 Get.context）
enum MSXXCardRechargeErrorType {
  belowMin,
  aboveMax,
  insufficientBalance,
}

/// XCard 充卡弹窗控制器
///
/// 负责拉取充卡账户余额与限额费率配置、实时校验充值金额（最小限额、最大限额、余额不足）、
/// 使用纯 Decimal 精确计算手续费/预计到账金额/费用合计，以及提交充卡请求（含 Google 2FA 验证码）。
class MSXXCardRechargeController extends GetxController {
  final MSXXCardRepository _repository;
  final String cardNo;
  final String? initialCardNumber;

  MSXXCardRepository get repository => _repository;

  var isLoading = false.obs;
  var isSubmitting = false.obs;
  var loadError = false.obs;
  var hasLoadedData = false.obs;
  var rechargeData = Rx<Map<String, dynamic>>({});

  var amount = ''.obs;
  var amountErrorType = Rx<MSXXCardRechargeErrorType?>(null);
  var amountError = Rx<String?>(null);
  var showGoTransfer = false.obs;
  var isAmountFocused = false.obs;

  /// 请求并发序号，防止慢请求返回覆盖最新的充卡配置与状态
  int _fetchSeq = 0;

  final TextEditingController textEditingController = TextEditingController();
  final FocusNode amountFocusNode = FocusNode();

  MSXXCardRechargeController({
    required this.cardNo,
    this.initialCardNumber,
    MSXXCardRepository? repository,
  }) : _repository = repository ?? MSXXCardRepository();

  /// 当前充卡配置数据是否已就绪且无加载错误
  bool get _isDataReady =>
      !isLoading.value &&
      !loadError.value &&
      (hasLoadedData.value || rechargeData.value.isNotEmpty);

  @override
  void onInit() {
    super.onInit();
    // 监听充值金额输入框焦点状态，用于切换设计稿 01/02/03/04/05 的边框与清除按钮样式
    amountFocusNode.addListener(_onFocusChange);
    fetchRechargeData();
  }

  void _onFocusChange() {
    isAmountFocused.value = amountFocusNode.hasFocus;
  }

  @override
  void onClose() {
    amountFocusNode.removeListener(_onFocusChange);
    amountFocusNode.dispose();
    textEditingController.dispose();
    super.onClose();
  }

  /// 拉取充卡配置与资金账户余额数据（含并发序号保护与失败重试状态标记）
  Future<void> fetchRechargeData() async {
    final seq = ++_fetchSeq;
    isLoading.value = true;
    loadError.value = false;
    try {
      if (cardNo.trim().isEmpty) {
        hasLoadedData.value = false;
        loadError.value = true;
        rechargeData.value = const <String, dynamic>{};
        return;
      }
      final res = await _repository.getRechargeData({'cardNo': cardNo});
      if (seq != _fetchSeq) return;

      if (res is Map) {
        if (res.containsKey('code') && res['code'] != 0 && res['code'] != '0') {
          hasLoadedData.value = false;
          loadError.value = true;
          rechargeData.value = const <String, dynamic>{};
          return;
        }
        final dataMap = res['data'] is Map
            ? Map<String, dynamic>.from(res['data'] as Map)
            : Map<String, dynamic>.from(res);
        if (dataMap.isEmpty) {
          hasLoadedData.value = false;
          loadError.value = true;
          rechargeData.value = const <String, dynamic>{};
          return;
        }
        rechargeData.value = dataMap;
        hasLoadedData.value = true;
        loadError.value = false;
        validateAmount();
      } else {
        hasLoadedData.value = false;
        loadError.value = true;
        rechargeData.value = const <String, dynamic>{};
      }
    } catch (e) {
      if (seq != _fetchSeq) return;
      debugPrint(
        '[MSXXCardRechargeController] getRechargeData error: ${e.runtimeType}',
      );
      hasLoadedData.value = false;
      loadError.value = true;
      rechargeData.value = const <String, dynamic>{};
    } finally {
      if (seq == _fetchSeq) {
        isLoading.value = false;
      }
    }
  }

  /// 更新充值金额输入并实时校验（最多保留两位小数）
  void setAmount(String val, [BuildContext? context]) {
    if (val.isEmpty || RegExp(r'^\d*\.?\d{0,2}$').hasMatch(val)) {
      amount.value = val;
    } else {
      // 回退非法字符输入，保持输入框与状态一致
      textEditingController.value = TextEditingValue(
        text: amount.value,
        selection: TextSelection.collapsed(offset: amount.value.length),
      );
    }
    validateAmount(context);
  }

  /// 清空充值金额输入并重置校验错误状态
  void clearAmount([BuildContext? context]) {
    amount.value = '';
    textEditingController.clear();
    validateAmount(context);
  }

  /// 校验充值金额：覆盖最小充值金额、最大限额（maxAmt > 0 时）及资金账户可用余额，与 canConfirm 保持严格一致
  void validateAmount([BuildContext? context]) {
    final val = amount.value.trim();
    if (val.isEmpty || !_isDataReady) {
      amountErrorType.value = null;
      amountError.value = null;
      showGoTransfer.value = false;
      return;
    }

    final currentAmount = Decimal.tryParse(val) ?? Decimal.zero;
    final minAmt =
        Decimal.tryParse(rechargeData.value['minAmt']?.toString() ?? '0') ??
            Decimal.zero;
    final maxAmt =
        Decimal.tryParse(rechargeData.value['maxAmt']?.toString() ?? '0') ??
            Decimal.zero;
    final xcardBal =
        Decimal.tryParse(rechargeData.value['xcardBal']?.toString() ?? '0') ??
            Decimal.zero;

    if (currentAmount <= Decimal.zero || currentAmount < minAmt) {
      amountErrorType.value = MSXXCardRechargeErrorType.belowMin;
      showGoTransfer.value = false;
      amountError.value = resolveAmountErrorText(context);
    } else if (maxAmt > Decimal.zero && currentAmount > maxAmt) {
      amountErrorType.value = MSXXCardRechargeErrorType.aboveMax;
      showGoTransfer.value = false;
      amountError.value = resolveAmountErrorText(context);
    } else if (currentAmount > xcardBal) {
      amountErrorType.value = MSXXCardRechargeErrorType.insufficientBalance;
      showGoTransfer.value = true;
      amountError.value = resolveAmountErrorText(context);
    } else {
      amountErrorType.value = null;
      amountError.value = null;
      showGoTransfer.value = false;
    }
  }

  /// 根据当前错误类型与上下文解析多语言提示文案（使用独立参数模板，不依赖字符串替换 hack）
  String? resolveAmountErrorText([BuildContext? context]) {
    final type = amountErrorType.value;
    if (type == null) return amountError.value;

    switch (type) {
      case MSXXCardRechargeErrorType.belowMin:
        final minAmt =
            Decimal.tryParse(rechargeData.value['minAmt']?.toString() ?? '0') ??
                Decimal.zero;
        return MSXGlobalTransferStrings.tr(
          context,
          'xcard_recharge_min_amount_usdt',
        ).replaceFirst('{amount}', formatCleanDecimal(minAmt));
      case MSXXCardRechargeErrorType.aboveMax:
        final maxAmt =
            Decimal.tryParse(rechargeData.value['maxAmt']?.toString() ?? '0') ??
                Decimal.zero;
        return MSXGlobalTransferStrings.tr(
          context,
          'xcard_recharge_max_amount_usdt',
        ).replaceFirst('{amount}', formatCleanDecimal(maxAmt));
      case MSXXCardRechargeErrorType.insufficientBalance:
        if (context != null) {
          return context.l10n().stonks_xcard_balance_not_enough;
        }
        return MSXGlobalTransferStrings.tr(
          null,
          'insufficient_xcard_balance',
        );
    }
  }

  /// 点击“全部”按钮：使用纯 Decimal 填入可用最大充值金额（向下截断至 2 位小数，消除浮点误差）
  void handleUseAll([BuildContext? context]) {
    if (!_isDataReady) return;
    final maxAmtStr = rechargeData.value['maxAmt']?.toString() ?? '0';
    final xcardBalStr = rechargeData.value['xcardBal']?.toString() ?? '0';

    final maxAmt =
        floorTo2Decimals(Decimal.tryParse(maxAmtStr) ?? Decimal.zero);
    final roundedBalDec =
        floorTo2Decimals(Decimal.tryParse(xcardBalStr) ?? Decimal.zero);

    final Decimal useAmount = (maxAmt == Decimal.zero || maxAmt > roundedBalDec)
        ? roundedBalDec
        : maxAmt;

    if (useAmount > Decimal.zero) {
      final formatted = formatCleanDecimal(useAmount);
      amount.value = formatted;
      textEditingController.value = TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
      validateAmount(context);
    }
  }

  /// 当前输入的充值金额数值
  Decimal get chargeAmount =>
      Decimal.tryParse(
          amount.value.trim().isEmpty ? '0' : amount.value.trim()) ??
      Decimal.zero;

  /// 手续费 = 充值金额 * 费率 + 固定手续费（纯 Decimal 向下截断保留两位小数）
  Decimal get fee {
    final feeRate =
        Decimal.tryParse(rechargeData.value['feeRate']?.toString() ?? '0') ??
            Decimal.zero;
    final fixedFee =
        Decimal.tryParse(rechargeData.value['fixedFee']?.toString() ?? '0') ??
            Decimal.zero;

    final calcFee = (chargeAmount * feeRate) + fixedFee;
    return floorTo2Decimals(calcFee);
  }

  /// 预计到账金额（严格对齐 Web `ChargingCard.jsx` 预览规则）：
  /// 当输入金额低于 `minAmt * (1 + feeRate)` 阈值时，处于未达起充门槛的输入预览态，不提前扣出负向或不足门槛的手续费，直接展示输入金额；
  /// 当输入金额达到或超过该阈值时，预计到账 = `floor2(chargeAmount - fee)`（下限保护不小于 0）。
  Decimal get expectedAmountReceived {
    final minAmt =
        Decimal.tryParse(rechargeData.value['minAmt']?.toString() ?? '0') ??
            Decimal.zero;
    final feeRate =
        Decimal.tryParse(rechargeData.value['feeRate']?.toString() ?? '0') ??
            Decimal.zero;

    final threshold = minAmt * (Decimal.one + feeRate);

    if (chargeAmount < threshold) {
      return floorTo2Decimals(chargeAmount);
    }
    final netArrival = chargeAmount - fee;
    if (netArrival <= Decimal.zero) return Decimal.zero;
    return floorTo2Decimals(netArrival);
  }

  /// 费用合计 = 充值金额 + 手续费（纯 Decimal 向下截断保留两位小数）
  Decimal get totalCost => floorTo2Decimals(chargeAmount + fee);

  /// 格式化资金账户余额展示（纯 Decimal 向下截断至最多 2 位小数，去除末尾多余 0）
  String get formattedBalance {
    final raw = rechargeData.value['xcardBal'];
    if (raw == null || raw.toString().trim().isEmpty) return '0';
    final dec = Decimal.tryParse(raw.toString().trim());
    if (dec == null) return '0';
    return formatCleanDecimal(floorTo2Decimals(dec));
  }

  /// 格式化费率百分比展示（如 0 -> "0"，0.015 -> "1.5"）
  String get formattedFeeRatePercent {
    final feeRate =
        Decimal.tryParse(rechargeData.value['feeRate']?.toString() ?? '0') ??
            Decimal.zero;
    final pct = feeRate * Decimal.fromInt(100);
    return formatCleanDecimal(pct);
  }

  /// 所属卡号原始字符串（优先取接口返回 cardNumber，其次取外部传入 initialCardNumber 或 cardNo）
  String get displayRawCardNumber {
    final fromApi = rechargeData.value['cardNumber']?.toString().trim() ?? '';
    if (fromApi.isNotEmpty && fromApi != '0') return fromApi;
    final fromInit = initialCardNumber?.trim() ?? '';
    if (fromInit.isNotEmpty) return fromInit;
    return cardNo;
  }

  /// 是否满足充卡提交条件（配置未就绪或加载失败时严格禁止提交）
  bool get canConfirm {
    if (!_isDataReady) return false;
    final maxAmt =
        Decimal.tryParse(rechargeData.value['maxAmt']?.toString() ?? '0') ??
            Decimal.zero;
    final minAmt =
        Decimal.tryParse(rechargeData.value['minAmt']?.toString() ?? '0') ??
            Decimal.zero;
    final xcardBal =
        Decimal.tryParse(rechargeData.value['xcardBal']?.toString() ?? '0') ??
            Decimal.zero;

    return chargeAmount >= minAmt &&
        (maxAmt == Decimal.zero || chargeAmount <= maxAmt) &&
        chargeAmount > Decimal.zero &&
        chargeAmount <= xcardBal;
  }

  /// 提交充卡请求并返回强类型结果（对齐 Web POST /api/xcard/recharge/submit）
  Future<MSXXCardActionResult> submitRechargeAction(String? twoFACode) {
    return _repository.submitRechargeOrder(
      cardNo: cardNo,
      amt: formatCleanDecimal(chargeAmount),
      twoFACode: twoFACode,
    );
  }

  /// 提交充卡原始请求（保留供旧调用兼容）
  Future<dynamic> submitRecharge(String? twoFACode) async {
    return _repository.rechargeUserSubmit({
      'cardNo': cardNo,
      'amt': formatCleanDecimal(chargeAmount),
      if (twoFACode != null && twoFACode.isNotEmpty) 'twoFACode': twoFACode,
    });
  }

  /// 使用纯 Decimal 将数值向下截断保留最多 2 位小数，禁止经由 double 产生二进制浮点精度损失（如 0.29 * 100 = 28.999999999999996）
  static Decimal floorTo2Decimals(Decimal value) {
    final hundred = Decimal.fromInt(100);
    final scaledFloored = (value * hundred).floor();
    return (scaledFloored / hundred).toDecimal();
  }

  /// 将 Decimal 转换为不带尾部多余 .00 的紧凑字符串（如 10.00 -> 10, 6675.64 -> 6675.64）
  static String formatCleanDecimal(Decimal val) {
    final str = val.toString();
    if (!str.contains('.')) return str;
    return str.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
  }
}
