import 'package:flutter/services.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_enum/msx_wallet_type_enum.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_spot_detail_model.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_widgets/msx_bill_shimmer.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_controller/msx_safety_deposit_detail_record_controller.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_deposit/msx_controller/msx_safety_wallet_deposit_controller.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:intl/intl.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:skeletonizer/skeletonizer.dart';

class MSXSafetyDepositDetailRecordPage extends StatefulWidget {
  final String id;

  const MSXSafetyDepositDetailRecordPage({super.key, required this.id});

  @override
  State<MSXSafetyDepositDetailRecordPage> createState() =>
      MSX_SafetyDepositDetailRecordPageState();
}

class MSX_SafetyDepositDetailRecordPageState
    extends State<MSXSafetyDepositDetailRecordPage> {
  late final MSXSafetyDepositDetailRecordController controller;
  final RefreshController refreshController = RefreshController();

  @override
  void initState() {
    super.initState();
    controller = Get.put(MSXSafetyDepositDetailRecordController());
    controller.id = widget.id;
  }

  @override
  void dispose() {
    if (Get.isRegistered<MSXSafetyDepositDetailRecordController>()) {
      Get.delete<MSXSafetyDepositDetailRecordController>();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar:  MSXJCAppBar(
        title: context.l10n().safety_wallet_details,
      ),
      body: buildBody(context),
    );
  }

  Widget buildBody(BuildContext context) {
    return SmartRefresher(
      controller: refreshController,
      onRefresh: () async {
        await controller.getWithdrawData(withdrawId: widget.id);
        refreshController.refreshCompleted();
      },
      child: Obx(() {
        var detailModel = controller.withdrawDetail.value;
        if (detailModel == null) {
          return const MSX_SafetyDepositDetailSkeleton();
        }

        var date =
            DateTime.fromMillisecondsSinceEpoch(detailModel.createdTimes ?? 0);
        var formatter = DateFormat('yyyy/MM/dd HH:mm:ss');
        String dateStr = formatter.format(date);
        String feeStr =
            "${detailModel.fee?.toDecimalString() ?? ''} ${detailModel.currency?.toUpperCase() ?? ''}";

        String transactionId = detailModel.transactionId ?? '';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(
              height: 24,
            ),
            diffTypeImg(detailModel),
            const SizedBox(
              height: 8,
            ),
            Text(
              "${context.l10n().safety_wallet_deposit_title}  ${diffTxt(detailModel)}",
              style: context.cvColors().textFirst.s14W400,
            ),
            const SizedBox(
              height: 16,
            ),
            amountTxt(detailModel),
            const SizedBox(
              height: 24,
            ),
            Container(
              height: 0.5,
              color: context.cvColors().borderGutter,
            ),
            const SizedBox(
              height: 24,
            ),
            rowItemWidget(
              title: context.l10n().wallet_withdraw_fee_amount_only,
              content: feeStr,
            ),
            rowItemWidget(
              title: context.l10n().wallet_recharge_save_data,
              content: dateStr,
            ),
            Visibility(
              visible: transactionId.isNotEmpty,
              child: getDepositeItem(
                title: context.l10n().wallet_transaction_hashing,
                value: transactionId,
                showCopy: true,
                showUnderLine: true,
                contentOnTap: () {
                  String? url = detailModel.completeTradeLink;
                  pushToWebView(url: url);
                },
              ),
            ),
            Visibility(
                visible: false,
                child: InkWell(
                  onTap: () {},
                  child: Container(
                    margin: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 10),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: context.cvColors().bgSecond,
                      borderRadius: const BorderRadius.all(
                        Radius.circular(6),
                      ),
                    ),
                    child: Row(
                      children: [
                        SvgPicture.asset(
                            context.asset(
                                MsximageAsset.assetSvgMsxSpotDealNotSucccessTipsIcon,
                                noDark: true),
                            width: MSXUIConstants.px_16,
                            height: MSXUIConstants.px_16,
                            colorFilter: ColorFilter.mode(
                                context.cvColors().textFirst,
                                BlendMode.srcATop)),
                        const SizedBox(
                          width: 8,
                        ),
                         Text(
                          context.l10n().safety_wallet_deposit_unarrive_tip,
                        ),
                        const Spacer(),
                        SvgPicture.asset(
                          width: 12,
                          height: 12,
                          context.asset(MsximageAsset.assetSvgMsxWeb3IcWeb3TradeArrowRight,
                              noDark: true),
                        ),
                      ],
                    ),
                  ),
                ))
          ],
        );
      }),
    );
  }

  String diffTxt(MSXWalletsBillWithdrawDetailModel detailModel) {
    int statusValue = detailModel.status ?? -1;
    switch (statusValue) {
      //审核中
      //复审中
      //打币中
      //已审核
      case 1:
      case 0:
      case 6:
      case 2:
        return context.l10n().safety_wallet_progressing;
    }
    MSXWithdrawStatus status = MSXWithdrawStatusExtension.value(statusValue);
    return status.text(context);
  }

  Widget amountTxt(MSXWalletsBillWithdrawDetailModel detailModel) {
    int statusValue = detailModel.status ?? -1;
    MSXWithdrawStatus status = MSXWithdrawStatusExtension.value(statusValue);
    var amount = detailModel.getWithdrawAmount().toDecimalString() ?? '';
    var currency = detailModel.currency?.toUpperCase() ?? '';

    return Text(
      '+$amount $currency',
      style: context.cvColors().textFirst.s32W600,
    );
  }

  Widget diffTypeImg(MSXWalletsBillWithdrawDetailModel detailModel) {
    int statusValue = detailModel.status ?? -1;
    MSXWithdrawStatus status = MSXWithdrawStatusExtension.value(statusValue);
    switch (status) {
      case MSXWithdrawStatus.success:
        return SvgPicture.asset(MsximageAsset.assetSvgMsxWalletsSpotBillOk,width: MSXUIConstants.px_40,height: MSXUIConstants.px_40);
      case MSXWithdrawStatus.transferCoin:
        return SvgPicture.asset(MsximageAsset.assetSvgMsxSpotDealProcessIcon,width: MSXUIConstants.px_40,height: MSXUIConstants.px_40);
      case MSXWithdrawStatus.audit:
        return SvgPicture.asset(MsximageAsset.assetSvgMsxSpotDealProcessIcon,width: MSXUIConstants.px_40,height: MSXUIConstants.px_40);
      case MSXWithdrawStatus.hasAudit:
        return SvgPicture.asset(MsximageAsset.assetSvgMsxSpotDealProcessIcon,width: MSXUIConstants.px_40,height: MSXUIConstants.px_40);
      case MSXWithdrawStatus.failure:
        return SvgPicture.asset(MsximageAsset.assetSvgMsxWalletsSpotBillFailure,width: MSXUIConstants.px_40,height: MSXUIConstants.px_40);
      case MSXWithdrawStatus.review:
        return SvgPicture.asset(MsximageAsset.assetSvgMsxSpotDealProcessIcon,width: MSXUIConstants.px_40,height: MSXUIConstants.px_40);
      case MSXWithdrawStatus.cancel:
        return SvgPicture.asset(MsximageAsset.assetSvgMsxWalletsSpotBillFailure,width: MSXUIConstants.px_40,height: MSXUIConstants.px_40);
      case MSXWithdrawStatus.submit:
        return SvgPicture.asset(MsximageAsset.assetSvgMsxSpotDealProcessIcon,width: MSXUIConstants.px_40,height: MSXUIConstants.px_40);
    }
  }

  Widget rowItemWidget(
      {required String title,
      required String content,
      bool hasImg = false,
      VoidCallback? contentOnTap}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        children: [
          Text(
            title,
            style: context.cvColors().textThird.s14W400,
          ),
          const Spacer(),
          InkWell(
            onTap: contentOnTap,
            child: Text(
              content,
              style: context.cvColors().textFirst.s14W500,
            ),
          ),
          const SizedBox(
            width: 8,
          ),
          Visibility(
              visible: hasImg,
              child: InkWell(
                onTap: () {
                  Clipboard.setData(ClipboardData(text: content));
                  XCMToast.success(context.l10n().copy_success);
                },
                child: SvgPicture.asset(
                  width: MSXUIConstants.px_16,
                  height: MSXUIConstants.px_16,
                  context.asset(MsximageAsset.assetSvgMsxSpotCopyIcon,
                      noDark: true),
                  colorFilter: ColorFilter.mode(
                    context.cvColors().textFirst,
                    BlendMode.srcIn,
                  ),
                ),
              ))
        ],
      ),
    );
  }

  Widget getDepositeItem({
    required String title,
    required String value,
    bool showCopy = false,
    bool showUnderLine = false,
    VoidCallback? contentOnTap,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 16, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              title,
              style: context
                  .font14()
                  .copyWith(color: context.cvColors().textSecond),
            ),
          ),
          const SizedBox(
            width: 30,
          ),
          Expanded(
            child: InkWell(
              onTap: contentOnTap,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                // mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  showCopy
                      ? InkWell(
                          onTap: () {
                            Clipboard.setData(ClipboardData(text: value));
                            XCMToast.success(context.l10n().copy_success);
                          },
                          child: SvgPicture.asset(
                              width: 16,
                              height: 16,
                              // colorFilter: ColorFilter.mode(
                              //     context.cvColors().iconFillColor,
                              //     BlendMode.srcATop),
                              context.assetNoDark(
                                  MsximageAsset.assetSvgMsxWalletsWalletCopy)),
                        )
                      : const SizedBox(),
                  const SizedBox(
                    width: 4,
                  ),
                  Flexible(
                    // fit: FlexFit.tight,
                    child: Text(
                      softWrap: true,
                      textAlign: TextAlign.end,
                      value,
                      style: context.font14().copyWith(
                          decoration:
                              showUnderLine ? TextDecoration.underline : null),
                    ),
                  )
                ],
              ),
            ),
          )
        ],
      ),
    );
  }
}

