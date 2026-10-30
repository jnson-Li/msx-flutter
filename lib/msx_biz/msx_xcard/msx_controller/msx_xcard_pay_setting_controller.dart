import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_recharge_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';

/// 6 位卡片 PIN 码规则校验错误枚举（无 UI 上下文依赖，支持纯逻辑单测）
enum MSXXCardPinValidationError {
  invalidLength,
  consecutiveRepeat,
  sequential,
  repeatedSegment,
}

/// 卡片免密支付额度配置强类型模型
///
/// 统一兼容后端 `POST /api/xcard/card/no-pin-limit-info` 的历史拼写差异：
/// Web 端 `PaySetting.jsx` 实际读取 `noPinPaymentAmounCurrent`（缺少字母 t），
/// 而 `PaySettingModel.jsx` 读取 `noPinPaymentAmountMin` / `noPinPaymentAmountMax`。
/// 此模型同时兼容两种拼写，并在关键字段全部缺失或上下限反转时返回 `null` 触发错误态。
class MSXXCardNoPinLimitInfo {
  final Decimal currentAmount;
  final Decimal minAmount;
  final Decimal maxAmount;

  const MSXXCardNoPinLimitInfo({
    required this.currentAmount,
    required this.minAmount,
    required this.maxAmount,
  });

  static MSXXCardNoPinLimitInfo? tryParse(dynamic raw) {
    if (raw is! Map) return null;
    if (raw.containsKey('code') && raw['code'] != 0 && raw['code'] != '0') {
      return null;
    }

    final Map<dynamic, dynamic> data =
        raw['data'] is Map ? raw['data'] as Map : raw;
    if (data.isEmpty) return null;

    final rawCurrent =
        data['noPinPaymentAmountCurrent'] ?? data['noPinPaymentAmounCurrent'];
    final rawMin =
        data['noPinPaymentAmountMin'] ?? data['noPinPaymentAmounMin'];
    final rawMax =
        data['noPinPaymentAmountMax'] ?? data['noPinPaymentAmounMax'];

    final parsedCurrent = _tryParseDecimal(rawCurrent);
    final parsedMin = _tryParseDecimal(rawMin);
    final parsedMax = _tryParseDecimal(rawMax);

    if (parsedCurrent == null && parsedMin == null && parsedMax == null) {
      return null;
    }

    final minVal = parsedMin ?? Decimal.zero;
    final maxVal = parsedMax ?? Decimal.fromInt(2000);
    if (minVal > maxVal) return null;

    return MSXXCardNoPinLimitInfo(
      currentAmount: parsedCurrent ?? minVal,
      minAmount: minVal,
      maxAmount: maxVal,
    );
  }

  static Decimal? _tryParseDecimal(dynamic value) {
    if (value == null) return null;
    final trimmed = value.toString().trim();
    if (trimmed.isEmpty) return null;
    return Decimal.tryParse(trimmed);
  }
}

/// XCard 支付设置页面与弹窗控制器
///
/// 对齐 Web 端 `PaySetting.jsx` 与 `PaySettingModel.jsx`，负责：
/// 1. 查询当前卡片的免密支付额度信息（`getNoPinLimitInfo`）并维护加载失败重试状态
/// 2. 提供无上下文依赖的纯函数校验（PIN 码复杂度 `validatePinRule`、免密额度范围 `isLimitAmountValid`）
/// 3. 发送邮箱验证码（`changeCardPinOTP`）、修改卡片 PIN 码（`changeCardPin`）与设置免密额度（`setNoPinLimit`）
class MSXXCardPaySettingController extends GetxController {
  MSXXCardPaySettingController({
    required this.cardNo,
    MSXXCardRepository? repository,
  }) : _repository = repository ?? MSXXCardRepository();

  final String cardNo;
  final MSXXCardRepository _repository;

  final RxBool isLoading = false.obs;
  final RxBool loadError = false.obs;
  final RxBool hasLoadedLimit = false.obs;
  final RxMap<String, dynamic> limitInfo = <String, dynamic>{}.obs;
  final RxString currentLimitValue = '0'.obs;

  /// 请求并发序号，防止慢响应覆盖最新限额结果
  int _fetchSeq = 0;

