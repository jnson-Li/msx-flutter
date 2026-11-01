import 'package:flutter/widgets.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_upgrade/msx_localization_utils.dart';

/// XCard 统一 2FA 安全中心 GET 请求执行器签名（支持注入无网络测试桩隔离网络请求）
typedef MSXXCard2FaGetHandler = Future<dynamic> Function({
  required String path,
  Map<String, dynamic>? queryParameters,
});

/// XCard 谷歌 2FA 校验与 `faResultId` 凭证换取结果
class MSXXCard2FaExchangeResult {
  final bool isSuccess;
  final String? faResultId;
  final bool isCodeInvalid;
  final bool requiresBindGoogle;
  final String? errorCode;
  final String? errorMessage;
  final List<Object> errorArgs;

  const MSXXCard2FaExchangeResult.success({
    required String this.faResultId,
  })  : isSuccess = true,
        isCodeInvalid = false,
        requiresBindGoogle = false,
        errorCode = null,
        errorMessage = null,
        errorArgs = const <Object>[];

  const MSXXCard2FaExchangeResult.failure({
    this.isCodeInvalid = false,
    this.requiresBindGoogle = false,
    this.errorCode,
    this.errorMessage,
    this.errorArgs = const <Object>[],
  })  : isSuccess = false,
        faResultId = null;
}

/// XCard 统一 2FA 凭证换取服务
///
/// 负责将用户在底部谷歌验证码弹窗中输入的 6 位 TOTP 验证码，按交易所用户中心标准三步协议
/// （`getFaCheckItem?faBizType=21` → `checkSendCode` → `getFaResultV2`）换取为 32 位一次性
/// `faResultId`，供卡片隐私查询、充卡、冻卡及全球速汇转账接口作为 `twoFACode` 提交。
class MSXXCard2FaService {
  /// XCard 统一 2FA 业务场景码（`faBizType = 21`）
  static final String defaultFaBizType = MSXFaBizType.xcard.value;

  /// XCard 谷歌身份验证器默认消息类型（对齐后端 `faItems[].msgType = USER_2011`）
  static const String defaultGoogleCodeType = 'USER_2011';

  /// 安全中心 2FA 预检接口路径
  static const String getFaCheckItemPath = '/ex/user/user/fa/getFaCheckItem';

  /// 安全中心 2FA 验证码校验接口路径
  static const String checkSendCodePath = '/ex/user/user/fa/checkSendCode';

  /// 安全中心 2FA 最终凭证签发接口路径
  static const String getFaResultV2Path = '/ex/user/user/fa/getFaResultV2';

  static final RegExp _sixDigitsPattern = RegExp(r'^\d{6}$');
  static final RegExp _i18nKeyPattern = RegExp(r'^[A-Za-z0-9_.\-/]+$');

  final MSXXCard2FaGetHandler _getHandler;

  MSXXCard2FaService({
    MSXRequest? request,
    MSXXCard2FaGetHandler? getHandler,
  }) : _getHandler = getHandler ??
            (({required String path, Map<String, dynamic>? queryParameters}) {
              final client = request ?? MSXRequest();
              return client.get(
                path: path,
                queryParameters: queryParameters,
              );
            });

