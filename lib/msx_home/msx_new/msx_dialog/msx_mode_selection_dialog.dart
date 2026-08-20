import 'dart:io';

import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_constant.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';

// 枚举定义
enum MSXHomeModeSelectionType {
  exchange,
  web3wallet,
  pay,
}

void showHomeModeSelectionBottomSheet(
  BuildContext context,
  MSXHomeModeSelectionType currentType,
  void Function(MSXHomeModeSelectionType type) onSelectedCallBack,
) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    useSafeArea: false,
    barrierColor: context.cvColors().toastBackground,
    builder: (context) {
      return MSX_ModeSelectionContent(
          currentType: currentType, onSelectedCallback: onSelectedCallBack);
    },
  );
}

String getHomeModeLabelText(BuildContext context, MSXHomeModeSelectionType type) {
  switch (type) {
    case MSXHomeModeSelectionType.exchange:
      return context.l10n().home_exchange;
    case MSXHomeModeSelectionType.web3wallet:
      return context.l10n().web3_switch_wallet;
    case MSXHomeModeSelectionType.pay:
      return context.l10n().home_pay;
  }
}

class MSX_ModeSelectionContent extends StatefulWidget {
  final void Function(MSXHomeModeSelectionType mode) onSelectedCallback;
  final MSXHomeModeSelectionType currentType;

  const MSX_ModeSelectionContent({
    super.key,
    required this.currentType,
    required this.onSelectedCallback,
  });

  @override
  State<MSX_ModeSelectionContent> createState() => MSX_ModeSelectionContentState();
}

class MSX_ModeSelectionContentState extends State<MSX_ModeSelectionContent> {
  late MSXHomeModeSelectionType _localCurrentType;

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    _localCurrentType = widget.currentType;
    
    // 模式选择弹窗曝光埋点
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _trackModeSelectionLayerShow();
    });
  }

  /// 模式选择弹窗曝光埋点
  void _trackModeSelectionLayerShow() {
    // 根据当前模式确定sub_tab
    String subTab = _getCurrentSubTab();
    MSXHomeEventsTracker.trackModeSelectionLayerShow(subTab: subTab);
  }

  /// 获取当前子tab
  String _getCurrentSubTab() {
    switch (widget.currentType) {
      case MSXHomeModeSelectionType.exchange:
        return MSXHomeEventProperties.subTabExchange;
      case MSXHomeModeSelectionType.web3wallet:
        return MSXHomeEventProperties.subTabWeb3;
      case MSXHomeModeSelectionType.pay:
        return MSXHomeEventProperties.subTabPay;
      default:
        return MSXHomeEventProperties.subTabExchange;
    }
  }

  void _onTap(MSXHomeModeSelectionType type) {
    setState(() {
      _localCurrentType = type;
    });
    
    // 模式选择弹窗点击埋点
    _trackModeSelectionLayerClick(type);
    
    widget.onSelectedCallback(type);
    Navigator.of(context).pop();
  }

  /// 模式选择弹窗点击埋点
  void _trackModeSelectionLayerClick(MSXHomeModeSelectionType type) {
    String subTab = _getCurrentSubTab();
    String objText = _getModeText(type);
    MSXHomeEventsTracker.trackModeSelectionLayerClick(
      subTab: subTab,
      objText: objText,
    );
  }

  /// 获取模式文本
  String _getModeText(MSXHomeModeSelectionType type) {
    switch (type) {
      case MSXHomeModeSelectionType.exchange:
        return MSXHomeEventProperties.subTabExchange;
      case MSXHomeModeSelectionType.web3wallet:
        return MSXHomeEventProperties.subTabWeb3;
      case MSXHomeModeSelectionType.pay:
        return MSXHomeEventProperties.subTabPay;
      default:
        return MSXHomeEventProperties.subTabExchange;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
          decoration: BoxDecoration(
            color: context.cvColors().bgFirst,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                height: 6.0,
              ),
              SizedBox(
                height: 3.0,
                width: 31,
                child: SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
                ),
              ),
              const SizedBox(
                height: 3.0,
              ),
              const SizedBox(
                height: 14,
              ),
              // 标题
              // Row(
              //   mainAxisAlignment: MainAxisAlignment.spaceBetween,
              //   children: [
              //     Text(
              //       'Select Mode',
              //       style: TextStyle(
              //           fontSize: 18,
              //           fontWeight: FontWeight.w600,
              //           height: 26 / 18,
              //           color: context.cvColors().textFirst),
              //     ),
              //     InkWell(
              //       onTap: () => Navigator.of(context).pop(),
              //       child: SvgPicture.asset(
              //         MsximageAsset.assetSvgMsxHomeExchangeModeClose,
              //         width: 32,
              //         height: 32,
              //         colorFilter: ColorFilter.mode(
              //           context.cvColors().textFirst,
              //           BlendMode.srcIn,
              //         ),
              //       ),
              //     )
              //   ],
              // ),
              Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    context.l10n().home_select_mode,
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        height: 26 / 18,
                        color: context.cvColors().textFirst),
                  )),
              const SizedBox(
                height: 20,
              ), // 内容选项
              Column(
                children: [
                  _buildModeItem(
                    svgAsset: MsximageAsset.assetSvgMsxHomeExchange,
                    title: context.l10n().home_exchange,
                    subtitle: context.l10n().home_trade_the_future,
                    isSelected: false,
                    // MSXHomeModeSelectionType.exchange == _localCurrentType,
                    onTap: () => _onTap(MSXHomeModeSelectionType.exchange),
                  ),
                  const SizedBox(height: 16),
                  _buildModeItem(
                    svgAsset: MsximageAsset.assetSvgMsxHomeWeb3,
                    title: context.l10n().web3_switch_wallet,
                    subtitle: context.l10n().home_explore_web3_with_wallet,
                    isSelected: false,
                    // MSXHomeModeSelectionType.web3wallet == _localCurrentType,
                    onTap: () => _onTap(MSXHomeModeSelectionType.web3wallet),
                  ),
                  const SizedBox(height: 16),
                  // _buildModeItem(
                  //   svgAsset: MsximageAsset.assetSvgMsxHomePay,
                  //   title: context.l10n().home_pay,
                  //   subtitle: context.l10n().home_pay_fast_receive_more,
                  //   isSelected: false,
                  //   // MSXHomeModeSelectionType.pay == _localCurrentType,
                  //   onTap: () => _onTap(MSXHomeModeSelectionType.pay),
                  // ),
                  const SizedBox(height: 16),
                  Platform.isIOS
                      ? const SizedBox(height: 20)
                      : const SizedBox(height: 0),
                ],
              ),
            ],
          ),
        ));
  }

  Widget _buildModeItem({
    required String svgAsset,
    required String title,
    required String subtitle,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: isSelected
              ? Border.all(color: context.cvColors().borderInput, width: 1)
              : Border.all(color: context.cvColors().borderSubtle, width: 1),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 32,
              height: 32,
              child: SvgPicture.asset(
                context.asset(svgAsset),
                width: 32,
                height: 32,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: context.cvColors().textFirst,
                          height: 24 / 16)),
                  const SizedBox(height: 4),
                  Text(subtitle,
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          color: context.cvColors().textSecond,
                          height: 16 / 12)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
