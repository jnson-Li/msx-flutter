import 'dart:async';
import 'dart:math';

import 'package:dartx/dartx.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_uri_routers.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_gas_fee.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_wallet_controller.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_wallet_home_tab_wallet_controller.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_web3_swap_home_controller.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_token/token_entity.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_wallet/wallet_entity.dart';
import 'package:msx/msx_web3_wallet/msx_dialog/msx_common_self_widget_dialog.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_swap/msx_swap_chose_crypto_page.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_chain_service.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_swap_service.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_common_utils.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_number_utils.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_utils.dart';
import 'package:msx/msx_web3_wallet/msx_web3_evm/msx_abi/msx_erc20.contract.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_backup_wallet_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_common_dialog_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_one_button_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_setups_wallet_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_swap_slippage_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_swap_to_token_view.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_swap_token_view.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_swap_transaction_confirm.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:on_chain/ethereum/src/models/transaction_receipt.dart';
import 'package:tuple/tuple.dart';
import 'package:web3dart/web3dart.dart' hide TransactionReceipt;

class MSXSwapHomePage extends StatefulWidget {
  @override
  State<MSXSwapHomePage> createState() => MSX_SwapHomePageState();
}

class MSX_SwapHomePageState
    extends MSXWalletBaseState<MSXSwapHomePage, MSXWeb3SwapHomeController>
    with LifecycleAware, LifecycleMixin {
  Timer? _timer;
  Timer? _debounce;
  @override
  onInit() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final homeTabVc = Get.find<MSXWalletHomeTabWalletController>();
      await homeTabVc.getChainList(context);
      controller.chainId.value =
          MSXWeb3AccountService.ins.getCurrentChain().chainId;
      controller.currentWalletAddress.value =
          MSXWeb3SwapService.ins.getCurrentWalletWallet()?.address ?? '';
      controller.setDefaultTokenPairList();
      controller.requestOkDexAllTokens();
      final walletVc = Get.find<MSXWalletController>();
      ever(walletVc.currentTabIndex, (index) {
        if (index == 1) {
          controller.quoteFromTokenBalanceAndFromNativeTokenBalance(
              isRefresh: true);
          Future.delayed(Duration(seconds: 1), () {
            controller.quoteToTokenBalance(isRefresh: true);
          });
          startTimer();
        } else {
          stopTimer();
        }
      });
      controller.payController.addListener(() {
        var amount = controller.payController.text;
        if (amount.isEmpty) {
          amount = '0';
        }
        controller.inputAmount.value = amount;
        // controller.payControllerSetText(amount);
        controller.balanceIsEnought(amount);
        if (Decimal.parse(amount) == Decimal.zero) {
          controller.receiveControllerSetText('0.00');
          return;
        }
        controller.debounceQuote();
      });
    });

    super.onInit();
  }

  onClose() {
    _timer?.cancel();
    _debounce?.cancel();
    controller.payController.dispose();
    controller.receiveController.dispose();
    controller.payController.removeListener(() {});
    super.onClose();
  }

  startTimer() {
    //轮训请求接口每10秒一次
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 10), (timer) async {
      if (mounted) {
        controller.quoteFromTokenBalanceAndFromNativeTokenBalance(
            isRefresh: true);
        Future.delayed(Duration(seconds: 1), () {
          controller.quoteToTokenBalance(isRefresh: true);
        });
        controller.debounceQuote(isRefresh: true);
      }
    });
  }

  stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return MSXJCAppBar(
      backIconShow: false,
      title: context.l10n().web3_swap_title,
      actions: [
        Row(
          children: [
            InkWell(
              onTap: () {
                //push QA
                final appInfo = MSXAppInfoManager().appInfo;
                String url =
                    'https://support.jucoin.blog/hc/en-001/articles/50943688050329';
                if (appInfo?.lang == 'zh_TW') {
                  url =
                      'https://support.jucoin.blog/hc/zh-tw/articles/50943688050329';
                } else if (appInfo?.lang == 'zh_CN') {
                  url =
                      'https://support.jucoin.blog/hc/zh-cn/articles/50943688050329';
                }
                pushToWebView(url: url);
              },
              child: SvgPicture.asset(
                width: 20,
                height: 20,
                context.asset(MsximageAsset.assetSvgMsxWeb3SwapQa,
                    noDark: true),
                colorFilter: ColorFilter.mode(
                    context.cvColors().textFirst, BlendMode.srcIn),
              ),
            ),
            const SizedBox(
              width: 20,
            ),
            InkWell(
              onTap: () {
                // push records
                context.push(MSXWeb3WalletsRouters.WEB3_SWAP_DEAL_RECORD);
              },
              child: SvgPicture.asset(
                width: 20,
                height: 20,
                context.asset(MsximageAsset.assetSvgMsxWeb3SwapRecords,
                    noDark: true),
                colorFilter: ColorFilter.mode(
                    context.cvColors().textFirst, BlendMode.srcIn),
              ),
            ),
          ],
        )
      ],
    );
  }

  @override
  Widget buildBody(BuildContext context) {
    return Stack(children: [
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          FocusManager.instance.primaryFocus?.unfocus();
        },
        child: SingleChildScrollView(
          child: Padding(
            padding: EdgeInsets.only(
                left: 16,
                right: 16,
                bottom: MediaQuery.of(context).viewInsets.bottom),
            child: Obx(
              () => Column(
                children: [
                  SizedBox(
                    height: 48,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            SvgPicture.asset(
                              width: 16,
                              height: 16,
                              context.asset(
                                  MsximageAsset.assetSvgMsxWeb3SwapWallet,
                                  noDark: true),
                              colorFilter: ColorFilter.mode(
                                  context.cvColors().textFirst,
                                  BlendMode.srcIn),
                            ),
                            SizedBox(
                              width: 8,
                            ),
                            Text(
                              MSXWeb3SwapService.displayBalanceFormat(
                                  chainId: controller.chainId.value,
                                  number: controller.fromToken.value.balance ??
                                      '0.00',
                                  token: controller.fromToken.value),
                              // MSXNumberUtils.formatNumberWithFullInt(
                              //     controller.fromToken.value.balance ?? '0.00',
                              //     maxDecimals: 8),
                              style: context.cvColors().textFirst.s12W600,
                            ),
                            SizedBox(
                              width: 8,
                            ),
                            InkWell(
                              onTap: () async {
                                //add balance
                                await MSXWeb3AccountService.ins
                                    .isBackUp()
                                    .then((value) {
                                  if (!value) {
                                    //没有备份 去备份
                                    showUnSetUpProcess();
                                  } else {
                                    ChainInfo? chainInfo = MSXWeb3SwapService.ins
                                        .getChainInfo(controller.chainId.value);
                                    WalletEntity? walletEntity = MSXWeb3SwapService
                                        .ins
                                        .getCurrentWalletWallet();
                                    if (walletEntity == null) {
                                      return;
                                    }
                                    var tokenInfo = TokenEntity(
                                        chain: chainInfo?.chain ?? "",
                                        address: controller
                                                .fromToken.value.contractAddress
                                                ?.toLowerCase() ??
                                            '',
                                        userId: walletEntity.userId,
                                        account: walletEntity.account,
                                        symbol:
                                            controller.fromToken.value.symbol ??
                                                '',
                                        name: controller.fromToken.value.name ??
                                            '',
                                        data: controller
                                                .fromToken.value.logoUrl ??
                                            "",
                                        decimal: controller
                                            .fromToken.value.decimals
                                            .toString());
                                    context.push(
                                        MSXWeb3WalletsRouters.WEB3_RECEVER_CRYPTO,
                                        extra: {
                                          MSXWeb3WalletsRouters.TOKEN_INFO:
                                              tokenInfo
                                        });
                                  }
                                });
                              },
                              child: SvgPicture.asset(
                                width: 16,
                                height: 16,
                                context.asset(
                                    MsximageAsset.assetSvgMsxWeb3SwapAddBalance,
                                    noDark: true),
                                colorFilter: ColorFilter.mode(
                                    context.cvColors().textFirst,
                                    BlendMode.srcIn),
                              ),
                            ),
                          ],
                        ),
                        InkWell(
                            onTap: () {
                              //click max balance
                              controller.doClickMaxBalance();
                            },
                            child: Text(
                              context.l10n().maximum,
                              style: context.cvColors().main.s14W500,
                            )),
                      ],
                    ),
                  ),
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          MSXSwapTokenView(
                            key: ValueKey('from'),
                            title: context.l10n().swap_pay,
                            token: controller.fromToken.value,
                            chainId: controller.chainId.value,
                            decimal: controller.inputDisplayDecimal(
                                token: controller.fromToken.value,
                                chainId: controller.chainId.value),
                            controller: controller.payController,
                            focusNode: controller.payFocusNode,
                            onTap: () {
                              context
                                  .push(MSXWeb3WalletsRouters.SWAP_CHOSE_CRYPTO,
                                      extra: MSXSwapChoseCryptoParam(
                                          fromToken: controller.fromToken.value,
                                          toToken: controller.toToken.value,
                                          chainId: controller.chainId.value,
                                          type: MSXSwapChoseCryptoType.from))
                                  .then((value) {
                                if (value is MSXSwapChoseCryptoCallBackParam) {
                                  if (value.chainId !=
                                      controller.chainId.value) {
                                    controller.chainId.value = value.chainId!;
                                    controller
                                        .payControllerAndReciveControllerTextSetZero();
                                    final tempFromToken = value.fromToken ??
                                        controller.fromToken.value;
                                    controller.setFromToken(tempFromToken);
                                    if (value.toToken != null) {
                                      final tempToToken = value.toToken ??
                                          controller.toToken.value;
                                      controller.setToToken(tempToToken);
                                    } else {
                                      final tempToToken = controller
                                          .findDefaultTokenPairToToken();
                                      if (tempToToken != null) {
                                        if (tempToToken.contractAddress !=
                                            tempFromToken.contractAddress) {
                                          controller.setToToken(tempToToken);
                                        } else {
                                          //如果from和to一样
                                          final tempFromToken = controller
                                              .findDefaultTokenPairFromToken();
                                          if (tempFromToken != null) {
                                            controller
                                                .setToToken(tempFromToken);
                                          }
                                        }
                                      }
                                    }
                                  } else {
                                    final tempFromToken = value.fromToken ??
                                        controller.fromToken.value;
                                    if (tempFromToken.contractAddress ==
                                        controller
                                            .toToken.value.contractAddress) {
                                      controller.exchangeToken();
                                      return;
                                    }
                                    controller
                                        .payControllerAndReciveControllerTextSetZero();
                                    controller.setFromToken(tempFromToken);
                                    if (value.toToken != null) {
                                      final tempToToken = value.toToken ??
                                          controller.toToken.value;
                                      controller.setToToken(tempToToken);
                                    }
                                  }
                                }
                              });
                            },
                          ),
                          SizedBox(
                            height: 8,
                          ),
                          MSXSwapToTokenView(
                            key: ValueKey('to'),
                            title: context.l10n().swap_receive,
                            token: controller.toToken.value,
                            chainId: controller.chainId.value,
                            decimal: controller.inputDisplayDecimal(
                                token: controller.toToken.value,
                                chainId: controller.chainId.value),
                            controller: controller.receiveController,
                            focusNode: controller.receiveFocusNode,
                            enabled: false,
                            clickInput: () {
                              XCMToast.message(context
                                  .l10n()
                                  .swap_not_support_enter_receive_amount);
                            },
                            onTap: () {
                              context
                                  .push(MSXWeb3WalletsRouters.SWAP_CHOSE_CRYPTO,
                                      extra: MSXSwapChoseCryptoParam(
                                          fromToken: controller.fromToken.value,
                                          toToken: controller.toToken.value,
                                          chainId: controller.chainId.value,
                                          type: MSXSwapChoseCryptoType.to))
                                  .then((value) {
                                if (value is MSXSwapChoseCryptoCallBackParam) {
                                  if (value.chainId !=
                                      controller.chainId.value) {
                                    controller.chainId.value = value.chainId!;
                                  }
                                  final tempToToken =
                                      value.toToken ?? controller.toToken.value;
                                  if (tempToToken.contractAddress ==
                                      controller
                                          .fromToken.value.contractAddress) {
                                    controller.exchangeToken();
                                    return;
                                  }
                                  controller
                                      .payControllerAndReciveControllerTextSetZero();
                                  final tempFromToken = value.fromToken;
                                  if (tempFromToken != null) {
                                    controller.setFromToken(tempToToken);
                                  }
                                  controller.setToToken(tempToToken);
                                }
                              });
                            },
                          ),
                        ],
                      ),
                      InkWell(
                        onTap: () {
                          //exchange from to token
                          controller.exchangeToken();
                        },
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                              color: context.cvColors().bgFirst,
                              borderRadius: BorderRadius.circular(20),
                              border: BoxBorder.all(
                                color: context.cvColors().borderSubtle,
                              )),
                          child: Center(
                            child: SvgPicture.asset(
                              context.asset(
                                  MsximageAsset.assetSvgMsxWeb3SwapExchangeToken,
                                  noDark: true),
                              colorFilter: ColorFilter.mode(
                                context.cvColors().textFirst,
                                BlendMode.srcIn,
                              ),
                            ),
                          ),
                        ),
                      )
                    ],
                  ),
                  SizedBox(
                    height: 40,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (controller.isBalanceEnought.value &&
                            controller.gasFeeInsufficient.value)
                          Expanded(
                            child: Text(
                              context.l10n().web3_gas_fee_insufficient,
                              style: context
                                  .font12()
                                  .copyWith(color: context.cvColors().negative),
                            ),
                          ),
                        const SizedBox(
                          width: 10,
                        ),
                        Expanded(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              SvgPicture.asset(
                                width: 16,
                                height: 16,
                                context.asset(
                                    MsximageAsset.assetSvgMsxWeb3SwapWallet,
                                    noDark: true),
                                colorFilter: ColorFilter.mode(
                                    context.cvColors().textFirst,
                                    BlendMode.srcIn),
                              ),
                              SizedBox(
                                width: 8,
                              ),
                              Text(
                                MSXWeb3SwapService.displayBalanceFormat(
                                    chainId: controller.chainId.value,
                                    number: controller.toToken.value.balance ??
                                        '0.00',
                                    token: controller.toToken.value),
                                // MSXNumberUtils.formatNumberWithFullInt(
                                //     controller.toToken.value.balance ?? '0.00',
                                //     maxDecimals: 8),
                                style: context.cvColors().textFirst.s12W600,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(
                    height: 16,
                  ),
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      MSXOneButtonWidget(
                        txtStyle: context.font16().copyWith(
                              color: (controller.isRequestingQuote.value
                                      ? false
                                      : (controller.isBalanceEnought.value &&
                                          controller.inputAmountGtZero() &&
                                          !controller.gasFeeInsufficient.value))
                                  ? context.cvColors().textInverseMain
                                  : context.cvColors().textDisable,
                              fontWeight: MSXFontWeightXT.medium,
                            ),
                        btnDisableBgColor: context.cvColors().bgDisable,
                        txt: controller.isRequestingQuote.value
                            ? ''
                            : (!controller.isBalanceEnought.value
                                ? '${context.l10n().swap_balance_insufficient.format([
                                        controller.fromToken.value.symbol ?? ''
                                      ])}'
                                : context.l10n().swap_exchange_now),
                        click: () {
                          controller.swapConfirmDialogShow.value = true;
                          MSXCommonDialogWidget.show(
                            context: context,
                            child: MSXSwapTransactionConfirm(
                              onTap: () {
                                //click confirm
                                controller.swapStep(context);
                              },
                            ),
                          ).then((_) {
                            controller.swapConfirmDialogShow.value = false;
                          });
                        },
                        btnEnable: controller.isRequestingQuote.value
                            ? false
                            : (controller.isBalanceEnought.value &&
                                controller.inputAmountGtZero() &&
                                !controller.gasFeeInsufficient.value),
                      ),
                      if (controller.isRequestingQuote.value)
                        Center(
                            child: SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.0,
                            color: context.cvColors().main,
                          ),
                        ))
                    ],
                  ),
                  SizedBox(
                    height: 16,
                  ),
                  if (controller.quoteModel.value?.fromTokenAmount != null)
                    MSX_SwapExchangeRateWidget(),
                ],
              ),
            ),
          ),
        ),
      ),
      Positioned(
        left: 0,
        right: 0,
        bottom: MediaQuery.of(context).viewInsets.bottom -
            kToolbarHeight -
            MediaQuery.of(context).viewPadding.bottom,
        child: Visibility(
            visible: MediaQuery.of(context).viewInsets.bottom > 50,
            child: MSX_swapChoseBalancePercentWidget()),
      ),
    ]);
  }

  //没备份展示备份逻辑
  void showUnSetUpProcess() {
    showCommonSelfWidgetDialog(
        context,
        MSXBackupWalletWidget(
          leftClick: () {
            Navigator.pop(context);
          },
          rightClick: () {
            Navigator.pop(context);
            inputPswAndNext();
          },
        ));
  }

  //输入密码，和进入下一步
  void inputPswAndNext() {
    MSXWeb3AccountService.ins.getPwd(context).then((psw) async {
      final walletEntity = await MSXWeb3AccountService.ins.getWallet();
      final source = walletEntity.source;
      MSXCommonUtils.checkPsw(context, source, psw).then((value) {
        if (value) {
          MSXCommonUtils.toNext(context, source, psw, isBackups: true);
        }
      });
    });
  }

  @override
  MSXWeb3SwapHomeController createController() {
    return MSXWeb3SwapHomeController();
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    // 判断页面显示和隐藏
    if (event == LifecycleEvent.visible) {
      try {
        final walletVc = Get.find<MSXWalletController>();
        walletVc.currentTabIndex.value;
        if (walletVc.currentTabIndex.value == 1 &&
            routers.currentPath == MSXWeb3WalletsRouters.web3WalletContainer) {
          startTimer();
        }
      } catch (e) {}
    } else if (event == LifecycleEvent.invisible) {
      if (controller.payFocusNode.hasFocus) {
        controller.payFocusNode.unfocus();
      }
      stopTimer();
    }
  }
}

