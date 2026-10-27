import 'dart:convert';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_quota_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_ticker_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_token_detail_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_on_chain_tracker.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_widget/msx_risk_notice/msx_on_chain_risk_kline_page_tips.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_widget/msx_risk_notice/msx_on_chain_risk_trade_confirm_dialog.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_widget/msx_risk_notice/msx_on_chain_risk_trade_page_tips.dart';
import 'package:mmkv/mmkv.dart';

class MSXOnChainRiskNoticeManager {
  static RxBool checkBoxValue = false.obs;
  static String storgeKey = 'OnChainRiskNoticeAlterFlag';

  /// 获取交易页面的风险提醒tips组件
  static Widget getTradePageTips({
    required BuildContext context,
    required MSXOnChainRiskType riskType,
    required VoidCallback closeCallback,
  }) {
    Color contentColor = context.cvColors().red;
    if (riskType == MSXOnChainRiskType.none) {
      return const SizedBox.shrink();
    } else if (riskType == MSXOnChainRiskType.notListed || riskType == MSXOnChainRiskType.lowLiquidity) {
      contentColor = context.cvColors().orange;
    }
    return MSXOnChainRiskTradePageTips(
      contentColor: contentColor,
      content: riskType.middleDesc(context),
      closeCallback: closeCallback,
    );
  }

  /// 获取K线页面的风险提醒tips组件
  static Widget getKlinePageTips({
    required BuildContext context,
    required MSXOnChainRiskType riskType,
    required VoidCallback closeCallback,
  }) {
    Color contentColor = context.cvColors().red;
    if (riskType == MSXOnChainRiskType.none) {
      return const SizedBox.shrink();
    } else if (riskType == MSXOnChainRiskType.notListed || riskType == MSXOnChainRiskType.lowLiquidity) {
      contentColor = context.cvColors().orange;
    }
    return MSXOnChainRiskKlinePageTips(
      contentColor: contentColor,
      content: riskType.middleDesc(context),
      closeCallback: closeCallback,
    );
  }

  /// 风险代币下单二次确认弹窗
  /// 二次确认弹窗不再展示标记存本地，用户选择不再提示之后存储标记
  /// 存储Key值为：合约地址_风险类型_风险详情（eg: address_2_1）
  static Future<bool?> showTradeRiskConfirmDialog({
    required BuildContext context,
    required String address,
    required MSXOnChainRiskType riskType,
    required MSXOnChainRiskDetail riskDetail,
  }) async {
    // 没有风险的代币不弹出二次弹窗
    if (riskType == MSXOnChainRiskType.none) {
      return true;
    }
    // 检查本地标记
    final localFlag = getUserOpLocal(
      address: address,
      riskType: riskType,
      riskDetail: riskDetail,
    );
    if (localFlag) {
      return true;
    }
    // 提醒弹窗逻辑
    MSXOnChainTracker.trackPageView(
      'OnChain风险项提醒弹窗',
      isDialog: true,
      extraData: {
        'riskType': riskType.shortDesc(context),
        'riskDetail': riskDetail.description(context),
      },
    );
    bool? result;
    await showBasicDialog(
      context: context,
      contentIsCenter: true,
      iconWidget: SvgPicture.asset(
        MsximageAsset.assetSvgMsxIconsDialogInfoIcon,
        width: 44,
        height: 44,
      ),
      customContent: MSXOnChainRiskTradeConfirmDialog(
        riskType: riskType,
        riskDetail: riskDetail,
        title: context.l10n().on_chain_risk_alter_title,
        checkBoxTitle: context.l10n().on_chain_risk_not_remind,
      ),
      positiveText: context.l10n().confirm,
      negativeText: context.l10n().cancel,
      positiveOnPressed: () {
        MSXOnChainTracker.trackButtonClick(
          'OnChain风险项提醒弹窗确认按钮点击',
          extraData: {
            'bCheck': checkBoxValue.value,
          },
        );
        saveUserOpLocal(
          address: address,
          riskType: riskType,
          riskDetail: riskDetail,
        );
        result = true;
        checkBoxValue.value = false;
        context.popHybrid();
      },
      negativeOnPressed: () {
        MSXOnChainTracker.trackButtonClick(
          'OnChain风险项提醒弹窗取消按钮点击',
        );
        result = false;
        checkBoxValue.value = false;
        context.popHybrid();
      },
    );
    return result;
  }

