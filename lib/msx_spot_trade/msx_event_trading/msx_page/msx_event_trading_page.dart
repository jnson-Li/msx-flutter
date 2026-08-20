import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_spot_trade/msx_event_trading/msx_dialog/msx_event_switch_symbol_dialog.dart';
import 'package:msx/msx_spot_trade/msx_event_trading/msx_widget/msx_event_order_widget.dart';
import 'package:msx/msx_spot_trade/msx_event_trading/msx_widget/msx_event_tab_widget.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_text-input-formatter/msx_formatter.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_k_line/msx_widget/msx_mini_k_line_widget.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_spot_trade/msx_track/msx_main_trade_tracker.dart';
import 'package:msx/msx_spot_trade/msx_event_trading/msx_controller/msx_event_trading_controller.dart';
import 'package:msx/msx_spot_trade/msx_event_trading/msx_dialog/msx_event_trading_preferences_setting.dart';
import 'package:msx/msx_spot_trade/msx_event_trading/msx_model/msx_event_currency_model.dart';
import 'package:msx/msx_spot_trade/msx_event_trading/msx_widget/msx_event_payout_ratio_widget.dart';
import 'package:msx/msx_spot_trade/msx_event_trading/msx_widget/msx_event_section_widget.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_spot_trade/msx_event_trading/msx_widget/msx_event_symbol_header_widget.dart';

/// 现货交易主页
class MSXEventTradingPage extends StatefulWidget {
  const MSXEventTradingPage({super.key});

  @override
  State<MSXEventTradingPage> createState() => MSXEventTradingPageState();
}

