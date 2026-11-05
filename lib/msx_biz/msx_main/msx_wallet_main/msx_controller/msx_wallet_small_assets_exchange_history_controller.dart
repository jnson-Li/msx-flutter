
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_small_assets_exchange_model.dart';
import 'package:msx/msx_common/msx_common_export.dart';

import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_small_assets_repository.dart';

class MSXWalletSmallAssetsToJuHistoryController extends GetxController {

  List<MSXSmallAssetToJuExchangeRecord> smallAssetExchangeList = [];
  int pageIndex = 1;
  int pageSize = 10;

  Future getSmallAssetExchangeList({
    bool isRefresh = false,
    bool showLoading = false,
  }) async {
    if (isRefresh) {
      pageIndex = 1;
    }
    if(showLoading) MSXLoading.show();
    await MSXWalletSmallAssetsJuRepository.smallAssetsExchangeRecords(
      pageIndex: pageIndex,
      pageSize: pageSize,
    ).then((List<MSXSmallAssetToJuExchangeRecord>? value) {
      pageIndex++;
      if(isRefresh){
        smallAssetExchangeList.clear();
      }
      if(value == null) return;
      smallAssetExchangeList.addAll(value);
      update();
    }).catchError((err){
      XCMToast.error(err.toString());
    }).whenComplete((){
      if(showLoading) MSXLoading.dismiss();
    });

  }
}
