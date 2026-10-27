import 'dart:math';

import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_model/msx_home_model.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:flutter_svg/flutter_svg.dart';

typedef MSXVajraSelectedCallback = void Function(
    MSXHomeVajraWidgetModel vajra, MSXEditVajraState state);

class MSXHomeVajraWidgetModel {
  /// icon
  String? icon;

  int? id;

  /// 是否需要登录（0：否 1：是）
  int? isNeedLogin;

  /// 链接
  String? link;

  /// 标题
  String? name;

  int? isCustomize;

  /// 标签 0:无，1:hot，2:new
  late int label;

  MSXHomeVajraWidgetModel(
      {this.icon,
      this.id,
      this.isNeedLogin,
      this.link,
      this.name,
      this.label = 0});

  MSXHomeVajraWidgetModel.fromVajra(MSXHomeVajraModel vajra) {
    final isDark = MSXAppInfoManager().appInfo?.themeMode == 'dark';
    final preferredIcon = isDark ? vajra.nightIcon : vajra.dayIcon;
    final fallbackIcon = isDark ? vajra.dayIcon : vajra.nightIcon;
    icon = preferredIcon?.trim().isNotEmpty == true ? preferredIcon : fallbackIcon;
    id = vajra.id;
    isNeedLogin = vajra.isNeedLogin;
    link = vajra.link;
    name = vajra.nameContent;
    isCustomize = vajra.isCustomize;
    label = vajra.label ?? 0;
  }
}

enum MSXHomeVajraWidgetShowType {
  /// 首页展示
  show,

  /// 编辑展示
  edit,

  /// 编辑 加
  editingPlus,

  /// 编辑 减
  editingMinus,
}

class MSXHomeVajraWidget extends StatelessWidget {
  const MSXHomeVajraWidget(
      {super.key,
      this.items,
      this.type = MSXHomeVajraWidgetShowType.show,
      this.customItems,
      this.onSelected});

  final List<MSXHomeVajraWidgetModel>? items;

  final MSXHomeVajraWidgetShowType type;

  final List<MSXHomeVajraWidgetModel>? customItems;

  final MSXVajraSelectedCallback? onSelected;

  @override
  Widget build(BuildContext context) {
    const horizontal = 5.0;
    const crossAxisCount = 4;
    const mainAxisSpacing = 12.0;
    final itemHeight = type == MSXHomeVajraWidgetShowType.show ? 72.0 : 72.0;
    final itemWidth = type == MSXHomeVajraWidgetShowType.show ? 74.0 : 74.0;
    final crossAxisSpacing = (MediaQuery.of(context).size.width -
            horizontal * 2 -
            itemWidth * crossAxisCount) /
        (crossAxisCount - 1);
    // final crossAxisSpacing = 4.0;
    return GridView.builder(
      shrinkWrap: true,
      itemCount: items?.length ?? 5,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: horizontal, vertical: 10),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        mainAxisSpacing: mainAxisSpacing,
        crossAxisSpacing: max(0, crossAxisSpacing),
        childAspectRatio: itemWidth / itemHeight,
      ),
      itemBuilder: (context, index) {
        if (items != null && items!.length > index) {
          final item = items![index];
          var state = MSXEditVajraState.show;
          switch (type) {
            case MSXHomeVajraWidgetShowType.show:
              state = MSXEditVajraState.show;
              break;
            case MSXHomeVajraWidgetShowType.edit:
              state = MSXEditVajraState.editShow;
              break;
            case MSXHomeVajraWidgetShowType.editingPlus:
              if (customItems?.length == 9) {
                state = MSXEditVajraState.edit;
              } else {
                final index =
                    customItems?.indexWhere((element) => element.id == item.id);
                if (index == -1) {
                  state = MSXEditVajraState.editPlus;
                } else {
                  state = MSXEditVajraState.edit;
                }
              }
              break;
            case MSXHomeVajraWidgetShowType.editingMinus:
              if (item.id == null) {
                state = MSXEditVajraState.empty;
              } else if (item.isCustomize == 0) {
                state = MSXEditVajraState.editMinusUnable;
              } else {
                state = MSXEditVajraState.editMinus;
              }
              break;
          }
          if (item.link == 'vajra/reset') {
            state = MSXEditVajraState.edit;
          }
          return MSXVajraItemWidget(
            item: item,
            maxWidth: itemWidth + crossAxisSpacing / 2,
            state: state,
            onSelected: onSelected,
          );
        } else {
          return MSX_VajraItemShimmerWidget(
              state: type == MSXHomeVajraWidgetShowType.show
                  ? MSXEditVajraState.show
                  : MSXEditVajraState.editShow);
        }
      },
    );
  }
}

enum MSXEditVajraState {
  /// 普通展示
  show,

  /// 编辑展示
  editShow,

  /// 编辑
  edit,

  /// 空数据
  empty,

  /// 编辑 加
  editPlus,

  /// 编辑 减
  editMinus,

  /// 编辑 减 不允许点击
  editMinusUnable,
}

class MSXVajraItemWidget extends StatelessWidget {
  const MSXVajraItemWidget(
      {super.key, required this.item,
      required this.maxWidth,
      this.state = MSXEditVajraState.show,
      this.onSelected});

  final MSXHomeVajraWidgetModel item;

  final double maxWidth;

  final MSXEditVajraState state;

