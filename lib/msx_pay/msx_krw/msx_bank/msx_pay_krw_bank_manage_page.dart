import 'dart:io';

import 'package:msx/msx_apis/msx_pay/msx_pay_respository.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_krw/msx_bank/msx_pay_krw_bank_controller.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_pay_home_controller.dart';
import 'package:msx/msx_pay/msx_pay/msx_routers/msx_pay_routers.dart';
import 'package:msx/msx_pay/msx_pay/msx_tool/msx_bank_number_string_extension.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_pay/msx_krw/msx_bank/msx_model/msx_pay_krw_bank_card_model.dart';

class MSXPayKrwBankManagePage extends StatefulWidget {
  const MSXPayKrwBankManagePage({Key? key}) : super(key: key);

  @override
  State<MSXPayKrwBankManagePage> createState() => MSX_JuPayKrwBankManagePageState();
}

class MSX_JuPayKrwBankManagePageState extends State<MSXPayKrwBankManagePage> {
  final MSXPayHomeController homeController = Get.find<MSXPayHomeController>();
  late MSXPayKrwBankController controller;
  final networkRepository = MSXPayRepository();

  @override
  void initState() {
    if (Get.isRegistered<MSXPayKrwBankController>()) {
      controller = Get.find<MSXPayKrwBankController>();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        controller.refreshCards(init: true);
      });
    } else {
      controller = Get.put(MSXPayKrwBankController(), permanent: true);
    }
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().msx_pay_krw_manageBankCards,
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(children: [
          Expanded(
            child: Obx(() {
              if (controller.isLoadingAddBankCard.value) {
                return const MSXPayKrwLoadingBankCardsShimmerWidget();
              }

              if (controller.cards.isEmpty) {
                return const Column(
                  children: [
                    SizedBox(
                      height: 40,
                    ),
                    MSXEmptyDataWidget()
                  ],
                );
              }
              return ListView.builder(
                itemCount: controller.cards.length,
                itemBuilder: (context, index) {
                  final card = controller.cards[index];
                  return singleCardCell(card);
                },
              );
            }),
          ),
          InkWell(
              onTap: () {
                context.push(MSXPayRouterManifest.MSXPayKrwAddBankCardPage);
              },
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: 8),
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
        ]),
      ),
    );
  }

  Widget singleCardCell(MSXPayKrwBankCardModel card) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(
            color:
            // card.id == controller.defaultBankCardForPay?.id
            //     ? context.cvColors().textFirst
            //     :
            context.cvColors().borderSubtle,
            width: 1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: InkWell(
        onTap: () {
          // if (card.cardStatus != 1) return;
          if (controller.isEdit.value) {
            showBasicDialog(
              iconWidget: SvgPicture.asset(
                context.assetNoDark(MsximageAsset.assetSvgMsxJupayDialogWaring),
                width: 44,
                height: 44,
              ),
              title: context.l10n().msx_pay_savo_del_bank_card,
              content: '${context.l10n().msx_pay_savo_del_bank_card_content.format(['(${_last4(card.cardNumber)})'])}',
              contentIsCenter: true,
              negativeText: context.l10n().cancel,
              positiveText: context.l10n().confirm,
              positiveOnPressed: () {
                context.pop();
                controller.delCard(card);
              },
              context: context,
            );
          }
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
            SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxJupayJuPayCardDel),
              width: 16,
              height: 15.23,
            )
          ],
        ),
      ),
    );
  }
}

String _last4(String? value) {
  if (value == null) return '';
  if (value.length <= 4) {
    return value;
  }
  return value.substring(value.length - 4);
}

class MSXPayKrwLoadingBankCardsShimmerWidget extends StatelessWidget {
  const MSXPayKrwLoadingBankCardsShimmerWidget({super.key});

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
      const SizedBox(
        height: 16,
      ),
      _placeholderWidget(context)
    ]);
  }

  Widget _placeholderWidget(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: 60,
        decoration: BoxDecoration(
          color: Colors.grey.shade300,
          borderRadius: BorderRadius.circular(8),
        ),
      ).intoShimmer(context),
    );
  }
}
