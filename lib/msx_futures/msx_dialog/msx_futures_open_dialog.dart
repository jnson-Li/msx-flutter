import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_account_repository.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_common/msx_provider/msx_app_provider.dart';
import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_singleton.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_alert_bottom_sheet.dart';
import 'package:msx/msx_futures/msx_dialog/msx_open_futures_account_dialog.dart';
import 'package:msx/msx_futures/msx_dialog/msx_rwa_futures_open_account_widget.dart';
import 'package:msx/msx_futures/msx_services/msx_rwa_futures_account_access.dart';
import 'package:msx/msx_futures/msx_services/msx_futures_account_startup_policy.dart';

export 'package:msx/msx_futures/msx_dialog/msx_rwa_futures_open_account_widget.dart';

bool hasOpen = false;
final _accountValidationGate = MSXFuturesAccountValidationGate();
bool _isEnsuringRwaAccount = false;

/// 合约开通相关弹窗
//* 非合约页面校验是否开通合约, 默认检查是否登录
Future<bool> checkIsOpenFutures({
  bool checkLogin = true,
  bool isShowOpenDialog = true,
  BuildContext? context,
  MSXFuturesAccountRepository? accountRepository,
  VoidCallback? onBeforeOpenDialog,
}) async {
  // 判断是否登录
  if (checkLogin && MSXUserInfoManager().isLogin() == false) {
    pushToLogin();
    return false;
  }
  if (hasOpen) {
    return true;
  }
  final entryContext =
      context ?? getNavigatorContext ?? Global.navigatorKey.currentContext;
  // 与旧 isOpenFutures 使用相同 account/info 接口和状态解析；改用账户仓库，
  // 让查询和后续开户共享会话快照，拒绝退出或换账号后的旧响应。
  final account = accountRepository ??
      MSXFuturesAccountRepository(MSXKlineMarketType.uType);
  bool? isOpen;
  try {
    isOpen = await account.isOpen();
  } catch (error) {
    logger.w('Futures auxiliary account status failed: error=${error.runtimeType}');
    if (account.isCurrentSession && entryContext != null && entryContext.mounted) {
      _showAuxiliaryAccountStatusFailure(entryContext);
    }
    return false;
  }
  if (!account.isCurrentSession ||
      (entryContext != null && !entryContext.mounted)) {
    return false;
  }
  if (isOpen == null) {
    _showAuxiliaryAccountStatusFailure(entryContext);
    return false;
  }
  hasOpen = isOpen;
  if (!isOpen &&
      isShowOpenDialog &&
      entryContext != null &&
      entryContext.mounted) {
    if (onBeforeOpenDialog == null) MSXLoading.dismiss();
    final opening = showOpenFuturesAlert(
      entryContext,
      coinType: MSXKlineMarketType.uType,
      fromFuturesPage: false,
      accountRepository: account,
      onBeforeShow: onBeforeOpenDialog,
    );
    if (onBeforeOpenDialog != null) await opening;
  }
  return isOpen;
}

// 辅助入口不限制交易 Tab；仍只在发起页面有效且处于当前路由时提示。
void _showAuxiliaryAccountStatusFailure(BuildContext? context) {
  if (context == null ||
      !context.mounted ||
      ModalRoute.of(context)?.isCurrent == false) {
    return;
  }
  XCMToast.error(context.l10n().futures_account_status_unavailable);
}

/// 推荐给业务调用方的入口：统一登录、查询开通状态和弹出开户表单。
/// true 表示当前会话已开通；未登录时进入统一登录页并返回 false，登录后可重试。
/// 取消、失败、重复触发或页面销毁返回 false；needReadRiskBook 仅控制开户确认步骤。
Future<bool> ensureRwaFuturesAccount(
  BuildContext context, {
  bool needReadRiskBook = false,
  MSXFuturesAccountRepository? accountRepository,
  Future<bool?> Function(MSXFuturesAccountRepository)? loadAccountStatus,
  VoidCallback? onBeforeOpenDialog,
}) async {
  if (!context.mounted || _isEnsuringRwaAccount) return false;
  _isEnsuringRwaAccount = true;
  try {
    final account = accountRepository ??
        MSXFuturesAccountRepository(MSXKlineMarketType.rwaFutures);
    return await MSXRwaFuturesAccountAccess(
      currentAccount: MSXFuturesAccountRepository.currentAccount,
      isActive: () => context.mounted,
      requestLogin: pushToLogin,
      loadIsOpen: () => loadAccountStatus?.call(account) ?? account.isOpen(),
      showOpening: () async {
        var opened = false;
        await showOpenRwaFuturesAlert(
          context,
          needReadRiskBook: needReadRiskBook,
          accountRepository: account,
          onBeforeShow: onBeforeOpenDialog,
          onOpened: () => opened = true,
        );
        return opened;
      },
      updateOpenState: MSXKlineMarketType.rwaFutures.setIsOpenFuture,
      onStatusUnavailable: (error) {
        if (error != null) {
          logger.w('RWA auxiliary account status failed: error=${error.runtimeType}');
        }
        _showAuxiliaryAccountStatusFailure(context);
      },
      onError: (error) {
        logger.w('RWA account access failed: error=${error.runtimeType}');
        if (context.mounted) XCMToast.error(context.l10n().jc_open_futures_fail);
      },
    ).ensure();
  } finally {
    _isEnsuringRwaAccount = false;
  }
}