  final MSXVajraSelectedCallback? onSelected;

  @override
  Widget build(BuildContext context) {
    final isMore = item.link == 'vajra/more';
    final isReset = item.link == 'vajra/reset';

    var hidePlusMinus = true;
    var isPlus = false;
    switch (state) {
      case MSXEditVajraState.show:
      case MSXEditVajraState.editShow:
      case MSXEditVajraState.edit:
      case MSXEditVajraState.empty:
        hidePlusMinus = true;
        break;
      case MSXEditVajraState.editPlus:
        hidePlusMinus = false;
        isPlus = true;
        break;
      case MSXEditVajraState.editMinus:
      case MSXEditVajraState.editMinusUnable:
        hidePlusMinus = false;
        isPlus = false;
        break;
    }

    return InkWell(
      onTap: () => onSelected?.call(item, state),
      child: Stack(
        alignment: AlignmentDirectional.center,
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: state == MSXEditVajraState.show ? 0 : 5,
            child: Container(
                padding: EdgeInsets.zero,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: (state == MSXEditVajraState.empty || isReset) ? 48 : 44,
                      height: (state == MSXEditVajraState.empty || isReset) ? 48 : 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: state == MSXEditVajraState.empty
                            ? context.cvColors().bgSecond
                            : Colors.transparent,
                        borderRadius: const BorderRadius.all(Radius.circular(12)),
                        border: state == MSXEditVajraState.empty
                            ? Border.all(color: context.cvColors().buttonBorder, width: 1)
                            : null,
                      ),
                      child: isMore
                          ? SvgPicture.asset(
                              context.asset(MsximageAsset.assetSvgMsxHomeVajraMore),
                              width: 44,
                              height: 44,
                            )
                          : isReset
                              ? SvgPicture.asset(
                                  context.asset(MsximageAsset.assetSvgMsxHomeReset, noDark: true),
                                  width: 44,
                                  height: 44,
                                  colorFilter: ColorFilter.mode(
                                      context.cvColors().textFirst, BlendMode.srcATop),
                                )
                              : Container(
                                  alignment: Alignment.center,
                                  height: 44,
                                  child: MSXJCNetWorkImage(
                                    item.icon ?? '',
                                    fit: BoxFit.fitHeight,
                                    placeholderWidget: state == MSXEditVajraState.empty
                                        ? Container()
                                          : SvgPicture.asset(
                                              context.asset(
                                              MsximageAsset.assetSvgMsxHomeVajraPlaceholder,
                                            ),
                                            width: 44,
                                            height: 44,
                                            // 网络图标失败时使用高对比度占位图，确保日间和夜间主题都可见。
                                            colorFilter: ColorFilter.mode(
                                              Theme.of(context).brightness == Brightness.dark
                                                  ? Colors.white
                                                  : Colors.black,
                                              BlendMode.srcIn,
                                            ),
                                          ),
                                  ),
                                ),
                    ),
                  ],
                )),
          ),
          Positioned(
            top: 0,
            right: 5,
            child: Offstage(
              offstage:
                  (state != MSXEditVajraState.show && state != MSXEditVajraState.editShow) ||
                      item.label == 0,
              child: SvgPicture.asset(
                context.asset(
                    item.label == 1
                        ? MsximageAsset.assetSvgMsxHomeVajraLabelHot
                        : MsximageAsset.assetSvgMsxHomeVajraLabelNew,
                    noDark: true),
                width: 26,
                height: 12,
              ),
            ),
          ),
          Positioned(
            top: 49,
            child: SizedBox(
              width: maxWidth,
              child: Text(
                item.name ?? '',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: context.cvColors().textSecond.s12W400,
              ),
            ),
          ),
          // OverflowBox(
          //   alignment: Alignment.bottomCenter,
          //   maxWidth: maxWidth,
          //   child: FittedBox(
          //     fit: BoxFit.scaleDown,
          //     child: Text(
          //       item.name ?? '',
          //       maxLines: 1,
          //       style: context.cvColors().textSecond.s12W400,
          //     ),
          //   ),
          // ),
          Positioned(
            top: 0,
            right: 17.5 - 6,
            child: Offstage(
              offstage: hidePlusMinus,
              child: Opacity(
                opacity: state == MSXEditVajraState.editMinusUnable ? 0.5 : 1,
                child: SvgPicture.asset(
                  context.asset(isPlus ? MsximageAsset.assetSvgMsxHomePlus : MsximageAsset.assetSvgMsxHomeMinus,
                      noDark: true),
                  width: 16,
                  height: 16,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class MSX_VajraItemShimmerWidget extends StatelessWidget {
  const MSX_VajraItemShimmerWidget({super.key, this.state = MSXEditVajraState.show});

  final MSXEditVajraState state;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: AlignmentDirectional.center,
      children: [
        Positioned(
          top: state == MSXEditVajraState.show ? 0 : 5,
          child: Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            // decoration: BoxDecoration(
            //   color: context.cvColors().bgIconBg,
            //   borderRadius: const BorderRadius.all(Radius.circular(10)),
            // ),
          ).intoShimmer(context),
        ),
        Positioned(
          bottom: 0,
          child: Text(
            '******',
            style: context.font12().copyWith(
                  color: context.cvColors().textFirst,
                ),
          ).intoShimmer(context),
        ),
      ],
    );
  }
}
