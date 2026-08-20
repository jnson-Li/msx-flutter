import 'package:go_router/go_router.dart';

import 'package:msx/msx_home_futures/msx_commons/msx_futures_ui_common.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';

/// 选择交易对
void showCalculatorSelectSymbolDialog(
  BuildContext context, {
  required MSXCalculatorSelectSymbolDialog dialog,
}) {
  showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      useSafeArea: false,
      enableDrag: true,
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return dialog;
      });
}

class MSXCalculatorSelectSymbolDialog extends ConsumerStatefulWidget {
  const MSXCalculatorSelectSymbolDialog({
    super.key,
    required this.coinType,
    required this.onTapSymbol,
  });

  final MSXKlineMarketType coinType;
  final Function(MSXFuturesSymbolModel) onTapSymbol;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      MSX_CalculatorSelectSymbolDialogState();
}

class MSX_CalculatorSelectSymbolDialogState
    extends ConsumerState<MSXCalculatorSelectSymbolDialog> {
  final _searchController = TextEditingController();
  List<MSXFuturesSymbolModel> _allListData = [];
  List<MSXFuturesSymbolModel> _searchListData = [];

  @override
  void initState() {
    super.initState();
    final list =
        ref.read(futuresStateProvider(type: widget.coinType)).allSymbolList;
    _allListData =
        list.map((e) => MSXFuturesSymbolModel.fromNativeModel(e)).toList();
    _searchListData = _allListData;
  }

  @override
  Widget build(BuildContext context) {
    return _body();
  }

  void _refreshSearchListData() {
    final searchText = _searchController.text;
    List<MSXFuturesSymbolModel> list = [];

    if (searchText.isNotEmpty && _allListData.isNotEmpty) {
      list = _allListData.where((e) {
        final s = e.symbol.toUpperCase();
        bool flag = s.contains(searchText.toUpperCase());
        return flag;
      }).toList();
    } else {
      list = _allListData;
    }

    setState(() {
      _searchListData = list;
    });
  }

  Widget _body() {
    var screenHeight = MediaQuery.of(context).size.height;
    return Container(
      height: screenHeight * 0.9,
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      decoration: BoxDecoration(
          color: context.cvColors().bgFirst,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(10))),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 6),
            alignment: Alignment.center,
            width: 33,
            height: 4,
            color: context.cvColors().bgSecond,
            // child: InkWell(
            //   onTap: () {
            //     Navigator.of(context).pop();
            //   },
            //   child: Image.asset(
            //       width: 20,
            //       height: 20,
            //       context.asset(MsximageAsset.assetWebpMsxIconsSearchCleanIcon)),
            // ),
          ),
          SizedBox(
            height: 48,
            child: Center(
                child: Text(
              context.l10n().copytrade_choose_symbol,
              textAlign: TextAlign.center,
              style: context.font16().copyWith(
                  fontWeight: MSXFontWeightXT.w500,
                  color: context.cvColors().textFirst),
            )),
          ),
          _searchBar(),
          SizedBox(height: 12),
          Expanded(
            child: _listWidget(),
          ),
        ],
      ),
    );
  }

  Widget _searchBar() {
    const border = InputBorder.none;
    return Container(
      margin: const EdgeInsets.only(top: 6, bottom: 6),
      height: 36,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: context.cvColors().inputBackground,
        borderRadius: BorderRadius.circular(18.0),
      ),
      child: TextField(
        enabled: true,
        controller: _searchController,
        focusNode: null,
        style: context
            .font16()
            .copyWith(color: context.cvColors().textFirst),
        textAlign: TextAlign.start,
        cursorColor: context.cvColors().main,
        onTap: () {},
        onChanged: (value) {
          _refreshSearchListData();
        },
        decoration: InputDecoration(
          contentPadding: const EdgeInsets.all(0),
          isCollapsed: true,
          alignLabelWithHint: true,
          hintText: context.l10n().spot_search_symbol,
          hintStyle: context
              .font16()
              .copyWith(color: context.cvColors().textDisable),
          suffixIconConstraints: const BoxConstraints(maxHeight: 20),
          prefixIconConstraints: const BoxConstraints(maxHeight: 20),
          prefixIcon: Container(
            margin: const EdgeInsets.only(left: 12, right: 6),
            child: SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxQuotaSearchIcon, noDark: true),
              colorFilter: ColorFilter.mode(
                context.cvColors().iconFillColor,
                BlendMode.srcATop,
              ),
            ),
          ),
          suffixIcon: Padding(
            padding: const EdgeInsets.only(
              left: 16.0,
              right: 12,
            ),
            child: InkWell(
              child: Image.asset(
                  width: 16,
                  height: 16,
                  context.asset(MsximageAsset.assetWebpMsxIconsSearchCleanIcon)),
              onTap: () {
                _searchController.clear();
                setState(() {});
              },
            ),
          ),
          border: border,
          enabledBorder: border,
          focusedBorder: border,
          disabledBorder: border,
        ),
      ),
    );
  }

  Widget _listWidget() {
    return ListView.builder(
      itemCount: _searchListData.length,
      shrinkWrap: true,
      itemBuilder: (context, index) {
        final symbolM = _searchListData[index];
        final name = symbolM.singleShowName(context);
        return InkWell(
          onTap: () {
            widget.onTapSymbol(symbolM);
            context.pop();
          },
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            minTileHeight: 48,
            title: Text(
              name,
              style: context.font15().copyWith(
                  fontWeight: MSXFontWeightXT.w500,
                  color: context.cvColors().textFirst),
            ),
          ),
        );
      },
    );
  }
}
