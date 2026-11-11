import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// 把导出的文件交给用户：写入临时目录后弹出系统分享面板，可存到「文件」或发送给他人。
typedef MSXConsoleFileSharer = Future<void> Function(
  BuildContext context,
  List<int> bytes,
  String fileName,
);

/// 导出文件的分享入口；单测替换为记录器，避免访问文件系统和原生分享面板。
class MSXConsoleFileShare {
  MSXConsoleFileShare._();

  static const xlsxMimeType =
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

  static MSXConsoleFileSharer share = _shareFile;

  /// 导出文件名：与 Web 一致为「页面名称.xlsx」，去掉文件系统不允许的字符
  static String xlsxName(String title) =>
      '${title.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_').trim()}.xlsx';

  /// 下载导出文件后交给 [share]；下载失败直接抛出，由导出按钮提示失败。
  static Future<void> downloadAndShare(
    BuildContext context, {
    required Future<List<int>> Function() download,
    required String title,
  }) async {
    final bytes = await download();
    if (!context.mounted) {
      return;
    }
    await share(context, bytes, xlsxName(title));
  }

  static Future<void> _shareFile(
    BuildContext context,
    List<int> bytes,
    String fileName,
  ) async {
    // iPad 的分享面板需要锚点，取当前组件位置；计算放在 await 之前，避免使用失效的 context
    final box = context.findRenderObject() as RenderBox?;
    final origin = box == null || !box.hasSize
        ? null
        : box.localToGlobal(Offset.zero) & box.size;
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(bytes, flush: true);
    await Share.shareXFiles(
      [XFile(file.path, mimeType: xlsxMimeType, name: fileName)],
      sharePositionOrigin: origin,
    );
  }
}
