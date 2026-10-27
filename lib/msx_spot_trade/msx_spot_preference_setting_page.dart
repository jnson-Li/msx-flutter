import 'package:msx/msx_k_line/msx_controller/msx_trade_kline_preference.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_widgets/msx_common_tips_bottom_sheet.dart';
import 'package:msx/msx_widgets/msx_dialogs/msx_switch_dialogs.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';
import 'package:msx/msx_widgets/msx_toggle.dart';
import 'package:msx/msx_widgets/msx_multi_underline_text.dart';
import 'package:msx/msx_apis/msx_spot_trade/msx_spot_trade_repository.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_data/msx_spot_trade_prefs.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXSpotPreferenceSettingPage extends StatefulWidget {
  const MSXSpotPreferenceSettingPage({super.key, required this.bizType});

  final MSXBizType bizType;

  @override
  State<StatefulWidget> createState() =>
      MSXSpotPreferenceSettingPageState();
}

class MSXSpotPreferenceSettingPageState
    extends State<MSXSpotPreferenceSettingPage>
    with TickerProviderStateMixin {
  late bool limitOrderPopup;
  late bool marketOrderPopup;
  late bool profitOrderPopup;
  late bool trackOrderPopup;
  late bool clickInputPrice;

  late String spotOrderLayout;

  late bool depthBringAmount;
  late bool continuouslyPlacingOrders;
  MSXJCMiniKlinePosition _jcMiniKlinePosition = MSXJCMiniKlinePosition.bottom;
  bool? dealNotify;

  // 获取本地缓存
  // final _localDataStore = LocalDataStore();

  final _repository = MSXSpotTradeRepository();
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);

    final value = MSXMMKVUtil.getInt(kTradePageShowKchartPosition);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() => _jcMiniKlinePosition =
            MSXJCMiniKlinePosition.fromInt(value ?? 0) ??
                MSXJCMiniKlinePosition.top);
      }
    });

    MSXSpotTradePrefs.getContinuouslyPlacingOrders().then((value) {
      setState(() {
        continuouslyPlacingOrders = value;
      });
    });
    MSXSpotTradePrefs.getDepthBringAmount().then((value) {
      setState(() {
        depthBringAmount = value;
      });
    });
    MSXSpotTradePrefs.getLimitOrderPopup().then((value) {
      setState(() {
        limitOrderPopup = value;
      });
    });
    MSXSpotTradePrefs.getMarketOrderPopup().then((value) {
      setState(() {
        marketOrderPopup = value;
      });
    });
    MSXSpotTradePrefs.getProfitOrderPopup().then((value) {
      setState(() {
        profitOrderPopup = value;
      });
    });
    MSXSpotTradePrefs.getTrackOrderPopup().then((value) {
      setState(() {
        trackOrderPopup = value;
      });
    });
    MSXSpotTradePrefs.getClickInputPrice().then((value) {
      setState(() {
        clickInputPrice = value;
      });
    });
    MSXSpotTradePrefs.getSpotOrderLayout().then((value) {
      setState(() {
        spotOrderLayout = value;
      });
    });
    if (MSXUserInfoManager().isLogin()) {
      _repository.getReferenceNotice().then((value) {
        setState(() {
          dealNotify = value != null && value.noticeStatus == 1;
        });
      });
    } else {
      setState(() {
        dealNotify = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return _getBody();
  }

  Widget _getBody() {
    return Scaffold(
      appBar: MSXJCAppBar(title: context.l10n().home_settings),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 44,
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                    color: context.cvColors().borderSubtle, width: 0.5),
              ),
            ),
            width: double.infinity,
            child: TabBar(
              dividerHeight: 0,
              tabAlignment: TabAlignment.start,
              controller: _tabController,
              isScrollable: true,
              padding: const EdgeInsetsDirectional.only(start: 16),
              indicator: const MSXJCCustomIndicator(radius: 1),
              indicatorWeight: 0,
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
      ),
    );
  }

  Widget _firstSection() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(
            height: 8,
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _titleValueWidget(
                title: context.l10n().jc_order_confirmation,
                onTap: () {
                  _showOrderConfirmDialog();
                }),
          ),
          Container(
            height: 56,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () {
                      showCommonTipsBottomSheetDialog(
                        context,
                        title: context.l10n().click_k_input_price,
                        content: context.l10n().click_k_input_price_tips,
                        btnText: context.l10n().ok,
                      );
                    },
                    child: MSXMultiUnderlineText(
                      text: context.l10n().click_k_input_price,
                      textStyle: context
                          .cvColors()
                          .textFirst
                          .s16W400
                          .copyWith(height: 1),
                    ),
                  ),
                ),
                MSXJCSwitch(
                    onToggle: (value) {
                      MSXSpotTradePrefs.setClickInputPrice(value);
                      setState(() {
                        clickInputPrice = value;
                      });
                      XCMToast.success(context.l10n().set_success);
                    },
                    value: clickInputPrice)
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            height: 56,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    context.l10n().click_depth_bring_number,
                    style: context
                        .cvColors()
                        .textFirst
                        .s16W400
                        .copyWith(height: 1),
                  ),
                ),
                MSXJCSwitch(
                    onToggle: (value) {
                      MSXSpotTradePrefs.setDepthBringAmount(value);
                      setState(() {
                        depthBringAmount = value;
                      });
                      XCMToast.success(context.l10n().set_success);
                    },
                    value: depthBringAmount)
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            height: 56,
            child: Row(
              children: [
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      InkWell(
                        onTap: () {
                          showCommonTipsBottomSheetDialog(
                            context,
                            title: context.l10n().continuously_placing_orders,
                            content:
                                context.l10n().continuously_placing_orders_tips,
                            btnText: context.l10n().ok,
                          );
                        },
                        child: MSXMultiUnderlineText(
                          text: context.l10n().continuously_placing_orders,
                          textStyle: context
                              .cvColors()
                              .textFirst
                              .s16W400
                              .copyWith(height: 1),
                        ),
                      ),
                    ],
                  ),
                ),
                MSXJCSwitch(
                    onToggle: (value) {
                      MSXSpotTradePrefs.setContinuouslyPlacingOrders(value);
                      setState(() {
                        continuouslyPlacingOrders = value;
                      });
                      XCMToast.success(context.l10n().set_success);
                    },
                    value: continuouslyPlacingOrders)
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _secondSection() {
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
              );
            },
          ),
          const SizedBox(
            height: 12,
          ),
          Row(
            children: [
              const SizedBox(
                width: 16,
              ),
              _buildSettingIcon(
                  MsximageAsset.assetSvgMsxFuturesTradeLayoutOrderLeft,
                  context.l10n().preferrence_setting_layout_order_left,
                  spotOrderLayout == 'left', () {
                if (spotOrderLayout == 'left') {
                  return;
                }
                setState(() {
                  spotOrderLayout = 'left';
                  MSXSpotTradePrefs.setSpotOrderLayout(spotOrderLayout);
                });
                XCMToast.success(context.l10n().set_success);
              }),
              const SizedBox(
                width: 20,
              ),
              _buildSettingIcon(
                  MsximageAsset.assetSvgMsxFuturesTradeLayoutOrderRight,
                  context.l10n().preferrence_setting_layout_order_right,
                  spotOrderLayout == 'right', () {
                if (spotOrderLayout == 'right') {
                  return;
                }
                setState(() {
                  spotOrderLayout = 'right';
                  MSXSpotTradePrefs.setSpotOrderLayout(spotOrderLayout);
                });
                XCMToast.success(context.l10n().set_success);
              }),
              const SizedBox(
                width: 20,
              ),
              Container(
                width: (kJCScreenUtil.screenWidth - 16 * 2 - 20 * 2) / 3,
              ),
              const SizedBox(
                width: 16,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // 下单二次确认
  void _showOrderConfirmDialog() {
    final datas = [
      MSXJCSwitchDialogsModel(
          title: context.l10n().limit_order, // 限价单
          value: limitOrderPopup),
      MSXJCSwitchDialogsModel(
          title: context.l10n().market_order, // 市价单
          value: marketOrderPopup),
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
            MSXSpotTradePrefs.setLimitOrderPopup(model.value ?? false);
            setState(() {
              limitOrderPopup = model.value ?? false;
            });
          } else if (index == 1) {
            // 市价单
            MSXSpotTradePrefs.setMarketOrderPopup(model.value ?? false);
            setState(() {
              marketOrderPopup = model.value ?? false;
            });
          }
          XCMToast.success(context.l10n().set_success);
        });
  }

  Widget _titleValueWidget({
    required String title,
    GestureTapCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 56,
        alignment: Alignment.center,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              title,
              style: context.cvColors().textFirst.s16W400,
              softWrap: true,
            ),
            const Spacer(),
            Container(
              margin: const EdgeInsets.only(
                left: 8,
              ),
              alignment: Alignment.center,
              child: SvgPicture.asset(
                context.asset(
                    MsximageAsset.assetSvgMsxIconsCommonArrowRight,
                    noDark: true),
                width: 16,
                height: 16,
                colorFilter: ColorFilter.mode(
                    context.cvColors().textThird, BlendMode.srcATop),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingIcon(
      String icon, String name, bool isSelected, Function() onTap) {
    double w = (kJCScreenUtil.screenWidth - 16 * 2 - 20 * 2) / 3;
    double h = w * 1.44;
    return InkWell(
      onTap: onTap,
      child: Container(
        width: w,
        child: Column(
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
                  width: w,
                  height: h,
                ),
              ),
            ),
            const SizedBox(
              height: 12,
            ),
            Text(
              name,
              style: context.cvColors().textFirst.s14W400,
            ),
          ],
        ),
      ),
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
                context.cvColors().textThird, BlendMode.srcATop),
          ),
        ),
        const SizedBox(
          width: 16,
        ),
      ],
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
}
