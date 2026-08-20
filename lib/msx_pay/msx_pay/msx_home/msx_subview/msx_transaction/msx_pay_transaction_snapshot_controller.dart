import 'package:msx/msx_apis/msx_pay/msx_pay_respository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_transaction.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_subview/msx_pay_home_child_base_controller.dart';

class MSXPayTransactionSnapshotController extends MSXPayHomeChildBaseController {
  final transactions = <MSXPayTransactionModel>[].obs;
  final networkRepository = MSXPayRepository();
  RxBool isShowMoreButton = false.obs;
  var isInitTransactionNetworkLoaded = true.obs;
  MSXUserInfoModel? userInfoModel;

  onInit() {
    userInfoModel = MSXUserInfoManager().getUserInfo();
    fetchNewTransferRecord(isInit: true);
    super.onInit();
  }

  // Got new transfer record for home display
  Future fetchNewTransferRecord({bool isInit = false}) async {
    if (isInit == true) {
      isInitTransactionNetworkLoaded.value = false;
    }
    final result = await networkRepository.fetchAccountFundHistory(pageSize: 11);
    transactions.clear();
    transactions.addAll(result);
    isShowMoreButton.value = result.length > 10;
    isInitTransactionNetworkLoaded.value = true;
  }

  @override
  Future<void> pullRefreshData() async {
    // TODO: implement pullRefreshData
    await fetchNewTransferRecord();
  }
}
