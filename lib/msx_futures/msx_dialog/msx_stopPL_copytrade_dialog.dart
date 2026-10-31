// ignore_for_file: file_names

import 'package:dartx/dartx.dart';
import 'package:easy_debounce/easy_throttle.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_uis/msx_futures_sheet_title_widget.dart';

import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_widgets/msx_futures_input_view.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_provider_stopPL_state.dart';
import 'package:msx/msx_futures/msx_dialog/msx_stopPL_settings_form_widget.dart';

/// 跟单止盈止损的弹窗
void showCopyTradeStopPLDialog({
  required BuildContext context,
  required MSXKlineMarketType coinType,
  required MSXFuturesLeaderOrderModel copyTradeM,
  required bool showExtention,
}) {
  void updateStopPlState() {
    var s = MSXFuturesStopPLState.init();
    final m = copyTradeM;
    if (m.triggerPriceType.isNullOrEmpty) {
      if (m.triggerPriceType == '0') {
        s.priceType = MSXJCCoinSelectedPrice.NEW;
      } else if (m.triggerPriceType == '1') {
        s.priceType = MSXJCCoinSelectedPrice.MARK;
      } else if (m.triggerPriceType == '2') {
        s.priceType = MSXJCCoinSelectedPrice.INDEX;
      } else {
        final priceType =
            MSXJCCoinSelectedPrice.fromType(m.triggerPriceType) ?? MSXJCCoinSelectedPrice.NEW;
        s.priceType = priceType;
      }
    }
    if (m.triggerProfitPrice > 0) {
      s.pTriggerPrice = m.triggerProfitPrice.toString();
    }
    if (m.triggerStopPrice > 0) {
      s.lTriggerPrice = m.triggerStopPrice.toString();
    }
    const tabType = MSXFuturesStopPLSettingsTabType.copyTrade;
    kGlobalRef
        .read(stopPLProvider(coinType: coinType, stopPLType: tabType).notifier)
        .update((state) => s);
  }

  updateStopPlState();
  showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      useSafeArea: false,
      enableDrag: true,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height - 100),
      // ignore: deprecated_member_use
      builder: (context) => AnimatedPadding(
            // padding: MediaQuery.of(context).viewInsets,
            padding: EdgeInsets.only(
                // top: kJCScreenUtil.statusBarHeight,
                bottom: MediaQuery.of(context).viewInsets.bottom > 0
                    ? (MediaQuery.of(context).viewInsets.bottom + kKeyboardToolsHeight)
                    : MediaQuery.of(context).viewInsets.bottom),
            // 我们可以根据这个获取需要的padding，解决showModalBottomSheet被软键盘遮盖问题
            duration: const Duration(milliseconds: 100),
            child: MSX_FuturesStopPLCopyTradeDialog(
              coinType: coinType,
              copyTradeM: copyTradeM,
              showExtention: showExtention,
            ),
          ));
  // builder: (context) {
  //   return MSX_FuturesStopPLCopyTradeDialog(coinType: coinType, copyTradeM: copyTradeM);
  // });
}

class MSX_FuturesStopPLCopyTradeDialog extends ConsumerStatefulWidget {
  final MSXKlineMarketType coinType;
  final MSXFuturesLeaderOrderModel copyTradeM;
  final bool showExtention;
  const MSX_FuturesStopPLCopyTradeDialog(
      {required this.coinType, required this.copyTradeM, required this.showExtention});
  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSX_FuturesStopPLCopyTradeDialogState();
}

