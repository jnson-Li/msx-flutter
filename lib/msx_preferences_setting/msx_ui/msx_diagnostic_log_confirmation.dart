import 'package:msx/msx_common/msx_common_export.dart';

class DiagnosticLogUploadVisibility extends StatelessWidget {
  const DiagnosticLogUploadVisibility({
    super.key,
    required this.canArchive,
    required this.child,
  });

  final bool canArchive;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      canArchive ? child : const SizedBox.shrink();
}

/// 展示诊断日志上传说明，并且只在用户确认后执行上传回调。
Future<void> showDiagnosticLogUploadConfirmation({
  required BuildContext context,
  required VoidCallback onConfirm,
}) async {
  await showBasicDialog(
    context: context,
    title: context.l10n().send_diagnostic_logs,
    content: context.l10n().send_diagnostic_logs_confirmation,
    negativeText: context.l10n().cancel,
    positiveText: context.l10n().send,
    positiveOnPressed: () {
      Navigator.of(context, rootNavigator: true).pop();
      onConfirm();
    },
  );
}
