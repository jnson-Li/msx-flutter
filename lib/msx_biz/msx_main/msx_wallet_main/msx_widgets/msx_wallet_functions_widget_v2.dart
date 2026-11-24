import 'package:msx/msx_biz/msx_main/msx_common/msx_wallet_commons_params.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_transfer_entry.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_withdraw_action_button.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_security_check_fa_manager.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_wallets/msx_index.dart';
import 'package:msx/main.dart';

/// 资产功能区胶囊按钮：总览 / 现货 / 合约入口 UI。
/// 展示条件与跳转复用现网 MSXWalletFunctionsWidget，仅视觉改为胶囊按钮。
class MSXWalletFunctionsWidgetV2 extends StatefulWidget {
  const MSXWalletFunctionsWidgetV2(
      {super.key, required this.type, this.able = true});

  /// 0 总览 1 现货 2 合约
  final int type;

  /// 功能是否可用开关
  final bool able;

  @override
  State<MSXWalletFunctionsWidgetV2> createState() =>
      MSXWalletFunctionsWidgetV2State();
}

class _WalletFunctionAction {
  const _WalletFunctionAction({required this.title, required this.onTap, this.withdraw = false});

  final String title;
  final VoidCallback onTap;
  final bool withdraw;
}

class MSXWalletFunctionsWidgetV2State
    extends State<MSXWalletFunctionsWidgetV2> {
  @override
  Widget build(BuildContext context) {
    final actions = _buildActions(context);
    if (actions.isEmpty) {
      return const SizedBox.shrink();
    }

    // 功能区：等宽胶囊按钮横排。第一颗主按钮（black），其余次按钮（gray）。
    final children = <Widget>[];
    for (var i = 0; i < actions.length; i++) {
      if (i > 0) {
        children.add(const SizedBox(width: MSXUIConstants.px_8));
      }
      children.add(Expanded(
        child: actions[i].withdraw
            ? MSXWithdrawActionButton(title: actions[i].title, onPressed: pushWithDarw)
            : MSXCommonButton(
          actions[i].title,
          height: MSXUIConstants.px_40,
          borderRadius: 999,
          textSize: MSXUIConstants.textSize14,
          btnStyle:
              i == 0 ? MSXCommonButtonStyle.black : MSXCommonButtonStyle.gray,
          onTap: actions[i].onTap,
        ),
      ));
    }

    return Padding(
      padding: const EdgeInsets.only(
        top: MSXUIConstants.commonPageMarginPro,
        bottom: MSXUIConstants.px_12,
        left: MSXUIConstants.commonPageMarginPro,
        right: MSXUIConstants.commonPageMarginPro,
      ),
      child: Row(children: children),
    );
  }

  /// 入口集合与现网 type 条件一致，不改跳转目标。
  List<_WalletFunctionAction> _buildActions(BuildContext context) {
    final actions = <_WalletFunctionAction>[];
    if (widget.type == WALLET_CONTRACT) {
      actions.add(_WalletFunctionAction(
        title: context.l10n().home_trade,
        onTap: () {
          pushToFuturesUsdMTrade();
        },
      ));
    }
    if (widget.type == WALLET_OVERVIEW ||
        widget.type == WALLET_SPOT ||
        widget.type == WALLET_CONTRACT) {
      actions.add(_WalletFunctionAction(
        title: context.l10n().wallet_recharge_f,
        onTap: () {
          pushDepositDialog(context, type: '');
        },
      ));
    }
    if (widget.type == WALLET_OVERVIEW || widget.type == WALLET_SPOT) {
      actions.add(_WalletFunctionAction(
        title: context.l10n().wallet_withdrawal_f,
        withdraw: true,
        onTap: () {},
      ));
    }
    if (Global.channelConfigModel?.appConfig?.showTransfer == true &&
        (widget.type == WALLET_OVERVIEW ||
            widget.type == WALLET_SPOT ||
            widget.type == WALLET_CONTRACT)) {
      actions.add(_WalletFunctionAction(
        title: context.l10n().wallet_transfer_f,
        onTap: () {
          if (!widget.able) {
            XCMToast.message(context.l10n().transfer_not_available);
            return;
          }
          pushTrasfer();
        },
      ));
    }
    return actions;
  }

  /// 打开划转。合约页的「从」是 U 本位，总览和现货仍从现货转出。
  void pushTrasfer() {
    final entry = MSXWalletTransferEntry.forWalletType(widget.type);
    if (entry == null) {
      return;
    }
    pushToTransfer(from: entry.from, to: entry.to, currency: entry.currency);
  }

  Future<void> pushWithDarw() async {
    await MSXSecurityCheckFaManager().checkSecurityInline(context, () {
      if (!(MSXUserInfoManager().getUserInfo()?.isCreatLoginPwd ?? false)) {
        showBasicDialog(
            context: context,
            title: context.l10n().tips,
            content: context.l10n().creat_password_tips,
            negativeText: context.l10n().cancel,
            positiveText: context.l10n().go_create,
            positiveOnPressed: () {
              context.popHybrid();
              MSXSecurityCenterRouters.pushToCreatePasswordPage(context);
            });
        return;
      }
      context.push(MSXWalletsRouters.withdrawWithCoinSelectPath(true));
    });
  }
}
