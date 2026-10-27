import 'dart:io';

import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_routers.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_price_notifaction/msx_model/msx_p2p_price_notify_model.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_price_notifaction/msx_p2p_price_notification_controller.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_price_notifaction/msx_widget/msx_p2p_price_notifiaction_widget.dart';

class MSXP2pPriceNotificationPage extends StatefulWidget {
  const MSXP2pPriceNotificationPage({super.key});

  @override
  State<MSXP2pPriceNotificationPage> createState() =>
      MSX_P2pPriceNotificationPageState();
}

class MSX_P2pPriceNotificationPageState extends State<MSXP2pPriceNotificationPage> {
  final controller = Get.put(MSXP2pPriceNotificationController());
  final TextEditingController _priceController = TextEditingController();
  final _refreshController = RefreshController(initialRefresh: false);
  final _controller = ScrollController(keepScrollOffset: false);
  final GlobalKey<AnimatedListState> _listKey = GlobalKey<AnimatedListState>();

  // 数据源数组
  final List<MSXP2pPriceNotifyModel> _dataArray = [];
  int _currentPage = 1;
  bool _hasNextPage = true;

  // 等待加载数据
  late bool _isWaitingLoad = true;
  MSXP2pPriceNotifyModel? _currentMarketPrice;

  void initState() {
    super.initState();
    _refreshData();
  }

  void _refreshData({bool isRefresh = true}) async {
    if (isRefresh) {
      _currentPage = 1;
      _dataArray.clear();
      setState(() {
        _isWaitingLoad = true;
      });
    } else {
      _currentPage++;
    }
    await _getPriceNotifyList();
    _finishLoad();
  }

  Future _getPriceNotifyList() async {
    final result = await controller.getPriceNotifyList(_currentPage, 20);
    _dataArray.addAll(result);
    _hasNextPage = result.length >= 20;
  }

  _finishLoad() {
    if (_refreshController.isLoading) {
      _refreshController.loadComplete();
    }
    if (_refreshController.isRefresh) {
      _refreshController.refreshCompleted();
    }
    setState(() {
      _isWaitingLoad = false;
    });
  }

  @override
  void dispose() {
    _priceController.dispose();
    Get.delete<MSXP2pPriceNotificationController>();
    super.dispose();
  }

  void _onLifecycleEvent(LifecycleEvent event) async {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        if (controller.isNeedRefershPriceNotificationPageWhenVisible) {
          _refreshData();
          controller.isNeedRefershPriceNotificationPageWhenVisible = false;
        }

        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        break;
      case LifecycleEvent.pop:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: MSXJCAppBar(title: context.l10n().c2c_price_alert),
        body: LifecycleWrapper(
          onLifecycleEvent: _onLifecycleEvent,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _isWaitingLoad
                    ? _shimmerWidget()
                    : _dataArray.isEmpty
                        ? const MSXEmptyDataWidget()
                        : Stack(
                            children: [
                              SmartRefresher(
                                enablePullUp: _hasNextPage,
                                enablePullDown: true,
                                controller: _refreshController,
                                onRefresh: () => _refreshData(isRefresh: true),
                                onLoading: () {
                                  return _refreshData(isRefresh: false);
                                },
                                child: ListView.builder(
                                  key: _listKey,
                                  controller: _controller,
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  padding: const EdgeInsets.only(
                                      bottom: 20, left: 16, right: 16, top: 12),
                                  itemCount: _dataArray.length + 1,
                                  // 加1显示提示 widget
                                  itemBuilder: _itemBuilder,
                                ),
                              ),
                              // Positioned(
                              //   bottom: 40,
                              //   right: 20,
                              //   child:
                              //       MSXJCBackToTopWidget(controller: _controller),
                              // ),
                            ],
                          ),
              ),
              Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: InkWell(
                    onTap: () {
                      // showAddMerchantContactSheet(context);
                      context.push(MSXP2pRouters.priceCreateNotifiactionPage);
                    },
                    child: Container(
                      alignment: Alignment.center,
                      height: 48,
                      decoration: BoxDecoration(
                          color: context.cvColors().bgInversePrimary,
                          borderRadius: BorderRadius.circular(24)),
                      child: Text(context.l10n().c2c_create_alert,
                          style: context.font16().copyWith(
                              fontWeight: MSXFontWeightXT.medium,
                              color: context.cvColors().textInverseMain)),
                    ),
                  )),
              Platform.isIOS
                  ? const SizedBox(height: 12)
                  : const SizedBox(height: 0),
            ],
          ),
        ));
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    if (index < _dataArray.length) {
      final priceNotify = _dataArray[index];
      return AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: KeyedSubtree(
            key: ValueKey(priceNotify.id),
            child: MSXP2pPriceNotificationCellWidget(
              priceNotify: priceNotify,
              removeClickedCallBack: (removedModel) {
                controller.removePriceNotify(priceNotify.id);
                setState(() {
                  _dataArray.remove(priceNotify);
                });
              },
            ),
          ));
    } else {
      return _dataArray.length > 0
          ? const Column(
              children: [
                SizedBox(
                  height: 4,
                ),
                MSXP2pPriceNotificationTipWidget()
              ],
            )
          : const MSXP2pPriceNotificationTipWidget();
    }
  }
}

Widget _shimmerWidget() {
  List<Widget> list = [];
  for (var i = 0; i < 8; i++) {
    list.add(const MSX_SampleRowShimmerWidget());
  }
  return Padding(
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
    child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: list.intoColumn()),
  );
}

class MSX_SampleRowShimmerWidget extends StatelessWidget {
  const MSX_SampleRowShimmerWidget({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
        height: 76,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // 第一行：付款 和 金额
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.topLeft,
                  child: const SizedBox(
                    width: 130,
                    height: 24,
                  ).intoShimmer(context),
                ),
              ),
              Expanded(
                child: Align(
                  alignment: Alignment.topRight,
                  child: const SizedBox(
                    width: 24,
                    height: 15,
                  ).intoShimmer(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 15.2),
          // 第二行：时间 和 状态
          Align(
            alignment: Alignment.topLeft,
            child: const SizedBox(
              width: 120,
              height: 15,
            ).intoShimmer(context),
          )
        ]));
  }
}
