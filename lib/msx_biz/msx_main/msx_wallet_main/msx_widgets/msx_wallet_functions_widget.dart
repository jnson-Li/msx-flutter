import 'package:auto_size_text/auto_size_text.dart';
import 'package:dartx/dartx.dart';
import 'package:easy_debounce/easy_throttle.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_biz/msx_finance/msx_index.dart';
import 'package:msx/msx_biz/msx_main/msx_common/msx_wallet_commons_params.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_security_check_fa_manager.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_widget/msx_dialog/msx_home_purchase_dialog.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_common/msx_cexpay_commons.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_transfer/msx_enum/msx_transfer_account_enum.dart';
import 'package:msx/msx_wallets/msx_index.dart';

import 'package:msx/msx_adjust/msx_AdjustManager.dart';
import 'package:msx/msx_home/msx_new/msx_dialog/msx_add_founds_dialog.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_feature_item.dart';
import 'package:msx/msx_pay/msx_pay/msx_routers/msx_pay_routers.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stock_check_kyc_controller.dart';
import 'package:msx/main.dart';

/**
 * 资产头文件
 */
class MSXWalletFunctionsWidget extends StatefulWidget {
  const MSXWalletFunctionsWidget(
      {super.key, required this.type, this.able = true});

  /// 0 总览 1 现货 2 合约 3 股票 4 理财 5 onchain 6 资金账户
  final int type;

  /// 功能是否可用开关
  final bool able;

  @override
  State<MSXWalletFunctionsWidget> createState() =>
      MSXWalletFunctionsWidgetState();
}

