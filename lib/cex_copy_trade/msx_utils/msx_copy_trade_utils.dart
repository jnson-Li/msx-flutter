import 'package:flutter/cupertino.dart';
import 'package:msx/cex_copy_trade/msx_copy_trade_enum.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_routers_host.dart';

import 'package:msx/msx_futures/msx_dialog/msx_futures_open_dialog.dart';

///操作之前判断是否登录
void _doNextIfLogin({required VoidCallback doNext}) {
  MSXUserInfoManager().isLogin() ? doNext.call() : pushToLogin();
}

///操作之前判断是否开通了合约
void doNextIfFuturesOpened(BuildContext context,
    {bool isShowOpenDialog = true,
    required MSXCopyTradeType copyTradeType,
    required VoidCallback doNext}) async {
  if (copyTradeType == MSXCopyTradeType.futures) {
    final isOpen = await checkIsOpenFutures(isShowOpenDialog: isShowOpenDialog);
    if (isOpen) {
      doNext.call();
    }
  } else {
    _doNextIfLogin(doNext: () {
      doNext.call();
    });
  }
}
