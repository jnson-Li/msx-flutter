import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_apis/msx_public/msx_futures_public_modal.dart';

class MSXFuturesPublicRepository {
  /// 判断合约是否开通
  Future<MSXContractAccountInfo?> getContractState(
      {required String futuresTypeApi, ApiErrorHandler? apiErrorHandler}) async {
    final response = await MSXRequest()
        .get(path: "/ex/$futuresTypeApi/user/account/info", apiErrorHandler: apiErrorHandler);
    return response == null ? null : MSXContractAccountInfo.fromJson(response);
  }
}
