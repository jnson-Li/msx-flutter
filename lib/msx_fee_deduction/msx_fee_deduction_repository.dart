import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_fee_deduction/msx_fee_deduction_model.dart';

abstract class MSXFeeDeductionSource {
  Future<MSXFeeDeductionOverview> overview(MSXFeeDeductionTarget target);
  Future<MSXFeePreferenceResult> save(
      MSXFeeDeductionTarget target, Map<String, dynamic> body, String key);
}

/// 合约概览按 symbolId 定位产品线，现货额外传 productLine；偏好保存均传 productLine。
class MSXFeeDeductionRepository implements MSXFeeDeductionSource {
  MSXFeeDeductionRepository({MSXRequest? request})
      : _request = request ?? MSXRequest();
  final MSXRequest _request;

  @override
  Future<MSXFeeDeductionOverview> overview(MSXFeeDeductionTarget target) async {
    if (!target.isValid) throw const FormatException('Invalid fee target');
    final json = await _request.get(
      path: '${target.prefix}/overview',
      queryParameters: {
        if (!target.isFutures) 'productLine': target.productLine,
        'symbolId': target.symbolId,
      },
      apiErrorHandler: (error) => error.type != MSXJCErrorType.unauthorized,
    );
    if (json is! Map) throw const FormatException('Missing fee overview');
    final model = MSXFeeDeductionOverview.fromJson(json);
    if (!target.accepts(model)) {
      throw const FormatException('Fee overview identity mismatch');
    }
    return model;
  }

  @override
  Future<MSXFeePreferenceResult> save(MSXFeeDeductionTarget target,
      Map<String, dynamic> body, String key) async {
    final json = await _request.put(
      path: '${target.prefix}/preference',
      // 偏好请求只传产品线、开关和版本，不传 symbolId；账户由鉴权头提供。
      data: {
        'productLine': body['productLine'],
        'enabled': body['enabled'],
        'expectedVersion': body['expectedVersion'],
      },
      headers: {'Idempotency-Key': key},
      // MSX 余额及资产用途交给服务端校验，错误由公共请求层处理，避免额外本地提示。
      apiErrorHandler: (error) {
        final code = error.mc.toLowerCase();
        return error.type != MSXJCErrorType.unauthorized &&
            !code.contains('insufficient') &&
            !code.contains('balance_unavailable') &&
            !code.contains('not_fee_only');
      },
    );
    if (json is! Map) throw const FormatException('Missing fee acceptance');
    final result = MSXFeePreferenceResult.fromJson(json);
    if (result.productLine != target.productLine ||
        result.enabled != body['enabled']) {
      throw const FormatException('Fee acceptance identity mismatch');
    }
    return result;
  }
}
