import 'package:dartx/dartx.dart';
import 'package:msx/cex_copy_trade/msx_copy_trade_enum.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';


///跟单的相关变量sp的存储
class MSXCopyTradePrefs {


  ///是否勾选不再提示,true:不提示，false：提示
  static void setNoTips({required bool select})  {

    MSXMMKVUtil.setBool('noTips', select);
  }

  ///获取是否勾选不再提示
  static bool getNoTips()  {

    var sp = MSXMMKVUtil.getBool('noTips');
    if (sp == null) {
      return false;
    }
    return sp;
  }

  ///是否勾选 可跟单的带单员
  static void setCanCopy(
      {required MSXCopyTradeType type, required bool select})  {

     MSXMMKVUtil.setBool(
        type == MSXCopyTradeType.futures ? 'futuresCanCopy' : 'spotCanCopy',
        select);
  }

  ///获取是否勾选 可跟单的带单员
  static bool getCanCopy({required MSXCopyTradeType type})  {

    var sp = MSXMMKVUtil.getBool(
        type == MSXCopyTradeType.futures ? 'futuresCanCopy' : 'spotCanCopy');
    if (sp == null) {
      return false;
    }
    return sp;
  }

  ///用户选择的时间
  static void setRecentDays(
      {required MSXCopyTradeType type, required MSXRecentDays recentDays})  {

     MSXMMKVUtil.setString(
        type == MSXCopyTradeType.futures ? 'futuresRecentDays' : 'spotRecentDays',
        recentDays.value);
  }

  ///获取 用户选择的时间
  static MSXRecentDays getRecentDays({required MSXCopyTradeType type})  {

    var sp = MSXMMKVUtil.getString(
        type == MSXCopyTradeType.futures ? 'futuresRecentDays' : 'spotRecentDays');
    if (sp == null) {
      return MSXRecentDays.last180Day;
    }
    return MSXRecentDays.fromString(sp) ?? MSXRecentDays.last180Day;
  }

  ///用户选择的排序类型
  static void setSortType(
      {required MSXCopyTradeType type,
      required MSXSortType sortType,
      required MSXSortDirection sortDirection})  {

     MSXMMKVUtil.setString(
        type == MSXCopyTradeType.futures ? 'futuresSortType' : 'spotSortType',
        sortType.value);
     MSXMMKVUtil.setString(
        type == MSXCopyTradeType.futures
            ? 'futuresSortDirection'
            : 'spotSortDirection',
        sortDirection.value);
  }

  ///获取用户选择的排序类型
  static Pair<MSXSortType, MSXSortDirection> getSortType(
      {required MSXCopyTradeType type})  {


    var sp = MSXMMKVUtil.getString(
        type == MSXCopyTradeType.futures ? 'futuresSortType' : 'spotSortType');

    MSXSortType sortType;
    if (sp == null) {
      sortType = MSXSortType.incomeRate;
    } else {
      sortType = MSXSortType.fromString(sp) ?? MSXSortType.incomeRate;
    }

    var sp2 = MSXMMKVUtil.getString(type == MSXCopyTradeType.futures
        ? 'futuresSortDirection'
        : 'spotSortDirection');
    MSXSortDirection sortDirection;
    if (sp2 == null) {
      sortDirection = MSXSortDirection.desc;
    } else {
      sortDirection = MSXSortDirection.fromString(sp2) ?? MSXSortDirection.desc;
    }
    return Pair(sortType, sortDirection);
  }
}
