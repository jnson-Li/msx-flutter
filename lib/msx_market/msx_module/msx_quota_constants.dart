import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_dateformat.dart';

class MSXQuotaConstants {
  static double sortTitleH = 1;

  /// 列表展示的涨跌幅，最大涨幅优化显示
  /// onChainMaxPriceChange 标的值是百分比，已经 * 100，所以需要使用 * 100后的值来做对比
  static double onChainMaxPriceChange = 99999;
  static String get onChainMaxDisplayPC {
    return MSXQuotaConstants.onChainMaxPriceChange.toDecimalString(
      scale: 0,
      isNeedGroupSeparator: true,
    ) ?? '99${MSXAppInfoManager().appInfo?.groupingSeparator ?? ','}999';
  }
}