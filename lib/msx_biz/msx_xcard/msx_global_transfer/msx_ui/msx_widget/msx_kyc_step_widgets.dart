import 'dart:io';
import 'dart:typed_data';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';

/// 全球速汇 - 顶部双步骤流程进度指示器
///
/// 严格对齐 `/Users/may/Downloads/4 上传照片 · 初始.png` 设计规范：
/// 1. 采用圆圈数字节点（26px）与贯穿连接线
/// 2. 步骤 1 与步骤 2 等距分布，连接线穿过圆心
/// 3. 当前步骤及已完成步骤为深色实心圆圈与白字，未到达为浅灰实心圆与灰字
class MSXTwoStepProgressWidget extends StatelessWidget {
  final int currentStep; // 1 or 2

  const MSXTwoStepProgressWidget({
    Key? key,
    required this.currentStep,
  }) : super(key: key);

  /// 解析当前上下文是否为深色模式（优先响应顶层 MSXAppTheme，无挂载时兼容 Theme.brightness、MSXAppInfoManager 与 Get.isDarkMode）
  bool _isDarkTheme(BuildContext context) {
    final inherited = MSXAppTheme.maybeOf(context);
    if (inherited != null) {
      return inherited.theme.colors.bgFirst.computeLuminance() < 0.5;
    }
    return Theme.of(context).brightness == Brightness.dark ||
        MSXAppInfoManager().isDark() ||
        Get.isDarkMode;
  }

  MSXColors _resolveColors(BuildContext context) {
    final inherited = MSXAppTheme.maybeOf(context);
    if (inherited != null) {
      return inherited.theme.colors;
    }
    return _isDarkTheme(context) ? MSXColors.dark() : MSXColors.light();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = _isDarkTheme(context);
    final colors = _resolveColors(context);
    final activeColor = colors.textFirst;
    final inactiveColor =
        isDark ? const Color(0xFF33373D) : const Color(0xFFD7DADF);
    final circleTextColor =
        isDark ? const Color(0xFF0D0E0F) : const Color(0xFFF2F4F6);

    // 步骤进度条布局：与全球速汇主页顶部 3 步流程条的首尾圆心宽度完全一致（两侧各 1/6 可用宽度，连接线贯穿圆心），圆圈尺寸统一为 24x24
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          // 步骤 1 区域（占 1/3 宽度，圆圈居中，右侧连接线延伸至中心）
          Expanded(
            flex: 1,
            child: Row(
              children: [
                const Expanded(child: SizedBox.shrink()),
                Container(
                  key: const Key('global_transfer_kyc_step_circle_1'),
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: activeColor,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '1',
                    style: TextStyle(
                      color: circleTextColor,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      height: 1.0,
                    ),
                  ),
                ),
                Expanded(
                  child: Container(
                    height: 2,
                    color: currentStep >= 2 ? activeColor : inactiveColor,
                  ),
                ),
              ],
            ),
          ),
          // 中间过渡连接线区域（占 1/3 宽度）
          Expanded(
            flex: 1,
            child: Container(
              height: 2,
              color: currentStep >= 2 ? activeColor : inactiveColor,
            ),
          ),
          // 步骤 2 区域（占 1/3 宽度，左侧连接线延伸至圆圈，圆圈居中）
          Expanded(
            flex: 1,
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    height: 2,
                    color: currentStep >= 2 ? activeColor : inactiveColor,
                  ),
                ),
                Container(
                  key: const Key('global_transfer_kyc_step_circle_2'),
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: currentStep >= 2 ? activeColor : inactiveColor,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '2',
                    style: TextStyle(
                      color: circleTextColor,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      height: 1.0,
                    ),
                  ),
                ),
                const Expanded(child: SizedBox.shrink()),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 全球速汇 - 证件上传卡片组件
