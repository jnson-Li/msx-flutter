import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_render_img_widget.dart';

import 'package:msx/generated/jc_assets.dart';

class MSXWeb3SwapHistoryChangeChainWidget extends StatelessWidget {
  MSXWeb3SwapHistoryChangeChainWidget({super.key, required this.list, required this.onConfirm, required this.selectChainId});

  final List<ChainInfo> list;
  final int selectChainId;
  final Function(ChainInfo) onConfirm;

  @override
  Widget build(BuildContext context) {
    return Column(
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
            padding: const EdgeInsets.only(top: 12, bottom: 12),
            child: Text(
              context.l10n().change_network,
              style: context.font17().medium(),
            ),
          ),
        ),
        Expanded(
            child: ListView.builder(
                itemCount: list.length,
                itemBuilder: (context, index) {
                  return item(context, index);
                })),
      ],
    );
  }

  Widget item(BuildContext context, int index) {
    ChainInfo info = list[index];
    return Container(
      height: 48,
      padding: const EdgeInsets.only(left: 20, right: 20),
      child: InkWell(
        onTap: () {
          onConfirm.call(list[index]);
          context.pop(context);
        },
        child:Center(
          child: Row(
            children: [
              MSXRenderImgWidget(imgPath :info.icon),
              const SizedBox(
                width: 12,
              ),
              Text(
                list[index].name,
                style: context.font14(),
              ),
              const Spacer(),
              Visibility(
                  visible: list[index].chainId == selectChainId,
                  child: SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxWalletsWeb3CheckImg, noDark: true),
                      width: 20,
                      height: 20,
                      colorFilter: ColorFilter.mode(context.cvColors().iconFillColor, BlendMode.srcIn))),
            ],
          ),
        ),
      ),
    );
  }
}
