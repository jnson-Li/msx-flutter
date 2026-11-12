import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_widgets/msx_button.dart';

/// 场景类型，对应设计稿 Type
enum MSXEmptyType {
  /// 无订单
  order,

  /// 无搜索结果
  search,

  /// 无资产
  wallet,

  /// 无服务
  service,

  /// 无网络
  network,
}

/// 插画尺寸，对应设计稿 Size
enum MSXEmptySize {
  /// 96px
  large,

  /// 56px
  small,
}

/// 由 Size 推导的字号与间距，供渲染与单测共用
class MSXEmptyVisual {
  const MSXEmptyVisual({
    required this.iconSize,
    required this.titleSize,
    required this.descriptionSize,
  });

  final double iconSize;
  final double titleSize;
  final double descriptionSize;

  static const iconContentGap = MSXUIConstants.spacing4;
  static const titleDescGap = MSXUIConstants.spacing8;
  static const contentButtonGap = MSXUIConstants.spacing24;
  static const contentPadding = MSXUIConstants.spacing48;
  static const buttonPadding = MSXUIConstants.spacing16;
  static const dualButtonGap = MSXUIConstants.spacing20;
  static const lineHeight = 1.3;

  static const orderAsset = 'assets/images/empty/order.svg';
  static const searchAsset = 'assets/images/empty/search.svg';
  static const walletAsset = 'assets/images/empty/wallet.svg';
  static const serviceAsset = 'assets/images/empty/server.svg';
  static const networkAsset = 'assets/images/empty/network.svg';

  static MSXEmptyVisual resolve(MSXEmptySize size) {
    if (size == MSXEmptySize.small) {
      return const MSXEmptyVisual(
        iconSize: MSXUIConstants.px_56,
        titleSize: MSXUIConstants.textSize14,
        descriptionSize: MSXUIConstants.textSize12,
      );
    }
    return const MSXEmptyVisual(
      iconSize: MSXUIConstants.px_96,
      titleSize: MSXUIConstants.textSize16,
      descriptionSize: MSXUIConstants.textSize14,
    );
  }

  static String assetOf(MSXEmptyType type) {
    switch (type) {
      case MSXEmptyType.order:
        return orderAsset;
      case MSXEmptyType.search:
        return searchAsset;
      case MSXEmptyType.wallet:
        return walletAsset;
      case MSXEmptyType.service:
        return serviceAsset;
      case MSXEmptyType.network:
        return networkAsset;
    }
  }
}

/// 设计系统 Empty 空状态，还原 Figma 插画 / 标题 / 描述 / 按钮
///
/// 默认 Type=无订单、Size=96、Title/Description/Button 可见。
/// 文案与按钮文案全部由调用方传入，组件不内置业务数据。
class MSXEmpty extends StatelessWidget {
  const MSXEmpty({
    super.key,
    this.type = MSXEmptyType.order,
    this.iconAsset,
    this.size = MSXEmptySize.large,
    this.showTitle = true,
    this.showDescription = true,
    this.showButton = true,
    this.title,
    this.description,
    this.buttonLabel,
    this.secondaryButtonLabel,
    this.buttonStyle = MSXGeneralButtonStyle.secondary,
    this.onButtonTap,
    this.onSecondaryButtonTap,
  });

  /// 对应 Type，只切换插画
  final MSXEmptyType type;

  /// 场景专属插画；未传时沿用 Type 对应的通用资源及主题适配。
  final String? iconAsset;

  /// 对应 Size=96 / 56
  final MSXEmptySize size;

  /// 对应 Title
  final bool showTitle;

  /// 对应 Description
  final bool showDescription;

  /// 对应 Button
  final bool showButton;

  /// 标题，空则不展示
  final String? title;

  /// 描述，空则不展示
  final String? description;

  /// 主按钮文案；单按钮或双按钮右侧
  final String? buttonLabel;

  /// 左侧次按钮文案；有值时按指南等分双按钮
  final String? secondaryButtonLabel;

  /// 单按钮样式，默认 Secondary；强引导可用 Primary
  final MSXGeneralButtonStyle buttonStyle;

  /// 主按钮热区
  final VoidCallback? onButtonTap;

  /// 左侧次按钮热区
  final VoidCallback? onSecondaryButtonTap;

  static const rootKey = Key('msx_empty');
  static const iconKey = Key('msx_empty_icon');
  static const titleKey = Key('msx_empty_title');
  static const descriptionKey = Key('msx_empty_description');
  static const buttonKey = Key('msx_empty_button');
  static const secondaryButtonKey = Key('msx_empty_secondary_button');

  bool get _hasTitle => showTitle && title != null && title!.isNotEmpty;

  bool get _hasDescription =>
      showDescription && description != null && description!.isNotEmpty;

  bool get _hasPrimaryButton =>
      showButton && buttonLabel != null && buttonLabel!.isNotEmpty;

  bool get _hasSecondaryButton =>
      showButton &&
      secondaryButtonLabel != null &&
      secondaryButtonLabel!.isNotEmpty;

  bool get _hasButtons => _hasPrimaryButton || _hasSecondaryButton;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final visual = MSXEmptyVisual.resolve(size);

