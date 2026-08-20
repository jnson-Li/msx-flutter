import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_widget/msx_safety_coin_item_widget.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_recever_send_crypto_controller.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_crypto_item_widget.dart';
import 'package:msx/msx_widgets/msx_search_box_widget.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_biz/msx_main/msx_index.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_saftey_wallet_manger.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_model/msx_safety_home_data.dart';

typedef CallBack = Function(dynamic result);

Future showAllCoinListDialog(
    BuildContext context,
    CallBack callBack, {
      required List<MSXSafetyCoinListData> tokenList,
      required ChainInfo? chainInfo,
      double maxHeightPercent = 0.4,
      required String walletAddress,
      bool returnModel = false, // 新增参数
    }) {
  return showModalBottomSheet(
    isScrollControlled: true,
    isDismissible: true,
    context: context,
    barrierColor: context.cvColors().toastBackground,
    backgroundColor: context.cvColors().bgFirst,
    constraints: BoxConstraints(
      maxHeight: MediaQuery.of(context).size.height * maxHeightPercent,
    ),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
    ),
    builder: (context) {
      return LayoutBuilder(
        builder: (context, constraints) {
          // 每个 item 的大概高度，可以根据 UI 组件真实高度调整
          const double itemHeight = 66.0;
          final double headerHeight = 90.0; // 标题、间距、顶部装饰等固定部分高度

          // 内容所需总高度
          final double contentHeight =
              headerHeight + tokenList.length * itemHeight;

          // 屏幕允许的最大高度
          final double maxHeight =
              MediaQuery.of(context).size.height * maxHeightPercent;

          // 实际展示高度：内容高度和最大高度的较小值
          final double sheetHeight =
          contentHeight < maxHeight ? contentHeight : maxHeight;

          return SizedBox(
            height: sheetHeight,
            child: MSXAllCoinWidget(
              title: context.l10n().change_coin,
              callBack: callBack,
              tokenList: tokenList,
              chainInfo: chainInfo,
              walletAddress: walletAddress,
              returnModel: returnModel, // 传下去
            ),
          );
        },
      );
    },
  );
}

// ignore: must_be_immutable
class MSXAllCoinWidget extends StatefulWidget {
  CallBack callBack;
  String title;
  final List<MSXSafetyCoinListData> tokenList;
  final ChainInfo? chainInfo;
  final String walletAddress;
  final bool returnModel; // 新增字段

  MSXAllCoinWidget({
    super.key,
    required this.title,
    required this.callBack,
    required this.tokenList,
    required this.chainInfo,
    required this.walletAddress,
    this.returnModel = false, // 默认 false
  });

  @override
  State<StatefulWidget> createState() => MSX_AllCoinWidgetState();
}

class MSX_AllCoinWidgetState extends State<MSXAllCoinWidget> {
  List<MSXSafetyCoinListData> _filteredTokens = [];

  @override
  void initState() {
    super.initState();
    _filteredTokens = widget.tokenList;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.9,
      child: Padding(
        padding: const EdgeInsets.only(left: 20.0, right: 20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: SizedBox(
                height: 16.0,
                child: SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
                ),
              ),
            ),
            //const SizedBox(height: 16,),
            Text(
              context.l10n().select_crypto,
              style: context.font18().copyWith(fontWeight: MSXFontWeightXT.w600),
            ),
            SizedBox(
              height: 12,
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  context.l10n().safety_wallet_deposit_list_crypto,
                  style: context.font12().copyWith(
                      fontWeight: MSXFontWeightXT.w400,
                      color: context.cvColors().textThird
                  ),
                ),
                Text(
                  context.l10n().safety_wallet_vault_withdraw_list_crypto,
                  style: context.font12().copyWith(
                      fontWeight: MSXFontWeightXT.w400,
                      color: context.cvColors().textThird
                  ),
                ),
              ],
            ),
            Expanded(
              child: ListView(
                children: getCryptoList(),
              ),
            )
          ],
        ),
      ),
    );
  }

  List<Widget> getCryptoList() {
    List<Widget> widgets = [];
    for (var item in _filteredTokens) {
      widgets.add(getWidget(true, item, walletAddress: widget.walletAddress));
    }
    return widgets;
  }

  Widget getWidget(dynamic select, MSXSafetyCoinListData model,
      {required String walletAddress}) {
    return InkWell(
      onTap: () async{
        final double balance = double.tryParse(model.amount ?? "0") ?? 0;

        if (balance <= 0 && !widget.returnModel) {
          XCMToast.error(context.l10n().web3_without_assets);
          return;
        }

        if (widget.returnModel) {
          context.pop();
          widget.callBack(model); // 返回整个模型
        } else {

          String? address = await MSXSafetyWalletManger.instance.getSpotDepositAddress(model.currencyId.toString());
          if (address != null) {
            context.push(
              MSXWalletMainRouters.walletSpotSafetyWalletWithdrawPagePath,
              extra: {
                "balance": model,
                "vaultHomeAssetList": _filteredTokens,
                "vaultAddress": widget.walletAddress,
                "spotAddress": address,
              },
            );
          }else{
            XCMToast.error(context.l10n().safety_wallet_cant_withdraw);
          }

          if (!mounted) return;
          context.pop();
        }
      },
      child: MSXSafetyCoinItemWidget(
        model: model,
        walletAddress: walletAddress,
        chainInfo: widget.chainInfo,
      ),
    );
  }
}
