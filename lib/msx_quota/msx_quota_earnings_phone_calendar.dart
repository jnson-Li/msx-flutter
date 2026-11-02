import 'dart:io';

import 'package:add_2_calendar/add_2_calendar.dart';
import 'package:msx/msx_quota/msx_quota_earnings.dart';
import 'package:permission_handler/permission_handler.dart';

typedef MSXQuotaEarningsCalendarAccess = Future<bool> Function();

typedef MSXQuotaEarningsCalendarSave = Future<bool> Function(Event event);

/// 交给系统日历编辑页的事项。用户在系统界面确认后才真正写入。
Event msxQuotaEarningsPhoneCalendarEvent(MSXQuotaEarningsCalendarDraft draft) {
  return Event(
    title: draft.title,
    description: draft.description,
    startDate: draft.start,
    endDate: draft.end,
    allDay: draft.allDay,
  );
}

/// iOS 17 起，系统日历编辑页不会自己弹出权限。未授权时先申请完整日历权限。
/// Android 通过插入日程的系统界面写入，不额外申请日历权限。
Future<bool> msxQuotaEarningsRequestCalendarAccess() async {
  if (!Platform.isIOS) {
    return true;
  }
  const permission = Permission.calendarFullAccess;
  final current = await permission.status;
  if (current.isGranted || current.isLimited) {
    return true;
  }
  final result = await permission.request();
  return result.isGranted || result.isLimited;
}

/// 先确认日历权限，再打开系统日历。拒绝权限时返回 false，不打开编辑页。
Future<bool> msxQuotaEarningsAddToPhoneCalendar(
  MSXQuotaEarningsCalendarDraft draft, {
  MSXQuotaEarningsCalendarAccess? requestAccess,
  MSXQuotaEarningsCalendarSave? addEvent,
}) async {
  final allowed =
      await (requestAccess ?? msxQuotaEarningsRequestCalendarAccess)();
  if (!allowed) {
    return false;
  }
  final event = msxQuotaEarningsPhoneCalendarEvent(draft);
  final save = addEvent ?? Add2Calendar.addEvent2Cal;
  return save(event);
}
