
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_small_assets_to_ju_model.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:get/get_state_manager/src/simple/get_controllers.dart';

import 'package:msx/msx_biz/msx_main/msx_index.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_small_assets_ju_repository.dart';

class MSXWalletSmallAssetsToJuHistoryController extends GetxController {

  List<MSXSmallAssetToJuExchangeRecord> smallAssetToJuList = [];
  int pageIndex = 1;
  int pageSize = 10;

  Future getSmallAssetToJuList({
    bool isRefresh = false,
    bool showLoading = false,
  }) async {
    if (isRefresh) {
      pageIndex = 1;
    }
    if(showLoading) MSXLoading.show();
    await MSXWalletSmallAssetsJuRepository.smallAssetsToJuRecords(
      pageIndex: pageIndex,
      pageSize: pageSize,
    ).then((List<MSXSmallAssetToJuExchangeRecord>? value) {
      pageIndex++;
      if(isRefresh){
        smallAssetToJuList.clear();
      }
      if(value == null) return;
      smallAssetToJuList.addAll(value);
      update();
    }).catchError((err){
      XCMToast.error(err.toString());
    }).whenComplete((){
      if(showLoading) MSXLoading.dismiss();
    });

  }
}
