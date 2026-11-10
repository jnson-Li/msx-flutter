import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_apis/msx_welfare_center/msx_welfare_center_repository.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_common/msx_throttle_debounce.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_decimal_extension.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_welfare_center/msx_enum/msx_welfare_center_enum.dart';
import 'package:msx/msx_welfare_center/msx_model/msx_welfare_center_coupon_model.dart';
import 'package:msx/msx_welfare_center/msx_welfare_center_my_task_page.dart';
import 'package:msx/msx_welfare_center/msx_widget/msx_welfare_center_coupon_widget.dart';
import 'package:msx/msx_widgets/msx_alert.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_keep_alive_wrapper.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_futures/msx_dialog/msx_futures_open_dialog.dart';
import 'package:msx/msx_welfare_center/msx_dialog/msx_welfare_center_dialog.dart';

class MSXWelfareCenterMyWelfarePage extends StatefulWidget {
  /// 状态
  final MSXWelfareCenterCouponStatus status;

  /// 刷新数据
  final VoidCallback? onRefresh;
  final MSXWelfareCenterRepository? repository;

  const MSXWelfareCenterMyWelfarePage(
      {super.key, required this.status, this.onRefresh, this.repository});

  @override
  State<MSXWelfareCenterMyWelfarePage> createState() =>
      MSX_WelfareCenterMyWelfarePageState();
}

class MSX_RowMessageWidget extends StatelessWidget {
  final String title;
  final String value;

  const MSX_RowMessageWidget({required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: context.h4(),
        ),
        Text(
          value,
          style: context.h4().copyWith(color: context.cvColors().textFirst),
        )
      ],
    );
  }
}

