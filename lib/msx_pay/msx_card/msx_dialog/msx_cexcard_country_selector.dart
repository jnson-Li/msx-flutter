import 'dart:io';

import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:flutter_sticky_header/flutter_sticky_header.dart';
import 'package:flutter_svg/svg.dart';
import 'package:msx/msx_biz/msx_country_code/msx_country_cache_manager.dart';
import 'package:msx/msx_biz/msx_country_code/msx_enum/msx_country_code_enum.dart';
import 'package:msx/msx_biz/msx_country_code/msx_model/msx_country_code_model.dart';
import 'package:msx/msx_biz/msx_country_code/msx_widget/msx_az_list_index_bar.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:scrollview_observer/scrollview_observer.dart';

import '../../../msx_common/msx_textfield_widget.dart';

/// 显示 JuCard 国家选择 Dialog
/// [behavior] 业务类型
/// [isOnlyLocation] 是否只显示国家，不显示编号
Future<MSXCountry?> showJucardCountrySelector(
  BuildContext context, {
  MSXUserBehavior behavior = MSXUserBehavior.all,
  bool isOnlyLocation = false,
}) {
  return showModalBottomSheet<MSXCountry>(
    isScrollControlled: true,
    isDismissible: true,
    context: context,
    barrierColor: context.cvColors().toastBackground,
    backgroundColor: context.cvColors().bgFirst,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (context) {
      return MSXcardCountrySelector(
        behavior: behavior,
        isOnlyLocation: isOnlyLocation,
      );
    },
  );
}

class MSXcardCountrySelector extends StatefulWidget {
  const MSXcardCountrySelector({
    super.key,
    required this.behavior,
    this.isOnlyLocation = false,
  });

  /// 业务类型
  final MSXUserBehavior behavior;

  /// 只显示国家
  final bool isOnlyLocation;

  @override
  State<MSXcardCountrySelector> createState() => MSX_JucardCountrySelectorState();
}

class MSX_JucardCountrySelectorState extends State<MSXcardCountrySelector> {
  final ScrollController _scrollController = ScrollController();
  late SliverObserverController _observerController;

  final _indexBarContainerKey = GlobalKey();
  final Map<int, BuildContext> _sliverContextMap = {};

  /// 源数据
  List<MSXCountrySortModel> _sourceList = [];

  /// 分组的列表数据
  List<MSXCountryModel> _countryList = [];

  /// 搜索字段
  String _searchText = '';

  /// 搜索列表数据
  List<MSXCountrySortModel> _searchList = [];

  /// 是否正在加载
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _observerController = SliverObserverController(controller: _scrollController);
    _loadData();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  /// 加载数据
  void _loadData() {
    setState(() {
      _isLoading = true;
    });

    MSXCountryCacheManager()
        .getCountryInfo(behavior: widget.behavior)
        .then((value) {
      _generateData(value);
      setState(() {
        _isLoading = false;
      });
    }).onError((error, stackTrace) {
      setState(() {
        _isLoading = false;
      });
      logger.e(error.toString());
    });
  }

  void _generateData(MSXCountryInfoModel? sourceData) {
    List<MSXCountrySortModel> sourceList = [];
    List<MSXCountryModel> result = [];

    final list = sourceData?.countryList;
    if (list != null) {
      final data = list
          .map((e) => MSXCountrySortModel.fromCountry(e))
          .toList()
          .sortedBy((element) => element.sortKey ?? '');
      sourceList = data;

      /// ip位置/推荐的国家
      int? defaultId = sourceData?.ipCountryId ?? sourceData?.defaultCountryId;
      if (defaultId != null) {
        final defaultCountry =
            data.firstOrNullWhere((element) => element.data?.id == defaultId);
        if (defaultCountry != null) {
          result.add(MSXCountryModel(section: '#', countries: [defaultCountry]));
        }
      }

      /// 普通国家分组
      Map<String, List<MSXCountrySortModel>> mapData = {};
      var tempList = <MSXCountrySortModel>[];
      for (var model in data) {
        final firstKey = model.firstKey;
        if (firstKey != null) {
          if (mapData[firstKey] == null) {
            tempList = [model];
          } else {
            tempList.add(model);
          }
          mapData[firstKey] = tempList;
        }
      }
      final keys = mapData.keys.toList().sorted();
      for (var key in keys) {
        result.add(MSXCountryModel(
          section: key,
          countries: mapData[key]?.toList().mapNotNull((e) => e).toList() ?? [],
        ));
      }
    }
    _sourceList = sourceList;
    setState(() {
      _countryList = result;
    });
  }

