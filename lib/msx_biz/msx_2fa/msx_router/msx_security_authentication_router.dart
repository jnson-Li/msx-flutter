import 'dart:convert';

import 'package:msx/msx_common/msx_basic_data_ext.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_2fa/msx_security_authentication_code_main_page.dart';
import 'package:msx/msx_biz/msx_2fa/msx_security_authentication_main_page.dart';
import 'package:msx/msx_widgets/msx_horizontal_safe_area.dart';

class MSXSecurityAuthenticationRouters {
  /// 2FA验证页面
  static const securityAuthenticationPath =
      '/security_authentication_main_page';

  /// 2FA输入验证码页面
  static const securityAuthenticationCodePath =
      '/security_authentication_code_main_page';

  /// flutter页面跳转到2fa验证页面，走这个方法
  Future<String?> flutterPushToAuth(BuildContext context,
      {required MSXFaBizType faBizType,
      MSXFaAuthItemsModel? model,
      String? puzzleValidateString,
      bool? ifCloseLastPage = false,
      MSXWithdrawDto? withdrawData,
      MSXLoginType? loginType}) {
    var valueJson = '';
    try {
      valueJson = jsonEncode(model?.toJson());
    } catch (_) {
      logger.w('Unable to encode authentication routing parameters');
    }

    var withdrawJson = '';
    try {
      withdrawJson = jsonEncode(withdrawData?.toJson());
    } catch (_) {
      logger.w('Unable to encode authentication routing parameters');
    }
    return context.push(
        MSXSecurityAuthenticationRouters.securityAuthenticationMain(
            faBizType: faBizType.value,
            faBizTypeName: faBizType.name,
            securityResp: valueJson,
            puzzleValidateString: puzzleValidateString,
            ifCloseLastPage: ifCloseLastPage,
            withdrawData: withdrawJson,
            loginType:loginType?.value));
  }

  static String _encodePuzzle(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty || trimmed == 'null') return '';
    return Uri.encodeQueryComponent(trimmed);
  }

  static String? _decodePuzzle(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty || trimmed == 'null') return null;
    return trimmed;
  }

  /// 2fa验证页面
  static String securityAuthenticationMain(
      {required String faBizType,
      String? faBizTypeName,
      required String securityResp,
      String? puzzleValidateString,
      bool? ifCloseLastPage = false,
      String? withdrawData,
      String? loginType}) {
    final encodedPuzzle = _encodePuzzle(puzzleValidateString);
    final nameQuery = (faBizTypeName != null && faBizTypeName.isNotEmpty)
        ? '&faBizTypeName=${Uri.encodeQueryComponent(faBizTypeName)}'
        : '';
    String path = '${MSXSecurityAuthenticationRouters.securityAuthenticationPath}?'
        'faBizType=$faBizType$nameQuery&securityResp=$securityResp'
        '&puzzleValidateString=$encodedPuzzle'
        '&ifCloseLastPage=$ifCloseLastPage'
        '&withdrawData=$withdrawData'
        '&loginType=$loginType';
    return path;
  }

  /// 2fa输入验证码
  static String securityAuthenticationCodePage(String securityResp, int type,
      String faBizType, String? puzzleValidateString,String? withdrawData,
      String? loginType,
      {String? faBizTypeName}) {
    final encodedPuzzle = _encodePuzzle(puzzleValidateString);
    final nameQuery = (faBizTypeName != null && faBizTypeName.isNotEmpty)
        ? '&faBizTypeName=${Uri.encodeQueryComponent(faBizTypeName)}'
        : '';
    String path =
        '${MSXSecurityAuthenticationRouters.securityAuthenticationCodePath}?securityResp=$securityResp'
        '&type=$type&faBizType=$faBizType$nameQuery'
        '&puzzleValidateString=$encodedPuzzle'
        '&withdrawData=$withdrawData'
        '&loginType=$loginType';
    return path;
  }

  ///passkey验证跳转页面
  static Future<String?> loginPasskeyPushToAuth(BuildContext context,
      {String? faCheckId,
      String? userName,
      String securityResp = '',
      MSXFaItemModel? item,
      String? puzzleValidateString,
      required MSXValidateItemType type,
      required MSXFaBizType faBizType,
      bool? ifCloseLastPage = false}) {
    final encodedPuzzle = _encodePuzzle(puzzleValidateString);
    String path =
        '${MSXSecurityAuthenticationRouters.securityAuthenticationCodePath}?securityResp=$securityResp'
        '&type=${type.value}&faBizType=${faBizType.value}'
        '&faBizTypeName=${Uri.encodeQueryComponent(faBizType.name)}'
        '&puzzleValidateString=$encodedPuzzle'
        '&faCheckId=$faCheckId&userName=$userName'
        '&ifCloseLastPage=$ifCloseLastPage';
    return context.push(path, extra: item);
  }

  static final routersList = [
    GoRoute(
        path: MSXSecurityAuthenticationRouters.securityAuthenticationPath,
        builder: (context, state) {
          var faBizType = MSXFaBizType.fromRouteParams(
                name: state.queryParams['faBizTypeName'],
                value: state.queryParams['faBizType'],
              ) ??
              MSXFaBizType.bindGa;
          var securityResp = state.queryParams['securityResp'] ?? '';
          var puzzleValidateString =
              _decodePuzzle(state.queryParams['puzzleValidateString']);
          var ifCloseLastPage = state.queryParams['ifCloseLastPage'] ?? "false";
          var withdrawData = state.queryParams['withdrawData'] ?? '';
          var loginType =
              MSXLoginType.fromString(state.queryParams['loginType']) ??
                  MSXLoginType.email;
          return MSXHorizontalSafeArea(
            child: MSXSecurityAuthenticationMainPage(
              faBizType: faBizType,
              securityResp: securityResp,
              puzzleValidateString: puzzleValidateString,
              ifCloseLastPage: ifCloseLastPage.toBool(),
              withdrawData: withdrawData,
              loginType: loginType,
            ),
          );
        }),
    GoRoute(
        path: MSXSecurityAuthenticationRouters.securityAuthenticationCodePath,
        builder: (context, state) {
          var securityResp = state.queryParams['securityResp'] ?? '';
          var userName = state.queryParams['userName'] ?? '';
          var type = MSXValidateItemType.fromInt(state.queryParams['type']) ??
              MSXValidateItemType.ga;
          var faBizType = MSXFaBizType.fromRouteParams(
                name: state.queryParams['faBizTypeName'],
                value: state.queryParams['faBizType'],
              ) ??
              MSXFaBizType.bindGa;
          var puzzleValidateString =
              _decodePuzzle(state.queryParams['puzzleValidateString']);
          MSXFaItemModel? securityItem;
          final extra = state.extra;
          if (extra is MSXFaItemModel) {
            securityItem = extra;
          }
          var faCheckId = state.queryParams['faCheckId'] ?? '';
          var ifCloseLastPage = state.queryParams['ifCloseLastPage'] ?? "false";
          var withdrawData = state.queryParams['withdrawData'] ?? '';
          return MSXHorizontalSafeArea(
            child: MSXSecurityAuthenticationCodeMainPage(
              securityResp: securityResp,
              item: securityItem,
              type: type,
              faBizType: faBizType,
              puzzleValidateString: puzzleValidateString,
              faCheckId: faCheckId,
              userName: userName,
              ifCloseLastPage: ifCloseLastPage.toBool(),
              withdrawData: withdrawData,
              loginType: MSXLoginType.fromString(state.queryParams['loginType']),
            ),
          );
        }),
  ];
}
