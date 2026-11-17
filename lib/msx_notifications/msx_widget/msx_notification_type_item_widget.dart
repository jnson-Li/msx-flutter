import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_common/msx_widgets/msx_common_icon_lable.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_notifications/msx_enum/msx_notifications_enum.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:intl/intl.dart';

class MSXNotificationTypeItemWidget extends StatelessWidget {
  const MSXNotificationTypeItemWidget({
    super.key,
    this.type,
    this.typeCode,
    this.title,
    this.iconDay,
    this.iconNight,
    required this.unreadCount,
    required this.content,
    required this.createTime,
    this.onTap,
  });

  final MSXNotificationType? type;
  final String? typeCode;
  final String? title;
  final String? iconDay;
  final String? iconNight;
  final int unreadCount;
  final String content;
  final int createTime;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final displayTitle =
        (title != null && title!.isNotEmpty) ? title! : (type?.name(context) ?? '');
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              padding: EdgeInsets.all(type == MSXNotificationType.important ? 11 : 10),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDark ? const Color(0xFF2B2E33) : const Color(0xFFF2F4F6),
              ),
              margin: const EdgeInsets.only(right: 16),
              child: _buildGroupIcon(context, isDark: isDark),
            ),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    displayTitle,
                    style: context.cvColors().textFirst.s16W600,
                  ),
                  Visibility(
                    visible: content.isNotEmpty,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        content,
                        style: context.cvColors().textThird.s14W400,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Visibility(
                  visible: unreadCount > 0,
                  child: MSXCommonIconLable(
                    unreadNum: unreadCount,
                    height: 16,
                    textPaddingTop: 1,
                    textFontSize: 10,
                    boxBorder: Border.all(
                      color: context.cvColors().bgFirst,
                      width: 1,
                    ),
                  ),
                ),
                if (unreadCount > 0 && createTime > 0) ...[
                  const SizedBox(height: 6)
                ],
                Visibility(
                  visible: createTime > 0,
                  child: Text(
                    formatTime(createTime),
                    style: context.cvColors().textThird.s12W400,
                  ),
                )
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGroupIcon(BuildContext context, {required bool isDark}) {
    final fallbackAsset =
        type?.iconPath(context) ?? MsximageAsset.assetSvgMsxIconsNotificationSystems;
    final fallback = SvgPicture.asset(context.asset(fallbackAsset));
    final iconUrl = isDark
        ? ((iconNight != null && iconNight!.isNotEmpty) ? iconNight : iconDay)
        : ((iconDay != null && iconDay!.isNotEmpty) ? iconDay : iconNight);
    if (iconUrl != null && iconUrl.isNotEmpty) {
      return MSXJCNetWorkImage(
        iconUrl,
        fit: BoxFit.contain,
        placeholderWidget: fallback,
      );
    }
    return fallback;
  }

  /// 当天显示24小时制时间（如：13:00）
  /// 当年显示月/日（如：07/31）
  /// 其他显示年/月/日（如：2024/07/31）
  String formatTime(int timestamp) {
    if (timestamp <= 0) return '';

    final DateTime dateTime = DateTime.fromMillisecondsSinceEpoch(timestamp);
    final DateTime now = DateTime.now();

    // 当天
    final bool isSameDay = dateTime.year == now.year &&
        dateTime.month == now.month &&
        dateTime.day == now.day;

    if (isSameDay) {
      return DateFormat('HH:mm').format(dateTime);
    } else {
      return DateFormat('MM/dd HH:mm').format(dateTime);
    }
  }
}
