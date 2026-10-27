import 'package:msx/msx_common/msx_common_export.dart';

//输入框获取焦点，有错的情况下变化
class MSXFocusableTextFieldContainer extends StatefulWidget {
  final Widget? widgets;
  final bool hasError;
  final ValueChanged<String>? onChanged;

  const MSXFocusableTextFieldContainer({
    Key? key, required this.widgets,  this.hasError = false, this.onChanged,
  }) : super(key: key);

  @override
  MSX_FocusableTextFieldContainerState createState() => MSX_FocusableTextFieldContainerState();
}

class MSX_FocusableTextFieldContainerState extends State<MSXFocusableTextFieldContainer> {
  late FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode();
    _focusNode.addListener(_handleFocusChange);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    _focusNode.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final hasFocus = _focusNode.hasFocus;
    return Container(
      alignment: Alignment.center,
      height: 44,
      padding: const EdgeInsets.only(left: 16, right: 16),
      decoration: BoxDecoration(
        border: Border.all(
          color: widget.hasError
              ? context.cvColors().red
              : hasFocus
              ? context.cvColors().textFirst // 焦点时红色
              : context.cvColors().divideSecondLine,
          width: widget.hasError || hasFocus ? 2 : 0.5,
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child:

      Row(
        children: [
          widget.widgets ?? const SizedBox(),
          Expanded(
            child: TextField(
              focusNode: _focusNode,
              style: context.font14().copyWith(
                color: context.cvColors().textFirst,
                fontWeight: FontWeight.w700,
              ),
              decoration: const InputDecoration(
                hintText: '',
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                filled: false,
                contentPadding: EdgeInsets.zero,
                isDense: true,
              ),
              onChanged: (text) =>   widget.onChanged?.call(text),
            ),
          ),
        ],
      ),
    );
  }
}