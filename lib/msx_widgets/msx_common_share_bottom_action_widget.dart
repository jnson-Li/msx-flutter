import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXCommonShareBottomActionWidget extends StatelessWidget {
  const MSXCommonShareBottomActionWidget(
      {super.key, required this.onSave, required this.onShare});

  final VoidCallback onSave;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(top: 20, bottom: (MediaQuery.of(context).padding.bottom + 30)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          InkWell(
            onTap: onSave,
            child: Column(
              children: [
                Container(
                  height: 48,
                  width: 48,
                  decoration: BoxDecoration(
                    color: context.cvColors().bgSecond,
                    borderRadius: BorderRadius.circular(24), // 圆角半径
                  ),
                  alignment: Alignment.center,
                  child: SvgPicture.asset(
                    MsximageAsset.assetSvgMsxIconsShareShareIcon,
                    width: 24,
                    height: 24,
                    colorFilter: ColorFilter.mode(
                        context.cvColors().iconFillColor,
                        BlendMode.srcATop),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  context.l10n().jc_save_pic,
                  style: context.font12().copyWith(
                      color: context.cvColors().textFirst),
                ),
              ],
            ),
          ),
          SizedBox(
            width: MSXUIConstants.px_50,
          ),
          InkWell(
            onTap: onShare,
            child: Column(
              children: [
                Container(
                  height: 48,
                  width: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: context.cvColors().bgSecond,
                    borderRadius: BorderRadius.circular(24), // 圆角半径
                  ),
                  child: SvgPicture.asset(
                    MsximageAsset.assetSvgMsxIconsShareSaveIcon,
                    width: 24,
                    height: 24,
                    colorFilter: ColorFilter.mode(
                        context.cvColors().iconFillColor,
                        BlendMode.srcATop),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  context.l10n().jc_share,
                  style: context.font12().copyWith(
                      color: context.cvColors().textFirst),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
