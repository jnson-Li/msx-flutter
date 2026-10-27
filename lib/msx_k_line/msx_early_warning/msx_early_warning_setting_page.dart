import 'package:dartx/dartx.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_early_warning_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_k_line/msx_early_warning/msx_enum/msx_early_warning_enum.dart';
import 'package:msx/msx_k_line/msx_early_warning/msx_widget/msx_early_warning_item_widget.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_item_choose_dialog.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:r_dotted_line_border/r_dotted_line_border.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_config_repository.dart';
import '../../msx_common/msx_textfield_widget.dart';

class MSXEarlyWarningSettingPage extends StatefulWidget {
  const MSXEarlyWarningSettingPage({super.key, required this.marketType, required this.symbol});

  /// 市场类型 1:现货、2:U本位、3:U本位交割、4:预测合约、5:币本位、6:币本位交割、7:U本位模拟、8:币本位模拟、9:杠杆
  final MSXKlineMarketType marketType;

  /// 市场名
  final String symbol;

  @override
  State<MSXEarlyWarningSettingPage> createState() => MSX_EarlyWarningSettingPageState();
}

class MSX_EarlyWarningSettingPageState extends State<MSXEarlyWarningSettingPage>
    with LifecycleAware, LifecycleMixin
    implements MSXTickerListener {
  bool _isPermissionAccepted = true;

  late MSXTickerRepository _tickerRepository;

  MSXTickerModel? _ticker;

  /// 现货市场配置
  MSXSpotMarketConfig? _spotMarketConfig;

  /// 合约市场配置
  MSXFuturesSymbolModel? _futuresMarketConfig;

  MSXEarlyWarningType _type = MSXEarlyWarningType.priceIs;

  final TextEditingController _editController = TextEditingController();

  bool _repeatEnabled = false;

  List<MSXEarlyWarningItemModel>? _currentEarlyWarningList;

  // 是否设置过默认值
  bool _isSetDefaultValue = false;

  @override
  void initState() {
    super.initState();
    switch (widget.marketType) {
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.margin:
        _tickerRepository = MSXSpotTickerRepository(delegate: this);
        break;
      default:
        _tickerRepository = MSXFuturesTickerRepository(type: widget.marketType, delegate: this);
        break;
    }
    _getMarketConfig();
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        _isSetDefaultValue = false;
        break;
      case LifecycleEvent.visible:
        _getNotificationPermissions();
        _startWsFollow();
        _getEarlyWarning();
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        _stopWsFollow();
        break;
      case LifecycleEvent.pop:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Scaffold(
        appBar: MSXJCAppBar(
          title: context.l10n().early_warning_title,
          actions: [
            InkWell(
              onTap: () {
                FocusManager.instance.primaryFocus?.unfocus();
                context.push(MSXRouterManifest.earlyWarningAllSettingsPath);
              },
              child: Text(
                context.l10n().all,
                style: context.h2().copyWith(fontWeight: MSXFontWeightXT.medium2, fontSize: 17),
              ),
            ),
          ],
        ),
        body: SingleChildScrollView(
          child: Column(
            children: [
              _notificationPermissionsWidget(context),
              _settingWidget(context),
              const MSXCommonDividerLine(),
              _currentEarlyWarningWidget(context),
              _tipsWidget(context),
            ],
          ),
        ),
      ),
    );
  }

  /// 通知关闭提醒
  Widget _notificationPermissionsWidget(BuildContext context) {
    return Offstage(
      offstage: _isPermissionAccepted,
      child: InkWell(
        onTap: () {
          hostAppRepository.hostAppInfoApi.openSystemNotificationSetting();
        },
        child: Container(
          color: context.cvColors().mainA10,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  context.l10n().early_warning_notification_tips,
                  style: context.h4().copyWith(
                        color: context.cvColors().main,
                        fontWeight: MSXFontWeightXT.medium,
                      ),
                ),
              ),
              SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxIconsRightArrowIcon, noDark: true),
                width: 6,
                height: 10,
                colorFilter: ColorFilter.mode(context.cvColors().main, BlendMode.srcIn),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 设置
  Widget _settingWidget(BuildContext context) {
    String marketName;
    int? pricePrecision;
    String? priceUnit;
    if (widget.marketType == MSXKlineMarketType.spot || widget.marketType == MSXKlineMarketType.margin) {
      marketName =
          widget.marketType.getSliderViewShowName(widget.symbol, spotConfig: _spotMarketConfig);
      pricePrecision = _spotMarketConfig?.pricePrecision;
      final quote = _spotMarketConfig?.quoteCurrency;
      if (quote != null) {
        final config = MSXCurrencyConfigRepository().getCurrencyConfig(currency: quote);
        priceUnit = config?.displayName;
      }
    } else {
      final symbolName = widget.marketType
          .getSliderViewShowName(widget.symbol, futuresConfig: _futuresMarketConfig);
      final typeName =
          widget.marketType.getPerpetualName(context, widget.symbol, _futuresMarketConfig);
      marketName = '$symbolName $typeName';
      pricePrecision = _futuresMarketConfig?.pricePrecision;
      priceUnit = _futuresMarketConfig?.quoteCoin.toUpperCase();
    }
    final price = _ticker?.close
        ?.toDecimalString(minDigits: pricePrecision ?? 0, scale: pricePrecision ?? 18);
    final rate = _ticker?.changeRate?.toDouble();

    String hintText;
    String suffix;
    List<TextInputFormatter>? inputFormatters = [
      FilteringTextInputFormatter.deny('-'),
    ];
    switch (_type) {
      case MSXEarlyWarningType.priceIs:
      case MSXEarlyWarningType.priceGreaterThan:
      case MSXEarlyWarningType.priceLessThan:
        if (pricePrecision != null) {
          const regexPart = r'^-?\d*[\.\,]?\d{0,';
          final regexString = "$regexPart$pricePrecision}";
          inputFormatters.add(FilteringTextInputFormatter.allow(RegExp(regexString)));
        }
        hintText = context.l10n().jc_enter_price;
        suffix = priceUnit ?? '-';
        break;
      case MSXEarlyWarningType.rateGreaterThan:
      case MSXEarlyWarningType.rateLessThan:
        const regexString = r'^-?\d*[\.\,]?\d{0,2}';
        inputFormatters = [FilteringTextInputFormatter.allow(RegExp(regexString))];
        hintText = context.l10n().futures_tracking_ratio_tips;
        suffix = '%';
        break;
    }

    bool isEnableAdd = _editController.text.isNotEmpty;
    return Column(
      children: [
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                marketName,
                style: context.h2(),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    price ?? '--',
                    style: context.h7(),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    rate != null
                        ? '${rate < 0 ? '' : '+'}${(rate * 100).toDecimalString(minDigits: 2, scale: 2)}%'
                        : '--',
                    style: context.h5().copyWith(
                        color: rate != null
                            ? rate < 0
                                ? context.cvColors().negative
                                : context.cvColors().positive
                            : context.cvColors().positive,
                        fontWeight: MSXFontWeightXT.medium),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const MSXCommonDividerLine(),
        const SizedBox(height: 20),
        InkWell(
          onTap: () {
            const list = MSXEarlyWarningType.values;
            showItemChooseDialog(context,
                    list: list.map((e) => e.title(context)).toList(),
                    selectedIndex: list.indexOf(_type))
                .then((value) {
              final index = value['index'];
              if (index is int) {
                final type = list[index];
                if (type.isPriceType) {
                  int? pricePrecision;
                  if (widget.marketType == MSXKlineMarketType.spot ||
                      widget.marketType == MSXKlineMarketType.margin) {
                    pricePrecision = _spotMarketConfig?.pricePrecision;
                  } else {
                    pricePrecision = _futuresMarketConfig?.pricePrecision;
                  }
                  _editController.text = _ticker?.close?.toDecimalString(
                          scale: pricePrecision ?? 18, isNeedGroupSeparator: false) ??
                      '';
                } else {
                  if (_type.isPriceType) {
                    _editController.text = '';
                  }
                }
                setState(() {
                  _type = type;
                });
              }
            });
          },
          child: Container(
            height: 48,
            margin: const EdgeInsets.symmetric(horizontal: 20),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: context.cvColors().bgInputBoxBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Text(
                  context.l10n().jc_type,
                  style: context.h7(),
                ),
                const Spacer(),
                Text(
                  _type.title(context),
                  style: context.h7(),
                ),
                const SizedBox(width: 8),
                SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxIconsArrowDown, noDark: true),
                  width: 8,
                  colorFilter:
                      ColorFilter.mode(context.cvColors().textSecond, BlendMode.srcATop),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          child: MSXTextFieldWidget(
            controller: _editController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: inputFormatters,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            height: 48,
            borderRadius: BorderRadius.circular(8),
            hintText: hintText,
            suffixIcon: Padding(
              padding: const EdgeInsets.only(left: 10),
              child: Text(
                suffix,
                style: context.h7(),
              ),
            ),
            onChanged: (text) {
              setState(() {});
            },
          ),
        ),
        const SizedBox(height: 16),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              InkWell(
                onTap: () {
                  showBasicDialog(
                    context: context,
                    title: context.l10n().jc_reminder,
                    content: context.l10n().early_warning_repeat_reminder_desc,
                    positiveText: context.l10n().ok,
                  );
                },
                child: Container(
                  decoration: BoxDecoration(
                    border: RDottedLineBorder(
                      dottedLength: 3,
                      dottedSpace: 2,
                      bottom: BorderSide(
                        color: context.cvColors().textDisable,
                      ),
                    ),
                  ),
                  child: Text(
                    context.l10n().early_warning_repeat_reminder,
                    style: context.h7(),
                  ),
                ),
              ),
              MSXJCToggle(
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _repeatEnabled = value;
                    });
                  }
                },
                value: _repeatEnabled,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          child: MSXCommonButton(
            enable: isEnableAdd,
            context.l10n().early_warning_create,
            onTap: () {
              if (isEnableAdd) {
                _addEarlyWarning();
              }
            }
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  /// 当前预警
  Widget _currentEarlyWarningWidget(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Column(
        children: [
          Container(
            height: 40,
            alignment: Alignment.centerLeft,
            child: Text(
              '${context.l10n().early_warning_current} (${context.l10n().early_warning_number.format([
                    _currentEarlyWarningList?.length.toString() ?? ''
                  ])})',
              style: context.font16(),
            ),
          ),
          _earlyWarningItemsWidget(context),
        ],
      ),
    );
  }

  /// 预警条目
  Widget _earlyWarningItemsWidget(BuildContext context) {
    final list = _currentEarlyWarningList;
    if (list == null) {
      return earlyWarningItemsShimmerWidget();
    } else if (list.isEmpty) {
      return const MSXEmptyDataWidget(top: 60);
    } else {
      return earlyWarningItemsWidget(context, data: list, onDelete: (e) {
        final id = e.id;
        if (id != null) {
          _deleteEarlyWarning(id: id);
        }
      });
    }
  }

  /// 提示信息
  Widget _tipsWidget(BuildContext context) {
    return Visibility(
      visible: _currentEarlyWarningList?.isNotEmpty ?? false,
      child: tipsWidget(context, addSeparator: true),
    );
  }

  /// 获取通知权限
  void _getNotificationPermissions() {
    hostAppRepository.hostAppInfoApi.notificationPermissionsAccepted().then((value) {
      setState(() {
        _isPermissionAccepted = value ?? false;
      });
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  /// 获取市场配置
  _getMarketConfig() {
    switch (widget.marketType) {
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.margin:
        _spotMarketConfig = MSXSpotMarketConfigRepository().getSpotMarketConfig(symbol: widget.symbol);
        break;
      default:
        _futuresMarketConfig = MSXFuturesMarketConfigRepository()
            .getFuturesMarketConfig(symbol: widget.symbol, isUFutures: widget.marketType.isFutureU);
        _getEarlyWarning();

        break;
    }
  }

  /// 获取预警
  _getEarlyWarning() {
    String bizType;
    int symbolId;
    switch (widget.marketType) {
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.margin:
        bizType = 'SPOT';
        final id = _spotMarketConfig?.id;
        if (id != null) {
          symbolId = id;
        } else {
          return;
        }
        break;
      default:
        bizType = 'FUTURES';
        final id = _futuresMarketConfig?.id;
        if (id != null) {
          symbolId = id.toInt();
        } else {
          return;
        }
        break;
    }
    MSXEarlyWarningRepository()
        .getEarlyWarningList(bizType: bizType, symbolId: symbolId)
        .then((value) {
      setState(() {
        _currentEarlyWarningList = value?.map((e) => MSXEarlyWarningItemModel.fromModel(e)).toList();
      });
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  /// 新增预警
  _addEarlyWarning() {
    String bizType;
    int symbolId;
    switch (widget.marketType) {
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.margin:
        bizType = 'SPOT';
        final id = _spotMarketConfig?.id;
        if (id != null) {
          symbolId = id;
        } else {
          return;
        }
        break;
      default:
        bizType = 'FUTURES';
        final id = _futuresMarketConfig?.id;
        if (id != null) {
          symbolId = id.toInt();
        } else {
          return;
        }
        break;
    }

    double targetValue;
    switch (_type) {
      case MSXEarlyWarningType.priceIs:
      case MSXEarlyWarningType.priceGreaterThan:
      case MSXEarlyWarningType.priceLessThan:
        targetValue = _editController.text.doubleSubmit().decimal.toDouble();
        break;
      case MSXEarlyWarningType.rateGreaterThan:
      case MSXEarlyWarningType.rateLessThan:
        targetValue = (_editController.text.doubleSubmit().decimal | 100.decimal).toDouble();
        break;
    }
    final successText = context.l10n().jc_operation_successful;
    MSXLoading.show();
    MSXEarlyWarningRepository()
        .addEarlyWarning(
            bizType: bizType,
            symbolId: symbolId,
            type: _type.value,
            targetValue: targetValue,
            repeatEnabled: _repeatEnabled ? 1 : 0)
        .then((value) {
      MSXLoading.dismiss();
      XCMToast.success(successText);
      _getEarlyWarning();
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
      logger.e(error.toString());
    });
  }

  /// 删除预警
  _deleteEarlyWarning({required int id}) {
    final successText = context.l10n().jc_operation_successful;
    MSXLoading.show();
    MSXEarlyWarningRepository().deleteEarlyWarning(ids: [id]).then((value) {
      MSXLoading.dismiss();
      XCMToast.success(successText);
      _getEarlyWarning();
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
      logger.e(error.toString());
    });
  }

  // MARK: - MSXTickerListener

  /// 开始订阅
  void _startWsFollow() async {
    _stopWsFollow();
    _tickerRepository.startTickerFollow(symbol: widget.symbol);
  }

  /// 停止订阅
  void _stopWsFollow() {
    _tickerRepository.stopTickerFollow();
  }

  @override
  void didReceiveTickerData(MSXTickerModel data) async {
    if (data.symbol?.toLowerCase() == widget.symbol.toLowerCase()) {
      if (_isSetDefaultValue == false && _type.isPriceType) {
        int? pricePrecision;
        if (widget.marketType == MSXKlineMarketType.spot ||
            widget.marketType == MSXKlineMarketType.margin) {
          pricePrecision = _spotMarketConfig?.pricePrecision;
        } else {
          pricePrecision = _futuresMarketConfig?.pricePrecision;
        }
        _editController.text =
            data.close?.toDecimalString(scale: pricePrecision ?? 18, isNeedGroupSeparator: false) ??
                '';
        _isSetDefaultValue = true;
      }
      setState(() {
        _ticker = data;
      });
    }
  }

  @override
  void didReceiveMarkIndexPriceData(MSXFuturesMarkIndexPrice data) {}
}
