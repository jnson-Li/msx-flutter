import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:msx/msx_aes_file/msx_aes_file.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_local_auth/msx_local_auth_manger.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_common_dialog_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_single_input_widget.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

mixin MSXWeb3AccountBiometric {
  final androidStorage = FlutterSecureStorage(
      aOptions: const AndroidOptions(
    encryptedSharedPreferences: true,
  ));

  String get secretKey {
    return MSXAppInfoManager().appInfo?.deviceId ?? "0m6BDFl0Ekq8kAI4PVI8XEsnKNkWoGxA";
  }

  Future<bool> savePwd(String pwd) async {
    var content = pwd;
    try {
      // 加密
      if (Platform.isAndroid) {
        final bytesSecretKey = utf8.encode(secretKey);
        final key = sha512.convert(bytesSecretKey).toString();
        await androidStorage.write(key: key, value: content);
        return true;
      } else {
        final encryptor = MSXAESFileEncryptor(secretKey);
        var encryptedFile = await encryptor.encryptAndWrite(content);
        return encryptedFile.success;
      }
    } catch (e) {
      return false;
    }
  }

  Future<String> _getPwd() async {
    var pwd = null;
    if (Platform.isAndroid) {
      final bytesSecretKey = utf8.encode(secretKey);
      final key = sha512.convert(bytesSecretKey).toString();
      pwd = await androidStorage.read(key: key);
    } else {
      final encryptor = MSXAESFileEncryptor(secretKey);
      // 解密
      final decryptedContent = await encryptor.readAndDecrypt();
      pwd = decryptedContent.decryptedContent;
    }
    if (pwd == null) {
      throw FlutterError("pwd empty!");
    }
    return pwd;
  }

  Future<String> getPwd(BuildContext context) {
    Completer<String> completer = Completer();
    if (MSXWeb3AccountService.ins.getBiometricIndex() == 1) {
      MSXLocalAuthManager().authenticate(context, fromWeb3: true).then((success) {
        if (success) {
          _getPwd().then((pwd) {
            completer.complete(pwd);
          }).catchError((err) {
            completer.completeError(err);
          });
        } else {
          completer.completeError(FlutterError(context.l10n().error_psw));
        }
      });
    } else {
      MSXCommonDialogWidget.show(
          context: context,
          child: MSXSingleInputWidget(
            confirmCallback: (psw) {},
          )).then((psw) {
        if (psw is String) {
          if (MSXWeb3AccountService.ins.checkPsw(psw)) {
            completer.complete(psw);
          } else {
            XCMToast.error(context.l10n().error_psw);
            completer.completeError(FlutterError(context.l10n().error_psw));
          }
        } else {
          completer.completeError(FlutterError("canceled"));
        }
      });
    }
    return completer.future;
  }
}
