import 'package:msx/l10n/generated/l10n.dart';

/// 我的表现数据导出的业务类型，对应接口 bizType。
enum MSXConsoleExportBiz { director, partner, partnerClient }

extension MSXConsoleExportBizX on MSXConsoleExportBiz {
  /// 接口 bizType：直客 DIRECTOR、合伙人 PARTNER、合伙人直客 DPARTNER
  String get apiName {
    switch (this) {
      case MSXConsoleExportBiz.director:
        return 'DIRECTOR';
      case MSXConsoleExportBiz.partner:
        return 'PARTNER';
      case MSXConsoleExportBiz.partnerClient:
        return 'DPARTNER';
    }
  }

  String label(Lt l10n) {
    switch (this) {
      case MSXConsoleExportBiz.director:
        return l10n.partner_console_export_direct_data;
      case MSXConsoleExportBiz.partner:
        return l10n.partner_console_export_partner_data;
      case MSXConsoleExportBiz.partnerClient:
        return l10n.partner_console_export_partner_client_data;
    }
  }

  static MSXConsoleExportBiz? fromApi(String raw) {
    for (final biz in MSXConsoleExportBiz.values) {
      if (biz.apiName == raw) {
        return biz;
      }
    }
    return null;
  }
}

/// 导出任务状态：生成中、已生成（可下载）、生成失败；其他取值按未知处理。
enum MSXConsoleExportTaskStatus { pending, success, failed, unknown }

/// 创建导出任务的结果：已创建，或当日导出次数已用尽（接口返回 COSMOS_1045）。
enum MSXConsoleExportCreateResult { created, limitReached }

/// 一条导出任务，时间均为毫秒时间戳转换后的本地时间。
class MSXConsoleExportTask {
  const MSXConsoleExportTask({
    required this.id,
    required this.status,
    this.biz,
    this.start,
    this.end,
    this.appliedAt,
    this.downloadUrl = '',
  });

  final String id;
  final MSXConsoleExportTaskStatus status;
  final MSXConsoleExportBiz? biz;

  /// 导出数据的时间范围；接口未记录时为空，展示为「--」
  final DateTime? start;
  final DateTime? end;
  final DateTime? appliedAt;
  final String downloadUrl;

  /// 只有已生成且链接为 http(s) 时可以下载
  bool get canDownload {
    if (status != MSXConsoleExportTaskStatus.success) {
      return false;
    }
    final uri = Uri.tryParse(downloadUrl);
    return uri != null && (uri.scheme == 'https' || uri.scheme == 'http');
  }
}
