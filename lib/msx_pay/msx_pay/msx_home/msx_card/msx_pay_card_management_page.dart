import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:msx/msx_apis/msx_pay/msx_pay_respository.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_pay_home_controller.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_asset_overview_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_card_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_card/msx_pay_card_management_controller.dart';

class MSXPayCardManagementPage extends StatefulWidget {
  const MSXPayCardManagementPage({Key? key}) : super(key: key);

  @override
  State<MSXPayCardManagementPage> createState() =>
      MSX_JuPayCardManagementPageState();
}

class MSX_JuPayCardManagementPageState extends State<MSXPayCardManagementPage> {
  final MSXPayHomeController homeControllercontroller =
      Get.find<MSXPayHomeController>();
  late MSXPayCardManagementController controller;
  final networkRepository = MSXPayRepository();
  List<String?> _oldPaymentOrder = [];

  List<MSXPayAssetItemModel> _assets = [];
  List<MSXPayAssetItemModel> _backupAssets = [];

  Future request() async {
    final newOrder =
        _assets.map((e) => (e.currency ?? '').toUpperCase()).toList();
    if (!listEquals(newOrder, _oldPaymentOrder)) {
      MSXLoading.show();
      try {
        final result = await networkRepository.setPaymentPriority(
          priorityList: newOrder,
        );
        if (result == true) {
          _backupAssets = List.from(_assets);
          homeControllercontroller.pullDownRequestData();
        } else {
          _backupToAssets(_backupAssets);
        }
      } catch (e) {
        _backupToAssets(_backupAssets);
      }
      MSXLoading.dismiss();
    }
  }

  void _backupToAssets(List<MSXPayAssetItemModel> backupAssets) {
    setState(() {
      _assets = List.from(backupAssets);
    });
  }

  @override
  void initState() {
    super.initState();
    super.initState();
    if (Get.isRegistered<MSXPayCardManagementController>()) {
      controller = Get.find<MSXPayCardManagementController>(); // 若未懒加载
      controller.refreshCards(init: true);
    } else {
      controller = Get.put(MSXPayCardManagementController(), permanent: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: '卡片管理',
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 0), // 控制右边距
            child: InkWell(
              onTap: () async {
                if (controller.isEdit.value) {
                  await request();
                }
                controller.isEdit.toggle();
              },
              child: Obx(() => controller.isEdit.value
                  ? Text(
                      '完成',
                      style: context.cvColors().textFirst.s14W400,
                    )
                  : SvgPicture.asset(
                      context.asset(
                          MsximageAsset.assetSvgMsxJupayCardManagementNavigationEdit),
                      width: 24,
                      height: 24,
                    )),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(children: [
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value) {
                return const MSX_loadingCardsShimmerWidget();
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
              onTap: () {},
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: 8),
                padding:
                    const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
                decoration: BoxDecoration(
                  color: context.cvColors().bgInversePrimary,
                  borderRadius: BorderRadius.circular(26),
                ),
                width: double.infinity,
                height: 48,
                alignment: Alignment.center,
                child: Text(
                  "Bind Bank Card",
                  style: context.cvColors().textInverseMain.s16W500,
                ),
              )),
          const SizedBox(height: 16),
          Platform.isIOS
              ? const SizedBox(height: 20)
              : const SizedBox(height: 0),
        ]),
      ),
    );
  }

  Widget singleCardCell(MSXPayCardModel card) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(
            color: card.currentUse == 1
                ? context.cvColors().textFirst
                : context.cvColors().borderSubtle,
            width: 1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: InkWell(
        onTap: () {
          // if (card.cardStatus != 1) return;
          if (controller.isEdit.value) {
            showBasicDialog(
              iconWidget: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxJupayDialogWaring),
                width: 44,
                height: 44,
              ),
              title: '删除卡片',
              content: '确认要删除卡片${_last4(card.cardNum)}吗？删除后将无法使用该卡片进行入金',
              negativeText: '取消',
              positiveText: '确认',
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
            Text(
              '${card.cardBrand ?? ''} ${_last4(card.cardNum)}',
              style: card.cardStatus == 1
                  ? context.cvColors().textFirst.s16W500
                  : context.cvColors().textDisable.s16W500,
            ),
            Obx(() => controller.isEdit.value
                ? SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxJupayJuPayCardDel),
                    width: 16,
                    height: 15.23,
                  )
                : Text(
                    card.currency?.toUpperCase() ?? '',
                    style: card.cardStatus == 1
                        ? context.cvColors().textThird.s14W400
                        : context.cvColors().textDisable.s14W400,
                  ))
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

class MSX_loadingCardsShimmerWidget extends StatelessWidget {
  const MSX_loadingCardsShimmerWidget({super.key});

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
