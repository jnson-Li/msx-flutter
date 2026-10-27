import 'package:cached_network_image/cached_network_image.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_data/msx_on_chain_risk_notice_manager.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_quota_model.dart';


/// OnChain代币标签组件，展示在名称的后面
/// 多个图标的展示顺序：风险提醒、发射平台、金标
class MSXOnChainSymbolIconWidget extends StatelessWidget {
  const MSXOnChainSymbolIconWidget({super.key, required this.data});

  /// 数据模型
  final MSXOnChainQuotaModel data;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 2),// 文本对齐
        Row(children: _buildFlagImages(context)),
      ],
    );
  }

  /// 展示小图标
  /// 多个图标的展示顺序：风险提醒、发射平台、金标
  List<Widget> _buildFlagImages(BuildContext context) {
    bool showRiskIcon = data.riskType != MSXOnChainRiskType.none;
    bool showLaunchPad = data.launchpadImage.isNotNullOrEmpty;
    bool showGold = data.isOfficialCertGoldMark == true;
    return [
      // 风险提醒
      if (showRiskIcon) ...[
        const SizedBox(width: 4),
        GestureDetector(
          onTap: () {
            MSXOnChainRiskNoticeManager.showRisktoastContent(
              context: context,
              model: data,
            );
          },
          child: SvgPicture.asset(
            context.assetNoDark(MsximageAsset.assetSvgMsxQuotaOnChainRiskCoin),
            width: 16,
            height: 16,
          ),
        ),
      ],
      // 发射平台
      if (showLaunchPad) ...[
        const SizedBox(width: 4),
        CachedNetworkImage(
          imageUrl: data.launchpadImage!,
          width: 16,
          height: 16,
          placeholder: (_, __) => const SizedBox.shrink(),
          errorWidget: (_, __, ___) => const SizedBox.shrink(),
        )
      ],
      // 金标
      if (showGold) ...[
        const SizedBox(width: 4),
        SvgPicture.asset(
          context.assetNoDark(MsximageAsset.assetSvgMsxQuotaOnChainGoldCoin),
          width: 16,
          height: 16,
        ),
      ],
    ];
  }
}
