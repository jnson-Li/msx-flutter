import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_Colors.dart';

/// 文件类型，对应 Type；当前指南只开放 Image
enum MSXUploadType {
  image,
}

/// 上传态，对应 Status=Before Upload / Progress Props / Delete
enum MSXUploadStatus {
  /// 尚未选择，可点击入口
  before,

  /// 上传进行中，不可再次触发选择
  progress,

  /// 上传成功预览，右上角可删除
  delete,
}

/// 尺寸与资源，供渲染与单测共用
class MSXUploadVisual {
  const MSXUploadVisual();

  /// 上传容器，指南固定 104 × 104
  static const size = MSXUIConstants.px_104;

  /// Before / Progress 主图标
  static const iconSize = MSXUIConstants.px_24;

  /// Delete 右上角关闭
  static const closeSize = MSXUIConstants.px_20;

  /// 关闭距顶、距右
  static const closeOffset = MSXUIConstants.spacing4;

  /// Before / Progress 圆角
  static const idleRadius = MSXUIConstants.radius6;

  /// Delete 预览圆角
  static const previewRadius = MSXUIConstants.radius8;

  /// Label 与容器间距
  static const labelGap = MSXUIConstants.spacing4;

  static const lineHeight = 1.3;
  static const labelSize = MSXUIConstants.textSize14;
  static const borderWidth = MSXUIConstants.px_1;
  static const loadingDuration = Duration(milliseconds: 800);

  static const addAsset = 'assets/images/icon/add.svg';
  static const loadingAsset = 'assets/images/icon/loading.svg';
  static const closeAsset = 'assets/images/icon/circle_filled_error.svg';

  /// 关闭标固定深色，与设计稿 circle-filled-error 一致
  static const closeInk = MSXJCBaseColor.gray17;

  static TextStyle labelStyle(MSXColors colors) {
    return colors.textFirst.s14W400.copyWith(height: lineHeight);
  }
}

/// 设计系统 Upload，还原 Figma Image 三态与 Label
///
/// 默认 Type=Image、Status=Before Upload、无 Label。
/// 选图、上传和失败提示由调用方处理；组件只渲染状态并回传点击。
/// 失败时退出 Progress 即可，原子组件没有独立 Error variant。
class MSXUpload extends StatelessWidget {
  const MSXUpload({
    super.key,
    this.type = MSXUploadType.image,
    this.status = MSXUploadStatus.before,
    this.label,
    this.image,
    this.preview,
    this.imageFit = BoxFit.cover,
    this.onPick,
    this.onDelete,
  });

  /// 对应 Type，当前仅 Image
  final MSXUploadType type;

  /// 对应 Status，由调用方驱动流转
  final MSXUploadStatus status;

  /// 对应 Label；空则不展示，宽度与容器同为 104
  final String? label;

  /// Delete 态预览图；优先于 [preview]
  final ImageProvider? image;

  /// Delete 态自定义预览，无 [image] 时使用
  final Widget? preview;

  final BoxFit imageFit;
  final VoidCallback? onPick;
  final VoidCallback? onDelete;

  static const rootKey = Key('msx_upload');
  static const labelKey = Key('msx_upload_label');
  static const slotKey = Key('msx_upload_slot');
  static const addKey = Key('msx_upload_add');
  static const loadingKey = Key('msx_upload_loading');
  static const deleteKey = Key('msx_upload_delete');
  static const previewKey = Key('msx_upload_preview');

  bool get _hasLabel => label != null && label!.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();

