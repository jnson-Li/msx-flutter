import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXSingleSelectItem<T> extends StatefulWidget {
  const MSXSingleSelectItem({
    super.key,
    required this.items,
    required this.textBuilder,
    this.onItemTap,
    this.isSelected,
    this.customItemBuilder,
    this.title,
  });

  final String? title;
  final List<T> items;
  final String Function(T) textBuilder;
  final void Function(T, int)? onItemTap;
  final bool Function(T)? isSelected;
  final Widget Function(BuildContext, T, int)? customItemBuilder;

  @override
  State<MSXSingleSelectItem> createState() => MSX_SingleSelectItemState<T>();
}

class MSX_SingleSelectItemState<T> extends State<MSXSingleSelectItem<T>> {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Center(
          child: SizedBox(
            height: 16.0,
            child: SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
            ),
          ),
        ),
        Center(
          child: Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 12),
            child: Text(
              widget.title ?? "",
              style: context.font17().medium(),
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: widget.items.length,
            itemBuilder: (context, index) {
              final item = widget.items[index];
              if (widget.customItemBuilder != null) {
                return widget.customItemBuilder!(context, item, index);
              }

              // 默认item构建方式
              return _buildDefaultItem(context, item, index);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildDefaultItem(BuildContext context, T item, int index) {
    final isSelected = widget.isSelected?.call(item) ?? false;
    return Container(
      height: 48,
      padding: const EdgeInsets.only(left: 20, right: 20),
      child: InkWell(
        onTap: () {
          if (widget.onItemTap != null) {
            widget.onItemTap!(item, index);
            setState(() {});
          }
        },
        child: Center(
          child: Row(
            children: [
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  widget.textBuilder(item),
                  style: context.font14(),
                ),
              ),
              Visibility(
                visible: isSelected,
                child: SvgPicture.asset(
                  context.asset(
                    MsximageAsset.assetSvgMsxWalletsWeb3CheckImg,
                    noDark: true,
                  ),
                  width: 20,
                  height: 20,
                  colorFilter: ColorFilter.mode(
                    context.cvColors().iconFillColor,
                    BlendMode.srcIn,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}