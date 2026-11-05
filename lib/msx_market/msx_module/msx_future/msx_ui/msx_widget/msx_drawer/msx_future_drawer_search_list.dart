import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_controller/msx_future_drawer_search_controller.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_ui/msx_widget/msx_drawer/msx_future_drawer_search_list_item.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';

class MSXFutureDrawerSearchList extends StatefulWidget {
  const MSXFutureDrawerSearchList({
    super.key,
    required this.controller,
    required this.fromPageName,
    this.inputKey,
  });

  final MSXFutureDrawerSearchController controller;
  final String fromPageName;
  final String? inputKey;

  @override
  State<MSXFutureDrawerSearchList> createState() => MSX_JuFutureDrawerSearchListState();
}

class MSX_JuFutureDrawerSearchListState extends State<MSXFutureDrawerSearchList> {
  late MSXFutureDrawerSearchController _controller;

  @override
  void initState() {
    super.initState();

    _controller = widget.controller;
  }

  @override
  Widget build(BuildContext context) {
    final window = WidgetsBinding.instance.platformDispatcher.views.first;
    final double statusBarHeight = window.viewPadding.bottom / window.devicePixelRatio;
    return GetBuilder(
      tag: widget.inputKey,
      id: MSXFutureDrawerSearchController.searchListUpdate,
      builder: (MSXFutureDrawerSearchController c) {
        return ListView.builder(
          padding: EdgeInsets.only(bottom: statusBarHeight),
          // 行高与弹层板块列表一致，结果行透明铺在弹层底色上。
          itemExtent: msxFuturePopupRowHeight,
          shrinkWrap: true,
          itemCount: c.filterData.length,
          itemBuilder: _itemBuilder,
        );
      },
    );
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    final MSXFuturesQuotaListBean infoItem = _controller.filterData[index];
    return MSXFutureDrawerSearchListItem(
      controller: _controller,
      coinType: _controller.coinType,
      infoItem: infoItem,
    );
  }
}
