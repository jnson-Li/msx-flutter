import 'dart:async';

import 'package:dartx/dartx.dart';
import 'package:easy_rich_text/easy_rich_text.dart';
import 'package:flutter/gestures.dart';
import 'package:msx/msx_apis/msx_common/msx_common_repository.dart';
import 'package:msx/msx_apis/msx_wallest/msx_withdraw_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_funding_history_orders.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_withdraw_balance_source.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_events_track/msx_events_constant.dart';
import 'package:msx/msx_events_track/msx_events_track_util.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_wallets/msx_models/msx_wallets_withdraw_model.dart';
import 'package:msx/msx_wallets/msx_wallets_const.dart';
import 'package:msx/msx_wallets/msx_wallets_show_freeze_page.dart';
import 'package:msx/msx_wallets/msx_wallets_withdraw_inner.dart';
import 'package:msx/msx_wallets/msx_wallets_withdraw_outter.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXWalletsWithdrawMain extends ConsumerStatefulWidget {
  final String coin;
  final String withdrawType;

  /// 可选：注入币种配置加载，单测用 Completer 挂起以断言首屏 loading，不发真实请求。
  final Future<MSXCurrencyConfig?> Function(String coin)? currencyConfigLoader;

  const MSXWalletsWithdrawMain({
    super.key,
    required this.coin,
    required this.withdrawType,
    this.currencyConfigLoader,
  });

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_WalletsWithdrawMain();
  }
}

