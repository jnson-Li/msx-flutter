import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_futures_pair_selection.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_ui/msx_future_drawer_page.dart';

class MSXMarketFuture {
  /// 弹出合约币对选择页面（侧边栏）
  static Future<MSXFuturesPairSelection?> openSpotDrawer({
    required BuildContext context,
    MSXKlineMarketType initialMarketType = MSXKlineMarketType.uType,
  }) {
    return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context.cvColors().layerModel,
      // 顶部左右圆角 12。不裁切时列表底色会把圆角盖成直角。
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(12),
        ),
      ),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height - 100,
      ),
      builder: (context) {
        return MSXFutureDrawer(
          initialMarketType: initialMarketType,
        );
      },
    );
  }
}
