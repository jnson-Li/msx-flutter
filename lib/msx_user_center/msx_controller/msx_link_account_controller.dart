import 'package:msx/msx_biz/msx_login/msx_model/msx_login_model.dart';
import 'package:msx/msx_biz/msx_login/msx_repository/msx_login_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_utils/msx_google_services_utils.dart';

class MSXLinkAccountController extends GetxController {
  final String _tag = 'MSXLinkAccountController';
  bool hasRequestThirdAuthBind = false;
  final loginRepository = MSXLoginRepository();
  bool isBindGoogle = false;
  String bindGoogletEmail = '';
  bool isBindApple = false;
  String bindAppleEmail = '';
  List<MSXThirdAuthBindItem>? thirdAuthBindList;
  bool? isGoogleServicesAvailable;

  @override
  void onInit() {
    super.onInit();
    getThirdAuthBindList();
  }

  @override
  void dispose() {
    super.dispose();
  }

  /// 获取第三方账号绑定列表
  Future<void> getThirdAuthBindList() async {
    isGoogleServicesAvailable ??= await MSXGoogleServicesUtils.isGoogleServicesAvailable();
    loginRepository.getThirdAuthBindList().then((_bindList) {
      hasRequestThirdAuthBind = true;
      thirdAuthBindList = _bindList;
      isBindGoogle = false;
      bindGoogletEmail = '';
      isBindApple = false;
      bindAppleEmail = '';
      _bindList?.forEach((element) {
        if (element.authType == MSXThirdLoginManager.authTypeGoogle) {
          bindGoogletEmail = element.thirdEmail;
          isBindGoogle = true;
        } else if (element.authType == MSXThirdLoginManager.authTypeApple) {
          bindAppleEmail = element.thirdEmail;
          isBindApple = true;
        }
      });
      update();
    },
    ).catchError((err) {
      XCMToast.error(err.toString());
    });
  }

  Future<dynamic> bindThirdAuth({
    required String faResultId,
    required MSXThirdAuthDTO thirdAuthDTO,
  }) {
    return loginRepository.bindThirdAuth(faResultId: faResultId, thirdAuthDTO: thirdAuthDTO);
  }

  ///解绑三方账户
  Future<dynamic> unbindThirdAuth({
    required int id,
    required String faResultId,
  }) async {
    return loginRepository.unbindThirdAuth(id: id, faResultId: faResultId);
  }
}