    // 整列：可选单行 Label + 104 容器，间距 4；热区只在加号或删除上
    return SizedBox(
      key: rootKey,
      width: MSXUploadVisual.size,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_hasLabel) ...[
            _buildLabel(colors),
            const SizedBox(height: MSXUploadVisual.labelGap),
          ],
          _buildSlot(colors),
        ],
      ),
    );
  }

  Widget _buildLabel(MSXColors colors) {
    return SizedBox(
      key: labelKey,
      width: MSXUploadVisual.size,
      child: Text(
        label!,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: MSXUploadVisual.labelStyle(colors),
      ),
    );
  }

  Widget _buildSlot(MSXColors colors) {
    switch (type) {
      case MSXUploadType.image:
        switch (status) {
          case MSXUploadStatus.before:
            return _buildBefore(colors);
          case MSXUploadStatus.progress:
            return _buildProgress(colors);
          case MSXUploadStatus.delete:
            return _buildDelete(colors);
        }
    }
  }

  Widget _buildBefore(MSXColors colors) {
    return GestureDetector(
      key: addKey,
      behavior: HitTestBehavior.opaque,
      onTap: onPick,
      child: _idleBox(
        colors,
        child: _tintIcon(
          MSXUploadVisual.addAsset,
          colors.textFirst,
        ),
      ),
    );
  }

  Widget _buildProgress(MSXColors colors) {
    return _idleBox(
      colors,
      child: _MSXUploadSpinner(
        key: loadingKey,
        color: colors.textFirst,
      ),
    );
  }

  /// Delete：预览铺满 104 容器，右上角 20 关闭距边 4；整槽不可再选图
  Widget _buildDelete(MSXColors colors) {
    return SizedBox(
      key: slotKey,
      width: MSXUploadVisual.size,
      height: MSXUploadVisual.size,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(MSXUploadVisual.previewRadius),
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.bgInput,
                  border: Border.all(
                    color: colors.borderSubtle,
                    width: MSXUploadVisual.borderWidth,
                  ),
                  borderRadius:
                      BorderRadius.circular(MSXUploadVisual.previewRadius),
                ),
                child: ClipRRect(
                  borderRadius:
                      BorderRadius.circular(MSXUploadVisual.previewRadius),
                  child: KeyedSubtree(
                    key: previewKey,
                    child: _previewContent(),
                  ),
                ),
              ),
            ),
            Positioned(
              top: MSXUploadVisual.closeOffset,
              right: MSXUploadVisual.closeOffset,
              child: GestureDetector(
                key: deleteKey,
                behavior: HitTestBehavior.opaque,
                onTap: onDelete,
                child: _closeBadge(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _idleBox(MSXColors colors, {required Widget child}) {
    return Container(
      key: slotKey,
      width: MSXUploadVisual.size,
      height: MSXUploadVisual.size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.bgInput,
        borderRadius: BorderRadius.circular(MSXUploadVisual.idleRadius),
      ),
      child: child,
    );
  }

  Widget _previewContent() {
    if (image != null) {
      return Image(
        image: image!,
        fit: imageFit,
        width: MSXUploadVisual.size,
        height: MSXUploadVisual.size,
      );
    }
    if (preview != null) {
      return preview!;
    }
    return const SizedBox.expand();
  }

  Widget _tintIcon(String asset, Color color) {
    return SvgPicture.asset(
      asset,
      width: MSXUploadVisual.iconSize,
      height: MSXUploadVisual.iconSize,
      theme: SvgTheme(currentColor: color),
    );
  }

  Widget _closeBadge() {
    return SvgPicture.asset(
      MSXUploadVisual.closeAsset,
      width: MSXUploadVisual.closeSize,
      height: MSXUploadVisual.closeSize,
      theme: const SvgTheme(currentColor: MSXUploadVisual.closeInk),
    );
  }
}

/// Progress 态 24 旋转加载标，独立 Ticker，避免空闲态空转
class _MSXUploadSpinner extends StatefulWidget {
  const _MSXUploadSpinner({
    super.key,
    required this.color,
  });

  final Color color;

  @override
  State<_MSXUploadSpinner> createState() => _MSXUploadSpinnerState();
}

class _MSXUploadSpinnerState extends State<_MSXUploadSpinner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: MSXUploadVisual.loadingDuration,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: _controller,
      child: SvgPicture.asset(
        MSXUploadVisual.loadingAsset,
        width: MSXUploadVisual.iconSize,
        height: MSXUploadVisual.iconSize,
        theme: SvgTheme(currentColor: widget.color),
      ),
    );
  }
}
