import 'package:msx/msx_apis/web_socket/on_chain_web_socket_manager.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_k_line/msx_on_chain/msx_model/msx_latest_trade_model.dart';
import 'package:msx/msx_k_line/msx_on_chain/msx_tab_page/msx_recently_trade/msx_recently_trade_list_item.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_api/msx_on_chain_quota_api.dart';

/// 最新成交列表
/// AnimatedList动画
/// ws和api数据都在当前组件中进行处理
class MSXRecentlyTradeList extends StatefulWidget {
  const MSXRecentlyTradeList({
    super.key,
    required this.address,
    required this.chain,
  });

  /// 地址
  final String address;

  /// 链
  final String chain;

  @override
  State<MSXRecentlyTradeList> createState() => MSX_RecentlyTradeListState();
}

class MSX_RecentlyTradeListState extends State<MSXRecentlyTradeList>
    with LifecycleAware, LifecycleMixin {
  /// 获取动画控制的state的key
  final GlobalKey<AnimatedListState> _listKey = GlobalKey<AnimatedListState>();

  /// 动画模型，通过列表数据原映射
  MSXListModel<MSXLatestTradeModel>? _list;

  /// 最大展示item的行数
  int maxTradeRecord = 50;

  @override
  void didReceiveLatestTradeData(
    MSXLatestTradeModel data,
    String address,
  ) {
    if (address != widget.address) {
      return;
    }

    try {
      _insert(data);
      _remove();
    } catch(e) {
    }
  }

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
  }

  @override
  void dispose() {
    super.dispose();

    //OnChainPublicWsManager().removeListener(this);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedList(
      physics: NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      key: _listKey,
      shrinkWrap: true,
      initialItemCount: maxTradeRecord,
      itemBuilder: (context, index, animation) {
        MSXLatestTradeModel? itemModel;
        if (_list != null && _list!.length > index) {
          itemModel = _list![index];
        } else if (index > 30) {
          return SizedBox();
        }
        return MSXRecentlyTradeListItem(data: itemModel);
      },
    );
  }

  void _insert(MSXLatestTradeModel model) {
    _list?.insert(0, model);
  }

  void _remove() {
    if (_list != null && _list!.length > maxTradeRecord) {
      _list!.removeAt(maxTradeRecord);
    }
  }

  Widget _buildRemovedItem(
    MSXLatestTradeModel item,
    BuildContext context,
    Animation animation,
  ) {
    return MSXRecentlyTradeListItem(
      data: item,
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
