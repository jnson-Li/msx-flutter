import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_k_line/msx_on_chain/msx_controller/msx_on_chain_k_line_controller.dart';


/// 最近成交列表Header
/// 时间   |   价格    |   数量
class MSXRecentlyTradeListHeader extends StatefulWidget {
  const MSXRecentlyTradeListHeader({super.key});

  @override
  State<MSXRecentlyTradeListHeader> createState() =>
      MSX_RecentlyTradeListHeaderState();
}

class MSX_RecentlyTradeListHeaderState extends State<MSXRecentlyTradeListHeader> {
  MSXOnChainKLineController kLineController = Get.find<MSXOnChainKLineController>();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 15, 20, 5),
      child: Obx(() {
        String symbol = kLineController.symbol.value;
        return Row(
          children: [
            Expanded(
              child: Text(
                context.l10n().time,
                style: context.cvColors().textSecond.s12W400,
              ),
            ),
            Expanded(
              child: Text(
                '${context.l10n().price}(USDT)',
                textAlign: TextAlign.center,
                style: context.cvColors().textSecond.s12W400,
              ),
            ),
            Expanded(
              child: Text(
                '${context.l10n().count}(${symbol})',
                textAlign: TextAlign.end,
                style: context.cvColors().textSecond.s12W400,
              ),
            ),
          ],
        );
      }),
    );
  }
}
