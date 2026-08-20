import 'dart:io';

import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_recever_send_crypto_controller.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_web3_add_crypto_controller.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_web3_swap_chose_token_controller.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_string_ext.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_widget_ext.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_model/swap_token_model.dart';
import 'package:msx/msx_web3_wallet/msx_model/web3_model.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_chain_service.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_swap_service.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_common_utils.dart' hide MSXChainType;
import 'package:msx/msx_web3_wallet/msx_util/msx_number_utils.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_round_img_utils.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_web3_common_token_and_chain_icon_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_web3_search_box_widget.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

/**
 * 选择币种
 */

enum MSXSwapChoseCryptoType { from, to }

class MSXSwapChoseCryptoParam {
  final SwapTokenModel? fromToken;
  final SwapTokenModel? toToken;
  final int? chainId;
  final MSXSwapChoseCryptoType type;
  MSXSwapChoseCryptoParam(
      {this.fromToken,
      this.toToken,
      this.chainId,
      this.type = MSXSwapChoseCryptoType.from});

  copyWith({
    SwapTokenModel? fromToken,
    SwapTokenModel? toToken,
    int? chainId,
    MSXSwapChoseCryptoType? type,
  }) {
    return MSXSwapChoseCryptoParam(
      fromToken: fromToken ?? this.fromToken,
      toToken: toToken ?? this.toToken,
      chainId: chainId ?? this.chainId,
      type: type ?? this.type,
    );
  }
}

class MSXSwapChoseCryptoCallBackParam {
  final SwapTokenModel? fromToken;
  final SwapTokenModel? toToken;
  final int? chainId;
  final MSXSwapChoseCryptoType type;
  MSXSwapChoseCryptoCallBackParam(
      {this.fromToken,
      this.toToken,
      this.chainId,
      this.type = MSXSwapChoseCryptoType.from});
}

class MSXSwapChoseCryptoPage extends StatefulWidget {
  final MSXSwapChoseCryptoParam param;
  const MSXSwapChoseCryptoPage({super.key, required this.param});

  @override
  State<StatefulWidget> createState() {
    return MSX_SwapChoseCryptoPageState();
  }
}

