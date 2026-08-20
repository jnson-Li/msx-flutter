import 'package:flutter/services.dart';
import 'dart:async';

import 'package:msx/msx_common/msx_toast.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_models/msx_mnemonic_entity.dart';


///删除剪切板内容
class MSXClipboardService {
  static final MSXClipboardService _instance = MSXClipboardService._internal();
  factory MSXClipboardService() => _instance;
  MSXClipboardService._internal();

  Timer? _clearTimer;



  Future<void> copyMnemoniceNameAutoClear(BuildContext context,List<MSXMnemonicEntity> mList,{int seconds = 30}) async{
    final mnemonice = mList.map((bean) => bean.name).join(' ');

    copyWithAutoClear(context,mnemonice,seconds: seconds);
  }

  Future<void> copyWithAutoClear(BuildContext context,String text, {int seconds = 30}) async {
    await Clipboard.setData(ClipboardData(text: text));

    _clearTimer?.cancel();

    XCMToast.success(context.l10n().copy_success);
    _clearTimer = Timer(Duration(seconds: seconds), () async {
      // ClipboardData? data = await Clipboard.getData('text/plain');
      // if (data?.text == text) {
        await Clipboard.setData(ClipboardData(text: ''));
    // }
    });

  }

  void dispose() {
    _clearTimer?.cancel();
  }
}