class MSXWalletFunctionsWidgetState
    extends State<MSXWalletFunctionsWidget> {
  MSXWalletRepository _repository = MSXWalletRepository();
  final MSXStockCheckKYCController _checkKYCController = MSXStockCheckKYCController();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MSXUIConstants.px_104,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.type == WALLET_CONTRACT ||
              widget.type == WALLET_ONCHAIN ||
              widget.type == WALLET_STOCK)
            // 交易
            Expanded(
                child: InkWell(
                    onTap: () {
                      if (widget.type == WALLET_CONTRACT)
                        pushToFuturesUsdMTrade();
                      else if (widget.type == WALLET_ONCHAIN)
                        pushToOnChainTrade();
                      else if (widget.type == WALLET_STOCK) pushToStockTrade();
                    },
                    child: _walletFunction(context.l10n().home_trade,
                        MsximageAsset.assetSvgMsxWalletsWalletBuy))),
          // if (widget.type == WALLET_SPOT)
          //   // 买币
          //   Expanded(
          //       child: InkWell(
          //     onTap: () {
          //       EasyThrottle.throttle(
          //           'wallet-on-purchase', const Duration(milliseconds: 500),
          //           () {
          //         bugCoinMakeThirdParty();
          //       });
          //     },
          //     child: _walletFunction(context.l10n().buy_crypto_simple,
          //         MsximageAsset.assetSvgMsxWalletsWalletBuy),
          //   )),
          if (widget.type == WALLET_OVERVIEW ||
              widget.type == WALLET_SPOT ||
              widget.type == WALLET_FOUNDS ||
              widget.type == WALLET_CONTRACT ||
              widget.type == WALLET_STOCK ||
              widget.type == JUPAY_ASSETS_DETAIL)
            // 充值
            Expanded(
                child: InkWell(
                    onTap: () {
                      if (widget.type == JUPAY_ASSETS_DETAIL &&
                          Global.channelConfigModel?.appConfig?.showTransfer == true) {
                        pushToTransfer(
                            from: 'SPOT',
                            to: MSXTransferAccountTag.JuPay.value,
                            currency: 'usdt');
                      } else {
                        pushDepositDialog(context,
                            type: widget.type == WALLET_FOUNDS ? '1' : '');
                      }
                    },
                    child: _walletFunction(context.l10n().wallet_recharge_f,
                        MsximageAsset.assetSvgMsxWalletsWalletDeposit))),
          if (widget.type == WALLET_OVERVIEW || widget.type == WALLET_SPOT)
            // 提现
            Expanded(
                child: InkWell(
              onTap: () {
                pushWithDarw();
              },
              child: _walletFunction(context.l10n().wallet_withdrawal_f,
                  MsximageAsset.assetSvgMsxWalletsWalletWithdraw),
            )),
          if (Global.channelConfigModel?.appConfig?.showTransfer == true &&
              (widget.type == WALLET_OVERVIEW ||
              widget.type == WALLET_SPOT ||
              widget.type == WALLET_CONTRACT ||
              widget.type == WALLET_ONCHAIN ||
              widget.type == WALLET_FOUNDS ||
              widget.type == WALLET_STOCK))
            // 划转
            Expanded(
              child: InkWell(
                onTap: () async {
                  if (widget.type == WALLET_STOCK) {
                    final ret = await _checkKYCController.checkKYC(context);
                    if (!ret) {
                      return;
                    }
                  }
                  if (!widget.able) {
                    XCMToast.message(context.l10n().transfer_not_available);
                    return;
                  }
                  pushTrasfer();
                },
                child: _walletFunction(context.l10n().wallet_transfer_f,
                    MsximageAsset.assetSvgMsxWalletsWalletTransfer),
              ),
            ),
          if (widget.type == WALLET_FINANCIA)
            // 理财专区
            Expanded(
              child: InkWell(
                onTap: () {
                  openFinancingPageNew(context);
                },
                child: _walletFunction(context.l10n().finance_products_title,
                    MsximageAsset.assetSvgMsxWalletsWalletFinancial),
              ),
            ),
          if (widget.type == WALLET_FINANCIA)
            // 理财订单
            Expanded(
              child: InkWell(
                onTap: () {
                  context.push(MSXFinanceRouters.financeOrderPage);
                },
                child: _walletFunction(context.l10n().finance_order_list_title,
                    MsximageAsset.assetSvgMsxWalletsWalletOrder),
              ),
            ),
          if (widget.type == WALLET_STOCK)
            // 股票订单
            Expanded(
              child: InkWell(
                onTap: () async {
                  if (await _checkKYCController.checkKYC(context)) {
                    context.push(MSXRouterManifest.stockConvert);
                  }
                },
                child: _walletFunction(context.l10n().exchange,
                    MsximageAsset.assetSvgMsxWalletsWalletConvert),
              ),
            ),
          if (widget.type == JUPAY_ASSETS_DETAIL)
            Expanded(
              child: InkWell(
                onTap: () async {
                  context.pop(MSXPayFeatureId.transfer);
                },
                child: _walletFunction(context.l10n().jupay_transfer,
                    MsximageAsset.assetSvgMsxJupayTransfer),
              ),
            ),
          if (widget.type == JUPAY_ASSETS_DETAIL)
            Expanded(
              child: InkWell(
                onTap: () async {
                  context.push(MSXPayRouterManifest.juPayQrPage);
                },
                child: _walletFunction(
                    context.l10n().receive, MsximageAsset.assetSvgMsxJupayPaymentQr),
              ),
            ),
        ],
      ).intoPadding(
          padding: const EdgeInsets.only(
              top: MSXUIConstants.commonPageMarginPro, bottom: MSXUIConstants.px_12)),
    );
  }

  ///跳转交易
  void pushTrasfer() {
    if (widget.type == WALLET_OVERVIEW ||
        widget.type == WALLET_SPOT ||
        widget.type == WALLET_CONTRACT) {
      pushToTransfer(from: 'SPOT', to: 'FUTURES_U', currency: 'usdt');
    } else if (widget.type == WALLET_ONCHAIN) {
      pushToTransfer(
          from: MSXTransferAccountTag.Spot.value,
          to: MSXTransferAccountTag.CeDefi.value,
          currency: 'sol');
    } else if (widget.type == WALLET_FOUNDS) {
      pushToTransfer(
          from: 'SPOT', to: MSXTransferAccountTag.JuPay.value, currency: 'usdt');
    } else if (widget.type == WALLET_STOCK) {
      pushToTransfer(
          from: MSXTransferAccountTag.Spot.value,
          to: MSXTransferAccountTag.Stock.value,
          currency: 'usdt');
    } else if (widget.type == JUPAY_ASSETS_DETAIL) {
      pushToTransfer(
          from: 'SPOT', to: MSXTransferAccountTag.JuPay.value, currency: 'usdt');
    }
  }

  void bugCoinMakeThirdParty() async {
    MSXLoading.show();
    _repository.getIfMakeThirdPartyPayments().then((value) {
      MSXLoading.dismiss();
      _bugCoinPopup(context, !(value?.limit ?? false));
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
    });
  }

  //买币弹框
  void _bugCoinPopup(BuildContext context, bool ifShowThird) {
    // showPurchaseDialog(context, enableThirdParty: ifShowThird);
    showJuBitPurchaseDialog(context, enableThirdParty: false);
  }

  ///钱包方法
  Widget _walletFunction(String title, String icon) {
    return Container(
      height: MSXUIConstants.px_76,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          SizedBox(
            height: MSXUIConstants.px_6,
          ),
          SvgPicture.asset(
            context.assetNoDark(icon),
            width: MSXUIConstants.px_32,
              colorFilter: ColorFilter.mode(context.cvColors().textFirst, BlendMode.srcIn)
          ),
          SizedBox(
            height: MSXUIConstants.px_6,
          ),
          AutoSizeText(
            maxLines: 2,
            minFontSize: 8,
            textAlign: TextAlign.center,
            title,
            style: context.cvColors().textFirst.s12W400,
          )
        ],
      ),
    );
  }

  void pushWithDarw() {
    // pushToWithDraw();
    MSXSecurityCheckFaManager().checkSecurity(context, () {
      if (!(MSXUserInfoManager().getUserInfo()?.isCreatLoginPwd ?? false)) {
        showBasicDialog(
            context: context,
            title: context.l10n().tips,
            content: context.l10n().creat_password_tips,
            negativeText: context.l10n().cancel,
            positiveText: context.l10n().go_create,
            positiveOnPressed: () {
              context.popHybrid();
              MSXSecurityCenterRouters.pushToCreatePasswordPage(context);
            });
        return;
      }
      context.push(MSXWalletsRouters.withdrawWithCoinSelectPath(true));
    });
  }
}
