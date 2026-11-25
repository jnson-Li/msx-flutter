import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_model/msx_home_model.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_vajra_card_controller.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

typedef MSXVajraSelectedCallback = void Function(
    MSXHomeVajraViewItem vajra, MSXEditVajraState state);

class MSXHomeVajraViewItem {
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

  MSXHomeVajraViewItem(
      {this.icon, this.id, this.isNeedLogin, this.link, this.name, this.label = 0});

  MSXHomeVajraViewItem.fromVajra(MSXHomeVajraModel vajra) {
    final isDark = MSXAppInfoManager().appInfo?.themeMode == 'dark';
    icon = isDark ? vajra.nightIcon : vajra.dayIcon;
    id = vajra.id;
    isNeedLogin = vajra.isNeedLogin;
    link = vajra.link;
    name = vajra.nameContent;
    isCustomize = vajra.isCustomize;
    label = vajra.label ?? 0;
  }
}

enum MSXHomeVajraShowType {
  /// 首页展示
  show,

  /// 编辑展示
  edit,

  /// 编辑 加
  editingPlus,

  /// 编辑 减
  editingMinus,
}

class MSXHomeVajraView extends StatefulWidget {
  static MSXVajraCardController? myController;

  const MSXHomeVajraView({
    super.key,
    this.items,
    this.type = MSXHomeVajraShowType.show,
    this.customItems,
    this.onSelected,
  });

  final List<MSXHomeVajraViewItem>? items;
  final MSXHomeVajraShowType type;
  final List<MSXHomeVajraViewItem>? customItems;
  final MSXVajraSelectedCallback? onSelected;

  @override
  State<MSXHomeVajraView> createState() => MSXHomeVajraViewState();
}

class MSXHomeVajraViewState extends State<MSXHomeVajraView> {
  double? _lastLayoutWidth;
  late MSXVajraCardController controller;

