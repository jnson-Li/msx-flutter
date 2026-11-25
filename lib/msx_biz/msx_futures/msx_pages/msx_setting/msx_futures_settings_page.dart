import 'package:msx/msx_k_line/msx_controller/msx_trade_kline_preference.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_order_layout_preference.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_common.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_widgets/msx_common_tips_bottom_sheet.dart';
import 'package:msx/msx_widgets/msx_dialogs/msx_custom_dialogs.dart';
import 'package:msx/msx_widgets/msx_dialogs/msx_draggable_dialogs.dart';
import 'package:msx/msx_widgets/msx_dialogs/msx_switch_dialogs.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';
import 'package:msx/msx_widgets/msx_horizontal_safe_area.dart';
import 'package:msx/msx_widgets/msx_toggle.dart';
import 'package:msx/msx_widgets/msx_multi_underline_text.dart';

class MSXFuturesSettingsPage extends ConsumerStatefulWidget {
  const MSXFuturesSettingsPage({super.key, required this.coinType});

  final MSXKlineMarketType coinType;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      MSX_FuturesSettingsPageState();
}

class MSX_FuturesSettingsPageState extends ConsumerState<MSXFuturesSettingsPage>
    with TickerProviderStateMixin {
  // 获取本地缓存
  // final _localDataStore = LocalDataStore();

  // 限价单
  late bool _limitOrderIsOn;

  // 市价单
  late bool _marketOrderIsOn;

  // 计划委托
  late bool _planOrderIsOn;

  // 跟踪委托
  late bool _trackOrderIsOn;

  // 反手带单
  late MSXJCShowReveresDialogType _backhandIsOn = MSXJCShowReveresDialogType.all;

  // 止盈止损触发通知
  late bool _stopPLIsOn;

  // 点击K线填充价格
  bool? _klineIsOn;

  // // 点击深度带入数量
  // bool? _kClickDepthBringNumberIsOn;
  // 连续下单
  bool? _kContinuouslyPlacingOrdersIsOn;

  // 利润提示
  bool _profitAlertsIsOn = true;

  // 交易页展示K线图表
  MSXJCMiniKlinePosition _jcMiniKlinePosition = MSXJCMiniKlinePosition.bottom;

  // 修改订单
  late bool _modifyOrderIsOn;

  //
  MSXKlineMarketType get _coinType => widget.coinType;

  // 接口
  MSXFuturesRepository get _apiServer {
    return MSXFuturesRepository(type: _coinType);
  }

  // 止盈止损价差保护开关
  bool? _priceProtectionIsOn;

  // 资金费率提醒开关是否开启
  bool? _notifyFundingRateClearingIsOn;

  // 合约订单成交提醒开关是否开启
  bool? _notifyOrderExecutionIsOn;

  // 杠杆模式:1,2
  late MSXJCLeverModeType _leverageMode = MSXJCLeverModeType.None;

  MSXJCOrderLayoutType _orderLayoutType = MSXJCOrderLayoutType.left;

  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _initLocalDataStore();
    _priceProtection();
    _getNotifyFundingRateClearing();
    _getNotifyOrderExecution();
    _getLeverageMode();
    _getNotifyProfitTrigger();
  }

  void _initLocalDataStore() {
    // _localDataStore.getBool(kFuturesSettingsLimitOrderIsOn).then((value) {
    //   setState(() => _limitOrderIsOn = value ?? true);
    // });
    //现价单
    final limitValue = MSXMMKVUtil.getBool(kFuturesSettingsLimitOrderIsOn);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() => _limitOrderIsOn = limitValue ?? true);
      }
    });

    // _localDataStore.getBool(kFuturesSettingsMarketOrderIsOn).then((value) {
    //   setState(() => _marketOrderIsOn = value ?? true);
    // });

    //市价单
    final marketValue = MSXMMKVUtil.getBool(kFuturesSettingsMarketOrderIsOn);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() => _marketOrderIsOn = marketValue ?? true);
      }
    });

    // 计划委托
    // _localDataStore.getBool(kFuturesSettingsPlanOrderIsOn).then((value) {
    //   setState(() => _planOrderIsOn = value ?? true);
    // });
    // 计划委托
    final planValue = MSXMMKVUtil.getBool(kFuturesSettingsPlanOrderIsOn);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() => _planOrderIsOn = planValue ?? true);
      }
    });

    // 跟踪委托
    // _localDataStore.getBool(kFuturesSettingsTrackOrderIsOn).then((value) {
    //   setState(() => _trackOrderIsOn = value ?? true);
    // });

    // 跟踪委托
    final trackValue = MSXMMKVUtil.getBool(kFuturesSettingsTrackOrderIsOn);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() => _trackOrderIsOn = trackValue ?? true);
      }
    });

    final kJCIsShowReveresDialogTypeValue =
        MSXMMKVUtil.getInt(kJCIsShowReveresDialogType);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          _backhandIsOn = MSXJCShowReveresDialogType.fromInt(
                  kJCIsShowReveresDialogTypeValue) ??
              MSXJCShowReveresDialogType.all;
        });
      }
    });

    final klineValue = MSXMMKVUtil.getBool(kFuturesSettingsKlineIsOn);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() => _klineIsOn = klineValue ?? true);
      }
    });

    // _localDataStore.getBool(kClickDepthBringNumberIsOn).then((value) {
    //   // 点击深度带入数量：默认开启；开启时点击深度图，带入数量（累计数量）到输入框，若点击的数量超出用户可买/可卖最大数量的，数量输入框填充用户可买/可卖最大数量；
    //   setState(() => _kClickDepthBringNumberIsOn = value ?? false);
    // });

    final placingValue = MSXMMKVUtil.getBool(kContinuouslyPlacingOrdersIsOn);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        // 连续下单：默认关闭；开启后，下单后不清空输入框的数量；
        setState(() => _kContinuouslyPlacingOrdersIsOn = placingValue ?? false);
      }
    });

    final profitAlertsValue = MSXMMKVUtil.getBool(profitAlertsIsOn);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        // 利润提示：默认开启；开启后，触发平仓后，用户进入合约页面弹出利润提示；
        setState(() => _profitAlertsIsOn = profitAlertsValue ?? true);
      }
    });

    final kTradePageShowKchartValue =
        MSXMMKVUtil.getInt(kTradePageShowKchartPosition);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        // 交易页展示K线图表
        setState(() => _jcMiniKlinePosition =
            MSXJCMiniKlinePosition.fromInt(kTradePageShowKchartValue ?? 0) ??
                MSXJCMiniKlinePosition.top);
      }
    });

    final kJCFuturesModifyValue =
        MSXMMKVUtil.getBool(kJCFuturesModifyOrderDialog);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() => _modifyOrderIsOn = kJCFuturesModifyValue ?? true);
      }
    });

    final kJCOrderLayoutValue = MSXFuturesOrderLayoutPreference.instance.value;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          if (kJCOrderLayoutValue == 1) {
            _orderLayoutType = MSXJCOrderLayoutType.right;
          } else {
            _orderLayoutType = MSXJCOrderLayoutType.left;
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(title: context.l10n().home_settings),
      // 让 Tab、设置行和开关共享安全区与内容宽度；两页继续各自滚动。
      body: MSXHorizontalSafeArea(
        child: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: _buildSettingsBody(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSettingsBody() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          height: 44,
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                  color: context.cvColors().borderSubtle, width: 0.5),
            ),
          ),
          child: TabBar(
            dividerHeight: 0,
            tabAlignment: TabAlignment.start,
            controller: _tabController,
            isScrollable: true,
            indicator: const MSXJCCustomIndicator(radius: 1),
            indicatorWeight: 0,
            padding: const EdgeInsetsDirectional.only(
              start: 16,
            ),
            labelPadding: const EdgeInsets.fromLTRB(0, 0, 24, 0),
            labelColor: context.cvColors().textFirst,
            unselectedLabelColor: context.cvColors().textThird,
            labelStyle: context.cvColors().textFirst.s16W500,
            unselectedLabelStyle: context.cvColors().textThird.s16W500,
            tabs: [
              Tab(
                text: context.l10n().transaction_config,
                height: 44,
              ),
              Tab(
                text: context.l10n().layout_config,
                height: 44,
              ),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _firstSection(),
              _secondSection(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _firstSection() {
    final unitType = ref.watch(futuresStateProvider(type: _coinType)
        .select((value) => value.unitType));
    final unitText = _coinType.amountsUnit(ref: ref, unitType: unitType);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(
            height: 8,
          ),
          // 下单确认
          _titleValueWidget(
              title: context.l10n().jc_order_confirmation,
              onTap: () {
                _showOrderConfirmDialog();
              }),
          // 仓位模式
          // _titleValueWidget(
          //     title: context.l10n().position_mode,
          //     onTap: (){
          //
          //     }
          // ),
          // 杠杆模式
          _titleValueWidget(
              title: context.l10n().lever_mode,
              value: _leverageMode.title(context),
              onTap: () {
                _showLeverModeDialog();
              }),
          // 通知设置
          _titleValueWidget(
              title: context.l10n().settings_notification,
              onTap: () {
                _settingsNotification();
              }),
          // 交易单位
          _titleValueWidget(
              title: context.l10n().futures_trading_unit,
              value: unitText,
              onTap: () {
                showUnitSettingDialog(context: context, coinType: _coinType);
              }),
          // 差价保护
          _titleToggle(
            title: context.l10n().price_diff_protection,
            value: _priceProtectionIsOn,
            onTap: () {
              showCommonTipsBottomSheetDialog(
                context,
                title: context.l10n().price_diff_protection,
                content: context.l10n().price_diff_protection_tips,
                btnText: context.l10n().ok,
                useInverseButtonStyle: true,
              );
            },
            onChanged: (value) {
              setState(() {
                _priceProtectionIsOn = value ?? false;
              });
              _updatePriceProtection(enable: value ?? false);
              XCMToast.success(context.l10n().set_success);
            },
          ),
          // 点击K线填充价格
          _titleToggle(
            title: context.l10n().click_k_input_price,
            value: _klineIsOn,
            onTap: () {
              showCommonTipsBottomSheetDialog(
                context,
                title: context.l10n().click_k_input_price,
                content: context.l10n().click_k_input_price_tips,
                btnText: context.l10n().ok,
                useInverseButtonStyle: true,
              );
            },
            onChanged: (value) {
              setState(() {
                _klineIsOn = value ?? false;
                MSXMMKVUtil.setBool(kFuturesSettingsKlineIsOn, _klineIsOn!);
              });
              XCMToast.success(context.l10n().set_success);
            },
          ),
          // 连续下单
          _titleToggle(
            title: context.l10n().continuously_placing_orders,
            value: _kContinuouslyPlacingOrdersIsOn,
            onTap: () {
              showCommonTipsBottomSheetDialog(
                context,
                title: context.l10n().continuously_placing_orders,
                content: context.l10n().continuously_placing_orders_tips,
                btnText: context.l10n().ok,
                useInverseButtonStyle: true,
              );
            },
            onChanged: (value) {
              setState(() {
                _kContinuouslyPlacingOrdersIsOn = value ?? false;

                MSXMMKVUtil.setBool(kContinuouslyPlacingOrdersIsOn,
                    _kContinuouslyPlacingOrdersIsOn!);
              });
              XCMToast.success(context.l10n().set_success);
            },
          ),
          // 利润提示
          _titleToggle(
            title: context.l10n().futures_profit_alerts,
            value: _profitAlertsIsOn,
            onChanged: (value) {
              setState(() {
                _profitAlertsIsOn = value ?? true;

                MSXMMKVUtil.setBool(profitAlertsIsOn, _profitAlertsIsOn);
              });
              XCMToast.success(context.l10n().set_success);
            },
          ),
        ],
      ),
    );
  }

  /// 布局配置
  Widget _secondSection() {
    return LayoutBuilder(
      builder: (context, constraints) {
        // 预览卡按 Tab 的实际宽度分三列，展开后限制卡片高度和宽度。
        const reservedWidth = 16.0 * 2 + 20.0 * 2;
        final rowWidth = constraints.maxWidth.clamp(reservedWidth, 480.0);
        return _buildLayoutSettings((rowWidth - reservedWidth) / 3);
      },
    );
  }

  Widget _buildLayoutSettings(double cardWidth) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(
            height: 20,
          ),
          // 交易页展示K线图表
          _titleIconWidget(
            context.l10n().trade_page_show_kchart,
            onTap: () {
              showCommonTipsBottomSheetDialog(
                context,
                title: context.l10n().trade_page_show_kchart,
                content: context.l10n().trade_page_show_kchart_tips,
                btnText: context.l10n().ok,
                useInverseButtonStyle: true,
              );
            },
          ),
          const SizedBox(
            height: 12,
          ),
          IntrinsicHeight(
            child: Row(
              children: [
                const SizedBox(
                  width: 16,
                ),
                _buildSettingIcon(
                    cardWidth,
                    MsximageAsset.assetSvgMsxFuturesTradeMiniKlineTop,
                    context.l10n().preferrence_setting_minikline_top,
                    _jcMiniKlinePosition == MSXJCMiniKlinePosition.top, () {
                  _setMiniKlinePosition(MSXJCMiniKlinePosition.top);
                  XCMToast.success(context.l10n().set_success);
                }),
                const SizedBox(
                  width: 20,
                ),
                _buildSettingIcon(
                    cardWidth,
                    MsximageAsset.assetSvgMsxFuturesTradeMiniKlineBottom,
                    context.l10n().preferrence_setting_minikline_bottom,
                    _jcMiniKlinePosition == MSXJCMiniKlinePosition.bottom, () {
                  _setMiniKlinePosition(MSXJCMiniKlinePosition.bottom);
                  XCMToast.success(context.l10n().set_success);
                }),
                const SizedBox(
                  width: 20,
                ),
                _buildSettingIcon(
                    cardWidth,
                    MsximageAsset.assetSvgMsxFuturesTradeMiniKlineNone,
                    context.l10n().preferrence_setting_minikline_none,
                    _jcMiniKlinePosition == MSXJCMiniKlinePosition.none, () {
                  _setMiniKlinePosition(MSXJCMiniKlinePosition.none);
                  XCMToast.success(context.l10n().set_success);
                }),
                const SizedBox(
                  width: 16,
                ),
              ],
            ),
          ),
          const SizedBox(
            height: 32,
          ),
          // 下单布局
          _titleIconWidget(
            context.l10n().jc_order_layout_title,
            onTap: () {
              showCommonTipsBottomSheetDialog(
                context,
                title: context.l10n().jc_order_layout_title,
                content: context.l10n().jc_order_layout_tips,
                btnText: context.l10n().ok,
                useInverseButtonStyle: true,
              );
            },
          ),
          const SizedBox(
            height: 12,
          ),
          IntrinsicHeight(
            child: Row(
              children: [
                const SizedBox(
                  width: 16,
                ),
                _buildSettingIcon(
                    cardWidth,
                    MsximageAsset.assetSvgMsxFuturesTradeLayoutOrderLeft,
                    context.l10n().preferrence_setting_layout_order_left,
                    _orderLayoutType == MSXJCOrderLayoutType.left, () {
                  if (MSXJCOrderLayoutType.left == _orderLayoutType) {
                    return;
                  }
                  setState(() {
                    _orderLayoutType = MSXJCOrderLayoutType.left;

                    MSXFuturesOrderLayoutPreference.instance
                        .save(_orderLayoutType.value);
                  });
                  XCMToast.success(context.l10n().set_success);
                }),
                const SizedBox(
                  width: 20,
                ),
                _buildSettingIcon(
                    cardWidth,
                    MsximageAsset.assetSvgMsxFuturesTradeLayoutOrderRight,
                    context.l10n().preferrence_setting_layout_order_right,
                    _orderLayoutType == MSXJCOrderLayoutType.right, () {
                  if (MSXJCOrderLayoutType.right == _orderLayoutType) {
                    return;
                  }
                  setState(() {
                    _orderLayoutType = MSXJCOrderLayoutType.right;

                    MSXFuturesOrderLayoutPreference.instance
                        .save(_orderLayoutType.value);
                  });
                  XCMToast.success(context.l10n().set_success);
                }),
                const SizedBox(
                  width: 20,
                ),
                SizedBox(width: cardWidth),
                const SizedBox(
                  width: 16,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _setMiniKlinePosition(MSXJCMiniKlinePosition position) {
    if (_jcMiniKlinePosition == position) {
      return;
    }
    setState(() {
      _jcMiniKlinePosition = position;

      MSXTradeKlinePreference.instance.save(position.value);
    });
  }

  Widget _buildSettingIcon(
    double width,
    String icon,
    String name,
    bool isSelected,
    VoidCallback onTap,
  ) {
    final height = width * 1.44;
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        width: width,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            Container(
              decoration: BoxDecoration(
                  borderRadius: const BorderRadius.all(Radius.circular(6)),
                  border: Border.all(
                      color: isSelected
                          ? context.cvColors().textFirst
                          : Colors.transparent,
                      width: 1)),
              child: ClipRRect(
                borderRadius: const BorderRadius.all(Radius.circular(6)),
                child: SvgPicture.asset(
                  context.asset(icon),
                  width: width,
                  height: height,
                ),
              ),
            ),
            const SizedBox(
              height: 12,
            ),
            Text(
              name,
              textAlign: TextAlign.start,
              maxLines: 3,
              style: context.cvColors().textFirst.s14W400,
            ),
          ],
        ),
      ),
    );
  }

  /// 左边标题 右边值和箭头的
  Widget _titleValueWidget({
    required String title,
    String? value,
    GestureTapCallback? onTapTitle,
    GestureTapCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 56,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
        alignment: Alignment.center,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _titleWidget(title, onTap: onTapTitle),
            const Spacer(),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                value.isNotNullOrEmpty
                    ? Container(
                        alignment: Alignment.center,
                        child: Text(value ?? "",
                            style: context.font14().copyWith(
                                  fontWeight: FontWeight.w400,
                                  color: context.cvColors().textThird,
                                  height: 1,
                                ),
                            strutStyle: const StrutStyle(
                              forceStrutHeight: true,
                            )),
                      )
                    : const SizedBox(),
                onTap != null ? _rightIcon() : const SizedBox(),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// 左边标题 右边JCToggle
  Widget _titleToggle({
    required String title,
    bool? value,
    ValueChanged<bool?>? onChanged,
    GestureTapCallback? onTap,
  }) {
    return Container(
      height: 56,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
              child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: _titleWidget(title, onTap: onTap)),
            ],
          )),
          (onChanged != null && value != null)
              ? MSXJCSwitch(
                  value: value,
                  onToggle: onChanged,
                )
              : const SizedBox(),
        ],
      ),
    );
  }

  /// 向右的箭头
  Widget _rightIcon() {
    return Container(
      margin: const EdgeInsets.only(
        left: 8,
      ),
      alignment: Alignment.center,
      child: SvgPicture.asset(
        context.asset(MsximageAsset.assetSvgMsxIconsCommonArrowRight,
            noDark: true),
        width: 16,
        height: 16,
        colorFilter:
            ColorFilter.mode(context.cvColors().textThird, BlendMode.srcATop),
      ),
    );
  }

  Widget _titleWidget(
    title, {
    GestureTapCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: onTap == null
          ? Text(
              title,
              style: context.cvColors().textFirst.s16W400,
              softWrap: true,
            )
          : MSXMultiUnderlineText(
              text: title, textStyle: context.cvColors().textFirst.s16W400),
    );
  }

  Widget _titleIconWidget(
    title, {
    GestureTapCallback? onTap,
  }) {
    return Row(
      children: [
        const SizedBox(
          width: 16,
        ),
        Text(
          title,
          maxLines: 1,
          style: context.cvColors().textFirst.s16W500,
          strutStyle: const StrutStyle(
            forceStrutHeight: true,
          ),
        ),
        const SizedBox(
          width: 4,
        ),
        InkWell(
          onTap: onTap,
          child: SvgPicture.asset(
            context
                .assetNoDark(MsximageAsset.assetSvgMsxIconsFuturesIconInfo),
            width: 16,
            height: 16,
            colorFilter: ColorFilter.mode(
                context.cvColors().textSecond, BlendMode.srcATop),
          ),
        ),
        const SizedBox(
          width: 16,
        ),
      ],
    );
  }

  // 下单二次确认
  void _showOrderConfirmDialog() {
    final datas = [
      MSXJCSwitchDialogsModel(
          title: context.l10n().limit_order, // 限价单
          value: _limitOrderIsOn),
      MSXJCSwitchDialogsModel(
          title: context.l10n().market_order, // 市价单
          value: _marketOrderIsOn),
      MSXJCSwitchDialogsModel(
          title: context.l10n().futures_trigger, // 计划委托
          value: _planOrderIsOn),
      MSXJCSwitchDialogsModel(
          title: context.l10n().futures_tracking, // 跟踪委托
          value: _trackOrderIsOn),
      MSXJCSwitchDialogsModel(
          title: context.l10n().jc_backhand_trade, // 反手交易
          value:
              _backhandIsOn == MSXJCShowReveresDialogType.none ? false : true),
      MSXJCSwitchDialogsModel(
          title: context.l10n().modify_order, // 修改订单
          value: _modifyOrderIsOn),
    ];
    showSwitchListDialogs(
        context: context,
        title: context.l10n().jc_order_confirmation,
        tips: context.l10n().jc_order_confirmation_tips,
        tipsBgColor: context.cvColors().fillSecondColor,
        datas: datas,
        onChanged: (model) {
          int index = datas.indexWhere((element) => element == model);
          if (index == 0) {
            // 限价单
            setState(() {
              _limitOrderIsOn = model.value ?? false;
            });

            MSXMMKVUtil.setBool(kFuturesSettingsLimitOrderIsOn, _limitOrderIsOn);
          } else if (index == 1) {
            // 市价单
            setState(() {
              _marketOrderIsOn = model.value ?? false;
            });

            MSXMMKVUtil.setBool(
                kFuturesSettingsMarketOrderIsOn, _marketOrderIsOn);
          } else if (index == 2) {
            // 计划委托
            setState(() {
              _planOrderIsOn = model.value ?? false;
            });

            MSXMMKVUtil.setBool(kFuturesSettingsPlanOrderIsOn, _planOrderIsOn);
          } else if (index == 3) {
            // 跟踪委托
            setState(() {
              _trackOrderIsOn = model.value ?? false;
            });

            MSXMMKVUtil.setBool(kFuturesSettingsTrackOrderIsOn, _trackOrderIsOn);
          } else if (index == 4) {
            // 反手交易
            setState(() {
              if (_backhandIsOn == MSXJCShowReveresDialogType.none) {
                _backhandIsOn = MSXJCShowReveresDialogType.all;
              } else {
                _backhandIsOn = MSXJCShowReveresDialogType.none;
              }
            });

            MSXMMKVUtil.setInt(kJCIsShowReveresDialogType, _backhandIsOn.value);
          } else if (index == 5) {
            // 修改订单
            setState(() {
              _modifyOrderIsOn = model.value ?? false;
            });

            MSXMMKVUtil.setBool(kJCFuturesModifyOrderDialog, _modifyOrderIsOn);
          }
          XCMToast.success(context.l10n().set_success);
        });
  }

  // 通知设置
  void _settingsNotification() {
    final datas = [
      MSXJCSwitchDialogsModel(
          title: context.l10n().to_sl_trigger_push, // 止盈止损触发通知
          subtitle: context.l10n().to_sl_trigger_push_tips,
          value: _stopPLIsOn),
      MSXJCSwitchDialogsModel(
        title: context.l10n().funding_rate_push, // 资金费率触发通知
        subtitle: context.l10n().funding_rate_push_tips,
        value: _notifyFundingRateClearingIsOn ?? false,
      ),
      MSXJCSwitchDialogsModel(
        title: context.l10n().futures_order_push, // 合约订单成交通知 限价委托成交通知
        subtitle: context.l10n().futures_order_push_tips,
        value: _notifyOrderExecutionIsOn ?? false,
      )
    ];
    showSwitchListDialogs(
        context: context,
        title: context.l10n().settings_notification,
        tips: context.l10n().jc_order_confirmation_bottom_tips,
        datas: datas,
        tipsBgColor: context.cvColors().bgThird,
        onChanged: (model) {
          int index = datas.indexWhere((element) => element == model);
          if (index == 0) {
            // 止盈止损触发通知
            _postNotifyProfitTrigger(enable: model.value ?? false);
          } else if (index == 1) {
            // 资金费率触发通知
            _postNotifyFundingRateClearing(enable: model.value ?? false);
          } else if (index == 2) {
            // 合约订单成交通知
            _postNotifyOrderExecution(enable: model.value ?? false);
          }
          XCMToast.success(context.l10n().set_success);
        });
  }

  // 仓位和订单模块顺序调整
  Future<void> _warehouseOrderSequence() async {
    final values = MSXMMKVUtil.getStringList(kFuturesPositionOrdersLeaderSort);
    List<MSXJCFuturesPageType> pageValues = [];
    if (values == null || values.isEmpty || values.length != 3) {
      pageValues = MSXJCFuturesPageType.none.defaultSort;
    } else {
      for (var value in values) {
        final pageType = MSXJCFuturesPageType.fromValue(value);
        if (pageType != MSXJCFuturesPageType.none) {
          pageValues.add(pageType);
        }
      }
    }

    if (pageValues.length != 3) {
      pageValues = MSXJCFuturesPageType.none.defaultSort;
    }
    final List<MSXJCDraggableDialogsModel> datas = [];
    for (var element in pageValues) {
      datas.add(
        MSXJCDraggableDialogsModel(
            title: element.title(context), tag: element.value),
      );
    }

    showDraggableListDialogs(
      context: context,
      title: context.l10n().warehouse_order_sequence,
      tips: context.l10n().drag_sort_tips,
      datas: datas,
      onChanged: (models) {
        List<String> tags = [];
        for (var element in models) {
          if (element.tag.isNotNullOrEmpty) {
            tags.add(element.tag ?? "");
          }
        }
        if (tags.length != 3) {
          tags = [
            MSXJCFuturesPageType.position.value,
            MSXJCFuturesPageType.orders.value,
            MSXJCFuturesPageType.coupons.value
          ];
        }
        MSXMMKVUtil.setStringList(kFuturesPositionOrdersLeaderSort, tags);
      },
    );
  }

  // 杠杆模式
  void _showLeverModeDialog() {
    // 一个选项的样式
    Widget onePartWidget({
      required String title,
      required String tips,
    }) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        width: double.infinity,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: context.font16().copyWith(
                      height: 1,
                      fontWeight: FontWeight.w500,
                      color: context.cvColors().textFirst,
                    ),
                strutStyle: const StrutStyle(
                  forceStrutHeight: true,
                )),
            const SizedBox(
              height: 8,
            ),
            Text(tips,
                style: context.cvColors().textThird.s12W400,
                strutStyle: const StrutStyle(
                  forceStrutHeight: true,
                )),
          ],
        ),
      );
    }

    List<Widget> childrens = [
      // 简约模式
      onePartWidget(
        title: MSXJCLeverModeType.ReductionMode.title(context),
        tips: MSXJCLeverModeType.ReductionMode.tips(context),
      ),
      // 高级模式
      onePartWidget(
        title: MSXJCLeverModeType.AdvancedMode.title(context),
        tips: MSXJCLeverModeType.AdvancedMode.tips(context),
      ),
    ];

    final selectedIndex =
        _leverageMode == MSXJCLeverModeType.ReductionMode ? 0 : 1;
    showCustomListDialogs(
      context: context,
      title: context.l10n().lever_mode,
      childrens: childrens,
      markAlign: MSXJCMarkAlign.none,
      tips: context.l10n().lever_mode_tips,
      selectedIndex: selectedIndex,
      autoHideDialogs: true,
      onChanged: (index) {
        setState(() {
          final leverageMode = MSXJCLeverModeType.fromValue(index == 0 ? 2 : 1);
          _setLeverageMode(leverageMode: leverageMode);
        });
        XCMToast.success(context.l10n().set_success);
      },
    );
  }

  /// MARK: ---------- 网络请求 ----------

  // 查询止盈止损价差保护开关是否开启
  Future<void> _priceProtection() async {
    _apiServer.getPriceProtection().then((value) {
      setState(() {
        _priceProtectionIsOn = value;
      });
    }).onError((error, stackTrace) {
      setState(() {
        _priceProtectionIsOn = false;
      });
    });
  }

  Future<void> _updatePriceProtection({required bool enable}) async {
    _apiServer.postPriceProtection(
      enable: enable,
    );
  }

  // 查询止盈止损提醒开关是否开启
  Future<void> _getNotifyProfitTrigger() async {
    _apiServer.getNotifyProfitTrigger().then((value) {
      setState(() {
        _stopPLIsOn = value;
      });
    }).onError((error, stackTrace) {
      setState(() {
        _stopPLIsOn = false;
      });
    });
  }

  Future<void> _postNotifyProfitTrigger({required bool enable}) async {
    _apiServer
        .postNotifyProfitTrigger(
      enable: enable,
    )
        .then((value) {
      setState(() {
        _stopPLIsOn = value;
      });
    }).onError((error, stackTrace) {
      setState(() {
        _stopPLIsOn = !enable;
      });
    });
  }

  // 查询资金费率提醒开关是否开启
  Future<void> _getNotifyFundingRateClearing() async {
    _apiServer.getNotifyFundingRateClearing().then((value) {
      setState(() {
        _notifyFundingRateClearingIsOn = value;
      });
    }).onError((error, stackTrace) {
      setState(() {
        _notifyFundingRateClearingIsOn = false;
      });
    });
  }

  Future<void> _postNotifyFundingRateClearing({required bool enable}) async {
    _apiServer
        .postNotifyFundingRateClearing(
      enable: enable,
    )
        .then((value) {
      setState(() {
        _notifyFundingRateClearingIsOn = enable;
      });
    }).onError((error, stackTrace) {
      setState(() {
        _notifyFundingRateClearingIsOn = !enable;
      });
    });
  }

  // 查询合约订单成交提醒开关是否开启
  Future<void> _getNotifyOrderExecution() async {
    _apiServer.getNotifyOrderExecution().then((value) {
      setState(() {
        _notifyOrderExecutionIsOn = value;
      });
    }).onError((error, stackTrace) {
      setState(() {
        _notifyOrderExecutionIsOn = false;
      });
    });
  }

  Future<void> _postNotifyOrderExecution({required bool enable}) async {
    _apiServer
        .postNotifyOrderExecution(
      enable: enable,
    )
        .then((value) {
      setState(() {
        _notifyOrderExecutionIsOn = enable;
      });
    }).onError((error, stackTrace) {
      setState(() {
        _notifyOrderExecutionIsOn = !enable;
      });
    });
  }

  // 查询杠杆模式
  Future<void> _getLeverageMode() async {
    _apiServer.getLeverageMode().then((value) {
      setState(() {
        _leverageMode = value?.leverageMode ?? MSXJCLeverModeType.ReductionMode;
      });
    }).onError((error, stackTrace) {
      setState(() {
        _leverageMode = MSXJCLeverModeType.ReductionMode;
      });
    });
  }

  Future<void> _setLeverageMode(
      {required MSXJCLeverModeType leverageMode}) async {
    _apiServer.setLeverageMode(leverageMode: leverageMode.value).then((value) {
      setState(() {
        _leverageMode = leverageMode;
      });
    }).onError((error, stackTrace) {
      _getLeverageMode();
    });
  }
}
