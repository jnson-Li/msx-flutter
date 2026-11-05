import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/svg.dart';

import 'package:lottie/lottie.dart';
import '../../generated/jc_assets.dart';
import '../../msx_common/msx_context_extension.dart';
import '../../msx_theme/msx_typography.dart';
import 'src/action_slider_widget.dart';

/// 滑块按钮组件
///
/// 一个可自定义的滑块组件，支持启用/禁用状态，提供两种使用模式：
///
/// **简单模式**（推荐）：只需传入业务逻辑，状态管理自动处理
/// ```dart
/// SliderButton(
///   text: '滑动以充值',
///   onSlideComplete: () async {
///     await paymentService.submit();  // 只关心业务逻辑
///   },
/// )
/// ```
///
/// **高级模式**：完全控制状态流转，适合复杂场景
/// ```dart
/// SliderButton(
///   text: '滑动确认',
///   onSlideCompleteAdvanced: (controller) async {
///     controller.loading(expanded: true);
///     await step1();
///     controller.success(expanded: true, highlighted: false);
///     await Future.delayed(Duration(seconds: 1));
///     controller.reset();
///   },
/// )
/// ```
class SliderButton extends StatefulWidget {
  /// 是否启用滑块
  final bool enabled;

  /// 滑块宽度
  final double? width;

  /// 滑块高度
  final double height;

  /// 滑动按钮宽度
  final double toggleWidth;

  /// 启用时的背景颜色
  final Color? enabledBackgroundColor;

  /// 启用时的按钮颜色
  final Color? enabledToggleColor;

  /// 启用时的文字颜色（初始）
  final Color? enabledTextColor;

  /// 启用时的文字颜色（滑动后）
  final Color enabledTextColorSliding;

  /// 禁用时的背景颜色
  final Color? disabledBackgroundColor;

  /// 禁用时的按钮颜色
  final Color? disabledToggleColor;

  /// 禁用时的文字颜色
  final Color? disabledTextColor;

  /// 禁用时的图标颜色
  final Color disabledIconColor;

  /// 边框宽度
  final double borderWidth;

  /// 启用时的边框颜色
  final Color? enabledBorderColor;

  /// 禁用时的边框颜色
  final Color? disabledBorderColor;

  /// 滑块文字
  final String? text;

  /// 文字大小
  final double fontSize;

  /// 文字粗细
  final FontWeight fontWeight;

  /// 图标大小
  final double iconSize;

  /// 右侧图标
  final String? rightIcon;

  /// 滑动完成后的回调函数（简单模式）
  ///
  /// 只需传入业务逻辑，状态管理（loading/success/reset）由组件自动处理
  ///
  /// 使用示例：
  /// ```dart
  /// SliderButton(
  ///   onSlideComplete: () async {
  ///     await paymentService.submit();
  ///   },
  /// )
  /// ```
  ///
  /// 注意：如果同时提供 [onSlideComplete] 和 [onSlideCompleteAdvanced]，
  /// 优先使用 [onSlideCompleteAdvanced]
  final Future<void> Function()? onSlideComplete;

  /// 滑动完成后的回调函数（高级模式）
  ///
  /// 完全控制状态流转，适合需要自定义状态展示的复杂场景
  ///
  /// 使用示例：
  /// ```dart
  /// SliderButton(
  ///   onSlideCompleteAdvanced: (controller) async {
  ///     controller.loading(expanded: true);
  ///     await step1();
  ///     controller.success(expanded: true, highlighted: false);
  ///     await Future.delayed(Duration(seconds: 1));
  ///     controller.reset();
  ///   },
  /// )
  /// ```
  final Future<void> Function(ActionSliderController controller)?
      onSlideCompleteAdvanced;

  /// 加载时长（秒）
  ///
  /// 如果 [onSlideComplete] 为 null，则使用此时长模拟加载
  final int loadingDuration;

  /// 成功显示时长（秒）
  final int successDuration;

  /// 控制器（可选）
  ///
  /// 如果需要外部控制滑块状态，可以传入自定义控制器
  final ActionSliderController? controller;

