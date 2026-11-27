import 'dart:io';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

/// KYC 证件/视频上传卡片状态
enum MSXKycUploadStatus {
  /// 待上传（未选择或已删除）
  ready,

  /// 上传中
  uploading,

  /// 上传成功（展示缩略图与删除角标）
  success,

  /// 上传失败（红框提示 + 重新上传）
  failure,
}

/// 新版实名认证证件照与认证视频上传卡片组件
///
/// 独立封装卡片的 4 种状态（未上传、上传中、上传失败、上传成功）与浅/深色占位图切换，
/// 避免影响旧版 `MSXUploadImageWidget` 在重置安全项等其他模块中的现有样式。
class MSXKycUploadCard extends StatelessWidget {
  const MSXKycUploadCard({
    super.key,
    required this.status,
    required this.lightPlaceholderAsset,
    required this.darkPlaceholderAsset,
    required this.actionLabel,
    this.localThumbnailPath,
    this.isVideo = false,
    this.caption,
    this.deleteButtonKey,
    this.onActionTap,
    this.onDeleteTap,
    this.onPreviewTap,
  });

  /// 当前上传状态
  final MSXKycUploadStatus status;

  /// 浅色模式占位 SVG 路径
  final String lightPlaceholderAsset;

  /// 深色模式占位 SVG 路径
  final String darkPlaceholderAsset;

  /// 待上传状态胶囊按钮文案（例如「拍照」或「上传」）
  final String actionLabel;

  /// 上传成功后展示的本地缩略图文件路径
  final String? localThumbnailPath;

  /// 是否为视频上传卡片（成功态居中叠加播放按钮）
  final bool isVideo;

  /// 卡片底部居中说明文案（如「证件正面照」）
  final String? caption;

  /// 删除按钮 Key，便于定向测试定位
  final Key? deleteButtonKey;

  /// 点击待上传或失败重传回调
  final VoidCallback? onActionTap;

  /// 点击右上角删除角标回调
  final VoidCallback? onDeleteTap;

  /// 点击已上传缩略图预览回调
  final VoidCallback? onPreviewTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final isDark = Theme.of(context).brightness == Brightness.dark ||
        colors.bgFirst.computeLuminance() < 0.5;
    final placeholderAsset =
        isDark ? darkPlaceholderAsset : lightPlaceholderAsset;
    final isFailure = status == MSXKycUploadStatus.failure;

    // 卡片区域：固定 170:105 宽高比，失败态展示 1px 红色描边，按上传状态切换覆盖层内容
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AspectRatio(
          aspectRatio: 170 / 105,
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: isFailure
                  ? Border.all(color: colors.textError, width: 1)
                  : null,
            ),
            child: _buildCardContent(context, placeholderAsset),
          ),
        ),
        if (caption != null) ...[
          const SizedBox(height: 8),
          Text(
            caption!,
            textAlign: TextAlign.center,
            style: colors.textSecond.s12W400,
          ),
        ],
      ],
    );
  }

  /// 构建卡片内部内容层：底图（占位 SVG 或本地缩略图）+ 状态交互层
  Widget _buildCardContent(BuildContext context, String placeholderAsset) {
    final colors = context.cvColors();
    final l10n = context.l10n();

    switch (status) {
      case MSXKycUploadStatus.ready:
        return InkWell(
          onTap: onActionTap,
          child: Stack(
            fit: StackFit.expand,
            children: [
              SvgPicture.asset(placeholderAsset, fit: BoxFit.cover),
              Center(
                child: _buildCapsuleButton(
                  context,
                  child: Text(
                    actionLabel,
                    style: colors.textInverseMain.s13W500,
                  ),
                ),
              ),
            ],
          ),
        );

      case MSXKycUploadStatus.uploading:
        return Stack(
          fit: StackFit.expand,
          children: [
            SvgPicture.asset(placeholderAsset, fit: BoxFit.cover),
            Center(
              child: _buildCapsuleButton(
                context,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 1.8,
                        color: colors.textInverseMain,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      l10n.kyc_uploading_status,
                      style: colors.textInverseMain.s13W500,
                    ),
                  ],
                ),
              ),
            ),
          ],
        );

      case MSXKycUploadStatus.failure:
        return InkWell(
          onTap: onActionTap,
          child: Stack(
            fit: StackFit.expand,
            children: [
              SvgPicture.asset(placeholderAsset, fit: BoxFit.cover),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildCapsuleButton(
                      context,
                      child: Text(
                        l10n.xcard_reupload,
                        style: colors.textInverseMain.s13W500,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SvgPicture.asset(
                          'assets/images/icon/circle_filled_error.svg',
                          width: 14,
                          height: 14,
                          colorFilter: ColorFilter.mode(
                            colors.textError,
                            BlendMode.srcIn,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          l10n.upload_failed,
                          style: colors.textError.s12W400,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );

      case MSXKycUploadStatus.success:
        final thumbPath = localThumbnailPath;
        final hasLocalThumb = thumbPath != null &&
            thumbPath.isNotEmpty &&
            File(thumbPath).existsSync();
        return Stack(
          fit: StackFit.expand,
          children: [
            InkWell(
              onTap: onPreviewTap,
              child: hasLocalThumb
                  ? Image.file(
                      File(thumbPath),
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                    )
                  : SvgPicture.asset(placeholderAsset, fit: BoxFit.cover),
            ),
            if (isVideo)
              IgnorePointer(
                child: Center(
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                ),
              ),
            // 右上角黑色圆形删除按钮
            Positioned(
              top: 6,
              right: 6,
              child: InkWell(
                key: deleteButtonKey,
                onTap: onDeleteTap,
                borderRadius: BorderRadius.circular(11),
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: const BoxDecoration(
                    color: Color(0xFF0D0E0F),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.close,
                    color: Colors.white,
                    size: 14,
                  ),
                ),
              ),
            ),
          ],
        );
    }
  }

  /// 明暗反色全圆角胶囊按钮样式容器
  Widget _buildCapsuleButton(BuildContext context, {required Widget child}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: context.cvColors().bgInversePrimary,
        borderRadius: BorderRadius.circular(999),
      ),
      child: child,
    );
  }
}
