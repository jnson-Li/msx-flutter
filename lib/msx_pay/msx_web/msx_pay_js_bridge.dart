import 'dart:convert';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_pay/msx_pay/msx_service/msx_pay_service.dart';

import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_pay/msx_event/msx_pay_qrcode_update_event.dart';
import 'package:msx/msx_pay/msx_pay/msx_routers/msx_pay_routers.dart';

const String MSXPayJSError = 'error';
const String MSXPayJSSuccess = 'success';

Future<String> MSXPayHandlerH5Js(BuildContext context, dynamic arg) async {
  try {
    late Map<String, dynamic> json;
    if (arg is String) {
      json = jsonDecode(arg);
    } else if (arg is Map) {
      json = Map<String, dynamic>.from(arg);
    } else {
      return MSXPayJSError;
    }
    final action = json["action"] as String?;
    if (action == 'home') {
      context.popUntil(MSXPayRouterManifest.MSXPaySavoBuy);
      return MSXPayJSSuccess;
    } else if (action == 'order_records') {
      context.push(
          '${MSXPayRouterManifest.MSXPayOrderRecordPage}?backPath=${Uri.encodeComponent('home')}');
      return MSXPayJSSuccess;
      // context.push(MSXPayRouterManifest.MSXPayOrderRecordPage);
    } else if (action == 'pay') {
      final value = json["qr"] as String?;
      if (!MSXUserInfoManager().isLogin()) {
        pushToLogin();
        return MSXPayJSError;
      }
      if (value != null) {
        String encoded = base64Encode(utf8.encode(value));
        final route = '${MSXRouterManifest.msxPayHome}?qrcode=$encoded';
        if (MSXPayService.hasPushHomePage == false) {
          context.pushReplacement(route);
        } else {
          context.popUntil(MSXPayRouterManifest.msxPayHome);
          eventBus.fire(MSXPayQrcodeUpdateEvent(encoded));
        }
      }
      // 支付付款业务
    } else {
      return MSXPayJSError;
    }
    return MSXPayJSSuccess;
  } catch (e) {
    return MSXPayJSError;
  }
}
