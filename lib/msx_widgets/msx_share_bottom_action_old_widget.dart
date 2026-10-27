import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

class MSXShareBottomActionOldWidget extends StatelessWidget {
  const MSXShareBottomActionOldWidget(
      {super.key, required this.onSave, required this.onShare});

  final VoidCallback onSave;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom),
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(15),
          topRight: Radius.circular(15),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            children: [
              Center(
                child: Container(
                  height: MSXUIConstants.px_50,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.only(left: 30, right: 30),
                  child: Text(
                    context.l10n().jc_dialog_share_title,
                    style: context.font18(),
                  ),
                ),
              ),
              Positioned(
                  right: 20,
                  top: 8,
                  child: InkWell(
                    onTap: () {
                      context.popHybrid();
                    },
                    child: SvgPicture.asset(
                      context.assetNoDark(MsximageAsset.assetSvgMsxIconsClose),
                      width: 24,
                      height: 24,
                      colorFilter: ColorFilter.mode(
                          context.cvColors().iconFillColor, BlendMode.srcIn),
                    ),
                  )),
            ],
          ),
          const SizedBox(height: MSXUIConstants.px_12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                child: _buildActionItem(
                  context: context,
                  icon: MsximageAsset.assetSvgMsxIconsShareShareIcon,
                  title: context.l10n().jc_share,
                  onTap: onShare,
                ),
              ),
              const SizedBox(
                width: MSXUIConstants.px_50,
              ),
              Expanded(
                child: _buildActionItem(
                  context: context,
                  icon: MsximageAsset.assetSvgMsxIconsShareDownloadIcon,
                  title: context.l10n().jc_save_pic,
                  onTap: onSave,
                ),
              ),
            ],
          ),
          const SizedBox(height: MSXUIConstants.px_20),
        ],
      ),
    );
  }

  Widget _buildActionItem({
    required BuildContext context,
    required String icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8), // 点击水波纹圆角
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8), // 增加上下点击热区
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 圆形背景 + 图标
            Container(
              height: 48,
              width: 48,
              decoration: BoxDecoration(
                color: context.cvColors().bgSecond,
                borderRadius: BorderRadius.circular(24),
              ),
              alignment: Alignment.center,
              child: SvgPicture.asset(
                icon,
                width: 24,
                height: 24,
                colorFilter: ColorFilter.mode(
                  context.cvColors().textFirst,
                  BlendMode.srcATop,
                ),
              ),
            ),
            const SizedBox(height: 10),
            // 底部文案
            Text(
              title,
              style: context.cvColors().textSecond.s12W400,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