  const SliderButton({
    super.key,
    this.enabled = true,
    this.width,
    this.height = 52.0,
    this.toggleWidth = 48.0,
    this.enabledBackgroundColor,
    this.enabledToggleColor,
    this.enabledTextColor= Colors.white,
    this.enabledTextColorSliding = Colors.white,
    this.disabledBackgroundColor,
    this.disabledToggleColor,
    this.disabledTextColor,
    this.disabledIconColor = const Color(0xFFBDBDBD),
    this.borderWidth = 1,
    this.enabledBorderColor,
    this.disabledBorderColor,
    this.text,
    this.fontSize = 16.0,
    this.fontWeight = FontWeight.w500,
    this.iconSize = 24.0,
    this.rightIcon,
    this.onSlideComplete,
    this.onSlideCompleteAdvanced,
    this.loadingDuration = 2,
    this.successDuration = 1,
    this.controller,
  });

  @override
  State<SliderButton> createState() => _SliderButtonState();
}

class _SliderButtonState extends State<SliderButton> {
  late ActionSliderController _controller;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? ActionSliderController();

  }

  @override
  void dispose() {
    // 只有在内部创建的控制器才需要释放
    if (widget.controller == null) {
      _controller.dispose();
    }
    super.dispose();
  }

  Future<void> _handleSlideComplete(ActionSliderController controller) async {

    HapticFeedback.lightImpact();
    // 高级模式：完全自定义状态控制
    if (widget.onSlideCompleteAdvanced != null) {
      await widget.onSlideCompleteAdvanced!(controller);
      return;
    }

    // 简单模式：自动管理状态
    if (widget.onSlideComplete != null) {
      controller.success(expanded: true, highlighted: false);

      try {
        // 执行业务逻辑
        await widget.onSlideComplete!();

        // 成功：显示成功状态

        await Future.delayed(Duration(seconds: widget.successDuration));
        controller.reset();
      } catch (e) {
        // 失败：显示失败状态
        controller.failure(expanded: true, highlighted: false);
        await Future.delayed(Duration(seconds: widget.successDuration));
        controller.reset();
      }
      return;
    }

    // 默认模式：模拟加载
    controller.loading(expanded: true);
    await Future.delayed(Duration(seconds: widget.loadingDuration));
    controller.success(expanded: true, highlighted: false);
    await Future.delayed(Duration(seconds: widget.successDuration));
    controller.reset();
  }



  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) {
      return _buildDisabledSlider();
    }
    return _buildEnabledSlider();
  }

  /// 构建启用状态的滑块
  Widget _buildEnabledSlider() {
    final borderRadius = 999.0;

    return ActionSlider.standard(
      controller: _controller,
      sliderBehavior: SliderBehavior.stretch,
      width: widget.width ?? double.infinity,
      height: widget.height,
      toggleWidth: widget.toggleWidth,
      iconAlignment: Alignment.centerRight,
      borderWidth: widget.borderWidth,
      style:const SliderStyle(toggleColor:Colors.transparent) ,
      customOuterBackgroundBuilder: (context, state, child) {
        return Container(
          child: child,
        );
      },
      customBackgroundBuilder: (context, state, child) {
        final backgroundColor =
            widget.enabledBackgroundColor ?? context.cvColors().textWarning;

        return Container(
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(borderRadius),
          ),
          child: Stack(
            children: [
              Center(
                child: Text(
                  widget.text??context.l10n().msx_pay_button_slide_payment,
                  style: context.font16().copyWith(
                    color: widget.enabledTextColor ??
                        context.cvColors().bgFirst,
                    fontSize: widget.fontSize,
                    fontWeight: widget.fontWeight,
                    height: 1.5,
                  ),
                ),
              ),
              Positioned(
                  right: 0,
                  top: 0,
                  bottom: 0,
                  child: Lottie.asset(
                      repeat: true,
                      MsximageAsset.assetJsonMsxJupaySliderArrow
                  ),
                )
            ],
          ),
        );
      },
      icon: Padding(
        padding: const EdgeInsets.only(left: 2.0,top: 2.0,bottom: 2.0),
        child: Container(
          width: widget.toggleWidth,
          height: widget.toggleWidth,
          decoration: BoxDecoration(
            color: widget.enabledToggleColor ?? context.cvColors().white,
            borderRadius: BorderRadius.circular(borderRadius),
          ),
          child: Center(
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxJucardJcRightArrowIcon, noDark: true,),
                height: widget.iconSize,
                width: widget.iconSize,
                  colorFilter: ColorFilter.mode(
                      context.cvColors().black, BlendMode.srcATop)
              )),
        ),
      ),
      loadingIcon: Align(
        alignment: Alignment.center,
        child: Container(
          width: widget.toggleWidth,
          height: widget.toggleWidth,
          decoration: BoxDecoration(
            color: widget.enabledToggleColor ?? context.cvColors().textFirst,
            borderRadius: BorderRadius.circular(borderRadius),
          ),
          child: Center(
            child: SizedBox(
              width: widget.iconSize,
              height: widget.iconSize,
              child: CircularProgressIndicator(
                strokeWidth: 3.0,
                color: context.cvColors().bgFirst,
              ),
            ),
          ),
        ),
      ),
      successIcon: Padding(
        padding: const EdgeInsets.only(right: 2.0),
        child: Align(
          alignment: Alignment.centerRight,
          child: Container(
            width: widget.toggleWidth,
            height: widget.toggleWidth,
            decoration: BoxDecoration(
              color: widget.enabledToggleColor ?? context.cvColors().white,
              borderRadius: BorderRadius.circular(borderRadius),
            ),
            child: Center(
              child: Lottie.asset(
                  repeat: false,
                  MsximageAsset.assetJsonMsxJupaySliderButtonSuccess
              ),
            ),
          ),
        ),
      ),
      action: _handleSlideComplete,
    );
  }

  /// 构建禁用状态的滑块
  Widget _buildDisabledSlider() {
    final borderRadius =999.0;
    final backgroundColor =
        widget.disabledBackgroundColor ?? context.cvColors().bgSecond;
    return IgnorePointer(
      child: ActionSlider.standard(
        sliderBehavior: SliderBehavior.stretch,
        width: widget.width,
        height: widget.height,
        toggleWidth: widget.toggleWidth,
        borderWidth: widget.borderWidth,
        customOuterBackgroundBuilder: (context, state, child) {
          return Container(
            decoration: BoxDecoration(
              border: widget.borderWidth > 0
                  ? Border.all(
                color: widget.disabledBorderColor ??
                    context.cvColors().borderSubtle,
                width: widget.borderWidth,
              )
                  : null,
              borderRadius: BorderRadius.circular(borderRadius),
            ),
            child: child,
          );
        },
        customBackgroundBuilder: (context, state, child) {
          // final progress = state.position;

          return Container(
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: BorderRadius.circular(borderRadius),
            ),
            child: Stack(
              children: [
                Center(
                  child: Text(
                    widget.text??context.l10n().msx_pay_button_slide_payment,
                    style: context.font16().copyWith(
                      color: widget.disabledTextColor ??
                          context.cvColors().textThird,
                      fontSize: widget.fontSize,
                      fontWeight: widget.fontWeight,
                      height: 1.5,
                    ),
                  ),
                )
              ],
            ),
          );
        },
        style: SliderStyle(
          backgroundColor: backgroundColor,
          toggleColor:backgroundColor,
          borderRadius: BorderRadius.circular(borderRadius),
          toggleBorderRadius: BorderRadius.circular(borderRadius),
          boxShadow: const [],
        ),
        icon: Padding(
          padding: const EdgeInsets.only(left:2.0),
          child: Container(
            width: widget.toggleWidth,
            height: widget.toggleWidth,
            decoration: BoxDecoration(
              color: widget.disabledToggleColor ?? context.cvColors().bgDisable,
              borderRadius: BorderRadius.circular(borderRadius),
            ),
            child: Center(
                child: SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxJucardJcRightArrowIcon, noDark: true),
                    height: widget.iconSize,
                    width: widget.iconSize,
                    colorFilter: ColorFilter.mode(
                        context.cvColors().bgFirst, BlendMode.srcATop)
                )),
          ),
        ),
      ),
    );
  }
}
