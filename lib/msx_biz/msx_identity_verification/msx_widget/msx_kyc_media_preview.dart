import 'dart:io';

import 'package:flutter/material.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_default_verification/msx_default_verification_video_page.dart';

/// 打开实名认证证件照全屏预览（纯黑背景，支持手势缩放与点击关闭）
Future<void> showKycImagePreview(
  BuildContext context, {
  required String filePath,
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black,
    pageBuilder: (dialogContext, _, __) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => Navigator.of(dialogContext).pop(),
          child: SafeArea(
            child: Center(
              child: InteractiveViewer(
                minScale: 1,
                maxScale: 4,
                child: Image.file(
                  File(filePath),
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// 打开实名认证视频全屏播放预览（纯黑背景，复用本地视频播放组件）
Future<void> showKycVideoPreview(
  BuildContext context, {
  required String filePath,
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black,
    pageBuilder: (dialogContext, _, __) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Stack(
            children: [
              Positioned.fill(
                child: MSX_VideoPlayerWidget(filePath: filePath),
              ),
              Positioned(
                top: 12,
                left: 16,
                child: IconButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  icon: const Icon(
                    Icons.close,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
