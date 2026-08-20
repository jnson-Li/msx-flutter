import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class MSXFinanceFAQItem {
  final String title;
  final String detail;

  MSXFinanceFAQItem({
    required this.title,
    required this.detail,
  });

  factory MSXFinanceFAQItem.init(String title, String detail) {
    return MSXFinanceFAQItem(title: title, detail: detail);
  }
}

class MSXFinanceFAQItemWidget extends ConsumerStatefulWidget {
  const MSXFinanceFAQItemWidget({
    super.key,
    required this.index,
    required this.title,
    required this.detail,
  });

  final int index;
  final String title;
  final String detail;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSX_FinanceFAQItemWidgetState();
}

class MSX_FinanceFAQItemWidgetState extends ConsumerState<MSXFinanceFAQItemWidget> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    return _itemWidget(widget.index);
  }

  Widget _itemWidget(int index) {
    final arrowIcon = _isExpanded ? "finance_fqa_up.svg" : "finance_fqa_down.svg";
    return Column(
      children: [
        Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 0),
          padding: const EdgeInsets.only(top: 22, bottom: 22),
          // height: 64,
          // color: Colors.red.shade100,
          child: InkWell(
            onTap: () {
              setState(() {
                _isExpanded = !_isExpanded;
              });
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 9,
                      child: Text(
                        "${index + 1}. ${widget.title}",
                        style: context.h3().copyWith(fontSize: 14, fontWeight: MSXFontWeightXT.mediumCompact),
                      ),
                    ),
                    const Spacer(),
                    SvgPicture.asset(
                      context.asset("assets/finance/$arrowIcon"),
                    ),
                  ],
                ),
                Visibility(
                  visible: _isExpanded,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: Text(widget.detail, style: context.h3().copyWith(color: context.cvColors().textThird)),
                  ),
                ),
                // const SizedBox(height: 12),
              ],
            ),
          ),
        ),
        Container(height: 1, color: context.cvColors().bgStrokePrimaryLine),
      ],
    );
  }
}
