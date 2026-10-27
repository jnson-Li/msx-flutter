import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_k_line/msx_on_chain/msx_controller/msx_on_chain_k_line_controller.dart';
import 'package:msx/msx_k_line/msx_on_chain/msx_tab_page/msx_recently_trade/msx_recently_trade_list.dart';
import 'package:msx/msx_k_line/msx_on_chain/msx_tab_page/msx_recently_trade/msx_recently_trade_list_header.dart';

class MSXRecentlyTradeWidget extends StatefulWidget {
  const MSXRecentlyTradeWidget({
    super.key,
    required this.address,
    required this.chain,
  });

  /// 地址
  final String? address;

  /// 链
  final String? chain;

  @override
  State<MSXRecentlyTradeWidget> createState() => MSX_RecentlyTradeWidgetState();
}

class MSX_RecentlyTradeWidgetState extends State<MSXRecentlyTradeWidget>
    with AutomaticKeepAliveClientMixin {
  MSXOnChainKLineController kLineController = Get.find();

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return SingleChildScrollView(
      child: Column(
        children: [
          const MSXRecentlyTradeListHeader(),
          MSXRecentlyTradeList(
            key: ValueKey(widget.address),
            address: widget.address ?? '',
            chain: widget.chain ?? '',
          ),
        ],
      ),
    );
  }

  @override
  bool get wantKeepAlive => true;
}
