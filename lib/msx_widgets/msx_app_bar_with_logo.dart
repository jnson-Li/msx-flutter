import 'dart:io';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:collection/collection.dart';
import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_round_img_utils.dart';
import 'package:msx/generated/jc_assets.dart';

typedef BoolCallback = bool Function();

typedef VoidCallbackType<T> = void Function(T t);

class MSXJCAppBarWithLogo extends StatelessWidget implements PreferredSizeWidget {
  final String? title;
  final Widget? titleWidget;
  final List<Widget>? actions;
  final bool backIconShow;
  final Color? backgroundColor;
  final bool? isDark;
  final bool? noDark; //没有暗黑模式
  final PreferredSizeWidget? bottom;
  final BoolCallback? onWillPop;
  final bool? spaceBar;
  final Color? spaceBarBackgroupColor;
  final bool? titleLeft;
  final double? titleWidth;
  final String? logoImg;
  final String? logoTitle;

  final bool isBackText; //返回键是文字吗
  const MSXJCAppBarWithLogo(
      {super.key,
      this.title,
      this.titleWidget,
      this.onWillPop,
      this.actions,
      this.bottom,
      this.backgroundColor,
      this.isDark,
      this.noDark = false,
      this.backIconShow = true,
      this.spaceBar = true,
      this.isBackText = false,
      this.spaceBarBackgroupColor = Colors.transparent,
      this.titleLeft = false,
      this.titleWidth,
        this.logoImg,
        this.logoTitle,
      });

  @override
  Widget build(BuildContext context) {
    Widget? actionWidget;
    if (actions != null && actions!.isNotEmpty) {
      actionWidget = getActionWidget(actions!);
    }
    if (bottom != null) {
      return Column(
        children: <Widget>[customBar(context, actionWidget, isDark), bottom!],
      );
    } else {
      return customBar(context, actionWidget, isDark);
    }
  }

  @override
  Size get preferredSize {
    var bottomHeight = 0.0;
    if (bottom != null) {
      bottomHeight += bottom!.preferredSize.height;
    }
    return Size.fromHeight((Platform.isAndroid ? 50.0 : 44.0) + bottomHeight);
  }

  Widget customBar(BuildContext context, Widget? actionWidget, bool? isDark) {
    var resultDark = isDark ?? MSXAppInfoManager().appInfo?.themeMode == 'dark';
    return Semantics(
      container: true,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: resultDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        child: Material(
          color: backgroundColor ?? context.cvColors().bgFirst,
          child: Semantics(
            explicitChildNodes: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                spaceBar!
                    ? Container(
                        padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
                        color: spaceBarBackgroupColor,
                      )
                    : Container(),
                SizedBox(
                  height: Platform.isAndroid ? 50.0 : 44.0,
                  child: Stack(
                    alignment: AlignmentDirectional.centerStart,
                    children: getChildrenList(context, backIconShow, actionWidget, isDark),
                  ),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }

  //获取整体appBar的元素列表
  List<Widget> getChildrenList(BuildContext context, bool backIconShow, Widget? actionWidget, bool? isDark) {
    var resultDark = isDark ?? MSXAppInfoManager().appInfo?.themeMode == 'dark';
    var widgetList = <Widget>[];
    if (titleWidget != null) {
      widgetList.add(Container(
        padding: titleLeft ?? true ? EdgeInsets.only(left: 40, top: 4) : EdgeInsets.zero,
        alignment: titleLeft ?? true ? Alignment.centerLeft : Alignment.center,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: titleWidth ?? kJCScreenUtil.screenWidth - 220),
          child: titleWidget,
        ),
      ));
      // widgetList.add(ConstrainedBox(
      //   constraints: BoxConstraints(maxWidth: kJCScreenUtil.screenWidth - 220),
      //   child: Center(
      //     child: titleWidget,
      //   ),
      // ));
    }
    if (title.isNotNullOrEmpty) {
      widgetList.add(Center(
        child: appBarTitle(context: context, title: title ?? "", isDark: isDark, noDark: noDark),
      ));
    }
    if (actionWidget != null) {
      widgetList.add(actionWidget);
    }

    if(logoImg!=null || logoTitle!=null){
      widgetList.add(Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          MSXRoundedNetworkImage(
            context: context,
            imageUrl: logoImg,
            width: 24,
            height: 24,
          ),
          const SizedBox(width: 5,),
          appBarTitle(
              context: context,
              title: logoTitle ?? "",
              isDark: isDark,
              noDark: noDark)
        ],
      ),);
    }


    if (backIconShow) {
      widgetList.add(InkWell(
        onTap: () {
          final canPop = onWillPop?.call() ?? true;
          if (canPop) {
            context.popHybrid();
          }
        },
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: MSXUIConstants.px_20, vertical: 12),
          child: isBackText
              ? Text(
                  context.l10n().back,
                  style: context.font16().copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                )
              : SvgPicture.asset(
                  MsximageAsset.assetSvgMsxIconsIconBack,
                  colorFilter: ColorFilter.mode(context.cvColors().iconFillColor, BlendMode.srcATop),
                  width: MSXUIConstants.px_20,
                  height: MSXUIConstants.px_20,
                ),
        ),
      ));
    }

    return widgetList;
  }

  //获取右侧action布局元素
  Widget getActionWidget(List<Widget> actionsList) {
    var widgetList = <Widget>[];
    actionsList.forEachIndexed((index, element) {
      widgetList.add(element);
    });
    return Positioned(
      right: 16,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        mainAxisSize: MainAxisSize.min,
        children: widgetList,
      ),
    );
  }
}

Widget appBarTitle(
    {required BuildContext context, required String title, TextStyle? style, bool? isDark, bool? noDark}) {
  isDark ??= MSXAppInfoManager().appInfo?.themeMode == "dark";

  return ConstrainedBox(
    constraints: BoxConstraints(maxWidth: kJCScreenUtil.screenWidth - 220),
    child: AutoSizeText(
      title,
      overflow: TextOverflow.ellipsis,
      softWrap: false,
      maxLines: 2,
      textAlign: TextAlign.center,
      style: style ??
          context.h1().copyWith(
              fontSize: 18,
              fontWeight: MSXUIConstants.fontWeight700,
              color: isDark == true
                  ? const Color(0xFFFFFFFF)
                  : noDark == true
                      ? context.cvColors().textIconStaticPrimaryBlack
                      : context.cvColors().textFirst),
    ),
  );
}
