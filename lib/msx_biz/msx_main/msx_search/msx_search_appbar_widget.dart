import 'package:flutter/material.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:flutter_svg/svg.dart';
import 'package:msx/msx_common/msx_context_extension.dart';

class MSXSearchAppbar extends StatefulWidget {
  final ValueChanged<String> onChanged;

  const MSXSearchAppbar({
    super.key,
    required this.controller,
    required this.onCancelTap,
    required this.onChanged,
    this.hintText,
    this.cancelColor,
    this.bgColor,
    this.height = 36,
    required this.needCancel,
  });

  final TextEditingController controller;
  final VoidCallback onCancelTap;
  final String? hintText;
  final Color? cancelColor;
  final Color? bgColor;
  final bool needCancel;
  final double height;

  @override
  State<MSXSearchAppbar> createState() => MSXSearchAppbarState();
}

class MSXSearchAppbarState extends State<MSXSearchAppbar> {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: widget.height,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: ShapeDecoration(
              color: widget.bgColor ?? context.cvColors().bgInput,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(widget.height / 2),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                    child: TextField(
                  textInputAction: TextInputAction.search,
                  onChanged: widget.onChanged,
                  style: context.cvColors().textFirst.s14W400,
                  strutStyle: const StrutStyle(
                    forceStrutHeight: true,
                  ),
                  decoration: InputDecoration(
                    contentPadding: const EdgeInsets.only(top: 0, bottom: 0),
                    suffixIcon: widget.controller.text.isEmpty
                        ? const SizedBox(
                            width: 0,
                            height: 0,
                          )
                        : Padding(
                            padding: const EdgeInsets.only(
                              left: 16.0,
                            ),
                            child: InkWell(
                              child: Image.asset(
                                context.asset(
                                    MsximageAsset.assetWebpMsxIconsSearchCleanIcon),
                                width: 16,
                                height: 16,
                              ),
                              onTap: () {
                                widget.controller.clear();
                                widget.onChanged("");
                              },
                            ),
                          ),
                    suffixIconConstraints: const BoxConstraints(maxHeight: 20),
                    prefixIconConstraints: const BoxConstraints(maxHeight: 20),
                    prefixIcon: Container(
                      margin: const EdgeInsets.only(right: 8),
                      child: SvgPicture.asset(
                        'assets/images/icon/search_default_search.svg',
                        width: 20,
                        height: 20,
                        colorFilter: ColorFilter.mode(
                          context.cvColors().textThird,
                          BlendMode.srcATop,
                        ),
                      ),
                    ),
                    hintText: widget.hintText == null
                        ? context.l10n().input_coin_symbol
                        : widget.hintText!,
                    hintStyle: context.cvColors().textThird.s14W400,
                    border: const OutlineInputBorder(
                      borderSide: BorderSide(
                        color: Colors.transparent,
                      ),
                    ),
                    enabledBorder: const OutlineInputBorder(
                      borderSide: BorderSide(
                        color: Colors.transparent,
                      ),
                    ),
                    disabledBorder: const OutlineInputBorder(
                      borderSide: BorderSide(
                        color: Colors.transparent,
                      ),
                    ),
                    focusedBorder: const OutlineInputBorder(
                      borderSide: BorderSide(
                        color: Colors.transparent,
                      ),
                    ),
                    // border: InputBorder.none,
                    // enabledBorder: InputBorder.none,
                    // focusedBorder: InputBorder.none,
                    // disabledBorder: InputBorder.none,
                    // counterText: ""
                  ),
                  controller: widget.controller,
                )),
              ],
            ),
          ),
        ),
        widget.needCancel
            ? const SizedBox(
                width: 12,
              )
            : const SizedBox(),
        widget.needCancel
            ? InkWell(
                child: Text(
                  context.l10n().cancel,
                  style: (widget.cancelColor ?? context.cvColors().textThird).s14W400,
                ),
                onTap: () {
                  widget.controller.clear();
                  widget.onCancelTap();
                },
              )
            : const SizedBox()
      ],
    );
  }
}
