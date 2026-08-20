import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_token/token_entity.dart';
import 'package:msx/msx_web3_wallet/msx_dialog/msx_dialog_utils.dart';
import 'package:msx/msx_web3_wallet/msx_event_track/msx_web3_events_track_util.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_common_utils.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_common_dialog_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_setups_wallet_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_single_input_widget.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_wallet_tab_coin_controller.dart';
import 'package:msx/msx_web3_wallet/msx_dialog/msx_crypto_detail_dialog.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_model/web3_model.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_number_utils.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_round_img_utils.dart';
import 'package:msx/generated/jc_assets.dart';

///钱包币种tab页面
class MSXWalletTabCoinPage extends StatefulWidget {
  const MSXWalletTabCoinPage({
    super.key,
    this.sortClick,
    this.addClick,
    this.refreshClick,
    this.isFinishRefresh = true,
    this.addCoinClick,
    required this.itemList,
    required this.chainInfo,
  });

  final VoidCallback? sortClick;
  final VoidCallback? addClick;
  final VoidCallback? refreshClick;
  final VoidCallback? addCoinClick;
  final bool? isFinishRefresh;
  final List<TokenModel> itemList;
  final ChainInfo? chainInfo;

  @override
  State<MSXWalletTabCoinPage> createState() => MSX_WalletTabCoinPageState();
}

