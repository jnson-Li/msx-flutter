import 'package:msx/msx_k_line/msx_controller/msx_trade_kline_preference.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_stocks/msx_data/msx_stock_trade_prefs.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_widgets/msx_common_tips_bottom_sheet.dart';
import 'package:msx/msx_widgets/msx_dialogs/msx_switch_dialogs.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';
import 'package:msx/msx_widgets/msx_toggle.dart';
import 'package:msx/msx_widgets/msx_multi_underline_text.dart';

class MSXStockPreferenceSettingPage extends StatefulWidget {
  const MSXStockPreferenceSettingPage({super.key});

  @override
  State<StatefulWidget> createState() => MSXStockPreferenceSettingPageState();
}

class MSXStockPreferenceSettingPageState
    extends State<MSXStockPreferenceSettingPage>
    with TickerProviderStateMixin {
  // 获取本地缓存
  // final _localDataStore = LocalDataStore();

  // 限价下单确认
  late bool limitOrderPopup;
  // 市价下单确认
  late bool marketOrderPopup;
  // 点击k线填充价格
  late bool clickInputPrice;
  // 点击深度带入数量
  late bool depthBringAmount;
  // 连续下单
  late bool continuouslyPlacingOrders;
  // 股票布局
  late String stockOrderLayout;

  // mini kline展示位置
  MSXJCMiniKlinePosition _jcMiniKlinePosition = MSXJCMiniKlinePosition.bottom;

  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);

    final value = MSXMMKVUtil.getInt(kTradePageShowKchartPosition);

    final limitValue = MSXStockTradePrefs.getLimitOrderPopup();
    final marketValue = MSXStockTradePrefs.getMarketOrderPopup();
    final clickValue = MSXStockTradePrefs.getClickInputPrice();
    final depthValue = MSXStockTradePrefs.getDepthBringAmount();
    final placingValue = MSXStockTradePrefs.getContinuouslyPlacingOrders();
    final orderValue = MSXStockTradePrefs.getStockOrderLayout();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted){
        setState(() {
          _jcMiniKlinePosition =
              MSXJCMiniKlinePosition.fromInt(value ?? 0) ?? MSXJCMiniKlinePosition.top;
          limitOrderPopup = limitValue;
          marketOrderPopup = marketValue;
          clickInputPrice = clickValue;
          depthBringAmount = depthValue;
          continuouslyPlacingOrders = placingValue;
          stockOrderLayout = orderValue;
        });
      }
    });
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
                      MSXStockTradePrefs.setClickInputPrice(value);
                      setState(() {
                        clickInputPrice = value;
                      });
                      XCMToast.success(context.l10n().set_success);
                    },
                    value: clickInputPrice)
              ],
            ),
          ),
          // Container(
          //   padding: const EdgeInsets.symmetric(horizontal: 16),
          //   height: 56,
          //   child: Row(
          //     children: [
          //       Expanded(
          //         child: Text(
          //           context.l10n().click_depth_bring_number,
          //           style: context
          //               .cvColors()
          //               .textFirst
          //               .s16W400
          //               .copyWith(height: 1),
          //         ),
          //       ),
          //       MSXJCSwitch(
          //           onToggle: (value) {
          //             MSXStockTradePrefs.setDepthBringAmount(value);
          //             setState(() {
          //               depthBringAmount = value;
          //             });
          //             XCMToast.success(context.l10n().set_success);
          //           },
          //           value: depthBringAmount)
          //     ],
          //   ),
          // ),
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
                      MSXStockTradePrefs.setContinuouslyPlacingOrders(value);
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
                  stockOrderLayout == 'left', () {
                if (stockOrderLayout == 'left') {
                  return;
                }
                setState(() {
                  stockOrderLayout = 'left';
                  MSXStockTradePrefs.setStockOrderLayout(stockOrderLayout);
                });
                XCMToast.success(context.l10n().set_success);
              }),
              const SizedBox(
                width: 20,
              ),
              _buildSettingIcon(
                  MsximageAsset.assetSvgMsxFuturesTradeLayoutOrderRight,
                  context.l10n().preferrence_setting_layout_order_right,
                  stockOrderLayout == 'right', () {
                if (stockOrderLayout == 'right') {
                  return;
                }
                setState(() {
                  stockOrderLayout = 'right';
                  MSXStockTradePrefs.setStockOrderLayout(stockOrderLayout);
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
            MSXStockTradePrefs.setLimitOrderPopup(model.value ?? false);
            setState(() {
              limitOrderPopup = model.value ?? false;
            });
          } else if (index == 1) {
            // 市价单
            MSXStockTradePrefs.setMarketOrderPopup(model.value ?? false);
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
                context.asset(MsximageAsset.assetSvgMsxIconsCommonArrowRight,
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
      child: SizedBox(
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
          style: context.cvColors().textFirst.s16W400,
        ),
        const SizedBox(
          width: 4,
        ),
        InkWell(
          onTap: onTap,
          child: SvgPicture.asset(
            context.assetNoDark(MsximageAsset.assetSvgMsxIconsFuturesIconInfo),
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