  @override
  void initState() {
    try {
      if (!Get.isRegistered<MSXVajraCardController>()) {
        controller = Get.put(MSXVajraCardController(), permanent: true);
      } else {
        controller = Get.find<MSXVajraCardController>();
      }
    } catch (e) {
      controller = Get.put(MSXVajraCardController(), permanent: true);
    }
    super.initState();
    MSXHomeVajraView.myController = controller;
    controller.loadCustomVajra(context);

    // 金刚区曝光埋点
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _trackVajraExposure();
    });
  }

  /// 金刚区曝光埋点
  void _trackVajraExposure() {
    // 构建金刚区列表字符串
    String itemList = controller.customVajras
        .where((item) => item.link != 'vajra/more')
        .map((item) => item.name ?? '')
        .join(',');

    if (itemList.isNotEmpty) {
      MSXHomeEventsTracker.trackFunctionIconShow(
        itemList: itemList,
      );
    }
  }

  @override
  void dispose() {
    Get.delete<MSXVajraCardController>();
    MSXHomeVajraView.myController = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      return Obx(() {
        if (controller.isLoaded.value && controller.customVajras.isEmpty) {
          return const SizedBox.shrink();
        }
        const horizontal = 0.0;
        const crossAxisCount = 5;
        const itemHeight = 60.0;
        // 快捷入口按正文宽度分配；安全区变化后重新测量文案，避免缓存旧行高。
        final screenWidth = constraints.maxWidth;
        const margin = 4.0;
        final itemCount = controller.customVajras.isEmpty ? 5 : controller.customVajras.length;
        var itemWidth = (screenWidth - 24 - margin * itemCount) / itemCount;
        final crossAxisSpacing =
            (screenWidth - horizontal * 2 - itemWidth * crossAxisCount) /
                (crossAxisCount - 1);
        if (controller.textMaxLineCount < 1 || _lastLayoutWidth != screenWidth) {
          _lastLayoutWidth = screenWidth;
          controller.textMaxLineCount = 1;
          final style = context.font12().copyWith(
                fontWeight: MSXFontWeightXT.regular,
                height: 16 / 12,
                color: context.cvColors().textFirst,
              );
          for (var item in controller.customVajras) {
            final tmp = _calculateLineCount(text: item.name ?? '', maxWidth: itemWidth, style: style);
            controller.textMaxLineCount =
                controller.textMaxLineCount > tmp ? controller.textMaxLineCount : tmp;
          }
          controller.textMaxLineCount = controller.textMaxLineCount.clamp(1, 2);
        }
        return Container(
          margin: const EdgeInsets.only(bottom: 16, top: 0, left: 12, right: 12),
          width: screenWidth,
          height: controller.textMaxLineCount == 1 ? 70 : 86,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: controller.customVajras.isEmpty ? 5 : controller.customVajras.length,
            itemBuilder: (context, index) {
              return SizedBox(
                  // width: index == 0 ? itemWidth + 2 * margin : itemWidth + margin,
                  width: itemWidth + margin,
                  child: Padding(
                      padding: index == 0
                          ? const EdgeInsets.only(left: margin, right: margin, top: 4, bottom: 4)
                          : const EdgeInsets.only(right: margin, top: 4, bottom: 4),
                      child: _buildItem(context, index, itemWidth, itemHeight, crossAxisSpacing)));
            },
          ),
        );
      });
    });
  }

  Widget _buildItem(BuildContext context, int index, double itemWidth, double itemHight,
      double crossAxisSpacing) {
    if (controller.customVajras.length > index) {
      final item = controller.customVajras[index];
      var state = MSXEditVajraState.show;
      switch (controller.type) {
        case MSXHomeVajraShowType.show:
          state = MSXEditVajraState.show;
          break;
        case MSXHomeVajraShowType.edit:
          state = MSXEditVajraState.editShow;
          break;
        case MSXHomeVajraShowType.editingPlus:
          if (controller.customItems?.length == 4) {
            state = MSXEditVajraState.edit;
          } else {
            final index = controller.customItems?.indexWhere((element) => element.id == item.id);
            if (index == -1) {
              state = MSXEditVajraState.editPlus;
            } else {
              state = MSXEditVajraState.edit;
            }
          }
          break;
        case MSXHomeVajraShowType.editingMinus:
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
        maxWidth: itemWidth,
        state: state,
        onSelected: (item, state) => controller.handleItemTap(context, item, state),
      );
    } else {
      return MSX_VajraItemShimmerWidget(
          state: controller.type == MSXHomeVajraShowType.show
              ? MSXEditVajraState.show
              : MSXEditVajraState.editShow);
    }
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

  final MSXHomeVajraViewItem item;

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

    const topMargin = 4.0;

    return InkWell(
      onTap: () => onSelected?.call(item, state),
      child: Stack(
        // alignment: AlignmentDirectional.center,
        children: [
          Positioned(
            top: state == MSXEditVajraState.show ? 0 : 5,
            child: DottedBorder(
              color: state == MSXEditVajraState.empty
                  ? context.cvColors().blackWhiteA8
                  : Colors.transparent,
              padding: EdgeInsets.zero,
              child: Stack(
                // clipBehavior: Clip.none,
                children: [
                  Container(
                    width: maxWidth,
                    alignment: Alignment.center,
                    child: Container(
                      // margin: EdgeInsets.only(top: topMargin),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: context.cvColors().bgSecond,
                      ),
                      width: 44,
                      height: 44,
                      alignment: Alignment.center,
                      child: isMore
                          ? SvgPicture.asset(
                              context.asset(MsximageAsset.assetSvgMsxHomeVajraMore),
                              width: 24,
                              height: 24,
                            )
                          : SizedBox(
                              width: 24,
                              height: 24,
                              child: MSXJCNetWorkImage(
                                item.icon ?? '',
                                fit: BoxFit.fitHeight,
                                placeholderWidget: SvgPicture.asset(
                                  context.asset(
                                    MsximageAsset.assetSvgMsxHomeVajraPlaceholder,
                                  ),
                                  width: 24,
                                  height: 24,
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
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: 47,
            child: SizedBox(
              width: maxWidth,
              child: Text(
                item.name ?? '',
                textAlign: TextAlign.center,
                // 横向居中
                maxLines: 2,
                overflow: TextOverflow.visible,
                softWrap: true,
                style: context.cvColors().textSecond.s12W400.copyWith(height: 16 / 12),
              ),
            ),
          ),
          Positioned(
            top: topMargin - 4,
            right: 5,
            child: Offstage(
              offstage: (state != MSXEditVajraState.show &&
                      state != MSXEditVajraState.editShow) ||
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
            top: 0,
            right: 0,
            child: Offstage(
              offstage: hidePlusMinus,
              child: SvgPicture.asset(
                context.asset(
                    isPlus
                        ? MsximageAsset.assetSvgMsxHomePlus
                        : MsximageAsset.assetSvgMsxHomeMinus,
                    noDark: true),
                width: 16,
                height: 16,
                colorFilter: ColorFilter.mode(
                    state == MSXEditVajraState.editMinusUnable
                        ? context.cvColors().textDisable
                        : context.cvColors().textFirst,
                    BlendMode.srcIn),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
/*

 */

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
            decoration: BoxDecoration(
              color: context.cvColors().bgIconBg,
              borderRadius: const BorderRadius.all(Radius.circular(10)),
            ),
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

int _calculateLineCount({
  required String text,
  required double maxWidth,
  required TextStyle style,
}) {
  final tp = TextPainter(
    text: TextSpan(text: text, style: style),
    maxLines: null,
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: maxWidth);

  // 获取行度量信息
  final lines = tp.computeLineMetrics();

  // 返回实际行数
  return lines.length;
}