class MSX_WalletTabCoinPageState
    extends MSXWalletBaseState<MSXWalletTabCoinPage, MSXWalletTabCoinController>
    with SingleTickerProviderStateMixin {
  late AnimationController _rotationController;

  @override
  bool get wantKeepAlive => true;

  @override
  void onInit() {
    _rotationController = AnimationController(
      duration: Duration(milliseconds: 500),
      vsync: this,
    );
  }

  @override
  Widget buildBody(BuildContext context) {
    if (widget.isFinishRefresh == false) {
      _rotationController.repeat();
    } else {
      _rotationController.stop();
    }
    return Container(
      padding: const EdgeInsets.only(left: 20, right: 20),
      child: Column(
        children: [
          const SizedBox(
            height: 12,
          ),
          Visibility(
              visible: false,
              child: Row(
                children: [
                  Visibility(
                      visible: false,
                      child: InkWell(
                        onTap: widget.sortClick,
                        child: SvgPicture.asset(
                          width: 32,
                          height: 32,
                          context.asset(MsximageAsset.assetSvgMsxWalletsWeb3Sort,
                              noDark: true),
                          colorFilter: ColorFilter.mode(
                              context.cvColors().textFirst,
                              BlendMode.srcATop),
                        ),
                      )),
                  Spacer(),
                  InkWell(
                    onTap: widget.addClick,
                    child: SvgPicture.asset(
                      width: 32,
                      height: 32,
                      context.asset(MsximageAsset.assetSvgMsxWalletsWeb3Add, noDark: true),
                      colorFilter: ColorFilter.mode(
                          context.cvColors().textFirst, BlendMode.srcATop),
                    ),
                  ),
                  const SizedBox(
                    width: 8,
                  ),
                  InkWell(
                    onTap: () {
                      if (widget.isFinishRefresh == true) {
                        _rotationController.stop();
                      } else {
                        _rotationController.repeat();
                      }
                      widget.refreshClick?.call();
                    },
                    child: RotationTransition(
                        turns: _rotationController,
                        child: SvgPicture.asset(
                          width: 32,
                          height: 32,
                          context.asset(MsximageAsset.assetSvgMsxWalletsWeb3Refresh,
                              noDark: true),
                          colorFilter: ColorFilter.mode(
                              context.cvColors().textFirst,
                              BlendMode.srcATop),
                        )),
                  ),
                ],
              )),
          Visibility(
              visible: false,
              child: const SizedBox(
                height: 12,
              )),
          Expanded(
              child: ListView.builder(
                  itemCount: widget.itemList.length + 1,
                  itemBuilder: (context, index) {
                    if (index == widget.itemList.length) {
                      return Visibility(
                          visible: widget.isFinishRefresh ?? true,
                          child: Center(
                            child: addIconWidget(),
                          ));
                    }
                    return item(widget.itemList[index]);
                  })),
        ],
      ),
    );
  }

  Widget item(TokenModel model) {
    return InkWell(
      onTap: () {
        showCryptoDetailDialog(context,
            model: model, chainInfo: widget.chainInfo, () {
          var tokenInfo = TokenEntity(
              chain: widget.chainInfo?.chain ?? "",
              address: model.tokenAddress,
              userId: controller.userId.value,
              account: controller.account.value,
              symbol: model.symbol,
              name: model.tokenName,
              data: model.icon ?? "",
              decimal: model.tokenDecimal.toString());
          MSXWeb3AccountService.ins.isBackUp().then((value) {
            if (!value) {
              showUnSetUpProcess();
            } else {
              context.push(MSXWeb3WalletsRouters.WEB3_RECEVER_CRYPTO,
                  extra: {MSXWeb3WalletsRouters.TOKEN_INFO: tokenInfo});
            }
          });
        }, sendCallBack: () {
          context.push(MSXWeb3WalletsRouters.WEB3_SEND_CRYPTO, extra: {
            MSXWeb3WalletsRouters.TOKEN_INFO: model.tokenAddress,
            MSXWeb3WalletsRouters.ENTRY_POINT:
                MSXWeb3TransferEntryPoint.home_quick_send.value,
            MSXWeb3WalletsRouters.TOKEN_PRICE: model.tokenPrice ?? '',
          });
        });
      },
      child: Padding(
        padding: EdgeInsets.only(bottom: 12, top: 12),
        child: Row(
          children: [
            MSXRoundedNetworkImage(
              context: context,
              imageUrl: model.icon,
              width: 32,
              height: 32,
            ),
            const SizedBox(
              width: 8,
            ),
            Expanded(
                child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  model.symbol,
                  style: context.font15(),
                ),
                Visibility(
                    visible: false,
                    child: RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                              text: "\$Coin",
                              style: context.font12().copyWith(
                                  color: context.cvColors().textSecond,
                                  fontWeight: FontWeight.w400)),
                          WidgetSpan(
                            child: SizedBox(
                              width: 2,
                            ),
                          ),
                          TextSpan(
                              text: "---%",
                              style: context
                                  .font12()
                                  .copyWith(fontWeight: FontWeight.w400)),
                        ],
                      ),
                    ))
              ],
            )),
            ConstrainedBox(
              constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    MSXNumberUtils.commonFormatNumber(
                        input: model.tokenBalance, decimalDigits: 8),
                    style: context.font15(),
                  ),
                  Visibility(
                      visible: false,
                      child: RichText(
                        text: TextSpan(
                          children: [
                            TextSpan(
                                text: "\$Coin",
                                style: context.font12().copyWith(
                                    color: context.cvColors().textSecond,
                                    fontWeight: FontWeight.w400)),
                            WidgetSpan(
                              child: SizedBox(
                                width: 2,
                              ),
                            ),
                            TextSpan(
                                text: "----",
                                style: context
                                    .font12()
                                    .copyWith(fontWeight: FontWeight.w400)),
                          ],
                        ),
                      ))
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget addIconWidget() {
    return InkWell(
      onTap: widget.addClick,
      child: IntrinsicWidth(
        child: Container(
          height: 36,
          margin: EdgeInsets.only(top: 12, bottom: 12),
          padding: EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(100),
            border: Border.all(color: context.cvColors().divideSecondLine),
          ),
          child: Center(
            child: RichText(
              text: TextSpan(
                children: [
                  WidgetSpan(
                    child: SvgPicture.asset(
                      width: 16,
                      height: 16,
                      context.asset(MsximageAsset.assetSvgMsxWalletsWeb3Add2,
                          noDark: true),
                      colorFilter: ColorFilter.mode(
                        context.cvColors().iconFillColor,
                        BlendMode.srcATop,
                      ),
                    ),
                  ),
                  WidgetSpan(child: SizedBox(width: 2)),
                  TextSpan(
                    text: context.l10n().add_coin,
                    style: context.font14(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  //没备份展示备份逻辑
  void showUnSetUpProcess() async {
    await showBackupWalletWidget(context, toBackup: () {
      Navigator.pop(context);
      inputPswAndNext();
    });
  }

  //输入密码，和进入下一步
  void inputPswAndNext() {
    MSXCommonDialogWidget.show(
        context: context,
        child: MSXSingleInputWidget(confirmCallback: (psw) {
          try {
            MSXWeb3AccountService.ins.getWallet().then((wallet) {
              var chainType = wallet.source;
              MSXCommonUtils.checkPsw(context, chainType, psw).then((value) {
                if (value) {
                  MSXCommonUtils.toNext(context, chainType, psw, isBackups: true);
                }
              });
            });
          } catch (e) {
            XCMToast.error("${e.toString()}");
          }
        }));
  }

  @override
  MSXWalletTabCoinController createController() {
    return MSXWalletTabCoinController();
  }

  @override
  void onClose() {
    super.onClose();
    _rotationController.dispose();
  }
}
