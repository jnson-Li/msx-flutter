import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_widget_from_html/flutter_widget_from_html.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_news_point/utils/msx_news_point_helper.dart';

/// 麦点资讯富文本核心渲染组件
/// 基于 flutter_widget_from_html 封装，支持 HTML 表格自适应、图片缓存占位与主题自适应
class MSXNewsPointHtmlWidget extends StatelessWidget {
  /// 待渲染的 HTML 正文字符串
  final String html;

  /// 超链接点击拦截回调，返回 true 表示已消费处理
  final FutureOr<bool> Function(String url)? onTapUrl;

  /// 正文图片点击回调（用于查看大图）
  final void Function(String imageUrl)? onImageTap;

  const MSXNewsPointHtmlWidget({
    Key? key,
    required this.html,
    this.onTapUrl,
    this.onImageTap,
  }) : super(key: key);

  String _colorToHex(Color color) {
    final r = (color.r * 255).round().toRadixString(16).padLeft(2, '0');
    final g = (color.g * 255).round().toRadixString(16).padLeft(2, '0');
    final b = (color.b * 255).round().toRadixString(16).padLeft(2, '0');
    return '#$r$g$b';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final textColor = colors.textFirst;
    final weakColor = colors.textSecond;
    final linkColor = colors.main;
    final surfaceColor = colors.borderSubtle.withValues(alpha: 0.12);
    final borderColor = colors.borderSubtle.withValues(alpha: 0.24);

    final linkHex = _colorToHex(linkColor);
    final weakHex = _colorToHex(weakColor);
    final surfaceHex = _colorToHex(surfaceColor);
    final borderHex = _colorToHex(borderColor);

    return HtmlWidget(
      html,
      // 正文基础样式：设计稿 14 Regular、行高 1.3
      textStyle: TextStyle(
        color: textColor,
        fontSize: 14,
        height: 1.3,
      ),
      onTapUrl: (url) async {
        if (onTapUrl != null) {
          return await onTapUrl!(url);
        }
        return false;
      },
      customStylesBuilder: (element) {
        switch (element.localName) {
          case 'h1':
            return {
              'font-size': '2em',
              'font-weight': '700',
              'margin': '0.67em 0'
            };
          case 'h2':
            return {
              'font-size': '1.5em',
              'font-weight': '600',
              'margin': '0.83em 0'
            };
          case 'h3':
            return {
              'font-size': '1.17em',
              'font-weight': '600',
              'margin': '1em 0'
            };
          case 'h4':
            return {
              'font-size': '1em',
              'font-weight': '600',
              'margin': '1.33em 0'
            };
          case 'p':
            return {'margin': '0.375em 0'};
          case 'a':
            return {'color': linkHex, 'text-decoration': 'underline'};
          case 'blockquote':
            return {
              'color': weakHex,
              'font-style': 'italic',
              'border-left': '4px solid $borderHex',
              'padding-left': '8px',
              'margin': '1em 0',
            };
          case 'code':
            return {
              'background-color': surfaceHex,
              'padding': '2px 4px',
              'border-radius': '3px',
              'font-family': 'monospace',
            };
          case 'pre':
            return {
              'background-color': surfaceHex,
              'padding': '12px',
              'border-radius': '6px',
              'margin': '1em 0',
            };
          case 'table':
            return {
              'margin': '1em 0',
              'border-collapse': 'collapse',
              'border': '1px solid $borderHex',
            };
          case 'th':
            return {
              'background-color': surfaceHex,
              'padding': '8px 12px',
              'border': '1px solid $borderHex',
              'font-weight': '600',
            };
          case 'td':
            return {
              'padding': '8px 12px',
              'border': '1px solid $borderHex',
            };
          default:
            return null;
        }
      },
      customWidgetBuilder: (element) {
        // 自定义图片渲染：通过 CachedNetworkImage 优化图片缓存并避免跳变
        if (element.localName == 'img') {
          final rawSrc = element.attributes['src'];
          final src = MSXNewsPointHelper.normalizeImageUrl(rawSrc);
          if (src == null || src.isEmpty) {
            return const SizedBox.shrink();
          }

          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: GestureDetector(
                onTap: () {
                  if (onImageTap != null) {
                    onImageTap!(src);
                  }
                },
                child: CachedNetworkImage(
                  imageUrl: src,
                  fit: BoxFit.contain,
                  placeholder: (context, url) => Container(
                    height: 180,
                    color: surfaceColor,
                    alignment: Alignment.center,
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: linkColor,
                      ),
                    ),
                  ),
                  errorWidget: (context, url, error) => Container(
                    height: 120,
                    color: surfaceColor,
                    alignment: Alignment.center,
                    child: Icon(Icons.broken_image, color: weakColor, size: 36),
                  ),
                ),
              ),
            ),
          );
        }
        return null;
      },
    );
  }
}
