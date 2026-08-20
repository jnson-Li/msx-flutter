import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:get/get_rx/src/rx_types/rx_types.dart';
import 'package:msx/msx_web3_wallet/msx_models/msx_address_book_data.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';

class MSXWeb3AddressBookController extends MSXBaseController{


   RxList<MSXAddressBook> listItem = <MSXAddressBook>[].obs;

   Future getAddressBookList() async{
      listItem.value = await MSXWeb3AccountService.ins.getAddressBookListData();
   }
}