import 'package:flutter/material.dart';

import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_theme/msx_typography.dart';

import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_public_widget.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXJCTableHeader {
  final String title;
  final Function()? onTapInfo;
  MSXJCTableHeader({
    required this.title,
    this.onTapInfo,
  });
}

class MSXJCTableWidget extends StatefulWidget {
  const MSXJCTableWidget({
    Key? key,
    required this.headers,
    required this.rows,
    this.columnWidths,
    this.rowHeight,
    this.headerAlignment,
    this.headerBgColor,
    this.headerStyle,
    this.rowAlignment,
    this.rowStyle,
    this.isChangeRowBg = false,
  }) : super(key: key);
  // 表格头部 [MSXJCTableHeader(title: 'Head0'), MSXJCTableHeader(title: 'Head1'),]
  final List<MSXJCTableHeader> headers;
  /* 表格行 [
    ['Row 1-1', 'Row 1-2', 'Row 1-3'],
    ['Row 2-1', 'Row 2-2', 'Row 2-3'], ] 
  */
  final List<List<String>> rows;
  // 表格列宽度 columnWidths
  final Map<int, TableColumnWidth>? columnWidths;
  // 表行最小高度
  final double? rowHeight;

  // 表头对齐样式
  final MainAxisAlignment? headerAlignment;
  // 表头背景色
  final Color? headerBgColor;
  // 表头文本样式
  final TextStyle? headerStyle;
  
  // 表行对齐样式
  final Alignment? rowAlignment;
  // 表行文本样式
  final TextStyle? rowStyle;

  // 是否单数行更换背景色
  final bool? isChangeRowBg;

  @override
  State<MSXJCTableWidget> createState() => MSX_JCTableWidgetState();
}

class MSX_JCTableWidgetState extends State<MSXJCTableWidget> {
  @override
  Widget build(BuildContext context) {
    return Table(
      columnWidths: widget.columnWidths,
      border: TableBorder.all(color: context.cvColors().blackWhiteA8),
      children: [
        // 表头
        if (widget.headers.isNotEmpty) TableRow(
          decoration: BoxDecoration(
            color: widget.headerBgColor ?? context.cvColors().bgSecond,
          ),
          children: widget.headers
              .map(
                (header) => TableCell(
                  verticalAlignment: TableCellVerticalAlignment.middle,
                  child: Container(
                    constraints: BoxConstraints(minHeight: widget.rowHeight ?? 0),
                    padding: const EdgeInsets.all(8.0),
                    child: Row(
                      mainAxisAlignment: widget.headerAlignment ?? MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            header.title,
                            style: widget.headerStyle ??
                                context.h5().copyWith(
                                      color: context.cvColors().textFirst,
                                    ),
                          ),
                        ),
                        header.onTapInfo == null ? Container() : _infoIconWidget(onTap: header.onTapInfo),
                      ],
                    ),
                  ),
                ),
              )
              .toList(),
        ),
        // 行
        ...widget.rows.asMap().map((index, row) {
            // 判断行数是奇数还是偶数
            return MapEntry(
              index,
              TableRow(
                decoration: widget.isChangeRowBg == true
                    ? (index % 2 == 0 ? BoxDecoration(color: context.cvColors().bgInputBoxBg):null) // 设置单数行背景色为灰色
                    : null, // 双数行无背景色
                children: row
                    .map(
                      (e) => TableCell(
                    verticalAlignment: TableCellVerticalAlignment.middle,
                    child: Container(
                      constraints: BoxConstraints(minHeight: widget.rowHeight ?? 0),
                      padding: const EdgeInsets.all(8.0),
                      alignment: widget.rowAlignment ?? Alignment.center,
                      child: Text(
                        e,
                        style: widget.rowStyle ??
                            context.h5().copyWith(
                              color: context.cvColors().textFirst,
                            ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                )
                    .toList(),
              ),
            );
          }).values.toList(),
      ],
    );
  }


  Widget _infoIconWidget({GestureTapCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(left: 2),
        child: getSvgPicture(
          context: context,
          imagePath: MsximageAsset.assetSvgMsxFinanceInfo,
          size: 14,
        ),
      ),
    );
  }
}
