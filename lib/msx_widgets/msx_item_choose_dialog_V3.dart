import 'package:cached_network_image/cached_network_image.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';

/// 条目选择弹窗
/// 标题居左对齐
/// 条目文案居左对齐
/// 选择按钮居右对齐，区分选中和未选中状态
/// 返回选中索引值，可能为null
Future<int?> showItemChooseDialogV3(
  BuildContext context, {
  required List<String> list,
  required String title,
  int selectedIndex = 0,
  bool isDismissible = true,
  bool isScrollControlled = true,
  List<MSXDialogImageItem>? imageItems, // 新增：可选的图片数组参数
}) {
  return showModalBottomSheet<int?>(
    isScrollControlled: isScrollControlled,
    isDismissible: isDismissible,
    context: context,
    backgroundColor: context.cvColors().layerModel,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
    ),
    builder: (context) {
      return MSXCustomDialogV3(
        list: list,
        title: title,
        selected: selectedIndex,
        imageItems: imageItems, // 传递图片数组
      );
    },
  );
}

class MSXCustomDialogV3 extends StatefulWidget {
  const MSXCustomDialogV3({
    super.key,
    required this.title,
    required this.list,
    this.selected = 0,
    this.imageItems, // 新增：可选的图片数组参数
  });

  final String title;
  final int selected;
  final List<String> list;
  final List<MSXDialogImageItem>? imageItems; // 新增：可选的图片数组参数

  @override
  State<MSXCustomDialogV3> createState() => MSX_CustomDialogV3State();
}

class MSX_CustomDialogV3State extends State<MSXCustomDialogV3> {
  int mIndex = 0;

  @override
  void initState() {
    super.initState();
    mIndex = widget.selected;
  }

  @override
  Widget build(BuildContext context) {
    var screenHeight = MediaQuery.of(context).size.height;
    const double cellHeight = 44;
    const double titleHeight = 48;
    const double indicatorH = 12;
    const double vPadding = 16;
    late double maxHeight = cellHeight * widget.list.length +
        titleHeight +
        vPadding * 2 +
        indicatorH;
    if (maxHeight > screenHeight * 0.6) {
      maxHeight = screenHeight * 0.6;
    }

    return SafeArea(
      child: Container(
        height: maxHeight,
        decoration: BoxDecoration(
          color: context.cvColors().layerModel,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(8),
            topRight: Radius.circular(8),
          ),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.only(top: 6, bottom: 3),
              height: indicatorH,
              child: Center(
                child: Container(
                  height: 3,
                  width: 31,
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.all(Radius.circular(1.5)),
                    color: context.cvColors().borderSubtle,
                  ),
                ),
              ),
            ),
            Container(
              height: titleHeight,
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  widget.title,
                  style: context.cvColors().textFirst.s18W600,
                ),
              ),
            ),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(vPadding),
                child: ListView.builder(
                  itemExtent: cellHeight,
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: widget.list.length,
                  itemBuilder: _itemBuilder,
                ),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _itemBuilder(BuildContext context, int index) {
    String itemName = widget.list[index];
    MSXDialogImageItem? imageItem;

    // 获取对应的图片项（如果存在且索引有效）
    if (widget.imageItems != null && index < widget.imageItems!.length) {
      imageItem = widget.imageItems![index];
    }

    return InkWell(
      onTap: () {
        setState(() {
          mIndex = index;
        });
        context.popHybrid(index);
      },
      child: Container(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // 图片显示区域
                  if (imageItem != null) ...[
                    _buildImageWidget(imageItem),
                    const SizedBox(width: 8), // 图片和文字之间的间距
                  ],
                  // 文本显示区域
                  Expanded(
                    child: Text(
                      itemName,
                      style: context.cvColors().textFirst.s16W400,
                      textAlign: TextAlign.start,
                      strutStyle: const StrutStyle(
                        forceStrutHeight: true,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // 选择按钮
            SvgPicture.asset(
              mIndex == index
                  ? MsximageAsset.assetSvgMsxIconsCommonCircleSelected
                  : MsximageAsset.assetSvgMsxIconsCommonCircleUnselected,
              width: 20,
              height: 20,
              colorFilter: ColorFilter.mode(
                mIndex == index
                    ? context.cvColors().textFirst
                    : context.cvColors().textThird,
                BlendMode.srcATop,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建图片Widget，支持网络图片和本地资源图片
  Widget _buildImageWidget(MSXDialogImageItem imageItem) {
    return isNetImg(imageItem.imageUrl)
        ? CachedNetworkImage(
            imageUrl: imageItem.imageUrl,
            width: imageItem.width,
            height: imageItem.height,
            fit: BoxFit.cover,
            placeholder: (context, url) => _buildPlaceholder(imageItem),
            errorWidget: (context, url, error) => _buildPlaceholder(imageItem),
          )
        : SvgPicture.asset(
            context.asset(imageItem.imageUrl, noDark: true),
            colorFilter: ColorFilter.mode(
              context.cvColors().textFirst,
              BlendMode.srcATop,
            ),
          );
  }

  /// 占位图
  Widget _buildPlaceholder(MSXDialogImageItem imageItem) {
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        color: context.cvColors().bgDisable,
        borderRadius: const BorderRadius.all(Radius.circular(10)),
      ),
      child: Center(
        child: Text(
          imageItem.name.isNotEmpty ? imageItem.name[0] : '',
          style: context.font9().copyWith(
              fontWeight: MSXFontWeightXT.regular,
              color: context.cvColors().textThird),
        ),
      ),
    );
  }

  /// 是否为网络图片
  bool isNetImg(String imageUrl) {
    return imageUrl.toLowerCase().startsWith("http") ||
        imageUrl.toLowerCase().startsWith("https");
  }
}



/// 图片项数据模型
class MSXDialogImageItem {
  final String imageUrl;
  final String name;
  final double width;
  final double height;

  const MSXDialogImageItem({
    required this.imageUrl,
    this.name = '',
    this.width = 20,
    this.height = 20,
  });
}
