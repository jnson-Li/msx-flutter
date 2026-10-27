import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_ui/msx_rwa_futures_drawer_search.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_ui/msx_rwa_futures_quota_page.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_spot_drawer_page.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';

/// 从底部弹出 RWA 交易对列表。现货和合约都带搜索框，聚焦后切到搜索层。
Future<String?> showMSXRwaKlineSymbolSheet({
  required BuildContext context,
  required MSXKlineMarketType marketType,
}) {
  final bool isSpot = marketType == MSXKlineMarketType.stock;
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    isDismissible: true,
    barrierColor: context.cvColors().toastBackground,
    backgroundColor: context.cvColors().layerModel,
    // 顶部左右圆角 12。不裁切时列表底色会把圆角盖成直角。
    clipBehavior: Clip.antiAlias,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
    ),
    builder: (sheetContext) {
      // 高度对齐现货、合约切换弹层，顶部留出状态栏和一点间距。
      return SizedBox(
        height: MediaQuery.sizeOf(sheetContext).height - 100,
        child: isSpot
            ? _MSXRwaKlineSpotSheet(
                onSelected: (symbol) {
                  Navigator.of(sheetContext).pop(symbol);
                },
              )
            : _MSXRwaKlineFuturesSheet(
                onSelected: (symbol) {
                  Navigator.of(sheetContext).pop(symbol);
                },
              ),
      );
    },
  );
}

/// 详情页现货弹层直接用交易抽屉，搜索框、取消和列表切换与币币详情一致。
class _MSXRwaKlineSpotSheet extends StatefulWidget {
  const _MSXRwaKlineSpotSheet({required this.onSelected});

  final ValueChanged<String> onSelected;

  @override
  State<_MSXRwaKlineSpotSheet> createState() => _MSXRwaKlineSpotSheetState();
}

class _MSXRwaKlineSpotSheetState extends State<_MSXRwaKlineSpotSheet> {
  List<MSXSpotMarketConfig> _symbols = const [];

  @override
  void initState() {
    super.initState();
    final market = MSXSpotMarketConfigRepository.forProduct(MSXSpotProduct.rwa);
    _symbols = market.getAllMarketConfig();
    _loadSymbols(market);
  }

  /// 缓存为空时补一次交易对，搜索才能按名称过滤。
  Future<void> _loadSymbols(MSXSpotMarketConfigRepository market) async {
    try {
      await market.ensureMarketConfigReady();
      if (!mounted) {
        return;
      }
      setState(() {
        _symbols = market.getAllMarketConfig();
      });
    } catch (error, stackTrace) {
      logger.e('RWA现货详情弹层交易对加载失败', error: error, stackTrace: stackTrace);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MSXSpotDrawer(
      product: MSXSpotProduct.rwa,
      rwaSymbols: _symbols,
      onRwaSymbolSelected: widget.onSelected,
    );
  }
}

/// 合约弹层：搜索框样式对齐现货和合约抽屉，结果只过滤 RWA 合约。
class _MSXRwaKlineFuturesSheet extends StatefulWidget {
  const _MSXRwaKlineFuturesSheet({required this.onSelected});

  final ValueChanged<String> onSelected;

  @override
  State<_MSXRwaKlineFuturesSheet> createState() =>
      _MSXRwaKlineFuturesSheetState();
}

class _MSXRwaKlineFuturesSheetState extends State<_MSXRwaKlineFuturesSheet> {
  static const _drawerTag = 'rwa_kline_futures_drawer';

  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  bool _showSearchLayer = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
    _focusNode = FocusNode();
    _focusNode.addListener(_syncSearchLayer);
    _controller.addListener(_syncSearchLayer);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_syncSearchLayer);
    _controller.removeListener(_syncSearchLayer);
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  /// 每次输入都刷新搜索层，清掉文字或失焦后再回到板块列表。
  void _syncSearchLayer() {
    if (!mounted) {
      return;
    }
    setState(() {
      _showSearchLayer = _focusNode.hasFocus || _controller.text.isNotEmpty;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.cvColors().layerModel,
      child: Column(
        children: [
          const MSXCommonDialogHeaderWidget(),
          _searchField(context),
          Expanded(
            child: IndexedStack(
              index: _showSearchLayer ? 1 : 0,
              children: [
                MSXRwaFuturesQuotaPage(
                  isPopup: true,
                  inputKey: _drawerTag,
                  onSymbolSelected: widget.onSelected,
                ),
                MSXRwaFuturesDrawerSearch(
                  keyword: _controller.text,
                  tickerTag: _drawerTag,
                  onSelected: widget.onSelected,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 搜索框：高 40、圆角 999、底色 bgInput，和现货、合约弹层一致。
  Widget _searchField(BuildContext context) {
    final showCancel = _focusNode.hasFocus;
    final showClearIcon = _controller.text.isNotEmpty;
    return Container(
      width: double.infinity,
      height: 40,
      padding: EdgeInsets.only(left: 16, right: showCancel ? 0 : 16),
      margin: const EdgeInsets.only(top: 12, bottom: 4),
      child: Row(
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
                        counterText: '',
                        prefixIconConstraints:
                            const BoxConstraints(maxHeight: 20),
                        prefixIcon: Container(
                          margin: const EdgeInsets.only(right: 6),
                          child: SvgPicture.asset(
                            context.assetNoDark(
                              MsximageAsset.assetSvgMsxIconsIconSearch,
                            ),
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
                        _controller.text = '';
                      },
                      child: SvgPicture.asset(
                        context.asset(
                          MsximageAsset.assetSvgMsxIconsSearchCleanIcon,
                        ),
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
                _controller.text = '';
                FocusManager.instance.primaryFocus?.unfocus();
                setState(() {
                  _showSearchLayer = false;
                });
              },
              child: Padding(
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
