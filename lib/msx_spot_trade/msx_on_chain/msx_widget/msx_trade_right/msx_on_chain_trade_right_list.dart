import 'package:msx/msx_apis/web_socket/on_chain_web_socket_manager.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_k_line/msx_on_chain/msx_model/msx_latest_trade_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_api/msx_on_chain_quota_api.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_widget/msx_trade_right/msx_on_chain_trade_right_item.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

/// 最新成交列表
/// AnimatedList动画
/// ws和api数据都在当前组件中进行处理
/// 地址切换后重新请求api和监听ws数据，涉及到其他逻辑，ws订阅暂时仍然放在controller中
class MSXOnChainTradeRightList extends StatefulWidget {
  const MSXOnChainTradeRightList({
    super.key,
    required this.address,
    required this.chain,
    required this.height,
    this.refreshController,
  });

  /// 地址
  final String address;

  /// 链
  final String chain;

  /// 高度
  final double height;

  /// 下拉刷新控制器
  final RefreshController? refreshController;

  @override
  State<MSXOnChainTradeRightList> createState() => MSX_OnChainTradeRightListState();
}

class MSX_OnChainTradeRightListState extends State<MSXOnChainTradeRightList>
    with LifecycleAware, LifecycleMixin {
  /// 获取动画控制的state的key
  final GlobalKey<AnimatedListState> _listKey = GlobalKey<AnimatedListState>();

  /// 动画模型，通过列表数据原映射
  MSXListModel<MSXLatestTradeModel>? _list;

  /// 最大展示item的行数
  int maxTradeRecord = 30;

  /// 下拉刷新请求api节流标记
  bool isPullRefreshing = false;

  // @override
  // void didReceiveLatestTradeData(
  //   OnChainPublicWsManager manager,
  //   MSXLatestTradeModel data,
  //   String address,
  // ) {
  //   if (address != widget.address) {
  //     return;
  //   }
  //
  //   try {
  //     _insert(data);
  //     _remove();
  //   } catch(e) {
  //   }
  // }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    if (event == LifecycleEvent.visible) {
      _requestLatestTrade();
    }
  }

  @override
  void initState() {
    super.initState();

    _requestLatestTrade();
    //OnChainPublicWsManager().addListener(this);
    widget.refreshController?.headerMode?.addListener(_refreshListener);
  }

  @override
  void dispose() {
    super.dispose();

    ///OnChainPublicWsManager().removeListener(this);
    widget.refreshController?.headerMode?.removeListener(_refreshListener);
  }

  @override
  Widget build(BuildContext context) {
    var countNum = widget.height ~/ 20;
    var count = countNum > maxTradeRecord ? maxTradeRecord : countNum;

    return AnimatedList(
      physics: NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      key: _listKey,
      shrinkWrap: true,
      initialItemCount: count,
      itemBuilder: (context, index, animation) {
        MSXLatestTradeModel? itemModel;
        if (_list != null && _list!.length > index) {
          itemModel = _list![index];
        } else if (index > count) {
          return SizedBox();
        }
        return SizeTransition(
          sizeFactor: CurvedAnimation(
            parent: animation,
            curve: Curves.easeInOutQuart,
          ),
          child: FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: animation.drive(
                Tween<Offset>(
                  begin: Offset(0, 0.05),
                  end: Offset.zero,
                ).chain(CurveTween(curve: Curves.easeOut)),
              ),
              child: MSXOnChainTradeRightItem(
                tradeModel: itemModel,
              ),
            ),
          ),
        );
      },
    );
  }

  void _insert(MSXLatestTradeModel model) {
    _list?.insert(0, model);
  }

  void _remove() {
    var countNum = widget.height ~/ 20;
    var count = countNum > maxTradeRecord ? maxTradeRecord : countNum;
    if (_list != null && _list!.length > count) {
      _list!.removeAt(count);
    }
  }

  Widget _buildRemovedItem(
    MSXLatestTradeModel item,
    BuildContext context,
    Animation animation,
  ) {
    return MSXOnChainTradeRightItem(
      tradeModel: item,
    );
  }

  /// api数据请求
  Future<void> _requestLatestTrade() async {
    if (widget.address.isEmpty || widget.chain.isEmpty) {
      return;
    }
    final tagAddress = widget.address;
    var result = await MSXOnChainQuotaApi.getLatestTrade(
      widget.chain,
      widget.address,
    );

    if (tagAddress == widget.address) {
      if (result?.isNotEmpty ?? false) {
        setState(() {
          _list = MSXListModel(
            listKey: _listKey,
            initialItems: result!.take(maxTradeRecord),
            removedItemBuilder: _buildRemovedItem,
          );
        });
      }
    }
  }

  /// 下拉刷新监听
  void _refreshListener() async {
    RefreshStatus? status = widget.refreshController?.headerMode?.value;
    bool refreshing = status == RefreshStatus.refreshing;
    if (refreshing && isPullRefreshing == false) {
      isPullRefreshing = true;
      await _requestLatestTrade();
      isPullRefreshing = false;
    }
  }
}

typedef RemovedItemBuilder<T> = Widget Function(
  T item,
  BuildContext context,
  Animation<double> animation,
);

class MSXListModel<E> {
  MSXListModel({
    required this.listKey,
    required this.removedItemBuilder,
    Iterable<E>? initialItems,
  }) : _items = List<E>.from(initialItems ?? <E>[]);

  final GlobalKey<AnimatedListState> listKey;
  final RemovedItemBuilder<E> removedItemBuilder;
  final List<E> _items;

  AnimatedListState? get _animatedList => listKey.currentState;

  void insert(int index, E item) {
    _items.insert(index, item);
    _animatedList!.insertItem(index);
  }

  E removeAt(int index) {
    final E removedItem = _items.removeAt(index);
    if (removedItem != null) {
      _animatedList!.removeItem(index, (
        BuildContext context,
        Animation<double> animation,
      ) {
        return removedItemBuilder(removedItem, context, animation);
      });
    }
    return removedItem;
  }

  int get length => _items.length;

  E operator [](int index) => _items[index];

  int indexOf(E item) => _items.indexOf(item);
}
