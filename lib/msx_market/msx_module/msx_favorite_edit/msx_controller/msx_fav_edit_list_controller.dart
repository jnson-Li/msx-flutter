import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_quota_repo.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_quota_event.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_api/msx_on_chain_quota_api.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';

class MSXFavEditListController extends GetxController {
  MSXFavEditListController({
    required this.bizType,
  });

  /// 一级tab类型（all、spot、future、on_chain）
  final MSXBizType bizType;

  late MSXQuotaRepo _quotaRepository;

  late MSXFuturesQuotaRepo _futuresQuotaRepository;

  RxList<MSXSpotSymbolStar?> symbolList = <MSXSpotSymbolStar?>[].obs;

  /// 是否全部选中
  RxBool isAllSelect = false.obs;

  /// 至少有一个选中
  RxBool atLeastOneSelect = false.obs;

  /// 判断是否全部选中
  bool get _isAllSelect {
    return symbolList.all((element) => element?.isSelect == true);
  }

  /// 判断至少有一个选中了
  bool get _atLeastOneSelect {
    return symbolList.any((element) => element?.isSelect == true);
  }

  @override
  void onInit() {
    super.onInit();

    _quotaRepository = MSXQuotaRepo();
    _futuresQuotaRepository = MSXFuturesQuotaRepo();
    _obtainSymbolList();
  }

  /// 获取bizType类型下收藏列表数据
  void _obtainSymbolList() {
    if (bizType == MSXBizType.spot) {
      _quotaRepository.obtainOptionalList().then((value) {
        value?.let((self) => symbolList.addAll(self));
      });
    } else if (bizType == MSXBizType.futures) {
      _futuresQuotaRepository.getOptionalList().then((value) {
        value?.let((self) => symbolList.addAll(self));
      });
    } else {
      MSXOnChainQuotaApi.getOptionalQuotaLists({'chain': 'all'})
          .then((value) {
        symbolList.value = value
            ?.map((e) =>
            MSXSpotSymbolStar(
                symbol: e.symbol,
                symbolDisplayName: e.symbol,
                onChainQuotaModel: e))
            .toList() ??
            [];
      });
    }
  }

  /// 改变单个选中状态
  void changeSingle({required MSXSpotSymbolStar? bean, required bool value}) {
    bean?.isSelect = value;
    isAllSelect.value = _isAllSelect;
    atLeastOneSelect.value = _atLeastOneSelect;
    symbolList.refresh();
  }

  /// 改变全部
  void changeAll(bool value) {
    for (var element in symbolList) {
      element?.isSelect = value;
    }
    isAllSelect.value = value;
    atLeastOneSelect.value = value;
    symbolList.refresh();
  }

  /// 置顶
  void singleTop({required MSXSpotSymbolStar? bean}) {
    symbolList.remove(bean);
    symbolList.insert(0, bean);
    symbolList.refresh();
    updateFavorite();
  }

  /// 拖拽重排
  void reOrder({required int oldIndex, required int newIndex}) {
    if (oldIndex < newIndex) {
      newIndex -= 1;
    }
    symbolList.insert(
      newIndex,
      symbolList.removeAt(oldIndex),
    );
    updateFavorite();
  }

  /// 删除操作
  void deleteData() {
    var list = symbolList.filter((element) {
      return element?.isSelect != true;
    }).toList();
    symbolList.value = list;
    isAllSelect.value = _isAllSelect;
    atLeastOneSelect.value = _atLeastOneSelect;
    symbolList.refresh();
    updateFavorite();
  }

  /// 更新行情数据
  void updateFavorite() {
    final spotList = bizType == MSXBizType.spot ? symbolList : null;
    final futureList = bizType == MSXBizType.futures ? symbolList : null;
    final onChainList = bizType == MSXBizType.onChain ? symbolList : null;
    _quotaRepository
        .updateOptionalLists(spotList, futureList, onChainList)
        .then((value) {
      eventBus.fire(MSXQuotaEvent());
    });
  }
}
