// 日期选择器
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/flutter_cupertino_datetime_picker/flutter_cupertino_datetime_picker.dart';

//
typedef DateValueBlock = Function(DateTime dateTime, List<int> selectedIndex);
//
typedef DateVoidBlock = Function();

// 苹果风格的日期选择器
void showDatePickerForDate(
  BuildContext context, {
  DateValueBlock? onConfirmBlock,
  // DateVoidBlock? onCancelBlock,
  DateTime? initialDateTime,
  String dateFormat = 'yyyy,MM,dd',
  DateTime? minDateTime,
  DateTime? maxDateTime,
}) {
  DatePicker.showDatePicker(
    context,
    pickerMode: DateTimePickerMode.date,
    minDateTime: minDateTime ?? DateTime(2000),
    maxDateTime: maxDateTime ?? DateTime(2100),
    initialDateTime: initialDateTime ?? DateTime.now(),
    pickerTheme: DateTimePickerTheme(
      cancel: Text(
        context.l10n().cancel,
        style: context
            .font16()
            .copyWith(color: context.cvColors().textFirst),
      ),
      confirm: Text(
        context.l10n().confirm,
        style: context
            .font16()
            .copyWith(color: context.cvColors().textFirst),
      ),
      backgroundColor: context.cvColors().bgFirst,
      pickerHeight: 250,
      itemTextStyle: context.h3(),
      selectionOverlay: Container(
          decoration: BoxDecoration(
              // color: context.cvColors().bgStrokePrimaryLine,
              // borderRadius: BorderRadius.circular(5),
              border: Border(
                  top:
                      BorderSide(color: context.cvColors().bgStrokePrimaryLine),
                  bottom: BorderSide(
                      color: context.cvColors().bgStrokePrimaryLine)))),
      showTitle: true,
    ),
    dateFormat: dateFormat,
    onConfirm: (DateTime dateTime, List<int> selectedIndex) {
      onConfirmBlock!(dateTime, selectedIndex);
    },
  );
}
