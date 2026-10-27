import 'package:msx/msx_apis/msx_spot_funds_history/msx_spot_funds_history_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_widget/msx_spot_trade_list_shimmer_widget.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:intl/intl.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_c2c_msg_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_routers.dart';

class MSXMsgItemPage extends StatefulWidget {
  const MSXMsgItemPage({super.key, required this.status});

  final int status;

  @override
  State<StatefulWidget> createState() {
    return MSX_MsgItemState();
  }
}

class MSX_MsgItemState extends State<MSXMsgItemPage> {
  bool isLoading = true;
  List<MSXC2cMsgItem> msgs = [];
  final RefreshController _refreshController =
  RefreshController(initialRefresh: false);
  @override
  Widget build(BuildContext context) {
    return LifecycleWrapper(
      onLifecycleEvent: _onLifecycleEvent,
      child: isLoading
          ? const MSXSpotTraderListShimmerWidget()
          : msgs.isEmpty
          ? const MSXEmptyDataWidget()
          : SmartRefresher(
            controller: _refreshController,
            enablePullUp: false,
            enablePullDown: true,
            onRefresh: () {
             _loadMsgs();
            },
            child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: msgs.length,
                    itemBuilder: (context, index) {
            return getMsg(
                msgs[index].ad?.user?.simple?.nickName??'',
                msgs[index].ad?.user?.simple?.nickName,
                msgs[index].message?.contentStr,
                msgs[index].message?.createTime,
                msgs[index].message?.orderId,
                int.parse(msgs[index].unReadCount ?? '0'));
                    },
                  ),
          ),
    );
  }


  @override
  void initState() {
    super.initState();
  }

  void _loadMsgs() {
    MSXSpotFundsHistoryRepository().getC2cMsgs(widget.status).then((value) {
      _refreshController.refreshCompleted();
      setState(() {
        isLoading = false;
        if (value?.items != null) {
          msgs = value!.items!;
        }
      });
    }).onError((error, stackTrace) {
      _refreshController.refreshCompleted();
      setState(() {
        isLoading = false;
      });
    });
  }

  Widget getMsg(String? icon, String? nick, String? msg, int? date,
      String? orderId, int unReadMsg) {
    return Padding(
      padding:
          const EdgeInsets.only(left: 20.0, top: 16, right: 20, bottom: 16),
      child: InkWell(
        onTap: () {
          //跳转到聊天页面
          MSXP2pRouters.goP2pChat(context, orderId,fromPage: 'msg');
        },
        child: Row(
          children: [
            InkWell(
              onTap: () {},
              child: Stack(
                alignment: Alignment.topRight,
                children: [
                Container(
                      height: 40,
                      width: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: context.cvColors().textFirst,
                      ),
                      child: Center(
                        child: Text(
                          icon?.substring(0, 1) ?? '',
                          style: context.font18().copyWith(
                              color: context.cvColors().iconWhiteBlackBg,
                              fontWeight: MSXFontWeightXT.w500),
                        ),
                      ),
                    ),
                  Visibility(
                    visible: unReadMsg > 0,
                    child: Container(
                        padding: const EdgeInsets.only(left: 4,right: 4),
                        height: 14,
                        decoration: BoxDecoration(
                            color: context.cvColors().red,
                            borderRadius: BorderRadius.circular(28.0),
                            border: Border.all(
                                color: context.cvColors().white, width: 1)),
                        child: Text(
                          (unReadMsg > 99) ? '99+' : unReadMsg.toString(),
                          style: context.font11().copyWith(
                              color: context.cvColors().white,
                              fontWeight: MSXFontWeightXT.w500),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(
              width: 8,
            ),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nick ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context
                        .font16()
                        .copyWith(fontWeight: MSXFontWeightXT.w500),
                  ),
                  const SizedBox(
                    height: 4,
                  ),
                  Text(
                    msg ?? '',
                    maxLines: 2,
                    style: context.font12().copyWith(
                        color: context.cvColors().textSecond),
                  )
                ],
              ),
            ),
            Text(
              DateFormat('yyyy-MM-dd')
                  .format(DateTime.fromMillisecondsSinceEpoch(date ?? 0)),
              style: context
                  .font12()
                  .copyWith(color: context.cvColors().textDisable),
            )
          ],
        ),
      ),
    );
  }
  void _onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        _loadMsgs();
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
}
