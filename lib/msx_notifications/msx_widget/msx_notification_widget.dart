import 'package:flutter/material.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_notifications/msx_enum/msx_notifications_enum.dart';
import 'package:msx/msx_notifications/msx_model/msx_notifications_model.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:intl/intl.dart';

import 'package:msx/msx_common/msx_dateformat.dart';

class MSXNotificationWidgetModel {
  String? id;
  bool? isRead;
  String? title;
  String? content;
  late final String previewContent = MSXNotificationWidget.stripHtmlForPreview(content ?? '');
  int? time;
  late final String formattedTime = formatTime(time ?? 0);
  String? imageUrl;
  String? webClickUrl;
  String? appClickUrl;
  String? groupCode;
  String? subtitle;
  MSXNotificationType? type;

  MSXNotificationWidgetModel({
    this.isRead,
    this.title,
    this.content,
    this.time,
    this.imageUrl,
    this.webClickUrl,
    this.appClickUrl,
    this.groupCode,
    this.subtitle,
    this.type,
  });

  MSXNotificationWidgetModel.fromLetter(MSXUserLetterModel model) {
    id = model.id;
    isRead = model.isRead == 1;
    title = model.title;
    content = model.content;
    time = model.createTime;
    imageUrl = model.hotActivityImageUrl;
    webClickUrl = model.webClickUrl;
    appClickUrl = model.appClickUrl;
    groupCode = model.groupCode;
    subtitle = model.subtitle;
    type = model.type;
  }
}

class MSXNotificationWidget extends StatelessWidget {
  const MSXNotificationWidget({super.key, required this.model, this.onTap});

  final MSXNotificationWidgetModel model;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.only(left: 16,right: 16, top: 16,bottom: 20),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        model.title ?? '',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: context.cvColors().textFirst.s16W500,
                      ),
                    ),
                    Offstage(
                      offstage: model.isRead == true,
                      child: Container(
                        width: 8,
                        height: 8,
                        margin: const EdgeInsets.only(left: 20,top: 6),
                        decoration: BoxDecoration(
                          color: context.cvColors().textError,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ],
                ),
                Offstage(
                  offstage: model.imageUrl == null || model.imageUrl!.isEmpty,
                  child: Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: MSXJCNetWorkImage(model.imageUrl ?? '',
                            fit: BoxFit.fitWidth),
                      )),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    model.previewContent,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: context.cvColors().textSecond.s14W400,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    model.formattedTime,
                    style: context.cvColors().textThird.s12W400,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
  static String stripHtmlForPreview(String raw) {
    if (raw.isEmpty || !raw.contains('<')) return raw;
    return raw
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), ' ')
        .replaceAll(RegExp(r'</(p|div|li|h[1-6])>', caseSensitive: false), ' ')
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }
}

class MSXNotificationShimmerWidget extends StatelessWidget {
  const MSXNotificationShimmerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Text('--------', style: context.h3()).intoShimmer(context),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                Expanded(
                    child:
                        Text('---', style: context.h4()).intoShimmer(context)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Text('----/--/-- --:--:--', style: context.h4())
                .intoShimmer(context),
          ),
        ],
      ),
    );
  }

  String formatTime(int timestamp) {
    if (timestamp <= 0) return '';

    final DateTime dateTime = DateTime.fromMillisecondsSinceEpoch(timestamp);
    final DateTime now = DateTime.now();

    // 当天
    final bool isSameDay = dateTime.year == now.year &&
        dateTime.month == now.month &&
        dateTime.day == now.day;

    if (isSameDay) {
      return DateFormat('HH:mm:ss').format(dateTime);
    } else {
      return DateFormat('MM/dd HH:mm:ss').format(dateTime);
    }
  }
}