class MSX_WelfareCenterMyWelfarePageState extends State<MSXWelfareCenterMyWelfarePage>
    with WidgetsBindingObserver {
  late List<MSXWelfareCenterCouponModel> _list = [];

  /// 等待加载数据
  bool _isWaitingLoad = true;

  MSXWelfareCenterCouponType? couponType;
  late final _repository = widget.repository ?? MSXWelfareCenterRepository();
  int _listRequest = 0;
  bool _requestPending = false;
  bool _hasNext = false;
  int? _listSession;
  MSXWelfareCenterCouponType? _listType;
  int _taskRequest = 0;

  int get _session => MSXUserInfoCase().sessionGeneration;

  bool _isCurrentSession(int session) =>
      mounted && _session == session && MSXUserInfoManager().isLogin();

  final RefreshController _refreshController =
      RefreshController(initialRefresh: false);

  @override
  Widget build(BuildContext context) {
    return MSXKeepAliveWrapper(
      child: _isWaitingLoad
          ? _shimmerWidget()
          : Container(
              color: context.cvColors().bgFirst,
              child: Column(
                children: [
                  MSXFilterWidget(
                      title: couponType == null
                          ? context.l10n().welfare_center_coupon_all_type
                          : couponType?.name(context) ?? context.l10n().bonuses,
                      tapAction: () {
                        _filterAction();
                      }),
                  Expanded(
                    child: SmartRefresher(
                      enablePullDown: true,
                      enablePullUp: true,
                      onRefresh: _onRefresh,
                      onLoading: _onLoading,
                      controller: _refreshController,
                      child: ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        itemCount: _list.isEmpty ? 1 : _list.length,
                        itemBuilder: _itemBuilder,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      _onRefresh();
    }
  }

  @override
  void dispose() {
    MSXEventFilter.remove('dialogPositivePress');
    MSXEventFilter.remove('useAction');
    MSXEventFilter.remove('taskAction');
    WidgetsBinding.instance.removeObserver(this);
    _refreshController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _getData();
    _refreshController.loadNoData();
  }

  /// 激活/使用
  void _activeAction({required MSXWelfareCenterCouponTaskModel task}) {
    if (task.taskItemTypeConditions != null) {
      List<MSXWelfareCenterTaskItemType> normalTask = [];
      bool hasKycTask = false;
      for (var element in task.taskItemTypeConditions ??
          <MSXWelfareCenterTaskConditionModel>[]) {
        if (element?.isFinished == false) {
          final task = element?.taskItemType;
          switch (task) {
            case MSXWelfareCenterTaskItemType.depositTotalNetAssets:
            case MSXWelfareCenterTaskItemType.futuresFirstTradeVolume:
            case MSXWelfareCenterTaskItemType.futuresNDayTradeVolume:
            case MSXWelfareCenterTaskItemType.futuresFirstTransferInAssets:
            case MSXWelfareCenterTaskItemType.futuresTransferInTotalAssets:
              if (task != null) {
                normalTask.add(task);
              }
              break;
            case MSXWelfareCenterTaskItemType.kycPrimaryCertification:
            case MSXWelfareCenterTaskItemType.kycAdvancedCertification:
            case MSXWelfareCenterTaskItemType.kycEnterpriseCertification:
              hasKycTask = true;
              break;
            default:
              break;
          }
        }
      }
      if (normalTask.firstOrNull != null) {
        switch (normalTask.firstOrNull) {
          case MSXWelfareCenterTaskItemType.depositTotalNetAssets:
            pushToDeposit();
            break;
          case MSXWelfareCenterTaskItemType.futuresFirstTradeVolume:
          case MSXWelfareCenterTaskItemType.futuresNDayTradeVolume:
            pushToFuturesUsdMTrade(symbol: 'btc_usdt');
            break;
          case MSXWelfareCenterTaskItemType.futuresFirstTransferInAssets:
          case MSXWelfareCenterTaskItemType.futuresTransferInTotalAssets:
            pushToTransfer(from: 'SPOT', to: 'FUTURES_U', currency: 'usdt');
            break;
          default:
            break;
        }
      } else if (hasKycTask) {
        pushToVerification(context);
      }
    }
  }

  void _filterAction() {
    List<MSXWelfareCenterCouponType?> allTypes = [
      null,
      MSXWelfareCenterCouponType.futureExperience,
      MSXWelfareCenterCouponType.futureBonus
    ];

    List<Widget> itemsWidget = [];
    for (var type in allTypes) {
      final typeName = type == null
          ? context.l10n().welfare_center_coupon_all_type
          : type.name(context);
      itemsWidget.add(Container(
        height: 50,
        width: double.infinity,
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
                width: 1,
                color: context.cvColors().inputBackground,
                style: BorderStyle.solid),
          ),
        ),
        child: InkWell(
          onTap: () {
            setState(() {
              couponType = type;
            });
            _onRefresh();
            Navigator.of(context).pop();
          },
          child: Center(
              child: Text(
            typeName,
            style: context.h3().copyWith(
                color: type == couponType
                    ? context.cvColors().main
                    : context.cvColors().textDisable),
          )),
        ),
      ));
    }

    showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) {
          return Container(
            decoration: BoxDecoration(
                color: context.cvColors().bgFirst,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(10))),
            clipBehavior: Clip.antiAlias,
            constraints: BoxConstraints(
                maxHeight: (204 + MediaQuery.of(context).padding.bottom)),
            child: Column(
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 150),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: itemsWidget,
                  ),
                ),
                Container(
                  height: 10,
                  width: double.infinity,
                  color: context.cvColors().inputBackground,
                ),
                SizedBox(
                  height: 44,
                  width: double.infinity,
                  child: InkWell(
                    onTap: () {
                      Navigator.of(context).pop();
                    },
                    child: Center(
                      child: Text(
                        context.l10n().cancel,
                        style: context.h3(),
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  height: MediaQuery.of(context).padding.bottom,
                  width: double.infinity,
                )
              ],
            ),
          );
        });
  }

  Future<void> _getCouponTask(
    MSXWelfareCenterCouponModel coupon, {
    bool activate = false,
  }) async {
    final session = _session;
    final id = coupon.couponDistributeRecordId;
    if (id == null || !_isCurrentSession(session) || _listSession != session) {
      return;
    }
    final request = ++_taskRequest;
    final listRequest = _listRequest;
    try {
      final task = await _repository.welfareCouponTask(id);
      if (task == null ||
          !_isCurrentSession(session) ||
          request != _taskRequest ||
          listRequest != _listRequest) {
        return;
      }
      if (activate) {
        _activeAction(task: task);
      } else {
        _showTask(coupon: coupon, task: task);
      }
    } catch (error) {
      debugPrint('[MyWelfare] task request failed: ${error.runtimeType}');
    }
  }

  void _clearList() {
    _refreshController.refreshCompleted();
    _refreshController.loadNoData();
    setState(() {
      _list = [];
      _isWaitingLoad = false;
      _hasNext = false;
      _listSession = null;
      _listType = null;
    });
  }

  /// 数据请求
  Future<void> _getData({bool isRefresh = true}) async {
    final session = _session;
    if (!_isCurrentSession(session)) {
      _listRequest++;
      _requestPending = false;
      _clearList();
      return;
    }
    if (!isRefresh &&
        (_requestPending || !_hasNext ||
            _listSession != session || _listType != couponType)) {
      return;
    }
    final cursor = isRefresh || _list.isEmpty
        ? null
        : _list.last.couponDistributeRecordId;
    if (!isRefresh && (cursor == null || cursor.isEmpty)) {
      _refreshController.loadNoData();
      return;
    }

    if (isRefresh && _listSession != null && _listSession != session) {
      setState(() {
        _list = [];
        _hasNext = false;
      });
    }
    final requestedType = couponType;
    final request = ++_listRequest;
    _requestPending = true;
    try {
      final value = await _repository.welfareUserCoupon(
        id: cursor,
        status: widget.status,
        type: requestedType,
      );
      if (!mounted || request != _listRequest) return;
      if (!_isCurrentSession(session)) {
        _clearList();
        return;
      }
      if (value == null) throw StateError('Missing coupon page');
      final items = value.items?.whereType<MSXWelfareCenterCouponModel>().toList() ?? [];
      setState(() {
        _isWaitingLoad = false;
        _listSession = session;
        _listType = requestedType;
        _list = isRefresh ? items : [..._list, ...items];
        _hasNext = value.hasNext == true && _list.isNotEmpty;
      });
      if (isRefresh) {
        _refreshController.refreshCompleted(resetFooterState: true);
      }
      if (!_hasNext) {
        _refreshController.loadNoData();
      } else if (!isRefresh) {
        _refreshController.loadComplete();
      }
    } catch (error) {
      debugPrint('[MyWelfare] list request failed: ${error.runtimeType}');
      if (!mounted || request != _listRequest) return;
      if (!_isCurrentSession(session)) {
        _clearList();
        return;
      }
      setState(() => _isWaitingLoad = false);
      if (isRefresh) {
        _refreshController.refreshFailed();
        if (_listType != requestedType) _refreshController.loadNoData();
      } else {
        _refreshController.loadFailed();
      }
    } finally {
      if (request == _listRequest) _requestPending = false;
    }
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    if (_list.isEmpty) {
      return const MSXEmptyDataWidget();
    }
    final value = _list.elementAtOrNull(index);
    if (value != null) {
      return MSXWelfareCenterCouponWidget(
        model: value,
        useAction: MSXEventFilter.throttle('useAction', () async {
          /// 校验开通合约
          final session = _session;
          if (!_isCurrentSession(session) || _listSession != session) return;
          final isOpen = await checkIsOpenFutures();
          if (!isOpen || !_isCurrentSession(session)) return;
          switch (value.userCouponStatus) {
            case MSXWelfareCenterCouponStatus.init:
              await _getCouponTask(value, activate: true);
              break;
            case MSXWelfareCenterCouponStatus.active:

              /// 如果是合约体验金，显示去兑换弹框
              if (value.couponType == MSXWelfareCenterCouponType.futureBonus) {
                showRedemptionInstructionsDialog(
                    context: context,
                    couponDistributeRecordId:
                        value.couponDistributeRecordId.toString(),
                    balanceLowerLimit: value.balanceLowerLimit,
                    currencyName: value.currency,
                    onRefresh: _onRefresh);
              } else {
                pushToWelfareCenterUse(
                    market: value.symbol,
                    id: value.couponDistributeRecordId.toString(),
                    type: value.couponType?.value);
              }
              break;
            default:
              break;
          }
        }),
        taskAction: MSXEventFilter.throttle('taskAction', () {
          _getCouponTask(value);
        }),
      );
    } else {
      return null;
    }
  }

  /// 加载更多
  void _onLoading() {
    _getData(isRefresh: false);
  }

  /// 刷新
  void _onRefresh() {
    if (widget.onRefresh != null) {
      widget.onRefresh!();
    }
    _getData();
  }

  Widget _shimmerWidget() {
    return const SingleChildScrollView(
      physics: NeverScrollableScrollPhysics(),
      child: Column(
        children: [
          MSXWelfareCenterCouponShimmerWidget(),
          MSXWelfareCenterCouponShimmerWidget(),
          MSXWelfareCenterCouponShimmerWidget(),
          MSXWelfareCenterCouponShimmerWidget(),
          MSXWelfareCenterCouponShimmerWidget()
        ],
      ),
    );
  }

  void _showTask(
      {required MSXWelfareCenterCouponModel coupon,
      required MSXWelfareCenterCouponTaskModel task}) {
    String positiveText = context.l10n().confirm;
    switch (coupon.userCouponStatus) {
      case MSXWelfareCenterCouponStatus.init:
        positiveText = context.l10n().welfare_center_to_active;
        break;
      case MSXWelfareCenterCouponStatus.active:
        if (coupon.couponType == MSXWelfareCenterCouponType.futureBonus) {
          positiveText = context.l10n().go_redeem;
        } else {
          positiveText = context.l10n().welfare_center_to_use;
        }
        break;
      default:
        break;
    }
    showBasicDialog(
      context: context,
      title: context.l10n().welfare_center_coupon_rule,
      customContent: _taskBuilder(coupon: coupon, task: task),
      positiveText: positiveText,
      positiveOnPressed: MSXEventFilter.throttle('dialogPositivePress', () async {
        Navigator.of(context).pop();

        /// 校验开通合约
        final isOpen = await checkIsOpenFutures();
        if (!isOpen) return;
        switch (coupon.userCouponStatus) {
          case MSXWelfareCenterCouponStatus.init:
            _activeAction(task: task);
            break;
          case MSXWelfareCenterCouponStatus.active:
            if (coupon.couponType == MSXWelfareCenterCouponType.futureBonus) {
              showRedemptionInstructionsDialog(
                  context: context,
                  couponDistributeRecordId:
                      coupon.couponDistributeRecordId.toString(),
                  balanceLowerLimit: coupon.balanceLowerLimit,
                  currencyName: coupon.currency,
                  onRefresh: _onRefresh);
            } else {
              pushToWelfareCenterUse(
                  market: coupon.symbol,
                  id: coupon.couponDistributeRecordId.toString(),
                  type: coupon.couponType?.value);
            }
            break;
          default:
            break;
        }
      }),
    );
  }

  /// 任务详情
  Widget _taskBuilder(
      {required MSXWelfareCenterCouponModel coupon,
      required MSXWelfareCenterCouponTaskModel task}) {
    List<Widget> childrens = [
      MSX_RowMessageWidget(
          title: context.l10n().welfare_center_coupon_status,
          value: coupon.couponType == MSXWelfareCenterCouponType.futureBonus
              ? (widget.status == MSXWelfareCenterCouponStatus.active
                  ? context.l10n().otc_pay_method_used
                  : widget.status.name(context))
              : widget.status.name(context)),
      const SizedBox(height: 8),
    ];

    /// 激活方式
    switch (coupon.userCouponStatus) {
      case MSXWelfareCenterCouponStatus.init:
      case MSXWelfareCenterCouponStatus.active:
      case MSXWelfareCenterCouponStatus.used:
      case MSXWelfareCenterCouponStatus.expire:
        if (task.taskItemTypeConditions?.isNotEmpty ?? false) {
          Widget? defaultTaskItem;
          Widget? kycTaskItem;
          for (var element in task.taskItemTypeConditions!) {
            switch (element?.taskItemType) {
              case MSXWelfareCenterTaskItemType.depositTotalNetAssets:
                defaultTaskItem = _taskItemConditionBuild(
                    conditionDescription: context
                        .l10n()
                        .welfare_center_task_deposit
                        .format([
                      element?.taskItemTypeConditions?.toDecimalString() ?? '-'
                    ]),
                    isFinished: element?.isFinished ?? false);
                break;
              case MSXWelfareCenterTaskItemType.futuresFirstTradeVolume:
                defaultTaskItem = _taskItemConditionBuild(
                    conditionDescription: context
                        .l10n()
                        .welfare_center_task_futures_first_trade
                        .format([
                      element?.taskItemTypeConditions?.toDecimalString() ?? '-'
                    ]),
                    isFinished: element?.isFinished ?? false);
                break;
              case MSXWelfareCenterTaskItemType.futuresNDayTradeVolume:
                final thresholds = element?.taskItemTypeConditions?.split(',');
                defaultTaskItem = _taskItemConditionBuild(
                    conditionDescription: context
                        .l10n()
                        .welfare_center_task_futures_trade
                        .format([
                      thresholds?.firstOrNull ?? '-',
                      thresholds?.lastOrNull?.toDecimalString() ?? '-'
                    ]),
                    isFinished: element?.isFinished ?? false);
                break;
              case MSXWelfareCenterTaskItemType.futuresFirstTransferInAssets:
                defaultTaskItem = _taskItemConditionBuild(
                    conditionDescription: context
                        .l10n()
                        .welfare_center_task_futures_first_transfer
                        .format([
                      element?.taskItemTypeConditions?.toDecimalString() ?? '-'
                    ]),
                    isFinished: element?.isFinished ?? false);
                break;
              case MSXWelfareCenterTaskItemType.futuresTransferInTotalAssets:
                defaultTaskItem = _taskItemConditionBuild(
                    conditionDescription: context
                        .l10n()
                        .welfare_center_task_futures_transfer
                        .format([
                      element?.taskItemTypeConditions?.toDecimalString() ?? '-'
                    ]),
                    isFinished: element?.isFinished ?? false);
                break;
              case MSXWelfareCenterTaskItemType.kycPrimaryCertification:
                kycTaskItem = _taskItemConditionBuild(
                    conditionDescription: context.l10n().auth_verification,
                    isFinished: element?.isFinished ?? false);
                break;
              case MSXWelfareCenterTaskItemType.kycAdvancedCertification:
                kycTaskItem = _taskItemConditionBuild(
                    conditionDescription: context.l10n().auth_verification,
                    isFinished: element?.isFinished ?? false);
                break;
              case MSXWelfareCenterTaskItemType.kycEnterpriseCertification:
                kycTaskItem = _taskItemConditionBuild(
                    conditionDescription:
                        context.l10n().welfare_center_task_kyc_enterprise,
                    isFinished: element?.isFinished ?? false);
                break;
              default:
                break;
            }
          }

          List<Widget> activeItems = [];
          if (kycTaskItem != null) {
            activeItems.add(kycTaskItem);
            if (defaultTaskItem != null) {
              activeItems.add(const SizedBox(height: 8));
            }
          }
          if (defaultTaskItem != null) {
            activeItems.add(defaultTaskItem);
          }
          if (activeItems.isNotEmpty) {
            Widget activeTypeWidget =
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                context.l10n().welfare_center_active_mode,
                style: context.h4(),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: activeItems),
              )
            ]);
            childrens.add(activeTypeWidget);
            childrens.add(const SizedBox(height: 8));
          }

          if (defaultTaskItem != null) {
            double progress = 0;
            if (coupon.thresholdValue != null && coupon.thresholdValue != 0) {
              progress = (coupon.currentValue ?? 0) / coupon.thresholdValue!;
            }

            /// 进度
            Widget progressWidget = Column(children: [
              MSX_RowMessageWidget(
                  title: context.l10n().welfare_center_progress,
                  value:
                      '${coupon.currentValue?.toDecimalString() ?? '-'}/${coupon.thresholdValue?.toDecimalString() ?? '-'}'),
              const SizedBox(height: 6),
              Container(
                height: 6,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(3),
                ),
                clipBehavior: Clip.antiAlias,
                child: LinearProgressIndicator(
                  value: progress,
                  backgroundColor: context.cvColors().blackWhiteA8,
                  color: context.cvColors().main,
                ),
              )
            ]);
            childrens.add(progressWidget);
            childrens.add(const SizedBox(height: 20));
          }
        }
        break;
      default:
        break;
    }

    /// 限定条件:合约赠金限定条件(杠杆、交易对),合约体验金限定条件（抵扣比例、合约账户自有资金余额）
    childrens.add(Column(children: [
      MSX_RowMessageWidget(
          title: coupon.couponType == MSXWelfareCenterCouponType.futureExperience
              ? context.l10n().welfare_center_lever_limit
              : context.l10n().deduction_ratio,
          value: coupon.couponType == MSXWelfareCenterCouponType.futureExperience
              ? '${coupon.lever ?? '-'}X'
              : '${coupon.deductionRatio == null ? "-%" : (coupon.deductionRatio!.decimal * 100.decimal).toString().toPercentsString(mode: MSXRoundingMode.truncate, scale: 0)}%'),
      const SizedBox(height: 8),
      Visibility(
        visible: coupon.couponType != MSXWelfareCenterCouponType.futureBonus ||
            (coupon.balanceLowerLimit != null &&
                coupon.balanceLowerLimit!.toDouble() > 0),
        child: MSX_RowMessageWidget(
            title: coupon.couponType == MSXWelfareCenterCouponType.futureExperience
                ? context.l10n().welfare_center_symbol_limit
                : context.l10n().futures_balance_own_funds,
            value: coupon.couponType == MSXWelfareCenterCouponType.futureExperience
                ? coupon.symbol?.toUpperCase() ?? '-'
                : '≥ ${coupon.balanceLowerLimit} ${coupon.currency?.toUpperCase() ?? '-'}'),
      ),
    ]));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: childrens,
    );
  }

  RichText _taskItemConditionBuild(
      {required String conditionDescription, required bool isFinished}) {
    return RichText(
      textAlign: TextAlign.end,
      text: TextSpan(
        style: context.h4().copyWith(color: context.cvColors().textFirst),
        children: [
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Image.asset(
              isFinished
                  ? context.asset(MsximageAsset.assetWebpMsxIconsPass, noDark: true)
                  : context.asset(MsximageAsset.assetWebpMsxIconsError, noDark: true),
              alignment: Alignment.centerLeft,
              width: 16,
              height: 14,
            ),
          ),
          TextSpan(text: conditionDescription),
        ],
      ),
    );
  }
}
