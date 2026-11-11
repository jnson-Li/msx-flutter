import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_cards.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_copy.dart';
import 'package:msx/msx_invitation/msx_partner_console/dashboard/msx_console_dashboard_models.dart';
import 'package:msx/msx_invitation/msx_partner_console/dashboard/widgets/msx_dashboard_invite_share.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:msx/msx_widgets/msx_divider_line.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';

/// 邀请好友：邀请码（可复制）、邀请链接，底部二维码 / 邀请好友两个入口。
class MSXDashboardInviteCard extends StatelessWidget {
  const MSXDashboardInviteCard({super.key, required this.invite});

  final MSXDashboardInvite invite;

  static const qrKey = Key('partner_console_dashboard_invite_qr');
  static const shareKey = Key('partner_console_dashboard_invite_share');

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final l10n = context.l10n();
    return MSXConsoleSectionCard(
      title: l10n.partner_console_invite_title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(MSXUIConstants.spacing12),
            decoration: BoxDecoration(
              color: colors.layerModel,
              borderRadius: BorderRadius.circular(MSXUIConstants.radius8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.partner_console_tab_invite_code,
                        style: colors.textThird.s12W400.copyWith(height: 1.3),
                      ),
                    ),
                    Text(
                      invite.code,
                      style: colors.textFirst.s16W500.copyWith(height: 1.3),
                    ),
                    const SizedBox(width: MSXUIConstants.spacing8),
                    MSXConsoleCopyButton(text: invite.code),
                  ],
                ),
                const SizedBox(height: MSXUIConstants.spacing8),
                const MSXCommonDividerLine(lineHeight: MSXUIConstants.px_1),
                const SizedBox(height: MSXUIConstants.spacing8),
                Text(
                  l10n.partner_console_invite_link,
                  style: colors.textThird.s12W400.copyWith(height: 1.3),
                ),
                const SizedBox(height: MSXUIConstants.spacing8),
                Text(
                  invite.link,
                  style: colors.textFirst.s12W400.copyWith(height: 1.3),
                ),
              ],
            ),
          ),
          const SizedBox(height: MSXUIConstants.spacing12),
          Row(
            children: [
              KeyedSubtree(
                key: qrKey,
                child: MSXGeneralButton(
                  label: l10n.partner_console_qr_code,
                  style: MSXGeneralButtonStyle.secondary,
                  size: MSXGeneralButtonSize.s40,
                  onTap: () => showMSXDashboardInviteQr(
                    context,
                    code: invite.code,
                    link: invite.link,
                  ),
                ),
              ),
              const SizedBox(width: MSXUIConstants.spacing8),
              Expanded(
                child: KeyedSubtree(
                  key: shareKey,
                  child: MSXGeneralButton(
                    label: l10n.partner_console_invite_title,
                    size: MSXGeneralButtonSize.s40,
                    expanded: true,
                    onTap: () => showMSXDashboardInviteShare(
                      context,
                      code: invite.code,
                      link: invite.link,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 最近 30 天注册：说明行 + 「更多」，最多 3 条注册记录，没有记录时展示空状态。
class MSXDashboardRegistrationCard extends StatelessWidget {
  const MSXDashboardRegistrationCard({
    super.key,
    required this.registrations,
    required this.onMore,
  });

  final List<MSXDashboardRegistration> registrations;
  final VoidCallback onMore;

  static const moreKey = Key('partner_console_dashboard_register_more');
  static final DateFormat _timeFormat = DateFormat('yyyy/MM/dd HH:mm');

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final l10n = context.l10n();
    return MSXConsoleSectionCard(
      title: l10n.partner_console_recent_register_title,
      tip: l10n.partner_console_tip_recent_register,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.partner_console_recent_register_desc,
                  style: colors.textThird.s12W400.copyWith(height: 1.3),
                ),
              ),
              MSXConsoleSmallButton(
                key: moreKey,
                label: l10n.more,
                onTap: onMore,
              ),
            ],
          ),
          if (registrations.isEmpty)
            const MSXEmptyDataWidget(
              top: MSXUIConstants.spacing16,
              bottom: MSXUIConstants.spacing16,
            )
          else
            for (final item in registrations.take(3)) ...[
              const SizedBox(height: MSXUIConstants.spacing12),
              _RegistrationItem(item: item, timeFormat: _timeFormat),
            ],
        ],
      ),
    );
  }
}

/// 单条注册记录：UID + 身份、注册时间、合约 / 现货交易状态（已交易为涨色）。
class _RegistrationItem extends StatelessWidget {
  const _RegistrationItem({required this.item, required this.timeFormat});

  final MSXDashboardRegistration item;
  final DateFormat timeFormat;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final l10n = context.l10n();
    String status(bool traded) =>
        traded ? l10n.partner_console_traded : l10n.partner_console_not_traded;
    Color statusColor(bool traded) =>
        traded ? colors.tradeBuy : colors.textThird;
    return Container(
      padding: const EdgeInsets.all(MSXUIConstants.spacing12),
      decoration: BoxDecoration(
        color: colors.layerModel,
        borderRadius: BorderRadius.circular(MSXUIConstants.radius8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.partner_console_uid_value(item.uid),
                  style: colors.textFirst.s14W500.copyWith(height: 1.3),
                ),
              ),
              Text(
                item.role == MSXDashboardInviteeRole.partner
                    ? l10n.partner_console_role_partner
                    : l10n.partner_console_role_direct_client,
                style: colors.textThird.s12W400.copyWith(height: 1.3),
              ),
            ],
          ),
          const SizedBox(height: MSXUIConstants.spacing8),
          Text(
            l10n.partner_console_registered_at(
              timeFormat.format(item.registeredAt),
            ),
            style: colors.textThird.s12W400.copyWith(height: 1.3),
          ),
          const SizedBox(height: MSXUIConstants.spacing8),
          // 合约 / 现货交易状态分列左右，长文案时各自省略
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.partner_console_contract_trade_status(
                    status(item.contractTraded),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: statusColor(item.contractTraded)
                      .s12W400
                      .copyWith(height: 1.3),
                ),
              ),
              const SizedBox(width: MSXUIConstants.spacing8),
              Expanded(
                child: Text(
                  l10n.partner_console_spot_trade_status(
                    status(item.spotTraded),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: statusColor(item.spotTraded)
                      .s12W400
                      .copyWith(height: 1.3),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
