import 'package:msx/msx_common/msx_exact_money.dart';
import 'package:msx/msx_biz/msx_main/msx_index.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_deposit/msx_ui/msx_safety_wallet_deposit_currency_list.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/msx_text-input-formatter/msx_formatter.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_wallets/msx_widget/msx_wallets_withdraw_input.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:r_dotted_line_border/r_dotted_line_border.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_user_balance_model.dart';
import 'package:msx/msx_wallets/msx_models/msx_wallets_recharge_model.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_deposit/msx_controller/msx_safety_wallet_deposit_controller.dart';

/// 保险库充值页面
class MSXSafetyWalletDepositPage extends StatefulWidget {
  final MSXWalletUserBalanceModel? balance;
  final MSXWalletsChainInfoModel? chain;
  const MSXSafetyWalletDepositPage({Key? key, this.balance, this.chain})
      : super(key: key);

  @override
  State<MSXSafetyWalletDepositPage> createState() =>
      MSX_SafetyWalletDepositPageState();
}

class MSX_SafetyWalletDepositPageState extends State<MSXSafetyWalletDepositPage> {
  late final MSXSafetyWalletDepositController controller;

  String? inputAmountErrorText;

  @override
  void initState() {
    super.initState();
    controller = Get.put(MSXSafetyWalletDepositController());
    if (widget.balance != null) {
      controller.selectCoin(widget.balance!);
    }
    if (widget.chain != null) {
      controller.selectCurCoinChain(widget.chain!);
    }
    // WidgetsBinding.instance.addPostFrameCallback((_) {
    // });
  }

