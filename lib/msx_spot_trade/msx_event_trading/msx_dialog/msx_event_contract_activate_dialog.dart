import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_alert_bottom_sheet.dart';

/// 显示事件合约激活弹窗
Future showEventContractActivateDialog(
  BuildContext context, {
  Function(BuildContext context)? onActivateSuccess,
}) {
  MSXEventsTrackUtil.track('events_contract_risk_warning_popup_show');
  return showCustomBottomSheet(
    context,
    title: '',
    isShowCancel: false,
    isShowConfirm: false,
    customWidgets: [
      MSXEventContractActivateDialog(
        onActivateSuccess: onActivateSuccess,
      ),
    ],
  );
}

/// 事件合约激活弹窗
class MSXEventContractActivateDialog extends StatefulWidget {
  const MSXEventContractActivateDialog({
    super.key,
    this.onActivateSuccess,
  });

  final Function(BuildContext context)? onActivateSuccess;

  @override
  State<MSXEventContractActivateDialog> createState() => MSX_EventContractActivateDialogState();
}

class MSX_EventContractActivateDialogState extends State<MSXEventContractActivateDialog> {
  bool _isAgreed = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildTopImage(),
        const SizedBox(height: 16),

        _buildTitle(),
        const SizedBox(height: 8),

        _buildSubtitle(),
        const SizedBox(height: 16),

        _buildMainDescription(),
        const SizedBox(height: 8),

        _buildBulletList(),
        const SizedBox(height: 8),
        // 风险警告提示框
        _buildWarningBox(),
        const SizedBox(height: 16),
        // 勾选协议
        _buildAgreementCheckbox(),
        const SizedBox(height: 10),
        _buildActivateButton(context),
        const SizedBox(height: 16),
      ],
    );
  }

  /// 背景图
  Widget _buildTopImage() {
    return Container(
      margin: const EdgeInsets.only(top: 16),
      width: double.infinity,
      child: SvgPicture.asset(
        context.assetNoDark(MsximageAsset.assetSvgMsxFuturesOpenBg),
        height: 100,
      ),
    );
  }

  Widget _buildTitle() {
    return Center(
      child: Text(
        context.l10n().event_contract_activate_dialog_title,
        style: context.cvColors().textFirst.s18W500,
      ),
    );
  }

  Widget _buildSubtitle() {
    return Center(
      child: Text(
        context.l10n().event_contract_activate_dialog_tip1,
        textAlign: TextAlign.center,
        style: context.cvColors().textThird.s14W400,
      ),
    );
  }

  /// 主要说明文字
  Widget _buildMainDescription() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n().event_contract_activate_dialog_tip2,
          style: context.cvColors().textFirst.s14W400,
        ),
        Text(
          context.l10n().event_contract_activate_dialog_list_title,
          style: context.cvColors().textFirst.s14W400,
        ),
      ],
    );
  }

  /// 列表说明
  Widget _buildBulletList() {
    final items = [
      context.l10n().event_contract_activate_dialog_list_tip1,
      context.l10n().event_contract_activate_dialog_list_tip2,
      context.l10n().event_contract_activate_dialog_list_tip3,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: items
          .map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 8),
                      width: 4,
                      height: 4,
                      decoration: BoxDecoration(
                        color: context.cvColors().textFirst,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        item,
                        style: context.cvColors().textFirst.s14W400,
                      ),
                    ),
                  ],
                ),
              ))
          .toList(),
    );
  }

  /// 风险警告提示框
  Widget _buildWarningBox() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.cvColors().bgOrange,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SvgPicture.asset(MsximageAsset.assetSvgMsxIconsTipsOrange2),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              context.l10n().event_contract_activate_dialog_tip3,
              style: context.cvColors().textFirst.s12W400,
            ),
          ),
        ],
      ),
    );
  }

  /// 勾选协议
  Widget _buildAgreementCheckbox() {
    return GestureDetector(
      onTap: () {
        setState(() {
          _isAgreed = !_isAgreed;
        });
      },
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2.0),
            child: SvgPicture.asset(context.asset(_isAgreed
                ? MsximageAsset.assetSvgMsxIconsCommonSquareCheckedIcon
                : MsximageAsset.assetSvgMsxIconsCommonSquareUncheckedIcon)),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              context.l10n().event_contract_activate_dialog_tip4,
              style: context.cvColors().textSecond.s12W400,
            ),
          ),
        ],
      ),
    );
  }

  /// 开通
  Widget _buildActivateButton(BuildContext context) {
    _isAgreed;
    return MSXCommonButton(
      context.l10n().event_contract_activate_dialog_btn,
      height: 40,
      enable: _isAgreed,
      onTap: () {
        MSXEventsTrackUtil.track('events_contract_risk_warning_popup_clk',properties: {
          MSXCommonEvent.buttonName.name: 'Confirm'
        });
        widget.onActivateSuccess?.call(context);
      },
    );
  }
}
