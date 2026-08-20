import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_analysis_profit_loss/msx_utils/msx_analysis_data_utils.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_profit_loss_analysis_model.dart';


class MSXWalletBalanceModel {
  ///总资产
  RxString totalAssetsAmount = "0.00".obs;
  ///总资产折合
  RxString totalAssetsConvertAmount = "0.00".obs;
  /// 盈亏数据
  Rx<MSXProfitLossAnalysisModel> profitStats=MSXProfitLossAnalysisModel().obs;
  ///当前法币
  RxString fiatConvert = ''.obs;
  ///当前货币
  RxString coinCovert = ''.obs;
  ///是否显示资金
  RxBool isShowAsset = true.obs;
  ///总览模块下的内容
  RxString todayProfitLossAmount = profitLossZeroString().obs;
  ///L线图类型 0小图 1大图
  RxInt kCartType=0.obs;

}