  @override
  void onInit() {
    super.onInit();
    fetchNoPinLimitInfo();
  }

  /// 查询当前卡片的免密支付额度与限额范围，失败或响应异常时标记 loadError 供页面展示重试
  Future<void> fetchNoPinLimitInfo({String? fallbackCurrentAmount}) async {
    final seq = ++_fetchSeq;
    if (cardNo.trim().isEmpty) {
      loadError.value = true;
      hasLoadedLimit.value = false;
      return;
    }

    isLoading.value = true;
    if (fallbackCurrentAmount == null) {
      loadError.value = false;
    }
    try {
      final res =
          await _repository.getNoPinLimitInfo({'cardNo': cardNo.trim()});
      if (seq != _fetchSeq) return;

      final parsed = MSXXCardNoPinLimitInfo.tryParse(res);
      if (parsed != null) {
        final rawMap = res is Map && res['data'] is Map
            ? Map<String, dynamic>.from(res['data'] as Map)
            : (res is Map
                ? Map<String, dynamic>.from(res)
                : <String, dynamic>{});
        limitInfo.assignAll(rawMap);
        currentLimitValue.value =
            MSXXCardRechargeController.formatCleanDecimal(parsed.currentAmount);
        hasLoadedLimit.value = true;
        loadError.value = false;
      } else if (fallbackCurrentAmount == null) {
        hasLoadedLimit.value = false;
        loadError.value = true;
      }
    } catch (e) {
      if (seq != _fetchSeq) return;
      debugPrint(
        '[MSXXCardPaySettingController] fetchNoPinLimitInfo error: ${e.runtimeType}',
      );
      if (fallbackCurrentAmount == null) {
        hasLoadedLimit.value = false;
        loadError.value = true;
      }
    } finally {
      if (seq == _fetchSeq) {
        isLoading.value = false;
      }
    }
  }

  /// 获取免密支付额度最小值（纯 Decimal，兼容两种字段拼写）
  Decimal get minLimitDecimal {
    final val =
        limitInfo['noPinPaymentAmountMin'] ?? limitInfo['noPinPaymentAmounMin'];
    return Decimal.tryParse(val?.toString().trim() ?? '') ?? Decimal.zero;
  }

  /// 获取免密支付额度最大值（纯 Decimal，兼容两种字段拼写）
  Decimal get maxLimitDecimal {
    final val =
        limitInfo['noPinPaymentAmountMax'] ?? limitInfo['noPinPaymentAmounMax'];
    return Decimal.tryParse(val?.toString().trim() ?? '') ??
        Decimal.fromInt(2000);
  }

  /// 紧凑格式化的最小/最大限额展示文本
  String get formattedMinLimit =>
      MSXXCardRechargeController.formatCleanDecimal(minLimitDecimal);

  String get formattedMaxLimit =>
      MSXXCardRechargeController.formatCleanDecimal(maxLimitDecimal);

  /// 兼容旧数值读取属性
  num get minLimit => num.tryParse(formattedMinLimit) ?? 0;

  num get maxLimit => num.tryParse(formattedMaxLimit) ?? 2000;

  /// 纯函数校验 6 位数字 PIN 码格式与复杂度（禁止非 6 位数字、全相同、顺序递增递减、AABBCC 重复片段）
  static MSXXCardPinValidationError? validatePinRule(String pin) {
    if (!RegExp(r'^\d{6}$').hasMatch(pin)) {
      return MSXXCardPinValidationError.invalidLength;
    }
    if (RegExp(r'^(\d)\1{5}$').hasMatch(pin)) {
      return MSXXCardPinValidationError.consecutiveRepeat;
    }
    if ('0123456789'.contains(pin) || '9876543210'.contains(pin)) {
      return MSXXCardPinValidationError.sequential;
    }
    if (RegExp(r'^(\d)\1(\d)\2(\d)\3$').hasMatch(pin)) {
      return MSXXCardPinValidationError.repeatedSegment;
    }
    return null;
  }