    // 整列：48 内容边距的插画+文案，与按钮间距 24；热区只在按钮上。
    return Align(
      alignment: Alignment.topCenter,
      heightFactor: 1,
      child: SizedBox(
        key: rootKey,
        width: double.infinity,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: MSXEmptyVisual.contentPadding,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _icon(colors, visual),
                    if (_hasTitle || _hasDescription) ...[
                      const SizedBox(height: MSXEmptyVisual.iconContentGap),
                      _texts(colors, visual),
                    ],
                  ],
                ),
              ),
              if (_hasButtons) ...[
                const SizedBox(height: MSXEmptyVisual.contentButtonGap),
                _buttons(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _icon(MSXColors colors, MSXEmptyVisual visual) {
    return SizedBox(
      key: iconKey,
      width: visual.iconSize,
      height: visual.iconSize,
      child: SvgPicture.asset(
        iconAsset ?? MSXEmptyVisual.assetOf(type),
        width: visual.iconSize,
        height: visual.iconSize,
        fit: BoxFit.contain,
        colorMapper: _MSXEmptyColorMapper(
          ink: colors.textFirst,
          paper: colors.bgFirst,
          mark: colors.layerCard,
          brand: colors.primary,
        ),
      ),
    );
  }

  /// 居中标题和描述，长文案换行增高
  Widget _texts(MSXColors colors, MSXEmptyVisual visual) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_hasTitle)
          Text(
            title!,
            key: titleKey,
            textAlign: TextAlign.center,
            style: colors.textFirst.s16W500.copyWith(
              fontSize: visual.titleSize,
              height: MSXEmptyVisual.lineHeight,
            ),
          ),
        if (_hasDescription) ...[
          if (_hasTitle) const SizedBox(height: MSXEmptyVisual.titleDescGap),
          Text(
            description!,
            key: descriptionKey,
            textAlign: TextAlign.center,
            style: colors.textSecond.s14W400.copyWith(
              fontSize: visual.descriptionSize,
              height: MSXEmptyVisual.lineHeight,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buttons() {
    final dual = _hasPrimaryButton && _hasSecondaryButton;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: MSXEmptyVisual.buttonPadding,
      ),
      child: dual ? _dualButtons() : _singleButton(),
    );
  }

  Widget _singleButton() {
    // 设计稿按钮宽度随文案自适应（左右内边距 12）。MSXGeneralButton 内部
    // Container 设置了 alignment，在有界宽度下会撑满父级，所以放进主轴无界的
    // Row 中，让按钮按内容收缩并居中。
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        KeyedSubtree(
          key: buttonKey,
          child: MSXGeneralButton(
            label: buttonLabel,
            style: buttonStyle,
            size: MSXGeneralButtonSize.s32,
            onTap: onButtonTap,
          ),
        ),
      ],
    );
  }

  /// 双按钮等分，间距 20，左 Secondary、右 Primary
  Widget _dualButtons() {
    return Row(
      children: [
        Expanded(
          child: KeyedSubtree(
            key: secondaryButtonKey,
            child: MSXGeneralButton(
              label: secondaryButtonLabel,
              style: MSXGeneralButtonStyle.secondary,
              size: MSXGeneralButtonSize.s32,
              expanded: true,
              onTap: onSecondaryButtonTap,
            ),
          ),
        ),
        const SizedBox(width: MSXEmptyVisual.dualButtonGap),
        Expanded(
          child: KeyedSubtree(
            key: buttonKey,
            child: MSXGeneralButton(
              label: buttonLabel,
              style: MSXGeneralButtonStyle.primary,
              size: MSXGeneralButtonSize.s32,
              expanded: true,
              onTap: onButtonTap,
            ),
          ),
        ),
      ],
    );
  }
}

/// 把设计稿线稿色映射到当前主题，避免浅色硬编码在暗色下看不见
typedef _MSXEmptyColorMapper = MSXEmptyColorMapper;

class MSXEmptyColorMapper extends ColorMapper {
  const MSXEmptyColorMapper({
    required this.ink,
    required this.paper,
    required this.mark,
    required this.brand,
  });

  final Color ink;
  final Color paper;
  final Color mark;
  final Color brand;

  static const _ink = 0xFF0D0E0F;
  static const _paper = 0xFFFFFFFF;
  static const _mark = 0xFFF7F8FA;
  static const _brand = 0xFFBCFF2F;

  @override
  Color substitute(
    String? id,
    String elementName,
    String attributeName,
    Color color,
  ) {
    // 遮罩颜色控制可见区域，不能随纸面色变暗，否则深色主题中的轮廓会消失。
    if (elementName == 'mask') return color;
    switch (color.toARGB32()) {
      case _ink:
      case 0xFFF2F4F6: // 深色设计稿中的线条色，同样跟随主题切换。
        return ink;
      case _paper:
      case 0xFF111214: // 深色设计稿中的纸面色，对应页面背景。
        return paper;
      case _mark:
        return mark;
      case _brand:
        return brand;
      default:
        return color;
    }
  }
}
