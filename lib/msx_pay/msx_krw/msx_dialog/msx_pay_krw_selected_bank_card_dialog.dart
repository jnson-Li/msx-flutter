import 'dart:io';

import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_krw/msx_bank/msx_pay_krw_bank_controller.dart';
import 'package:msx/msx_pay/msx_krw/msx_bank/msx_model/msx_pay_krw_bank_card_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_routers/msx_pay_routers.dart';
import 'package:msx/msx_pay/msx_pay/msx_tool/msx_bank_number_string_extension.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';

void showKrwSelectedBankCardDialog(
    BuildContext context, void Function(MSXPayKrwBankCardModel bankCard) onSelectedBankCard) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    barrierColor: context.cvColors().toastBackground,
    backgroundColor: Colors.transparent,
    useSafeArea: false,
    builder: (context) {
      return MSX_BankCardsContent(
        onSelectedBankCard: onSelectedBankCard,
      );
    },
  );
}

class MSX_BankCardsContent extends StatefulWidget {
  MSX_BankCardsContent({
    super.key,
    required this.onSelectedBankCard,
  });

  final void Function(MSXPayKrwBankCardModel bankCard) onSelectedBankCard;

  @override
  State<MSX_BankCardsContent> createState() => MSX_BankCardsContentState();
}

class MSX_BankCardsContentState extends State<MSX_BankCardsContent> {
  final TextEditingController _codeController = TextEditingController();
  late MSXPayKrwBankController controller;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    if (Get.isRegistered<MSXPayKrwBankController>()) {
      controller = Get.find<MSXPayKrwBankController>(); // 若未懒加载
      // controller.refreshCards(init: true);
    } else {
      controller = Get.put(MSXPayKrwBankController(), permanent: true);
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
            Row(
              children: [
                Text(
                  context.l10n().msx_pay_krw_chooseBankCard,
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      height: 26 / 18,
                      color: context.cvColors().textFirst),
                ),
                const Spacer(),
                InkWell(
                    onTap: () {
                      context.pop();
                      context.push(MSXPayRouterManifest.MSXPayKrwBankManagePage);
                    },
                    child: Container(
                      padding: const EdgeInsets.only(left: 20),
                      child: SvgPicture.asset(
                        context.asset(MsximageAsset.assetSvgMsxJupayBankEdit, noDark: true),
                        width: 24,
                        height: 24,
                        colorFilter: ColorFilter.mode(
                          context.cvColors().textFirst,
                          BlendMode.srcATop,
                        ),
                      ),
                    ))
              ],
            ),
            const SizedBox(
              height: 24,
            ), // 内容选项
            // Code码标签
            SizedBox(
              height: 329,
              child: Obx(
                () {
                  if (controller.isLoadingAddBankCard.value == true) {
                    return const MSX_JuPayKrwLoadingBankCardsShimmerWidget();
                  } else {
                    return controller.cards.isEmpty
                        ? const MSXEmptyDataWidget()
                        : ListView.builder(
                            itemCount: controller.cards.length,
                            itemBuilder: (context, index) {
                              final card = controller.cards[index];
                              return singleCardCell(card);
                            },
                          );
                  }
                },
              ),
            ),
            const SizedBox(height: 28),
            InkWell(
                onTap: () {
                  Navigator.of(context).pop();
                  // context.push(MSXPayRouterManifest.MSXPayKrwAppealPage);
                  context.push(MSXPayRouterManifest.MSXPayKrwAddBankCardPage);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
                  decoration: BoxDecoration(
                    color: context.cvColors().main,
                    borderRadius: BorderRadius.circular(26),
                  ),
                  width: double.infinity,
                  height: 48,
                  alignment: Alignment.center,
                  child: Text(
                    context.l10n().msx_pay_krw_addCard,
                    style: context.cvColors().white.s16W500,
                  ),
                )),
            // const SizedBox(height: 16),
            Platform.isIOS ? const SizedBox(height: 20) : const SizedBox(height: 0),
          ],
        ),
      ),
    );
  }

  Widget singleCardCell(MSXPayKrwBankCardModel card) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(
            color: card.id == controller.defaultBankCardForPay?.id
                ? context.cvColors().borderInput
                : context.cvColors().borderSubtle,
            width: 1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: InkWell(
        onTap: () {
          controller.defaultBankCardForPay = card;
          widget.onSelectedBankCard(card);
        },
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${card.bankName ?? ''}',
                  style: context.cvColors().textFirst.s14W500,
                ),
                Text('${card.cardNumber.asBankNumberFormat()}',
                    style: context.cvColors().textThird.s12W400),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class MSX_JuPayKrwLoadingBankCardsShimmerWidget extends StatelessWidget {
  const MSX_JuPayKrwLoadingBankCardsShimmerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      _placeholderWidget(context),
      const SizedBox(
        height: 16,
      ),
      _placeholderWidget(context),
      const SizedBox(
        height: 16,
      ),
      _placeholderWidget(context),
      const SizedBox(
        height: 16,
      ),
      _placeholderWidget(context),
    ]);
  }

  Widget _placeholderWidget(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: 38 + 12 + 12,
        decoration: BoxDecoration(
          color: Colors.grey.shade300,
          borderRadius: BorderRadius.circular(8),
        ),
      ).intoShimmer(context),
    );
  }
}
