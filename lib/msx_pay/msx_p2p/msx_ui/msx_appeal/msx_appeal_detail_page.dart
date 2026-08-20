import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:intl/intl.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/cex_copy_trade/msx_widget/msx_show_img_alert.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_p2p_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_routers.dart';
import 'package:msx/msx_pay/msx_p2p/msx_repository/msx_p2p_repository.dart';

///申诉详情
class MSXAppealDetailPage extends StatefulWidget {
  const MSXAppealDetailPage(
      {super.key, required this.orderId, required this.type});

  final String orderId;

  final String type;

  @override
  State<StatefulWidget> createState() {
    return MSXAppealDetailPageState();
  }
}

class MSXAppealDetailPageState extends State<MSXAppealDetailPage>
    with LifecycleAware, LifecycleMixin {
  final MSXP2pRepository _otcRepository = MSXP2pRepository();

  final RefreshController _refreshController =
      RefreshController(initialRefresh: false);

  MSXAppealTypeModel? _appealTypeModel;

  MSXAppealDetailModel? _appealDetailModel;

  int _pageNo = 1;

  List<MSXAppealproofsModel>? _list;

  @override
  void initState() {
    super.initState();
    _getAppealType();
  }

  void _getAppealInfo({bool isLoadMore = false}) {
    _otcRepository
        .getAppealInfo(orderId: widget.orderId, pageNo: _pageNo)
        .then((value) {
      if (_pageNo == 1) {
        _list = [];
      }
      value?.appeal?.appealproofs?.let((self) {
        _list?.addAll(self);
      });
      setState(() {
        _appealDetailModel = value;
      });
      _refreshController.refreshCompleted();
      _refreshController.loadComplete();
    }).onError((error, stackTrace) {
      _refreshController.refreshFailed();
      _refreshController.loadFailed();
      _pageNo--;
    });
  }

  void _getAppealType() {
    _otcRepository.getAppealType().then((value) {
      setState(() {
        _appealTypeModel = value;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().otc_appeal_detail_detail,
      ),
      body: SafeArea(
        child: _getBody(context),
      ),
    );
  }

  Widget _getBody(BuildContext context) {
    String createTimeContent = '';
    int? createTime = _appealDetailModel?.appeal?.appealInfo?.createTime;
    if (createTime != null) {
      createTimeContent = DateFormat('yyyy-MM-dd HH:mm:ss')
          .format(DateTime.fromMillisecondsSinceEpoch(createTime));
    }
    String appealReasonContent = '';
    String? appealReason =
        _appealDetailModel?.appeal?.appealInfo?.appealReason.toString();
    if (appealReason != null) {
      if (widget.type == '1') {
        _appealTypeModel?.jc
            ?.firstWhereOrNull((element) => element.type == appealReason)
            ?.let((self) => appealReasonContent = self.content ?? '');
      } else {
        _appealTypeModel?.uuex
            ?.firstWhereOrNull((element) => element.type == appealReason)
            ?.let((self) => appealReasonContent = self.content ?? '');
      }
    }
    return Column(
      children: [
        Expanded(
            child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
              child: Column(
                children: [
                  _getRowItem(context, title: context.l10n().otc_appeal_detail_time, value: createTimeContent),
                  const SizedBox(
                    height: 18,
                  ),
                  _getRowItem(context,
                      title: context.l10n().otc_appeal_detail_type, value: appealReasonContent),
                  const SizedBox(
                    height: 18,
                  ),
                  _getRowItem(context,
                      title: context.l10n().otc_appeal_detail_dec,
                      value:
                          _appealDetailModel?.appeal?.appealInfo?.message ?? '')
                ],
              ),
            ),
            Container(
              color: context.cvColors().bgStrokePrimaryLine,
              height: 10,
              width: double.infinity,
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              alignment: Alignment.centerLeft,
              child: Text(
                context.l10n().otc_appeal_detail_record,
                style: context
                    .h7()
                    .copyWith(color: context.cvColors().textDisable),
              ),
            ),
            Expanded(
              child: SmartRefresher(
                  controller: _refreshController,
                  enablePullUp: true,
                  enablePullDown: true,
                  onRefresh: () {
                    _pageNo = 1;
                    _getAppealInfo();
                  },
                  onLoading: () {
                    _pageNo++;
                    _getAppealInfo(isLoadMore: true);
                  },
                  child: _list != null
                      ? _list?.isEmpty == true
                          ? const MSXEmptyDataWidget()
                          : ListView.builder(
                              itemBuilder: _itemBuilder,
                              shrinkWrap: true,
                              itemCount: _list?.length ?? 0,
                            )
                      : Container()),
            )
          ],
        )),
        InkWell(
          onTap: () {
            MSXP2pRouters.goAppealSubmitProofPage(context,
                id: _appealDetailModel?.appeal?.appealInfo?.id);
          },
          child: Container(
            height: 40,
            width: double.infinity,
            alignment: Alignment.center,
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
                color: context.cvColors().main,
                borderRadius: BorderRadius.circular(5)),
            child: Text(
              context.l10n().otc_appeal_detail_submit_proof,
              style: context.h2().copyWith(
                    color: context.cvColors().textBlack,
                    fontWeight: MSXFontWeightXT.medium2,
                  ),
            ),
          ),
        )
      ],
    );
  }

  Widget _itemBuilder(BuildContext context, int index) {
    MSXAppealproofsModel? model = _list?[index];

    String timeContent = '';
    model?.createTime?.let((self) {
      timeContent = DateFormat('yyyy-MM-dd HH:mm:ss')
          .format(DateTime.fromMillisecondsSinceEpoch(self));
    });

    List<Widget> imagesList = <Widget>[];
    if(model?.images !=null && model?.images?.isNotEmpty == true){
      model?.images?.split(',').let((self) {
        if (self.isNotEmpty) {
          for (var element in self) {
            imagesList.add(InkWell(
              onTap: () {
                showImgDialog(
                    context: context, filePath: element, isNetPath: true);
              },
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                child: Image.network(
                  element,
                  width: 108,
                  height: 72,
                ),
              ),
            ));
          }
        }
      });
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(
          height: 17,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(child: Text(model?.message ?? '', style: context.h7())),
              Text(
                timeContent,
                style: context.h4(),
              )
            ],
          ),
        ),
        const SizedBox(
          height: 12,
        ),
        Wrap(
          children: imagesList,
        ),
        const SizedBox(
          height: 20,
        ),
        Container(
          color: context.cvColors().bgStrokePrimaryLine,
          height: 1,
          width: double.infinity,
        )
      ],
    );
  }

  Widget _getRowItem(BuildContext context,
      {required String title, String? value}) {
    return Row(
      children: [
        Text(title,
            style: context
                .h7()
                .copyWith(color: context.cvColors().textDisable)),
        Expanded(
            child: Container(
                padding: const EdgeInsets.only(left: 10),
                alignment: Alignment.centerRight,
                child: Text(value ?? '', style: context.h7()))),
      ],
    );
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    if (event == LifecycleEvent.visible) {
      _pageNo = 1;
      _getAppealInfo();
    }
  }
}
