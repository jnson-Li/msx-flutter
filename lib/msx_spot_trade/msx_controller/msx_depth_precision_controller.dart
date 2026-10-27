import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class MSXDepthPrecisionController extends ChangeNotifier {
  String? currentPrecision;

  setCurrentPrecision(String? precision) {
    currentPrecision = precision;
    notifyListeners();
    currentPrecision = null;
  }
}

/// 是否需要把盘口步进重置为最小档位。
/// 除了强制重置和首次进入，旧步进不在当前市场档位列表里时也要重置，
/// 避免切换市场或切回交易页后停留在无效步进上。
bool shouldResetDepthPrecision({
  required List<String> precisionList,
  required String? currentPrecision,
  required bool force,
}) {
  if (precisionList.isEmpty) return false;
  return force ||
      currentPrecision == null ||
      !precisionList.contains(currentPrecision);
}

/// 计算盘口实际选中的步进。
/// 优先使用组件内用户最近一次选择，其次使用页面持有的权威值，
/// 最后回退到档位列表首项；盘口组件重建后本地值会清空，据此恢复默认选中态。
String resolveSelectedDepthPrecision({
  required List<String> precisionList,
  required String localPrecision,
  String? pagePrecision,
}) {
  if (precisionList.contains(localPrecision)) {
    return localPrecision;
  }
  if (pagePrecision != null && precisionList.contains(pagePrecision)) {
    return pagePrecision;
  }
  return precisionList.isNotEmpty ? precisionList.first : localPrecision;
}
