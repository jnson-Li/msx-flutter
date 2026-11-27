import 'package:image_picker/image_picker.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_enum/msx_identity_verification_enum.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

/// 弹出「请选择证件类型」底部弹窗，选中后返回对应的 [MSXAuthCardType]
Future<MSXAuthCardType?> showKycCardTypeSheet(
  BuildContext context, {
  MSXAuthCardType? selected,
}) {
  return showModalBottomSheet<MSXAuthCardType>(
    context: context,
    isScrollControlled: true,
    isDismissible: true,
    enableDrag: true,
    backgroundColor: Colors.transparent,
    builder: (_) => MSXKycCardTypeSheet(selected: selected),
  );
}

/// 证件类型选择底部弹窗视图：拖拽条 + 标题 + 证件类型列表（选中项右侧带圆形对勾）
class MSXKycCardTypeSheet extends StatelessWidget {
  const MSXKycCardTypeSheet({super.key, this.selected});

  final MSXAuthCardType? selected;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final l10n = context.l10n();
    // 弹窗内容区：顶部拖拽指示条、左对齐标题以及支持选中勾选态的证件列表
    return Container(
      decoration: BoxDecoration(
        color: colors.bgFirst,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.borderDefault,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(l10n.kyc_select_id_type_title,
                  style: colors.textFirst.s18W600),
            ),
            const SizedBox(height: 12),
            for (final type in MSXAuthCardType.values)
              InkWell(
                onTap: () => Navigator.of(context).pop(type),
                child: Container(
                  height: 52,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(type.title(context),
                          style: colors.textFirst.s16W400),
                      if (selected == type)
                        Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: colors.bgInversePrimary,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Icon(Icons.check,
                              size: 14, color: colors.textInverseMain),
                        ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

/// 弹出「请选择上传方式」底部弹窗，返回 [ImageSource.gallery] 或 [ImageSource.camera]
Future<ImageSource?> showKycUploadMethodSheet(BuildContext context) {
  return showModalBottomSheet<ImageSource>(
    context: context,
    isScrollControlled: true,
    isDismissible: true,
    enableDrag: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const MSXKycUploadMethodSheet(),
  );
}

/// 上传方式底部弹窗视图：拖拽条 + 标题 + 相册/相机两项入口
class MSXKycUploadMethodSheet extends StatelessWidget {
  const MSXKycUploadMethodSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final l10n = context.l10n();
    // 弹窗内容区：顶部拖拽指示条、左对齐标题及相册/相机两个入口行
    return Container(
      decoration: BoxDecoration(
        color: colors.bgFirst,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.borderDefault,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(l10n.kyc_select_upload_method_title,
                  style: colors.textFirst.s18W600),
            ),
            const SizedBox(height: 12),
            _MethodRow(
              iconPath: MsximageAsset.assetSvgMsxHomeSelectPhotoImg,
              label: l10n.album,
              onTap: () => Navigator.of(context).pop(ImageSource.gallery),
            ),
            _MethodRow(
              iconPath: 'assets/images/icon/camera.svg',
              label: l10n.camera,
              onTap: () => Navigator.of(context).pop(ImageSource.camera),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

class _MethodRow extends StatelessWidget {
  const _MethodRow({
    required this.iconPath,
    required this.label,
    required this.onTap,
  });

  final String iconPath;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            SvgPicture.asset(
              iconPath,
              width: 20,
              height: 20,
              colorFilter: ColorFilter.mode(colors.textFirst, BlendMode.srcIn),
            ),
            const SizedBox(width: 12),
            Text(label, style: colors.textFirst.s16W400),
          ],
        ),
      ),
    );
  }
}
