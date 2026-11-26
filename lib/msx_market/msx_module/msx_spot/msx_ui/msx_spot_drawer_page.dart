import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_ui/msx_rwa_spot_drawer_search.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_ui/msx_rwa_spot_quota_page.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_spot_quota_page.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_drawer_search_widget.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_controller/msx_spot_drawer_seach_controller.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_controller/msx_spot_quota_page_controller.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';

/// 现货交易币种选择，侧边栏
/// 现货K线币种选择，侧边栏
class MSXSpotDrawer extends StatefulWidget {
  const MSXSpotDrawer({super.key, this.clickSymbolCallback,
      this.product = MSXSpotProduct.spot, this.rwaSymbols = const [],
      this.onRwaSymbolSelected, this.showHeader = true});

  final ValueChanged<Map<String, dynamic>>? clickSymbolCallback;
  final MSXSpotProduct product;
  final List<MSXSpotMarketConfig> rwaSymbols;
  final ValueChanged<String>? onRwaSymbolSelected;
  final bool showHeader;

  /// RWA 使用自己的交易对缓存，搜索规则与现货抽屉保持一致。
  static List<MSXSpotMarketConfig> filterRwaSymbols(
          List<MSXSpotMarketConfig> symbols, String keyword) =>
      msxFilterRwaDrawerSymbols(symbols, keyword);

  @override
  State<MSXSpotDrawer> createState() => MSX_JuSpotDrawerState();
}

class MSX_JuSpotDrawerState extends State<MSXSpotDrawer> {
  /// 和行情页、K 线弹层分开，关掉交易页抽屉时不会清掉另外两处的 controller。
  static const _rwaDrawerTag = 'rwa_trade_drawer';

  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  bool _showSearchLayer = false;
  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
    _focusNode = FocusNode();
    _focusNode.addListener(() {
      setState(() {
        _showSearchLayer = _focusNode.hasFocus || _controller.text.isNotEmpty;
      });
    });
    _controller.addListener(() {
      setState(() {
        _showSearchLayer = _focusNode.hasFocus || _controller.text.isNotEmpty;
      });
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _controller.dispose();
    if (Get.isRegistered<MSXSpotDrawerSeachController>(tag: 'drawer')) {
      Get.delete<MSXSpotDrawerSeachController>(tag: 'drawer');
    }
    if (Get.isRegistered<MSXSpotQuotaPageController>(tag: 'drawer')) {
      Get.delete<MSXSpotQuotaPageController>(tag: 'drawer');
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool showSearchLayer = _showSearchLayer;
    return ColoredBox(
      color: context.cvColors().layerModel,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.showHeader) const MSXCommonDialogHeaderWidget(),
          _getInputWidget(context),
          Expanded(
            child: widget.product == MSXSpotProduct.rwa
                ? _buildRwaBody(context)
                : IndexedStack(
              index: showSearchLayer ? 1 : 0,
              children: [
                MSXSpotQuotaPage(
                  isPopup: true,
                  inputKey: 'drawer',
                  clickSymbolCallback: widget.clickSymbolCallback,
                  // 首次展示抽屉时提前构建，避免首次点击时的构建抖动
                  key: const ValueKey('drawer_quota_page_prebuilt'),
                ),
                MSXSpotDrawerSeachWidget(
                  textInputController: _controller,
                  fromPageName: 'drawer',
                  inputKey: 'drawer',
                  clickSymbolCallback: widget.clickSymbolCallback,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 聚焦或输入后切到搜索层，取消后回到板块列表，和现货弹窗同一套切换。
  Widget _buildRwaBody(BuildContext context) {
    return IndexedStack(
      index: _showSearchLayer ? 1 : 0,
      children: [
        MSXRwaSpotQuotaPage(
          isPopup: true,
          inputKey: _rwaDrawerTag,
          onSymbolSelected: (symbol) {
            widget.onRwaSymbolSelected?.call(symbol);
          },
        ),
        MSXRwaSpotDrawerSearch(
          keyword: _controller.text,
          symbols: widget.rwaSymbols,
          tickerTag: _rwaDrawerTag,
          onSelected: widget.onRwaSymbolSelected,
        ),
      ],
    );
  }

  Widget _getInputWidget(BuildContext context) {
    final bool showCancel = _focusNode.hasFocus;
    final bool showClearIcon = _controller.text.isNotEmpty;
    // 弹窗搜索：高 40、圆角 999、输入框底 bgInput，文案 14 regular
    return Container(
      width: double.infinity,
      height: 40,
      padding: EdgeInsets.only(left: 16, right: showCancel ? 0 : 16),
      margin: const EdgeInsets.only(top: 12, bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              decoration: BoxDecoration(
                color: context.cvColors().bgInput,
                borderRadius: BorderRadius.circular(999),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              height: 40,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      focusNode: _focusNode,
                      style: context.cvColors().textFirst.s14W400,
                      decoration: InputDecoration(
                        isCollapsed: true,
                        border: InputBorder.none,
                        hintText: context.l10n().jc_search,
                        hintStyle: context.cvColors().textThird.s14W400,
                        counterText: "",
                        prefixIconConstraints: const BoxConstraints(maxHeight: 20),
                        prefixIcon: Container(
                          margin: const EdgeInsets.only(right: 6),
                          child: SvgPicture.asset(
                            context.assetNoDark(MsximageAsset.assetSvgMsxIconsIconSearch),
                            width: 20,
                            height: 20,
                            colorFilter: ColorFilter.mode(
                              context.cvColors().textThird,
                              BlendMode.srcATop,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (showClearIcon)
                    InkWell(
                      onTap: () {
                        _controller.text = "";
                      },
                      child: SvgPicture.asset(
                        context.asset(MsximageAsset.assetSvgMsxIconsSearchCleanIcon),
                        width: 20,
                        height: 20,
                        colorFilter: ColorFilter.mode(
                          context.cvColors().textThird,
                          BlendMode.srcATop,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (showCancel)
            InkWell(
              onTap: () {
                _controller.text = "";
                FocusManager.instance.primaryFocus?.unfocus();
                setState(() {
                  _showSearchLayer = false;
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  context.l10n().cancel,
                  style: context.cvColors().textFirst.s14W400,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
