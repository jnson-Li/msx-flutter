import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_common/msx_common_export.dart';

Future showLandingMSXCardDetailsDialog(
  BuildContext context,
) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
      builder: (context) {
        return const MSXCardLandingDetails();
      });
}

class MSXCardLandingDetails extends StatelessWidget {
  const MSXCardLandingDetails({super.key});

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;

    return SafeArea(
      child: SizedBox(
        height: screenHeight - 68 - kToolbarHeight,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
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
              const SizedBox(height: 14),
              Text(
                context.l10n().msx_card_landing_card_ntroduction,
                style: context.cvColors().textFirst.s18W700,
              ),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [

                      const SizedBox(
                        height: 24,
                      ),
                      Text(
                        context.l10n().msx_card_landing_intro,
                        style: context.cvColors().textFirst.s14W400,
                      ),

                      const SizedBox(
                        height: 16,
                      ),
                      Text(
                        context.l10n().msx_card_landing_id_check_limit_description,
                        style: context.cvColors().textThird.s12W400,
                      ),
                      const SizedBox(
                        height: 16,
                      ),

                      // Card Details Section
                      _buildDetailsCard(
                        context,
                        title: context.l10n().msx_card_landing_card_details,
                        items: [
                          MSX_DetailItem(
                              label: context.l10n().msx_pay_type,
                              value:
                              context.l10n().msx_card_landing_cart_type_physical),
                          MSX_DetailItem(
                              label: context.l10n().msx_card_currency,
                              value: context.l10n().msx_card_currency_value),
                          MSX_DetailItem(
                              label: context.l10n().msx_card_landing_card_set,
                              value: context.l10n().msx_card_jc_visa),
                          MSX_DetailItem(
                              label: context.l10n().msx_card_landing_page_free_key,
                              value: '88 USDT'),
                          MSX_DetailItem(
                              label: context.l10n().msx_pay_payment_method,
                              value: context.l10n().msx_pay_savo_debit_card),
                          MSX_DetailItem(
                            label: context.l10n().msx_card_landing_supported_platforms,
                            value: context.l10n().msx_card_landing_support_value,
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),
                      // Fee Standards Section
                      _buildDetailsCard(
                        context,
                        title: context.l10n().msx_card_landing_fee_standards,
                        items: [
                          MSX_DetailItem(
                              label: context.l10n().msx_card_landing_recharge_fee,
                              value:
                              context.l10n().msx_card_landing_recharge_fee_value),
                          MSX_DetailItem(
                              label: context.l10n().msx_card_landing_recharge_limit,
                              value: context.l10n().unlimited),
                          MSX_DetailItem(
                              label: context.l10n().msx_card_landing_transaction_fee,
                              value: context.l10n().msx_card_free),
                          MSX_DetailItem(
                              label: context.l10n().msx_card_landing_transaction_limit,
                              value: context.l10n().unlimited),
                          MSX_DetailItem(
                              label: context.l10n().msx_card_landing_transaction_quota,
                              value: context
                                  .l10n()
                                  .msx_card_landing_transaction_quota_value),
                          MSX_DetailItem(
                            label: context.l10n().msx_card_landing_pre_auth_status,
                            value:
                            context.l10n().msx_card_landing_pre_auth_status_value,
                          ),
                        ],
                      ),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 构建详情卡片
  Widget _buildDetailsCard(
    BuildContext context, {
    required String title,
    required List<MSX_DetailItem> items,
  }) {
    return Container(
      padding: const EdgeInsets.only(left: 16,right: 16,top: 16,bottom: 0),
      decoration: BoxDecoration(
        border: Border.all(
          color: context.cvColors().borderGutter,
          width: 1,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: context.cvColors().textFirst.s16W500,
          ),
          const SizedBox(height: 16),
          ...items.map((item) => _buildDetailRow(context, item)),
        ],
      ),
    );
  }

  /// 构建详情行
  Widget _buildDetailRow(BuildContext context, MSX_DetailItem item) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: Text(
              item.label,
              style: context.cvColors().textThird.s14W400,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 4,
            child: Text(
              item.value,
              style: context.cvColors().textFirst.s14W500,
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}

/// 详情项数据模型
class MSX_DetailItem {
  final String label;
  final String value;

  MSX_DetailItem({
    required this.label,
    required this.value,
  });
}
