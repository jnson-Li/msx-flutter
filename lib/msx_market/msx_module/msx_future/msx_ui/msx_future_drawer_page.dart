import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_controller/msx_future_quota_page_controller.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_controller/msx_future_drawer_search_controller.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_ui/msx_future_quota_page.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_ui/msx_widget/msx_drawer/msx_future_drawer_search_widget.dart';

class MSXFutureDrawer extends StatefulWidget {
  const MSXFutureDrawer({
    super.key,
    this.coinType = MSXKlineMarketType.uType,
  });

  final MSXKlineMarketType coinType;

  @override
  State<MSXFutureDrawer> createState() => MSX_JuFutureDrawerState();
}

class MSX_JuFutureDrawerState extends State<MSXFutureDrawer> {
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
    if (Get.isRegistered<MSXFutureDrawerSearchController>(tag: 'drawer')) {
      Get.delete<MSXFutureDrawerSearchController>(tag: 'drawer');
    }
    if (Get.isRegistered<MSXFutureQuotaPageController>(tag: 'drawer')) {
      Get.delete<MSXFutureQuotaPageController>(tag: 'drawer');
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
              MSXFutureQuotaPage(
                isPopup: true,
                inputKey: 'drawer',
                // 首次展示抽屉时提前构建，避免首次点击时的构建抖动
                key: const ValueKey('drawer_quota_page_prebuilt'),
              ),
              Column(
                children: [
                  Container(
                    height: 16,
                    color: context.cvColors().layerModel,
                  ),
                  Expanded(
                    child: MSXFutureDrawerSearchWidget(
                      textInputController: _controller,
                      fromPageName: 'drawer',
                      inputKey: 'drawer',
                      coinType: widget.coinType,
                    ),
                  ),
                ],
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
