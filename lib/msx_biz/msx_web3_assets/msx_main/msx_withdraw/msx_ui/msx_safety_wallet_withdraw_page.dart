
import 'dart:async';
import 'dart:math'; // 引入 pow
import 'package:dartx/dartx.dart';
import 'package:http/http.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/msx_text-input-formatter/msx_formatter.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_wallets/msx_widget/msx_wallets_withdraw_input.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:on_chain/solidity/contract/contract_abi.dart';
import 'package:r_dotted_line_border/r_dotted_line_border.dart';
import 'package:tuple/tuple.dart';
import 'package:web3dart/web3dart.dart';
import 'package:msx/msx_env_config.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_chain.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_gas_fee.dart';
import 'package:msx/msx_web3_wallet/msx_onchain/msx_evm/msx_onchain_evm.dart';

import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_utils.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_api/msx_saftey_wallet_web3_repository.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_model/msx_safety_home_data.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_widget/msx_select_crypto_dialog.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_web3_module/msx_gas_service.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_web3_module/msx_select_create_wallet_type_dialog.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_withdraw/msx_controller/msx_safety_wallet_withdraw_controller.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:decimal/decimal.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_web3_module/msx_vault_account_tool.dart';

/// 保险库提现页面
class MSXSafetyWalletWithdrawPage extends StatefulWidget {
  final Rxn<MSXSafetyCoinListData>? balance; // 响应式参数
  final List<MSXSafetyCoinListData> vaultHomeAssetList;
  final String? vaultAddress; // 保险库钱包地址
  final String? spotAddress; // 现货地址
  MSXSafetyWalletWithdrawPage({Key? key, this.balance, required this.vaultHomeAssetList, this.vaultAddress, this.spotAddress}) : super(key: key);

  @override
  State<MSXSafetyWalletWithdrawPage> createState() =>
      MSX_SafetyWalletWithdrawPageState();
}

class MSX_SafetyWalletWithdrawPageState extends State<MSXSafetyWalletWithdrawPage>{
  late final MSXSafetyWalletWithdrawController controller;
  String? inputAmountErrorText;
  late String mainCoinAmount = '0.0';
  final ValueNotifier<String> _gasEstimate = ValueNotifier(" ");
  var juChainInfo = isTestEnv ? gJuTestNetChainInfo : gJuChainInfo;
  var isShowGasTips = false.obs;


  @override
  void initState() {
    super.initState();
    controller = Get.put(MSXSafetyWalletWithdrawController());
    if (widget.balance?.value != null) {
      controller.selectCoin(widget.balance!.value!);
    }

    final mainCoin = widget.vaultHomeAssetList.firstWhere(
          (coin) => coin.isMain == true,
      orElse: () => MSXSafetyCoinListData(), // 如果没有找到，返回一个空对象
    );

    // 主币的 amount
    mainCoinAmount = mainCoin.amount!;

    WidgetsBinding.instance.addPostFrameCallback((_) {
    });
    _fetchGasEstimate();
  }


