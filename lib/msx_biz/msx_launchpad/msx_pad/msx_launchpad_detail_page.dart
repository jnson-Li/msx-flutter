import 'dart:async';

import 'package:auto_size_text/auto_size_text.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_k_line/msx_spot_k_line_repository.dart';
import 'package:msx/msx_apis/msx_public/msx_country_code_repository.dart';
import 'package:msx/msx_apis/msx_starter/msx_starter_repository.dart';
import 'package:msx/msx_biz/msx_country_code/msx_enum/msx_country_code_enum.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_math/msx_pledge_mine_math.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_uis/msx_countdown_widget.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_pad/msx_widgets/msx_asset_limit_widget.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_router/msx_launchpad_routers.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_widgets/msx_launchpad_share_widget.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_common/msx_widget_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet2.dart';
import 'package:go_router/go_router.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:r_dotted_line_border/r_dotted_line_border.dart';
import 'package:msx/msx_events_track/msx_events_constant.dart';
import 'package:msx/msx_events_track/msx_events_track_util.dart';

import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_starter/msx_model/msx_starter_model.dart';
import 'package:msx/msx_widgets/msx_divider_line.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_enum/msx_launchpad_enum.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_widgets/msx_launchpad_detail_header_widget.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_widgets/msx_launchpad_my_exceed_widget.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_widgets/msx_launchpad_subscribe_exceed_widget.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_widgets/msx_launchpad_subscribe_widget.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_widgets/msx_launchpad_timer_shaft_widget.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXLaunchpadDetailPage extends StatefulWidget {
  const MSXLaunchpadDetailPage({super.key, required this.id, this.name});

  final String id;

  final String? name;

  @override
  State<MSXLaunchpadDetailPage> createState() => MSX_LaunchpadDetailPageState();
}

