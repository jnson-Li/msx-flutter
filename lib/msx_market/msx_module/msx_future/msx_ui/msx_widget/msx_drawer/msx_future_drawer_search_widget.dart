import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_controller/msx_future_drawer_search_controller.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_ui/msx_widget/msx_drawer/msx_future_drawer_search_history.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_ui/msx_widget/msx_drawer/msx_future_drawer_search_list.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_ui/msx_widget/msx_drawer/msx_future_drawer_search_empty.dart';


class MSXFutureDrawerSearchWidget extends StatefulWidget {
  const MSXFutureDrawerSearchWidget({
    super.key,
    required this.textInputController,
    this.fromPageName = '',
    this.clickSymbolCallback,
    this.inputKey,
    required this.coinType,
  });


  final TextEditingController textInputController;
  final String fromPageName;
  final ValueChanged<Map<String, dynamic>>? clickSymbolCallback;
  final String? inputKey;
  final MSXKlineMarketType coinType;

  @override
  State<MSXFutureDrawerSearchWidget> createState() => MSX_JuFutureDrawerSearchWidgetState();
}

class MSX_JuFutureDrawerSearchWidgetState extends State<MSXFutureDrawerSearchWidget> {
  late MSXFutureDrawerSearchController controller;
  VoidCallback? _controllerListener;

  @override
  void initState() {
    super.initState();
    controller = _initController();
    _controllerListener = () {
      controller.setKeyword(widget.textInputController.text);
    };
    widget.textInputController.addListener(_controllerListener!);
  }

  @override
  void dispose() {
    if (_controllerListener != null) {
      widget.textInputController.removeListener(_controllerListener!);
    }
    // 清理控制器，避免下次打开抽屉出现重复WS监听
    if (Get.isRegistered<MSXFutureDrawerSearchController>(tag: widget.inputKey)) {
      Get.delete<MSXFutureDrawerSearchController>(tag: widget.inputKey);
    }
    super.dispose();
  }

  MSXFutureDrawerSearchController _initController() {
    if (Get.isRegistered<MSXFutureDrawerSearchController>(tag: widget.inputKey)) {
      return Get.find<MSXFutureDrawerSearchController>(tag: widget.inputKey);
    } else {
      return Get.put(MSXFutureDrawerSearchController(
        fromPageName: widget.fromPageName,
        coinType: widget.coinType,
      ), tag: widget.inputKey);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusScope.of(context).requestFocus(FocusNode()), 
      child: GetBuilder<MSXFutureDrawerSearchController>(
        init: _initController(),
        id: MSXFutureDrawerSearchController.contentTypeChange,
        builder: (MSXFutureDrawerSearchController c) {
          if (c.pageContentType == MSXDrawerSearchContentType.empty) {
            return const MSXFutureDrawerSearchEmpty();
          } else if (c.pageContentType == MSXDrawerSearchContentType.history) {
            return MSXFutureDrawerSearchHistory(controller: c);
          } else {
            return MSXFutureDrawerSearchList(
              controller: c,
              fromPageName: widget.fromPageName,
              inputKey: widget.inputKey,
            );
          }
        },
      ),
    );
  }
}
