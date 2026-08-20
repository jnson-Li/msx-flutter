import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_controller/msx_spot_drawer_seach_controller.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_controller/msx_spot_quota_page_controller.dart';
import 'package:msx/msx_market/msx_module/msx_stocks/msx_ui/msx_widgets/msx_stocks_drawer_search_widget.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stocks_data_controller.dart';
import 'package:msx/msx_stocks/msx_model/msx_stocks_market_model.dart';

import 'package:msx/msx_market/msx_module/msx_stocks/msx_ui/msx_stocks_quota_page.dart';

/// 股票交易币种选择，侧边栏
/// 股票K线币种选择，侧边栏
class MSXStocksDrawer extends StatefulWidget {
  const MSXStocksDrawer({super.key, this.clickSymbolCallback});

  final ValueChanged<MSXStocksMarketModel>? clickSymbolCallback;

  @override
  State<MSXStocksDrawer> createState() => MSX_JuStocksDrawerState();
}

class MSX_JuStocksDrawerState extends State<MSXStocksDrawer> {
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
    stocksDataController.detectCacheDataIsAvailable();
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
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const MSXCommonDialogHeaderWidget(),
        _getInputWidget(context),
        Expanded(
          child: IndexedStack(
            index: showSearchLayer ? 1 : 0,
            children: [
              MSXStocksQuotaPage(
                isPopup: true,
                inputKey: 'stocks_drawer',
                clickSymbolCallback: widget.clickSymbolCallback,
                // 首次展示抽屉时提前构建，避免首次点击时的构建抖动
                key: const ValueKey('drawer_quota_stocks_page_prebuilt'),
              ),
              MSXStocksDrawerSeachWidget(
                textInputController: _controller,
                inputKey: 'stocks_drawer',
                clickSymbolCallback: widget.clickSymbolCallback,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _getInputWidget(BuildContext context) {
    final bool showCancel = _focusNode.hasFocus;
    final bool showClearIcon = _controller.text.isNotEmpty;
    return Container(
      width: double.infinity,
      height: 36,
      padding: EdgeInsets.only(left: 16, right: showCancel ? 0 : 16),
      margin: const EdgeInsets.only(top: 16, bottom: 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              decoration: BoxDecoration(
                color: context.cvColors().bgSecond,
                borderRadius: BorderRadius.circular(18),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              height: 36,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      focusNode: _focusNode,
                      style: context.cvColors().textFirst.s14W500,
                      decoration: InputDecoration(
                        isCollapsed: true,
                        border: InputBorder.none,
                        hintText: context.l10n().jc_search,
                        hintStyle: context.cvColors().textThird.s14W500,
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
                      child: Container(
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
