import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:flutter_svg/svg.dart';

/// 搜索框组件
class MSXWeb3SearchBoxWidget extends StatefulWidget {
  final double? height; // 高度
  final double? width; // 宽度
  final String? hintText; // 输入提示
  final ValueChanged<String>? onEditingComplete; // 编辑完成的事件回调
  final ValueChanged<String>? onCleanComplete; // 清除输入框事件回调
  final ValueChanged<String>? onChange; // 输入框事件编辑回调
  final TextEditingController? controller;
  final Color? inputBgColor; //输入框的背景色

  const MSXWeb3SearchBoxWidget(
      {Key? key,
      this.height,
      this.width,
      this.hintText,
      this.onEditingComplete,
      this.onCleanComplete,
      this.onChange,
      this.controller,
      this.inputBgColor})
      : super(key: key);

  @override
  State<MSXWeb3SearchBoxWidget> createState() => MSX_SearchWidgetState();
}

class MSX_SearchWidgetState extends State<MSXWeb3SearchBoxWidget> {
  var controller = TextEditingController();
  bool isEditing = false;

  @override
  void initState() {
    super.initState();
    if (widget.controller != null) {
      controller = widget.controller!;
    }
    controller.addListener(onEditing);
  }

  void onEditing() {
    // 如果文本编辑器的值为空，则不是编辑状态
    if (controller.text.isEmpty) {
      setState(() {
        isEditing = false;
      });
    } else {
      // 否则就是编辑状态
      setState(() {
        isEditing = true;
      });
    }
  }

  /// 清除查询关键词
  clearKeywords() {
    controller.text = "";
    widget.onCleanComplete?.call("");
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: widget.height ?? 36.0,
      alignment: Alignment.center,
      padding: const EdgeInsets.only(left: 10, right: 10),
      decoration: BoxDecoration(
          color: widget.inputBgColor ?? context.cvColors().bgSecond,
          borderRadius: BorderRadius.circular(20)),
      child: TextField(
        textInputAction: TextInputAction.search,
        controller: controller,
        style: context.font16(),
        autocorrect: false,
        decoration: InputDecoration(
          hintText: widget.hintText ?? "请输入搜索词",
          hintStyle:
              context.font16().copyWith(color: context.cvColors().textThird),
          border: InputBorder.none,
          isCollapsed: true,
          contentPadding: const EdgeInsets.only(top: 2),
          suffixIconConstraints: const BoxConstraints(maxHeight: 16),
          prefixIconConstraints: const BoxConstraints(maxHeight: 16),
          //左边放大镜图标: Padding(
          prefixIcon: Container(
            margin: const EdgeInsets.only(right: 8, left: 6),
            child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxIconsIconSearch, noDark: true),
                width: 16,
                height: 16,
                colorFilter: ColorFilter.mode(
                    context.cvColors().textFirst, BlendMode.srcATop)),
          ),
          //右边清除内容图标
          suffixIcon: isEditing
              ? InkWell(
                  onTap: clearKeywords,
                  child: SvgPicture.asset(
                      context.asset(MsximageAsset.assetSvgMsxIconsSearchCleanIcon),
                      width: 16,
                      height: 16,
                      colorFilter: ColorFilter.mode(
                          context.cvColors().textFirst, BlendMode.srcATop)),
                )
              : const SizedBox(),
        ),
        //搜索完成点击
        onEditingComplete: () {
          widget.onEditingComplete?.call(controller.text);
        },
        onChanged: (value) {
          widget.onChange?.call(controller.text);
        },
      ),
    );
  }
}
