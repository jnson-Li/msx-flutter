import 'dart:async';

import 'package:dartx/dartx.dart';
import 'package:easy_rich_text/easy_rich_text.dart';
import 'package:flutter/gestures.dart';
import 'package:msx/msx_apis/msx_common/msx_common_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_wallest/msx_withdraw_repository.dart';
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
import 'package:msx/msx_spot_funds_history/msx_enum/msx_spot_funds_history_enum.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXWalletsWithdrawMain extends ConsumerStatefulWidget {
  final String coin;
  final String withdrawType;

  const MSXWalletsWithdrawMain(
      {super.key, required this.coin, required this.withdrawType});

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

  @override
  Widget build(BuildContext context) {
    String coin = widget.coin.toUpperCase();
    bool suspend = currency?.withdrawStatus == 0;

    return Scaffold(
        backgroundColor: context.cvColors().bgFirst,
        appBar: MSXJCAppBar(
          title: '${context.l10n().wallet_withdrawal} $coin',
          actions: [
            InkWell(
                onTap: () {
                  pushFundingRecords(context,
                      index: MSXSpotFundsHistoryTag.Withdraw);
                },
                child: context.walletOrderHistoryImage()),
          ],
        ),
        body: suspend
            ? getSuspendWidget()
            : Column(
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
              ));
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
    currency =
        MSXCurrencyConfigRepository().getCurrencyConfig(currency: widget.coin);
    if (currency?.withdrawStatus == 0) {
      getWithdrawCloseReason();
    }
    if (currency?.withdrawStatus == 1) {
      MSXWithdrawRepository().riskTotal().then((value) {
        setState(() {
          risk = value;
        });
      });
    }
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

    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      MSXCurrencyConfig? config =
          MSXCurrencyConfigRepository().getCurrencyConfig(currency: widget.coin);
      if (config?.withdrawStatus == 0) {
        return;
      }
      bool isOffline = config?.isListing == 0;

      MSXWithdrawRepository().riskLimit(1).then((value) {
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
