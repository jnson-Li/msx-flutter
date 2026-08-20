import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_BaseGetxController.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_financial_model.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:get/get.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_financial_controller.dart';

class MSXWalletFinanicalCoinController extends MSXBaseGetxController{
   // 数据
   RxList<MSXFinanceCoinItem> list=<MSXFinanceCoinItem>[].obs;
   // 是否显示资产
   RxBool isShowAsset=false.obs;
   // 币种配置
   RxList<MSXCurrencyConfig?>? coinConfig=<MSXCurrencyConfig?>[].obs;
   // 转换数据单位
   RxString convertDataUnit=''.obs;
   MSXWalletFinancialController _mController = Get.find<MSXWalletFinancialController>();

   setParams(List<MSXFinanceCoinItem> list,
   bool isShowAsset,
   List<MSXCurrencyConfig?>? coinConfig,
   String convertDataUnit){
    this.list.value=list;
    this.isShowAsset.value=isShowAsset;
    if(coinConfig!=null){
    this.coinConfig?.value=coinConfig;
   }
    this.convertDataUnit.value=convertDataUnit;
   }

  /// 所有币种折算价格
   RxMap? currencyConvertMap = {}.obs;


   /// 获取所有币种折算价格
   Future<void> getCurrencyConvert() async {
      MSXWalletRepository().getCurrencyConvert().then((value) {
         if(value!=null) {
            currencyConvertMap?.value = value;
            update();
         }
      });
   }
   String judgeEyes(String str) {
      return _mController.blanceModel.value.isShowAsset.value ? str : "****";
   }

   /// 累计收益
   String cumulativeIncome({
      required MSXFinanceCoinChildProduct subItem,
   }) {
      final bool isHash = subItem.productType?.isHash ?? false;
      if (isHash) {
         // 云算力
         if (subItem.isMultiInterest == true) {
            // 为多种收益币种
            final totalProfitMulti = subItem.totalProfitMulti ?? [];
            List<String>? values = [];
            for (var element in totalProfitMulti) {
               values.add(
                   "${element?.value.toString().toDecimalString()}${element
                       ?.interestCurrency?.toUpperCase()}"
               );
            }
            return values.join(" + ");
         }
      }
      return "${subItem.totalProfit?.toDecimalString() ?? ""} ${subItem
          .interestCurrency?.toUpperCase() ?? ""}";
   }

}