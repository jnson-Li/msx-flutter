import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_web3_entry_button.dart';
import 'package:flutter_svg/svg.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_context_extension.dart';


import 'package:msx/msx_untils/msx_mmkv_prefrence.dart';
import 'package:msx/msx_home/msx_widget/msx_home_icon_lable.dart';
import 'package:msx/generated/jc_assets.dart';

class MSX_ActionItem {
  final VoidCallback? onTap;
  final String path;
  final double size;
  final bool isShowDot;
  final bool isNew;
  final bool isIm;
  final Color? iconColor;

  const MSX_ActionItem(
      {required this.onTap,
      required this.path,
      required this.size,
      this.isShowDot = false,
      this.isNew = false,
      this.isIm = false,
      this.iconColor});
}

class MSXHomeBar extends StatefulWidget implements PreferredSizeWidget {
  const MSXHomeBar(
      {super.key,
      this.unreadNoticeNum,
      this.imUnreadImNum,
      this.onUser,
      this.onSearch,
      this.onScan,
      this.onHelp,
      this.onChat,
      this.onNotice});

  /// 扫描
  final VoidCallback? onScan;

  /// 客服
  final VoidCallback? onHelp;

  /// 聊天室
  final VoidCallback? onChat;

  /// 通知
  final VoidCallback? onNotice;

  /// 未读站内信条数
  final int? unreadNoticeNum;

  /// im 消息未读数量
  final int? imUnreadImNum;

  /// 用户中心
  final VoidCallback? onUser;

  /// 搜索
  final VoidCallback? onSearch;

  @override
  State<MSXHomeBar> createState() => MSXHomeBarState();

  @override
  Size get preferredSize {
    return Size.fromHeight(Platform.isAndroid ? 50.0 + 44.0 : 44.0 + 44.0);
  }
}

class MSXHomeBarState extends State<MSXHomeBar> {
  MSXMMKVPreferences _mmkv = kGlobalRef.read(mmkvPreferenceProvider);

  @override
  Widget build(BuildContext context) {
    final trailingItems = [
      MSX_ActionItem(
          onTap: widget.onScan,
          path: MsximageAsset.assetSvgMsxHomeScan,
          size: 20,
          iconColor: context.cvColors().iconFillColor),
      MSX_ActionItem(
          onTap: widget.onChat,
          path: MsximageAsset.assetSvgMsxHomeChat,
          size: 20,
          isIm: true,
          isNew: true,
          iconColor: context.cvColors().iconFillColor),
      MSX_ActionItem(
          onTap: widget.onNotice,
          path: MsximageAsset.assetSvgMsxHomeNotice,
          size: 20,
          isShowDot: (widget.unreadNoticeNum ?? 0) > 0,
          iconColor: context.cvColors().iconFillColor),
    ];

    final trailingWidgets =
        trailingItems.map((e) => _inkWell(context, item: e)).toList();

    var isDark = MSXAppInfoManager().appInfo?.themeMode == 'dark';
    return Semantics(
      container: true,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: isDark
            ? MSXJCThemeData.overlayStyleDark
            : MSXJCThemeData.overlayStyleLight,
        child: Material(
          color: context.cvColors().bgFirst,
          child: Semantics(
            explicitChildNodes: true,
            child: Column(
              children: [
                Container(
                  padding:
                      EdgeInsets.only(top: MediaQuery.of(context).padding.top),
                ),
                const MSXWeb3SwitchButton(fromWeb3: false),
                SizedBox(
                  height: Platform.isAndroid ? 50.0 : 44.0,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 20, right: 10),
                    child: Row(
                      children: [
                        InkWell(
                          onTap: widget.onUser,
                          child: SvgPicture.asset(
                            context.asset(MsximageAsset.assetSvgMsxHomeUser, noDark: true),
                            width: 32,
                            height: 32,
                          ),
                        ),
                        _buildSearchView(context),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: trailingWidgets,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _inkWell(BuildContext context,
      {required MSX_ActionItem item,
      EdgeInsets padding = const EdgeInsets.all(10.0)}) {
    final isNewFlag =
        _mmkv.getBool("${item.path}_isNewFlag") ?? true && item.isNew;
    return InkWell(
      onTap: () {
        item.onTap?.call();
        _mmkv.setBoolSync("${item.path}_isNewFlag", false);
      },
      child: Padding(
        padding: padding,
        child: Stack(
          clipBehavior: Clip.none, // 允许子组件溢出
          children: [
            SvgPicture.asset(
              context.asset(item.path, noDark: true),
              width: item.size,
              height: item.size,
              colorFilter:
                  ColorFilter.mode(item.iconColor ?? context.cvColors().textDisable, BlendMode.srcATop),
            ),
            Positioned(
              top: 0,
              right: 0,
              child: Offstage(
                offstage: !item.isShowDot,
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: context.cvColors().red,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ),
            Offstage(
              offstage: !(item.isIm && ((widget.imUnreadImNum ?? 0) > 0)),
              child: MSXHomeIconLable(
                unreadNum: widget.imUnreadImNum,
                hasBorder: true,
                textPaddingTop: 2,
                offsetFunc: (width, height) {
                  return Offset(20 - width / 2, -height / 2);
                },
              ),
            ),
            Positioned(
              top: -6,
              right: -12,
              child: Offstage(
                offstage: !isNewFlag,
                child: SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxHomeBarNewLabel, noDark: true),
                  width: 25,
                  height: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchView(
      BuildContext context,
      ) {
    return Expanded(
      child: InkWell(
        onTap: widget.onSearch,
        child: Container(
          decoration: BoxDecoration(
              borderRadius: const BorderRadius.all(
                Radius.circular(MSXUIConstants.px_16),
              ),
              color: context.cvColors().bgSecond),
          height: MSXUIConstants.px_32,
          margin: const EdgeInsets.only(left: MSXUIConstants.px_16, right: MSXUIConstants.px_20),
          padding: const EdgeInsets.only(left: MSXUIConstants.px_15),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            // mainAxisAlignment: MainAxisAlignment.start,
            children: [
              SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxHomeSearch, noDark: true),
                height: 16,
                colorFilter: ColorFilter.mode(context.cvColors().textDisable, BlendMode.srcATop),
              ),
              const SizedBox(
                width: MSXUIConstants.px_8,
              ),
              Expanded(
                  child: Text(
                    context.l10n().wallet_search_market,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: context.cvColors().textDisable,
                      fontSize: MSXUIConstants.textSize14,
                    ),
                  )),
            ],
          ),
        ),
      ),
    );
  }
}