  /// 串联执行 `getFaCheckItem` → `checkSendCode` → `getFaResultV2`，将 6 位谷歌验证码换取为 32 位 `faResultId`
  ///
  /// 关键分支与安全边界：
  /// 1. 仅接受严格 6 位数字输入；日志中严禁输出 6 位验证码、`faCheckId` 或 `faResultId` 明文；
  /// 2. 若 `getFaCheckItem` 返回的 `faItems` 不含谷歌身份验证器（`validateItemType == 2`），标记 `requiresBindGoogle = true`，由弹窗引导绑定；
  /// 3. 若 `checkSendCode` 返回 `false` 或抛出业务异常，立即终止且不调用下游 `getFaResultV2` 与业务写接口。
  Future<MSXXCard2FaExchangeResult> exchangeGoogleCode(
    String googleCode, {
    String? faBizType,
  }) async {
    final trimmedCode = googleCode.trim();
    if (!_sixDigitsPattern.hasMatch(trimmedCode)) {
      return const MSXXCard2FaExchangeResult.failure(isCodeInvalid: true);
    }

    final resolvedBizType = (faBizType != null && faBizType.trim().isNotEmpty)
        ? faBizType.trim()
        : defaultFaBizType;

    String stage = 'getFaCheckItem';
    try {
      // 第一步：调用预检接口获取本次 2FA 校验会话 faCheckId 与谷歌验证项配置
      final rawCheckItemRes = await _getHandler(
        path: getFaCheckItemPath,
        queryParameters: <String, dynamic>{'faBizType': resolvedBizType},
      );
      final checkItemFailure = _checkEnvelopeError(rawCheckItemRes);
      if (checkItemFailure != null) {
        return checkItemFailure;
      }
      final checkItemPayload = _unwrapPayload(rawCheckItemRes);
      if (checkItemPayload is! Map) {
        return const MSXXCard2FaExchangeResult.failure();
      }

      final checkItemMap = Map<String, dynamic>.from(checkItemPayload);
      final directResultId = checkItemMap['faResultId']?.toString().trim();
      if (checkItemMap['faLastEnable'] == true &&
          directResultId != null &&
          directResultId.isNotEmpty) {
        return MSXXCard2FaExchangeResult.success(faResultId: directResultId);
      }

      final authItems = MSXFaAuthItemsModel.fromMap(checkItemMap);
      final faCheckId = authItems.faCheckId?.trim() ?? '';
      if (faCheckId.isEmpty) {
        return const MSXXCard2FaExchangeResult.failure();
      }

      MSXFaItemModel? gaItem;
      final items = authItems.faItems;
      if (items != null) {
        for (final item in items) {
          if (item.validateItemType == MSXValidateItemType.ga) {
            gaItem = item;
            break;
          }
        }
      }

      if (gaItem == null) {
        // 服务端明确返回了验证项列表但不包含谷歌身份验证器（如在其它端解绑了 GA），触发引导绑定分支
        if (items != null) {
          return const MSXXCard2FaExchangeResult.failure(
            requiresBindGoogle: true,
          );
        }
        return const MSXXCard2FaExchangeResult.failure();
      }

      final resolvedCodeType =
          (gaItem.codeType != null && gaItem.codeType!.trim().isNotEmpty)
              ? gaItem.codeType!.trim()
              : defaultGoogleCodeType;

      // 第二步：提交 6 位谷歌验证码至安全中心进行校验
      stage = 'checkSendCode';
      final rawVerifyRes = await _getHandler(
        path: checkSendCodePath,
        queryParameters: <String, dynamic>{
          'faCheckId': faCheckId,
          'codeType': resolvedCodeType,
          'code': trimmedCode,
          'validateItemType': MSXValidateItemType.ga.value,
        },
      );
      final verifyFailure = _checkEnvelopeError(rawVerifyRes);
      if (verifyFailure != null) {
        return verifyFailure;
      }
      final verifyPayload = _unwrapPayload(rawVerifyRes);
      if (verifyPayload != true) {
        return const MSXXCard2FaExchangeResult.failure(isCodeInvalid: true);
      }

      // 第三步：验证码校验通过后，换取 32 位一次性安全凭证 faResultId
      stage = 'getFaResultV2';
      final rawResultRes = await _getHandler(
        path: getFaResultV2Path,
        queryParameters: <String, dynamic>{
          'faBizType': resolvedBizType,
          'faCheckId': faCheckId,
        },
      );
      final resultFailure = _checkEnvelopeError(rawResultRes);
      if (resultFailure != null) {
        return resultFailure;
      }
      final resultPayload = _unwrapPayload(rawResultRes);
      String? faResultId;
      if (resultPayload is Map) {
        faResultId = resultPayload['faResultId']?.toString().trim();
      } else if (resultPayload is String) {
        faResultId = resultPayload.trim();
      }

      if (faResultId == null || faResultId.isEmpty) {
        return const MSXXCard2FaExchangeResult.failure();
      }
      return MSXXCard2FaExchangeResult.success(faResultId: faResultId);
    } catch (error) {
      debugPrint(
        '[MSXXCard2FaService] $stage failed: ${error.runtimeType}',
      );
      return _mapException(error);
    }
  }

