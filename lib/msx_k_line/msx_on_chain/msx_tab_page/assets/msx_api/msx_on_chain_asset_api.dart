





import '../../../../../msx_common/msx_request/msx_http_request.dart';
import '../msx_model/msx_asset_list_model.dart';
import '../msx_model/msx_asset_position_list_model.dart';

class XCMOnChainAssetApi {


  //获取资产列表的接口
  static Future<List<XCMAssetListModel>?> getAssetList() async {
    // try {
    //   final resultJson = await MSXRequest().get(path: '/cedefi/private/api/ex/asset/list');
    //
    //   if (resultJson is List) {
    //     return resultJson.map((e) => XCMAssetListModel.fromJson(e)).toList();
    //   }
    //   ;
    // } catch (e) {}

    return null;
  }

  //获取资产列表的接口
  static Future<List<XCMAssetPositionListModel>?> getAssetPositionList() async {
    // try {
    //   final resultJson = await MSXRequest().get(path: '/cedefi/private/api/ex/asset/positions/list',);
    //   if (resultJson is List) {
    //     return resultJson.map((e) => XCMAssetPositionListModel.fromJson(e)).toList();
    //   }
    // } catch (e) {}

    return null;
  }

}