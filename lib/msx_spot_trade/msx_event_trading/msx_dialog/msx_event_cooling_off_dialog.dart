import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:intl/intl.dart';

/// 显示冷静期弹窗
Future showEventCoolingOffDialog(
  BuildContext context, {
  required int endTime,
  VoidCallback? onConfirm,
}) {
  final date = DateTime.fromMillisecondsSinceEpoch(endTime);
  final formatter = DateFormat('yyyy-MM-dd HH:mm:ss');
  final endTimeStr = formatter.format(date);
  return showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => MSXEventCoolingOffDialog(
      endTime: endTimeStr,
      onConfirm: onConfirm,
    ),
  );
}

/// 冷静期弹窗
class MSXEventCoolingOffDialog extends StatelessWidget {
  const MSXEventCoolingOffDialog({
    super.key,
    required this.endTime,
    this.onConfirm,
  });

  /// 冷静期结束时间
  final String endTime;
  final VoidCallback? onConfirm;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: context.cvColors().layerModel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildWarningIcon(context),
            const SizedBox(height: 16),
            _buildTitle(context),
            const SizedBox(height: 8),
            _buildSubtitle(context),
            const SizedBox(height: 24),
            _buildConfirmButton(context),
          ],
        ),
      ),
    );
  }

  /// 警告图标
  Widget _buildWarningIcon(BuildContext context) {
    return SvgPicture.asset(MsximageAsset.assetSvgMsxEventCoolingTip);
  }

  Widget _buildTitle(BuildContext context) {
    return Text(
      context.l10n().event_cooling_dialog_title,
      style: context.cvColors().textFirst.s18W600,
      textAlign: TextAlign.center,
    );
  }

  Widget _buildSubtitle(BuildContext context) {
    return Text(
      '${context.l10n().event_cooling_dialog_end_time}: $endTime',
      style: context.cvColors().textSecond.s14W400,
      textAlign: TextAlign.center,
    );
  }

  /// 确认按钮
  Widget _buildConfirmButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: MSXCommonButton(
        context.l10n().have_know,
        height: 40,
        onTap: () {
          Navigator.of(context).pop();
          onConfirm?.call();
        },
      ),
    );
  }
}
