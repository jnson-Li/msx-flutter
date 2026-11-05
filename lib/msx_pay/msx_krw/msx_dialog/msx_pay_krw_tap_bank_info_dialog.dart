import 'dart:io';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_krw/msx_bank/msx_pay_krw_bank_controller.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';

import 'package:msx/msx_pay/msx_krw/msx_bank/msx_model/msx_pay_krw_bank_info_model.dart';

void showKrwTapBankInfoDialog(
    BuildContext context, void Function(MSXPayKrwBankInfoModel bankInfo) onTapBankInfo) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    barrierColor: context.cvColors().toastBackground,
    backgroundColor: Colors.transparent,
    useSafeArea: false,
    builder: (context) {
      return MSX_BankInfosContent(
        onTapBankInfo: onTapBankInfo,
      );
    },
  );
}

class MSX_BankInfosContent extends StatefulWidget {
  MSX_BankInfosContent({
    super.key,
    required this.onTapBankInfo,
  });

  final void Function(MSXPayKrwBankInfoModel bankInfo) onTapBankInfo;

  @override
  State<MSX_BankInfosContent> createState() => MSX_BankInfosContentState();
}

class MSX_BankInfosContentState extends State<MSX_BankInfosContent> {
  late MSXPayKrwBankController controller;

  @override
  void dispose() {
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    if (Get.isRegistered<MSXPayKrwBankController>()) {
      controller = Get.find<MSXPayKrwBankController>(); // 若未懒加载
      // controller.refreshCards(init: true);
    } else {
      controller = Get.put(MSXPayKrwBankController());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 22),
        decoration: BoxDecoration(
          color: context.cvColors().bgFirst,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              height: 6.0,
            ),
            SizedBox(
              height: 3.0,
              width: 31,
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
              ),
            ),
            const SizedBox(
              height: 3.0,
            ),
            const SizedBox(
              height: 14,
            ),
            // 标题
            Align(
                child: Text(
                  context.l10n().msx_pay_krw_chooseBank,
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      height: 26 / 18,
                      color: context.cvColors().textFirst),
                ),
                alignment: AlignmentDirectional.centerStart),
            const SizedBox(
              height: 12,
            ), // 内容选项
            // Code码标签
            SizedBox(
              height: 288,
              child: controller.bankInfoLists.isEmpty
                  ? const Center(
                      child: MSXEmptyDataWidget(),
                    )
                  : ListView.builder(
                      itemCount: controller.bankInfoLists.length,
                      itemBuilder: (context, index) {
                        final bankInfo = controller.bankInfoLists[index];
                        return singleBankInfoCell(bankInfo);
                      },
                    ),
            ),
            // const SizedBox(height: 16),
            Platform.isIOS ? const SizedBox(height: 20) : const SizedBox(height: 0),
          ],
        ),
      ),
    );
  }

  Widget singleBankInfoCell(MSXPayKrwBankInfoModel bankInfo) {
    return Container(
      // margin: const EdgeInsets.only(bottom: 16),
      child: InkWell(
          onTap: () {
            widget.onTapBankInfo.call(bankInfo);
          },
          child: Container(
            height: 48,
            alignment: Alignment.center,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                Expanded(
                  // 添加 Expanded 防止文本溢出
                  child: Text(
                    bankInfo.bankName ?? '',
                    style: context.cvColors().textFirst.s16W400,
                    overflow: TextOverflow.ellipsis, // 添加文本溢出处理
                  ),
                ),
                Obx(() => controller.addBankInfo.value?.bankCode == bankInfo.bankCode
                    ? SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxIconsCommonCheckedIconV2),
                        width: 20, height: 20)
                    : const SizedBox(
                        width: 20,
                      )),
              ],
            ),
          )),
    );
  }
}
