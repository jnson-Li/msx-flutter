import 'package:msx/msx_biz/msx_main/msx_search/msx_on_chain/msx_search_on_chain_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_on_chain/msx_search_on_chain_list_item.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_quota_model.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

typedef SearchOnChainCallback = void Function(MSXOnChainQuotaModel data);

class MSXSearchOnChainList extends StatefulWidget {
  MSXSearchOnChainList({
    super.key,
    required this.onChainLogic,
    required this.onTap,
    this.showHot = true,
    this.fromPageName = '',
    this.controllerTag = 'normal',
  });

  final MSXSearchOnChainController onChainLogic;
  final SearchOnChainCallback onTap;
  final bool showHot;
  final String fromPageName;
  final String controllerTag;

  @override
  State<MSXSearchOnChainList> createState() => MSX_SearchOnChainListState();
}

class MSX_SearchOnChainListState extends State<MSXSearchOnChainList>
    with AutomaticKeepAliveClientMixin {
  // 刷新控制器
  late RefreshController _refreshController;

  @override
  void initState() {
    _refreshController = RefreshController();
    widget.onChainLogic.loadData(true, widget.fromPageName);
    super.initState();
  }

  @override
  void dispose() {
    _refreshController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Container(
      color: context.cvColors().layerModel,
      child: GetBuilder<MSXSearchOnChainController>(
        id: MSXSearchOnChainController.onChainQuotaListUpdate,
        tag: widget.controllerTag,
        builder: (logic) {
          // 确保控制器已注册
          if (!Get.isRegistered<MSXSearchOnChainController>(tag: widget.controllerTag)) {
            return const MSXNoResultWidget();
          }
          return SmartRefresher(
            controller: _refreshController,
            enablePullUp: logic.hasNext,
            enablePullDown: true,
            onRefresh: () async {
              await widget.onChainLogic.loadData(true, widget.fromPageName);
              _refreshController.refreshCompleted();
            },
            onLoading: () async {
              if (logic.hasNext) {
                await widget.onChainLogic.loadData(false, widget.fromPageName);
              }
              _refreshController.loadComplete();
            },
            child: CustomScrollView(
              slivers: [
                if (logic.listData.isEmpty && logic.loadingComplete)
                  const SliverToBoxAdapter(
                    child: MSXNoResultWidget(),
                  ),
                if (logic.listData.isNotEmpty)
                  SliverList.builder(
                    itemCount: logic.listData.length,
                    itemBuilder: (context, index) {
                      return Material(
                        color: context.cvColors().bgFirst,
                        child: InkWell(
                          splashColor: Colors.transparent,
                          highlightColor: context.cvColors().bgSecond,
                          onTap: () {
                            MSXOnChainQuotaModel data = logic.listData[index];
                            widget.onTap.call(data);
                          },
                          child: MSXSearchOnChainListItem(
                            data: logic.listData[index],
                            index: index,
                            onChainLogic: widget.onChainLogic,
                            showFavoriteIcon: false,
                          ),
                        ),
                      );
                    },
                  ),
                SliverPadding(
                  padding: EdgeInsets.only(bottom: kJCScreenUtil.bottomBarHeight),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  bool get wantKeepAlive => true;
}
