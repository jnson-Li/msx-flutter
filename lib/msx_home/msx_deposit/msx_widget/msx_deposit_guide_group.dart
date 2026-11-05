import 'package:auto_size_text/auto_size_text.dart';
import 'package:card_swiper/card_swiper.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_extension/msx_double_extension.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_time_countdown_widget.dart';
import 'package:msx/msx_untils/msx_common_url.dart';
import 'package:msx/msx_home/msx_deposit/msx_common/msx_deposit_common.dart';
import 'package:msx/msx_home/msx_deposit/msx_controller/msx_home_deposit_guide_controller.dart';
import 'package:msx/msx_home/msx_deposit/msx_model/msx_deposit_model.dart';
import 'package:msx/msx_home/msx_deposit/msx_widget/msx_deposit_progress_widget.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_constant.dart';

class MSXDepositGuideGroup extends StatefulWidget {
  const MSXDepositGuideGroup({super.key});

  @override
  State<MSXDepositGuideGroup> createState() => MSXHomeDepositGuideGroupState();
}

class MSXHomeDepositGuideGroupState extends State<MSXDepositGuideGroup> {
  final _mController = Get.find<MSXHomeDepositGuideController>();
  var swipeWidgets = [];
  Rx<MSXDepositActiveFlow?> activeFlows = MSXDepositActiveFlow().obs;

