import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_widget_ext.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_chain_service.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_add_chain_dialog_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_common_dialog_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_render_img_widget.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/generated/jc_assets.dart';

Future<int?> showChangeChainWidget(BuildContext context,
    {Function(int)? onConfirm, int? selectChainId}) {
  return MSXCommonDialogWidget.show<int>(
      context: context,
      child: Container(
          constraints: const BoxConstraints(maxHeight: 400),
          child: MSXChangeChainWidget(onConfirm: onConfirm, selectChainId: selectChainId,)));
}

class MSXChangeChainWidget extends StatelessWidget {
  const MSXChangeChainWidget({super.key, this.selectChainId, this.onConfirm});

  final Function(int)? onConfirm;

  final int? selectChainId;

  @override
  Widget build(BuildContext context) {
    final int currentChainId =
        selectChainId ?? MSXWeb3AccountService().getCurrentChain().chainId;
    return SafeArea(
        child: Column(
      children: [
        Center(
          child: SizedBox(
            height: 16.0,
            child: SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
            ),
          ),
        ),
        Center(
          child: Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 8),
            child: Text(
              context.l10n().change_network,
              style: context.font17().medium(),
            ),
          ),
        ),
        Expanded(child: Obx(() {
          var list = MSXChainService().chainInfoList;
          var addList = MSXChainService().unAddChainInfoList;
          bool showAddBtn = MSXChainService().unAddChainInfoList.isNotEmpty;
          int count =
              showAddBtn ? list.length + 1 + addList.length : list.length;
          return ListView.builder(
              itemCount: count,
              itemBuilder: (context, index) {
                if (index == list.length) {
                  return addItem(context);
                }
                ChainInfo info;
                if (index < list.length) {
                  info = list[index];
                } else {
                  info = addList[index - list.length - 1];
                }
                return item(context, info, currentChainId);
              });
        })),
      ],
    ));
  }

  Widget addItem(BuildContext context) {
    return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(context.l10n().web3_chain_service_add,
                style: context.cvColors().textThird.s12W400),
            SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxWeb3AddCustom),
                width: 24,
                height: 24,
                colorFilter: ColorFilter.mode(
                  context.cvColors().textFirst,
                  BlendMode.srcATop,
                )).onTap(() {
              showAddChainBottomSheet(context);
            })
          ],
        ));
  }

  Widget item(BuildContext context, ChainInfo info, int currentChainId) {
    return Container(
      height: 60,
      color: info.chainId == currentChainId
          ? context.cvColors().bgSecond
          : context.cvColors().bgFirst,
      padding: const EdgeInsets.only(left: 16, right: 16),
      child: InkWell(
        onTap: () async {
          if (MSXChainService().unAddChainInfoList.contains(info)) {
            showAddChainBottomSheet(context);
            return;
          }
          onConfirm?.call(info.chainId);
          context.popHybrid(info.chainId);
        },
        child: Center(
          child: Row(
            children: [
              MSXRenderImgWidget(imgPath: info.icon, width: 32, height: 32),
              const SizedBox(
                width: 8,
              ),
              Text(
                info.name,
                style: context.font14(),
              ),
              const Spacer(),
              Visibility(
                  visible: info.chainId == currentChainId,
                  child: SvgPicture.asset(
                      context.asset(MsximageAsset.assetSvgMsxWalletsWeb3CheckImg,
                          noDark: true),
                      width: 24,
                      height: 24,
                      colorFilter: ColorFilter.mode(
                          context.cvColors().iconFillColor,
                          BlendMode.srcIn))),
            ],
          ),
        ),
      ),
    );
  }
}