  @override
  void dispose() {
    // 删除控制器
    Get.delete<MSXSafetyWalletWithdrawController>();
    _gasEstimate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.cvColors().bgFirst,
      appBar: MSXJCAppBar(
        title: context.l10n().user_center_coin_withdraw,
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
      String itemLogo = widget.balance?.value?.icon ?? '';
      String itemName = widget.balance?.value?.currency ?? '';
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            // 'Crypto',
            context.l10n().cryptos,
            style: context.cvColors().textFirst.s14W400,
          ),
          const SizedBox(height: MSXUIConstants.px_4),
          GestureDetector(
            onTap: (){
              showAllCoinListDialog(context, (value) {
                MSXSafetyCoinListData coin = value as MSXSafetyCoinListData;
                // 更新 controller.selectedCoin
                widget.balance?.value = coin;
                controller.selectedCoin.value = coin;
                isShowGasTips.value = false;
                controller.amountController.text = '';

              }, tokenList: widget.vaultHomeAssetList,
                  chainInfo: null,
                  walletAddress:'',
                  returnModel: true,
              );
            },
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
      String inputAmountPlaceHold = '${context.l10n().min_amount}1';

      if (widget.balance != null) {
        inputAmountPlaceHold =
        "${context.l10n().min_amount}${widget.balance!.value?.withdrawMinAmount?.toDecimalString() ?? ''}";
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
                  context.l10n().amount,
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
                        "${context.l10n().wallets_24_total_withdraw_limit}: $total ${'USDT'.toUpperCase()}";
                    content = "$content\n\n";
                    content =
                    "$content${context.l10n().wallets_24_remain_withdraw_limit}: $remain ${'USDT'.toUpperCase()}";

                    showBasicDialog(
                        context: context,
                        title: context.l10n().wallets_withdrawal_limit,
                        content: content,
                        positiveText: context.l10n().i_know);
                  },
                  child: Container(),
                  // child: Container(
                  //   decoration: BoxDecoration(
                  //       border: RDottedLineBorder(
                  //         dottedLength: 1,
                  //         dottedSpace: 2,
                  //         bottom: BorderSide(
                  //           color: context.cvColors().textDisable,
                  //         ),
                  //       )),
                  //   child: Text(
                  //     context.l10n().wallets_withdrawal_limit,
                  //     style: context
                  //         .font14()
                  //         .copyWith(color: context.cvColors().textSecond),
                  //   ),
                  // ),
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
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Container(
                    width: 1,
                    height: 11,
                    color: Color(0xffDEDFE0),
                  ),
                ),
                InkWell(
                  onTap: () {
                    // 余额
                    String amount = widget.balance?.value?.amount ?? '';
                    double balance = double.tryParse(amount) ?? 0;
                    double gasFee = double.tryParse(_gasEstimate.value) ?? 0;
                    // 计算最大提现额度（不能小于 0）
                    double maxWithdraw = (balance - gasFee).clamp(0, balance);

                    // 非JU (主币)
                    if (widget.balance?.value?.isMain == false) {
                      maxWithdraw = balance;
                    }
                    _gasEstimate.value;
                    controller.amountController.text =
                        maxWithdraw.toDecimalString() ?? '0';
                    updateInputePresion();
                    updateInputeAmountError(controller.amountController.text);
                  },
                  child: Text(
                    context.l10n().all,
                    // 'Max',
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
                  widget.balance?.value?.amount ?? '0.0'),
              // 金额输入框限制规则
              MSXNumberTextInputFormatter(
                  decimalSeparator: MSXAppInfoManager().decimalSeparator(),
                  decimalDigits:
                 // widget.balance?.value?.decimal ?? 6,
                  8,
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
                // 'MSXAvailable',
                context.l10n().safety_wallet_deposit_available,
                style: context.cvColors().textThird.s12W400,
              ),
              Row(
                children: [
                  Text(
                    // todo 这里的精度需要后端设定，暂时写成8
                    controller.availableBalance.toDecimalString(scale: 8) ??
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
    (controller.amountController.text.reverseFormat() ?? 0).toString();
    if (controller.amountController.text.isNotEmpty) {
      String amountFix = amount.toDecimalString(
          scale: getWithdrawPresion(), mode: MSXRoundingMode.floor) ??
          '0';
      controller.amountController.text = amountFix;
    }
  }

  // 点击最大 更新金额输入框
  int getWithdrawPresion() {
    int maxPresion = 16;
    if (controller.curCoinSelectedChain == null ||
        controller.curCoinSelectedChain?.withdrawPrecision == null) {
      // maxPresion = widget.balance?.value?.decimal ?? 16;
      maxPresion = 8; // 经和测试沟通，固定8位，和交易所保持一致
    } else {
      maxPresion =
          controller.curCoinSelectedChain?.withdrawPrecision?.toInt() ?? 16;
    }
    return maxPresion;
  }

  // 输入框更新
  updateInputeAmountError(String value) {
    updateTips();
    if (controller.amountController.text.isEmpty) {
      setState(() {
        inputAmountErrorText = null;
      });
      return;
    }
    double dValue = value.reverseFormat() ?? 0;

    double userBalance = double.tryParse(
        widget.balance?.value?.amount ?? '0') ??
        0;
    if (dValue > userBalance) {
      setState(() {
        inputAmountErrorText = context.l10n().insufficient_balance;
      });
      return;
    }

    if (controller.curCoinSelectedChain != null) {
      double minWithdraw = double.parse(
          controller.curCoinSelectedChain!.withdrawMinAmount ?? '0');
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

  void updateTips() {
    double inputAmount = 0.0;
    double juAmount = 0.0;
    try {
      inputAmount = double.parse(controller.amountController.text);
      juAmount = double.parse(mainCoinAmount);
    } catch (e) {
      inputAmount = 0.0;
    }
    // 判断余额减去输入金额是否小于0.01
    if ((juAmount - inputAmount) < 0.01 && inputAmount != 0) {
      isShowGasTips.value = true;
    } else {
      isShowGasTips.value = false;
    }
  }


  /// 构建信息提示卡片
  Widget _buildInfoCard() {
    return Obx(() {
      // todo Gas提示
      return widget.balance!.value!.isMain! && isShowGasTips.value ? Container(
        padding: const EdgeInsets.all(MSXUIConstants.px_12),
        decoration: BoxDecoration(
          color: context.cvColors().bgOrange,
          borderRadius: BorderRadius.circular(MSXUIConstants.px_6),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 信息图标
            SvgPicture.asset(
              context.assetNoDark(MsximageAsset.assetSvgMsxSpotJuWalletInfo),
              width: 16,
              height: 16,
              colorFilter: ColorFilter.mode(
                context.cvColors().main,
                BlendMode.srcIn,
              ),
            ),
            const SizedBox(width: MSXUIConstants.px_8),
            // 提示文字
            Expanded(
              child: Text(
                context.l10n().safewallet_withdraw_gas_tips,
                //'Ju被用作Gas支付代币；建议您保留超过0.01Ju的数量，以避免后续操作中出现障碍',
                //'Ju is used as the Gas payment token; it is recommended that you retain more than 0.01 Ju to avoid obstacles in subsequent operations.',
                style: context.font14().copyWith(
                color: context.cvColors().textFirst,
                fontWeight: FontWeight.w400),
                textAlign: TextAlign.left,

              ),
            ),
          ],
        ),
      ) : Container();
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
                      // 'Amount Received',
                      context.l10n().safety_wallet_deposit_amount_received,
                      style: context.cvColors().textSecond.s12W400,
                    ),
                    const SizedBox(height: MSXUIConstants.px_4),
                    Obx(() => Row(
                      children: [
                        Text(
                          controller.amountReceived,
                          style: context.cvColors().textFirst.s16W500,
                        ),
                        const SizedBox(width: MSXUIConstants.px_4),
                        // 币种名称
                        Text(
                          controller.selectedCoinName.toUpperCase(),
                          style: context.cvColors().textFirst.s16W500,
                        ),
                      ],
                    )),
                    const SizedBox(height: MSXUIConstants.px_4),
                    Row(
                      children: [
                        Container(
                          // padding: const EdgeInsets.only(bottom: 1),
                          // decoration: BoxDecoration(
                          //   border: Border(
                          //     bottom: BorderSide(
                          //       color: context.cvColors().textSecond,
                          //       width: 0.5,
                          //       style: BorderStyle.solid,
                          //     ),
                          //   ),
                          // ),
                          child: Text(
                            //'Network Fee',
                            context.l10n().network_fee,
                            style: context.cvColors().textSecond.s12W400,
                          ),
                        ),
                        const SizedBox(width: MSXUIConstants.px_4),

                        ValueListenableBuilder<String>(
                          valueListenable: _gasEstimate,
                          builder: (context, value, _) {
                            return Text(
                              '${value} JU',
                              style: context.cvColors().textFirst.s12W400,
                            );
                          },
                        ),
                        const SizedBox(width: MSXUIConstants.px_2),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: MSXUIConstants.px_20),
              // 提现按钮
              Obx(() => SizedBox(
                width: 124,
                height: 40,
                child: GestureDetector(
                  onTap: controller.canWithdraw.value ? _onWithdraw : null,
                  child: Container(
                    decoration: BoxDecoration(
                      color: controller.canWithdraw.value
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
                        // 'Withdraw',
                        context.l10n().user_center_coin_withdraw,
                        style: controller.canWithdraw.value
                            ? context.cvColors().textInverseMain.s16W500
                            : context.cvColors().textDisable.s16W500,
                      ),
                    ),
                  ),
                ),
              ))

            ],
          ),
        ),
      ),
    );
  }

  Future<void> _onWithdraw() async {
    // 用户输入的提现数量
    final numStr = controller.amountController.text;
    final withdrawNum = double.tryParse(numStr) ?? 0;
    final balance = double.tryParse(widget.balance?.value?.amount ?? '') ?? 0;
    final mainBalance = double.tryParse(mainCoinAmount) ?? 0;
    final gasFee = double.tryParse(_gasEstimate.value) ?? 0;
    double maxWithdraw = balance;
    maxWithdraw = (balance - gasFee).clamp(0, balance);

    if (withdrawNum > maxWithdraw) {
      //XCMToast.error('提现数量超过可用额度');
      XCMToast.error(context.l10n().safewallet_exceeding_maximum_extractable_amount);
      return;
    } else if (mainBalance < gasFee) {
      XCMToast.error(context.l10n().safewallet_withdraw_gas_missing);
      return;
    }
    try {
      final testnetRpcUrl = juChainInfo.rpcList.first;
      final senderAddress = widget.vaultAddress!;
      final recipientAddress = widget.spotAddress!;
      final contractAddress = widget.balance?.value?.contract;
      final decimals = widget.balance?.value?.decimal;

      final userid = await MSXVaultAccountTool.ins.getUserIdByAddress(senderAddress);
      // 用户没导入该钱包
      if (userid == null) {
        // XCMToast.error('请先导入该钱包才能提现');
        XCMToast.error(context.l10n().safewallet_bind_import_this_wallet);
        Future.delayed(const Duration(milliseconds: 250), () async{

           bool hasWallet = await MSXVaultAccountTool.ins.checkWalletExists();
          // 无Web3钱包
          if (!hasWallet) {
            context.push(MSXWeb3WalletsRouters.web3WalletSetPsw, extra: {
              MSXWeb3WalletsRouters.IS_IMPORT_WALLET: true,
              MSXWeb3WalletsRouters.IS_VAULT: true,
            });
          } else {
            // 有Web3钱包
            MSXWeb3AccountService.ins.getPwd(context).then((psw) {
              context.push(MSXWeb3WalletsRouters.web3WalletImport, extra: {
                MSXWeb3WalletsRouters.PSW_KEY: psw,
                MSXWeb3WalletsRouters.IS_VAULT: true
              });
            });
          }


        });
        return;
      }
      final psw = await MSXWeb3AccountService.ins.getPwd(context);
      final privateKey = await MSXWeb3AccountService.ins.getPrivateKey(pwd: psw, userId: userid);

      String txHash;
      String num = controller.amountController.text;
      BigInt weiAmount = toWei(num, decimals!); // 精度18
      MSXLoading.show();
      // 主币
      if (widget.balance?.value?.isMain == true) {
        txHash = await sendJuTransaction(
          privateKey: privateKey,
          recipient: recipientAddress,
          amountWei: weiAmount,
          rpcUrl: testnetRpcUrl,
        );
      } else {
        // 发起交易
        txHash = await sendJuUsdtTransaction(
          privateKey: privateKey,
          recipient: recipientAddress,
          amount: weiAmount,
          rpcUrl: testnetRpcUrl,
          usdtContract: contractAddress!,
          chainId: juChainInfo.chainId,
          decimals: widget.balance!.value!.decimal!, // JuChain Testnet
        );
      }

      // 构造后端需要的参数
      final txData = buildTxPayload(
        amount: weiAmount.toString(),
        from: senderAddress,
        to: recipientAddress,
        txHash: txHash,
        tokenAddress: contractAddress,
        type: widget.balance?.value?.isMain == true ? '1' : "2", // 1-主币 2-erc20代币
        decimals: widget.balance!.value!.decimal!,
      );


      // 上报到后端
      await MSXWeb3VaultWalletRepository().Web3WithdrawTransactionReport(txData).then((res) {
        controller.amountController.text = '';
        if (res != null){
          // XCMToast.success('提交成功');
          XCMToast.success(context.l10n().safewallet_withdraw_successful);
          context.pop();
        } else {
          //XCMToast.error('提交失败');
          XCMToast.error(context.l10n().safewallet_withdraw_fail);
          MSXLoading.dismiss();
        }
      });

    } catch (e, s) {
    }
  }


  // 调用 estimateGas 获取 Gas
  Future<void> _fetchGasEstimate() async {
    try {
      //String chain = gJuTestNetChainInfo.chain;
      Map<String, dynamic> txParams = {
        "from": widget.vaultAddress!, // 保险库地址
        "to": widget.spotAddress, // 现货地址
        "value": "0x0", // 发送金额
        // "data": "0x...",
      };

      //BigInt gas = await MSXOnChainEvm.ins.estimateGas(chain, txParams);
      //_gasEstimate.value = gas.toString();

      BigInt gas = await MSXOnChainEvm.ins.estimateGas(juChainInfo.chain, txParams);
      BigInt gasPrice = await MSXOnChainEvm.ins.getGasPrice(juChainInfo.chain);
      BigInt gasCostInWei = gas * gasPrice;
      double gasCostInWeiDouble = gasCostInWei.toDouble();
      //JU 有 18 位小数
      double gasInJU = gasCostInWeiDouble / 1e18;
      _gasEstimate.value = gasInJU.toStringAsFixed(6);
    } catch (e) {
      setState(() {
        _gasEstimate.value = "--";
      });
    }
  }

  /// 转 JU链上的 USDT (ERC20 Token
  Future<String> sendJuUsdtTransaction({
    required String privateKey,      // 转出方私钥
    required String recipient,       // 收款方地址
    required BigInt amount,          // 转账数量
    required String rpcUrl,          // RPC 地址
    required String usdtContract,    // JU链 USDT 合约地址
    required int decimals,           // USDT 合约小数位
    int chainId = 202599,            // JuChain Testnet 默认 chainId
  }) async {
    final client = Web3Client(rpcUrl, Client());

    // 1. 用私钥生成 Credentials
    final credentials = EthPrivateKey.fromHex(privateKey);
    final fromAddress = await credentials.extractAddress();

    // 2. 定义 ERC20 ABI，只需要 transfer 方法即可
    final erc20Abi = '''
[
  {
    "inputs": [
      {"name": "_to", "type": "address"},
      {"name": "_value", "type": "uint256"}
    ],
    "name": "transfer",
    "outputs": [
      {"name": "", "type": "bool"}
    ],
    "type": "function"
  }
]
''';

    // 3. 加载合约
    final contract = DeployedContract(
      ContractAbi.fromJson(erc20Abi, "USDT"),
      EthereumAddress.fromHex(usdtContract),
    );

    final transferFunction = contract.function("transfer");

    // 4. 构造交易（调用合约方法）
    final tx = Transaction.callContract(
      from: fromAddress,
      contract: contract,
      function: transferFunction,
      parameters: [
        EthereumAddress.fromHex(recipient),
        amount,
      ],
      gasPrice: await client.getGasPrice(),
      maxGas: 100000, // ERC20 转账大约 50,000 - 80,000，预留多点
    );

    // 5. 发送交易
    final txHash = await client.sendTransaction(
      credentials,
      tx,
      chainId: chainId,
    );
    return txHash;
  }

  BigInt toWei(String amount, int decimals) {
    final decimalAmount = Decimal.parse(amount);
    final multiplier = Decimal.fromInt(10).pow(decimals).toDecimal();
    final weiDecimal = decimalAmount * multiplier;
    return BigInt.parse(weiDecimal.toStringAsFixed(0));
  }

  // 转JU 主币
  Future<String> sendJuTransaction({
    required String privateKey,   // 转出方私钥
    required String recipient,    // 收款方地址
    required BigInt amountWei,    // 转账数量（wei）
    required String rpcUrl,       // RPC 地址
    int chainId = 202599,         // JuChain Testnet 默认 chainId
  }) async {
    final client = Web3Client(rpcUrl, Client());

    // 1. 用私钥生成 Credentials
    final credentials = EthPrivateKey.fromHex(privateKey);

    final fromAddress = await credentials.extractAddress();

    // 2. 构造交易
    final tx = Transaction(
      from: fromAddress,
      to: EthereumAddress.fromHex(recipient),
      value: EtherAmount.inWei(amountWei), // 转账金额（wei）
      gasPrice: await client.getGasPrice(), // 也可以自己传
      maxGas: 21000, // 普通转账固定约 21000
    );

    // 3. 发送交易
    final txHash = await client.sendTransaction(
      credentials,
      tx,
      chainId: chainId,
    );

    return txHash; // 返回交易哈希
  }

  ///  构造请求参数
  Map<String, dynamic> buildTxPayload({
    required String amount,
    required String from,
    required String to,
    required String txHash,
    String? tokenAddress, // 合约地址 主币可以传 null 或空
    String type = "2", // 1-主币 2-erc20代币
    required int decimals,
  }) {
    return {
      "amount": amount,
      "from_address": from,
      "to_address": to,
      "token_address": tokenAddress ?? "",
      "tx_hash": txHash,
      "type": type,
    };
  }

  /// 通用 Gas 计算 (支持主币 / ERC20)
  Future<Tuple2<BigInt, BigInt>> calculateGas({
    required ChainInfo chainInfo,
    required String sender,
    required String recipient,
    required BigInt amount,
    String? tokenContract,          // ERC20 合约地址（如果是代币转账）
  }) async {
    // 1. 创建 Web3Client
    final client = Web3Client(chainInfo.rpcList.first, Client());

    // 2. estimateGasFn 封装
    Future<Tuple2<BigInt, BigInt>> estimateGasFn({
      required String sender,
      required String toAddress,
      BigInt? value,
      String? data,
    }) async {
      final from = EthereumAddress.fromHex(sender);
      final to = EthereumAddress.fromHex(toAddress);

      final gasLimit = await client.estimateGas(
        sender: from,
        to: to,
        value: value != null ? EtherAmount.inWei(value) : null,
        data: data != null ? hexToBytes(data) : null,
      );

      final gasPrice = await client.getGasPrice();
      return Tuple2(gasLimit, gasPrice.getInWei);
    }

    // 3. 构造 MSXGasService
    final gasService = MSXGasService(chainInfo, estimateGasFn: estimateGasFn);

    // 4. 调用 fetchGas
    final result = await gasService.fetchGas(
      sender: sender,
      to: recipient,
      value: amount.toString(),
      contractAddress: tokenContract,
      isMainCoin: tokenContract == null,
      decimal: chainInfo.decimal,
    );

    if (result is Tuple2<BigInt, BigInt>) {
      return result; // (gasLimit, gasPrice)
    }
    throw Exception("Failed to calculate gas for ${chainInfo.name}");
  }

  BigInt juToWei(double ju, {int decimals = 18}) {
    return BigInt.from(ju * BigInt.from(10).pow(decimals).toDouble());
  }

}
