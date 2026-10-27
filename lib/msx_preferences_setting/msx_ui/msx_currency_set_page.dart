import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_search_box_widget.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXCurrencySetPage extends StatefulWidget {
  const MSXCurrencySetPage({Key? key}) : super(key: key);

  @override
  MSXCurrencySetPageState createState() => MSXCurrencySetPageState();
}

class MSXCurrencySetPageState extends State<MSXCurrencySetPage> {
  late List<MSXCurrencyModel> list;
  late List<MSXCurrencyModel> filteredList; // 添加过滤后的列表
  String searchText = "";

  String? currentCurrencyKeyValue;

  @override
  void initState() {
    super.initState();
    list = MSXCurrencyModel.getAllCurrency();
    filteredList = list;
    currentCurrencyKeyValue = MSXConvertRepository().currency;
  }

  // 搜索语言
  void _filterLanguages(String query) {
    setState(() {
      searchText = query;
      if (query.isEmpty) {
        filteredList = list;
      } else {
        filteredList = list.where((language) {
          return language.content.toLowerCase().contains(query.toLowerCase()) ||
              language.key.toLowerCase().contains(query.toLowerCase());
        }).toList();
      }
    });
  }

  // 清除搜索方法
  void _clearSearch() {
    setState(() {
      searchText = "";
      filteredList = list;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().user_center_pricing_method,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: MSXSearchBoxWidget(
              hintText: context.l10n().jc_search,
              onChange: (value) {
                _filterLanguages(value);
              },
              onCleanComplete: (value) {
                _clearSearch();
              },
            ),
          ),
          Expanded(
            child: filteredList.isEmpty
                ? const MSXEmptyDataWidget()
                : ListView.builder(
                    itemBuilder: _itemBuilder,
                    shrinkWrap: true,
                    itemCount: filteredList.length,
                  ),
          ),
        ],
      ),
    );
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    final item = filteredList[index];
    return InkWell(
      onTap: () {
        setState(() {
          currentCurrencyKeyValue = item.content;
        });
        context.popHybrid(item);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        height: 56,
        alignment: Alignment.center,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SvgPicture.asset(
                  item.icon,
                  width: 24,
                  height: 24,
                ),
                const SizedBox(width: 8),
                Text(
                  item.content,
                  style: context.cvColors().textFirst.s16W400,
                ),
              ],
            ),
            Visibility(
                visible: currentCurrencyKeyValue == item.content,
                child: SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxIconsCommonCheckedIconV2),
                    width: 20,
                    height: 20))
          ],
        ),
      ),
    );
  }
}

class MSXCurrencyModel {
  String key;
  String icon;
  String content;

  MSXCurrencyModel({required this.key, required this.icon, required this.content});

  static List<MSXCurrencyModel> getAllCurrency() {
    return [
      MSXCurrencyModel(
          key: 'usd', icon: MsximageAsset.assetSvgMsxIconsUsdIcon, content: 'USD'),
      MSXCurrencyModel(
          key: 'krw', icon: MsximageAsset.assetSvgMsxIconsKrwIcon, content: 'KRW'),
      MSXCurrencyModel(
          key: 'inr', icon: MsximageAsset.assetSvgMsxIconsInrIcon, content: 'INR'),
      MSXCurrencyModel(
          key: 'idr', icon: MsximageAsset.assetSvgMsxIconsIdrIcon, content: 'IDR'),
      MSXCurrencyModel(
          key: 'cny', icon: MsximageAsset.assetSvgMsxIconsCnyIcon, content: 'CNY'),
      MSXCurrencyModel(
          key: 'hkd', icon: MsximageAsset.assetSvgMsxIconsHkdIcon, content: 'HKD'),
      MSXCurrencyModel(
          key: 'jpy', icon: MsximageAsset.assetSvgMsxIconsJpyIcon, content: 'JPY'),
      MSXCurrencyModel(
          key: 'eur', icon: MsximageAsset.assetSvgMsxIconsEurIcon, content: 'EUR'),
      MSXCurrencyModel(
          key: 'try', icon: MsximageAsset.assetSvgMsxIconsTryIcon, content: 'TRY'),

      MSXCurrencyModel(
          key: 'vnd', icon: MsximageAsset.assetSvgMsxIconsVndIcon, content: 'VND'),

      MSXCurrencyModel(
          key: 'thb', icon: MsximageAsset.assetSvgMsxIconsThbIcon, content: 'THB'),

      MSXCurrencyModel(
          key: 'myr', icon: MsximageAsset.assetSvgMsxIconsMyrIcon, content: 'MYR'),

      // MSXCurrencyModel(
      //     key: 'fil', icon: MsximageAsset.assetSvgMsxIconsPhpIcon, content: 'PHP'),
      // MSXCurrencyModel(
      //     key: 'km', icon: MsximageAsset.assetSvgMsxIconsKhrIcon, content: 'KHR'),
      // MSXCurrencyModel(
      //     key: 'ms', icon: MsximageAsset.assetSvgMsxIconsMyrIcon, content: 'MYR'),
    ];
  }
}
