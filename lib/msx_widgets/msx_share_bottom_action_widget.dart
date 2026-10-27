import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

class MSXShareBottomActionWidget extends StatelessWidget {
  const MSXShareBottomActionWidget({
    super.key,
    required this.onTelegram,
    required this.onX,
    required this.onCopy,
    required this.onSave,
  });

  final VoidCallback onTelegram;
  final VoidCallback onX;
  final VoidCallback onCopy;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(top: 16, bottom: 34),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Telegram
          Expanded(
            child: _buildActionItem(
              context: context,
              icon:MsximageAsset.assetSvgMsxIconsShareTgIcon,
              title: 'Telegram',
              onTap: onTelegram,
            ),
          ),
          
          // 2. X
          Expanded(
            child: _buildActionItem(
              context: context,
              icon:MsximageAsset.assetSvgMsxIconsShareXIcon,
              title: 'X',
              onTap: onX,
            ),
          ),
          
          // 3. 复制
          Expanded(
            child: _buildActionItem(
              context: context,
              icon:MsximageAsset.assetSvgMsxOnCopy,
              title: context.l10n().jc_copy,
              onTap: onCopy,
            ),
          ),
          
          // 4. 下载
          Expanded(
            child: _buildActionItem(
              context: context,
              icon:MsximageAsset.assetSvgMsxIconsShareDownloadIcon, // 例如 MsximageAsset.assetSvgMsxIconsDownload
              title: context.l10n().download,
              onTap: onSave,
            ),
          ),
        ],
      ),
    );
  }

  /// 抽离出的单个操作项组件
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