  @override
  void initState() {
    super.initState();
    // 新手任务卡片曝光埋点
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _trackGuidedTasksExposure();
    });
  }

  @override
  void dispose() {
    super.dispose();
  }

  /// 新手任务卡片曝光埋点
  void _trackGuidedTasksExposure() {
    // 根据当前状态决定埋点类型
    if (_mController.currentDepositType.value == DEPOSIT_TRADE) {
      // 交易状态
      MSXHomeEventsTracker.trackGuidedTasksShow(objId: MSXHomeElementIds.guidedTasksTrade);
    } else if (_mController.isTimeLimitActive.value) {
      // 限时充值状态
      MSXHomeEventsTracker.trackGuidedTasksShow(objId: MSXHomeElementIds.guidedTasksLimitedTimeDeposit);
    } else {
      // 充值状态
      MSXHomeEventsTracker.trackGuidedTasksShow(objId: MSXHomeElementIds.guidedTasksDeposit);
    }
  }

  /// 新手任务卡片点击埋点
  void _trackGuidedTasksClick(String buttonName) {
    MSXHomeEventsTracker.trackGuidedTasksClick(objId: MSXHomeElementIds.taskCard, buttonName: buttonName);
  }

  double _dragOffset = 0.0;

  @override
  Widget build(BuildContext context) {
    swipeWidgets.clear();
    swipeWidgets.add(_getDepositWidget());
    swipeWidgets.add(_buildTradeWidget());
    var colorList = _getColorList(_mController.depositGuideProgressValue.value);
    return Container(
        margin: const EdgeInsets.symmetric(horizontal: MSXUIConstants.px_16),
        decoration: BoxDecoration(
          border: Border.all(width: 0.5, color: context.cvColors().borderStrong),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: context.cvColors().colorBlack.withValues(alpha: 0.08),
              blurRadius: 32,
              offset: const Offset(0, 12),
              spreadRadius: 0,
            )
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(
              height: MSXUIConstants.px_33,
            ),
            Obx(
              () => Stack(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: MSXUIConstants.px_7, left: 30, right: 30),
                    child: SizedBox(
                        height: MSXUIConstants.px_6,
                        child: CustomPaint(
                          painter: MSXDepositProgressWidget(
                            _mController.depositGuideProgressValue.value,
                            context.cvColors().borderStrong,
                            context.cvColors().main,
                            1,
                          ),
                          child: Container(),
                        )),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.px_5),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildIconText(context.l10n().jc_register, colorList[0]),
                        _buildIconText(context.l10n().home_limit_time_deposit, colorList[1]),
                        _buildIconText(context.l10n().msx_pay_recharge, colorList[2]),
                        _buildIconText(context.l10n().msx_pay_transaction, colorList[3]),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(
              height: MSXUIConstants.commonPageMarginPro,
            ),
            SizedBox(
              height: MSXUIConstants.px_162,
              child: _depositBanner(),
            ),
          ],
        )).marginOnly(bottom: MSXUIConstants.px_10);
  }

  ///充值banner
  Widget _depositBanner() {
    return Container(
      decoration: BoxDecoration(
          color: context.cvColors().bgFirst,
          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(MSXUIConstants.px_24))),
      child: Stack(
        children: [
          Listener(
            onPointerUp: (details) {
              if (_dragOffset > 20) {
                String wealCenterUrl = MSXAppInfoManager().getBaseH5(MSXCommonlH5Url.wealCenterUrl);
                pushToWebView(url: wealCenterUrl);
              }
            },
            child: NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                double maxScroll = (swipeWidgets.length - 1) * kJCScreenUtil.screenWidth;
                double currentOffset = notification.metrics.pixels;
                double extra = currentOffset - maxScroll;

                if (extra > 0) {
                  setState(() {
                    _dragOffset = extra.clamp(0, 100); // 最大拉出 100px
                  });
                } else {
                  setState(() => _dragOffset = 0);
                }
                return false;
              },
              child: Swiper(
                autoplayDisableOnInteraction: false,
                indicatorLayout: PageIndicatorLayout.NONE,
                itemCount: swipeWidgets.length,
                physics: const BouncingScrollPhysics(),
                loop: false,
                viewportFraction: 0.92,
                scale: 0.95,
                autoplay: false,
                itemBuilder: (context, index) {
                  return swipeWidgets[index];
                },
              ),
            ),
          ),
          // 隐藏控件（在最后一页右边）
          if (_dragOffset > 20)
            Positioned(
              right: 20,
              top: 74,
              child: _buildHiddenButton(),
            ),
        ],
      ),
    );
  }

  ///显示下一页
  Widget _buildHiddenButton() {
    return SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxHomeDepositBannerNext));
  }

  Widget _buildIconText(String text, Color pointColor) {
    return Column(
      mainAxisSize: MainAxisSize.min, // 自适应高度
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(width: 4, color: context.cvColors().borderGutter),
            color: pointColor,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                offset: const Offset(0, 4),
                blurRadius: 12,
                spreadRadius: 0,
              )
            ],
          ),
        ),
        const SizedBox(height: 17),
        Container(
            width: 70,
            height: 32,
            alignment: Alignment.topCenter,
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: context.cvColors().textSecond.s12W400,
            ))
      ],
    );
  }

  /// 限时充值和充值样式
  Widget _getDepositWidget() {
    return Obx(
      () => Container(
        height: MSXUIConstants.px_162,
        padding: const EdgeInsets.only(
            top: MSXUIConstants.px_14, left: MSXUIConstants.px_10, right: MSXUIConstants.px_10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
                height: MSXUIConstants.px_24,
                child: Text(
                  ((_mController.isTimeLimitActive.value &&
                              !(_mController.depositFlow.value?.finishInLimitTime ?? false)) ||
                          (_mController.depositFlow.value?.finishInLimitTime ?? false))
                      ? context.l10n().home_time_limit_deposit_reward
                      : context.l10n().home_deposit_reward_title,
                  style: context.cvColors().textFirst.s18W600,
                )),
            const SizedBox(
              height: MSXUIConstants.px_4,
            ),
            _buildDepositContent(),
            const SizedBox(
              height: MSXUIConstants.px_14,
            ),
            _buildTimeLimitFunctionWidget(),
            const SizedBox(
              height: MSXUIConstants.px_14,
            ),
            getDepositBottom()
          ],
        ),
      ),
    );
  }

  ///限时充值和充值content
  Widget _buildDepositContent() {
    ///进行中||已完成并且是限时任务
    if ((_mController.isTimeLimitActive.value &&
            !(_mController.depositFlow.value?.finishInLimitTime ?? false)) ||
        (_mController.depositFlow.value?.finishInLimitTime ?? false)) {
      ///限时充值文案
      return _buildTimeLimitDepositCardContent(
          '${_mController.depositDetail.value?.timeLimitReward?.rewardFaceValue?.removeZero}');
    } else {
      ///充值文案
      return _buildDepositCardContent();
    }
  }

  ///充值底部样式切换逻辑
  Widget getDepositBottom() {
    if (_mController.depositDetail.value?.needKyc ?? false) {
      return _buildKycWidget();
    } else if (_mController.depositFlow.value?.status == FINISHED) {
      return _buildTimeLimteDepositComplete();
    } else {
      if (_mController.isTimeLimitActive.value) {
        return _buildTimeLimitDepositBottom(
            '${_mController.depositDetail.value?.tasks?[0].reward?.rewardFaceValue?.removeZero}',
            ' ${_mController.depositDetail.value?.timeLimitReward?.rewardFaceValue?.removeZero}${DEPOSIT_MAX_VALUE} ${_mController.depositDetail.value?.timeLimitReward?.rewardUnit?.toUpperCase()}');
      } else {
        return _buildTimeLimitDepositBottom('',
            '${_mController.depositDetail.value?.tasks?[0].reward?.rewardFaceValue?.removeZero} ${_mController.depositDetail.value?.tasks?[0].reward?.rewardUnit?.toUpperCase()}');
      }
    }
  }

  ///交易
  Widget _buildTradeWidget() {
    return Obx(
      () => Container(
        height: MSXUIConstants.px_162,
        padding: const EdgeInsets.only(
            top: MSXUIConstants.px_14, left: MSXUIConstants.px_10, right: MSXUIConstants.px_10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
                height: MSXUIConstants.px_24,
                child: Text(
                  context.l10n().home_deposit_trade_max_reward,
                  style: context.cvColors().textFirst.s18W600,
                )),
            const SizedBox(
              height: MSXUIConstants.px_8,
            ),
            _buildTradeCardContent(),
            const SizedBox(
              height: MSXUIConstants.px_34,
            ),
            Row(
              mainAxisAlignment: (_mController.tradeDetail.value?.needKyc ?? false)
                  ? MainAxisAlignment.start
                  : MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                ///交易KYC显示去KYC文案
                if (_mController.tradeDetail.value?.needKyc ?? false)
                  Expanded(child: _buildTradeToKycText()),

                ///非KYC并且交易节点未完成显示倒计时
                Visibility(
                  visible: (_mController.activeEndTime.value != 0 &&
                      !(_mController.tradeDetail.value?.needKyc ?? false)),
                  child: MSXSpotTimeCountdownWidget.fromMilliseconds(
                    targetTimeMs: _mController.activeEndTime.value ?? 0,
                    onComplete: () {
                      _mController.sendDespoitGuideEnded();
                    },
                  ),
                ),
                _mController.currentDepositType.value == DEPOSIT_TRADE
                    ? _buildTradeBottom()
                    : _buildDisableButton(context.l10n().msx_pay_transaction)
              ],
            ),
          ],
        ),
      ),
    );
  }

  ///交易底部
  Widget _buildTradeBottom() {
    if (_mController.tradeDetail.value?.needKyc ?? false) {
      return InkWell(
        onTap: () {
          _trackGuidedTasksClick('Trade'); // 新手任务卡片点击埋点
          pushToVerification(context);
        },
        child: Container(
          width: MSXUIConstants.px_98,
          height: MSXUIConstants.px_32,
          decoration: BoxDecoration(
            color: context.cvColors().green,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Center(
            child: Text(
              context.l10n().home_deposit_to_kyc,
              style: context.cvColors().white.s12W500,
            ),
          ),
        ),
      );
    } else {
      return InkWell(
        onTap: () {
          _trackGuidedTasksClick('Trade'); // 新手任务卡片点击埋点
          pushToFuturesUsdMTrade();
        },
        child: Container(
          width: MSXUIConstants.px_98,
          height: MSXUIConstants.px_32,
          decoration: BoxDecoration(
              color: context.cvColors().main,
              borderRadius: const BorderRadius.all(Radius.circular(6))),
          child: Center(
            child: Text(
              context.l10n().msx_pay_transaction,
              style: context.cvColors().textFirst.s12W500,
            ),
          ),
        ),
      );
    }
  }

  ///限制充值内容
  Widget _buildTimeLimitDepositCardContent(String award) {
    ///奖励金类型
    String TimeLimitRewardTypeValue = _mController.getRewardType(
        context, _mController.depositDetail.value?.timeLimitReward?.rewardType ?? '');
    String timeLimitRewadrd =
        '${_mController.depositDetail.value?.timeLimitReward?.rewardFaceValue?.removeZero}';

    ///奖励金单位
    String timeLimitUnit =
        _mController.depositDetail.value?.timeLimitReward?.rewardUnit?.toUpperCase() ??
            DEPOIST_UNIT;

    ///任务门槛
    String indicator =
        _mController.depositDetail.value?.tasks?[0].indicator ?? DEPOSIT_REWARD_LIMIT;
    String normalRewward =
        '${_mController.depositDetail.value?.tasks?[0].reward?.rewardFaceValue?.removeZero}';
    String normalRewwardUnit =
        '${_mController.depositDetail.value?.tasks?[0].reward?.rewardUnit?.toUpperCase()}';
    String rewardTypeValue;
    rewardTypeValue = _mController.getRewardType(
        context, _mController.depositDetail.value?.tasks?[0].reward?.rewardType ?? '');
    return _getHighlightText(
        '${context.l10n().home_deposit_limit_card_reward_text_one.format([
              '${indicator}${timeLimitUnit}',
              '${timeLimitRewadrd}${DEPOSIT_MAX_VALUE}${timeLimitUnit}${TimeLimitRewardTypeValue}'
            ])}',
        '${timeLimitRewadrd}${DEPOSIT_MAX_VALUE}${timeLimitUnit}',
        '，${context.l10n().home_deposit_limit_card_reward_text_two.format([
              '${indicator}${normalRewwardUnit}',
              '${normalRewward}${normalRewwardUnit}${rewardTypeValue}'
            ])}',
        '${normalRewward}${normalRewwardUnit}');
  }

  ///充值任务
  Widget _buildDepositCardContent() {
    var depositContent = context.l10n().home_deposit_card_reward_text;
    if (depositContent.isNullOrEmpty) return Container();
    String indicator =
        _mController.depositDetail.value?.tasks?[0].indicator ?? DEPOSIT_REWARD_LIMIT;
    String normalReward =
        '${_mController.depositDetail.value?.tasks?[0].reward?.rewardFaceValue?.removeZero ?? DEPOSIT_REWARD_LIMIT}';
    String normalRewardUnit =
        '${_mController.depositDetail.value?.tasks?[0].reward?.rewardUnit?.toUpperCase() ?? DEPOIST_UNIT}';
    String rewardTypeValue = _mController.getRewardType(
        context, _mController.depositDetail.value?.tasks?[0].reward?.rewardType ?? '');
    var content = depositContent.format([
      '${indicator}${normalRewardUnit}',
      '${normalReward}${normalRewardUnit}${rewardTypeValue}'
    ]);

    return _getHighlightText(content, '${normalReward}${normalRewardUnit}', '', '');
  }

  ///交易内容
  Widget _buildTradeCardContent() {
    var tasks = _mController.tradeDetail.value?.tasks;

    ///现货数据
    String? spotIndicator;
    String? spotRewardFaceValue;
    String? spotUnit;
    String? spotRewardType;

    ///合约数据
    String? futureIndicator;
    String? futureRewardFaceValue;
    String? futureUnit;
    String? futureRewardType;

    if (tasks != null) {
      for (var task in tasks) {
        if (task.taskType == SPOT_TRADE) {
          spotIndicator = task.indicator;
          spotRewardFaceValue = '${task.reward?.rewardFaceValue?.removeZero}';
          spotUnit = task.reward?.rewardUnit?.toUpperCase() ?? DEPOIST_UNIT;
          spotRewardType = _mController.getRewardType(context, task.reward?.rewardType ?? '');
        } else if (task.taskType == FUTURE_TRADE) {
          futureIndicator = task.indicator;
          futureRewardFaceValue = '${task.reward?.rewardFaceValue?.removeZero}';
          futureUnit = task.reward?.rewardUnit?.toUpperCase() ?? DEPOIST_UNIT;
          futureRewardType = _mController.getRewardType(context, task.reward?.rewardType ?? '');
        }
      }
    }
    return _getHighlightText(
        '${context.l10n().home_trade_card_spot_text.format([
              '${spotIndicator}${spotUnit}',
              '${spotRewardFaceValue}${TRADE_MAX_VALUE}${spotUnit}${spotRewardType}'
            ])}，',
        '${spotRewardFaceValue}${TRADE_MAX_VALUE}${spotUnit}',
        '${context.l10n().home_trade_card_future_text.format([
              '${futureIndicator}${futureUnit}',
              '${futureRewardFaceValue}${TRADE_MAX_VALUE}${futureUnit}${futureRewardType}'
            ])}',
        '${futureRewardFaceValue}${TRADE_MAX_VALUE}${futureUnit}');
  }

  ///限时交易提示充值
  Widget _buildTimeLimitFunctionWidget() {
    return SizedBox(
      height: MSXUIConstants.px_14,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: SizedBox(
                height: MSXUIConstants.px_4,
                child: CustomPaint(
                  painter: MSXDepositProgressWidget(
                    _mController.calculateProgress(),
                    context.cvColors().borderStrong,
                    context.cvColors().textFirst,
                    MSXUIConstants.px_4,
                  ),
                  child: Container(),
                )),
          ),
          const SizedBox(
            width: MSXUIConstants.px_16,
          ),
          Text(
              '${(_mController.depositDetail.value?.tasks?[0].progress?.toDouble().toInt() ?? 0) >= (_mController.depositDetail.value?.tasks?[0].indicator?.toDouble() ?? 0) ? (_mController.depositDetail.value?.tasks?[0].indicator) : _mController.depositDetail.value?.tasks?[0].progress?.toDouble().toInt()}',
              style: context.cvColors().textFirst.s12W400),
          const SizedBox(width: 4),
          Text(
            ///最大值100
            '/${_mController.depositDetail.value?.tasks?[0].indicator ?? DEPOSIT_REWARD_LIMIT}',
            style: context.cvColors().textThird.s12W400,
          )
        ],
      ),
    );
  }

  ///限时未完成
  Widget _buildTimeLimitDepositBottom(String minAwardU, String maxAwardU) {
    return Obx(
      () => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RichText(
                  text: TextSpan(children: <TextSpan>[
                TextSpan(
                    text: minAwardU,
                    style: context.font16().copyWith(
                        color: context.cvColors().textDisable,
                        fontWeight: FontWeight.w400,
                        height: 1,
                        decoration: TextDecoration.lineThrough)),
                TextSpan(text: '${maxAwardU}', style: context.cvColors().textFirst.s16W500),
              ])),
              const SizedBox(
                height: MSXUIConstants.px_4,
              ),
              Visibility(
                visible: _mController.isTimeLimitActive.value
                    ? _mController.limitTimeDepositEndTime.value != 0
                    : _mController.activeEndTime.value != 0,
                child: MSXSpotTimeCountdownWidget.fromMilliseconds(
                  targetTimeMs: _mController.isTimeLimitActive.value
                      ? _mController.limitTimeDepositEndTime.value
                      : _mController.activeEndTime.value ?? 0,
                  onComplete: () {
                    Future.delayed(const Duration(milliseconds: 500), () {
                      //     ///限时充值未完成结束
                      _mController.limitTimeDepositToDeposit();
                    });
                  },
                ),
              ),
            ],
          ),
          InkWell(
            onTap: () {
              _trackGuidedTasksClick('Deposit'); // 新手任务卡片点击埋点
              pushDepositDialog(context);
            },
            child: Container(
              width: MSXUIConstants.px_98,
              height: MSXUIConstants.px_32,
              decoration: BoxDecoration(
                  color: context.cvColors().bgInversePrimary,
                  borderRadius: const BorderRadius.all(Radius.circular(6))),
              child: Center(
                child: Text(
                  context.l10n().msx_pay_deposit,
                  style: context.cvColors().textInverseMain.s12W500,
                ),
              ),
            ),
          )
        ],
      ),
    );
  }

  ///禁用按钮样式
  Widget _buildDisableButton(String bnValue) {
    return Container(
      width: MSXUIConstants.px_98,
      height: MSXUIConstants.px_32,
      decoration: BoxDecoration(
          color: context.cvColors().bgDisable, borderRadius: const BorderRadius.all(Radius.circular(6))),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SvgPicture.asset(
            context.asset(MsximageAsset.assetSvgMsxHomeDepositDisable, noDark: true),
            colorFilter: ColorFilter.mode(context.cvColors().textDisable, BlendMode.srcIn),
          ),
          const SizedBox(
            width: MSXUIConstants.px_4,
          ),
          Text(
            bnValue,
            style: context.cvColors().textDisable.s12W500,
          )
        ],
      ),
    );
  }

  ///去KYC
  Widget _buildKycWidget() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: getDepositRewardText(true),
        ),
        InkWell(
          onTap: () {
            _trackGuidedTasksClick('Use'); // 新手任务卡片点击埋点
            pushToVerification(context);
          },
          child: Container(
            width: MSXUIConstants.px_98,
            height: MSXUIConstants.px_32,
            decoration: BoxDecoration(
              color: context.cvColors().green,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Center(
              child: Text(
                context.l10n().home_deposit_to_kyc,
                style: context.cvColors().white.s12W500,
              ),
            ),
          ),
        )
      ],
    );
  }

  ///交易Kyc
  Widget _buildTradeToKycText() {
    String rewardTypeValue = '';
    String rewardValue = '';
    String unit = '';

    ///拿到交易完成任务
    _mController.tradeDetail.value?.tasks?.map((task) {
      if ((task.progress?.toDouble() ?? 0.0) >= (task.indicator?.toDouble() ?? 0.0)) {
        rewardTypeValue = _mController.getRewardType(context, task.reward?.rewardType ?? '');
        rewardValue = '${task.reward?.rewardFaceValue?.removeZero}';
        unit = '${task.reward?.rewardUnit?.toUpperCase()}';
      }
    }).toList();
    return _getHighlightText(
        context
            .l10n()
            .home_deposit_reward_to_kyc
            .format(['${rewardValue}${unit}${rewardTypeValue}']),
        '${rewardValue}${unit}${rewardTypeValue}',
        '',
        '');
  }

  ///限时完成
  Widget _buildTimeLimteDepositComplete() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: getDepositRewardText(false),
        ),
        InkWell(
          onTap: () {
            _trackGuidedTasksClick('Use'); // 新手任务卡片点击埋点
            _mController.pushPage();
          },
          child: Container(
            width: MSXUIConstants.px_98,
            height: MSXUIConstants.px_32,
            decoration: BoxDecoration(
              color: context.cvColors().green,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Center(
              child: Text(
                context.l10n().welfare_center_to_use,
                style: context.cvColors().white.s12W500,
              ),
            ),
          ),
        )
      ],
    );
  }

  Widget getDepositRewardText(bool isKyc) {
    String rewardTypeValue = '';
    String rewardValue = '';
    String unit = '';

    ///限时充值和充值
    bool finishInLimitTime = _mController.depositFlow.value?.finishInLimitTime ?? false;

    ///限时时间内或者限时完成
    if (finishInLimitTime || (_mController.isTimeLimitActive.value && !finishInLimitTime)) {
      var timeLimitReward = _mController.depositDetail.value?.timeLimitReward;
      rewardValue = '${timeLimitReward?.rewardFaceValue?.removeZero}';
      unit = timeLimitReward?.rewardUnit?.toUpperCase() ?? DEPOIST_UNIT;
      rewardTypeValue = _mController.getRewardType(context, timeLimitReward?.rewardType ?? '');
    } else {
      var reward = _mController.depositDetail.value?.tasks?[0].reward;
      rewardValue = '${reward?.rewardFaceValue?.removeZero}';
      unit = '${reward?.rewardUnit?.toUpperCase()}';
      rewardTypeValue = _mController.getRewardType(context, reward?.rewardType ?? '');
    }

    return _getHighlightText(
        isKyc
            ? context
                .l10n()
                .home_deposit_reward_to_kyc
                .format(['${rewardValue}${unit}${rewardTypeValue}'])
            : context
                .l10n()
                .home_deposit_card_get_reward_text
                .format(['${rewardValue}${unit}${rewardTypeValue}']),
        '${rewardValue}${unit}${rewardTypeValue}',
        '',
        '');
  }

  Widget _getHighlightText(String text, String keyword, String text2, String keyword2) {
    TextStyle? normalStyle = context.cvColors().textThird.s12W400;
    TextStyle? highlightStyle = context.cvColors().textFirst.s12W400;
    if (keyword.isEmpty || !text.contains(keyword)) {
      return Text(text, style: normalStyle);
    }

    List<TextSpan> spans = [];
    int start = 0;
    int index;
    //part 1
    while ((index = text.indexOf(keyword, start)) != -1) {
      if (index > start) {
        spans.add(TextSpan(text: text.substring(start, index), style: normalStyle));
      }
      spans.add(TextSpan(text: keyword, style: highlightStyle));
      start = index + keyword.length;
    }

    if (start < text.length) {
      spans.add(TextSpan(text: text.substring(start), style: normalStyle));
    }

    if (text2.isNotNullOrEmpty) {
      int start2 = 0;
      int index2;

      while ((index2 = text2.indexOf(keyword2, start2)) != -1) {
        if (index2 > start2) {
          spans.add(TextSpan(text: text2.substring(start2, index2), style: normalStyle));
        }
        spans.add(TextSpan(text: keyword2, style: highlightStyle));
        start2 = index2 + keyword2.length;
      }

      if (start2 < text2.length) {
        spans.add(TextSpan(text: text2.substring(start2), style: normalStyle));
      }
    }
    return AutoSizeText.rich(
      TextSpan(children: spans),
      maxLines: 2,
      minFontSize: 8,
    );
  }

  /// 根据进度获取节点颜色
  List<Color> _getColorList(double value) {
    if (value <= 0.0) {
      return [
        context.cvColors().textSecond,
        context.cvColors().borderStrong,
        context.cvColors().borderStrong,
        context.cvColors().borderStrong
      ];
    }
    if (value <= 0.2) {
      return [
        context.cvColors().main,
        context.cvColors().textSecond,
        context.cvColors().borderStrong,
        context.cvColors().borderStrong
      ];
    }
    if (value <= 0.5) {
      return [
        context.cvColors().main,
        context.cvColors().main,
        context.cvColors().textSecond,
        context.cvColors().borderStrong
      ];
    }
    if (value <= 0.8) {
      return [
        context.cvColors().main,
        context.cvColors().main,
        context.cvColors().main,
        context.cvColors().textSecond
      ];
    }
    return [
      context.cvColors().main,
      context.cvColors().main,
      context.cvColors().main,
      context.cvColors().main
    ];
  }
}
