import 'package:get/get.dart';

import 'package:msx/msx_pay/msx_p2p/msx_repository/msx_p2p_repository.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_quick_message/msx_model/msx_p2p_quick_message_model.dart';

const int TradeType_sell = 0;
const int TradeType_buy = 1;

class MSXP2pQuickMessageController extends GetxController {
  final _p2pRepository = MSXP2pRepository();
  var isInitLoading = true.obs;

  Rx<MSXP2pQuickMessageModel> sellQuickMessage =
      MSXP2pQuickMessageModel(tradeType: TradeType_sell).obs;
  Rx<MSXP2pQuickMessageModel> buyQuickMessage =
      MSXP2pQuickMessageModel(tradeType: TradeType_buy).obs;

  @override
  void onInit() async {
    // TODO: implement onInit
    super.onInit();
    await refreshQuickMessages();
    isInitLoading.value = false;
  }

  Future refreshQuickMessages() async {
    await Future.delayed(const Duration(seconds: 2));
    final result = await _p2pRepository.getQuickMessages();
    if (result != null) {
      result.forEach((e) {
        if (e.tradeType == 0) {
          //卖
          sellQuickMessage.value = e;
        }
        if (e.tradeType == 1) {
          //买
          buyQuickMessage.value = e;
        }
      });
    }
  }

  Future<MSXP2pQuickMessageModel?> addQuickMessages(
      int tradeType, String content) async {
    final result = await _p2pRepository.addQuickMessages(tradeType, content);
    if (result != null) {
      if (tradeType == TradeType_sell) {
        //卖
        sellQuickMessage.value = result;
      } else if (tradeType == TradeType_buy) {
        //买
        buyQuickMessage.value = result;
      }
    }
    return result;
  }

  Future<bool> updateQuickMessages(int id, String content) async {
    await Future.delayed(const Duration(seconds: 2));
    // return true;
    final result = await _p2pRepository.updateQuickMessages(id, content);
    if (result) {
      if (id == sellQuickMessage.value.id) {
        //卖
        sellQuickMessage.value.content = content;
      } else if (id == buyQuickMessage.value.id) {
        //买
        buyQuickMessage.value.content = content;
      }
    }
    return result;
  }

  Future<bool> removeQuickMessages(int id) async {
    final result = await _p2pRepository.removeQuickMessages(id);
    if (result) {
      if (id == sellQuickMessage.value.id) {
        //卖
        sellQuickMessage.value =
            MSXP2pQuickMessageModel(tradeType: TradeType_sell);
      } else if (id == buyQuickMessage.value.id) {
        //买
        buyQuickMessage.value = MSXP2pQuickMessageModel(tradeType: TradeType_buy);
      }
    }
    return result;
  }
}
