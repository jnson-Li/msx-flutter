import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_common/msx_provider/msx_app_provider.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_alert_bottom_sheet.dart';
import 'package:msx/msx_futures/msx_dialog/msx_open_futures_account_dialog.dart';

bool hasOpen = false;
// 限制重复弹窗
bool _isDialogShowing = false;

/// 合约开通相关弹窗
//* 非合约页面校验是否开通合约, 默认检查是否登录
Future<bool> checkIsOpenFutures({
  bool checkLogin = true,
  bool isShowOpenDialog = true,
}) async {
  // 判断是否登录
  if (checkLogin && MSXUserInfoManager().isLogin() == false) {
    pushToLogin();
    return false;
  }
  if (hasOpen) {
    return true;
  }
  final apiServer = MSXFuturesRepository(type: MSXKlineMarketType.uType);
  final isOpen = await apiServer.isOpenFutures();
  hasOpen = isOpen;
  final context = getNavigatorContext;
  if (isOpen == false &&
      isShowOpenDialog &&
      context != null &&
      context.mounted) {
    MSXLoading.dismiss();
    // 弹窗开通合约
    showOpenFuturesAlert(
      context,
      coinType: MSXKlineMarketType.uType,
      fromFuturesPage: false,
    );
  }
  return isOpen;
}

/// 弹窗开通合约
Future showOpenFuturesAlert(
  BuildContext context, {
  required MSXKlineMarketType coinType,
  bool? needReadRiskBook,
  bool fromFuturesPage = true,
}) async {
  final needAuthCode = await MSXFuturesRepository(type: MSXKlineMarketType.uType)
      .openFuturesCheckRegion();
  // 判断是否在合约页面
  if (fromFuturesPage && _isFuturePage() == false) {
    return;
  }
  if (!context.mounted) {
    return;
  }
  await showCustomBottomSheet(
    context,
    title: '',
    isShowCancel: false,
    isShowConfirm: false,
    onClose: () {
      coinType.setIsRefuseOpenFuture(true);
    },
    customWidgets: [
      MSXOpenFuturesAccountDialog(
        coinType: coinType,
        needAuthCode: needAuthCode,
        needReadRiskBook: needReadRiskBook,
      ),
    ],
  );
  return;
  // showBasicDialog(
  //   context: context,
  //   barrierDismissible: false,
  //   title: context.l10n().jc_open_futures_title,
  //   content: context.l10n().jc_open_futures_content,
  //   negativeText: context.l10n().jc_not_open_futures,
  //   positiveText: context.l10n().jc_open_futures,
  //   negativeOnPressed: () {
  //     if (Navigator.of(context).canPop()) {
  //       Navigator.of(context).pop();
  //     }
  //     coinType.setIsRefuseOpenFuture(true);
  //   },
  //   positiveOnPressed: () {
  //     if (Navigator.of(context).canPop()) {
  //       Navigator.of(context).pop();
  //     }
  //     MSXFuturesRepository(type: coinType.isDemoFutures() ? MSXKlineMarketType.simUType : MSXKlineMarketType.uType)
  //         .openFutures()
  //         .then((value) {
  //       if (value == true) {
  //         coinType.setIsOpenFuture(true);
  //         XCMToast.success(context.l10n().jc_open_futures_success);
  //       } else {
  //         XCMToast.error(context.l10n().jc_open_futures_fail);
  //       }
  //     });
  //   },
  // ).then((value) {
  //   Future.delayed(const Duration(seconds: 1)).then((value) {
  //     _isOpenFuturesDialogShowing = false;
  //   });
  // });
}

Future<String?> showOpenProtocolDialog({
  required BuildContext context,
  String? title,
  String? content,
  String? checkBtnTitle,
  bool? barrierDismissible,
  VoidCallback? confirmOnTap,
}) {
  // assert(content != null || customContent != null);
  return showGeneralDialog(
      context: context,
      barrierDismissible: barrierDismissible ?? true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      transitionDuration: const Duration(milliseconds: 300),
      transitionBuilder: (context, animation1, animation2, child) {
        return ScaleTransition(
            scale: Tween(begin: 0.0, end: 1.0).animate(CurvedAnimation(
                parent: animation1, curve: Curves.linearToEaseOut)),
            child: child);
      },
      pageBuilder: (BuildContext context, Animation<double> animation,
          Animation<double> secondaryAnimation) {
        return Dialog(
          shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(8))),
          backgroundColor: context.cvColors().bgFirst,
          child: MSXFuturesOpenProtocolWidget(
            title: title,
            content: content,
            checkBtnTitle: checkBtnTitle,
            confirmOnTap: confirmOnTap,
          ),
        );
      });
}

//* 合约页面校验是否开通合约
Future validIsOpenFutures(BuildContext context, MSXFuturesSymbolModel symbolM,
    {required MSXKlineMarketType coinType}) async {
  // 判断弹窗是否已经显示
  if (_isDialogShowing) {
    return;
  }
  try {
    final res = await _validIsOpenFutures(context, symbolM, coinType: coinType);
    _isDialogShowing = false;
    return res;
  } catch (e) {
    _isDialogShowing = false;
  }
}

// 跟踪当前弹窗是否已显示
// bool _isOpenFuturesDialogShowing = false;

// 校验是否离开合约页面
bool _isFuturePage() {
  final index = kGlobalRef.read(appNavIndexProvider);
  return index == 3;
}

