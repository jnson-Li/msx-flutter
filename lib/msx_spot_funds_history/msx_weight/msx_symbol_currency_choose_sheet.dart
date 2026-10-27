import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_spot_funds_history/msx_weight/msx_symbol_currency_choose_search.dart';

import 'package:msx/msx_common/msx_typedef.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXSymbolCurrencyChooseSheet extends StatefulWidget {
  const MSXSymbolCurrencyChooseSheet(
      {super.key,
      required this.onItemTaped,
      required this.currencyList,
      required this.defaultSelectedCurrencyId,
      required this.type});

  final CallBackParam<Pair<String, String?>> onItemTaped;

  /// 币种列表 name  id
  final List<Pair<String, String?>> currencyList;

  ///  默认选择的币种 ID
  final String? defaultSelectedCurrencyId;

  /// 币种还是市场
  final int type;

  @override
  State<MSXSymbolCurrencyChooseSheet> createState() =>
      MSX_SymbolCurrencyChooseSheetState();
}

class MSX_SymbolCurrencyChooseSheetState extends State<MSXSymbolCurrencyChooseSheet> {
  /// 币种列表 name  id
  late List<Pair<String, String?>> _currencyList;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _currencyList = widget.currencyList;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // 顶部短拖拽条，与类型筛选弹层一致，不用邀请页那条浅色长横线
        SizedBox(
          height: MSXUIConstants.spacing12,
          width: double.infinity,
          child: Center(
            child: Container(
              width: MSXUIConstants.px_31,
              height: MSXUIConstants.px_3,
              decoration: BoxDecoration(
                color: context.cvColors().borderDefault,
                borderRadius: BorderRadius.circular(MSXUIConstants.radius999),
              ),
            ),
          ),
        ),
        const SizedBox(height: MSXUIConstants.commonPageMarginPro,),
        SizedBox(
          height: 40,
          child: MSXSymbolCurrencyChooseSearchWidget(
            onChanged: (value) {
              setState(() {
                if (value.isBlank) {
                  _currencyList = widget.currencyList;
                  return;
                }
                _currencyList = widget.currencyList
                    .filter((element) => element.first
                        .toUpperCase()
                        .contains(value.toUpperCase()))
                    .toList();
              });
            },
            controller: _searchController,
            hintText: widget.type == 1
                ? context.l10n().search_coin
                : context.l10n().spot_search_symbol,
          ),
        ),
        const SizedBox(
          height: MSXUIConstants.px_10,
        ),
        Expanded(
          child: MSXCurrencyListView(
              currencyList: _currencyList,
              defaultSelectedCurrencyId: widget.defaultSelectedCurrencyId,
              onItemTaped: widget.onItemTaped),
        )
      ],
    );
  }
}

class MSXCurrencyListView extends StatefulWidget {
  /// 币种列表 name  id
  final List<Pair<String, String?>> currencyList;

  ///  默认选择的币种 ID
  final String? defaultSelectedCurrencyId;

  final CallBackParam<Pair<String, String?>> onItemTaped;

  const MSXCurrencyListView(
      {super.key,
      required this.currencyList,
      required this.defaultSelectedCurrencyId,
      required this.onItemTaped});

  @override
  State<MSXCurrencyListView> createState() => MSX_CurrencyListViewState();
}

class MSX_CurrencyListViewState extends State<MSXCurrencyListView> {
  String? _selectedCurrencyId;

  @override
  void initState() {
    super.initState();
    _selectedCurrencyId = widget.defaultSelectedCurrencyId;
  }

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemBuilder: itemBuilder,
      shrinkWrap: true,
      itemCount: widget.currencyList.length,
    );
  }

  Widget? itemBuilder(BuildContext context, int index) {
    final item = widget.currencyList[index];
    final isSelected = item.second == _selectedCurrencyId;
    return InkWell(
      onTap: () {
        setState(() {
          _selectedCurrencyId = item.second;
        });
        widget.onItemTaped(item);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(
            vertical: MSXUIConstants.px_11, horizontal: MSXUIConstants.px_20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              item.first.toUpperCase(),
              style: context.font16().copyWith(
                  // color: isSelected
                  //     ? context.cvColors().main
                  //     : context.cvColors().textFirst),
                  //       style: context.font16().copyWith(
                  color: context.cvColors().textFirst,
                  fontWeight: FontWeight.w500),
            ),
            Visibility(
              visible: isSelected,
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxIconsCommonCheckedIcon,
                    noDark: true),
                colorFilter: ColorFilter.mode(
                    context.cvColors().textFirst,
                    BlendMode.srcATop),
              ),
            )
          ],
        ),
      ),
    );
  }
}