class MSX_SwapChoseCryptoPageState
    extends MSXWalletBaseState<MSXSwapChoseCryptoPage, MSXWeb3SwapChoseTokenController> {
  @override
  onInit() {
    super.onInit();
    controller.selectedChainId.value = widget.param.chainId ?? 1;
    controller.choseType.value = widget.param;
  }

  @override
  onReady() {
    if (widget.param.chainId == 202599 || widget.param.chainId == 210000) {
      controller.requestBatch(widget.param);
    } else {
      controller.requestOkDexAllTokens(true, showLoading: true);
    }
  }

  @override
  MSXWeb3SwapChoseTokenController createController() {
    return MSXWeb3SwapChoseTokenController();
  }

  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return MSXJCAppBar(
      title: widget.param.type == MSXSwapChoseCryptoType.from
          ? context.l10n().swap_chose_pay_token
          : context.l10n().swap_chose_receive_token,
    );
  }

  @override
  Widget buildBody(BuildContext context) {
    return InkWell(
        onTap: () {
          FocusScope.of(context).unfocus();
        },
        child: Container(
            color: context.cvColors().bgFirst,
            child: Column(
              children: [
                _buildSearch(),
                if (widget.param.type == MSXSwapChoseCryptoType.from)
                  getChainList(),
                Expanded(
                  child: Obx(() => controller.isRequesting.value
                      ? SizedBox.shrink()
                      : (controller.tokenList.isEmpty ||
                              (controller.keyword.value.isNotEmpty &&
                                  controller.searchTokenList.isEmpty))
                          ? getEmptyList()
                          : SmartRefresher(
                              enablePullDown:
                                  controller.keyword.value.isNotEmpty
                                      ? false
                                      : true,
                              enablePullUp: true,
                              onRefresh: () {
                                if ((widget.param.chainId == 202599 ||
                                        widget.param.chainId == 210000) &&
                                    widget.param.type ==
                                        MSXSwapChoseCryptoType.to) {
                                  controller.requestBatch(widget.param,
                                      isRefresh: true);
                                } else {
                                  controller.requestOkDexAllTokens(true);
                                }
                              },
                              onLoading: () {
                                if ((widget.param.chainId == 202599 ||
                                            widget.param.chainId == 210000) &&
                                        (widget.param.type ==
                                            MSXSwapChoseCryptoType.to) ||
                                    controller.keyword.value.isNotEmpty) {
                                  controller.refreshController.loadNoData();
                                  return;
                                }
                                controller.requestOkDexAllTokens(false);
                              },
                              controller: controller.refreshController,
                              child: ListView.builder(
                                  controller: controller.scrollController,
                                  itemCount: controller.keyword.value.isNotEmpty
                                      ? controller.searchTokenList.length
                                      : controller.tokenList.length,
                                  keyboardDismissBehavior:
                                      ScrollViewKeyboardDismissBehavior.onDrag,
                                  itemBuilder: (cxt, index) {
                                    final e =
                                        controller.keyword.value.isNotEmpty
                                            ? controller.searchTokenList[index]
                                            : controller.tokenList[index];
                                    var chainInfo = MSXChainService.ins
                                        .findChainInfoById(
                                            chainId: controller
                                                .selectedChainId.value);
                                    return MSX_SwapChoseCoinItemWidget(
                                      model: e,
                                      chainInfo: chainInfo,
                                      clickCallback: () {
                                        SwapTokenModel? toToken;
                                        SwapTokenModel? fromToken;
                                        final tuple = controller
                                            .juchainChoseFromOrToTokenGetPariToOrFromToken(
                                                widget.param, e);
                                        bool isSupportSwap = tuple.item1;
                                        if (!isSupportSwap) {
                                          XCMToast.message(context
                                              .l10n()
                                              .swap_token_not_support);
                                          return;
                                        }
                                        if (widget.param.type ==
                                            MSXSwapChoseCryptoType.from) {
                                          toToken = tuple.item2;
                                        } else {
                                          fromToken = tuple.item2;
                                        }
                                        final callBackParam =
                                            MSXSwapChoseCryptoCallBackParam(
                                          fromToken: fromToken ??
                                              ((widget.param.type ==
                                                      MSXSwapChoseCryptoType.from)
                                                  ? e
                                                  : null),
                                          toToken: toToken ??
                                              ((widget.param.type ==
                                                      MSXSwapChoseCryptoType.to)
                                                  ? e
                                                  : null),
                                          chainId:
                                              controller.selectedChainId.value,
                                          type: widget.param.type,
                                        );
                                        Navigator.pop(context, callBackParam);
                                      },
                                    );
                                  }),
                            )),
                )
              ],
            ).intoPadding(
                padding: EdgeInsets.only(
                    left: 20,
                    right: 16,
                    bottom: Platform.isAndroid ? 20 : 32))));
  }

  Widget _buildSearch() {
    return Container(
      height: 52,
      alignment: Alignment.center,
      child: Row(
        children: [
          Expanded(
              child: MSXWeb3SearchBoxWidget(
            height: 36,
            hintText: context.l10n().swap_search_token_name_contract_address,
            onEditingComplete: (value) {
              // controller.keyword.value = value.trim();
              // controller.searchToken(value);
              // if (controller.keyword.value.isEmpty) {
              //   if (controller.selectedChainId.value == 210000 ||
              //       controller.selectedChainId.value == 202599) {
              //     final param = widget.param
              //         .copyWith(chainId: controller.selectedChainId.value);
              //     controller.requestBatch(param);
              //   } else {
              //     controller.requestOkDexAllTokens(true, showLoading: true);
              //   }
              // }
              FocusScope.of(context).unfocus();
            },
            onCleanComplete: (value) {
              controller.keyword.value = "";
              controller.searchToken("");
              if (controller.selectedChainId.value == 210000 ||
                  controller.selectedChainId.value == 202599) {
                final param = widget.param
                    .copyWith(chainId: controller.selectedChainId.value);
                controller.requestBatch(param);
              } else {
                controller.requestOkDexAllTokens(true, showLoading: true);
              }
            },
            onChange: (value) {
              controller.keyword.value = value;
              controller.searchToken(value);
            },
          )),
          // SizedBox(
          //   width: 20,
          // ),
          // SvgPicture.asset(MsximageAsset.assetSvgMsxWeb3AddCustom,
          //         width: 24,
          //         height: 24,
          //         colorFilter: ColorFilter.mode(
          //             context.cvColors().textFirst, BlendMode.srcATop))
          //     .onTap(() {
          //   context.push(MSXWeb3WalletsRouters.WEB3_CUSTOM_CRYPTO);
          // })
        ],
      ),
    );
  }

  Widget chainItem(
      {required ChainInfo info,
      required bool selected,
      required VoidCallback onClick}) {
    Widget icon;
    if (info.chainId == -1) {
      icon = Text(
        context.l10n().all,
        style: context.cvColors().textFirst.s14W400,
      );
    } else {
      icon = Image.asset(
        info.icon,
        width: 20,
        height: 20,
      );
    }

    return Container(
      width: 36,
      height: 36,
      margin: const EdgeInsets.only(right: 15),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6), // 圆角半径
        border: Border.all(
            color: selected
                ? context.cvColors().main
                : context.cvColors().textThird,
            width: selected ? 1 : 0.5),
      ),
      child: icon,
    ).onTap(onClick);
  }

  Widget getChainList() {
    return Obx(() {
      List<ChainInfo> chainList =
          List<ChainInfo>.from(MSXChainService.ins.allChainInfo)
              .where((e) => e.chainType == MSXChainType.evm && e.swapOn == true)
              .toList();
      // chainList.insert(
      //     0,
      //     ChainInfo(
      //         name: context.l10n().all,
      //         symbol: "",
      //         chain: "",
      //         decimal: 18,
      //         chainId: -1,
      //         coinTypeForBip32: 0,
      //         chainType: MSXChainType.evm,
      //         useEip1559: false,
      //         switchOn: false,
      //         tokenProtocol: "",
      //         browser: "",
      //         icon: "",
      //         rpcList: [],
      //         minimumGasPrice: BigInt.zero));
      List<Widget> children = chainList
          .map((e) => chainItem(
              info: e,
              selected: e.chainId == controller.selectedChainId.value,
              onClick: () async {
                controller.selectedChainId.value = e.chainId;
                if (e.isJuChain) {
                  final param = widget.param.copyWith(chainId: e.chainId);
                  controller.requestBatch(param);
                } else {
                  if (controller.keyword.value.isEmpty) {
                    controller.requestOkDexAllTokens(true, showLoading: true);
                  } else {
                    controller.searchToken(controller.keyword.value);
                  }
                }
              }))
          .toList();
      // ChainInfo currentChainInfo = chainList
      //     .firstWhere((e) => e.chainId == controller.selectedChainId.value);

      return Container(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // SizedBox(height: 10),
            // Row(
            //   children: [
            //     Text(
            //       "${context.l10n().choose_network}：",
            //       style: context.cvColors().textFirst.s14W400,
            //     ),
            //     SizedBox(
            //       width: 8,
            //     ),
            //     Text(
            //       currentChainInfo.name,
            //       style: context.cvColors().textFirst.s14W400,
            //     ),
            //   ],
            // ),
            // SizedBox(height: 20),
            SizedBox(
              height: 56,
              child: Row(
                children: children,
              ),
            ),
            SizedBox(height: 10),
          ],
        ),
      );
    });
  }

  Widget getEmptyList() {
    return Container(
      child: Column(
        children: [
          SizedBox(
            height: 94,
          ),
          SvgPicture.asset(
            context.asset(MsximageAsset.assetSvgMsxWalletsWeb3EmptyList),
            width: 80,
            height: 80,
          ),
          SizedBox(
            height: 10,
          ),
          Text(
            context.l10n().web3_crypto_search_empty,
            style: context.cvColors().textFirst.s16W500,
          )
        ],
      ),
    );
  }
}

