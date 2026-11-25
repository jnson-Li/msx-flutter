import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_widgets/msx_common_button_widget.dart';
import 'package:msx/msx_widgets/msx_dialogs/msx_common_dialog_header_widget.dart';

import 'package:msx/msx_events_track/msx_events_constant.dart';
import 'package:msx/msx_events_track/msx_events_track_util.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_small_assets_exchange_controller.dart';

/// 显示兑换确认对话框
Future showSmallAssetsExchangeDialog(
    BuildContext context, MSXWalletSmallAssetsToJuController controller) {
  MSXEventsTrackUtil.track(MSXCommonEvent.show.name, properties: {
    MSXCommonEvent.pageId.name: 'convert_small_asset_page',
    MSXCommonEvent.objId.name: 'convert_small_asset_confirm',
  });

  // 对话框显示时暂停定时器
  controller.canTimer = false;

  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: context.cvColors().toastBackground,
    builder: (dialogContext) => MSXWalletSmallAssetsToJuDialog(
      convertedAmount: controller.selectedAssetsAmount(),
      len: controller.selectedAssets.length,
      feeRate: controller.smallAssetExchangeListModel?.feeRate ?? "0",
      fee: controller.calculateFee(),
      onConfirm: () {
        String currencys = '';
        for (var element in controller.selectedAssets) {
          currencys += '${element.currency},';
        }
        if (currencys.isNotEmpty) {
          currencys = currencys.substring(0, currencys.length - 1);
        }
        MSXEventsTrackUtil.track('submit_convert_small_asset', properties: {
          'coin_type_list': currencys,
        });
        controller.handleExchange(context).whenComplete(() {
          Navigator.of(dialogContext).pop();
        });
      },
      onCancel: () {
        MSXEventsTrackUtil.track(MSXCommonEvent.clkEvent.name, properties: {
          MSXCommonEvent.pageId.name: 'convert_small_asset_page',
          MSXCommonEvent.objId.name: 'convert_small_asset_confirm',
          MSXCommonEvent.objText.name: 'cancel_convert_small_asset',
        });
        Navigator.of(dialogContext).pop();
      },
    ),
  ).whenComplete(() {
    // 对话框关闭时恢复定时器
    controller.canTimer = true;
    controller.updateAssetList();
  });
}

/// 小额资产兑换JU确认对话框
class MSXWalletSmallAssetsToJuDialog extends StatelessWidget {
  final String convertedAmount;
  final int len;
  final String feeRate;
  final String fee;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  const MSXWalletSmallAssetsToJuDialog({
    Key? key,
    required this.convertedAmount,
    required this.len,
    required this.feeRate,
    required this.fee,
    required this.onConfirm,
    required this.onCancel,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(8),
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 对话框头部
              MSXCommonDialogHeaderWidget(
                title: '${context.l10n().exchange}',
              ),
              const SizedBox(height: 24),

              // 预期获得部分
              _buildExpectedSection(context),

              const SizedBox(height: 24),

              // 兑换币种信息
              _buildExchangeInfo(context),

              const SizedBox(height: 32),

              // 按钮区域
              _buildButtonSection(context),

              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  /// 构建预期获得部分
  Widget _buildExpectedSection(BuildContext context) {
    return Column(
      children: [
        Text(
          context.l10n().wallet_small_assets_expect_get,
          style: context.cvColors().textThird.s14W400,
        ),
        const SizedBox(height: 2),
        Text(
          "$convertedAmount",
          style: context.cvColors().textFirst.s28W600,
        ),
      ],
    );
  }

  /// 构建兑换信息部分
  Widget _buildExchangeInfo(BuildContext context) {
    return Column(
      children: [
        _buildInfoRow(context, context.l10n().exchange_currency,
            '${len.toString()} ${context.l10n().jc_unit}'),
        const SizedBox(height: 12),
        _buildInfoRow(
            context,
            '${context.l10n().fee}(${stringToPercentValue(feeRate)})',
            '$fee JU'),
      ],
    );
  }

  /// 构建信息行
  Widget _buildInfoRow(BuildContext context, String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: context.cvColors().textThird.s14W400,
        ),
        Text(
          value,
          style: context.cvColors().textFirst.s14W500,
          textAlign: TextAlign.end,
        ),
      ],
    );
  }

  /// 构建按钮部分
  Widget _buildButtonSection(BuildContext context) {
    return Row(
      children: [
        // 取消按钮
        Expanded(
          child: Container(
            height: MSXUIConstants.px_48,
            decoration: BoxDecoration(
              border: Border.all(
                color: context.cvColors().borderStrong,
                width: 1,
              ),
              borderRadius: BorderRadius.circular(999),
            ),
            child: InkWell(
              onTap: onCancel,
              child: Center(
                child: Text(
                  context.l10n().cancel,
                  style: context.cvColors().textFirst.s16W500,
                ),
              ),
            ),
          ),
        ),

        const SizedBox(width: 12),

        // 确定
        Expanded(
          child: MSXCommonButton(
            context.l10n().jc_sure,
            onTap: onConfirm,
          ),
        ),
      ],
    );
  }
}