class MSX_FuturesStopPLCopyTradeDialogState extends ConsumerState<MSX_FuturesStopPLCopyTradeDialog>
    with SingleTickerProviderStateMixin {
  late MSXFuturesSymbolModel _symbolM;
  final _isEnableConfirmProvider = StateProvider((ref) => false);
  MSXKlineMarketType get _coinType => widget.coinType;

  @override
  Widget build(BuildContext context) {
    String singleShowName = _symbolM.singleShowName(context);
    MSXLongShortDirection direction =
        MSXLongShortDirection.fromSting(widget.copyTradeM.positionSide) ?? MSXLongShortDirection.LONG;
    final lever = widget.copyTradeM.openLeverage.toString();
    String leverTypeText = widget.copyTradeM.positionType == "ISOLATED"
        ? context.l10n().futures_isolated
        : context.l10n().full_warehouse;
    leverTypeText = "$leverTypeText ${lever}X";

    return GestureDetector(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: SingleChildScrollView(
        child: Container(
          // constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.65),
          padding: const EdgeInsets.fromLTRB(0, 0, 0, 20),
          decoration: BoxDecoration(
              color: context.cvColors().bgFirst,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(8))),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                child: MSXJCFuturesSheetTitleWidget(
                  coinType: _coinType,
                  title: context.l10n().futures_set_profit_loss,
                  singleShowName: singleShowName,
                  direction: direction,
                  leverTypeText: leverTypeText,
                  showExtention: widget.showExtention,
                ),
              ),
              _headerWidget(),
              const MSXCommonDividerLine(),
              MSXFuturesStopPLSettingsFormWidget(
                coinType: _coinType,
                tabType: MSXFuturesStopPLSettingsTabType.copyTrade,
                positionM: widget.copyTradeM.toPostionModel(),
                isEnableConfirmBlock: (value) {
                  Future(() => ref.read(_isEnableConfirmProvider.notifier).state = value);
                },
              ),
              Consumer(
                builder: (context, ref, child) {
                  final isEnableConfirm = ref.watch(_isEnableConfirmProvider);
                  return InkWell(
                    onTap: () {
                      if (isEnableConfirm) {
                        EasyThrottle.throttle(
                            "copy-trade-stopPL", const Duration(milliseconds: 500), () {
                          _fetchCreate();
                        });
                      } else {
                        eventBus.fire(MSXFuturesStopPLConfirmEvent());
                      }
                    },
                    child: Container(
                      height: 48,
                      margin: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                          color: context.cvColors().bgInversePrimary,
                          borderRadius: BorderRadius.circular(24)),
                      child: Center(
                        child: Text(
                          context.l10n().confirm,
                          style: context
                              .font15()
                              .copyWith(color: context.cvColors().textInverseMain),
                        ),
                      ),
                    ),
                  );
                },
              )
            ],
          ),
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _symbolM =
        MSXFuturesDataCenter.getSymbolModel(coinType: _coinType, symbol: widget.copyTradeM.symbolName);
  }

  /// 更新跟单止盈止损委托
  void _fetchCreate() {
    final state = ref.read(
        stopPLProvider(coinType: _coinType, stopPLType: MSXFuturesStopPLSettingsTabType.copyTrade));
    final isLeader = isLeaderFromleaderApplyState();
    final m = widget.copyTradeM;
    var pTriggerPrice = state.pTriggerPrice;
    var lTriggerPrice = state.lTriggerPrice;

    MSXFuturesRepository(type: _coinType)
        .updateCopyTradeStopPL(
      isLeader: isLeader,
      trackNo: m.trackNo.toString(),
      triggerPriceType: state.priceType.triggerPriceType,
      triggerProfitPrice: pTriggerPrice,
      triggerStopPrice: lTriggerPrice,
    )
        .then((value) {
      if (mounted) {
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
        XCMToast.success(context.l10n().jc_operation_successful);
      }
      // 刷新数据
      Future.delayed(const Duration(milliseconds: 500)).then((_) {
        refreshFuturesCopyTradeProvider();
      });
    });
  }

  Widget _headerWidget() {
    // 按持仓币对读取盘口同源最新价，并订阅最近成交变化。
    final latestPrice = ref.watch(futuresStateProvider(type: _coinType)
        .select((v) => v.latestTradeOrTickerPriceFor(_symbolM.symbol)));
    final markPriceM = ref.watch(
        futuresStateProvider(type: _coinType).select((v) => v.allMarkPriceMap))[_symbolM.symbol];
    final entryPrice =
        widget.copyTradeM.entryPrice.decimal.formatString(digits: _symbolM.pricePrecision);
    final entryPriceText = "$entryPrice ${_symbolM.priceUnit}";
    final digits = _symbolM.pricePrecision;
    final newestPrice = latestPrice.isEmpty ? '--' : latestPrice.decimal.formatString(digits: digits);
    final markPrice = markPriceM?.p.decimal.formatString(digits: digits);
    final newestPriceText = "$newestPrice ${_symbolM.priceUnit}";
    final markPriceText = "$markPrice ${_symbolM.priceUnit}";
    final lTextStyle = context.font12().copyWith(color: context.cvColors().textThird);
    final rTextStyle = context.font14().copyWith(color: context.cvColors().textSecond);
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      child: Column(
        children: [
          SizedBox(
            height: 30,
            child: Row(
              children: [
                Text(context.l10n().futures_entry_price, style: lTextStyle),
                const Spacer(),
                Text(entryPriceText, style: rTextStyle),
              ],
            ),
          ),
          SizedBox(
            height: 30,
            child: Row(
              children: [
                Text(context.l10n().futures_mark_price, style: lTextStyle),
                const Spacer(),
                Text(markPriceText, style: rTextStyle),
              ],
            ),
          ),
          SizedBox(
            height: 30,
            child: Row(
              children: [
                Text(context.l10n().jc_last_price, style: lTextStyle),
                const Spacer(),
                Text(newestPriceText, style: rTextStyle),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
