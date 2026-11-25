


import 'package:get/get_state_manager/src/simple/get_controllers.dart';

import '../../../../msx_manager/msx_user_info_manager.dart';
import 'msx_api/msx_on_chain_asset_api.dart';
import 'msx_model/msx_asset_list_model.dart';
import 'msx_model/msx_asset_position_list_model.dart';

class XCMUserAssetController extends GetxController {


  List<XCMAssetListModel> assetList = [];
  List<XCMAssetPositionListModel> assetPositionList = [];

  
  Future<void> getUserAsset() async {
    if (MSXUserInfoManager().isLogin()) {
      List<XCMAssetListModel>? result = await XCMOnChainAssetApi.getAssetList();

      assetList.clear();
      assetList.addAll(
        result ?? [],
      );

      update();
    }
    // assetList.add(XCMAssetListModel('SOL', 'SOLANA', '1111', '10000', '111', ''));
    // assetList.add(XCMAssetListModel('SOL', 'SOLANA', '222222', '22222', '111', ''));
    // assetList.add(XCMAssetListModel('SOL', 'SOLANA', '33333', '33333', '111', ''));
    // update();
  }

  Future<void> getUserAssetPosition() async {
    if (MSXUserInfoManager().isLogin()) {
      List<XCMAssetPositionListModel>? result = await XCMOnChainAssetApi.getAssetPositionList();

      assetPositionList.clear();
      assetPositionList.addAll(result ?? []);

      update();
    }
    // assetPositionList.add(XCMAssetPositionListModel('SOL', 'SOLANA',
    //     'dasdfasd', 'SOLANA', '23232', '4444', '34343', '34343', '0.1', '0.2', '11', '', ''));
    // assetPositionList.add(XCMAssetPositionListModel('SOL2', 'SOLANA2',
    //     'dasdfasd', 'SOLANA2', '1312', '3343', '655', '787', '0.3', '0.5', '1000', '', ''));
  }

}