///
/// 严格对齐 `/Users/may/Downloads/4 上传照片 · 初始.png` 设计规范：
/// 1. 标题左侧带红色星号 `* `
/// 2. 外层白底/深色背景，带 1px 细线边框与 12px 圆角
/// 3. 未上传状态居中展示 `+` 图标、"尚未上传照片" 说明与 "选择照片" 胶囊按钮
/// 4. 支持上传中 loading 状态、图片缩略图预览与右上角删除重传
class MSXDocumentUploadCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? placeholderText;
  final String? buttonText;
  final String? errorText;
  final bool isRequired;
  final bool isPortrait;
  final String? imageUrl;
  final File? localFile;
  final Uint8List? localBytes;
  final bool isUploading;
  final Key? cardKey;
  final Key? deleteButtonKey;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  const MSXDocumentUploadCard({
    Key? key,
    required this.title,
    this.subtitle,
    this.placeholderText,
    this.buttonText,
    this.errorText,
    this.isRequired = true,
    this.isPortrait = false,
    this.imageUrl,
    this.localFile,
    this.localBytes,
    this.isUploading = false,
    this.cardKey,
    this.deleteButtonKey,
    required this.onTap,
    this.onDelete,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? context.cvColors().bgSecond : Colors.white;
    final hasError = errorText != null && errorText!.trim().isNotEmpty;
    final borderColor = hasError
        ? const Color(0xFFEF4444)
        : (isDark ? const Color(0xFF33373B) : const Color(0xFFE5E7EB));
    final hasImage = (imageUrl != null && imageUrl!.isNotEmpty) ||
        localFile != null ||
        (localBytes != null && localBytes!.isNotEmpty);

    // 证件卡片布局：顶部星号与标题，下方为细描边圆角卡片容器
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (isRequired)
              const Text(
                '* ',
                style: TextStyle(
                  color: Color(0xFFEF4444),
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            Flexible(
              child: Text(
                title,
                style: context.font15().copyWith(
                      fontWeight: MSXFontWeightXT.medium,
                      color: context.cvColors().textFirst,
                    ),
              ),
            ),
          ],
        ),
        if (subtitle != null && subtitle!.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            subtitle!,
            style: context.font13().copyWith(
                  color: context.cvColors().textSecond,
                  height: 1.45,
                ),
          ),
        ],
        const SizedBox(height: 10),
        GestureDetector(
          key: cardKey,
          onTap: isUploading ? null : onTap,
          child: Container(
            height: 170,
            width: double.infinity,
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: borderColor, width: 1.0),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                Center(
                  child: isUploading
                      ? CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: context.cvColors().primary,
                        )
                      : hasImage
                          ? _buildImagePreview()
                          : _buildInitialPlaceholder(context, isDark),
                ),
                // 已有图片时在右上角提供删除按钮
                if (hasImage && !isUploading && onDelete != null)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: GestureDetector(
                      key: deleteButtonKey,
                      onTap: onDelete,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.55),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.close,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 4),
          Text(
            errorText!,
            style: context.font12().copyWith(
                  color: const Color(0xFFEF4444),
                ),
          ),
        ],
      ],
    );
  }

  /// 构建参考 `4 上传照片 · 初始.png` 的初始未上传卡片内容
  Widget _buildInitialPlaceholder(BuildContext context, bool isDark) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.add,
          size: 26,
          color: context.cvColors().textFirst,
        ),
        const SizedBox(height: 8),
        Text(
          (placeholderText != null && placeholderText!.isNotEmpty)
              ? placeholderText!
              : MSXGlobalTransferStrings.tr(context, 'not_uploaded_yet'),
          style: context.font13().copyWith(
                color: const Color(0xFF9CA3AF),
              ),
        ),
        const SizedBox(height: 12),
        // “选择照片”胶囊按钮：左右 28px padding，宽度不撑满（对齐 4 上传照片 · 初始.png）
        Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 28),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF2C2F36) : const Color(0xFFF2F4F6),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                (buttonText != null && buttonText!.isNotEmpty)
                    ? buttonText!
                    : MSXGlobalTransferStrings.tr(context, 'choose_photo'),
                style: context.font13().copyWith(
                      fontWeight: MSXFontWeightXT.medium,
                      color: context.cvColors().textFirst,
                    ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// 构建已上传或本地选择的图片预览
  Widget _buildImagePreview() {
    if (localFile != null) {
      return Image.file(
        localFile!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
      );
    }
    if (localBytes != null && localBytes!.isNotEmpty) {
      return Image.memory(
        localBytes!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, __, ___) => const Icon(Icons.image, size: 40),
      );
    }
    if (imageUrl != null && imageUrl!.startsWith('http')) {
      return Image.network(
        imageUrl!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, __, ___) => const Icon(Icons.broken_image, size: 40),
      );
    }
    return const Icon(Icons.image, size: 40);
  }
}

