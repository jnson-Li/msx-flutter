import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_early_warning_repository.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_k_line/msx_early_warning/msx_widget/msx_early_warning_item_widget.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXEarlyWarningAllSettingsPage extends StatefulWidget {
  const MSXEarlyWarningAllSettingsPage({super.key});

  @override
  State<MSXEarlyWarningAllSettingsPage> createState() =>
      MSX_EarlyWarningAllSettingsPageState();
}

class MSX_EarlyWarningAllSettingsPageState
    extends State<MSXEarlyWarningAllSettingsPage>
    with LifecycleAware, LifecycleMixin {
  final Map<String, MSXSpotMarketConfig> _spotMarketConfigs = {};
  final Map<String, MSXFuturesSymbolModel> _futuresMarketConfigs = {};

  bool _isEditing = false;

  final _refreshController = RefreshController(initialRefresh: false);

  List<MSXEarlyWarningItemModel>? _sourceList;

  List<MSXEarlyWarningSymbolModel>? _list;

  @override
  void initState() {
    super.initState();
    _getMarketConfig();
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        _getEarlyWarning();
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        break;
      case LifecycleEvent.pop:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _list;
    return PopScope(
      canPop: !_isEditing,
      onPopInvokedWithResult: (didPop, result) {
        // 编辑态拦截系统返回，只退出编辑，不关闭预警列表。
        if (!didPop && _isEditing) {
          _onPop();
        }
      },
      child: Scaffold(
        appBar: MSXJCAppBar(
          title: context.l10n().early_warning_all,
          onWillPop: () {
            if (_isEditing) {
              return _onPop();
            }
            return true;
          },
        ),
        body: Column(
          children: [
            Expanded(
              child: SmartRefresher(
                controller: _refreshController,
                onRefresh: _onRefresh,
                child: ListView.builder(
                    itemCount: list == null
                        ? 3
                        : list.isEmpty
                            ? 1
                            : list.length + (_isEditing ? 0 : 1),
                    itemBuilder: _itemBuilder),
              ),
            ),
            _bottomWidget(context),
          ],
        ),
      ),
    );
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    final list = _list;
    if (list == null) {
      return const MSXEarlyWarningSymbolShimmerWidget();
    } else if (list.isEmpty) {
      return const MSXEmptyDataWidget();
    } else {
      if (index == list.length) {
        return tipsWidget(context);
      }
      final model = list[index];
      return MSXEarlyWarningSymbolWidget(
        enableWidthSeparator: index != 0,
        model: model,
        onFold: () {
          setState(() {
            model.isFolded = !model.isFolded;
          });
        },
        onCheckAll: () {
          setState(() {
            model.changeCheckState(!model.isChecked);
          });
        },
        onCheck: (data) {
          setState(() {
            data.isChecked = !data.isChecked;
            int checkItems = 0;
            for (var item in model.items) {
              if (item.isChecked) {
                checkItems++;
              }
            }
            model.isChecked = checkItems == model.items.length;
          });
        },
        onDelete: (data) {
          final id = data.id;
          if (id != null) {
            _deleteEarlyWarning(ids: [id]);
          }
        },
      );
    }
  }

  Widget _bottomWidget(BuildContext context) {
    final list = _list;
    int checkItems = 0;
    bool isCheckAll = false;
    if (list != null) {
      int allItems = 0;
      for (var data in list) {
        allItems += data.items.length;
        for (var item in data.items) {
          if (item.isChecked) {
            checkItems++;
          }
        }
      }
      isCheckAll = allItems != 0 ? checkItems == allItems : false;
    }
    return Container(
      height: 64 + MediaQuery.of(context).padding.bottom,
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom),
      child: Offstage(
        offstage: list == null || list.isEmpty,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: _isEditing
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    InkWell(
                      onTap: () {
                        setState(() {
                          final list = _list;
                          if (list != null) {
                            for (var data in list) {
                              data.changeCheckState(!isCheckAll);
                            }
                          }
                        });
                      },
                      child: Row(
                        children: [
                          Padding(
                              padding: const EdgeInsets.only(right: 10),
                              child: SvgPicture.asset(
                                  isCheckAll
                                      ? MsximageAsset.assetSvgMsxQuotaSelectIcon
                                      : MsximageAsset.assetSvgMsxQuotaUnselectIcon,
                                  colorFilter: ColorFilter.mode(
                                      context.cvColors().textFirst,
                                      BlendMode.srcATop))),
                          Text(
                            context.l10n().all_select,
                            style: context
                                .h2()
                                .copyWith(fontWeight: MSXFontWeightXT.medium2),
                          ),
                        ],
                      ),
                    ),
                    InkWell(
                      onTap: () {
                        final list = _list;
                        List<int> ids = [];
                        if (list != null) {
                          for (var data in list) {
                            for (var item in data.items) {
                              if (item.isChecked) {
                                final id = item.id;
                                if (id != null) {
                                  ids.add(id);
                                }
                              }
                            }
                          }
                        }
                        if (ids.isNotEmpty) {
                          _deleteEarlyWarning(ids: ids);
                        }
                      },
                      child: Row(
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(right: 3),
                            child: SvgPicture.asset(
                              MsximageAsset.assetSvgMsxKEarlyWarningDelete,
                              width: 16,
                              height: 16,
                              colorFilter: ColorFilter.mode(
                                  checkItems == 0
                                      ? context
                                          .cvColors()
                                          .textDisable
                                      : context.cvColors().red,
                                  BlendMode.srcATop),
                            ),
                          ),
                          Text(
                            context.l10n().jc_delete,
                            style: context.h2().copyWith(
                                color: checkItems == 0
                                    ? context.cvColors().textDisable
                                    : context.cvColors().textIconBrandRed),
                          ),
                        ],
                      ),
                    ),
                  ],
                )
              : InkWell(
                  onTap: () {
                    _isEditing = true;
                    setState(() {
                      final list = _list;
                      if (list != null) {
                        for (var item in list) {
                          item.changeEditingState(true);
                        }
                      }
                    });
                  },
                  child: Container(
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color: context.cvColors().main,
                        border: Border.all(color: context.cvColors().main),
                        borderRadius: BorderRadius.circular(24)),
                    child: Text(
                      context.l10n().home_management,
                      style: context
                          .h3()
                          .copyWith(color: context.cvColors().textWhite),
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  /// 刷新
  void _onRefresh() {
    _getEarlyWarning();
  }

  /// 返回
  bool _onPop() {
    setState(() {
      _isEditing = false;
      final list = _list;
      if (list != null) {
        for (var item in list) {
          item.changeEditingState(false);
        }
      }
    });
    return false;
  }

  /// 整理数据
  void _disposalData() {
    final list = _sourceList;
    if (list != null) {
      Map<String, List<MSXEarlyWarningItemModel>> data = {};
      for (var item in list) {
        final symbolId = item.symbolId;
        if (symbolId != null) {
          List<MSXEarlyWarningItemModel> symbolCollect;
          final collect = data[symbolId.toString()];
          if (collect != null) {
            symbolCollect = collect;
          } else {
            symbolCollect = <MSXEarlyWarningItemModel>[];
          }
          symbolCollect.add(item);
          data[symbolId.toString()] = symbolCollect;
        }
      }

      List<MSXEarlyWarningSymbolModel> showList = [];
      for (var symbolId in data.keys) {
        final items = data[symbolId];
        if (items != null && items.isNotEmpty) {
          String? name;
          switch (items.first.bizType) {
            case 'SPOT':
              final spotConfig = _spotMarketConfigs[symbolId];
              if (spotConfig != null) {
                final symbol = spotConfig.symbol;
                if (symbol != null) {
                  name = MSXKlineMarketType.spot
                      .getSliderViewShowName(symbol, spotConfig: spotConfig);
                }
              }
              break;
            case 'FUTURES':
              final futuresConfig = _futuresMarketConfigs[symbolId];
              if (futuresConfig != null) {
                final symbol = futuresConfig.symbol;
                final symbolName = MSXKlineMarketType.uType.getSliderViewShowName(
                    symbol,
                    futuresConfig: futuresConfig);
                final typeName = MSXKlineMarketType.uType
                    .getPerpetualName(context, symbol, futuresConfig);
                name = '$symbolName $typeName';
              }
              break;
            default:
              break;
          }

          final static =
              _list?.firstOrNullWhere((element) => element.name == name);
          showList.add(MSXEarlyWarningSymbolModel(
              isFolded: static?.isFolded ?? false,
              name: name,
              items: data[symbolId] ?? []));
        }
      }
      setState(() {
        _list = showList;
      });
    }
  }

  /// 获取预警
  _getEarlyWarning() {
    MSXEarlyWarningRepository().getEarlyWarningList().then((value) {
      _refreshController.refreshCompleted();
      _sourceList =
          value?.map((e) => MSXEarlyWarningItemModel.fromModel(e)).toList();
      _disposalData();
    }).onError((error, stackTrace) {
      _refreshController.refreshFailed();
      logger.e(error.toString());
    });
  }

  /// 删除预警
  _deleteEarlyWarning({required List<int> ids}) {
    final successText = context.l10n().jc_operation_successful;
    MSXLoading.show();
    MSXEarlyWarningRepository().deleteEarlyWarning(ids: ids).then((value) {
      MSXLoading.dismiss();
      XCMToast.success(successText);
      _isEditing = false;
      _getEarlyWarning();
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
      logger.e(error.toString());
    });
  }

  /// 市场配置
  void _getMarketConfig() {
    // 现货市场配置
    final available = MSXSpotMarketConfigRepository().getAllMarketConfig();
    for (var element in available) {
      final id = element.id;
      if (id != null) {
        _spotMarketConfigs[id.toString()] = element;
      }
    }
    _disposalData();

    final futureUAvailable =
        MSXFuturesMarketConfigRepository().getAllMarketConfig(isUFutures: true);
    for (var element in futureUAvailable) {
      final id = element.id;
      _futuresMarketConfigs[id.toString()] = element;
    }

    // 币本位市场配置
    final futureCAvailable =
        MSXFuturesMarketConfigRepository().getAllMarketConfig(isUFutures: false);
    for (var element in futureCAvailable) {
      final id = element.id;
      _futuresMarketConfigs[id.toString()] = element;
    }
  }
}
