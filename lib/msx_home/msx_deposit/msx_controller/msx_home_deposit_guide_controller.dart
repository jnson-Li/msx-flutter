import 'package:dartx/dartx.dart';

import 'package:msx/msx_apis/msx_k_line/msx_spot_k_line_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_limit_time_deposit_event.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_untils/msx_common_url.dart';
import 'package:msx/msx_home/msx_deposit/msx_common/msx_deposit_common.dart';
import 'package:msx/msx_home/msx_deposit/msx_model/msx_deposit_model.dart';
import 'package:msx/msx_home/msx_deposit/msx_repository/msx_deposit_guide_repository.dart';

class MSXHomeDepositGuideController extends GetxController {
  /// 充值状态 0注册 1.限时充值 2.充值 3交易
  RxInt currentDepositType = DEPOSIT_TIMELIMIT.obs;

  /// -1 加载中...0 总资产 1 2充值活动
  RxInt pageType = HOME_HEAD_LOADING.obs;
  final repository = MSXDepositGuideRepository();

  ///活动天数
  int activeTime = HOME_HEAD_ASSETS;

  ///活动任务列表
  Rx<MSXDepositActiveFlow?> activeFlows = MSXDepositActiveFlow().obs;

  ///充值活动进度
  Rx<MSXNodeFlow?> depositFlow = MSXNodeFlow().obs;

  ///交易活动进度
  Rx<MSXNodeFlow?> tradeFlow = MSXNodeFlow().obs;

  ///充值详情
  Rx<MSXDepositActiveDetail?> depositDetail = MSXDepositActiveDetail().obs;

  ///交易详情
  Rx<MSXDepositActiveDetail?> tradeDetail = MSXDepositActiveDetail().obs;

  ///充值进度
  Rx<double> depositGuideProgressValue = 0.0.obs;

  ///充值卡片进度
  Rx<double> depositCardValue = 0.0.obs;

  ///充值结束时间
  Rx<int> limitTimeDepositEndTime = 0.obs;

  ///活动结束时间
  Rx<int?> activeEndTime = 0.obs;

  ///当前是否是限时任务
  Rx<bool> isTimeLimitActive = false.obs;

  ///服务器时间
  late int serverTime;

  @override
  void onInit() {
    super.onInit();
  }

  ///显示总资产
  void _showAssets() {
    pageType.value = HOME_HEAD_ASSETS;
    update();
  }

  ///获取活动数据
  void requestServerTimeAndDepositActive() {
    try {
      MSXSpotRepository().time().then((serverTime) {
        if (serverTime != null) {
          this.serverTime = serverTime;
          var showDepositGuide = isShowDepositGuide();
          if (showDepositGuide) {
            getDeposityGuideActiveFlow();
            return;
          }
          _showAssets();
        } else {
          _showAssets();
        }
      }).catchError((error) {
        _showAssets();
      });
    } catch (e) {
      _showAssets();
    }
  }

  ///30天以外不调用充值引导接口
  bool isShowDepositGuide() {
    ///获取用户注册时间
    String? regTime = MSXUserInfoManager().getUserInfo()?.regTime;
    if (regTime != null) {
      var regTimeUTC = '${regTime}Z';
      ///转换成UTC时间
      DateTime userRegTime =
          DateTime.parse(regTimeUTC).toUtc();
      ///注册30天以内用户
      if (userRegTime.millisecondsSinceEpoch+get30Day()>= serverTime) {
        return true;
      } else {
        return false;
      }
    }
    return false;
  }

  void getDeposityGuideActiveFlow() async {
    try {
      MSXDepositActiveFlow? depositActiveFlow =
          await repository.getDeposityGuideActiveFlow();
      activeFlows.value = depositActiveFlow;

      ///接口没有返回数据
      if (depositActiveFlow.isNull) {
        _showAssets();
        return;
      }

      ///超过30天任务关闭
      var showDepositGuideActive = isShowDepositGuideActive();
      if (!showDepositGuideActive) {
        _showAssets();
        return;
      }
      activeEndTime.value = depositActiveFlow?.expireTime;
      MSXNodeFlow? currentNodeFlow;
      await activeFlows.value?.nodeFlow?.map((active) {
        if (active.status == ACTIVE) {
          currentNodeFlow = active;
        }
        if (active.nodeType == DEPOSIT) {
          depositFlow.value = active;
          depositDetail.value = active.detail;
        } else if (active.nodeType == TRADE) {
          tradeFlow.value = active;
          tradeDetail.value = active.detail;
          if (tradeFlow.value?.status == FINISHED) {
            _showAssets();
            return;
          }
        }
      },
      ).toList();
      _handlerActiveFlow(currentNodeFlow);
    } catch (e) {
      _showAssets();
    }
  }

