import 'dart:typed_data';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_repository/msx_global_transfer_repository.dart'
    show MSXXCardFileUploadException;

/// 开卡图片格式校验与文件名/MIME 归一化结果
class MSXXCardNormalizedImage {
  final String fileName;
  final String contentType;

  const MSXXCardNormalizedImage({
    required this.fileName,
    required this.contentType,
  });
}

/// XCard B2C 开卡实名申请字段格式化与校验工具
///
/// 严格对齐 Web 端 `src/view/xcard/open-card/index.jsx` 的校验规则与多语言词条 key（校验通过返回 null）：
/// - 英文姓名（姓/名）：以英文字母开头，仅支持字母、空格、`'`、`-`，且不超过 50 位
/// - 州/省与城市：英文可见 ASCII 字符，1-100 位
/// - 街道地址：必填，长度 1-40 位
/// - 邮政编码：4-10 位英文字母或数字
/// - 手机区号：1-4 位数字；手机号：纯数字且符合所选区号国家/地区号码规范
/// - 证件号：必填，长度不超过 64 位
/// - 出生日期：年龄需为 18-79 周岁（晚于 80 年前今天且不晚于 18 年前今天）
/// - 证件办理时间：不能晚于今天，且需早于证件到期时间
/// - 证件到期时间：需晚于今天（勾选“长期”时自动顺延 30 年）
/// - 地址证明签发日期（红区）：必填且不能晚于今天
class MSXXCardOpenCardValidators {
  /// B2C 开卡证件与地址证明单张图片体积上限 2MB（对齐 Web `open-card/index.jsx` `maxSizeMB: 2`）
  static const int maxOpenCardImageBytes = 2 * 1024 * 1024;

  /// B2C 开卡图片允许的 MIME 类型白名单（对齐 Web `JPG_PNG_TYPES`）
  static const Set<String> allowedOpenCardImageMimeTypes = <String>{
    'image/jpeg',
    'image/jpg',
    'image/pjpeg',
    'image/png',
    'image/x-png',
  };
  static final RegExp _englishNameReg = RegExp(r"^[A-Za-z][A-Za-z '\-]{0,49}$");
  static final RegExp _asciiPrintableReg = RegExp(r'^[\x20-\x7E]+$');
  static final RegExp _areaCodeReg = RegExp(r'^\d{1,4}$');
  static final RegExp _digitsOnlyReg = RegExp(r'^\d+$');
  static final RegExp _iso2RegionReg = RegExp(r'^[A-Z]{2}$');
  static final RegExp _fallbackNationalPhoneReg =
      RegExp(r'^[1-9]\d{5,14}$|^0\d{6,14}$');
  static final RegExp _zipReg = RegExp(r'^[A-Za-z0-9]{4,10}$');

  /// 主要国家/地区本地手机号规则（对齐 Web `libphonenumber-js/min` 的 `isValidPhoneNumber(text, country)`）
  static final Map<String, RegExp> _regionalNationalPhoneRegs =
      <String, RegExp>{
    'HK': RegExp(r'^[2-9]\d{7}$'),
    'MO': RegExp(r'^[268]\d{7}$'),
    'SG': RegExp(r'^[3689]\d{7}$'),
    'CN': RegExp(r'^1[3-9]\d{9}$'),
    'TW': RegExp(r'^0?9\d{8}$|^0?[2-8]\d{7,8}$'),
    'JP': RegExp(r'^0?[789]0\d{8}$|^0?[1-9]\d{8,9}$'),
    'KR': RegExp(r'^0?1[016789]\d{7,8}$|^0?[2-6]\d{7,9}$'),
    'US': RegExp(r'^[2-9]\d{2}[2-9]\d{6}$'),
    'CA': RegExp(r'^[2-9]\d{2}[2-9]\d{6}$'),
    'GB': RegExp(r'^0?7\d{9}$|^0?[123]\d{8,9}$'),
    'AU': RegExp(r'^0?[23478]\d{8}$'),
    'MY': RegExp(r'^0?1\d{8,9}$|^0?[3-9]\d{7,8}$'),
    'ID': RegExp(r'^0?8\d{7,11}$|^0?[2-79]\d{6,10}$'),
    'TH': RegExp(r'^0?[689]\d{8}$|^0?[2-57]\d{7,8}$'),
    'VN': RegExp(r'^0?[35789]\d{8}$|^0?2\d{9}$'),
    'TR': RegExp(r'^0?5\d{9}$|^0?[2348]\d{9}$'),
    'ES': RegExp(r'^[6789]\d{8}$'),
    'PT': RegExp(r'^[239]\d{8}$'),
    'RU': RegExp(r'^[3489]\d{9}$'),
  };

