import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';

class MSXJCCurrentTrackingTitleView extends ConsumerStatefulWidget {
  const MSXJCCurrentTrackingTitleView({
    super.key,
    required this.trackType,
    required this.trackTypesBlock,
    this.onSelectSymbolBlock,
  });

  // type: 查询类型, 1:汇总, 2:明细,
  final MSXJCCurrentTrackType trackType;
  // 汇总 明细  点击了
  final Function(MSXJCCurrentTrackType?) trackTypesBlock;

  final ValueChanged<String?>? onSelectSymbolBlock;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCCurrentTrackingTitleViewState();
  }
}

class MSX_JCCurrentTrackingTitleViewState extends ConsumerState<MSXJCCurrentTrackingTitleView> {
  // type: 查询类型, 1:汇总, 2:明细,
  MSXJCCurrentTrackType? _trackType;
  // 隐藏其他
  bool _isHideOther = false;

  @override
  void initState() {
    _trackType = widget.trackType;
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    _addListen();
    return Column(
      children: [
        _sortView(),
        Divider(
          height: 0.5,
          color: context.cvColors().divideSecondLine,
        ),
        _hideCancelLayout()
      ],
    );
  }

  Widget _sortView() {
    List<MSXJCCurrentTrackType> trackTypes = [
      MSXJCCurrentTrackType.details, // 明细
      MSXJCCurrentTrackType.summary, // 汇总
    ];
    List<Widget> buttons = [];
    for (var i = 0; i < trackTypes.length; i++) {
      final trackType = trackTypes[i];
      buttons.add(InkWell(
        onTap: () {
          _trackType = trackType;
          widget.trackTypesBlock.call(_trackType);
        },
        child: _sortButton(trackType.title(context), i, _trackType == trackType,
            isLeftWidget: trackType == MSXJCCurrentTrackType.summary),
      ));
    }
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
      child: Row(
        children: buttons,
      ),
    );
  }

  Widget _sortButton(title, index, isSelected, {bool isLeftWidget = true}) {
    return Container(
      margin: EdgeInsets.only(left: index == 1 ? 8 : 0),
      height: 20,
      width: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isSelected ? context.cvColors().bgSecond : Colors.transparent,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(title,
          style: isSelected
              ? context.cvColors().textFirst.s10W500
              : context.cvColors().textThird.s10W400),
    );
  }

  Widget _hideCancelLayout() {
    final isHideOther = ref.read(hideOtherSymbolProvider);
    return Container(
      height: 42,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
          border: Border(
              bottom: BorderSide(
        width: 0.5,
        color: context.cvColors().borderSubtle,
      ))),
      child: Row(
        children: [
          MSXCheckboxView(
            paddingTop: 0,
            value: isHideOther,
            title: context.l10n().futures_hidden_contract_other,
            onChanged: (value) {
              ref.read(hideOtherSymbolProvider.notifier).update((state) => !state);
            },
          ),
        ],
      ),
    );
  }

  void _addListen() {
    ref.listen(hideOtherSymbolProvider, (previous, next) {
      if (next != _isHideOther) {
        _isHideOther = next;
      }
    });
  }
}