/// 充值详情骨架屏组件
class MSX_SafetyDepositDetailSkeleton extends StatelessWidget {
  const MSX_SafetyDepositDetailSkeleton();

  @override
  Widget build(BuildContext context) {
    return Skeletonizer(
      enabled: true,
      effect: ShimmerEffect(
        baseColor: context.cvColors().divideSecondLine.withValues(alpha: 0.3),
        highlightColor: context.cvColors().divideSecondLine.withValues(alpha: 0.1),
        duration: const Duration(milliseconds: 1200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 24),
          // 状态图标骨架
          Skeleton.leaf(
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: context.cvColors().divideSecondLine,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(height: 8),
          // 状态文字骨架
          Skeleton.leaf(
            child: Container(
              height: 20,
              width: 140,
              decoration: BoxDecoration(
                color: context.cvColors().divideSecondLine,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 16),
          // 金额骨架
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Skeleton.leaf(
                child: Container(
                  height: 40,
                  width: 100,
                  decoration: BoxDecoration(
                    color: context.cvColors().divideSecondLine,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Skeleton.leaf(
                child: Container(
                  height: 40,
                  width: 60,
                  decoration: BoxDecoration(
                    color: context.cvColors().divideSecondLine,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          // 分隔线
          Container(
            height: 0.5,
            color: context.cvColors().borderGutter,
          ),
          const SizedBox(height: 24),
          // 费用行骨架
          _buildSkeletonRow(context, 'Gas'),
          // 时间行骨架  
          _buildSkeletonRow(context, context.l10n().wallet_recharge_save_data),
          // 哈希值行骨架
          _buildHashSkeletonRow(context),
        ],
      ),
    );
  }

  Widget _buildSkeletonRow(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        children: [
          Text(
            title,
            style: context.cvColors().textThird.s14W400,
          ),
          const Spacer(),
          Skeleton.leaf(
            child: Container(
              height: 20,
              width: 100,
              decoration: BoxDecoration(
                color: context.cvColors().divideSecondLine,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHashSkeletonRow(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 16, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              context.l10n().wallet_transaction_hashing,
              style: context.font14().copyWith(
                color: context.cvColors().textSecond,
              ),
            ),
          ),
          const SizedBox(width: 30),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // 复制图标骨架
                Skeleton.leaf(
                  child: Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: context.cvColors().divideSecondLine,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                // 哈希值文本骨架
                Skeleton.leaf(
                  child: Container(
                    height: 20,
                    width: 120,
                    decoration: BoxDecoration(
                      color: context.cvColors().divideSecondLine,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
