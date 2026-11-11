import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_widgets/msx_button.dart';

/// 导出进度。
enum MSXConsoleExportStatus { idle, processing, done, failed }

/// 导出状态机：同一时间只允许一个导出任务，生成中重复触发会被忽略。
class MSXConsoleExporter {
  final Rx<MSXConsoleExportStatus> status = MSXConsoleExportStatus.idle.obs;

  bool get isProcessing => status.value == MSXConsoleExportStatus.processing;

  /// 执行导出任务；返回 false 表示因已有任务进行中而被忽略。
  Future<bool> run(Future<void> Function() task) async {
    if (isProcessing) {
      return false;
    }
    status.value = MSXConsoleExportStatus.processing;
    try {
      await task();
      status.value = MSXConsoleExportStatus.done;
    } catch (error) {
      logger.e('partner console export failed: errorType=${error.runtimeType}');
      status.value = MSXConsoleExportStatus.failed;
    }
    return true;
  }
}

/// 导出状态的用户提示，默认使用全局 Toast；单测可替换为记录器。
typedef MSXConsoleExportNotifier = void Function(
  BuildContext context,
  MSXConsoleExportStatus status,
);

void _toastExportStatus(BuildContext context, MSXConsoleExportStatus status) {
  final l10n = context.l10n();
  switch (status) {
    case MSXConsoleExportStatus.processing:
      XCMToast.message(l10n.partner_console_export_processing);
      break;
    case MSXConsoleExportStatus.done:
      XCMToast.success(l10n.partner_console_export_done);
      break;
    case MSXConsoleExportStatus.failed:
      XCMToast.error(l10n.partner_console_export_failed);
      break;
    case MSXConsoleExportStatus.idle:
      break;
  }
}

/// 「导出」按钮：生成中展示加载态并禁止重复点击，状态变化时弹出对应提示。
class MSXConsoleExportButton extends StatelessWidget {
  const MSXConsoleExportButton({
    super.key,
    required this.exporter,
    required this.task,
    this.beforeExport,
    this.notifier = _toastExportStatus,
  });

  final MSXConsoleExporter exporter;

  /// 实际导出动作，例如下载文件后弹出分享面板
  final Future<void> Function() task;

  /// 导出前的确认或校验，返回 false 时不导出，例如二次确认、未选 UID
  final Future<bool> Function()? beforeExport;
  final MSXConsoleExportNotifier notifier;

  static const buttonKey = Key('partner_console_export_button');

  Future<void> _export(BuildContext context) async {
    if (exporter.isProcessing) {
      return;
    }
    final check = beforeExport;
    if (check != null && !await check()) {
      return;
    }
    if (!context.mounted) {
      return;
    }
    notifier(context, MSXConsoleExportStatus.processing);
    final started = await exporter.run(task);
    if (started && context.mounted) {
      notifier(context, exporter.status.value);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => KeyedSubtree(
        key: buttonKey,
        child: MSXGeneralButton(
          label: context.l10n().partner_console_export,
          style: MSXGeneralButtonStyle.secondary,
          size: MSXGeneralButtonSize.s40,
          loading: exporter.isProcessing,
          onTap: () => _export(context),
        ),
      ),
    );
  }
}
