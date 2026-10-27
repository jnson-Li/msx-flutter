import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

import 'package:msx/msx_home_futures/msx_commons/msx_futures_ui_common.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_positions_total_pnl.dart';

class MSXJCPositionTitleView extends ConsumerStatefulWidget {
  const MSXJCPositionTitleView({
    super.key,
    required this.closeAllBlock,
    required this.coinType,
  });

  // 全部平仓
  final GestureTapCallback closeAllBlock;

  // 币种
  final MSXKlineMarketType coinType;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCPositionTitleViewState();
  }
}

class MSX_JCPositionTitleViewState extends ConsumerState<MSXJCPositionTitleView> {
  // 币种
  MSXKlineMarketType get _coinType {
    return widget.coinType;
  }

  // 持仓列表数量
  int _positionListCount = 0;
  int _allPositionListCount = 0;
  // 持仓列表
  List<MSXFuturesPositionModel> _allPositionList = [];

  //
  MSXFuturesSymbolModel? _symbolM;

  // 隐藏其他
  bool _isHideOther = false;

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    _allPositionList = ref.read(
        futuresStateProvider(type: _coinType).select((v) => v.allPositionList));
    _updateDataCount();
  }

  @override
  Widget build(BuildContext context) {
    _addListen();
    // 持仓区域先展示筛选和批量操作，盈亏汇总紧邻下方的持仓列表。
    return Column(
      children: [
        _hideCancelLayout(),
        if (shouldShowTotalPnl(_allPositionListCount))
          MSXPositionsTotalPnlWidget(coinType: _coinType),
      ],
    );
  }

  Widget _hideCancelLayout() {
    final isHideOther = ref.read(hideOtherSymbolProvider);
    return Container(
      height: 40,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      // decoration: BoxDecoration(
      //     border: Border(
      //         bottom: BorderSide(color: context.cvColors().inputBackground)
      //     )
      // ),
      child: Row(
        children: [
          Expanded(
            child: MSXCheckboxView(
              value: isHideOther,
              paddingTop: 0,
              title: context.l10n().futures_hidden_contract_other,
              size: 12,
              titleFlexible: true,
              textStyle: context.cvColors().textFirst.s12W400,
              onChanged: (value) {
                ref
                    .read(hideOtherSymbolProvider.notifier)
                    .update((state) => !state);
              },
            ),
          ),
          const SizedBox(
            width: 20,
          ),
          _allPositionListCount > 0
              ? InkWell(
                  onTap: () {
                    if (!isHideOther) {
                      // 全部平仓
                      widget.closeAllBlock();
                    } else {
                      XCMToast.warning(
                          context.l10n().futures_close_all_unavailable_tips);
                    }
                  },
                  child: listRightBtn(
                    context,
                    title: context.l10n().futures_close_contract_all,
                    textColor: isHideOther
                        ? context.cvColors().textDisable
                        : context.cvColors().textFirst,
                  ),
                )
              : const SizedBox(),
        ],
      ),
    );
  }

  // 监听持仓列表变化
  void _addListen() {
    ref.listen(
        futuresStateProvider(type: _coinType)
            .select((value) => value.allPositionList), (previous, next) {
      _allPositionList = next;
      _updateDataCount();
    });

    ref.listen(
        futuresStateProvider(type: _coinType).select((value) => value.symbolM),
        (previous, next) {
      _symbolM = next;
      _updateDataCount();
    });

    ref.listen(hideOtherSymbolProvider, (previous, next) {
      if (_isHideOther != next) {
        _isHideOther = next;
        _updateDataCount();
      }
    });
  }

  // 获取数量
  void _updateDataCount() {
    final allList = [];
    final list = [];
    for (final m in _allPositionList) {
      if (m.positionSize.decimal > 0.decimal) {
        allList.add(m);
        if (_isHideOther == false) {
          list.add(m);
        } else if (_isHideOther &&
            m.symbol.toLowerCase() == _symbolM!.symbol.toLowerCase()) {
          list.add(m);
        }
      }
    }

    setState(() {
      _positionListCount = list.length;
      _allPositionListCount = allList.length;
    });
  }
}
