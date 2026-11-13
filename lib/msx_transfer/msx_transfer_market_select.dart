import 'package:collection/collection.dart';
import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_appbar_widget.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_widgets/msx_section_list_view.dart';
import 'package:msx/msx_apis/msx_transfer/msx_transfer_repository.dart';
import 'package:msx/msx_apis/msx_transfer/msx_margin_symbol_model.dart';
import 'package:msx/msx_transfer/msx_enum/msx_transfer_account_enum.dart';

class MSXTransferMarketSelectPage extends StatefulWidget {
  const MSXTransferMarketSelectPage(
      {Key? key,
      required this.fromAccount,
      required this.toAccount,
      this.transferRepository})
      : super(key: key);

  final String fromAccount;
  final String toAccount;
  final MSXTransferRepository? transferRepository;

  @override
  State<StatefulWidget> createState() {
    return MSX_TransferMarketSelectPage();
  }
}

class MSX_TransferMarketSelectPage extends State<MSXTransferMarketSelectPage> {
  MSXTransferRepository get _transferRepository =>
      widget.transferRepository ?? MSXTransferRepository();

  ScrollController controller = ScrollController();
  List<MSXMarginSymbolModel>? marketList = [];
  final TextEditingController searchController = TextEditingController();
  List<String> keys = [];
  List<List<MSXMarginSymbolModel>> sectionList = [];
  List<MSXMarginSymbolModel> searchMarketList = [];
  String searchText = '';

  @override
  void initState() {
    super.initState();
    _getMarketList();
  }

  void _getMarketList() async {
    try {
      /// 获取杠杆市场
      var list = await _transferRepository.getMarginSymbolList();
      if (list != null && list.isNotEmpty) {
        /// 获取账户币种列表
        List<String?>? currencyList = [];
        if (widget.fromAccount != MSXTransferAccountTag.Margin.value) {
          currencyList =
              await _transferRepository.getAccountList(widget.fromAccount);
        } else {
          currencyList =
              await _transferRepository.getAccountList(widget.toAccount);
        }
        marketList = await _transferRepository
            .getMarginAccountMarketList(list, currencyList);
        if (marketList != null && marketList!.isNotEmpty) {
          Map<String, List<MSXMarginSymbolModel>> tempSectionMap = {};
          List<String> tempKeys = [];
          for (int i = 0; i < marketList!.length; i++) {
            MSXMarginSymbolModel item = marketList![i];
            String firstC = (item.symbol?.characters.first ?? "").toLowerCase();
            List<MSXMarginSymbolModel> sectionList = tempSectionMap[firstC] ?? [];
            sectionList.add(item);
            sectionList = sectionList.sortedWith(sortBy);
            tempSectionMap[firstC] = sectionList;
          }
          tempKeys = tempSectionMap.keys
              .sorted((a, b) => a.toUpperCase().compareTo(b.toUpperCase()));
          List<List<MSXMarginSymbolModel>> tempSectionList = [];
          for (int i = 0; i < tempKeys.length; i++) {
            List<MSXMarginSymbolModel> list = tempSectionMap[tempKeys[i]] ?? [];
            tempSectionList.add(list);
          }
          setState(() {
            keys = tempKeys;
            sectionList = tempSectionList;
            keys.insert(0, '');
            sectionList.insert(0, []);
          });
        }
      }
    } catch (e) {
      logger.i(e.toString());
    }
  }

  int sortBy(MSXMarginSymbolModel a, MSXMarginSymbolModel b) {
    return (a.symbol ?? "").compareTo(b.symbol ?? "");
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: null,
        title: MSXSearchAppbar(
          needCancel: true,
          controller: searchController,
          cancelColor: context.cvColors().textIconBrandMain,
          hintText: context.l10n().wallet_search_market,
          onCancelTap: () {
            context.popHybrid();
          },
          onChanged: (text) {
            _searchTextChanged(text);
          },
        ),
      ),
      body: Column(
        children: [
          Expanded(
              child: Stack(
            children: [
              buildListSectionView(),
              Positioned(
                top: 0,
                bottom: 0,
                right: 0,
                child: buildIndexSection(),
              )
            ],
          ))
        ],
      ),
    );
  }

  Widget buildIndexSection() {
    if (searchText.isEmpty) {
      List<Widget> list = [];
      for (int i = 0; i < keys.length; i++) {
        Widget item = SizedBox(
          height: 15,
          child: Text(
            keys[i].toUpperCase(),
            style: context.h5(),
          ),
        );
        list.add(item);
      }

      return Center(
        child: GestureDetector(
          onVerticalDragDown: (details) {
            int i = details.localPosition.dy ~/ 15;
            double value = 150;
            for (int j = 0; j < i; j++) {
              value = value + sectionList[j].length * 56;
            }
            controller.jumpTo(value);
          },
          onVerticalDragUpdate: (details) {
            int i = details.localPosition.dy ~/ 15;
            double value = 150;
            for (int j = 0; j < i; j++) {
              value = value + sectionList[j].length * 56;
            }
            controller.jumpTo(value);
          },
          child: SizedBox(
            height: keys.length * 15,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              children: list,
            ),
          ),
        ),
      );
    } else {
      return const SizedBox();
    }
  }

  Widget buildListSectionView() {
    if (searchText.isEmpty) {
      return MSXSectionListView(
        headerPadding: EdgeInsets.zero,
        headerList: keys,
        itemList: sectionList,
        headerBuilder: (e) {
          return Padding(
            padding: const EdgeInsets.only(left: 16),
            child: Text(
              e.toUpperCase(),
              style: context.h7().copyWith(
                  color: context.cvColors().main,
                  fontWeight: MSXFontWeightXT.regular),
            ),
          );
        },
        itemBuilder: (section, row, e) {
          return _buildItem(section, row);
        },
        controller: controller,
      );
    } else {
      List<Widget> list = [];
      list.addAll(_buildSearchList());
      return ListView(
        children: list,
      );
    }
  }

  List<Widget> _buildSearchList() {
    List<Widget> list = [];
    for (int i = 0; i < searchMarketList.length; i++) {
      MSXMarginSymbolModel item = searchMarketList[i];
      list.add(_buildContentItem(item, i));
    }
    return list;
  }

  Widget _buildItem(int section, int row) {
    MSXMarginSymbolModel? item;
    if (sectionList.length == keys.length && sectionList.isNotEmpty) {
      item = sectionList[section][row];
    }
    return _buildContentItem(item, row);
  }

  Widget _buildContentItem(MSXMarginSymbolModel? item, int row) {
    return Stack(
      children: [
        InkWell(
          onTap: () {
            MSXMarginSymbolModel? coin = item;
            Navigator.of(context).pop(coin);
          },
          child: SizedBox(
            width: double.infinity,
            child: Padding(
              padding: const EdgeInsets.only(left: 16, top: 19, bottom: 19),
              child: Text(
                item?.symbol?.toUpperCase() ?? "",
                style: context
                    .h7()
                    .copyWith(color: context.cvColors().textFirst),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _searchTextChanged(String text) {
    searchText = text;
    if (marketList != null && marketList!.isNotEmpty) {
      List<MSXMarginSymbolModel> tempList = marketList!.filter(
        (element) {
          return (element.symbol ?? '')
              .toLowerCase()
              .contains(searchText.toLowerCase().toLowerCase());
        },
      ).toList();
      setState(() {
        searchMarketList = tempList;
      });
    }
  }
}