  /// 按字段名对用户输入做实时归一化（严格对齐 Web `normalizeFieldValue`：仅过滤手机号非数字并截断 20 位、证件号截断 64 位，其余字段保留原值交由实时校验提示）
  static String normalizeFieldValue(String field, String raw) {
    switch (field) {
      case 'mobile':
        final digits = raw.replaceAll(RegExp(r'\D+'), '');
        return digits.length > 20 ? digits.substring(0, 20) : digits;
      case 'certificateNumber':
        return raw.length > 64 ? raw.substring(0, 64) : raw;
      default:
        return raw;
    }
  }

  /// 校验英文姓氏或名字（对齐 Web `englishNameError`：必填，以字母开头，仅支持字母、空格、`'`、`-`，不超过 50 位）
  static String? englishNameError(
    String? value, {
    String fieldKey = 'lastName',
  }) {
    final trimmed = (value ?? '').trim();
    final isFirst = fieldKey == 'firstName';
    if (trimmed.isEmpty) {
      return isFirst ? 'error_first_name_required' : 'error_last_name_required';
    }
    if (!_englishNameReg.hasMatch(trimmed)) {
      return isFirst ? 'error_first_name_english' : 'error_last_name_english';
    }
    return null;
  }

  /// 校验州/省或城市英文文本（对齐 Web `asciiTextError`：必填，可见 ASCII 字符且不超过 100 位）
  static String? asciiTextError(
    String? value, {
    String fieldKey = 'city',
    int maxLen = 100,
  }) {
    final trimmed = (value ?? '').trim();
    final isState = fieldKey == 'stateName';
    if (trimmed.isEmpty) {
      return isState ? 'error_state_required' : 'error_city_required';
    }
    if (trimmed.length > maxLen || !_asciiPrintableReg.hasMatch(trimmed)) {
      return isState ? 'error_state_ascii' : 'error_city_ascii';
    }
    return null;
  }

