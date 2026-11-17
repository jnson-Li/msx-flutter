import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:msx/msx_single_webview/msx_model/msx_web_share_model.dart';
import 'package:msx/msx_single_webview/msx_service/msx_web_share_platform.dart';
import 'package:share_plus/share_plus.dart';

export 'msx_web_share_image_fixtures.dart';

class TelegramCall {
  final String text;
  final String url;
  const TelegramCall(this.text, this.url);
}

class ImageFileCall {
  final Uint8List bytes;
  final MSXImageFormat format;
  final String? text;
  const ImageFileCall(this.bytes, this.format, [this.text]);
}

/// Mock 平台适配器，记录各动作调用参数并支持自定义返回值
class MockWebSharePlatformAdapter implements MSXWebSharePlatformAdapter {
  final List<TelegramCall> telegramCalls = [];
  final List<String> xCalls = [];
  final List<String> copyCalls = [];
  final List<ImageFileCall> saveCalls = [];
  final List<String> shareTextCalls = [];
  final List<ImageFileCall> shareImageCalls = [];

  bool telegramResult = true;
  bool xResult = true;
  bool copyResult = true;
  bool saveResult = true;
  ShareResultStatus shareTextResult = ShareResultStatus.success;
  ShareResultStatus shareImageResult = ShareResultStatus.success;

  @override
  Future<bool> shareToTelegram(String text, String url) async {
    telegramCalls.add(TelegramCall(text, url));
    return telegramResult;
  }

  @override
  Future<bool> shareToX(String text) async {
    xCalls.add(text);
    return xResult;
  }

  @override
  Future<bool> copyText(String text) async {
    copyCalls.add(text);
    return copyResult;
  }

  @override
  Future<bool> saveImageFile(Uint8List bytes, MSXImageFormat format) async {
    saveCalls.add(ImageFileCall(bytes, format));
    return saveResult;
  }

  @override
  Future<ShareResultStatus> shareText(
    String text, {
    BuildContext? context,
    Rect? sharePositionOrigin,
  }) async {
    shareTextCalls.add(text);
    return shareTextResult;
  }

  @override
  Future<ShareResultStatus> shareImageFile(
    Uint8List bytes,
    MSXImageFormat format, {
    String? text,
    BuildContext? context,
    Rect? sharePositionOrigin,
  }) async {
    shareImageCalls.add(ImageFileCall(bytes, format, text));
    return shareImageResult;
  }
}
