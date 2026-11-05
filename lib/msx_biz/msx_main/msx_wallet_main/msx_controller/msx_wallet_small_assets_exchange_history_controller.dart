import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_small_assets_exchange_model.dart';
import 'package:msx/msx_common/msx_common_export.dart';

import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_small_assets_repository.dart';

class MSXWalletSmallAssetsExchangeHistoryController extends GetxController {
  List<MSXSmallAssetExchangeRecord> smallAssetExchangeList = [];
  int pageIndex = 1;
  int pageSize = 10;

  Future getSmallAssetExchangeList({
    bool isRefresh = false,
    bool showLoading = false,
  }) async {
    if (isRefresh) {
      pageIndex = 1;
    }
    if (showLoading) MSXLoading.show();
    await MSXWalletSmallAssetsRepository.smallAssetsExchangeRecords(
      pageIndex: pageIndex,
      pageSize: pageSize,
    ).then((List<MSXSmallAssetExchangeRecord>? value) {
      pageIndex++;
      if (isRefresh) {
        smallAssetExchangeList.clear();
      }
      if (value == null) return;
      smallAssetExchangeList.addAll(value);
      update();
    }).catchError((err) {
      XCMToast.error(err.toString());
    }).whenComplete(() {
      if (showLoading) MSXLoading.dismiss();
    });
  }
}