class MSX_SwapChoseCoinItemWidget extends StatelessWidget {
  const MSX_SwapChoseCoinItemWidget(
      {super.key,
      required this.chainInfo,
      required this.model,
      required this.clickCallback});

  final ChainInfo? chainInfo;

  final SwapTokenModel model;

  final Function() clickCallback;

  @override
  Widget build(BuildContext context) {
    // 9月29号产品在群“Web3钱包需求（第三期）” 同步，钱包的Token 图标统一带公链图标，之前是主币不带，showChainIcon注释
    // bool showChainIcon =
    //     chainInfo != null && model.contractAddress?.toLowerCase() != mainToken;
    final controller = Get.find<MSXWeb3SwapChoseTokenController>();
    return InkWell(
      onTap: clickCallback,
      //     () {
      //   showCryptoDetailDialog(context, model: model, chainInfo: chainInfo, () {
      //     var tokenInfo = TokenEntity(
      //         chain: chainInfo?.chain ?? "",
      //         address: model.tokenAddress,
      //         userId: userId,
      //         account: account,
      //         symbol: model.symbol,
      //         name: model.tokenName,
      //         data: model.icon ?? "",
      //         decimal: model.tokenDecimal.toString());
      //
      //     context.push(MSXWeb3WalletsRouters.WEB3_RECEVER_CRYPTO, extra: {MSXWeb3WalletsRouters.TOKEN_INFO: tokenInfo});
      //   }, sendCallBack: () {
      //     context.push(MSXWeb3WalletsRouters.WEB3_SEND_CRYPTO, extra: {MSXWeb3WalletsRouters.TOKEN_INFO: model.tokenAddress});
      //   });
      // },
      child: Padding(
        padding: EdgeInsets.only(bottom: 12, top: 12),
        child: Row(
          children: [
            MSXWeb3CommonTokenAndChainIconWidget(
              tokenLogUrl: model.logoUrl,
              chainLogVisible: true,
              chainLogUrl: chainInfo?.icon,
            ),
            const SizedBox(
              width: 12,
            ),
            Expanded(
                child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  model.symbol ?? "--",
                  style: context.font16().copyWith(fontWeight: FontWeight.w500),
                ),
                const SizedBox(
                  height: 2,
                ),
                Text(
                    controller.keyword.value.isEmpty
                        ? '${chainInfo?.name}'
                        : (model.contractAddress == mainToken
                            ? '${chainInfo?.name}'
                            : ((model.contractAddress?.isNotEmpty ?? false)
                                ? MSXCommonUtils.formatLongString(
                                    model.contractAddress ?? '')
                                : '${chainInfo?.name}')),
                    style: context.font12().copyWith(
                        color: context.cvColors().textThird,
                        fontWeight: FontWeight.w400)),
              ],
            )),
            if (controller.keyword.value.isEmpty)
              ConstrainedBox(
                constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      // MSXNumberUtils.formatNumberWithFullInt(
                      //   model.balance ?? '0',
                      //   maxDecimals: 6,
                      // ),
                      MSXWeb3SwapService.displayBalanceFormat(
                          chainId: chainInfo?.chainId ?? 1,
                          number: model.balance ?? '0',
                          token: model),
                      style: context
                          .font16()
                          .copyWith(fontWeight: FontWeight.w500),
                    ),
                    Text(
                        "\$${MSXNumberUtils.otherRate((Decimal.parse(model.price ?? '0') * Decimal.parse(model.balance ?? '0')).toString(), decimalDigits: 2)}",
                        style: context.font12().copyWith(
                            color: context.cvColors().textThird,
                            fontWeight: FontWeight.w400)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class MSXItemWidget extends StatelessWidget {
  final CommonTokenModel model;
  final ChainInfo? chainInfo;
  final VoidCallback? onTap;
  final bool added;
  const MSXItemWidget(
      {required this.model, this.chainInfo, this.onTap, this.added = false});

  Widget build(BuildContext context) {
    bool enabled = model.tokenAddress != mainToken;
    var icon = MsximageAsset.assetSvgMsxWeb3AddCustom;
    if (added) {
      icon = MsximageAsset.assetSvgMsxWeb3RemoveCustom;
      if (!enabled) {
        icon = MsximageAsset.assetSvgMsxWeb3Disabled;
      }
    }

    var color = context.cvColors().textFirst;
    if (added) {
      if (enabled) {
        color = context.cvColors().red;
      } else {
        color = context.cvColors().iconFillColor;
      }
    }

    return SizedBox(
      height: 64.0,
      child: Stack(
        children: [
          Row(
            children: [
              MSXRoundedNetworkImage(
                context: context,
                imageUrl: model.icon ?? "",
                width: 30,
                height: 30,
              ),
              const SizedBox(
                width: 12,
              ),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                    Text(
                      model.symbol ?? "",
                      maxLines: 1,
                      style: context
                          .font16()
                          .copyWith(fontWeight: MSXFontWeightXT.w500),
                    ),
                    const SizedBox(
                      height: 2,
                    ),
                    Visibility(
                        visible: enabled,
                        child: Text(
                          model.tokenAddress.hideMiddle(),
                          style: context
                              .font12()
                              .copyWith(color: context.cvColors().textThird),
                        )),
                  ])),
              Spacer(),
              SvgPicture.asset(icon,
                      width: 24,
                      height: 24,
                      colorFilter: enabled && added
                          ? ColorFilter.mode(color, BlendMode.srcATop)
                          : null)
                  .onTap(() {
                if (enabled) {
                  onTap?.call();
                }
              })
              // SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxWeb3IcWeb3TradeAdd))
            ],
          ),
          Visibility(
              visible: enabled,
              child: Positioned(
                  left: 18,
                  bottom: 13,
                  child: Container(
                    decoration: BoxDecoration(
                        color: context.cvColors().whiteBlack,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: context.cvColors().whiteBlack, width: 2)),
                    child: Image.asset(chainInfo?.icon ?? "",
                        width: 12, height: 12),
                  )))
        ],
      ),
    );
  }
}