class MSX_LaunchpadDetailPageState extends State<MSXLaunchpadDetailPage>
    with SingleTickerProviderStateMixin, LifecycleAware, LifecycleMixin {
  final RefreshController _refreshController =
      RefreshController(initialRefresh: false);

  MSXIeoConfigDetail? _detailData;

  MSXCurrencyInfo? _receiveCurrencyInfo;

  /// 本地时间与系统时间的差值
  Duration _timeDifference = Duration.zero;
  Timer? _timer;
  int _seconds = 0;
  MSXLaunchpadItemStatus _status = MSXLaunchpadItemStatus.underway;

  /// 统计状态
  MSXLaunchpadInvestigateStatus _investigateStatus =
      MSXLaunchpadInvestigateStatus.upcoming;

  /// 是否有限制国家
  bool get _haveCountryLimit => _detailData?.ipCountryIds?.isNotEmpty ?? false;

  /// 是否有持仓限制
  bool get _haveAssetLimit => _haveNoviceExclusive
      ? false
      : _detailData?.assetLimits?.isNotEmpty ?? false;

  /// 是否有新手专享
  bool get _haveNoviceExclusive => _detailData?.noviceExclusive ?? false;

  @override
  void initState() {
    super.initState();
    _refreshController.loadNoData();
    MSXEventsTrackUtil.track(MSXLaunchpadEvent.launchpadProjectPageView.name,
        properties: {
          'project_id': widget.id,
          'project_name': widget.name,
        });
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        _onRefresh();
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
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().jc_detail,
        actions: [
          InkWell(
            onTap: () {
              showLaunchpadShareWidget(context, id: _detailData?.id);
            },
            child: Padding(
              padding: const EdgeInsetsDirectional.only(
                  top: 5, start: 5, bottom: 5, end: 10),
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxKShare),
                width: 20,
                height: 20,
                colorFilter: ColorFilter.mode(
                  context.cvColors().textFirst,
                  BlendMode.srcATop,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SmartRefresher(
              controller: _refreshController,
              onRefresh: _onRefresh,
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    _headerMessageWidget(context),
                    const MSXCommonDividerLine(),
                    _productLimitWidget(context),
                    _productMessageWidget(context),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ),
          ),
          _bottomWidget(context),
        ],
      ),
    );
  }

  Widget _headerMessageWidget(BuildContext context) {
    final data = _detailData;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MSXLaunchpadDetailHeaderWidget(
          seconds: _seconds,
          status: _status,
          model: data != null
              ? MSXLaunchpadDetailHeaderWidgetModel.fromData(data)
              : null,
          receiveCurrencyInfo: _receiveCurrencyInfo,
        ),
      ],
    );
  }

  // 项目限制、周期
  Widget _productLimitWidget(BuildContext context) {
    final data = _detailData;
    Widget content;
    if (data == null) {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _titleContentWidget(
            context,
            isShimmer: true,
            title: context.l10n().participation_conditions,
            content: Wrap(
              spacing: 30,
              runSpacing: 12,
              children: [
                const SizedBox(width: 100, height: 30).intoShimmer(context),
                const SizedBox(width: 100, height: 30).intoShimmer(context),
              ],
            ),
          ),
          _titleContentWidget(
            context,
            isShimmer: true,
            title: context.l10n().issue_cycle,
            content: const MSXLaunchpadTimerShaftShimmerWidget(),
          ),
        ],
      );
    } else {
      // 是否有参与条件
      final haveConditions =
          _haveCountryLimit || _haveAssetLimit || _haveNoviceExclusive;
      // 解锁周期
      final unlocks = data.unlocks;

      content = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _titleContentWidget(
            context,
            sizeHeight: 16,
            title: context.l10n().launchpad_project_cycle,
            additionTitle: InkWell(
              onTap: () {
                if (MSXUserInfoManager().isLogin() == false) {
                  pushToLogin();
                  return;
                }
                if (_detailData?.configFormName ==
                    MSXLaunchpadProductType.overFund) {
                  showJCModalBottomSheet2(context,
                      title: context.l10n().launchpad_my_subscription,
                      contentWidget: MSXLaunchpadMyExceedWidget(
                          model: MSXLaunchpadSubscribeWidgetModel.fromModel(data),
                          onTapContinue: () {
                            final data = _detailData;
                            if (data == null) return;
                            // 判断是否满足新人专属
                            bool noviceExclusiveValid = false;
                            // 判断是否满足资产限制
                            bool conditionValid = false;
                            if (_haveNoviceExclusive) {
                              noviceExclusiveValid = data.newUser ?? false;
                              conditionValid = true;
                            } else if (_haveAssetLimit) {
                              noviceExclusiveValid = true;
                              final assetLimits = data.assetLimits;
                              if (assetLimits != null &&
                                  assetLimits.isNotEmpty) {
                                for (var limit in assetLimits) {
                                  if (limit.isSatisfy == true) {
                                    conditionValid = true;
                                  }
                                }
                              }
                            } else {
                              noviceExclusiveValid = true;
                              conditionValid = true;
                            }
                            if (noviceExclusiveValid && conditionValid) {
                              showJCModalBottomSheet2(
                                context,
                                title: context.l10n().subscribe,
                                contentWidget: MSXLaunchpadSubscribeExceedWidget(
                                  model:
                                      MSXLaunchpadSubscribeWidgetModel.fromModel(
                                          data),
                                ),
                              ).then((value) {
                                _onRefresh();
                              });
                            } else {
                              if (noviceExclusiveValid == false) {
                                XCMToast.warning(context
                                    .l10n()
                                    .launchpad_novice_exclusive_unvalid);
                              } else if (conditionValid == false) {
                                XCMToast.warning(
                                    context.l10n().launchpad_condition_unvalid);
                              }
                            }
                          })).then((value) {
                    _onRefresh();
                  });
                } else {
                  String typeString = '';
                  if (_detailData?.configFormName ==
                      MSXLaunchpadProductType.airDrop) {
                    typeString = 'AIR_DROP';
                  } else if (_detailData?.configFormName ==
                      MSXLaunchpadProductType.discount) {
                    typeString = 'DISCOUNT';
                  }
                  context.push(
                      '${MSXLaunchpadRouters.launchpadRecord}?type=$typeString');
                }
              },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _detailData?.configFormName == MSXLaunchpadProductType.airDrop
                        ? context.l10n().launchpad_my_airdrop
                        : context.l10n().launchpad_my_subscription,
                    style: context.font14().copyWith(
                        color: context.cvColors().textFirst),
                  ),
                  const SizedBox(width: 5),
                  SvgPicture.asset(
                    MsximageAsset.assetSvgMsxIconsArrowRightOutline,
                    colorFilter: ColorFilter.mode(
                        context.cvColors().textDisable,
                        BlendMode.srcATop),
                  ).toRtl(context),
                ],
              ),
            ),
            content: _cycleWidget(context),
          ),
          Visibility(
            visible: haveConditions,
            child: _titleContentWidget(
              context,
              title: context.l10n().participation_conditions,
              content: _conditionsWidget(context),
            ),
          ),
          Visibility(
            visible: unlocks != null && unlocks.isNotEmpty,
            child: _titleContentWidget(
              context,
              title: context.l10n().issue_cycle,
              content: _timerShaftWidget(context),
            ),
          ),
        ],
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: content,
    );
  }

  // 项目详情
  Widget _productMessageWidget(BuildContext context) {
    final data = _detailData;
    Widget content;
    if (data == null) {
      content = _titleContentWidget(
        context,
        isShimmer: true,
        title: context.l10n().project_detail,
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 20).intoShimmer(context),
            const SizedBox(height: 10),
            const SizedBox(height: 20).intoShimmer(context),
            const SizedBox(height: 10),
            const SizedBox(height: 20).intoShimmer(context),
            const SizedBox(height: 10),
            const SizedBox(height: 20).intoShimmer(context),
            const SizedBox(height: 10),
            const SizedBox(height: 20).intoShimmer(context),
          ],
        ),
      );
    } else {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _titleContentWidget(
            context,
            title: context.l10n().project_detail,
            content: Text(
              data.content ?? '',
              style: context.font14().copyWith(
                  height: 1.5,
                  color: context.cvColors().textSecond),
            ),
          ),
          _titleContentWidget(
            context,
            title: context.l10n().launchpad_key_infomation,
            content: _productDetailWidget(context),
          ),
        ],
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: content,
    );
  }

  // 重点信息
  Widget _productDetailWidget(BuildContext context) {
    final payConfig = MSXCurrencyConfigRepository()
        .getCurrencyConfig(currency: _detailData?.currencyPay ?? '');
    final currencyPayName =
        payConfig?.displayName ?? _detailData?.currencyPay?.toUpperCase();
    final currencyPayPrecision = payConfig?.maxPrecision ?? 18;
    final receiveConfig = MSXCurrencyConfigRepository()
        .getCurrencyConfig(currency: _detailData?.currencyReceive ?? '');
    final currencyReceiveName = receiveConfig?.displayName ??
        _detailData?.currencyReceive?.toUpperCase();
    final currencyReceivePrecision = _detailData?.decimalOfNumber ?? 18;

    // 是否为空投
    bool isAirDrop =
        _detailData?.configFormName == MSXLaunchpadProductType.airDrop;

    List<Pair<String, String>> data = [];
    // 代币简称
    data.add(Pair(context.l10n().launchpad_token_abbreviation,
        currencyReceiveName ?? '--'));
    // 总供应量
    _detailData?.issueVolume?.let((self) => data.add(Pair(
        '${context.l10n().k_line_introduction_total_supply}($currencyReceiveName)',
        enforceLtrInText(
            '${self.toDecimalString(scale: currencyReceivePrecision, mode: MSXRoundingMode.ceil) ?? '--'}'))));
    // 平台发行总量
    data.add(Pair(
        '${isAirDrop ? context.l10n().launchpad_total_airdrop_amount : context.l10n().launchpad_total_issuance_volume}($currencyReceiveName)',
        enforceLtrInText(
            '${_detailData?.totals?.toDecimalString(scale: currencyReceivePrecision, mode: MSXRoundingMode.ceil) ?? '--'}')));
    if (isAirDrop) {
      // 最高领取数量
      data.add(Pair(
          '${context.l10n().max_receive_amount}($currencyReceiveName)',
          _detailData?.quotaType == 2
              ? context.l10n().infinite
              : enforceLtrInText(
                  '${_detailData?.quota?.toDecimalString(scale: currencyReceivePrecision, mode: MSXRoundingMode.floor) ?? '--'}')));
    } else {
      // 认购价格
      data.add(Pair(
          context.l10n().subscription_price,
          enforceLtrInText(
              '1 $currencyReceiveName = ${_detailData?.price?.toDecimalString(scale: currencyPayPrecision, mode: MSXRoundingMode.ceil) ?? '--'} $currencyPayName')));
      // 最低认购金额
      data.add(Pair(
          '${context.l10n().min_subscription_amount}($currencyPayName)',
          enforceLtrInText(
              '${_detailData?.minMoney?.toDecimalString(scale: currencyPayPrecision, mode: MSXRoundingMode.ceil) ?? '--'}')));
      // 最高认购金额
      data.add(Pair(
          '${context.l10n().max_subscription_amount}($currencyPayName)',
          _detailData?.quotaType == 2
              ? context.l10n().infinite
              : enforceLtrInText(
                  '${_detailData?.quota?.toDecimalString(scale: currencyPayPrecision, mode: MSXRoundingMode.floor) ?? '--'}')));
    }
    // 发行后锁仓
    data.add(Pair(
        context.l10n().launchpad_locking_after_issuance,
        _detailData?.lockSwitch == true
            ? context.l10n().yes
            : context.l10n().no));

    return Container(
      child: Table(
        children: data
            .mapIndexed((index, p1) => _tableRowWidget(context,
                isEven: index % 2 == 0,
                leftText: p1.first,
                rightText: p1.second))
            .toList(),
      ),
    );
  }

  Widget _bottomWidget(BuildContext context) {
    if (_detailData == null) return const SizedBox();
    String text;
    Color textColor;
    Color backgroundColor;
    bool valid = false;
    switch (_status) {
      case MSXLaunchpadItemStatus.underway:
        final minAmount = (_detailData?.minMoney?.decimal ?? Decimal.zero) |
            (_detailData?.price?.decimal ?? Decimal.one);
        valid = (_detailData?.remaining ?? 0) > minAmount.toDouble() ||
            _detailData?.configFormName == MSXLaunchpadProductType.overFund;
        text = _detailData?.configFormName == MSXLaunchpadProductType.airDrop
            ? valid
                ? context.l10n().launchpad_receive_now
                : context.l10n().red_packet_take_done
            : valid
                ? context.l10n().launchpad_subscribe_now
                : context.l10n().sold_out;
        textColor = valid
            ? context.cvColors().textBlack
            : context.cvColors().textIconStaticDisabledButtonText;
        backgroundColor =
            valid ? context.cvColors().main : context.cvColors().mainA40;
        break;
      case MSXLaunchpadItemStatus.upcoming:
        text = context.l10n().tag_warming;
        textColor = context.cvColors().textIconStaticDisabledButtonText;
        backgroundColor = context.cvColors().mainA40;
        break;
      case MSXLaunchpadItemStatus.closed:
        return Container();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Column(
        children: [
          Visibility(
            visible: _status != MSXLaunchpadItemStatus.closed,
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: SizedBox(
                height: 20,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _status.title(context),
                      style: context.h4().copyWith(
                          color: context.cvColors().textFirst),
                    ),
                    const SizedBox(width: 10),
                    Visibility(
                      visible: _status != MSXLaunchpadItemStatus.closed,
                      child: MSXJCCountdownWidget(
                          values: MSXJCPledgeMineMath.second2DHMS(_seconds),
                          isDetailPage: true),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          MSXRoundedButton(
            text,
            textColor: textColor,
            backgroundColor: backgroundColor,
            height: 48,
            onPressed: () {
              switch (_status) {
                case MSXLaunchpadItemStatus.underway:
                  if (MSXUserInfoManager().isLogin() == false) {
                    pushToLogin();
                    return;
                  }
                  final data = _detailData;
                  if (data == null) return;
                  // 判断是否满足新人专属
                  bool noviceExclusiveValid = false;
                  // 判断是否满足资产限制
                  bool conditionValid = false;
                  if (_haveNoviceExclusive) {
                    noviceExclusiveValid = data.newUser ?? false;
                    conditionValid = true;
                  } else if (_haveAssetLimit) {
                    noviceExclusiveValid = true;
                    final assetLimits = data.assetLimits;
                    if (assetLimits != null && assetLimits.isNotEmpty) {
                      for (var limit in assetLimits) {
                        if (limit.isSatisfy == true) {
                          conditionValid = true;
                        }
                      }
                    }
                  } else {
                    noviceExclusiveValid = true;
                    conditionValid = true;
                  }
                  if (valid) {
                    if (noviceExclusiveValid && conditionValid) {
                      showJCModalBottomSheet2(
                        context,
                        title: _detailData?.configFormName ==
                                MSXLaunchpadProductType.airDrop
                            ? context.l10n().jc_receive
                            : context.l10n().subscribe,
                        contentWidget: _detailData?.configFormName ==
                                MSXLaunchpadProductType.overFund
                            ? MSXLaunchpadSubscribeExceedWidget(
                                model: MSXLaunchpadSubscribeWidgetModel.fromModel(
                                    data),
                              )
                            : MSXLaunchpadSubscribeWidget(
                                model: MSXLaunchpadSubscribeWidgetModel.fromModel(
                                    data),
                              ),
                      ).then((value) {
                        _onRefresh();
                      });
                    } else {
                      if (noviceExclusiveValid == false) {
                        XCMToast.warning(
                            context.l10n().launchpad_novice_exclusive_unvalid);
                      } else if (conditionValid == false) {
                        XCMToast.warning(context.l10n().launchpad_condition_unvalid);
                      }
                    }
                  }
                  break;
                case MSXLaunchpadItemStatus.upcoming:
                case MSXLaunchpadItemStatus.closed:
                  break;
              }
            },
          ),
          SizedBox(height: kJCScreenUtil.bottomBarHeight),
        ],
      ),
    );
  }

  /// 项目周期
  Widget _cycleWidget(BuildContext context) {
    List<MSXLaunchpadCycleWidgetModel> data = [];

    final isAirDrop =
        _detailData?.configFormName == MSXLaunchpadProductType.airDrop;

    final dateFormat = getDefaultFormat(newPattern: 'yyyy.MM.dd HH:mm');
    final subscribeStartTime = _detailData?.subscribeStartTime;
    if (subscribeStartTime != null) {
      data.add(MSXLaunchpadCycleWidgetModel(
          title: context.l10n().tag_warming,
          time: dateFormat
              .format(DateTime.fromMillisecondsSinceEpoch(subscribeStartTime)),
          isComing: true));
    }
    if (_haveAssetLimit) {
      final investigateStart = _detailData?.investigateStartTime;
      final investigateEnd = _detailData?.investigateEndTime;
      if (investigateStart != null && investigateEnd != null) {
        data.add(MSXLaunchpadCycleWidgetModel(
          title: context.l10n().launchpad_position_statistics,
          time:
              '${dateFormat.format(DateTime.fromMillisecondsSinceEpoch(investigateStart))}-${dateFormat.format(DateTime.fromMillisecondsSinceEpoch(investigateEnd))}',
          isComing: _investigateStatus != MSXLaunchpadInvestigateStatus.upcoming,
          tapMessage: context.l10n().launchpad_investigate_desc,
        ));
      }
    }
    final start = _detailData?.startTime;
    if (start != null) {
      data.add(MSXLaunchpadCycleWidgetModel(
        title: isAirDrop
            ? context.l10n().launchpad_start_receive
            : context.l10n().launchpad_start_subscription,
        time: dateFormat.format(DateTime.fromMillisecondsSinceEpoch(start)),
        isComing: _status != MSXLaunchpadItemStatus.upcoming,
      ));
    }
    final end = _detailData?.endTime;
    if (end != null) {
      data.add(MSXLaunchpadCycleWidgetModel(
        title: isAirDrop
            ? context.l10n().launchpad_receive_end
            : context.l10n().launchpad_subscription_end,
        time: dateFormat.format(DateTime.fromMillisecondsSinceEpoch(end)),
        isComing: _status == MSXLaunchpadItemStatus.closed,
      ));
    }

    return Column(
      children: data
          .mapIndexed((index, element) =>
              _cycleItemWidget(context, index: index, model: element))
          .toList(),
    );
  }

  Widget _cycleItemWidget(BuildContext context,
      {required int index, required MSXLaunchpadCycleWidgetModel model}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Offstage(
          offstage: index == 0,
          child: Column(
            children: [
              const SizedBox(height: 2),
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 6),
                child: Container(
                  height: 28,
                  width: 2,
                  color: model.isComing
                      ? context.cvColors().textFirst
                      : context.cvColors().divideFirstLine,
                ),
              ),
              const SizedBox(height: 2),
            ],
          ),
        ),
        Row(
          children: [
            SvgPicture.asset(
              context.asset(
                model.isComing
                    ? MsximageAsset.assetSvgMsxQuotaSelectIcon
                    : MsximageAsset.assetSvgMsxQuotaUnselectIcon,
              ),
              width: 14,
              height: 14,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  InkWell(
                    onTap: model.tapMessage == null
                        ? null
                        : () {
                            showBasicDialog(
                              context: context,
                              title: model.title,
                              content: model.tapMessage,
                              positiveText: context.l10n().confirm,
                            );
                          },
                    child: Container(
                      decoration: BoxDecoration(
                        border: model.tapMessage == null
                            ? null
                            : RDottedLineBorder(
                                dottedLength: 3,
                                dottedSpace: 2,
                                bottom: BorderSide(
                                  color:
                                      context.cvColors().textDisable,
                                ),
                              ),
                      ),
                      child: AutoSizeText(
                        model.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.font13().copyWith(
                            fontWeight: MSXFontWeightXT.medium,
                            color: model.isComing
                                ? context.cvColors().textFirst
                                : context.cvColors().textDisable),
                      ),
                    ),
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      model.time,
                      textAlign:
                          context.isRTL() ? TextAlign.start : TextAlign.end,
                      textDirection: TextDirection.ltr,
                      style: context.font14().copyWith(
                          fontWeight: MSXFontWeightXT.medium,
                          color: model.isComing
                              ? context.cvColors().textFirst
                              : context.cvColors().textDisable),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  // 参与条件
  Widget _conditionsWidget(BuildContext context) {
    List<int> countryList = _detailData?.ipCountryIds ?? [];

    bool assetValid = false;
    String limitDisplayName = '';
    final assetLimits = _detailData?.assetLimits;
    if (assetLimits != null && assetLimits.isNotEmpty) {
      for (var limit in assetLimits) {
        if (limit.isSatisfy == true) {
          assetValid = true;
        }
      }
      final limitCoin = assetLimits.first.currencyAmounts
          ?.filter((element) =>
              element.name.isNotNullOrEmpty && element.value.isNotNullOrEmpty)
          .first
          .name;
      final limitConfig = MSXCurrencyConfigRepository()
          .getCurrencyConfig(currency: limitCoin ?? '');
      limitDisplayName =
          limitConfig?.displayName ?? limitCoin?.toUpperCase() ?? '';
    } else {
      assetValid = true;
    }

    return Wrap(
      runSpacing: 14,
      children: [
        Visibility(
          visible: _haveCountryLimit,
          child: _conditionWidget(
            context,
            title: context.l10n().validate_country,
            isValid: true,
            onTap: () {
              if (countryList.isEmpty) return;
              MSXCountryCodeRepository()
                  .getCountryInfos(userBehaviorEnum: MSXUserBehavior.all)
                  .then((value) {
                final countryNameList = countryList
                    .mapNotNull((e) => value?.countryList
                        ?.firstWhere((element) => element.id == e)
                        .name)
                    .toList();
                final countryString = countryNameList.join(', ');

                showBasicDialog(
                  context: context,
                  title: context.l10n().jc_reminder,
                  content: context
                      .l10n()
                      .invalidate_country_detail
                      .format([countryString]),
                  positiveText: context.l10n().confirm,
                );
              });
            },
          ),
        ),
        Visibility(
          visible: _haveAssetLimit,
          child: _conditionWidget(
            context,
            title: context
                .l10n()
                .launchpad_holding_requirment
                .format([limitDisplayName]),
            isValid: assetValid,
            onTap: () {
              final assetLimits = _detailData?.assetLimits;
              if (assetLimits != null && assetLimits.isNotEmpty) {
                showJCModalBottomSheet2(
                  context,
                  titleWidget: Wrap(
                    spacing: 10,
                    runSpacing: 0,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Text(
                          context
                              .l10n()
                              .launchpad_holding_requirment
                              .format([limitDisplayName]),
                          style: context.h10().copyWith(
                              fontWeight: MSXFontWeightXT.medium2,
                              color: context.cvColors().textFirst),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 2),
                        decoration: BoxDecoration(
                          color: _investigateStatus.backgroundColor(context),
                          borderRadius: BorderRadius.circular(3),
                        ),
                        child: Text(
                          _investigateStatus.title(context),
                          style: context.h3().copyWith(
                                fontWeight: MSXFontWeightXT.medium,
                                color: _investigateStatus.textColor(context),
                              ),
                        ),
                      ),
                    ],
                  ),
                  contentWidget: MSXAssetLimitWidget(
                    limits: assetLimits,
                    currencyReceive: _detailData?.currencyReceive,
                    startTime: _detailData?.investigateStartTime,
                    endTime: _detailData?.investigateEndTime,
                  ),
                );
              }
            },
          ),
        ),
        Visibility(
          visible: _haveNoviceExclusive,
          child: _conditionWidget(
            context,
            title: context.l10n().launchpad_novice_exclusive,
            isValid: _detailData?.newUser ?? false,
            onTap: () {
              showBasicDialog(
                context: context,
                title: context.l10n().jc_reminder,
                content: context.l10n().launchpad_novice_exclusive_desc,
                positiveText: context.l10n().confirm,
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _conditionWidget(
    BuildContext context, {
    required String title,
    required bool isValid,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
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
              title,
              style: context
                  .font14()
                  .copyWith(color: context.cvColors().textSecond),
            ),
          ),
          Visibility(
            visible: isValid,
            child: SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxQuotaSelectIcon, noDark: true),
              width: 16,
              height: 16,
            ),
          ),
        ],
      ),
    );
  }

  // 发放周期
  Widget _timerShaftWidget(BuildContext context) {
    List<MSXUnlock> unlocks = _detailData?.unlocks ?? [];
    return MSXLaunchpadTimerShaftWidget(
      title: context
          .l10n()
          .launchpad_distribution_desc
          .format([unlocks.length.toString()]),
      data: unlocks
          .map((e) => MSXLaunchpadTimerShaftWidgetModel.fromModel(e))
          .toList(),
    );
  }

  TableRow _tableRowWidget(
    BuildContext context, {
    bool isEven = false,
    required String leftText,
    required String rightText,
  }) {
    return TableRow(
      children: [
        TableCell(
          verticalAlignment: TableCellVerticalAlignment.middle,
          child: Container(
            padding: const EdgeInsets.only(top: 8),
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              leftText,
              textAlign: TextAlign.end,
              style: context.font14().copyWith(
                    color: context.cvColors().textThird,
                    fontWeight: MSXFontWeightXT.regular,
                  ),
            ),
          ),
        ),
        TableCell(
          verticalAlignment: TableCellVerticalAlignment.middle,
          child: Container(
            padding: const EdgeInsets.only(top: 12),
            alignment: AlignmentDirectional.centerEnd,
            child: Text(
              rightText,
              textAlign: TextAlign.start,
              style: context.font14().copyWith(
                    color: context.cvColors().textFirst,
                    fontWeight: MSXFontWeightXT.medium,
                  ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _titleContentWidget(
    BuildContext context, {
    required String title,
    Widget? additionTitle,
    double sizeHeight = 12,
    required Widget content,
    bool isShimmer = false,
  }) {
    Widget titleWidget = Text(
      title,
      style: context.font18().copyWith(fontWeight: MSXFontWeightXT.medium),
    );
    if (isShimmer) {
      titleWidget = titleWidget.intoShimmer(context);
    }
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              titleWidget,
              additionTitle ?? const SizedBox(),
            ],
          ),
          SizedBox(height: sizeHeight),
          content,
        ],
      ),
    );
  }

  void _onRefresh() {
    _getData();
    _getSystemTime();
  }

  void _getData() {
    MSXStarterRepository().getIeoConfigDetail(widget.id).then((value) {
      _refreshController.refreshCompleted();
      setState(() {
        _detailData = value;
      });
      _updateCountDown();
      _getReceiveCurrencyInfo();
    }).onError((error, stackTrace) {
      _refreshController.refreshFailed();
      logger.e(error.toString());
    });
  }

  /// 获取系统时间
  void _getSystemTime() {
    MSXStarterRepository().getServiceTime().then((value) {
      final serverTime = value?.serverTime;
      if (serverTime != null) {
        _timeDifference = DateTime.fromMillisecondsSinceEpoch(serverTime)
            .difference(DateTime.now());
        _updateCountDown();
      }
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  void _getReceiveCurrencyInfo() {
    MSXSpotRepository()
        .getCurrencyInfo(currency: _detailData?.currencyReceive ?? '')
        .then((value) {
      setState(() {
        _receiveCurrencyInfo = value;
      });
    });
  }

  void _updateCountDown() {
    final data = _detailData;
    if (data == null) return;
    final serverTime =
        DateTime.now().add(_timeDifference).millisecondsSinceEpoch;
    final startTime = data.startTime ?? DateTime.now().millisecondsSinceEpoch;
    final endTime = data.endTime ?? DateTime.now().millisecondsSinceEpoch;
    if (serverTime < startTime) {
      _status = MSXLaunchpadItemStatus.upcoming;
      _seconds = (startTime - serverTime) ~/ 1000;
      _startTimer();
    } else if (serverTime < endTime) {
      _status = MSXLaunchpadItemStatus.underway;
      _seconds = (endTime - serverTime) ~/ 1000;
      _startTimer();
    } else {
      _status = MSXLaunchpadItemStatus.closed;
      _seconds = 0;
    }

    final investigateStart = _detailData?.investigateStartTime;
    final investigateEnd = _detailData?.investigateEndTime;
    if (investigateStart != null && investigateEnd != null) {
      if (serverTime < investigateStart) {
        _investigateStatus = MSXLaunchpadInvestigateStatus.upcoming;
      } else if (serverTime < investigateEnd) {
        _investigateStatus = MSXLaunchpadInvestigateStatus.ongoing;
      } else {
        _investigateStatus = MSXLaunchpadInvestigateStatus.ended;
      }
    }

    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      setState(() {});
    });
  }

  void _startTimer() {
    _cancelTimer();
    //设置 1 秒回调一次
    const period = Duration(seconds: 1);
    _timer = Timer.periodic(period, (timer) {
      //更新界面
      setState(() {
        //秒数减一，因为一秒回调一次
        _seconds--;
      });
      if (_seconds < 0) {
        //倒计时秒数为0，取消定时器
        _cancelTimer();
        _updateCountDown();
      }
    });
  }

  void _cancelTimer() {
    if (_timer != null) {
      _timer?.cancel();
      _timer = null;
    }
  }
}

class MSXLaunchpadCycleWidgetModel {
  String title;
  String time;
  bool isComing;
  String? tapMessage;

  MSXLaunchpadCycleWidgetModel({
    required this.title,
    required this.time,
    required this.isComing,
    this.tapMessage,
  });
}
