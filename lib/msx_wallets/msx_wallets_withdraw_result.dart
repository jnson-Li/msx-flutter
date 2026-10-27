import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_index.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_util/msx_security_center_utils.dart';
import 'package:msx/msx_biz/msx_security_center/msx_util/msx_security_const.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_passkeys_open_tip_widget.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXWalletsWithdrawResult extends StatefulWidget {
  const MSXWalletsWithdrawResult(
      {super.key,
      required this.isWhiteList,
      required this.withdrawAmount,
      required this.currency,
      required this.bizId});

  final String isWhiteList;
  final String withdrawAmount;
  final String currency;
  final String bizId;

  @override
  State<StatefulWidget> createState() {
    return MSX_WalletsWithdrawResult();
  }
}

class MSX_WalletsWithdrawResult extends State<MSXWalletsWithdrawResult> {
  final _repository = MSXSecurityCenterRepository();

  MSXUserFaConfigs? _configs;

  @override
  void initState() {
    if (widget.isWhiteList == '0') {
      _getData();
    }
    super.initState();
  }

  _getData() {
    passkeysEnable().then((value) {
      if (value) {
        _repository.getUserFa().then((value) {
          if (value != null) {
            _configs = MSXUserFaConfigs.fromList(value);
            openPassKey();
          }
        }).onError((error, stackTrace) {
          logger.e(error.toString());
        });
      }
    });
  }

  openPassKey() {
    final configs = _configs;

    bool notTipsAgain = MSXMMKVUtil.getBool(withdrawNotTips) ?? false;
    if (_configs != null) {
      if (configs!.passkey.status != MSXSecurityFaStatus.enabled &&
          !notTipsAgain) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            showPasskeysWithdrawOpenTipWidget(context);
          }
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        backgroundColor: context.cvColors().bgFirst,
        appBar: MSXJCAppBar(
          onWillPop: () {
            String bill = MSXWalletMainRouters.walletSpotBillPagePath;
            if (!context.canPoPLocation(bill)) {
              context.popToRoot();
            } else {
              context.popUntil(bill);
            }
            return false;
          },
          title: ' ',
          backgroundColor: context.cvColors().bgFirst,
        ),
        body: SafeArea(
          bottom: true,
          child: Stack(
            children: [
              Positioned(
                top: 100,
                left: 40,
                right: 40,
                child: withdrawDetail(),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: bottomAction(),
              )
            ],
          ),
        ));
  }

  Widget withdrawDetail() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SvgPicture.asset(
          MsximageAsset.assetSvgMsxWalletsWithdrawDone,
          height: 80,
          width: 80,
        ),
        const SizedBox(
          height: 5,
        ),
        Text(
          context.l10n().wallet_withdraw_progress_title,
          style: context.h3().copyWith(color: context.cvColors().textDisable),
        ),
        const SizedBox(
          height: 12,
        ), //wallet_withdraw_progress_desc
        Text(
          "${widget.withdrawAmount.toDecimalString() ?? ''} ${widget.currency.toUpperCase()}",
          style: context.display1(),
        ),
        const SizedBox(
          height: 20,
        ),

        Text(
          context.l10n().wallet_withdraw_progress_desc,
          style: context.h4(),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  /// 底部按钮组：左右 32、底部 16，主按钮（查看详情）与次按钮（返回资产）间距 10
  Widget bottomAction() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        MSXUIConstants.spacing16 * 2,
        0,
        MSXUIConstants.spacing16 * 2,
        MSXUIConstants.spacing16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.bizId.isNotEmpty) ...[
            MSXGeneralButton(
              label: context.l10n().wallet_withdraw_look_history,
              expanded: true,
              onTap: () async {
                await context.push(MSXWalletMainRouters.spotBillDetailPage(
                    '2', widget.bizId,
                    fromHistory: true, neepPopRoot: true));
              },
            ),
            const SizedBox(height: 10),
          ],
          MSXGeneralButton(
            label: context.l10n().back_to_assets_page,
            style: MSXGeneralButtonStyle.secondary,
            expanded: true,
            onTap: () {
              context.go("/");
              eventBus.fire(MSXFinanceTabSelectEvent("overview"), sticky: true);
            },
          ),
        ],
      ),
    );
  }
}
