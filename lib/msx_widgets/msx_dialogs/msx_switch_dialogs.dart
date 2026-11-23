import 'package:dartx/dartx_io.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_widgets/msx_dialogs/msx_common_dialog_header_widget.dart';
import 'package:msx/msx_widgets/msx_toggle.dart';

class MSXJCSwitchDialogsModel {
  // 大标题
  String? title;
  // 副标题
  String? subtitle;
  // 是否打开
  bool? value;

  MSXJCSwitchDialogsModel({
    this.title,
    this.subtitle,
    this.value,
  });
}

void showSwitchListDialogs({
  required BuildContext context,
  required String title,
  required List<MSXJCSwitchDialogsModel> datas,
  required ValueChanged<MSXJCSwitchDialogsModel> onChanged,
  String? tips,
  Color? tipsBgColor,
  bool? isShowCancel = false,
}) {
  showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
      builder: (context) {
        return MSXJCSwitchListItems(
          title: title,
          datas: datas,
          onChanged: onChanged,
          tips: tips,
          tipsBgColor: tipsBgColor,
          isShowCancel: isShowCancel,
        );
      });
}

class MSXJCSwitchListItems extends StatefulWidget {
  const MSXJCSwitchListItems({
    super.key,
    required this.title,
    required this.datas,
    required this.onChanged,
    this.tips,
    this.tipsBgColor,
    this.isShowCancel = false,
  });

  // 标题
  final String title;
  // 底部提示
  final String? tips;
  final Color? tipsBgColor;
  // 是否显示底部的取消按钮
  final bool? isShowCancel;
  // 数据源
  final List<MSXJCSwitchDialogsModel> datas;
  // 点击回调
  final ValueChanged<MSXJCSwitchDialogsModel> onChanged;

  @override
  State<MSXJCSwitchListItems> createState() => MSX_JCSwitchListItemsState();
}

class MSX_JCSwitchListItemsState extends State<MSXJCSwitchListItems> {
  final double _cellHeightMax = 22 + 5 + 22 + 28;
  final double _cellHeightMin = 50;

  @override
  Widget build(BuildContext context) {
    return _bodyWidget(context);
  }

  Widget _bodyWidget(BuildContext context) {
    List<Widget> childrens = [
      MSXCommonDialogHeaderWidget(
        titleOnLeft: true,
        title: widget.title,
      ),
      _buildSwitchList(),
    ];
    if (widget.tips.isNotNullOrEmpty) {
      childrens.add(
        _tipsWidget(),
      );
    }
    if (widget.isShowCancel == true) {
      childrens.add(
        _cancelWidget(),
      );
    }
    return SafeArea(
      child: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 6,
              bottom: kJCScreenUtil.sheetBottomPadding),
          child: Column(
            children: childrens,
          ),
        ),
      ),
    );
  }

  Widget _buildSwitchList() {
    return Container(
        margin: const EdgeInsets.only(top: 16),
        child: ListView.builder(
            itemCount: widget.datas.length,
            shrinkWrap: true,
            itemBuilder: _itemBuilder));
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    final model = widget.datas[index];
    List<Widget> childrens = [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  model.title ?? "",
                  style: context.cvColors().textFirst.s16W400,
                ),
                if (model.subtitle.isNotNullOrEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      model.subtitle ?? "",
                      style: context.cvColors().textSecond.s12W400,
                      maxLines: 100,
                      softWrap: true,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(
            width: 12,
          ),
          MSXJCToggle(
            value: model.value ?? false,
            onChanged: (value) {
              model.value = value;
              widget.onChanged(model);
            },
          )
        ],
      ),
    ];
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: childrens,
      ),
    );
  }

  // 提示
  Widget _tipsWidget() {
    return Container(
      margin: const EdgeInsets.only(top: 0),
      padding: EdgeInsets.symmetric(
          vertical: 8, horizontal: widget.tipsBgColor == null ? 0 : 12),
      width: double.infinity,
      decoration: BoxDecoration(
          color: widget.tipsBgColor, borderRadius: BorderRadius.circular(8)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SvgPicture.asset(
            MsximageAsset.assetSvgMsxIconsFuturesSettingInfoIcon,
            width: 16,
            height: 16,
            colorFilter: ColorFilter.mode(
                context.cvColors().textThird, BlendMode.srcIn),
          ),
          const SizedBox(
            width: 4,
          ),
          Flexible(
            child: Text(
              widget.tips ?? "",
              style:
                  context.cvColors().textFirst.s12W400.copyWith(height: 1.3),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cancelWidget() {
    return Container(
      padding: const EdgeInsets.only(top: 18, bottom: 18),
      child: InkWell(
        onTap: () {
          _dismiss(context);
        },
        child: Text(context.l10n().cancel,
            style: context.cvColors().textFirst.s15W500),
      ),
    );
  }

  _dismiss(context) {
    Navigator.of(context).pop();
  }
}