  ///处理活动任务
  void _handlerActiveFlow(MSXNodeFlow? currentNodeFlow) {
    ///限时充值或充值节点
    if (currentNodeFlow?.nodeType == DEPOSIT) {
      isTimeLimitActive.value = checkTimeLimitActive(currentNodeFlow);
      if (isTimeLimitActive.value) {
        depositGuideProgressValue.value = 0.2;
        currentDepositType.value = DEPOSIT_TIMELIMIT;
        eventBus
            .fire(MSXLimitTimeDepositEvent(true, limitTimeDepositEndTime.value));
      } else {
        depositGuideProgressValue.value = 0.5;
        currentDepositType.value = DEPOSIT_DEPOSIT;
        eventBus
            .fire(MSXLimitTimeDepositEvent(false, limitTimeDepositEndTime.value));
      }
      update();
    }

    ///交易节点
    else if (currentNodeFlow?.nodeType == TRADE) {
      depositGuideProgressValue.value = 0.8;
      currentDepositType.value = DEPOSIT_TRADE;
      eventBus.fire(MSXLimitTimeDepositEvent(false, 0));
    } else {
      _showAssets();
      return;
    }
    pageType.value = HOME_HEAD_DEPOSIT_GUIDE;
    update();
  }

  ///计算百分比
  double calculateProgress() {
    double progress;
    double maxProgress;
    progress = depositDetail.value?.tasks?[0].progress?.toDouble() ?? 0.0;
    maxProgress = depositDetail.value?.tasks?[0].indicator?.toDouble() ?? 100.0;
    var calculateProgress = progress / maxProgress;
    return calculateProgress > 1.0 ? 1.0 : calculateProgress;
  }

  ///是否是限时任务
  bool checkTimeLimitActive(MSXNodeFlow? currentNodeFlow) {
    var timeLimit = currentNodeFlow?.limitHours ?? 48;
    final regTime = activeFlows.value?.userRegTime;
    if (regTime != null) {
      var limitTimeEndTime = regTime + (timeLimit * 60 * 60 * 1000);
      var isTimeLimitTask = serverTime < limitTimeEndTime;
      if (isTimeLimitTask) {
        limitTimeDepositEndTime.value = limitTimeEndTime;
        return true;
      }
    }
    return false;
  }

  ///是否结束充值引导活动
  bool isShowDepositGuideActive() {
    ///获取用户注册时间
    var regTime = activeFlows.value?.userRegTime;
    if (regTime != null) {
      final isStartDepositActive = serverTime <
          (regTime + get30Day());
      if (isStartDepositActive) {
        return true;
      } else {
        return false;
      }
    }
    return false;
  }
  ///30day时间戳
  int get30Day(){
    return ((HOME_DEPOSIT_ACTIVE * 24 * 60 * 60 * 1000));
  }

  ///限时充值到充值状态切换
  void limitTimeDepositToDeposit() {
    requestServerTimeAndDepositActive();
  }

  ///显示充值奖励还是充值奖励
  String getDepositRaward() {
    if (isTimeLimitActive.value) {
      return '${depositDetail.value?.timeLimitReward?.rewardFaceValue ?? '15U'}';
    } else {
      return '${depositDetail.value?.tasks?[0].reward?.rewardFaceValue ?? '5U'}';
    }
  }

  ///充值引导结束发送通知
  void sendDespoitGuideEnded() {
    _showAssets();
  }

  ///double类型去小数点0
  String removeZero(double value) {
    String result =
        value % 1 == 0 ? value.toInt().toString() : value.toString();
    return result;
  }

  ///获取什么赠金
  String getRewardType(BuildContext context, String rewardType) {
    String mRewardType = context.l10n().home_deposit_future_experince;
    if (FUTURE_BONUS == rewardType) {
      mRewardType = context.l10n().home_deposit_future_bonus;
    } else if (FUTURE_EXPERIENCE == rewardType) {
      mRewardType = context.l10n().home_deposit_future_experince;
    } else if (DEDUCTION == rewardType) {
      mRewardType = context.l10n().home_deposit_dedution;
    }
    return mRewardType;
  }

  void pushPage() {
    ///是否是限时任务
    if (depositFlow.value?.finishInLimitTime ?? false) {
      ///赠金卷跳转到合约其他跳转到福利中心-卡卷中心
      if (depositDetail.value?.timeLimitReward?.rewardType ==
          FUTURE_EXPERIENCE) {
        pushToFuturesUsdMTrade();
      } else {
        // pushToWelfareCenter();
        String wealCenterUrl =
            MSXAppInfoManager().getBaseH5(MSXCommonlH5Url.wealCenterUseUrl);
        pushToWebView(url: wealCenterUrl);
      }
    } else {
      if (depositDetail.value?.tasks?[0].reward?.rewardType ==
          FUTURE_EXPERIENCE) {
        pushToFuturesUsdMTrade();
      } else {
        // pushToWelfareCenter();
        String wealCenterUrl =
            MSXAppInfoManager().getBaseH5(MSXCommonlH5Url.wealCenterUseUrl);
        pushToWebView(url: wealCenterUrl);
      }
    }
  }
}
