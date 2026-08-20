import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_ui/msx_future_drawer_page.dart';

class MSXMarketFuture {
  /// 弹出合约币对选择页面（侧边栏）
  static Future<MSXFuturesSymbolModel?> openSpotDrawer({
    required BuildContext context,
  }) {
    return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context.cvColors().layerModel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(8),
        ),
      ),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height - 100,
      ),
      builder: (context) {
        return MSXFutureDrawer();
      },
    );
  }
}