/// 全球速汇 - 表单输入框容器（参考 ccc.png 无边框浅灰填充圆角风格，支持错误描边与行内校验提示）
class MSXFormInputContainer extends StatelessWidget {
  final String label;
  final bool isRequired;
  final Widget child;
  final String? errorText;
  final String? warningText;

  const MSXFormInputContainer({
    Key? key,
    required this.label,
    this.isRequired = false,
    required this.child,
    this.errorText,
    this.warningText,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fillBg =
        isDark ? context.cvColors().bgSecond : const Color(0xFFF2F4F6);
    final hasError = errorText != null && errorText!.trim().isNotEmpty;
    final hasWarning = warningText != null && warningText!.trim().isNotEmpty;

    // 单项输入项容器：上方标签与可选业务限制提示，中部浅灰圆角容器（报错时高亮红框），底部行内校验错误文案
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (isRequired)
                Text(
                  '* ',
                  style: TextStyle(
                    color: context.cvColors().textError,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              Flexible(
                child: Text(
                  label,
                  style: context.font14().copyWith(
                        fontWeight: MSXFontWeightXT.medium,
                        color: context.cvColors().textFirst,
                      ),
                ),
              ),
            ],
          ),
          if (hasWarning) ...[
            const SizedBox(height: 6),
            Text(
              warningText!,
              style: context.font12().copyWith(
                    color: const Color(0xFFD97706),
                  ),
            ),
          ],
          const SizedBox(height: 8),
          Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: fillBg,
              borderRadius: BorderRadius.circular(8),
              border: hasError
                  ? Border.all(
                      color: context.cvColors().textError,
                      width: 1.0,
                    )
                  : null,
            ),
            alignment: Alignment.centerLeft,
            child: child,
          ),
          if (hasError) ...[
            const SizedBox(height: 6),
            Text(
              errorText!,
              style: context.font12().copyWith(
                    color: context.cvColors().textError,
                  ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 全球速汇 - 底部胶囊按钮操作栏（参考 ccc.png 规范）
class MSXStepBottomBar extends StatelessWidget {
  final int currentStep; // 1 or 2
  final bool isSubmitting;
  final bool isSubmitEnabled; // 是否已满足提交前置条件（照片齐全）
  final VoidCallback onNext;
  final VoidCallback? onPrev;
  final VoidCallback? onSubmit;

  const MSXStepBottomBar({
    Key? key,
    required this.currentStep,
    this.isSubmitting = false,
    this.isSubmitEnabled = true,
    required this.onNext,
    this.onPrev,
    this.onSubmit,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryBtnBg = context.cvColors().textFirst; // 亮色为黑底，深色为白底
    final primaryBtnText = isDark ? Colors.black : Colors.white; // 反色文字保证对比度

    final canSubmit = isSubmitEnabled && !isSubmitting;
    final submitBtnBg = canSubmit
        ? primaryBtnBg
        : (isDark ? context.cvColors().bgSecond : const Color(0xFFF2F4F6));
    final submitBtnText = canSubmit
        ? primaryBtnText
        : (isDark ? const Color(0xFF6B7280) : const Color(0xFFC0C4CC));

    // 底部胶囊按钮布局：第 1 步为单个“下一步”胶囊，第 2 步为“上一步”与“提交”胶囊
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            offset: const Offset(0, -2),
            blurRadius: 6,
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: currentStep == 1
            ? SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: onNext,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryBtnBg,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    MSXGlobalTransferStrings.tr(context, 'next_step'),
                    style: context.font16().copyWith(
                          fontWeight: MSXFontWeightXT.bold,
                          color: primaryBtnText,
                        ),
                  ),
                ),
              )
            : Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: onPrev,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isDark
                              ? context.cvColors().bgSecond
                              : const Color(0xFFF2F4F6),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                          elevation: 0,
                        ),
                        child: Text(
                          MSXGlobalTransferStrings.tr(context, 'previous_step'),
                          style: context.font16().copyWith(
                                fontWeight: MSXFontWeightXT.medium,
                                color: context.cvColors().textFirst,
                              ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: isSubmitting ? null : onSubmit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: submitBtnBg,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                          elevation: 0,
                        ),
                        child: isSubmitting
                            ? SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: submitBtnText,
                                ),
                              )
                            : Text(
                                MSXGlobalTransferStrings.tr(
                                    context, 'submit_btn'),
                                style: context.font16().copyWith(
                                      fontWeight: MSXFontWeightXT.bold,
                                      color: submitBtnText,
                                    ),
                              ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// 全球速汇 - 顶部转账摘要卡片的汇出/到账金额展示行
///
/// 使用 [Text.rich] 配合 [WidgetSpan] 内嵌矢量箭头 [MSXTransferSummaryArrow]，
/// 避免 `Switzer` 字体缺少 `U+2192`（`→`）时回退至 `PingFang SC` 全角符号导致字形过细、间距过宽与基线偏移，
/// 同时保留金额超长时的自然换行能力，确保 iOS 与 Android 双端渲染与 UI 设计稿完全一致。
class MSXTransferSummaryAmountText extends StatelessWidget {
  final String sendAmount;
  final String receiveAmount;
  final String payoutCurrency;

  const MSXTransferSummaryAmountText({
    Key? key,
    required this.sendAmount,
    required this.receiveAmount,
    required this.payoutCurrency,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final textColor = context.cvColors().textFirst;
    final textStyle = context.font18().copyWith(
          fontWeight: MSXFontWeightXT.bold,
          color: textColor,
        );
    final trimmedCcy = payoutCurrency.trim();
    final rightText =
        trimmedCcy.isEmpty ? receiveAmount : '$receiveAmount $trimmedCcy';

    return Text.rich(
      TextSpan(
        style: textStyle,
        children: [
          TextSpan(text: '$sendAmount USD'),
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: MSXTransferSummaryArrow(color: textColor),
            ),
          ),
          TextSpan(text: rightText),
        ],
      ),
    );
  }
}

/// 全球速汇 - 转账摘要卡片中间的矢量右箭头（14x10，线宽 1.5，严格对齐设计稿像素比例）
class MSXTransferSummaryArrow extends StatelessWidget {
  final Color color;

  const MSXTransferSummaryArrow({
    Key? key = const Key('global_transfer_summary_arrow'),
    required this.color,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(14, 10),
      painter: _MSXTransferSummaryArrowPainter(color: color),
    );
  }
}

class _MSXTransferSummaryArrowPainter extends CustomPainter {
  final Color color;

  const _MSXTransferSummaryArrowPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final centerY = size.height / 2;
    final tipX = size.width - 0.6;
    final wingStartX = size.width - 4.4;
    const wingHalfHeight = 2.6;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.butt
      ..strokeJoin = StrokeJoin.miter
      ..isAntiAlias = true;

    // 水平箭杆：左端平齐起点，右端收于箭头尖端内侧避免超界毛刺
    canvas.drawLine(
      Offset(0, centerY),
      Offset(tipX - 0.5, centerY),
      paint,
    );

    // 箭头双翼：采用与设计稿一致的微内凹二次贝塞尔曲线衔接到右侧尖端
    final headPath = Path()
      ..moveTo(wingStartX, centerY - wingHalfHeight)
      ..quadraticBezierTo(
        size.width - 3.0,
        centerY - 0.65,
        tipX,
        centerY,
      )
      ..quadraticBezierTo(
        size.width - 3.0,
        centerY + 0.65,
        wingStartX,
        centerY + wingHalfHeight,
      );
    canvas.drawPath(headPath, paint);
  }

  @override
  bool shouldRepaint(covariant _MSXTransferSummaryArrowPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