/// RWA 底层展示入口：调用方需先完成统一登录鉴权；不限制所在业务页面。
/// 成功回调在弹窗关闭后执行，调用方可安全刷新数据或导航；取消/失败不触发。
Future<void> showOpenRwaFuturesAlert(
  BuildContext context, {
  bool needReadRiskBook = false,
  MSXFuturesAccountRepository? accountRepository,
  VoidCallback? onOpened,
  VoidCallback? onBeforeShow,
}) async {
  if (!context.mounted) return;
  var opened = false;
  await showOpenFuturesAlert(
    context,
    coinType: MSXKlineMarketType.rwaFutures,
    accountRepository: accountRepository,
    needReadRiskBook: needReadRiskBook,
    fromFuturesPage: false,
    onBeforeShow: onBeforeShow,
    onOpened: () => opened = true,
  );
  if (opened && context.mounted) onOpened?.call();
}

/// 弹窗开通合约，RWA 固定使用独立组件，地区与开户请求仍复用同一市场账户。
Future showOpenFuturesAlert(
  BuildContext context, {
  required MSXKlineMarketType coinType,
  bool? needReadRiskBook,
  bool fromFuturesPage = true,
  VoidCallback? onOpened,
  MSXFuturesAccountRepository? accountRepository,
  VoidCallback? onBeforeShow,
}) async {
  // 地区查询只控制邀请码展示，空响应按无需邀请码继续；最终开户权限由提交接口校验。
  // 请求失败或登录会话已失效时，仍按对应市场的异常处理规则中止或降级。
  final account = accountRepository ?? MSXFuturesAccountRepository(coinType);
  bool? needAuthCode;
  try {
    needAuthCode = await account.checkRegion();
  } catch (error) {
    logger.w('Futures account region failed: market=${coinType.name}, error=${error.runtimeType}');
    if (context.mounted && account.isCurrentSession) {
      XCMToast.error(context.l10n().jc_open_futures_fail);
    }
    return;
  }
  // 判断是否在合约页面
  if (fromFuturesPage && _isFuturePage(coinType) == false) {
    return;
  }
  if (!context.mounted || !account.isCurrentSession) {
    return;
  }
  onBeforeShow?.call();
  await showCustomBottomSheet(
    context,
    title: '',
    isShowCancel: false,
    isShowConfirm: false,
    customWidgets: [
      if (coinType == MSXKlineMarketType.rwaFutures)
        MSXRwaFuturesOpenAccountWidget(
          needAuthCode: needAuthCode == true,
          needReadRiskBook: needReadRiskBook == true,
          onOpened: onOpened,
        )
      else
        MSXOpenFuturesAccountDialog(
          coinType: coinType,
          needAuthCode: needAuthCode,
          needReadRiskBook: needReadRiskBook,
          onTapOpen: onOpened,
        ),
    ],
  );
  // 底部表单可通过遮罩、下滑和返回关闭；统一在关闭后抑制当前停留期间的自动重弹。
  // 开户成功或已切换账号时不写入拒绝状态，用户明确再次进入 Tab 时再重置。
  if (account.isCurrentSession && coinType.isOpenFuture != true) {
    coinType.setIsRefuseOpenFuture(true);
  }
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
Future validIsOpenFutures(BuildContext context, MSXFuturesSymbolModel? symbolM,
    {required MSXKlineMarketType coinType,
    bool showStatusFailure = false,
    MSXFuturesAccountRepository? accountRepository}) async {
  // 配置尚未就绪时不提前查账户；交易页在有效配置落地后会补触发本入口。
  if (symbolM == null) return;
  // 自动查询保持安静；主动下单遇到未知状态或查询失败时明确反馈。
  // 回调只服务发起时的页面和账号，避免退出、切账号或离页后弹出旧请求提示。
  final identity = MSXFuturesAccountRepository.currentAccount();
  void notifyStatusFailure() {
    if (showStatusFailure && identity != null && context.mounted &&
        identity == MSXFuturesAccountRepository.currentAccount() && _isFuturePage(coinType)) {
      XCMToast.error(context.l10n().futures_account_status_unavailable);
    }
  }
  try {
    await _accountValidationGate.run(
      market: coinType,
      account: MSXFuturesAccountRepository.currentAccount(),
      isActive: () => context.mounted && _isFuturePage(coinType),
      validate: () async {
        await _validIsOpenFutures(context, symbolM,
            coinType: coinType, accountRepository: accountRepository,
            onStatusUnavailable: notifyStatusFailure);
      },
    );
  } catch (e) {
    logger.w('Futures account validation failed: market=${coinType.name}, error=${e.runtimeType}');
    notifyStatusFailure();
  }
}

// 跟踪当前弹窗是否已显示
// bool _isOpenFuturesDialogShowing = false;

// 校验是否离开合约页面
bool _isFuturePage(MSXKlineMarketType coinType) {
  final index = kGlobalRef.read(appNavIndexProvider);
  final isSelected = coinType == MSXKlineMarketType.rwaFutures
      ? kJCFuturesSingleton.isOnRwaFuturesTradePage
      : kJCFuturesSingleton.isOnFuturesTradePage;
  return index == 2 && isSelected;
}

// 校验是否开通合约
Future _validIsOpenFutures(BuildContext context, MSXFuturesSymbolModel symbolM,
    {required MSXKlineMarketType coinType,
    VoidCallback? onStatusUnavailable,
    MSXFuturesAccountRepository? accountRepository}) async {
  // 判断网络
  final connectivityResult = await Connectivity().checkConnectivity();
  if (connectivityResult.contains(ConnectivityResult.none) || !context.mounted) {
    onStatusUnavailable?.call();
    return;
  }
  // 未登录
  if (MSXUserInfoManager().isLogin() == false) {
    return;
  }
  final account = accountRepository ?? MSXFuturesAccountRepository(coinType);
  final apiServer = MSXFuturesRepository(type: futuresAccountMarket(coinType));
  final previousOpen = coinType.isOpenFuture;
  final isOpen = await account.isOpen();
  // 判断是否在合约页面
  if (!context.mounted || !account.isCurrentSession || _isFuturePage(coinType) == false) {
    return;
  }
  if (isOpen == null) {
    onStatusUnavailable?.call();
    return;
  }
  // 等待查询期间完成开户时，丢弃旧的未开户结果，避免重复弹窗。
  if (!isOpen && previousOpen != true && coinType.isOpenFuture == true) return;
  // 更新取值
  coinType.setIsOpenFuture(isOpen);
  // XCMToast.warning("开通合约状态$isOpen");
  if (!context.mounted) {
    return;
  }
  // 需求变更, 未开通时只弹开通合约, 不重复显示预测弹窗和创新协议弹窗
  if (!isOpen) {
    await showOpenFuturesAlert(context,
        coinType: coinType, needReadRiskBook: false, accountRepository: account);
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
      if (_isFuturePage(coinType) == false) {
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
          if (!context.mounted || !account.isCurrentSession) return;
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

  // 协议确认使用黑白胶囊按钮；未全部勾选时保持禁用，并使用统一灰色禁用态。
  Widget _configmButton() {
    final bgColor =
        _isSelectAll ? context.cvColors().bgInversePrimary : context.cvColors().bgDisable;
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
        height: 48,
        margin: const EdgeInsets.fromLTRB(0, 16, 0, 16),
        decoration: BoxDecoration(
            color: bgColor, borderRadius: BorderRadius.circular(24)),
        child: Center(
          child: Text(
            context.l10n().confirm,
            style: (_isSelectAll
                ? context.cvColors().textInverseMain
                : context.cvColors().textDisable).s16W500,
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

/// 在合约开通检查通过后执行操作。
Future<void> doNextIfFuturesOpened(
  BuildContext context, {
  bool isShowOpenDialog = true,
  required VoidCallback doNext,
}) async {
  if (await checkIsOpenFutures(isShowOpenDialog: isShowOpenDialog)) {
    doNext();
  }
}
