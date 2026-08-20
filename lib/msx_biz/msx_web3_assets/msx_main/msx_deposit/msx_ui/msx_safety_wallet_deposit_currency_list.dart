import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_user_balance_model.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_constant.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_wallets/msx_widget/msx_wallets_tag.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:get/get.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_deposit/msx_controller/msx_safety_wallet_deposit_controller.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_deposit/msx_controller/msx_safety_wallet_deposit_list_controller.dart';

/// 币种选择列表页面
class MSXSafetyWalletDepositCurrencyList extends StatefulWidget {
  const MSXSafetyWalletDepositCurrencyList({Key? key}) : super(key: key);

  @override
  State<MSXSafetyWalletDepositCurrencyList> createState() =>
      MSX_SafetyWalletDepositCurrencyListState();
}

class MSX_SafetyWalletDepositCurrencyListState
    extends State<MSXSafetyWalletDepositCurrencyList> {
  late final MSXSafetyWalletDepositController controller;
  bool _createdListController = false;

  @override
  void initState() {
    super.initState();
    if (Get.isRegistered<MSXSafetyWalletDepositController>()) {
      controller = Get.find<MSXSafetyWalletDepositController>();
    } else {
      controller = Get.put(MSXSafetyWalletDepositListController());
      _createdListController = true;
    }
  }

  @override
  void dispose() {
    if (_createdListController &&
        Get.isRegistered<MSXSafetyWalletDepositListController>()) {
      Get.delete<MSXSafetyWalletDepositListController>();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: MSXCommonDialogHeaderWidget(title: context.l10n().safety_wallet_deposit_select_coin),
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.center,
          child: Row(
            children: [
              Text(
                context.l10n().safety_wallet_deposit_list_crypto,
                style: context.cvColors().textThird.s14W400,
              ),
              const Spacer(),
              Text(
                context.l10n().safety_wallet_deposit_list_ex_balance,
                style: context.cvColors().textThird.s12W400,
              ),
            ],
          ),
        ),
        // 币种列表
        Flexible(
          fit: FlexFit.loose,
          child: Obx(() {
            if (controller.isLoadingBalances.value) {
              return const MSX_CurrencyListSkeleton();
            }

            final list = controller.coinList.toList();

            if (list.isEmpty) {
              return _buildEmptyState();
            }

            return _buildCurrencyList(list);
          }),
        ),
        SizedBox(
          height: MediaQuery.of(context).padding.bottom,
        ),
      ],
    );
  }

  /// 构建币种列表
  Widget _buildCurrencyList(List<MSXWalletUserBalanceModel> list) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const ClampingScrollPhysics(),
      itemCount: list.length,
      itemBuilder: (context, index) { 
        final balance = list[index];
        return _buildCurrencyItem(context, balance);
      },
    );
  }

  /// 构建币种项
  Widget _buildCurrencyItem(BuildContext context, MSXWalletUserBalanceModel model) {
    String itemLogo = model.coinLogo ?? '';
    String itemName = model.coinName ?? '';
    String itemAmount = model.coinAvailableAmount ?? '';
    String itemDetailName = model.coinFullName ?? '';
    MSXCurrencyConfig? config = controller.spotCoinList
        .firstOrNullWhere((element) => element.id?.toString() == model.coinId);

    bool suspend = config?.withdrawStatus == 0;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        MSXLoading.show();
        controller.requestCoinChain(model.coinId ?? '').then((value) {
          if (value != null) {
            controller.selectCurCoinChain(value);
            controller.selectCoin(model);
            MSXLoading.dismiss();
            Navigator.of(context).pop({
              MSXConstant.depositCoinKey: model,
              MSXConstant.depositChainKey: value,
            });
          } else {
            MSXLoading.dismiss();
            XCMToast.error(context.l10n().wallet_network_china_suspended);
          }
        }).catchError((error) {
          MSXLoading.dismiss();
        });
      },
      child: Container(
        height: 66,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        alignment: Alignment.centerLeft,
        child: Row(
          children: [
            // 币种图标
            SizedBox(
              width: 28,
              height: 28,
              child: MSXJCNetWorkImage(
                itemLogo,
                isCircle: true,
                fit: BoxFit.fill,
                placeholderWidget: SvgPicture.asset(MsximageAsset.assetSvgMsxIconsCoinDefault),
              ),
            ),
            const SizedBox(width: 12),
            // 币种信息
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      itemName.toUpperCase(),
                      style: context.cvColors().textFirst.s16W500,
                    ),
                    suspend
                        ? Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: MSXWalletsTag(
                              bgColor: context.cvColors().mainA10,
                              textColor: context.cvColors().main,
                              text: context.l10n().wallet_pause,
                            ),
                          )
                        : const SizedBox()
                  ],
                ),
                Visibility(
                  visible: itemDetailName.isNotEmpty,
                  child: Text(
                    itemDetailName,
                    style: context.cvColors().textThird.s12W400,
                  ),
                ),
              ],
            ),
            const Spacer(),
            // 余额
            Text(
              itemAmount.toDecimalString() ?? zeroFormatted(),
              style: context.cvColors().textFirst.s16W500,
            ),
          ],
        ),
      ),
    );
  }

  /// 构建空状态
  Widget _buildEmptyState() {
    return Container(
      height: 180,
      alignment: Alignment.center,
      child: const MSXEmptyDataWidget(top: 40),
    );
  }
}

/// 币种列表骨架屏组件
class MSX_CurrencyListSkeleton extends StatelessWidget {
  const MSX_CurrencyListSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const ClampingScrollPhysics(),
      padding: const EdgeInsets.only(top: MSXUIConstants.px_16),
      itemCount: 2,
      itemBuilder: (context, index) {
        return Skeletonizer(
          enabled: true,
          effect: ShimmerEffect(
            baseColor: context.cvColors().divideSecondLine.withValues(alpha: 0.3),
            highlightColor: context.cvColors().divideSecondLine.withValues(alpha: 0.1),
            duration: const Duration(milliseconds: 1200),
          ),
          child: _buildSkeletonItem(context),
        );
      },
    );
  }

  Widget _buildSkeletonItem(BuildContext context) {
    return Container(
      height: 66,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      alignment: Alignment.centerLeft,
      child: Row(
        children: [
          // 币种图标骨架
          Skeleton.leaf(
            child: Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: context.cvColors().divideSecondLine,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: 12),
          // 币种信息骨架
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 币种名称骨架
              Skeleton.leaf(
                child: Container(
                  height: 24,
                  width: 48,
                  decoration: BoxDecoration(
                    color: context.cvColors().divideSecondLine,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 2),
              // 币种全名骨架
              Skeleton.leaf(
                child: Container(
                  height: 16,
                  width: 60,
                  decoration: BoxDecoration(
                    color: context.cvColors().divideSecondLine,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ],
          ),
          const Spacer(),
          // 余额骨架
          Skeleton.leaf(
            child: Container(
              height: 24,
              width: 80,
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
}