// 校验是否开通合约
Future _validIsOpenFutures(BuildContext context, MSXFuturesSymbolModel symbolM,
    {required MSXKlineMarketType coinType}) async {
  // 判断网络
  final connectivityResult = await Connectivity().checkConnectivity();
  if (connectivityResult == ConnectivityResult.none) {
    return;
  }
  // 未登录
  if (MSXUserInfoManager().isLogin() == false) {
    return;
  }
  _isDialogShowing = true;

  final apiServer = MSXFuturesRepository(
      type: coinType.isDemoFutures()
          ? MSXKlineMarketType.simUType
          : MSXKlineMarketType.uType);
  final isOpen = await apiServer.isOpenFutures();
  // 判断是否在合约页面
  if (_isFuturePage() == false) {
    return;
  }
  // 更新取值
  coinType.setIsOpenFuture(isOpen);
  // XCMToast.warning("开通合约状态$isOpen");
  if (!context.mounted) {
    return;
  }
  // 需求变更, 未开通时只弹开通合约, 不重复显示预测弹窗和创新协议弹窗
  if (!isOpen) {
    await showOpenFuturesAlert(context,
        coinType: coinType, needReadRiskBook: false);
    return;
  }

  // 预测合约
  if (symbolM.isPredict) {
    //  是否已读协议
    if (isOpen) {
      final isread = await apiServer.isReadPredictProtocol();
      if (isread != false) {
        return;
      }
      // 判断是否在合约页面
      if (_isFuturePage() == false) {
        return;
      }
    }
    if (!context.mounted) {
      return;
    }
    showOpenProtocolDialog(
      context: context,
      title: context.l10n().future_forecast_agreedoc_title,
      content: context.l10n().future_forecast_agreedoc,
      checkBtnTitle: context.l10n().futures_forecast_agreedoc_cb_content,
      confirmOnTap: () async {
        apiServer.openPridictFutures().then((value) {
          if (value == true) {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            }
            coinType.setIsOpenFuture(true);
            XCMToast.success(context.l10n().jc_open_futures_success);
          } else {
            XCMToast.error(context.l10n().jc_open_futures_fail);
          }
        });
      },
    );
    return;
  }
}

class MSXFuturesOpenProtocolWidget extends ConsumerStatefulWidget {
  final String? title;
  final String? content;
  final String? checkBtnTitle;
  final VoidCallback? confirmOnTap;
  const MSXFuturesOpenProtocolWidget(
      {super.key,
      this.title,
      this.content,
      this.checkBtnTitle,
      this.confirmOnTap});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      MSX_FuturesOpenProtocolWidgetState();
}

class MSX_FuturesOpenProtocolWidgetState
    extends ConsumerState<MSXFuturesOpenProtocolWidget> {
  bool _isCheckSelected = false;
  // bool _isCheckOpen = false;
  bool get _isSelectAll {
    return _isCheckSelected;
    // if (ref.read(openFutureProvider).isOpen == true) {
    //   return _isCheckSelected;
    // }
    // return _isCheckSelected && _isCheckOpen;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      // decoration: BoxDecoration(
      //     color: context.cvColors().bgFirst, borderRadius: BorderRadius.vertical(top: Radius.circular(10))),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _topWidget(),
          Container(height: 6),
          _contentLabel(),
          _checkButtons(),
          _configmButton(),
        ],
      ),
    );
  }

  Widget _checkButtons() {
    return Container(
      alignment: Alignment.centerLeft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MSXCheckbox(
            value: _isCheckSelected,
            title: widget.checkBtnTitle,
            textStyle: context.h5().copyWith(
                color: context.cvColors().textSecond, height: 16 / 11),
            onChanged: (value) {
              /// ---------- 点击了 不再提示 ----------
              setState(() {
                _isCheckSelected = !_isCheckSelected;
              });
            },
          ),
          // Visibility(
          //   visible: ref.read(openFutureProvider).isOpen != true,
          //   child: MSXCheckbox(
          //     value: _isCheckOpen,
          //     title: context.l10n().jc_open_futures,
          //     textStyle: context
          //         .h5()
          //         .copyWith(color: context.cvColors().textSecond),
          //     onChanged: (value) {
          //       /// ---------- 点击了 不再提示 ----------
          //       setState(() {
          //         _isCheckOpen = !_isCheckOpen;
          //       });
          //     },
          //   ),
          // ),
        ],
      ),
    );
  }

  Widget _configmButton() {
    final bgColor =
        _isSelectAll ? context.cvColors().main : context.cvColors().mainA20;
    return InkWell(
      onTap: () {
        if (!_isSelectAll) {
          return;
        }
        if (widget.confirmOnTap != null) {
          widget.confirmOnTap!();
        }
      },
      child: Container(
        height: 40,
        margin: const EdgeInsets.fromLTRB(0, 16, 0, 16),
        decoration: BoxDecoration(
            color: bgColor, borderRadius: BorderRadius.circular(8)),
        child: Center(
          child: Text(
            context.l10n().confirm,
            style: context.h2().copyWith(color: context.cvColors().black),
          ),
        ),
      ),
    );
  }

  Widget _contentLabel() {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      constraints:
          BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.5),
      child: MediaQuery.removePadding(
        context: context,
        removeTop: true,
        child: ListView(
          // physics: const ClampingScrollPhysics(),
          shrinkWrap: true,
          children: [
            Text(
              widget.content ?? "--",
              style: context.h5(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _topWidget() {
    return Row(
      children: [
        Expanded(
            child: Text(
          widget.title ?? "--",
          style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: context.cvColors().textFirst),
        )),
        InkWell(
          onTap: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            }
          },
          child: Padding(
            padding: const EdgeInsets.all(5.0),
            child: Image.asset(
                width: 20,
                height: 20,
                context.asset(MsximageAsset.assetWebpMsxIconsSearchCleanIcon)),
          ),
        )
      ],
    );
  }
}
