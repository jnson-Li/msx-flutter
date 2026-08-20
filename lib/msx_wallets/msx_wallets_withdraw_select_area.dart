import 'package:dartx/dartx.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_apis/msx_wallest/msx_withdraw_repository.dart';
import 'package:msx/msx_upgrade/msx_localization_utils.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_appbar_widget.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_section_list_view.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_wallets/msx_models/msx_wallets_withdraw_model.dart';

class MSXWalletsWithdrawSelectArea extends StatefulWidget {
  const MSXWalletsWithdrawSelectArea({super.key});
  @override
  State<StatefulWidget> createState() {
    return MSX_WalletsWithdrawSelectArea();
  }
}

class MSX_WalletsWithdrawSelectArea extends State<MSXWalletsWithdrawSelectArea> {
  final TextEditingController searchController = TextEditingController();
  MSXCountry? country;

  String searchText = '';

  ScrollController controller = ScrollController();
  List<String> keys = [];

  List<List<MSXCountryItem>> sectionList = [];

  List<MSXCountryItem> seachList = [];

  @override
  void initState() {
    MSXWithdrawRepository().countryInfos().then((value) {
      setState(() {
        country = value;
        _disposeData(country?.countryList ?? [], country?.ipCountryId);
      });
    }, onError: (e) {
    });
    super.initState();
  }

  _disposeData(List<MSXCountryItem> countrys, num? defaultCountryId) async {
    List<MSXCountryItem> sortDatas = countrys.sortedWith((a, b) {
      return a.pinYinName.compareTo(b.pinYinName);
    });

    for (var element in sortDatas) {
      final lang = await MSXLocalizationUtils().getCurrentLan();
      if (lang != 'zh_CN') {
        element.name = element.nameEn;
      }
    }

    Map<String, List<MSXCountryItem>> tempSectionMap = {};
    List<String> tempKeys = [];

    MSXCountryItem? defaultCountry;

    for (int i = 0; i < sortDatas.length; i++) {
      MSXCountryItem item = sortDatas[i];
      if (item.id == defaultCountryId) {
        defaultCountry = item;
      }
      String firstC = item.firstChar;
      List<MSXCountryItem> sectionList = tempSectionMap[firstC] ?? [];

      sectionList.add(item);

      tempSectionMap[firstC] = sectionList;
    }
    tempKeys = tempSectionMap.keys
        .sorted((a, b) => a.toUpperCase().compareTo(b.toUpperCase()));

    List<List<MSXCountryItem>> tempSectionList = [];

    for (int i = 0; i < tempKeys.length; i++) {
      List<MSXCountryItem> list = tempSectionMap[tempKeys[i]] ?? [];
      tempSectionList.add(list);
    }
    if (defaultCountry != null) {
      sectionList.add([defaultCountry]);
      keys.add('#'); //代表显示当前国家
    }

    sectionList.addAll(tempSectionList);
    keys.addAll(tempKeys);

    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        backgroundColor: context.cvColors().bgFirst,
        appBar: MSXJCAppBar(
          title: context.l10n().withdraw_select_area,
          backgroundColor: context.cvColors().bgFirst,
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 16, right: 16),
              child: MSXSearchAppbar(
                needCancel: false,
                controller: searchController,
                hintText: context.l10n().jc_search,
                cancelColor: context.cvColors().textIconBrandMain,
                onCancelTap: () {
                  context.popHybrid();
                },
                onChanged: (text) {
                  _searchTextChanged(text);
                },
              ),
            ),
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
        ));
  }

  void _searchTextChanged(String text) {
    searchText = text.toLowerCase();
    List<MSXCountryItem> list = country?.countryList ?? [];

    seachList = list.filter((element) {
      String name = element.name ?? '';
      String des = element.des ?? '';
      String shortName = element.shortName ?? '';
      String code = "+${element.code ?? ''}";

      if (element.pinYinName.toLowerCase().contains(searchText) ||
          name.toLowerCase().contains(searchText) ||
          des.toLowerCase().contains(searchText) ||
          shortName.toLowerCase().contains(searchText) ||
          code.toLowerCase().contains(searchText)) {
        return true;
      }

      return false;
    }).toList();

    setState(() {});
  }

  Widget buildIndexSection() {
    if (searchText.isEmpty) {
      List<Widget> list = [];
      for (int i = 0; i < keys.length; i++) {
        Widget item = SizedBox(
          height: 15,
          child: Text(
            keys[i].toUpperCase(),
            style: context
                .h6()
                .copyWith(color: context.cvColors().textFirst),
          ),
        );
        list.add(item);
      }

      return Center(
        child: GestureDetector(
          onVerticalDragDown: (details) {
            int i = details.localPosition.dy ~/ 15;

            double value = 40;
            for (int j = 0; j < i; j++) {
              value = value + sectionList[j].length * 44;
            }
            controller.jumpTo(value);
          },
          onVerticalDragUpdate: (details) {
            int i = details.localPosition.dy ~/ 15;

            double value = 40;
            for (int j = 0; j < i; j++) {
              value = value + sectionList[j].length * 44;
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
          if (e == '#') {
            return Container(
              color: context.cvColors().bgFirst,
              height: 40,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                // mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 4, left: 16),
                    child: Text(
                      context.l10n().withdraw_location,
                      style: context.h4(),
                    ),
                  ),
                ],
              ),
            );
          }
          return Container(
            color: context.cvColors().bgFirst,
            height: 40,
            child: Container(
              color: context.cvColors().bgThird,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 4, left: 16),
                    child: Text(
                      e.toUpperCase(),
                      style: context.h2(),
                    ),
                  ),
                  Expanded(
                      child: Container(
                    color: context.cvColors().bgFirst,
                  ))
                ],
              ),
            ),
          );
        },
        itemBuilder: (section, row, e) {
          MSXCountryItem item = sectionList[section][row];
          return getContentItem(item);
        },
        controller: controller,
      );
    } else {
      List<Widget> list = [];
      list = seachList.map((e) => getContentItem(e)).toList();
      return ListView(
        children: list,
      );
    }
  }

  Widget getContentItem(MSXCountryItem item) {
    return InkWell(
      onTap: () {
        context.pop(item.code);
      },
      child: Container(
        padding: const EdgeInsets.only(left: 20, right: 20),
        height: 45,
        color: context.cvColors().bgFirst,
        child: Column(
          children: [
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      SizedBox(
                        width: 24,
                        height: 24,
                        child: MSXJCNetWorkImage(
                          item.nationalFlagIcon ?? '',
                          isCircle: true,
                          fit: BoxFit.fill,
                          placeholderWidget: Container(
                            color: context.cvColors().bgThird,
                          ),
                        ),
                      ),
                      const SizedBox(
                        width: 8,
                      ),
                      Text(
                        item.name ?? '',
                        style: context.h3().copyWith(
                            color: context.cvColors().textFirst),
                      ),
                    ],
                  ),
                  Text(
                    '+${item.code ?? ''}',
                    style: context.h3().copyWith(
                        color: context.cvColors().textDisable),
                  )
                ],
              ),
            ),
            Container(
              height: 1,
              color: context.cvColors().bgThird,
            )
          ],
        ),
      ),
    );
  }
}
