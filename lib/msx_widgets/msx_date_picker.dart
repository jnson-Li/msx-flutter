// 日期选择器
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/flutter_cupertino_datetime_picker/flutter_cupertino_datetime_picker.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:msx/msx_widgets/msx_modal.dart';

//
typedef DateValueBlock = Function(DateTime dateTime, List<int> selectedIndex);
//
typedef DateVoidBlock = Function();

/// TimePicker 设计稿尺寸：滚轮 236、选中行 48、顶栏 48、底栏 72
class MSXDatePickerVisual {
  static const pickerHeight = 236.0;
  static const itemHeight = 48.0;
  static const titleHeight = 48.0;
  static const footerHeight = 72.0;
  static const topRadius = MSXUIConstants.radius12;
  static const pickerPadding = EdgeInsets.symmetric(vertical: 8);
  static const closeTapSize = 32.0;
  static const closeIconSize = 16.0;
}

/// 滚轮选项按与选中项的距离套用字号和颜色
TextStyle msxTimePickerItemTextStyle(BuildContext context, int distance) {
  final colors = context.cvColors();
  if (distance <= 0) {
    return context.font24().copyWith(
          color: colors.textFirst,
          fontWeight: MSXUIConstants.fontWeight400,
          height: 1.3,
        );
  }
  if (distance == 1) {
    return context.font18().copyWith(
          color: colors.textSecond,
          fontWeight: MSXUIConstants.fontWeight500,
          height: 1.3,
        );
  }
  if (distance == 2) {
    return context.font16().copyWith(
          color: colors.textThird,
          fontWeight: MSXUIConstants.fontWeight400,
          height: 1.3,
        );
  }
  return context.font12().copyWith(
        color: colors.textDisable,
        fontWeight: MSXUIConstants.fontWeight500,
        height: 1.3,
      );
}

/// 业务日期选择器的设计系统皮肤；不改变选值、范围和回调契约
DateTimePickerTheme msxDateTimePickerTheme(
  BuildContext context, {
  String? title,
  bool showHeader = true,
  bool showFooter = true,
}) {
  final colors = context.cvColors();
  return DateTimePickerTheme(
    backgroundColor: colors.layerModel,
    pickerHeight: MSXDatePickerVisual.pickerHeight,
    itemHeight: MSXDatePickerVisual.itemHeight,
    titleHeight: showHeader ? MSXDatePickerVisual.titleHeight : 0,
    footerHeight: showFooter ? MSXDatePickerVisual.footerHeight : 0,
    topRadius: MSXDatePickerVisual.topRadius,
    columnPadding: EdgeInsets.zero,
    pickerPadding: MSXDatePickerVisual.pickerPadding,
    unifiedSelectionOverlay: true,
    showTitle: showHeader,
    itemTextStyle: msxTimePickerItemTextStyle(context, 0),
    itemTextStyleForDistance: (distance) =>
        msxTimePickerItemTextStyle(context, distance),
    selectionOverlay: Container(
      height: MSXDatePickerVisual.itemHeight,
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: colors.borderSubtle),
          bottom: BorderSide(color: colors.borderSubtle),
        ),
      ),
    ),
    title: showHeader
        ? _MSXDatePickerHeader(
            title: title,
            onClose: () => Navigator.of(context).pop(),
          )
        : null,
    footerBuilder: showFooter
        ? (footerContext, onCancel, onConfirm) => _MSXDatePickerFooter(
              onCancel: onCancel,
              onConfirm: onConfirm,
            )
        : null,
  );
}

// 苹果风格的日期选择器
void showDatePickerForDate(
  BuildContext context, {
  DateValueBlock? onConfirmBlock,
  // DateVoidBlock? onCancelBlock,
  DateTime? initialDateTime,
  String dateFormat = 'yyyy,MM,dd',
  DateTime? minDateTime,
  DateTime? maxDateTime,
  String? title,
}) {
  DatePicker.showDatePicker(
    context,
    pickerMode: DateTimePickerMode.date,
    minDateTime: minDateTime ?? DateTime(2000),
    maxDateTime: maxDateTime ?? DateTime(2100),
    initialDateTime: initialDateTime ?? DateTime.now(),
    pickerTheme: msxDateTimePickerTheme(context, title: title),
    barrierColor: context.cvColors().bgMask,
    dateFormat: dateFormat,
    onConfirm: (DateTime dateTime, List<int> selectedIndex) {
      onConfirmBlock!(dateTime, selectedIndex);
    },
  );
}

/// 顶栏：18 Medium 标题 + 16 关闭，热区 32
class _MSXDatePickerHeader extends StatelessWidget {
  const _MSXDatePickerHeader({
    this.title,
    required this.onClose,
  });

  final String? title;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return SizedBox(
      height: MSXDatePickerVisual.titleHeight,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          MSXUIConstants.spacing16,
          MSXUIConstants.spacing12,
          MSXUIConstants.spacing16,
          MSXUIConstants.spacing8,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: MSXUIConstants.spacing4),
                child: title == null || title!.isEmpty
                    ? const SizedBox.shrink()
                    : Text(
                        title!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: colors.textFirst.s18W500.copyWith(height: 1.3),
                      ),
              ),
            ),
            GestureDetector(
              key: const Key('msx_date_picker_close'),
              behavior: HitTestBehavior.opaque,
              onTap: onClose,
              child: SizedBox(
                width: MSXDatePickerVisual.closeTapSize,
                height: MSXDatePickerVisual.closeTapSize,
                child: Center(
                  child: SvgPicture.asset(
                    MSXModal.closeIcon,
                    width: MSXDatePickerVisual.closeIconSize,
                    height: MSXDatePickerVisual.closeIconSize,
                    theme: SvgTheme(currentColor: colors.textFirst),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 底栏：40 高胶囊次按钮 + 主按钮
class _MSXDatePickerFooter extends StatelessWidget {
  const _MSXDatePickerFooter({
    required this.onCancel,
    required this.onConfirm,
  });

  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(MSXUIConstants.spacing16),
      child: Row(
        children: [
          Expanded(
            child: MSXGeneralButton(
              key: const Key('msx_date_picker_cancel'),
              label: context.l10n().cancel,
              style: MSXGeneralButtonStyle.secondary,
              size: MSXGeneralButtonSize.s40,
              onTap: onCancel,
            ),
          ),
          const SizedBox(width: MSXUIConstants.spacing16),
          Expanded(
            child: MSXGeneralButton(
              key: const Key('msx_date_picker_confirm'),
              label: context.l10n().confirm,
              style: MSXGeneralButtonStyle.primary,
              size: MSXGeneralButtonSize.s40,
              onTap: onConfirm,
            ),
          ),
        ],
      ),
    );
  }
}