class MSX_WalletsWithdrawMain extends ConsumerState<MSXWalletsWithdrawMain>
    with WidgetsBindingObserver {
  int selectIndex = 0;

  MSXRiskFreezeTotal? risk;

  MSXCurrencyConfig? currency;

  late StreamSubscription showFreezeErrorEvent;

  String? withdrawCloseReason;

  /// 币种配置是否已返回（成功或失败）。
  bool _configLoaded = false;

  @override
  Widget build(BuildContext context) {
    String coin =
        MSXWithdrawBalanceSource.withdrawTitleCoin(widget.coin, currency);
    final bodyType = MSXWithdrawBalanceSource.withdrawMainBody(
        configLoaded: _configLoaded, config: currency);

    return Scaffold(
        backgroundColor: context.cvColors().bgFirst,
        appBar: MSXJCAppBar(
          title: '${context.l10n().wallet_withdrawal} $coin',
          actions: [
            InkWell(
                onTap: () {
                  pushNewFundingHistory(
                    context,
                    initialTab: MSXFundingHistoryTab.withdraw,
                  );
                },
                child: context.walletOrderHistoryImage()),
          ],
        ),
        body: _getBody(bodyType));
  }

  /// 配置返回前显示加载；暂停提现显示暂停页；否则显示冻结提示和链上/内部提现表单。
  Widget _getBody(MSXWithdrawMainBody bodyType) {
    switch (bodyType) {
      case MSXWithdrawMainBody.loading:
        return _getLoadingWidget();
      case MSXWithdrawMainBody.suspended:
        return getSuspendWidget();
      case MSXWithdrawMainBody.form:
        return Column(
          children: [
            getFreezeTopView(),
            Expanded(
                child: selectIndex == 0 || selectIndex == 3
                    ? MSXWalletsWithdrawOutter(
                        coin: widget.coin,
                        type: selectIndex,
                      )
                    : MSXWalletsWithdrawInner(
                        coin: widget.coin,
                      ))
          ],
        );
    }
  }

  /// 配置返回前的整页加载：与全局/资金记录同源的 Logo 描边动画。
  Widget _getLoadingWidget() {
    return const Center(child: MSXLogoLoadingIndicator());
  }

  getWithdrawCloseReason() {
    MSXCommonRepository()
        .getTranslate(currency?.withdrawCloseReason ?? '')
        .then((value) {
      setState(() {
        withdrawCloseReason = value;
      });
    });
  }

  Widget getSuspendWidget() {
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16),
      child: Center(
        // color: context.cvColors().red,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            SvgPicture.asset(context
                .asset(MsximageAsset.assetSvgMsxWalletsWithdrawSuspend)),
            const SizedBox(
              height: 20,
            ),
            Text(
              context.l10n().wallet_pause_withdrawals,
              style: context.h3(),
            ),
            const SizedBox(
              height: 26,
            ),
            Text(
              withdrawCloseReason ?? '',
              style: context.h4(),
            ),
            const SizedBox(
              height: 200,
            ),
          ],
        ),
      ),
    );
  }

  showFreezeDetail() {
    showJCSafeModalBottomSheet(
        context,
        context.l10n().withdraw_unlocked_see_detail,
        MSXWalletShowFreezePage(
          risk: risk!,
          type: MSXWalletShowFreezeType.withdraw,
        ),
        null);
  }

  Widget getFreezeTopView() {
    if (risk == null) {
      return const SizedBox();
    } else if (risk!.details?.isEmpty ?? true) {
      return const SizedBox();
    } else {
      String searchString =
          risk?.toUsdtTotalAmountView?.toDecimalString() ?? '';
      String originalString =
          context.l10n().withdrawal_unlocked_remind.format([searchString]);

      return InkWell(
        onTap: () {
          showFreezeDetail();
        },
        child: Container(
          color: context.cvColors().mainA10,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Row(
                  children: [
                    SvgPicture.asset(
                      MsximageAsset.assetSvgMsxIconsMainAlert,
                    ),
                    const SizedBox(
                      width: 6,
                    ),
                    Expanded(
                      child: EasyRichText(originalString,
                          patternList: [
                            EasyRichTextPattern(
                                targetString: searchString,
                                recognizer: TapGestureRecognizer()
                                  ..onTap = () {},
                                style: context.h4().copyWith(
                                      color: context.cvColors().main,
                                    ))
                          ],
                          defaultStyle: context.h4().copyWith(
                                color: context.cvColors().textFirst,
                              )),
                    )
                  ],
                ),
              ),
              SvgPicture.asset(context.asset(
                  MsximageAsset.assetSvgMsxWalletsFreezeToRightArrow))
            ],
          ),
        ),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    selectIndex = widget.withdrawType.toInt();
    print("当前进入的类型$selectIndex");
    _loadCurrencyConfig();
    MSXEventsTrackUtil.track(eventWithdrawPageView);
    showFreezeErrorEvent = eventBus.on<String>().listen((event) {
      if (event != showFreezeError ||
          risk == null ||
          (risk?.details?.isEmpty ?? true)) {
        return;
      }
      String value = context
          .l10n()
          .withdraw_009_desc
          .format([risk!.toUsdtTotalAmountView?.toDecimalString() ?? '']);
      showBasicDialog(
          context: context,
          content: value,
          negativeText: context.l10n().view_more,
          positiveText: context.l10n().ok,
          negativeOnPressed: () {
            context.pop();
            showFreezeDetail();
          },
          title: context.l10n().jc_reminder);
    });
  }

  /// 币种配置按 USDT/RWA 分流读取（USDT 普通配置，RWA 代币 assetType=1 配置）。
  /// 返回后再决定暂停页或表单：暂停时拉关闭原因；可提现时拉冻结总额、风控限制和下线提示。
  /// 查询失败只记日志，按非暂停处理，由后端提现接口兜底。
  Future<void> _loadCurrencyConfig() async {
    MSXCurrencyConfig? config;
    try {
      final loader = widget.currencyConfigLoader ??
          MSXWalletRepository().getAllWithdrawCurrencyConfig;
      config = await loader(widget.coin);
    } catch (e) {
      logger.e('withdraw main load currency config failed, '
          'coin: ${widget.coin}, error: ${e.runtimeType}');
    }
    if (!mounted) {
      return;
    }
    setState(() {
      currency = config;
      _configLoaded = true;
    });
    if (config?.withdrawStatus == 0) {
      getWithdrawCloseReason();
      return;
    }
    if (config?.withdrawStatus == 1) {
      MSXWithdrawRepository().riskTotal().then((value) {
        if (!mounted) {
          return;
        }
        setState(() {
          risk = value;
        });
      });
    }
    // 暂不展示下架资产提示，仅保留 withdrawStatus 暂停拦截；恢复时改回 isListing == 0。
    // _checkRiskLimitAndOffline(config?.isListing == 0);
    _checkRiskLimitAndOffline(false);
  }

  /// 有风控限制时弹限制说明；否则下线资产弹下线提示。
  void _checkRiskLimitAndOffline(bool isOffline) {
    MSXWithdrawRepository().riskLimit(1).then((value) {
      if (!mounted) {
        return;
      }
      if (value?.safeBusinessType != null) {
        alertLimti(value);
        return;
      }
      if (!isOffline) {
        return;
      }
      showBasicDialog(
        context: context,
        positiveText: context.l10n().confirm,
        positiveOnPressed: () {
          context.pop();
        },
        customContent: StatefulBuilder(
          builder: (context, setState) {
            return Column(
              children: [
                SvgPicture.asset(
                  width: 72,
                  height: 72,
                  MsximageAsset.assetSvgMsxIconsMainAlert,
                ),
                const SizedBox(
                  height: 20,
                ),
                Text(context.l10n().wallet_offline_assets_coin_tips,
                    style: context.h3().copyWith(
                          fontWeight: MSXFontWeightXT.medium,
                        )),
              ],
            );
          },
        ),
      );
    });
  }

  alertLimti(MSXRiskLimitModel? limit) {
    if (limit == null || limit.safeBusinessType == null) {
      return;
    }
    int safeBusinessType = limit.safeBusinessType?.toInt() ?? 0;
    String safeBusinessTypeString = '';

    switch (safeBusinessType) {
      case 1:
        safeBusinessTypeString = context.l10n().user_login_pwd;
        break;
      case 3:
        safeBusinessTypeString = context.l10n().wallet_withdraw_phone_number;
        break;
      case 4:
        safeBusinessTypeString = context.l10n().google_code;
        break;
      case 5:
        safeBusinessTypeString = context.l10n().wallet_withdraw_email;
        break;
      default:
    }
    String time = limit.unLockTime?.toString() ?? '';
    String timeString = time.toTimeString(formate: 'yyyy-MM-dd HH:mm');

    String unlockHour = limit.hour?.toString() ?? '';

    showBasicDialog(
        context: context,
        title: context.l10n().suspend_withdraw_coin,
        content: context
            .l10n()
            .suspend_withdraw_coin_desc
            .format([safeBusinessTypeString, unlockHour, timeString]),
        positiveText: context.l10n().confirm);
  }

  @override
  void dispose() {
    showFreezeErrorEvent.cancel();
    super.dispose();
  }
}
