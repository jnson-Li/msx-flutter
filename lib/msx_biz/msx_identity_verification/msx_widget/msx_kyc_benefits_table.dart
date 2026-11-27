import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_common/msx_common_export.dart';

/// 未认证权益对比与已认证当前权限共用同一组本地化类别及顺序。
List<String> msxKycBenefitLabels(BuildContext context) {
  final l10n = context.l10n();
  return [
    l10n.identity_verification_tip7,
    l10n.wallet_withdrawal,
    l10n.home_deposit_future_bonus,
    l10n.kyc_benefits_rwa_spot,
    l10n.kyc_benefits_pre_ipo,
    l10n.kyc_benefits_xcard,
  ];
}

/// 权益类别与业务需求一致；充值/提现对未认证开放，其余四项需要认证。
/// 本表只展示权益类别，提现沿用原有业务规则。
class MSXKycBenefitsTable extends StatelessWidget {
  const MSXKycBenefitsTable({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    final labels = msxKycBenefitLabels(context);
    Widget icon(bool allowed) => Center(
        child: SvgPicture.asset(
            allowed
                ? 'assets/images/icon/kyc_benefit_allowed.svg'
                : 'assets/images/icon/kyc_benefit_restricted.svg',
            width: 16,
            height: 16));
    return Table(
      columnWidths: const {
        0: FlexColumnWidth(2),
        1: FlexColumnWidth(),
        2: FlexColumnWidth()
      },
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        TableRow(
            decoration: BoxDecoration(
                border: Border(
                    bottom: BorderSide(
                        color: context.cvColors().borderSubtle, width: 1))),
            children: [
              l10n.identity_verification_tip1,
              l10n.identity_verification_tip2,
              l10n.identity_verification_tip3
            ]
                .asMap()
                .entries
                .map((entry) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(entry.value,
                        textAlign:
                            entry.key == 0 ? TextAlign.start : TextAlign.center,
                        style: context.cvColors().textFirst.s16W600)))
                .toList()),
        for (var index = 0; index < labels.length; index++)
          TableRow(children: [
            Padding(
                padding: EdgeInsets.only(
                    top: index == 0 ? 12 : 8, bottom: 8),
                child: Text(labels[index],
                    style: context.cvColors().textFirst.s12W400)),
            icon(index < 2),
            icon(true),
          ]),
      ],
    );
  }
}
