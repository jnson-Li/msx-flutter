import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_widgets/msx_dialogs/msx_common_dialog_header_widget.dart';

/// 下单布局的弹窗
Future showSpotOrderLayoutBottomSheet(
    {required BuildContext context, required String defaultSelectString}) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      useSafeArea: true,
      context: context,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return MSXOrderLayoutBottomSheet(
          indexString: defaultSelectString,
        );
      });
}

class MSXOrderLayoutBottomSheet extends StatelessWidget {
  const MSXOrderLayoutBottomSheet({super.key, required this.indexString});

  final String indexString;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(left: 20, right: 20, top: 0, bottom: 20),
      decoration: BoxDecoration(
          color: context.cvColors().bgFirst,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20))),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // _titleWidget(context),
          MSXCommonDialogHeaderWidget(
            title: context.l10n().jc_order_layout_title,
          ),
          SizedBox(
            height: MSXUIConstants.px_20,
          ),
          Row(
            children: [
              _optionWidget(context, mIndexString: 'left'),
              SizedBox(
                width: MSXUIConstants.px_20,
              ),
              _optionWidget(context, mIndexString: 'right'),
            ],
          ),
        ],
      ),
    );
  }

  /// 选项
  Widget _optionWidget(
    BuildContext context, {
    required String mIndexString,
  }) {
    final safeAreaPadding = MediaQuery.of(context).padding;
    final size = MediaQuery.of(context).size;

    /// -2是扣除边框的宽度
    double width = (size.width - 64) / 2;
    double height = width * 1.5;
    double partWidth = (width - 36) / 2 - 2;
    List<Widget> rowChildren = [];
    if (mIndexString == 'left') {
      rowChildren = [
        _tradeFormWidget(context, partWidth: partWidth),
        const SizedBox(
          width: 8,
        ),
        _tradeBookWidget(context, partWidth: partWidth),
      ];
    } else {
      rowChildren = [
        _tradeBookWidget(context, partWidth: partWidth),
        const SizedBox(
          width: 8,
        ),
        _tradeFormWidget(context, partWidth: partWidth),
      ];
    }
    Color borderColor = context.cvColors().inputBackground;
    Color textColor = context.cvColors().textSecond;
    if (mIndexString == indexString) {
      borderColor = context.cvColors().textFirst;
      textColor = context.cvColors().textFirst;
    }
    return InkWell(
      onTap: () {
        Navigator.of(context).pop({"indexString": mIndexString});
      },
      child: Column(
        children: [
          Container(
            width: width,
            height: height,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: context.cvColors().bgSecond,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: borderColor, width: 1),
            ),
            child: Container(
              width: width,
              height: height,
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: context.cvColors().bgFirst,
                borderRadius: BorderRadius.circular(5),
              ),
              child: Row(
                children: rowChildren,
              ),
            ),
          ),
          Container(
            width: width,
            margin: EdgeInsets.only(
              top: 20,
              bottom: safeAreaPadding.bottom,
            ),
            child: Text(
              mIndexString == 'left'
                  ? context.l10n().jc_order_layout_left
                  : context.l10n().jc_order_layout_right,
              textAlign: TextAlign.center,
              style: context.font14().copyWith(color: textColor, height: 1),
            ),
          ),
        ],
      ),
    );
  }

  /// 订阅的盘口信息
  Widget _tradeBookWidget(
    BuildContext context, {
    required double partWidth,
  }) {
    return SizedBox(
      width: partWidth,
      child: Column(
        children: [
          Expanded(
              child: Container(
            decoration: _thisDecoration(context,
                color: context.cvColors().bgSecond, radius: 5),
          )),
          const SizedBox(
            height: 60,
          ),
        ],
      ),
    );
  }

  /// 下单类型
  Widget _tradeFormWidget(
    BuildContext context, {
    required double partWidth,
  }) {
    return SizedBox(
      width: partWidth,
      child: Column(
        children: [
          Expanded(child: Container()),
          const SizedBox(
            height: 6,
          ),
          Container(
            height: 24,
            decoration: _thisDecoration(context,
                color: context.cvColors().positive, radius: 12),
          ),
          const SizedBox(
            height: 6,
          ),
          Container(
            height: 24,
            decoration: _thisDecoration(context,
                color: context.cvColors().negative, radius: 12),
          ),
          const SizedBox(
            height: 60,
          ),
        ],
      ),
    );
  }

  ///
  Decoration _thisDecoration(
    BuildContext context, {
    Color? color,
    double? radius,
  }) {
    return BoxDecoration(
      color: color ?? context.cvColors().bgFirst,
      borderRadius: BorderRadius.circular(radius ?? 4),
    );
  }
}