  /// 将 PIN 码规则错误映射为当前语言提示文案
  String? validatePinText(BuildContext context, String pin) {
    final err = validatePinRule(pin);
    if (err == null) return null;
    switch (err) {
      case MSXXCardPinValidationError.invalidLength:
        return context.l10n().xcard_pin_error_length;
      case MSXXCardPinValidationError.consecutiveRepeat:
        return context.l10n().xcard_pin_error_consecutive_repeat;
      case MSXXCardPinValidationError.sequential:
        return context.l10n().xcard_pin_error_sequential;
      case MSXXCardPinValidationError.repeatedSegment:
        return context.l10n().xcard_pin_error_repeated_segment;
    }
  }

  /// 纯函数校验输入的免密支付额度是否在有效配置区间内（加载失败或未就绪时拒绝通过）
  bool isLimitAmountValid(String rawAmount) {
    if (loadError.value || (!hasLoadedLimit.value && limitInfo.isEmpty)) {
      return false;
    }
    final trimmed = rawAmount.trim();
    if (trimmed.isEmpty) return false;
    final parsed = Decimal.tryParse(trimmed);
    if (parsed == null) return false;
    return parsed >= minLimitDecimal && parsed <= maxLimitDecimal;
  }

  String _fallbackFailedMsg([BuildContext? context]) =>
      MSXGlobalTransferStrings.tr(context, 'xcard_operation_failed_retry');

  /// 发送邮箱 OTP 验证码（type: 'changePayPIN' -> 'xcard_pin'；'setLimit' -> 'no_auth_amount'）
  Future<String?> sendOtp(String type, {BuildContext? context}) async {
    final fallbackMsg = _fallbackFailedMsg(context);
    if (cardNo.trim().isEmpty ||
        (type != 'changePayPIN' && type != 'setLimit')) {
      return fallbackMsg;
    }
    final codeType = type == 'changePayPIN' ? 'xcard_pin' : 'no_auth_amount';
    final result = await _repository.sendCardSettingOtp(
      cardNo: cardNo.trim(),
      codeType: codeType,
    );
    if (result.isSuccess) return null;
    return result.errorMessage ?? fallbackMsg;
  }

  /// 提交修改卡片 PIN 码请求（成功返回 null，失败返回脱敏后的业务或多语言兜底提示）
  Future<String?> submitChangePin({
    required String pin,
    required String emailCode,
    BuildContext? context,
  }) async {
    final fallbackMsg = _fallbackFailedMsg(context);
    final trimmedCode = emailCode.trim();
    if (cardNo.trim().isEmpty ||
        !RegExp(r'^\d{6}$').hasMatch(trimmedCode) ||
        validatePinRule(pin) != null) {
      return fallbackMsg;
    }
    final result = await _repository.reviseCardPin(
      cardNo: cardNo.trim(),
      pin: pin,
      emailCode: trimmedCode,
    );
    if (result.isSuccess) return null;
    return result.errorMessage ?? fallbackMsg;
  }

  /// 提交修改免密支付限额请求（严格校验 code == 0，成功后更新本地展示并重新拉取服务端配置校准）
  Future<String?> submitNoPinLimit({
    required String amount,
    required String emailCode,
    BuildContext? context,
  }) async {
    final fallbackMsg = _fallbackFailedMsg(context);
    final outOfRangeMsg =
        MSXGlobalTransferStrings.tr(context, 'stonks_amount_out_of_range');
    final trimmedAmount = amount.trim();
    final trimmedCode = emailCode.trim();
    if (cardNo.trim().isEmpty ||
        !RegExp(r'^\d{6}$').hasMatch(trimmedCode) ||
        !isLimitAmountValid(trimmedAmount)) {
      return outOfRangeMsg;
    }

    final normalizedAmount = MSXXCardRechargeController.formatCleanDecimal(
      Decimal.parse(trimmedAmount),
    );
    final result = await _repository.updateNoPinLimit(
      cardNo: cardNo.trim(),
      noPinPaymentAmount: normalizedAmount,
      emailCode: trimmedCode,
    );
    if (!result.isSuccess) {
      return result.errorMessage ?? fallbackMsg;
    }

    currentLimitValue.value = normalizedAmount;
    await fetchNoPinLimitInfo(fallbackCurrentAmount: normalizedAmount);
    return null;
  }
}