  /// 将用户勾选结果保存到本地
  /// 存储Key值为：合约地址_风险类型_风险详情（eg: address_2_1）
  static void saveUserOpLocal({
    required String address,
    required MSXOnChainRiskType riskType,
    required MSXOnChainRiskDetail riskDetail,
  }) {
    if (!checkBoxValue.value) {
      return;
    }
    try {
      String key = "${address}_${riskType.value}_${riskDetail.value}";
      final mmkv = MMKV.defaultMMKV();
      Map<String, dynamic> saveMap = {};
      // 取值
      final getString = mmkv.decodeString(storgeKey);
      if (getString != null) {
        saveMap.addAll(json.decode(getString) as Map<String, dynamic>);
      }
      // 赋值
      saveMap[key] = true;
      // 存值
      final saveString = json.encode(saveMap);
      mmkv.encodeString(storgeKey, saveString);
    } catch (e, stackTrace) {
      logger.e('链上风险提醒勾选结果保存失败', error: e, stackTrace: stackTrace);
    }
  }

  /// 从本地获取该代币是否需要再次提醒
  /// true: 本地已存储，不需要再次提醒
  /// false: 未提醒，需要弹出提醒
  static bool getUserOpLocal({
    required String address,
    required MSXOnChainRiskType riskType,
    required MSXOnChainRiskDetail riskDetail,
  }) {
    try {
      String key = "${address}_${riskType.value}_${riskDetail.value}";
      final mmkv = MMKV.defaultMMKV();
      // 取值
      final getString = mmkv.decodeString(storgeKey);
      if (getString != null) {
        final map = json.decode(getString) as Map<String, dynamic>;
        return map.containsKey(key);
      } else {
        return false;
      }
    } catch(e) {
      return false;
    }
  }

  /// 风险代币toast提示
  /// 点击风险代币图标时弹出
  static void showRisktoastContent({
    required BuildContext context,
    required MSXOnChainQuotaModel model,
  }) {
    XCMToast.message(model.riskType.shortDesc(context));
  }

  /// 下架代币toast提示
  /// 点击持仓中Icon跳转到K线页面时，代币已下架则弹出toast
  static void showDeletedtoastContent({
    required BuildContext context,
  }) {
    XCMToast.message(context.l10n().on_chain_risk_coin_deleted);
  }

  /// 判断优先级是否比受业务逻辑控制的 <低流动性风险> 等级高
  static bool higherThanLowLiquidity(MSXOnChainRiskType type) {
    if (type == MSXOnChainRiskType.notListed || type == MSXOnChainRiskType.none) {
      return false;
    }
    return true;
  }

  /// 判断是否为低流动性代币
  static bool isLowLiquidity({
    MSXOnChainTickerModel? tickerModel,
    MSXOnChainTokenDetailModel? tokenDetail,
  }) {
    bool noTickerData = tickerModel == null || tickerModel.notFormattedPoolCap == null;
    bool noDetailData = tokenDetail == null || tokenDetail.poolCap == null;
    if (noTickerData && noDetailData) {
      return false;
    }
    final cap = double.tryParse(tickerModel?.notFormattedPoolCap ?? tokenDetail?.poolCap ?? '0');
    return (cap ?? 0) <= 5000;
  }

  /// 弹出低流动性弹窗
  static void showLiquidityDialog(BuildContext context) {
    showBasicDialog(
      context: context,
      title: context.l10n().jc_notices,
      content: context.l10n().on_chain_kline_liquidity_low_tip,
      positiveText: context.l10n().ok,
    );
  }
}



enum MSXOnChainRiskType {
  /// 0-无风险
  none(0),

  /// 1-榜单未收录过
  notListed(1),

  /// 2-高风险
  highRisk(2),

  /// 3-禁止交易
  banned(3),

  /// 4-黑名单
  blacklist(4),

  /// 低流动性
  lowLiquidity(5);