class MSX_swapChoseBalancePercentWidget extends StatelessWidget {
  const MSX_swapChoseBalancePercentWidget();
  @override
  Widget build(BuildContext context) {
    final percentArray = [0.25, 0.5, 0.75, 1];
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        border: Border(
          top: BorderSide(
            color: context.cvColors().borderGutter,
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          for (var item in percentArray)
            Expanded(
              child: InkWell(
                  onTap: () {
                    //click
                    Get.find<MSXWeb3SwapHomeController>()
                        .choseBalancePercent(item);
                  },
                  child: Stack(
                    children: [
                      Align(
                        alignment: Alignment.center,
                        child: Text(
                          "${(item * 100).toInt()}%",
                          style: context.cvColors().textFirst.s14W600,
                        ),
                      ),
                      if (item != percentArray.last)
                        Align(
                          alignment: Alignment.centerRight,
                          child: Container(
                            width: 1,
                            height: 32,
                            color: context.cvColors().borderGutter,
                          ),
                        )
                    ],
                  )),
            ),
        ],
      ),
    );
  }
}

class MSX_SwapExchangeRateWidget extends StatelessWidget {
  const MSX_SwapExchangeRateWidget();

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<MSXWeb3SwapHomeController>();
    return Obx(
      () => Column(
        children: [
          SizedBox(
            height: 42,
            child: Row(
              children: [
                Text(
                  context.l10n().swap_exchange_rate,
                  style: context.cvColors().textThird.s14W500,
                ),
                Spacer(),
                InkWell(
                  onTap: () {
                    //switch exchange rate
                    controller.doSwitchExchangeRate();
                  },
                  child: Row(
                    children: [
                      Text(
                        controller.getExchangeRate(),
                        style: context.cvColors().textFirst.s14W500,
                      ),
                      SizedBox(
                        width: 8,
                      ),
                      SvgPicture.asset(
                        width: 16,
                        height: 16,
                        context.asset(
                          MsximageAsset.assetSvgMsxWeb3SwapSwitchExchangeRate,
                          noDark: true,
                        ),
                        colorFilter: ColorFilter.mode(
                          context.cvColors().textFirst,
                          BlendMode.srcIn,
                        ),
                      ),
                    ],
                  ),
                )
              ],
            ),
          ),
          SizedBox(
            height: 42,
            child: Row(
              children: [
                Text(
                  context.l10n().swap_slippage,
                  style: context.cvColors().textThird.s14W500,
                ),
                Spacer(),
                InkWell(
                  onTap: () {
                    //click modify slippage
                    MSXCommonDialogWidget.show(
                      context: context,
                      child: MSXSwapSlippageWidget(
                        selectedIndex: controller.slipSelectedIndex.value,
                        slip: controller.slip.value,
                      ),
                    ).then((value) {
                      if (value is Map) {
                        controller.slip.value = value["slip"];
                        controller.slipSelectedIndex.value =
                            value["selectedIndex"];
                      }
                    });
                  },
                  child: Row(
                    children: [
                      Text(
                        '${controller.slip.value}%',
                        style: context.cvColors().textFirst.s14W500,
                      ),
                      SizedBox(
                        width: 8,
                      ),
                      SvgPicture.asset(
                        width: 16,
                        height: 16,
                        context.asset(
                          MsximageAsset.assetSvgMsxWeb3SwapSlippageArrow,
                          noDark: true,
                        ),
                        colorFilter: ColorFilter.mode(
                          context.cvColors().textFirst,
                          BlendMode.srcIn,
                        ),
                      ),
                    ],
                  ),
                )
              ],
            ),
          ),
          SizedBox(
            height: 42,
            child: Row(
              children: [
                Text(
                  context.l10n().swap_min_obtain_quantity,
                  style: context.cvColors().textThird.s14W500,
                ),
                Spacer(),
                Text(
                  controller.minObtainedAmount(controller.slip.value),
                  style: context.cvColors().textFirst.s14W500,
                ),
              ],
            ),
          )
        ],
      ),
    );
  }
}
