import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_widgets/flutter_cupertino_datetime_picker/flutter_cupertino_datetime_picker.dart';
import 'package:msx/msx_widgets/flutter_cupertino_datetime_picker/src/date_picker_constants.dart';

/// JuCard 专属日期选择器
///
/// 基于项目内置的 flutter_cupertino_datetime_picker 进行定制
/// 特点：
/// - 圆角容器（顶部圆角）
/// - 自定义标题文本
/// - 灰色背景选中横条
/// - Reset 和 Confirm 自定义按钮样式
typedef JuCardDateValueBlock = Function(
    DateTime dateTime, List<int> selectedIndex);

/// 显示带有自定义底部按钮的 JuCard 日期选择器
void showJuCardDatePickerWithCustomButtons(
  BuildContext context, {
  required JuCardDateValueBlock onConfirmBlock,
  VoidCallback? onResetBlock,
  DateTime? initialDateTime,
  DateTime? minDateTime,
  DateTime? maxDateTime,
  String dateFormat = 'yyyy,MM,dd',
}) {
  DateTime? selectedDateTime = initialDateTime ?? DateTime.now();

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: context.cvColors().toastBackground,
    builder: (BuildContext modalContext) {
      return MSX_JuCardDatePickerModal(
        initialDateTime: selectedDateTime,
        minDateTime: minDateTime ?? DateTime.parse(DATE_PICKER_MIN_DATETIME),
        maxDateTime: maxDateTime ?? DateTime.now(),
        dateFormat: dateFormat,
        onConfirm: (dateTime, indexes) {
          Navigator.pop(modalContext);
          onConfirmBlock(dateTime, indexes);
        },
        onReset: () {
          if (onResetBlock != null) {
            Navigator.pop(modalContext);
            onResetBlock();
          }
        },
      );
    },
  );
}

/// JuCard 日期选择器的模态窗口组件
class MSX_JuCardDatePickerModal extends StatefulWidget {
  final DateTime initialDateTime;
  final DateTime minDateTime;
  final DateTime maxDateTime;
  final String dateFormat;
  final JuCardDateValueBlock onConfirm;
  final VoidCallback onReset;

  const MSX_JuCardDatePickerModal({
    Key? key,
    required this.initialDateTime,
    required this.minDateTime,
    required this.maxDateTime,
    required this.dateFormat,
    required this.onConfirm,
    required this.onReset,
  }) : super(key: key);

  @override
  MSX_JuCardDatePickerModalState createState() => MSX_JuCardDatePickerModalState();
}

class MSX_JuCardDatePickerModalState extends State<MSX_JuCardDatePickerModal> {
  late DateTime _currentDateTime;
  late List<int> _currentIndexes;

  @override
  void initState() {
    super.initState();
    _currentDateTime = widget.initialDateTime;
    _currentIndexes = [0, 0, 0];
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(8),
          topRight: Radius.circular(8),
        ),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 顶部拖动指示器
            SizedBox(height: 6),
            Container(
              width: 31,
              height: 3,
              decoration: BoxDecoration(
                color: context.cvColors().borderSubtle,
                borderRadius: BorderRadius.circular(99),
              ),
            ),

            // 标题
            SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                context.l10n().jucard_select_birthday,
                style: context.font18().copyWith(
                    color: context.cvColors().textFirst,
                    fontWeight: FontWeight.w600),
              ),
            ),

            // 日期选择器 - 使用自定义 Stack 布局
            SizedBox(height: 8),
            _buildDatePickerWithUnifiedOverlay(),

            // 底部按钮区域
            SizedBox(height: 8),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                children: [
                  // Reset 按钮
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        widget.onReset();
                        setState(() {
                          _currentDateTime = widget.initialDateTime;
                        });
                      },
                      child: Container(
                        height: 48,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: context.cvColors().bgSecond,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          context.l10n().reset,
                          style: context
                              .font16()
                              .copyWith(fontWeight: MSXUIConstants.fontWeight500),
                        ),
                      ),
                    ),
                  ),

                  SizedBox(width: 12),

                  // Confirm 按钮
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        widget.onConfirm(_currentDateTime, _currentIndexes);
                      },
                      child: Container(
                        height: 48,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: context.cvColors().main,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          context.l10n().confirm,
                          style: context.font16().copyWith(
                              fontWeight: MSXUIConstants.fontWeight500,
                              color: context.cvColors().white),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  /// 构建带统一选中横条的日期选择器
  Widget _buildDatePickerWithUnifiedOverlay() {
    const double itemHeight = 48.0;
    const double pickerHeight = 232.0;

    // 计算选中横条的位置（居中）
    final double overlayTop = (pickerHeight - itemHeight) / 2;

    return Container(
      height: pickerHeight,
      padding: EdgeInsets.symmetric(horizontal: 20),
      child: Stack(
        children: [
          // 底层：统一的选中横条背景
          Positioned(
            top: overlayTop,
            left: 0,
            right: 0,
            height: itemHeight,
            child: Container(
              decoration: BoxDecoration(
                color: context.cvColors().bgSecond, // 浅灰色背景
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),

          // 上层：三列日期选择器（无单独的 selectionOverlay）
          DateTimePickerWidget(
            minDateTime: widget.minDateTime,
            maxDateTime: widget.maxDateTime,
            initDateTime: widget.initialDateTime,
            dateFormat: widget.dateFormat,
            locale: DateTimePickerLocale.en_us,
            pickerTheme: DateTimePickerTheme(
              backgroundColor: Colors.transparent,
              // 透明背景
              pickerHeight: pickerHeight,
              itemHeight: itemHeight,
              itemTextStyle: context
                  .font16()
                  .copyWith(fontWeight: MSXUIConstants.fontWeight700),
              selectionOverlay: Container(),
              // 空容器，不显示单独的选中框
              showTitle: false,
            ),
            onChange: (DateTime dateTime, List<int> selectedIndex) {
              setState(() {
                _currentDateTime = dateTime;
                _currentIndexes = selectedIndex;
              });
            },
            onConfirm: (DateTime dateTime, List<int> selectedIndex) {
              setState(() {
                _currentDateTime = dateTime;
                _currentIndexes = selectedIndex;
              });
            },
          ),
        ],
      ),
    );
  }
}
