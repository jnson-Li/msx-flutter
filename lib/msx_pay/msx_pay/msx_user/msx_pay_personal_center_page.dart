import 'package:flutter/services.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_security_level_text_widget.dart';
import 'package:msx/msx_biz/msx_user_center/msx_widget/msx_user_head_widget.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

import 'package:msx/msx_biz/msx_user_center/msx_manager/msx_user_vip_info_manager.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_info_update_event_bus.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_feature_item.dart';
import 'package:msx/msx_pay/msx_pay/msx_routers/msx_pay_routers.dart';
import 'package:msx/msx_pay/msx_pay/msx_user/msx_model/msx_user_center_feature_item.dart';
import 'package:msx/msx_pay/msx_pay/msx_user/msx_subview/msx_user_center_feature_section.dart';

/// JuPay 个人中心页面
class MSXPayPersonalCenterPage extends ConsumerStatefulWidget {
  const MSXPayPersonalCenterPage({super.key});

  @override
  ConsumerState<MSXPayPersonalCenterPage> createState() => MSXPayPersonalCenterPageState();
}

class MSXPayPersonalCenterPageState extends ConsumerState<MSXPayPersonalCenterPage>
    with LifecycleAware, LifecycleMixin {
  @override
  void initState() {
    super.initState();
    eventBus.on<MSXUserInfoUpdateEvent>().listen((event) {
      if (event.accessToken != null) {
        _getUserInfo(accessToken: event.accessToken);
      }
    });
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    if (event == LifecycleEvent.visible) {
      _getUserInfo(accessToken: MSXUserInfoManager().getUserInfo()?.token);
    }
  }

  Future<void> _getUserInfo({String? accessToken}) async {
    if (accessToken != null) {
      await MSXUserInfoManager().getUserInfoFromApi(token: accessToken);
      await MSXUserVipInfoManager().fetchUserVipInfo();
      if (mounted) {
        setState(() {});
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.cvColors().bgFirst,
      appBar: MSXJCAppBar(
        title: ' ',
        actions: [
          // 设置按钮
          InkWell(
            onTap: () {
              context.push(MSXPayRouterManifest.msxPaySettingPage);
            },
            child: SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxJupayHomeNavigationSetting, noDark: true),
              width: 24,
              height: 24,
              colorFilter: ColorFilter.mode(
                context.cvColors().textFirst,
                BlendMode.srcIn,
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 24),
            _buildUserInfoCard(context),
            const SizedBox(height: 40),
            // 转入功能区域
            MSXUserCenterFeatureSection(
              title: context.l10n().msx_pay_usercenter_transfer_in,
              features: _getTransferInFeatures(),
              onFeatureTap: (item) => _handleFeatureTap(context, item),
            ),
            // 转出功能区域
            MSXUserCenterFeatureSection(
              title: context.l10n().msx_pay_usercenter_transfer_out,
              features: _getTransferOutFeatures(),
              onFeatureTap: (item) => _handleFeatureTap(context, item),
            ),
            // 其他功能区域
            MSXUserCenterFeatureSection(
              title: context.l10n().msx_pay_other,
              features: _getOtherFeatures(context),
              onFeatureTap: (item) => _handleFeatureTap(context, item),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  /// 构建用户信息卡片
  Widget _buildUserInfoCard(BuildContext context) {
    final userInfo = MSXUserInfoManager().getUserInfo();
    final uid = userInfo?.getUID() ?? '';

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          // 用户头像
          MSXUserHeadWidget(
            imageUrl: userInfo?.headImgUrl,
            size: 56,
          ),
          const SizedBox(width: 16),
          // 用户信息
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 用户名/邮箱
                Text(
                  'Hi,${userInfo?.nickName ?? ''}',
                  style: context.cvColors().textFirst.s16W600,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                // UID（可复制）
                InkWell(
                  onTap: () {
                    if (uid.isNotEmpty) {
                      Clipboard.setData(ClipboardData(text: uid));
                      XCMToast.success(context.l10n().copy_success);
                    }
                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'UID:$uid',
                        style: context.cvColors().textThird.s12W400,
                      ),
                      const SizedBox(width: 4),
                      SvgPicture.asset(
                        context.assetNoDark(MsximageAsset.assetSvgMsxUserCopyIcon),
                        width: 12,
                        height: 12,
                        colorFilter: ColorFilter.mode(
                          context.cvColors().textThird,
                          BlendMode.srcATop,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                // 认证状态和安全等级
                Row(
                  children: [
                    _buildAuthStatus(context, userInfo?.authLevel ?? 0),
                    const SizedBox(width: 4),
                    _buildSecurityLevel(context, userInfo?.securityLevel() ?? 0),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 构建认证状态
  Widget _buildAuthStatus(BuildContext context, int authLevel) {
    // authLevel: 0 未认证, 2 实名认证通过, 3 企业认证
    final bool isVerified = authLevel >= 2;
    final String statusText =
        isVerified ? context.l10n().center_certified : context.l10n().user_center_no_verify;
    final Color statusColor =
        isVerified ? context.cvColors().green : context.cvColors().textThird;

    return InkWell(
      onTap: () {
        // 跳转到认证页面
        // MSXUserCenterRouters.toAccountInfoPage(context, pageIndex: 0);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1.5),
        decoration: BoxDecoration(
          color: context.cvColors().bgSecond,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          statusText,
          style: TextStyle(
              fontSize: 10, fontWeight: FontWeight.w400, color: statusColor, height: 14 / 10),
        ),
      ),
    );
  }

  /// 构建安全等级
  Widget _buildSecurityLevel(BuildContext context, int securityLevel) {
    return InkWell(
      onTap: () {
        // 跳转到安全中心
        // MSXUserCenterRouters.toAccountInfoPage(context, pageIndex: 1);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1.5),
        decoration: BoxDecoration(
          color: context.cvColors().bgSecond,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Safety Level
            Text(
              '${context.l10n().tfa_safe_level} ',
              style: context.cvColors().textFirst.s10W400,
            ),
            // Low/Middle/High
            buildSecurityLevelText(
              context,
              fontSize: 10,
              fontWeight: FontWeight.w400,
            ),
          ],
        ),
      ),
    );
  }

  /// 获取转入功能列表
  List<MSXUserCenterFeatureItem> _getTransferInFeatures() {
    return [
      MSXUserCenterFeatureItem(
        iconPath: MsximageAsset.assetSvgMsxJupayRecevie,
        label: 'receive',
        id: MSXUserCenterFeatureId.receive,
        i18nNameBuilder: (context) => context.l10n().msx_pay_receipt,
      ),
      MSXUserCenterFeatureItem(
        iconPath: MsximageAsset.assetSvgMsxJupayFiatDeposit,
        label: 'fiat_deposit',
        id: MSXUserCenterFeatureId.fiatDeposit,
        i18nNameBuilder: (context) => context.l10n().msx_pay_home_fiat_deposit,
      ),
      MSXUserCenterFeatureItem(
        iconPath: MsximageAsset.assetSvgMsxJupayC2cBuy,
        label: 'c2c_buy',
        id: MSXUserCenterFeatureId.c2cBuy,
        i18nNameBuilder: (context) => context.l10n().msx_pay_usercenter_c2c_buy,
      ),
      MSXUserCenterFeatureItem(
        iconPath: MsximageAsset.assetSvgMsxJupayFastBuy,
        label: 'quick_buy',
        id: MSXUserCenterFeatureId.quickBuy,
        i18nNameBuilder: (context) => context.l10n().quick_buy_coin,
      ),
    ];
  }

  /// 获取转出功能列表
  List<MSXUserCenterFeatureItem> _getTransferOutFeatures() {
    return [
      MSXUserCenterFeatureItem(
        iconPath: MsximageAsset.assetSvgMsxJupayUsercenterTransfer,
        label: 'transfer',
        id: MSXUserCenterFeatureId.transfer,
        i18nNameBuilder: (context) => context.l10n().msx_pay_transfer,
      ),
      MSXUserCenterFeatureItem(
        iconPath: MsximageAsset.assetSvgMsxJupayGlobalRedemption,
        label: 'global_transfer',
        id: MSXUserCenterFeatureId.globalTransfer,
        i18nNameBuilder: (context) => context.l10n().msx_pay_usercenter_global_quick_transfer,
      ),
      MSXUserCenterFeatureItem(
        iconPath: MsximageAsset.assetSvgMsxJupayC2cSell,
        label: 'c2c_sell',
        id: MSXUserCenterFeatureId.c2cSell,
        i18nNameBuilder: (context) => context.l10n().msx_pay_usercenter_c2c_sell,
      ),
      MSXUserCenterFeatureItem(
        iconPath: MsximageAsset.assetSvgMsxJupayFastSell,
        label: 'quick_sell',
        id: MSXUserCenterFeatureId.quickSell,
        i18nNameBuilder: (context) => context.l10n().msx_pay_usercenter_quick_sell,
      ),
    ];
  }

  /// 获取其他功能列表
  List<MSXUserCenterFeatureItem> _getOtherFeatures(BuildContext context) {
    return [
      MSXUserCenterFeatureItem(
        iconPath: MsximageAsset.assetSvgMsxJupayRedPacket,
        label: 'red_packet',
        id: MSXUserCenterFeatureId.redPacket,
        badge: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
          decoration: BoxDecoration(
            color: context.cvColors().textBrand,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            context.l10n().msx_card_coming_soon_message, //  context.l10n().jucard_coming_soon_message
            style: context.cvColors().black.s10W500,
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
          ),
        ),
        i18nNameBuilder: (context) => context.l10n().msx_pay_red_packet,
      ),
      MSXUserCenterFeatureItem(
        iconPath: MsximageAsset.assetSvgMsxJupayFinancial,
        label: 'financial',
        id: MSXUserCenterFeatureId.financial,
        i18nNameBuilder: (context) => context.l10n().msx_pay_usercenter_earn,
      ),
      MSXUserCenterFeatureItem(
        iconPath: MsximageAsset.assetSvgMsxJupayUsercenterOrderRecord,
        label: 'order_record',
        id: MSXUserCenterFeatureId.orderRecord,
        i18nNameBuilder: (context) => context.l10n().msx_pay_order_record,
      ),
    ];
  }

  /// 处理功能点击事件
  void _handleFeatureTap(BuildContext context, MSXUserCenterFeatureItem item) {
    switch (item.id) {
      case MSXUserCenterFeatureId.transfer:
        // 转账功能：返回到上一层并传递 MSXPayFeatureId.transfer
        context.pop(MSXPayFeatureId.transfer);
        break;
      case MSXUserCenterFeatureId.receive:
        // 收款功能：直接跳转到收款二维码页面
        context.push(MSXPayRouterManifest.msxPayQrPage);
        break;
      case MSXUserCenterFeatureId.globalTransfer:
        // 汇款功能：返回到上一层并传递 MSXPayFeatureId.remittance
        context.pop(MSXPayFeatureId.remittance);
        break;
      case MSXUserCenterFeatureId.fiatDeposit:
        // 法币入金：直接跳转到法币入金页面
        context.push(MSXPayRouterManifest.MSXPaySavoBuy);
        break;
      case MSXUserCenterFeatureId.orderRecord:
        // 订单记录：直接跳转到订单记录页面
        context.push(MSXPayRouterManifest.MSXPayOrderRecordPage);
        break;

      case MSXUserCenterFeatureId.quickBuy:
        // 快捷买币：直接跳转到快捷买币页面
        pushThirdParty(context);
        break;
      case MSXUserCenterFeatureId.quickSell:
        // 快捷卖币：直接跳转到快捷卖币页面
        pushThirdParty(context, index: 'sell');
        break;
      case MSXUserCenterFeatureId.c2cBuy:
        // C2C购买：直接跳转到C2C购买页面
        pushP2pTrading(context);
        break;
      case MSXUserCenterFeatureId.c2cSell:
        // C2C出售：直接跳转到C2C出售页面
        pushP2pTrading(context, index: 'sell');
        break;
      case MSXUserCenterFeatureId.financial:
        // 理财：直接跳转到理财页面
        openFinancingPageNew(context);
        break;

      default:
        // 其他功能待定
        break;
    }
  }
}