  final int value;
  const MSXOnChainRiskType(this.value);

  static MSXOnChainRiskType fromValue(int? value) {
    return MSXOnChainRiskType.values.firstWhere(
          (e) => e.value == value,
      orElse: () => MSXOnChainRiskType.none,
    );
  }

  /// 短描述文案，点击条目风险按钮图标之后的弹窗提示语
  String shortDesc(BuildContext context) {
    switch (this) {
      case MSXOnChainRiskType.none:
        return '';
      case MSXOnChainRiskType.notListed:
        return context.l10n().on_chain_risk_not_listed_short;
      case MSXOnChainRiskType.highRisk:
        return context.l10n().on_chain_risk_high_short;
      case MSXOnChainRiskType.banned:
        return context.l10n().on_chain_risk_banned_short;
      case MSXOnChainRiskType.blacklist:
        return context.l10n().on_chain_risk_black_short;
      case MSXOnChainRiskType.lowLiquidity:
        return context.l10n().on_chain_risk_liquidity_short;
    }
  }

  /// 中描述文案，进入交易页面、K线页面后tips提示文案
  String middleDesc(BuildContext context) {
    switch (this) {
      case MSXOnChainRiskType.none:
        return '';
      case MSXOnChainRiskType.notListed:
        return context.l10n().on_chain_risk_not_listed_m;
      case MSXOnChainRiskType.highRisk:
        return context.l10n().on_chain_risk_high_m;
      case MSXOnChainRiskType.banned:
        return context.l10n().on_chain_risk_banned_m;
      case MSXOnChainRiskType.blacklist:
        return context.l10n().on_chain_risk_black_m;
      case MSXOnChainRiskType.lowLiquidity:
        return context.l10n().on_chain_risk_liquidity_m;
    }
  }

  /// 长描述文案，操作交易按钮后的风险提示二次确认弹窗文案
  /// 其中高风险代币需要根据OnChainRiskDetail对应的文案进行返回
  String longDesc(BuildContext context, {MSXOnChainRiskDetail? riskDetail}) {
    switch (this) {
      case MSXOnChainRiskType.none:
        return '';
      case MSXOnChainRiskType.notListed:
        return context.l10n().on_chain_risk_not_listed_l;
      case MSXOnChainRiskType.highRisk:
        // 根据风险详情返回对应的文案
        if (riskDetail != null && riskDetail != MSXOnChainRiskDetail.none) {
          return riskDetail.description(context);
        } else {
          return middleDesc(context);
        }
      case MSXOnChainRiskType.banned:
        return context.l10n().on_chain_risk_banned_l;
      case MSXOnChainRiskType.blacklist:
        return context.l10n().on_chain_risk_black_l;
      case MSXOnChainRiskType.lowLiquidity:
        return context.l10n().on_chain_risk_liquidity_m;
    }
  }


}

enum MSXOnChainRiskDetail {
  /// 0-无风险
  none(0),

  /// 1-权限未丢弃
  permissionNotDropped(1),

  /// 2-合约未开源
  notOpenSource(2),

  /// 3-貔貅币
  pixiuCoin(3),

  /// 4-代币合约异常
  tokenAbnormal(4);

  final int value;
  const MSXOnChainRiskDetail(this.value);

  static MSXOnChainRiskDetail fromValue(int? value) {
    return MSXOnChainRiskDetail.values.firstWhere(
          (e) => e.value == value,
      orElse: () => MSXOnChainRiskDetail.none,
    );
  }

  /// 高风险代币描述
  String description(BuildContext context) {
    switch (this) {
      case MSXOnChainRiskDetail.none:
        return '';
      case MSXOnChainRiskDetail.permissionNotDropped:
        return context.l10n().on_chain_risk_high_permission_not_dropped;
      case MSXOnChainRiskDetail.notOpenSource:
        return context.l10n().on_chain_risk_high_not_open_source;
      case MSXOnChainRiskDetail.pixiuCoin:
        return context.l10n().on_chain_risk_high_pixiu_coin;
      case MSXOnChainRiskDetail.tokenAbnormal:
        return context.l10n().on_chain_risk_high_token_abnormal;
    }
  }
}