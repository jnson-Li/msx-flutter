import 'package:msx/msx_untils/msx_mmkv_util.dart';


const String chooseP2pFait = 'chooseP2pFait';
const String P2P_PRICE_NOTIFICATION_FAIT_KEY =
    'P2P_PRICE_NOTIFICATION_FAIT_KEY';

///缓存用户上次选择的法币
void setChooseP2pFait({required String fait}) {
  // LocalDataStore().setString(chooseP2pFait, fait);
  MSXMMKVUtil.setString(chooseP2pFait, fait);
}

///获取上次用户缓存的选择的法币
Future<String?> getChooseP2pFait() async {
  // String? fait = await LocalDataStore().getString(chooseP2pFait);
  String? fait = MSXMMKVUtil.getString(chooseP2pFait);
  return fait;
}

///缓存用户上次选择的法币
void SetLocalPriceNotificationP2pFait({required String fait}) {
  // LocalDataStore().setString(P2P_PRICE_NOTIFICATION_FAIT_KEY, fait);
  MSXMMKVUtil.setString(P2P_PRICE_NOTIFICATION_FAIT_KEY, fait);
}

///获取上次用户缓存的选择的法币
Future<String?> GetLocalPriceNotificationP2pFait() async {
  String? fait =
      // await LocalDataStore().getString(P2P_PRICE_NOTIFICATION_FAIT_KEY);
  MSXMMKVUtil.getString(P2P_PRICE_NOTIFICATION_FAIT_KEY);
  return fait;
}
