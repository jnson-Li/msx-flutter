import 'package:dartx/dartx.dart';
import 'package:easy_rich_text/easy_rich_text.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_dialog/msx_futures_open_dialog.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_loading.dart';

import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';

//领取模拟金弹框
showSimulatorBounesAlert(BuildContext context, MSXKlineMarketType coinType) {
  if (coinType.isOpenFuture != true) {
    checkIsOpenFutures(checkLogin: true, isShowOpenDialog: true);
    return;
  }

  showJCSafeModalBottomSheet(
      context,
      // context.l10n().futures_contract_receive_bonus,
      "",
      MSXJCFuturesGetSimBonusDialog(coinType),
      null);
}

class MSXJCFuturesGetSimBonusDialog extends ConsumerStatefulWidget {
  final MSXKlineMarketType coinType;
  const MSXJCFuturesGetSimBonusDialog(this.coinType, {super.key});
  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCFuturesGetSimBonusDialog();
  }
}

/*
 /// 请求所有余额
  void _fetchUserBalance() {
    _apiServer!.allBanlanceList().then((value) {
      _stateNotifier.updateBalanceModelList(value);
    });
  }
*/
class MSX_JCFuturesGetSimBonusDialog
    extends ConsumerState<MSXJCFuturesGetSimBonusDialog> {
  //
  MSXFuturesState get _futuresState {
    return ref.read(futuresStateProvider(type: widget.coinType));
  }

  MSXFuturesSateNotifier get _stateNotifier {
    return ref.read(futuresStateProvider(type: widget.coinType).notifier);
  }

  MSXFuturesRepository get _apiServer {
    return MSXFuturesRepository(type: widget.coinType);
  }

  @override
  Widget build(BuildContext context) {
    final symbolM = ref.read(futuresStateProvider(type: widget.coinType)
        .select((value) => value.symbolM));
    final bonusCongList = ref.read(futuresStateProvider(type: widget.coinType)
        .select((value) => value.bonusCongList));
    final balanceM = MSXFuturesDataCenter.getUserBalance(coinType: widget.coinType, coin: symbolM.buySymble.toLowerCase());
    final availableBalance = MSXUserInfoManager().isLogin() ? (balanceM?.availableBalance ?? "") : "--";
    final unit =
        widget.coinType.isUBased ? symbolM.quoteCoin : symbolM.baseCoin;
    final currentConfig = bonusCongList.firstOrNullWhere(
        (element) => element.coin.toLowerCase() == unit.toLowerCase());

    int maxPresion = 8;
    if (widget.coinType == MSXKlineMarketType.simUType) {
      maxPresion = symbolM.quoteCoinDisplayPrecision;
    } else {
      maxPresion = symbolM.baseCoinDisplayPrecision;
    }
    final balanceText =
        "${availableBalance.toDecimalString(scale: maxPresion)} ${unit.toUpperCase()}";
    final configBalance =
        "${(currentConfig?.amount ?? "0").toDecimalString(scale: maxPresion) ?? ''} ${currentConfig?.coin.toUpperCase() ?? ""}";

    bool canGet = true;
    Decimal balanceDecimal = Decimal.tryParse(availableBalance) ?? Decimal.zero;
    Decimal configDecimal =
        Decimal.tryParse(currentConfig?.amount ?? "0") ?? Decimal.zero;
    if (balanceDecimal >= configDecimal) {
      canGet = false;
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 26, 20, 12 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            // context.l10n().wallet_transfrom_coin,
            context.l10n().futures_contract_receive_bonus,
            style: context.font14().copyWith(
                  color: context.cvColors().textFirst,
                  height: 20 / 14,
                ),
          ),
          const SizedBox(
            height: 4,
          ),
          // Container(
          //   height: 46,
          //   decoration: BoxDecoration(
          //       color: context.cvColors().bgSecond,
          //       borderRadius: BorderRadius.circular(8)),
          //   child: Row(
          //     crossAxisAlignment: CrossAxisAlignment.center,
          //     children: [
          //       const SizedBox(
          //         width: 16,
          //       ),
          //       Text(
          //         configBalance,
          //         style: context.h7(),
          //       ),
          //       const SizedBox(
          //         width: 6,
          //       ),
          //     ],
          //   ),
          // ),
          Text(
            configBalance,
            style: context.font30().copyWith(
                  fontWeight: FontWeight.w700,
                  height: 40 / 30,
                ),
          ),
          const SizedBox(
            height: 12,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${context.l10n().futures_account_balance} ',
                style: context.font14().copyWith(
                      color: context.cvColors().textSecond,
                      height: 20 / 14,
                    ),
              ),
              // Spacer(),
              Text(
                balanceText,
                style: context.font14().copyWith(
                    color: context.cvColors().textSecond),
              ),
            ],
          ),
          const SizedBox(
            height: 28,
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            decoration: BoxDecoration(
              color: context.cvColors().bgThird,
              borderRadius: BorderRadius.circular(8),
            ),
            child: EasyRichText(
              context.l10n().futures_get_bonus_tips.format([configBalance]),
              defaultStyle: context.font12().copyWith(
                    color: context.cvColors().textFirst,
                    height: 20 / 12,
                  ),
              //   patternList: [
              //     EasyRichTextPattern(
              //       targetString: configBalance,
              //       style: context
              //           .font12()
              //           .copyWith(color: context.cvColors().textFirst),
              //     )
              //   ],
            ),
          ),
          const SizedBox(
            height: 24,
          ),
          InkWell(
            onTap: () {
              if (!canGet) {
                return;
              }
              _contractReceiveBonus();
            },
            child: Opacity(
              opacity: 1,
              child: Container(
                height: 48,
                decoration: BoxDecoration(
                    color: canGet
                        ? context.cvColors().main
                        : context.cvColors().buttonDisabledColor,
                    borderRadius: BorderRadius.circular(100)),
                child: Center(
                    child: Text(context.l10n().jc_receive,
                        style: context.font15().copyWith(
                            color: context.cvColors().textWhite,
                            fontWeight: MSXFontWeightXT.w500))),
              ),
            ),
          )
        ],
      ),
    );
  }

  /// 领取模拟金
  void _contractReceiveBonus() {
    // 是否已开通合约
    if (widget.coinType.isOpenFuture != true) {
      validIsOpenFutures(context, _futuresState.symbolM,
          coinType: widget.coinType);
      return;
    }
    _claimSimulationBonus();
  }

  /// 领取模拟奖励网络请求
  void _claimSimulationBonus() {
    MSXLoading.show();
    String symbol = "USDT";
    if (widget.coinType == MSXKlineMarketType.simUType) {
      symbol = "USDT";
    } else {
      symbol = ref
          .read(futuresStateProvider(type: widget.coinType))
          .symbolM
          .buySymble;
    }
    MSXFuturesRepository(type: widget.coinType)
        .balanceMockReceive(symbol: symbol)
        .then((value) {
      MSXLoading.dismiss();
      if (value != null && value) {
        XCMToast.success(context.l10n().jc_claim_successfully);
      }
      _fetchUserBalance();
      //
    });
  }

  /// 请求所有余额
  void _fetchUserBalance() {
    _apiServer.allBanlanceList().then((value) {
      _stateNotifier.updateBalanceModelList(value);
      context.popHybrid();
    });
  }
}