class MSXEventTradingPageState extends State<MSXEventTradingPage>
    with WidgetsBindingObserver, LifecycleAware, LifecycleMixin {
  late MSXEventTradingController _controller;

  /// 页面可见时间戳
  int? _visibleTimestamp;

  /// 是否已上报加载时长
  bool _hasReportedLoadTime = false;

  @override
  void initState() {
    _controller = Get.put(MSXEventTradingController(context: context));
    WidgetsBinding.instance.addObserver(this);
    super.initState();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    Get.delete<MSXEventTradingController>();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: _getBody(context),
    );
  }

  //直接用这个方法引入现货交易的页面组件
  Widget _getBody(BuildContext context) {
    return Container(
      height: double.infinity,
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
      ),
      child: Column(
        children: [
          const MSXCommonDividerLine(),
          _buildSymbolHeader(context),
          _buildContent(context),
        ],
      ),
    );
  }

  /// 构建交易对头部信息
  Widget _buildSymbolHeader(BuildContext context) {
    return Obx(() {
      final config = _controller.currentSymbolConfig.value;
      return MSXEventSymbolHeaderWidget(
        symbolConfig: config,
        changeSymbolCallBack: () {
          List<MSXEventSymbolData> symbols = _controller.currencyList.map((v) {
            MSXEventPeriodModel? period = v.periodList[0];
            MSXEventDirectionModel? higher =
                period.directionList.firstWhere((e) => e.direction == 1);
            MSXEventDirectionModel? lower =
                period.directionList.firstWhere((e) => e.direction == -1);
            Decimal higherPayoutRatio = Decimal.parse(higher.payRate ?? '0') * Decimal.parse("100");
            Decimal lowerPayoutRatio = Decimal.parse(lower.payRate ?? '0') * Decimal.parse("100");
            return MSXEventSymbolData(
              symbol: v.symbol,
              name: v.displayName,
              higherPayoutRatio: '${higherPayoutRatio.toString()}%',
              lowerPayoutRatio: '${lowerPayoutRatio.toString()}%',
            );
          }).toList();

          showEventSwitchSymbolDialog(context, symbols: symbols, onSelected: (v) {
            MSXEventCurrencyModel? model =
                _controller.currencyList.firstWhereOrNull((e) => e.symbol == v.symbol);
            if (model == null) {
              return;
            }
            _controller.changeSymbol(model);
          });
        },
        moreCallBack: () {
          if (_controller.realtimeConfig.value == null) {
            _controller.getRealtime(showLoading: true);
            return;
          }
          showEventTradingPreferencesSettingDialog(
              context: context,
              currencyList: _controller.currencyList,
              realtimeConfig: _controller.realtimeConfig.value);
        },
      );
    });
  }

  /// 构建主要内容区域
  Widget _buildContent(BuildContext context) {
    return Expanded(
      child: SmartRefresher(
        controller: _controller.refreshController,
        enablePullUp: true,
        enablePullDown: true,
        onRefresh: _controller.onRefresh,
        onLoading: _controller.onLoading,
        child: CustomScrollView(
          controller: _controller.scrollController,
          slivers: <Widget>[_buildMiniKline(), _buildTrade(context), _buildOrders(context)],
        ),
      ),
    );
  }

  /// 构建迷你K线图
  Widget _buildMiniKline() {
    return SliverToBoxAdapter(
      child: Obx(() {
        return MSXMiniKlineWidget(
          controller: _controller.miniKlineController,
          marketType: '1',
          symbol: _controller.currentSymbolConfig.value?.symbol ?? 'btc_usdt',
          isOpen: true,
          isTop: true,
        );
      }),
    );
  }

  /// 构建交易操作区
  Widget _buildTrade(BuildContext context) {
    return SliverToBoxAdapter(
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildTimeUnitSelector(context),
            const SizedBox(height: 16),
            _buildAmountInput(context),
            const SizedBox(height: 8),
            _buildAvailableBalance(context),
            const SizedBox(height: 12),
            _buildPayoutRatios(context),
          ],
        ),
      ),
    );
  }

  /// 构建时间单位选择器
  Widget _buildTimeUnitSelector(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.l10n().event_time_unit, style: context.cvColors().textThird.s12W400),
        const SizedBox(height: 8),
        Obx(() {
          final itemList = _controller.timeUnitList.value;
          return MSXEventSectionWidget(
            height: 32,
            borderWidth: 1,
            callback: (int index, String value) {
              _controller.updateTimeUnit(index);
            },
            selectedIndex: _controller.timeUnitIndex.value,
            itemList: itemList,
            textStyle: context.cvColors().textFirst.s12W500,
          );
        }),
      ],
    );
  }

  /// 构建金额输入区
  Widget _buildAmountInput(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('${context.l10n().amount} (USDT)', style: context.cvColors().textThird.s12W400),
        const SizedBox(height: 8),
        MSXCommonTextfieldWidget(
          focusNode: _controller.focusNode,
          controller: _controller.textEditingController,
          hintText: context.l10n().on_chain_kline_value,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            // 限制小数位数
            MSXNumberTextInputFormatter(
              decimalSeparator: MSXAppInfoManager().decimalSeparator(),
              groupSeparator: MSXAppInfoManager().groupSeparator(),
              decimalDigits: 2,
            ),
          ],
          onChanged: (value) {
            _controller.updateAmount(value);
          },
        ),
        const SizedBox(height: 8),
        MSXEventSectionWidget(
          height: 28,
          callback: (int index, String value) {
            _controller.setPresetAmount(index);
          },
          itemList: _controller.amountList,
        ),
      ],
    );
  }

  /// 构建可用余额显示
  Widget _buildAvailableBalance(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Text(context.l10n().available, style: context.cvColors().textThird.s12W400),
          const Spacer(),
          Obx(() => Text(
              "${_controller.available.value.toDecimalString(scale: 2)} USDT",
              style: context.cvColors().textFirst.s12W400)),
          if (Global.channelConfigModel?.appConfig?.showTransfer == true)
            InkWell(
              child: Container(
                margin: const EdgeInsets.only(left: 4, right: 0),
                child: SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxFuturesBtnTransfer, noDark: true),
                  width: 14,
                  height: 14,
                  colorFilter: ColorFilter.mode(context.cvColors().main, BlendMode.srcIn),
                ),
              ),
              onTap: () {
                pushToTransfer(from: 'SPOT', to: 'FUTURES_U', currency: 'usdt');
              },
            ),
        ],
      ),
    );
  }

  /// 构建赔付比例区域
  Widget _buildPayoutRatios(BuildContext context) {
    return Obx(() {
      return Row(
        children: [
          Expanded(
              child: MSXEventPayoutRatioWidget(
            isHigher: true,
            ratio: _controller.radioHigher.value,
            amount: _controller.amount.value,
            pnl: _controller.pnlHigher.value,
            canOnClick: () {
              return _controller.canOnClick(true);
            },
            callBack: () {
              _trackEventOrder(true);
              _controller.onClick(context, true);
            },
          )),
          const SizedBox(width: 16),
          Expanded(
              child: MSXEventPayoutRatioWidget(
            isHigher: false,
            ratio: _controller.radioLower.value,
            amount: _controller.amount.value,
            pnl: _controller.pnlLower.value,
            canOnClick: () {
              return _controller.canOnClick(false);
            },
            callBack: () {
              _trackEventOrder(false);
              _controller.onClick(context, false);
            },
          )),
        ],
      );
    });
  }

  /// 构建订单列表
  Widget _buildOrders(BuildContext context) {
    return SliverToBoxAdapter(
      child: Obx(() {
        final orderList = _controller.orderList;
        final children = orderList.map((model) {
          return MSXEventOrderWidget(model: model);
        }).toList();

        return Column(
          children: [
            MSXEventTabWidget(
              tabController: _controller.tabController,
              orderingList: orderList,
              transactionHistoryFunc: () {
                //跳转到全部订单页面
                if (MSXUserInfoManager().isLogin()) {
                  context.push(MSXRouterManifest.eventTransactionHistory);
                } else {
                  pushToLogin();
                }
              },
            ),
            orderList.isNotEmpty
                ? Column(children: children)
                : MSXEmptyDataWidget(
                    prompt: context.l10n().spot_no_entrust,
                    top: 60,
                    bottom: 60,
                    icon: context.asset(MsximageAsset.assetSvgMsxIconsNoAssetsIcon),
                  ),
          ],
        );
      }),
    );
  }

  /// 上报停留时长
  void _trackStayTime() {
    if (_visibleTimestamp != null) {
      final leaveTimestamp = DateTime.now().millisecondsSinceEpoch;
      MSXMainTradeTracker.trackTradeStayTime(
        visibleTime: _visibleTimestamp!,
        leaveTime: leaveTimestamp,
        pageId: 'trade_events_contract',
        extra: {
          'event_contract_name': _controller.currentSymbolConfig.value?.symbol ?? ''
        },
      );
      _visibleTimestamp = null;
    }
  }

  /// 仅上报一次加载时长
  void _trackLoadTime() {
    if (!_hasReportedLoadTime &&
        _visibleTimestamp != null &&
        _controller.currentSymbolConfig.value != null) {
      _hasReportedLoadTime = true;
      final endTime = DateTime.now().millisecondsSinceEpoch;
      final loadTimeDiff = endTime - _visibleTimestamp!;
      MSXMainTradeTracker.trackTradeLoadTime(
        pageId: 'trade_events_contract',
        loadTimeDiff: loadTimeDiff,
        extra: {
          'event_contract_name': _controller.currentSymbolConfig.value?.symbol ?? ''
      },
      );
    }
  }

  /// 点击下单埋点
  void _trackEventOrder(bool isHigher){
    MSXEventsTrackUtil.track('event_contract_place_order', properties: {
      'event_contract_name': _controller.currentSymbolConfig.value?.symbol ?? '',
      'predict_direction': isHigher ? '看涨' : '看跌',
      'time_interval': _controller.timeUnitList.value.isNotEmpty
          ? _controller.timeUnitList.value[_controller.timeUnitIndex.value]
          : '',
      'order_amount': _controller.amount.value,
      'payout_rate': isHigher
          ? _controller.radioHigher.value
          : _controller.radioLower.value,
      'estimate_earnings': isHigher
          ? _controller.pnlHigher.value
          : _controller.pnlLower.value,
    });
  }

  /// 注意： 因为事件合约是动态添加，因此第一次进入只执行push，不执行visible、active。
  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
      case LifecycleEvent.visible:
        _visibleTimestamp = DateTime.now().millisecondsSinceEpoch;
        WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
          _controller.checkEventStatus(context);
          _trackLoadTime();
        });
        _controller.getRealtime();
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        _trackStayTime();
        break;
      case LifecycleEvent.pop:
        break;
    }
  }
}