  @override
  void dispose() {
    // 删除控制器
    Get.delete<MSXSafetyWalletDepositController>();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.cvColors().bgFirst,
      appBar: MSXJCAppBar(
        title: context.l10n().safety_wallet_deposit_title,
        actions: [
          InkWell(
            onTap: () {
              context.push(
                  MSXWalletMainRouters.walletSpotSafetyWalletDealRecordPagePath);
            },
            child: SvgPicture.asset(
              width: 24,
              height: 24,
              context.asset(MsximageAsset.assetSvgMsxSpotHistoryIcon,
                  noDark: true),
              colorFilter: ColorFilter.mode(
                context.cvColors().textFirst,
                BlendMode.srcIn,
              ),
            ),
          ),
        ],
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () {
          FocusManager.instance.primaryFocus?.unfocus();
        },
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(MSXUIConstants.px_16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: MSXUIConstants.px_16),
                    // Crypto 选择
                    _buildCryptoSelector(),
                    const SizedBox(height: MSXUIConstants.px_24),
                    // Amount 输入框
                    _buildAmountInput(),
                    const SizedBox(height: MSXUIConstants.px_24),
                    // 提示信息
                    _buildInfoCard(),
                  ],
                ),
              ),
            ),
            // 底部区域
            _buildBottomSection(),
          ],
        ),
      ),
    );
  }

  /// 构建加密货币选择器
  Widget _buildCryptoSelector() {
    return Obx(() {
      String itemLogo = controller.selectedCoin.value?.coinLogo ?? '';
      String itemName = controller.selectedCoin.value?.coinName ?? '';
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n().safety_wallet_deposit_coin,
            style: context.cvColors().textFirst.s14W400,
          ),
          const SizedBox(height: MSXUIConstants.px_4),
          GestureDetector(
            onTap: _showCryptoSelector,
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.px_8),
              decoration: BoxDecoration(
                color: context.cvColors().bgInput,
                borderRadius: BorderRadius.circular(MSXUIConstants.px_6),
              ),
              child: Row(
                children: [
                  // 币种图标
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: MSXJCNetWorkImage(
                      itemLogo,
                      isCircle: true,
                      fit: BoxFit.fill,
                      placeholderWidget:
                      SvgPicture.asset(MsximageAsset.assetSvgMsxIconsCoinDefault),
                    ),
                  ),
                  const SizedBox(width: MSXUIConstants.px_4),
                  // 币种名称
                  Text(
                    itemName.toUpperCase(),
                    style: context.cvColors().textFirst.s14W500,
                  ),
                  const Spacer(),
                  SvgPicture.asset(
                    MsximageAsset.assetSvgMsxWalletsCaretDown,
                    width: 16,
                    height: 16,
                    colorFilter: ColorFilter.mode(
                      context.cvColors().textFirst,
                      BlendMode.srcATop,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    });
  }

  /// 构建金额输入框
  Widget _buildAmountInput() {
    return Obx(() {
      String inputAmountPlaceHold = '${context.l10n().min_amount}0';

      if (controller.curCoinSelectedChain != null) {
        inputAmountPlaceHold =
            "${context.l10n().min_amount}${controller.curCoinSelectedChain!.withdrawMinAmount?.toDecimalString() ?? ''}";
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MSXWalletsWithdrawInput(
            title: '',
            titleWidget: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  context.l10n().safety_wallet_deposit_amount,
                  style: context
                      .font14()
                      .copyWith(color: context.cvColors().textFirst),
                ),
                InkWell(
                  onTap: () {
                    var limitModel = controller.spotWithdrawLimitModel;
                    String remain = limitModel?.remainAmount
                            ?.toString()
                            .toDecimalString() ??
                        "";
                    String total =
                        limitModel?.totalAmount?.toString().toDecimalString() ??
                            "";
                    if (remain.isEmpty || total.isEmpty) {
                      return;
                    }

                    String content =
                        "${context.l10n().safety_wallet_deposit_withdrawal_limit_24_total}: $total ${'USDT'.toUpperCase()}";
                    content = "$content\n\n";
                    content =
                        "$content${context.l10n().safety_wallet_deposit_withdrawal_limit_24_remain}: $remain ${'USDT'.toUpperCase()}";

                    showBasicDialog(
                        context: context,
                        title: context
                            .l10n()
                            .safety_wallet_deposit_withdrawal_limit,
                        content: content,
                        positiveText: context.l10n().i_know);
                  },
                  child: Container(
                    decoration: BoxDecoration(
                        border: RDottedLineBorder(
                      dottedLength: 1,
                      dottedSpace: 2,
                      bottom: BorderSide(
                        color: context.cvColors().textDisable,
                      ),
                    )),
                    child: Text(
                      context.l10n().safety_wallet_deposit_withdrawal_limit,
                      style: context
                          .font14()
                          .copyWith(color: context.cvColors().textSecond),
                    ),
                  ),
                )
              ],
            ),
            content: null,
            placeHold: inputAmountPlaceHold,
            error: inputAmountErrorText,
            leftActionWidget: null,
            rightActionWidget: Row(
              children: [
                Text(
                  controller.selectedCoinName.toUpperCase(),
                  style: context.h3().copyWith(
                      color: context.cvColors().textFirst,
                      fontWeight: FontWeight.w500),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 1,
                  height: 11,
                  color: context.cvColors().borderStrong,
                ),
                const SizedBox(width: 12),
                InkWell(
                  onTap: () {
                    String amount =
                        controller.selectedCoin.value?.coinAvailableAmount ??
                            '';
                    controller.amountController.text = amount;
                    //updateInputePresion();
                    updateInputeAmountError(controller.amountController.text);
                  },
                  child: Text(
                    context.l10n().all,
                    style: context.h3().copyWith(
                        color: context.cvColors().main,
                        fontWeight: FontWeight.w500),
                  ),
                )
              ],
            ),
            inputType: const TextInputType.numberWithOptions(decimal: true),
            focusNode: controller.amountFocusNode,
            formatList: [
              MSXMaxValueTextInputFormatter(
                  controller.selectedCoin.value?.coinAvailableAmount ?? '0.0'),
              MSXNumberTextInputFormatter(
                  decimalSeparator: MSXAppInfoManager().decimalSeparator(),
                  decimalDigits: getWithdrawPresion(),
                  groupSeparator: MSXAppInfoManager().groupSeparator()),
            ],
            textController: controller.amountController,
            onChanged: (value) {
              updateInputeAmountError(value);
            },
            onEditingComplete: null,
            onSubmitted: null,
            edit: true,
          ),
          const SizedBox(height: MSXUIConstants.px_4),
          // 可用余额
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context.l10n().safety_wallet_deposit_available,
                style: context.cvColors().textThird.s12W400,
              ),
              Row(
                children: [
                  Text(
                    controller.availableBalance.toString().toDecimalString() ??
                        zeroFormatted(),
                    style: context.cvColors().textFirst.s12W400,
                  ),
                  const SizedBox(width: MSXUIConstants.px_4),
                  Text(
                    controller.selectedCoinName.toUpperCase(),
                    style: context.cvColors().textFirst.s12W400,
                  ),
                ],
              ),
            ],
          ),
        ],
      );
    });
  }

  updateInputePresion() {
    String amount =
        (msxLocalizedMoneyDecimal(controller.amountController.text) ?? Decimal.zero).toString();
    if (controller.amountController.text.isNotEmpty) {
      String amountFix = amount.toDecimalString(
              scale: getWithdrawPresion(), mode: MSXRoundingMode.floor) ??
          '0';
      // 删除小数点后多余的零
      // String trimmedNumber = amountFix.contains('.')
      //     ? amountFix
      //         .replaceAll(RegExp(r"0*$"), '')
      //         .replaceAll(RegExp(r"\.$"), '')
      //     : amountFix;
      controller.amountController.text = amountFix;
    }
  }

  int getWithdrawPresion() {
    int maxPresion = 16;
    if (controller.curCoinSelectedChain == null ||
        controller.curCoinSelectedChain?.withdrawPrecision == null) {
      maxPresion = controller.selectedCoin.value?.coinPrecision ?? 16;
    } else {
      maxPresion =
          controller.curCoinSelectedChain?.withdrawPrecision?.toInt() ?? 16;
    }
    return maxPresion;
  }

  updateInputeAmountError(String value) {
    if (controller.amountController.text.isEmpty) {
      setState(() {
        inputAmountErrorText = null;
      });
      return;
    }
    // 输入、余额和限额直接从十进制字符串比较，保留最小单位精度。
    final dValue = msxLocalizedMoneyDecimal(value);
    if (dValue == null) return;

    final userBalance = msxMoneyDecimal(
        controller.selectedCoin.value?.coinAvailableAmount);
    if (userBalance == null) return;
    if (dValue > userBalance) {
      setState(() {
        inputAmountErrorText = context.l10n().insufficient_balance;
      });
      return;
    }

    if (controller.curCoinSelectedChain != null) {
      final minWithdraw = msxMoneyDecimal(
          controller.curCoinSelectedChain!.withdrawMinAmount ?? '0');
      if (minWithdraw == null) return;
      // double dValue = double.parse(value);
      if (dValue < minWithdraw) {
        setState(() {
          inputAmountErrorText =
              context.l10n().jc_count_cannot_be_lower_than.format([
            (controller.curCoinSelectedChain!.withdrawMinAmount ?? '')
                    .toDecimalString() ??
                '',
            controller.curCoinSelectedChain!.currency?.toUpperCase() ?? ''
          ]);
        });
      } else {
        setState(() {
          inputAmountErrorText = null;
        });
      }
    } else {
      setState(() {
        inputAmountErrorText = null;
      });
    }
  }

  /// 构建信息提示卡片
  Widget _buildInfoCard() {
    return Obx(() {
      final coinName = controller.selectedCoinName;
      return Container(
        padding: const EdgeInsets.all(MSXUIConstants.px_12),
        decoration: BoxDecoration(
          color: context.cvColors().bgSecond,
          borderRadius: BorderRadius.circular(MSXUIConstants.px_6),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 信息图标
            Icon(
              Icons.info,
              size: 16,
              color: context.cvColors().textFirst,
            ),
            const SizedBox(width: MSXUIConstants.px_8),
            // 提示文字
            Expanded(
              child: Text(
                context
                    .l10n()
                    .safety_wallet_deposit_info_text
                    .format([coinName.toUpperCase()]),
                style: context.cvColors().textFirst.s12W400,
              ),
            ),
          ],
        ),
      );
    });
  }

  /// 构建底部区域
  Widget _buildBottomSection() {
    return Container(
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        border: Border(
          top: BorderSide(
            color: context.cvColors().borderSubtle,
            width: 0.5,
          ),
        ),
      ),
      child: SafeArea(
        child: Container(
          padding: const EdgeInsets.all(MSXUIConstants.px_20),
          child: Row(
            children: [
              // 左侧金额信息
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      context.l10n().safety_wallet_deposit_amount_received,
                      style: context.cvColors().textSecond.s12W400,
                    ),
                    const SizedBox(height: MSXUIConstants.px_4),
                    Obx(() {
                      var inputAmount = controller.inputAmount.value;

                      /// 计算接收金额
                      var amount = inputAmount.toDecimalString() ?? '-';
                      if (amount.isEmpty) {
                        amount = '--';
                      }

                      return Row(
                        children: [
                          Text(
                            amount,
                            style: context.cvColors().textFirst.s16W500,
                          ),
                          const SizedBox(width: MSXUIConstants.px_4),
                          Text(
                            controller.selectedCoinName.toUpperCase(),
                            style: context.cvColors().textFirst.s16W500,
                          ),
                        ],
                      );
                    }),
                    const SizedBox(height: MSXUIConstants.px_4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.only(bottom: 1),
                          decoration: BoxDecoration(
                            border: RDottedLineBorder(
                              dottedLength: 2,
                              dottedSpace: 2,
                              bottom: BorderSide(
                                color: context.cvColors().textSecond,
                              ),
                            ),
                          ),
                          child: Text(
                            context.l10n().safety_wallet_deposit_network_fee,
                            style: context.cvColors().textSecond.s12W400,
                          ),
                        ),
                        const SizedBox(width: MSXUIConstants.px_4),
                        Text(
                          context.l10n().safety_wallet_deposit_pay_by_msx_com,
                          style: context.cvColors().textFirst.s12W400,
                        ),
                        const SizedBox(width: MSXUIConstants.px_2),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: MSXUIConstants.px_20),
              // 充值按钮
              Obx(() => SizedBox(
                    width: 124,
                    height: 40,
                    child: GestureDetector(
                      onTap: canWithdraw() ? _onDeposit : null,
                      child: Container(
                        decoration: BoxDecoration(
                          color: canWithdraw()
                              ? context.cvColors().bgInversePrimary
                              : context.cvColors().bgDisable,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Center(
                          child: controller.isLoading.value
                              ? SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      context.cvColors().textInverseMain,
                                    ),
                                  ),
                                )
                              : Text(
                                  context
                                      .l10n()
                                      .safety_wallet_deposit_deposit_button,
                                  style: canWithdraw()
                                      ? context
                                          .cvColors()
                                          .textInverseMain
                                          .s16W500
                                      : context.cvColors().textDisable.s16W500,
                                ),
                        ),
                      ),
                    ),
                  )),
            ],
          ),
        ),
      ),
    );
  }

  /// 显示加密货币选择器
  void _showCryptoSelector() {
    showModalBottomSheet(
        useSafeArea: true,
        isScrollControlled: true,
        isDismissible: true,
        context: context,
        barrierColor: context.cvColors().toastBackground,
        backgroundColor: context.cvColors().bgFirst,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
        constraints:
            BoxConstraints(maxHeight: MediaQuery.of(context).size.height - 100),
        builder: (context) {
          return const MSXSafetyWalletDepositCurrencyList();
        });
  }

  /// 充值操作
  void _onDeposit() {
    controller.deposit(context);
  }

  ///判断是否可以提现
  bool canWithdraw() {
    bool can = true;
    // 检查输入是否为空或有错误
    if (controller.amountController.text.isEmpty ||
        inputAmountErrorText != null) {
      can = false;
    }
    // 检查输入金额是否大于0
    final amount = msxLocalizedMoneyDecimal(controller.amountController.text);
    if (amount == null || amount <= Decimal.zero ||
        !msxMoneyCovers(controller.selectedCoin.value?.coinAvailableAmount ?? '', amount.toString()) ||
        !msxValidMoneyInput(amount.toString(), getWithdrawPresion(),
            minimum: controller.curCoinSelectedChain?.withdrawMinAmount)) {
      can = false;
    }
    // 检查是否选择了链
    if (controller.curCoinSelectedChain == null) {
      can = false;
    }
    
    return can;
  }
}