  /// 将 2FA 换票失败结果解析为当前上下文可读的多语言提示文案（兼容 `Lt` 与 `MSXGlobalTransferStrings`）
  static String resolveErrorMessage(
    BuildContext context,
    MSXXCard2FaExchangeResult result,
  ) {
    // 1. 优先尝试将后端错误码映射为本地多语言文案
    final code = result.errorCode?.trim() ?? '';
    if (code.isNotEmpty) {
      final localizedByCode = _tryResolveI18nKey(
        context,
        code,
        args: result.errorArgs,
      );
      if (localizedByCode != null) {
        return localizedByCode;
      }
    }

    // 2. 尝试解析错误消息：若为 i18n key 则走语言包翻译，若已是可读业务文案则直接展示
    final msg = result.errorMessage?.trim() ?? '';
    if (msg.isNotEmpty) {
      if (_i18nKeyPattern.hasMatch(msg)) {
        final localizedByMsg = _tryResolveI18nKey(
          context,
          msg,
          args: result.errorArgs,
        );
        if (localizedByMsg != null) {
          return localizedByMsg;
        }
      } else {
        return msg;
      }
    }

    // 3. 兜底返回本地化的“验证码无效”或“操作未完成，请重试”
    final lt = Localizations.of<Lt>(context, Lt);
    if (result.isCodeInvalid) {
      return lt?.auth_code_invalid ??
          MSXGlobalTransferStrings.tr(context, 'auth_code_invalid');
    }
    return lt?.auth_request_failed ??
        MSXGlobalTransferStrings.tr(context, 'auth_request_failed');
  }

  static String? _tryResolveI18nKey(
    BuildContext context,
    String rawKey, {
    List<Object> args = const <Object>[],
  }) {
    final normalizedKey = rawKey.replaceAll('-', '_').replaceAll('/', '_');
    final resolved = MSXLocalizationUtils.getString(
      context,
      rawKey,
      args: args.isEmpty ? null : args,
    ).trim();
    if (resolved.isNotEmpty &&
        resolved != rawKey &&
        resolved != normalizedKey) {
      return resolved;
    }
    return null;
  }

  /// 兼容未解包响应信封（如单测桩直接返回 `{code: 200, data: ...}`），提取内层 payload
  static dynamic _unwrapPayload(dynamic raw) {
    if (raw is Map &&
        raw.containsKey('data') &&
        (raw.containsKey('code') || raw.containsKey('msg'))) {
      return raw['data'];
    }
    if (raw is Map && raw.containsKey('result') && raw.containsKey('rc')) {
      return raw['result'];
    }
    return raw;
  }

  /// 检查未解包响应信封是否携带非成功业务码（兼容 `code == 200` / `code == 0` / `rc == 0`）
  static MSXXCard2FaExchangeResult? _checkEnvelopeError(dynamic raw) {
    if (raw is! Map) return null;
    if (raw.containsKey('code')) {
      final code = raw['code'];
      if (code != 200 && code != '200' && code != 0 && code != '0') {
        return MSXXCard2FaExchangeResult.failure(
          errorCode: code?.toString(),
          errorMessage: _extractMapMessage(raw),
        );
      }
    } else if (raw.containsKey('rc')) {
      final rc = raw['rc'];
      if (rc != 0 && rc != '0') {
        return MSXXCard2FaExchangeResult.failure(
          errorCode: rc?.toString(),
          errorMessage: _extractMapMessage(raw),
        );
      }
    }
    return null;
  }

  static MSXXCard2FaExchangeResult _mapException(Object error) {
    if (error is MSXJCBizError) {
      final args = error.ma
          .where((e) => e != null)
          .map<Object>((e) => e.toString())
          .toList();
      final msg = error.message.trim().isNotEmpty
          ? error.message.trim()
          : error.mc.trim();
      return MSXXCard2FaExchangeResult.failure(
        errorCode: error.code.trim().isNotEmpty ? error.code.trim() : null,
        errorMessage: msg.isNotEmpty ? msg : null,
        errorArgs: args,
      );
    }
    if (error is Map) {
      return MSXXCard2FaExchangeResult.failure(
        errorCode: error['code']?.toString(),
        errorMessage: _extractMapMessage(error),
      );
    }
    return const MSXXCard2FaExchangeResult.failure();
  }

  static String? _extractMapMessage(Map<dynamic, dynamic> map) {
    final msgInfo = map['msgInfo'];
    if (msgInfo is Map) {
      final tpl = (msgInfo['template'] ?? msgInfo['code'])?.toString().trim();
      if (tpl != null && tpl.isNotEmpty) return tpl;
    }
    final raw = (map['msg'] ?? map['message'] ?? map['info'] ?? map['mc'])
        ?.toString()
        .trim();
    if (raw == null || raw.isEmpty) return null;
    return raw;
  }
}
