import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_api/msx_on_chain_quota_api.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_quota_model.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_controller/msx_fav_on_chain_list_controller.dart';
import 'package:get/get.dart';
import 'package:msx/msx_events_track/msx_events_constant.dart';
import 'package:msx/msx_events_track/msx_events_track_util.dart';

class MSXSearchOnChainController extends GetxController {

  static const String onChainQuotaListUpdate = 'onChainSearchListUpdate';

  List<MSXOnChainQuotaModel> listData = [];

  int pageNo = 1;
  int pageSize = 20;

  String orderBy = '';
  String orderType = '';

  String keyword = '';
  bool hasNext = true;
  bool loadingComplete = false;

  @override
  void onReady() {
    favOnChainController.addListenerId(
      MSXFavOnChainController.onChainOptionalQuotaListUpdate,
      onOptionListUpdate,
    );
    super.onReady();
  }

  void onClose() {
    favOnChainController.removeListenerId(
      MSXFavOnChainController.onChainOptionalQuotaListUpdate,
      onOptionListUpdate,
    );
    super.onClose();
  }

  void onOptionListUpdate() {
    Future.microtask(() {
      update([onChainQuotaListUpdate]);
    });
  }

  Future<void> loadData(bool isRefresh, String? fromPageName) async {

    if (keyword.isEmpty) {
      listData.clear();
      loadingComplete = false;
      update([onChainQuotaListUpdate]);
      return;
    }

    if (isRefresh) {
      pageNo = 1;
    } else {
      pageNo++;
    }

    Map<String, dynamic> map = {};

    map['pageNum'] = pageNo;
    map['pageSize'] = pageSize;
    map['chain'] = 'all';
    map['keyword'] = keyword;

    /// 处理防止先显示数据后面又变成没数据的问题
    /// 返回的uri中keyword和当前内存中的keyword不一致时不做处理
    final pairResult = await MSXOnChainQuotaApi.searchLists(map);
    if (pairResult.first != keyword) {
      return;
    }

    MSXOnChainQuotaList? result = pairResult.second;

    if (isRefresh) {
      listData.clear();
    }
    if (result?.items?.isNotEmpty ?? false) {
      listData.addAll(result?.items ?? []);
    }
    loadingComplete = true;
    hasNext = listData.length < (result?.total ?? 0);

    Future.microtask(() {
      update([onChainQuotaListUpdate]);
    });

    if (listData.isNotEmpty) {
      MSXEventsTrackUtil.track(MSXSearchEvent.searchResult.name, properties: {
        'page_name': fromPageName ?? '',
        'search_keyword': keyword,
      });
    } else {
      MSXEventsTrackUtil.track(MSXSearchEvent.noSearchResult.name, properties: {
        'page_name': fromPageName ?? '',
        'search_keyword': keyword,
      },
      );
    }

  }

}