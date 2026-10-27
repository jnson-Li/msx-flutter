import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:flutter_svg/flutter_svg.dart';

class MSXCommonDialogHeaderWidget extends StatelessWidget {
  /// 标题
  final String title;

  /// 是否显示关闭按钮,如果不显示，则上面有一个可下拉的条
  final bool isShowCloseBtn;
  final bool titleOnLeft;

  /// 关闭按钮回调
  final VoidCallback? closeBtnCallBack;

  /// 拓展按钮回调
  final VoidCallback? extantionCallBack;

  const MSXCommonDialogHeaderWidget({
    Key? key,
    this.title = '',
    this.isShowCloseBtn = false,
    this.titleOnLeft = true,
    this.closeBtnCallBack,
    this.extantionCallBack,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return isShowCloseBtn ? _buildDialogHeaderStyle2(context) : _buildDialogHeaderStyle1(context);
  }

  /// 不带关闭按钮的样式
  Widget _buildDialogHeaderStyle1(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const SizedBox(
          height: MSXUIConstants.px_8,
        ),
        Container(
          decoration: BoxDecoration(
            color: context.cvColors().divideSecondLine,
            borderRadius: const BorderRadius.all(Radius.circular(MSXUIConstants.px_2)),
          ),
          height: MSXUIConstants.px_4,
          width: MSXUIConstants.px_33,
        ),
        const SizedBox(
          height: MSXUIConstants.px_3,
        ),
        Visibility(
            visible: title.isNotEmpty,
            child: titleOnLeft
                ? Container(
                    height: 40,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          title,
                          style: context.cvColors().textFirst.s18W600,
                        ),
                        const SizedBox(
                          width: 4,
                        ),
                        Visibility(
                            visible: extantionCallBack != null,
                            child: InkWell(
                              onTap: () {
                                extantionCallBack?.call();
                              },
                              child: SvgPicture.asset(
                                  context.asset(MsximageAsset.assetSvgMsxCopyTpslInfo, noDark: true),
                                  width: 18,
                                  height: 18,
                                  colorFilter: ColorFilter.mode(
                                    context.cvColors().textFirst,
                                    BlendMode.srcATop,
                                  )),
                            )),
                        const Spacer(),
                      ],
                    ),
                  )
                : Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          title,
                          style: context.cvColors().textFirst.s18W600,
                        ),
                        const SizedBox(
                          width: 4,
                        ),
                        Visibility(
                            visible: extantionCallBack != null,
                            child: InkWell(
                              onTap: () {
                                extantionCallBack?.call();
                              },
                              child: SvgPicture.asset(
                                  context.asset(MsximageAsset.assetSvgMsxCopyTpslInfo, noDark: true),
                                  width: 18,
                                  height: 18,
                                  colorFilter: ColorFilter.mode(
                                    context.cvColors().textFirst,
                                    BlendMode.srcATop,
                                  )),
                            )),
                      ],
                    ),
                  )),
      ],
    );
  }

  /// 带关闭按钮的样式
  Widget _buildDialogHeaderStyle2(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 24, 0, 16),
      child: Stack(
        children: [
          titleOnLeft
              ? Row(
                  children: [
                    const SizedBox(
                      width: 16,
                    ),
                    Text(
                      title,
                      style: context.cvColors().textFirst.s18W600,
                    ),
                    const Spacer(),
                  ],
                )
              : Center(
                  child: Text(
                    title,
                    style: context.cvColors().textFirst.s18W600,
                  ),
                ),
          Align(
            alignment: Alignment.centerRight,
            child: InkWell(
              onTap: () {
                if (closeBtnCallBack != null) {
                  closeBtnCallBack?.call();
                } else {
                  Navigator.pop(context);
                }
              },
              child: Padding(
                padding: const EdgeInsets.fromLTRB(MSXUIConstants.px_10, 0, 0, 0),
                child: SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxIconsColoseIcon, noDark: true),
                  width: MSXUIConstants.px_24,
                  height: MSXUIConstants.px_24,
                  colorFilter: ColorFilter.mode(context.cvColors().textFirst, BlendMode.srcIn),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
