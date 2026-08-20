import 'dart:io';

import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_recever_send_crypto_controller.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_web3_add_crypto_controller.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_string_ext.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_widget_ext.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_model/web3_model.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_chain_service.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_round_img_utils.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_web3_common_token_and_chain_icon_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_web3_search_box_widget.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

/**
 * 选择币种
 */
class MSXWeb3CryptoManagerPage extends StatefulWidget {
  const MSXWeb3CryptoManagerPage({super.key});

  @override
  State<StatefulWidget> createState() {
    return MSX_Web3CryptoManagerPageState();
  }
}

class MSX_Web3CryptoManagerPageState
    extends MSXWalletBaseState<MSXWeb3CryptoManagerPage, MSXWeb3AddCryptoController> {
  @override
  onReady() {
    controller.searchToken("");
  }

  @override
  MSXWeb3AddCryptoController createController() {
    return MSXWeb3AddCryptoController();
  }

  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return MSXJCAppBar(
      title: context.l10n().coin_manager,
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
                getChainList(),
                Expanded(
                  child: Obx(() => ListView(
                        children: getCryptoList(),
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
            hintText: context.l10n().coin_name_address,
            onEditingComplete: (value) {
              controller.keyword.value = value;
              controller.searchToken(value);
              FocusScope.of(context).unfocus();
            },
            onCleanComplete: (value) {
              controller.keyword.value = "";
              controller.searchToken("");
            },
            onChange: (value) {
              controller.keyword.value = value;
              controller.searchToken(value);
            },
          )),
          SizedBox(
            width: 20,
          ),
          SvgPicture.asset(MsximageAsset.assetSvgMsxWeb3AddCustom,
                  width: 24,
                  height: 24,
                  colorFilter: ColorFilter.mode(
                      context.cvColors().textFirst, BlendMode.srcATop))
              .onTap(() {
            context.push(MSXWeb3WalletsRouters.WEB3_CUSTOM_CRYPTO);
          })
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
        "All",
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
      margin: const EdgeInsets.only(right: 20),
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
      List<ChainInfo> chainList = List.from(MSXChainService.ins.chainInfoList);
      chainList.insert(
          0,
          ChainInfo(
              name: 'All',
              symbol: "",
              chain: "",
              decimal: 18,
              chainId: -1,
              coinTypeForBip32: 0,
              chainType: MSXChainType.evm,
              useEip1559: false,
              switchOn: false,
              tokenProtocol: "",
              browser: "",
              icon: "",
              rpcList: [],
              swapOn: false,
              minimumGasPrice: BigInt.zero));
      List<Widget> children = chainList
          .map((e) => chainItem(
              info: e,
              selected: e.chainId == controller.selectedChainId.value,
              onClick: () {
                controller.selectedChainId.value = e.chainId;
                controller.searchToken(controller.keyword.value);
              }))
          .toList();
      ChainInfo currentChainInfo = chainList
          .firstWhere((e) => e.chainId == controller.selectedChainId.value);

      return Container(
        child: Column(
          children: [
            SizedBox(height: 10),
            Row(
              children: [
                Text(
                  "${context.l10n().choose_network}：",
                  style: context.cvColors().textFirst.s14W400,
                ),
                SizedBox(
                  width: 8,
                ),
                Text(
                  currentChainInfo.name,
                  style: context.cvColors().textFirst.s14W400,
                ),
              ],
            ),
            SizedBox(height: 20),
            Row(
              children: children,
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

  List<Widget> getCryptoList() {
    List<CommonTokenModel> list = List.from(controller.searchAddedTokenList);
    List<CommonTokenModel> searchList = List.from(controller.searchTokenList);
    List<Widget> addedList = [];

    if (list.isEmpty && searchList.isEmpty) {
      return [getEmptyList()];
    }

    if (list.isNotEmpty) {
      addedList = [
        Container(
          margin: const EdgeInsets.only(top: 16),
          child: Text(
            context.l10n().had_add_coin,
            style: context.cvColors().textThird.s12W400,
          ),
        )
      ];
      addedList.addAll(list.map((e) {
        var chainInfo = MSXChainService.ins.findChainInfoById(chainId: e.chainId);
        return MSXItemWidget(
          model: e,
          chainInfo: chainInfo,
          added: true,
          onTap: () {
            MSXLoading.show();
            controller.onRemove(e, chainInfo).then((success) {
              MSXLoading.dismiss();
              if (success) {
                XCMToast.message(context.l10n().success);
              }
            });
          },
        );
      }).toList());
    }

    List<Widget> unAddedList = [];
    if (searchList.isNotEmpty) {
      unAddedList = [
        Container(
          margin: const EdgeInsets.only(top: 16),
          child: Text(
            context.l10n().not_add_coin,
            style: context.cvColors().textThird.s12W400,
          ),
        )
      ];
      unAddedList.addAll(searchList.map((e) {
        var chainInfo = MSXChainService.ins.findChainInfoById(chainId: e.chainId);
        return MSXItemWidget(
          model: e,
          chainInfo: chainInfo,
          added: false,
          onTap: () {
            MSXLoading.show();
            controller.onAdd(e, chainInfo).then((success) {
              MSXLoading.dismiss();
              if (success) {
                XCMToast.message(context.l10n().success);
              }
            });
          },
        );
      }).toList());
    }

    return [...addedList, ...unAddedList];
  }
}

class MSXItemWidget extends StatelessWidget {
  final CommonTokenModel model;
  final ChainInfo? chainInfo;
  final VoidCallback? onTap;
  final bool added;
  const MSXItemWidget(
      {required this.model, this.chainInfo, this.onTap, this.added = false});

  bool get isMainCoin =>
      model.tokenAddress == mainToken ||
      model.tokenAddress == mainSolToken ||
      model.tokenAddress == mainTronToken;

  Widget build(BuildContext context) {
    bool enabled = !isMainCoin;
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
              MSXWeb3CommonTokenAndChainIconWidget(
                tokenLogUrl: model.icon,
                chainLogVisible:true,
                chainLogUrl: chainInfo?.icon,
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
        ],
      ),
    );
  }
}
