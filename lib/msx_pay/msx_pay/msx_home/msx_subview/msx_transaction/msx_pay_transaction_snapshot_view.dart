import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

import 'package:msx/msx_apis/msx_pay/msx_pay_krw_repository.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_pay/msx_pay/msx_routers/msx_pay_routers.dart';
import 'package:msx/msx_pay/msx_pay/msx_widget/msx_pay_transaction_widget.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_transaction.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_order/msx_arg/msx_pay_order_arg.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_transfer/msx_arg/msx_pay_transfer_arg.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_subview/msx_transaction/msx_pay_transaction_snapshot_controller.dart';

class MSXPayTransactionSnapshotView extends StatefulWidget {
  static MSXPayTransactionSnapshotController? myController;
  final void Function(MSXPayTransactionSnapshotController controller)? onInitComplete;

  const MSXPayTransactionSnapshotView({super.key, this.onInitComplete});

  @override
  State<MSXPayTransactionSnapshotView> createState() => MSX_JuPayTransactionSnapshotViewState();
}

class MSX_JuPayTransactionSnapshotViewState extends State<MSXPayTransactionSnapshotView> {
  late MSXPayTransactionSnapshotController controller;

  @override
  void initState() {
    // 只显示前 10 条
    if (Get.isRegistered<MSXPayTransactionSnapshotController>()) {
      controller = Get.find<MSXPayTransactionSnapshotController>();
    } else {
      controller = Get.put(MSXPayTransactionSnapshotController());
    }
    super.initState();
    MSXPayTransactionSnapshotView.myController = controller;
    widget.onInitComplete?.call(controller);
  }

  @override
  void dispose() {
    Get.delete<MSXPayTransactionSnapshotController>();
    MSXPayTransactionSnapshotView.myController = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() => controller.isInitTransactionNetworkLoaded.value
        ? _getBody(context)
        : _shimmerWidget(context));
  }

  Widget _getBody(BuildContext context) {
    return Container(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        color: context.cvColors().bgFirst,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(context.l10n().msx_pay_transaction_record,
                style: context.cvColors().textFirst.s18W600),
            const Spacer(),
            InkWell(
                onTap: () {
                  context.push(MSXPayRouterManifest.MSXPayTransferRecordPage);
                },
                child: Text.rich(
                  TextSpan(
                    style: context.cvColors().textFirst.s14W400,
                    children: [
                      TextSpan(text: context.l10n().msx_pay_sell_all),
                      const WidgetSpan(
                        child: SizedBox(width: 6),
                      ),
                      WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: SvgPicture.asset(
                          context.asset(MsximageAsset.assetSvgMsxJupayRightArrow16x16WithPadding,
                              noDark: true),
                          width: 16,
                          height: 16,
                          colorFilter: ColorFilter.mode(
                            context.cvColors().textSecond,
                            BlendMode.srcIn,
                          ),
                        ),
                      ),
                    ],
                  ),
                ))
          ],
        ),
      ),
      Obx(() => controller.transactions.length > 0
          ? Column(
              children: controller.transactions.take(10).map((tx) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  color: context.cvColors().bgFirst,
                  child: InkWell(
                    // splashColor: Colors.transparent,
                    // highlightColor: Colors.transparent,
                    hoverColor: Colors.transparent,
                    onTap: () {
                      _handlerSingleTransferRecordTap(tx);
                    },
                    child: MSXPayTransactionWidget(
                        userID: controller.userInfoModel?.userId ?? -1, transactionModel: tx),
                  ),
                );
              }).toList(),
            )
          : MSXEmptyDataWidget(
              top: 40,
              bottom: 60,
              bgColor: context.cvColors().bgFirst,
              icon: context.asset(MsximageAsset.assetSvgMsxIconsNoAssetsIcon),
            )),
      Obx(() => controller.isShowMoreButton.value
          ? InkWell(
              onTap: () {
                context.push(MSXPayRouterManifest.MSXPayTransferRecordPage);
              },
              child: Container(
                color: context.cvColors().bgFirst,
                padding: const EdgeInsets.only(bottom: 20, top: 8),
                alignment: Alignment.center,
                child: Text(
                  textAlign: TextAlign.center,
                  context.l10n().see_more,
                  style: context.cvColors().textSecond.s14W400,
                ),
              ),
            )
          : Container())
    ]));
  }

  void _handlerSingleTransferRecordTap(MSXPayTransactionModel tx) {
    if (tx.txType == 7) {
      //跳转到入金的订单详情
      if (tx.channelCode == MSXPayKrwRepository.CHANNEL_CODE) {
        //check order statue ,if it is pending then go to payment page
        context.push(MSXPayRouterManifest.MSXPayKrwOrderInfoPage,
            extra: MSXPayOrderRecordInfoArgs(transactionModel: tx));
      } else {
        context.push(MSXPayRouterManifest.MSXPayOrderRecordInfoPage,
            extra: MSXPayOrderRecordInfoArgs(transactionModel: tx));
      }
    } else if (tx.txType == 8) {
      context.push('${MSXPayRouterManifest.MSXPayRemittanceOrderDetail}?txId=${tx.txId}');
    } else if (tx.txType == 9) {
      context.push(MSXPayRouterManifest.MSXPayGatewayTransferInfoPage,
          extra: MSXPayTransactionRecordInfoArgs(transaction: tx));
    } else if (tx.txType == 11) {
      //目前只有商家退款
      context.push(MSXPayRouterManifest.MSXPayGatewayTransferInfoPage,
          extra: MSXPayTransactionRecordInfoArgs(transaction: tx));
    } else {
      context.push(MSXPayRouterManifest.MSXPayTransferRecordInfoPage,
          extra: MSXPayTransactionRecordInfoArgs(transaction: tx));
    }
  }
}

Widget _shimmerWidget(BuildContext context) {
  List<Widget> list = [];
  for (var i = 0; i < 8; i++) {
    list.add(const MSXPayTransactionShimmerWidget());
  }
  return Container(
    color: context.cvColors().bgFirst,
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
    child: list.intoColumn(),
  );
}

class MSXPayTransactionShimmerWidget extends StatelessWidget {
  const MSXPayTransactionShimmerWidget({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 72,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.topLeft,
                  child: const SizedBox(
                    width: 130,
                    height: 15,
                  ).intoShimmer(context),
                ),
              ),
              Expanded(
                child: Align(
                  alignment: Alignment.topRight,
                  child: const SizedBox(
                    width: 100,
                    height: 15,
                  ).intoShimmer(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 15.2),
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.topLeft,
                  child: const SizedBox(
                    width: 120,
                    height: 15,
                  ).intoShimmer(context),
                ),
              ),
              Expanded(
                child: Align(
                  alignment: Alignment.topRight,
                  child: const SizedBox(
                    width: 50,
                    height: 15,
                  ).intoShimmer(context),
                ),
              ),
            ],
          ),
          const SizedBox(
            height: 10,
          ),
          const MSXCommonDividerLine()
        ],
      ),
    );
  }
}