  /// 搜索更新
  void _updateSearchText(String text) {
    _searchList = _sourceList.filter((element) {
      final sortKeyContains =
          element.sortKey?.toLowerCase().contains(text.toLowerCase()) ?? false;
      final nameContains =
          element.data?.name?.toLowerCase().contains(text.toLowerCase()) ??
              false;
      if (widget.isOnlyLocation) {
        return sortKeyContains || nameContains;
      } else {
        final codeContains =
            element.data?.code?.toLowerCase().contains(text.toLowerCase()) ??
                false;
        return sortKeyContains || nameContains || codeContains;
      }
    }).toList();
    setState(() {
      _searchText = text;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 顶部拖动指示器
            SizedBox(
              height: 16.0,
              child: Center(
                child: SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
                ),
              ),
            ),
            // 标题
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  widget.isOnlyLocation
                      ? context.l10n().choose_city_area
                      : context.l10n().select_country_code,
                  style: context.cvColors().textFirst.s18W600,
                ),
              ),
            ),
            // 搜索框
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: MSXTextFieldWidget(
                height: 40,
                borderRadius: BorderRadius.circular(20),
                hintText: context.l10n().jc_search,
                prefixIcon: Container(
                  margin: const EdgeInsets.only(right: 8),
                  child: SvgPicture.asset(
                    context.assetNoDark(MsximageAsset.assetSvgMsxIconsIconSearch),
                    width: 16,
                    height: 16,
                    colorFilter: ColorFilter.mode(
                      context.cvColors().textThird,
                      BlendMode.srcATop,
                    ),
                  ),
                ),
                onChanged: _updateSearchText,
              ),
            ),
            // 列表内容
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _searchText.isEmpty
                      ? _buildSliverBody(context)
                      : _buildListBody(context),
            ),
          ],
        ),
      ),
    );
  }

  /// 分组列表
  Widget _buildSliverBody(BuildContext context) {
    return Stack(
      children: [
        SliverViewObserver(
          controller: _observerController,
          sliverContexts: () {
            return _sliverContextMap.values.toList();
          },
          child: CustomScrollView(
            controller: _scrollController,
            slivers: _countryList.mapIndexed((index, element) {
              return _buildSliver(index: index, model: element);
            }).toList(),
          ),
        ),
        Positioned(
          top: 0,
          right: 0,
          bottom: 0,
          child: _buildIndexBar(context),
        ),
      ],
    );
  }

  /// 分组指示器
  Widget _buildIndexBar(BuildContext context) {
    final sections = _countryList.map((e) => e.section).toList();
    return Container(
      padding: EdgeInsets.only(right: Platform.isAndroid ? 10 : 0),
      key: _indexBarContainerKey,
      width: 25,
      alignment: Alignment.center,
      child: MSXAzListIndexBar(
        parentKey: _indexBarContainerKey,
        symbols: sections,
        onSelectionUpdate: (index, cursorOffset) {
          final sliverContext = _sliverContextMap[index];
          if (sliverContext == null) return;
          _observerController.jumpTo(index: 0, sliverContext: sliverContext);
        },
        onSelectionEnd: () {},
      ),
    );
  }

  // 分组
  Widget _buildSliver({required int index, required MSXCountryModel model}) {
    final countries = model.countries;
    return SliverStickyHeader(
      header: _groupSeparatorBuilder(model.section),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, itemIndex) {
            if (_sliverContextMap[index] == null) {
              _sliverContextMap[index] = context;
            }
            return _itemBuilder(context, countries[itemIndex]);
          },
          childCount: countries.length,
        ),
      ),
    );
  }

  /// 分组头 widget
  Widget _groupSeparatorBuilder(String group) {
    return Container(
      height: 28,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      color: group == '#'
          ? Colors.transparent
          : context.cvColors().bgSecond,
      child: Text(
        group == '#' ? context.l10n().withdraw_location : group,
        style: group == '#'
            ? context
                .font12()
                .copyWith(color: context.cvColors().textFirst)
            : context
                .font12()
                .copyWith(color: context.cvColors().textFirst),
      ),
    );
  }

  // 单条数据
  Widget _itemBuilder(BuildContext context, MSXCountrySortModel item) {
    return InkWell(
      onTap: () {
        final country = item.data;
        if (country != null) {
          Navigator.of(context).pop(country);
        }
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16,vertical: 16),
        child: Container(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  SizedBox(
                    width: 28,
                    height: 28,
                    child: MSXJCNetWorkImage(
                      item.data?.nationalFlagIcon ?? '',
                      fit: BoxFit.fill,
                      placeholderWidget:
                      SvgPicture.asset(MsximageAsset.assetSvgMsxIconsCoinDefault),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    item.data?.name ?? '',
                    style: context.cvColors().textFirst.s16W500,
                  ),
                ],
              ),
              Offstage(
                offstage: widget.isOnlyLocation,
                child: Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: Text(
                    '+${item.data?.code ?? ''}',
                    style: context.cvColors().textThird.s14W400,
                  ),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  /// 搜索列表
  Widget _buildListBody(BuildContext context) {
    return ListView.builder(
      itemBuilder: _listItemBuilder,
      itemCount: _searchList.isEmpty ? 1 : _searchList.length,
    );
  }

  Widget _listItemBuilder(context, index) {
    if (_searchList.isEmpty) {
      return const MSXEmptyDataWidget();
    } else {
      return _itemBuilder(context, _searchList[index]);
    }
  }
}
