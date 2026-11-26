import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_controller/msx_future_quota_page_controller.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_controller/msx_future_drawer_search_controller.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_ui/msx_future_quota_page.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_ui/msx_widget/msx_drawer/msx_future_drawer_search_widget.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_futures_pair_selection.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_data/msx_rwa_futures_market.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_quota_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_ui/msx_rwa_futures_drawer_search.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_ui/msx_rwa_futures_quota_page.dart';

class MSXFutureDrawer extends StatefulWidget {
  const MSXFutureDrawer({
    super.key,
    this.initialMarketType = MSXKlineMarketType.uType,
    this.showHeader = true,
  });

  final MSXKlineMarketType initialMarketType;
  final bool showHeader;

  @override
  State<MSXFutureDrawer> createState() => MSX_JuFutureDrawerState();
}

class MSX_JuFutureDrawerState extends State<MSXFutureDrawer> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  bool _showSearchLayer = false;
  // 每次打开弹窗拥有独立的页面订阅范围；列表和搜索在同一弹窗内共享此标签，
  // 两次弹窗动画重叠时，旧弹窗销毁不会删除新弹窗的页面 Controller。
  static int _nextRwaDrawerId = 0;
  final String _rwaPageTag = 'trade_rwa_drawer_${_nextRwaDrawerId++}';
  late final MSXKlineMarketType _searchMarketType = widget.initialMarketType;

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
    // RWA 的页面资源由其子页释放，不删除其他普通合约弹窗的全局标签。
    if (widget.initialMarketType != MSXKlineMarketType.rwaFutures) {
      if (Get.isRegistered<MSXFutureDrawerSearchController>(tag: 'drawer')) {
        Get.delete<MSXFutureDrawerSearchController>(tag: 'drawer');
      }
      if (Get.isRegistered<MSXFutureQuotaPageController>(tag: 'drawer')) {
        Get.delete<MSXFutureQuotaPageController>(tag: 'drawer');
      }
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool showSearchLayer = _showSearchLayer;
    final bool isRwa =
        widget.initialMarketType == MSXKlineMarketType.rwaFutures;
    return ColoredBox(
      color: context.cvColors().layerModel,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.showHeader) const MSXCommonDialogHeaderWidget(),
          _getInputWidget(context),
          Expanded(
            child: IndexedStack(
              index: showSearchLayer ? 1 : 0,
              children: [
                // RWA 选择器使用专属行情目录，选择后将带 RWA 市场类型返回交易页。
                if (isRwa)
                  MSXRwaFuturesQuotaPage(
                    isPopup: true,
                    inputKey: _rwaPageTag,
                    onSymbolSelected: (symbol) =>
                        _returnRwaSelection(context, symbol),
                  )
                else
                  const MSXFutureQuotaPage(
                    isPopup: true,
                    inputKey: 'drawer',
                    // 首次展示抽屉时提前构建，避免首次点击时的构建抖动
                    key: ValueKey('drawer_quota_page_prebuilt'),
                  ),
                Column(
                  children: [
                    Container(
                      height: 16,
                      color: context.cvColors().layerModel,
                    ),
                    Expanded(
                      child: isRwa
                          ? MSXRwaFuturesDrawerSearch(
                              key: ValueKey(_searchMarketType),
                              keyword: _controller.text,
                              tickerTag: _rwaPageTag,
                              onSelected: (symbol) =>
                                  _returnRwaSelection(context, symbol),
                            )
                          : MSXFutureDrawerSearchWidget(
                              key: ValueKey(_searchMarketType),
                              textInputController: _controller,
                              fromPageName: 'drawer',
                              inputKey: 'drawer',
                              coinType: _searchMarketType,
                            ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _returnRwaSelection(BuildContext context, String symbol) async {
    try {
      final repository = MSXRwaFuturesQuotaRepository();
      final cached = repository.cachedSymbol(symbol);
      final key = msxRwaFuturesSymbolKey(symbol);
      // 缓存目录已足够回传市场身份；选择币对不等待板块和图标补齐。
      final symbolModel = cached ?? (await repository.load()).symbols.firstWhereOrNull(
        (item) => msxRwaFuturesSymbolKey(item.symbol) == key,
      );
      if (symbolModel == null || !context.mounted) {
        return;
      }
      Navigator.of(context).pop(MSXFuturesPairSelection.rwa(symbolModel));
    } catch (error, stackTrace) {
      logger.e(
        'RWA合约选择币对返回交易页失败 symbol=$symbol',
        error: error,
        stackTrace: stackTrace,
      );
    }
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
                        prefixIconConstraints:
                            const BoxConstraints(maxHeight: 20),
                        prefixIcon: Container(
                          margin: const EdgeInsets.only(right: 6),
                          child: SvgPicture.asset(
                            context.assetNoDark(
                                MsximageAsset.assetSvgMsxIconsIconSearch),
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
                        context.asset(
                            MsximageAsset.assetSvgMsxIconsSearchCleanIcon),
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
