import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

Future<ui.Image> loadImage(String path) async {
  // 加载资源文件
  final data = await rootBundle.load('packages/k_chart/$path');
  // 把资源文件转换成 Uint8List 类型
  final bytes = data.buffer.asUint8List();
  // 解析 Uint8List 类型的数据图片
  final image = await decodeImageFromList(bytes);
  return image;
}
