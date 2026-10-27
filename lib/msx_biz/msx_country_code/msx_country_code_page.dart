import 'dart:io';

import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:flutter_sticky_header/flutter_sticky_header.dart';
import 'package:flutter_svg/svg.dart';
import 'package:msx/msx_biz/msx_country_code/msx_country_cache_manager.dart';
import 'package:msx/msx_biz/msx_country_code/msx_enum/msx_country_code_enum.dart';
import 'package:msx/msx_biz/msx_country_code/msx_model/msx_country_code_model.dart';
import 'package:msx/msx_biz/msx_country_code/msx_widget/msx_az_list_index_bar.dart';
import 'package:msx/msx_biz/msx_country_code/msx_widget/msx_country_flag_widget.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:go_router/go_router.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:scrollview_observer/scrollview_observer.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_enum/msx_identity_verification_enum.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_router/msx_identity_verification_routers.dart';
import 'package:msx/generated/jc_assets.dart';

import '../../msx_common/msx_textfield_widget.dart';

class MSXCountryCodePage extends StatefulWidget {
  const MSXCountryCodePage({
    super.key,
    required this.behavior,
    this.isOnlyLocation = false,
    this.bizType,
    this.onSelect,
  });

  /// 业务类型
  final MSXUserBehavior behavior;

  /// 只显示国家
  final bool isOnlyLocation;

  /// 业务 ‘kycAuth’ 从原生界面跳转时使用
  final String? bizType;

  /// 选择国家
  final ValueChanged<MSXCountry>? onSelect;

  @override
  State<MSXCountryCodePage> createState() => MSX_CountryCodePageState();
}

class MSX_CountryCodePageState extends State<MSXCountryCodePage> {
  final ScrollController _scrollController = ScrollController();
  late SliverObserverController _observerController;
  //cici: refresh
  final RefreshController _refreshController =
      RefreshController(initialRefresh: false);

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

  @override
  void initState() {
    super.initState();
    _observerController =
        SliverObserverController(controller: _scrollController);
    _refreshController.loadNoData();
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      _onRefresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
          title: widget.isOnlyLocation
              ? context.l10n().choose_city_area
              : context.l10n().select_country_code),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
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
          Expanded(
            child: _searchText.isEmpty
                ? _buildSliverBody(context)
                : _buildListBody(context),
          ),
        ],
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
          child: SmartRefresher(
            controller: _refreshController,
            enablePullUp: false,
            enablePullDown: true,
            onRefresh: _onRefresh,
            child: CustomScrollView(
              controller: _scrollController,
              slivers: _countryList.mapIndexed((index, element) {
                return _buildSliver(index: index, model: element);
              }).toList(),
            ),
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
      padding: const EdgeInsets.symmetric(horizontal: 16),
      color: group == '#'
          ? Colors.transparent
          : context.cvColors().bgCommonQuaternary,
      child: Text(
        group == '#' ? context.l10n().withdraw_location : group,
        style: group == '#'
            ? context
                .font16()
                .copyWith(color: context.cvColors().textFirst)
            : context
                .font16()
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
          if (widget.bizType == 'kycAuth') {
            context.pushReplacement(
                '${MSXIdentityVerificationRouters.identityVerificationMain}?authType=${MSXIdentityVerificationAuthType.personal.value}',
                extra: country);
          } else {
            final onSelect = widget.onSelect;
            if (onSelect != null) {
              onSelect.call(country);
            } else {
              context.pop(country);
            }
          }
        }
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Container(
          height: 52,
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: context.cvColors().bgStrokePrimaryLine,
                width: 1,
              ),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  // 国家国旗区域：优先加载内置本地高清国旗（230个国家），无本地资源时尝试远端图片并降级中性占位图
                  MSXCountryFlagWidget.fromCountry(
                    item.data,
                    width: 24,
                    height: 24,
                    fit: BoxFit.fill,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    item.data?.name ?? '',
                    style: context.h3().copyWith(fontWeight: FontWeight.w500),
                  ),
                ],
              ),
              Offstage(
                offstage: widget.isOnlyLocation,
                child: Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: Text(
                    '+${item.data?.code ?? ''}',
                    style: context.h3().copyWith(
                        color: context.cvColors().textSecond),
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

  /// 刷新
  void _onRefresh() {
    _getData();
  }

  /// 获取数据
  void _getData() {
    MSXLoading.show();
    MSXCountryCacheManager()
        .getCountryInfo(behavior: widget.behavior)
        .then((value) {
      MSXLoading.dismiss();
      _refreshController.refreshCompleted();
      _generateData(value);
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
      _refreshController.refreshFailed();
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

  /// 搜索更新：支持按拼音、国家名称、国家代码（如 MO/CN）、本地名称（如 澳門）及电话区号综合检索
  void _updateSearchText(String text) {
    final query = text.trim().toLowerCase();
    _searchList = _sourceList.filter((element) {
      final sortKeyContains =
          element.sortKey?.toLowerCase().contains(query) ?? false;
      final nameContains =
          element.data?.name?.toLowerCase().contains(query) ?? false;
      final shortNameContains =
          element.data?.shortName?.toLowerCase().contains(query) ?? false;
      final desContains =
          element.data?.des?.toLowerCase().contains(query) ?? false;
      final codeContains =
          element.data?.code?.toLowerCase().contains(query) ?? false;

      return sortKeyContains ||
          nameContains ||
          shortNameContains ||
          desContains ||
          codeContains;
    }).toList();
    setState(() {
      _searchText = text;
    });
  }
}