  /// 校验街道地址（对齐 Web `streetError`：必填，且长度 1-40 位）
  static String? streetError(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return 'error_street_required';
    }
    if (trimmed.length > 40) {
      return 'error_street_format';
    }
    return null;
  }

  /// 校验手机区号（对齐 Web `AREA_PATTERN`：必选，去掉前导 `+` 后为 1-4 位数字）
  static String? areaCodeError(String? areaCode) {
    final trimmed = (areaCode ?? '').trim();
    if (trimmed.isEmpty || trimmed == '+') {
      return 'error_area_required';
    }
    final digits = trimmed.startsWith('+') ? trimmed.substring(1) : trimmed;
    if (!_areaCodeReg.hasMatch(digits)) {
      return 'error_area_format';
    }
    return null;
  }

  /// 校验手机号（对齐 Web `mobileError`：必填；未选有效两位国家码 `phoneRegion` 时输入阶段暂不报格式错，选定后按对应国家/地区号码规则校验）
  static String? mobileError(String? value, {String? phoneRegion}) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return 'error_mobile_required';
    }
    if (!_digitsOnlyReg.hasMatch(trimmed)) {
      return 'error_mobile_format';
    }
    final country = (phoneRegion ?? '').trim().toUpperCase();
    if (!_iso2RegionReg.hasMatch(country)) {
      return null;
    }
    final reg =
        _regionalNationalPhoneRegs[country] ?? _fallbackNationalPhoneReg;
    if (!reg.hasMatch(trimmed)) {
      return 'error_mobile_format';
    }
    return null;
  }

  /// 校验邮政编码（对齐 Web `zipError`：必填，4-10 位字母或数字）
  static String? zipError(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return 'error_zip_required';
    }
    if (!_zipReg.hasMatch(trimmed)) {
      return 'error_zip_format';
    }
    return null;
  }

  /// 校验证件号码（对齐 Web `certificateNumberError`：必填，不超过 64 位）
  static String? certificateNumberError(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return 'error_certificate_required';
    }
    if (trimmed.length > 64) {
      return 'error_certificate_length';
    }
    return null;
  }

  /// 解析 YYYY-MM-DD 日期字符串为零点 DateTime
  static DateTime? _parseDateOnly(String? raw) {
    final text = (raw ?? '').trim();
    final parts = text.split('-');
    if (parts.length != 3) return null;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
    if (year == null || month == null || day == null) return null;
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    final dt = DateTime(year, month, day);
    if (dt.year != year || dt.month != month || dt.day != day) return null;
    return dt;
  }

  /// 计算向前顺推指定年数并按目标月份最大天数截断（对齐 `dayjs().subtract(years, 'year')` 闰日行为）
  static DateTime _subtractYearsClamped(DateTime base, int years) {
    final targetYear = base.year - years;
    final maxDay = DateTime(targetYear, base.month + 1, 0).day;
    final clampedDay = base.day <= maxDay ? base.day : maxDay;
    return DateTime(targetYear, base.month, clampedDay);
  }

  /// 校验出生日期（对齐 Web `birthdayError`：必选，年龄需为 18-79 周岁）
  static String? birthdayError(String? value, {DateTime? now}) {
    final birth = _parseDateOnly(value);
    if (birth == null) return 'error_birthday_required';
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);

    final min18Date = _subtractYearsClamped(today, 18);
    final max80Date = _subtractYearsClamped(today, 80);

    if (birth.isAfter(min18Date) || !birth.isAfter(max80Date)) {
      return 'error_birthday_age';
    }
    return null;
  }

  /// 计算证件“长期”有效对应的顺延 30 年日期（YYYY-MM-DD，严格对齐 Web `dayjs().add(30, 'year').format('YYYY-MM-DD')`）
  static String computeLongTermExpiryDate({DateTime? now}) {
    final current = now ?? DateTime.now();
    final targetYear = current.year + 30;
    final targetMonth = current.month;
    final maxDayInTargetMonth = DateTime(targetYear, targetMonth + 1, 0).day;
    final targetDay = current.day <= maxDayInTargetMonth
        ? current.day
        : maxDayInTargetMonth;
    final y = targetYear.toString().padLeft(4, '0');
    final m = targetMonth.toString().padLeft(2, '0');
    final d = targetDay.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// 将内部存储的 `YYYY-MM-DD` 日期格式化为页面展示的 `DD/MM/YYYY`（对齐设计稿 `DD/MM/YYYY` 占位格式）
  static String formatDateForDisplay(String? raw) {
    final parsed = _parseDateOnly(raw);
    if (parsed == null) return (raw ?? '').trim();
    final d = parsed.day.toString().padLeft(2, '0');
    final m = parsed.month.toString().padLeft(2, '0');
    final y = parsed.year.toString().padLeft(4, '0');
    return '$d/$m/$y';
  }

  /// 校验证件办理日期（对齐 Web `issueDateError`：必选，不能晚于今天，且须早于生效到期日）
  static String? issueDateError(
    String? value, {
    String? expiryValue,
    DateTime? now,
  }) {
    final issue = _parseDateOnly(value);
    if (issue == null) return 'error_issue_required';
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    if (issue.isAfter(today)) {
      return 'error_issue_future';
    }
    final expiry = _parseDateOnly(expiryValue);
    if (expiry != null && !issue.isBefore(expiry)) {
      return 'error_issue_before_expiry';
    }
    return null;
  }

  /// 校验证件到期时间（对齐 Web `expiryDateError`：必选，且需晚于今天）
  static String? expiryDateError(String? value, {DateTime? now}) {
    final expiry = _parseDateOnly(value);
    if (expiry == null) return 'error_expiry_required';
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    if (!expiry.isAfter(today)) {
      return 'error_expiry_future';
    }
    return null;
  }

  /// 校验红区地址证明签发日期（对齐 Web `poaIssueDateError`：必选，且不能晚于今天）
  static String? poaIssueDateError(String? value, {DateTime? now}) {
    final poaDate = _parseDateOnly(value);
    if (poaDate == null) return 'error_poa_issue_required';
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    if (poaDate.isAfter(today)) {
      return 'error_poa_issue_future';
    }
    return null;
  }

  /// 校验并规范化开卡证件/POA 图片（严格对齐 Web `isJpgOrPng` 仅允许 JPG/PNG 与 `2MB` 体积上限，并修正 iOS HEIC 已转码后缀）
  static MSXXCardNormalizedImage validateAndNormalizeOpenCardImage({
    required Uint8List bytes,
    required String fileName,
    String? mimeType,
  }) {
    if (bytes.isEmpty) {
      throw const MSXXCardFileUploadException(
        message: 'The file content is empty',
        trKey: 'upload_file_empty',
      );
    }

    String? magicExt;
    if (bytes.length >= 4 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      magicExt = 'png';
    } else if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      magicExt = 'jpg';
    } else if ((bytes.length >= 4 &&
            bytes[0] == 0x47 &&
            bytes[1] == 0x49 &&
            bytes[2] == 0x46 &&
            bytes[3] == 0x38) ||
        (bytes.length >= 4 &&
            bytes[0] == 0x25 &&
            bytes[1] == 0x50 &&
            bytes[2] == 0x44 &&
            bytes[3] == 0x46) ||
        (bytes.length >= 12 &&
            bytes[0] == 0x52 &&
            bytes[1] == 0x49 &&
            bytes[2] == 0x46 &&
            bytes[3] == 0x46 &&
            bytes[8] == 0x57 &&
            bytes[9] == 0x45 &&
            bytes[10] == 0x42 &&
            bytes[11] == 0x50) ||
        (bytes.length >= 2 && bytes[0] == 0x42 && bytes[1] == 0x4D)) {
      throw const MSXXCardFileUploadException(
        message: 'Please upload a JPG or PNG image',
        trKey: 'msg_image_only',
      );
    }

    final normalizedMime = (mimeType ?? '').trim().toLowerCase();
    final isHeicMime =
        normalizedMime == 'image/heic' || normalizedMime == 'image/heif';
    if (normalizedMime.isNotEmpty &&
        !allowedOpenCardImageMimeTypes.contains(normalizedMime) &&
        !(isHeicMime && magicExt != null)) {
      throw const MSXXCardFileUploadException(
        message: 'Please upload a JPG or PNG image',
        trKey: 'msg_image_only',
      );
    }

    var base = fileName.trim();
    final slashIdx = base.lastIndexOf('/');
    if (slashIdx >= 0) base = base.substring(slashIdx + 1);
    final backslashIdx = base.lastIndexOf(r'\');
    if (backslashIdx >= 0) base = base.substring(backslashIdx + 1);
    base = base.trim();

    final lastDot = base.lastIndexOf('.');
    final rawExt = (lastDot >= 0 && lastDot < base.length - 1)
        ? base.substring(lastDot + 1).trim().toLowerCase()
        : '';

    String resolvedExt;
    if (magicExt != null) {
      if (rawExt.isNotEmpty &&
          rawExt != 'jpg' &&
          rawExt != 'jpeg' &&
          rawExt != 'png' &&
          rawExt != 'heic' &&
          rawExt != 'heif') {
        throw const MSXXCardFileUploadException(
          message: 'Please upload a JPG or PNG image',
          trKey: 'msg_image_only',
        );
      }
      resolvedExt = (magicExt == 'jpg' && rawExt == 'jpeg') ? 'jpeg' : magicExt;
    } else if (allowedOpenCardImageMimeTypes.contains(normalizedMime)) {
      resolvedExt = normalizedMime.contains('png')
          ? 'png'
          : (rawExt == 'jpeg' ? 'jpeg' : 'jpg');
    } else if (rawExt == 'jpg' || rawExt == 'jpeg' || rawExt == 'png') {
      resolvedExt = rawExt;
    } else {
      throw const MSXXCardFileUploadException(
        message: 'Please upload a JPG or PNG image',
        trKey: 'msg_image_only',
      );
    }

    if (bytes.length > maxOpenCardImageBytes) {
      throw const MSXXCardFileUploadException(
        message: 'Image size cannot exceed 2MB',
        trKey: 'msg_image_exceed_2mb',
      );
    }

    final defaultStem = 'xcard_${DateTime.now().millisecondsSinceEpoch}';
    final rawStem =
        lastDot > 0 ? base.substring(0, lastDot).trim() : base.trim();
    final safeStem = rawStem.isEmpty ? defaultStem : rawStem;
    final contentType = resolvedExt == 'png' ? 'image/png' : 'image/jpeg';
    return MSXXCardNormalizedImage(
      fileName: '$safeStem.$resolvedExt',
      contentType: contentType,
    );
  }
}
