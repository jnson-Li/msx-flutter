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
/// 严格对齐 Web 端 `src/view/xcard/open-card/index.jsx` 的校验规则与返回值（返回多语言词条 key，校验通过返回 null）：
/// - 英文姓名：仅支持英文字母与空格，1-25 字符
/// - 证件号：5-20 位字母、数字或括号
/// - 出生日期：年满 18 周岁且不超过 65 周岁
/// - 证件签发日：不晚于今天
/// - 证件到期日：距离今天至少 10 天
/// - 住址证明签发日（红区）：必填且不晚于今天（对齐 Web `poaIssueDateError`）
/// - 街道地址：6-40 位可见 ASCII 字符
/// - 邮编：1-10 位字母、数字、空格或连字符
/// - 手机号：5-20 位纯数字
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
  static final RegExp _englishNameReg = RegExp(r'^[A-Za-z ]{1,25}$');
  static final RegExp _asciiPrintableReg = RegExp(r'^[\x20-\x7E]+$');
  static final RegExp _mobileReg = RegExp(r'^\d{5,20}$');
  static final RegExp _zipReg = RegExp(r'^[A-Za-z0-9 -]{1,10}$');
  static final RegExp _certNumberReg = RegExp(r'^[A-Za-z0-9()]{5,20}$');

  /// 按字段名对用户输入做实时归一化与长度截断
  static String normalizeFieldValue(String field, String raw) {
    switch (field) {
      case 'mobile':
        final digits = raw.replaceAll(RegExp(r'\D+'), '');
        return digits.length > 20 ? digits.substring(0, 20) : digits;
      case 'certificateNumber':
        final cleaned =
            raw.replaceAll(RegExp(r'[^A-Za-z0-9()]'), '').toUpperCase();
        return cleaned.length > 20 ? cleaned.substring(0, 20) : cleaned;
      case 'zip':
        final cleaned =
            raw.replaceAll(RegExp(r'[^A-Za-z0-9 -]'), '').toUpperCase();
        return cleaned.length > 10 ? cleaned.substring(0, 10) : cleaned;
      case 'firstName':
      case 'lastName':
        final collapsed = raw.replaceAll(RegExp(r'\s+'), ' ');
        return collapsed.length > 25 ? collapsed.substring(0, 25) : collapsed;
      case 'street':
        return raw.length > 40 ? raw.substring(0, 40) : raw;
      default:
        return raw;
    }
  }

  /// 校验英文名/姓（1-25 位英文字母与空格，且至少包含一个字母）
  static String? englishNameError(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty ||
        trimmed.length > 25 ||
        !_englishNameReg.hasMatch(trimmed) ||
        !RegExp(r'[A-Za-z]').hasMatch(trimmed)) {
      return 'err_english_name_only';
    }
    return null;
  }

  /// 校验通用英文/ASCII 文本（如州/省、城市手动输入）
  static String? asciiTextError(String? value, {int maxLen = 40}) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty ||
        trimmed.length > maxLen ||
        !_asciiPrintableReg.hasMatch(trimmed)) {
      return 'err_ascii_only';
    }
    return null;
  }

  /// 校验详细街道地址（6-40 位可见 ASCII 字符）
  static String? streetError(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.length < 6 || trimmed.length > 40) {
      return 'err_street_length';
    }
    if (!_asciiPrintableReg.hasMatch(trimmed)) {
      return 'err_ascii_only';
    }
    return null;
  }

  /// 校验手机号（5-20 位数字）
  static String? mobileError(String? value) {
    final trimmed = (value ?? '').trim();
    if (!_mobileReg.hasMatch(trimmed)) {
      return 'err_mobile_invalid';
    }
    return null;
  }

  /// 校验邮政编码（1-10 位字母、数字、空格或连字符）
  static String? zipError(String? value) {
    final trimmed = (value ?? '').trim();
    if (!_zipReg.hasMatch(trimmed)) {
      return 'err_zip_invalid';
    }
    return null;
  }

  /// 校验身份证/护照/香港身份证号码（5-20 位字母、数字或括号）
  static String? certificateNumberError(String? value) {
    final trimmed = (value ?? '').trim();
    if (!_certNumberReg.hasMatch(trimmed)) {
      return 'err_cert_invalid';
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

  /// 校验出生日期（年满 18 周岁且不超过 65 周岁）
  static String? birthdayError(String? value, {DateTime? now}) {
    final birth = _parseDateOnly(value);
    if (birth == null) return 'err_age_range';
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);

    final min18Date = DateTime(today.year - 18, today.month, today.day);
    final max65Date = DateTime(today.year - 65, today.month, today.day);

    if (birth.isAfter(min18Date) || birth.isBefore(max65Date)) {
      return 'err_age_range';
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

  /// 校验证件办理日期（不能晚于今天；若提供生效到期日则须早于到期日，对齐 Web `issueDateError`）
  static String? issueDateError(
    String? value, {
    String? expiryValue,
    DateTime? now,
  }) {
    final issue = _parseDateOnly(value);
    if (issue == null) return 'err_issue_after_today';
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    if (issue.isAfter(today)) {
      return 'err_issue_after_today';
    }
    final expiry = _parseDateOnly(expiryValue);
    if (expiry != null && !issue.isBefore(expiry)) {
      return 'err_issue_before_expiry';
    }
    return null;
  }

  /// 校验证件到期日（距离今天至少 10 天）
  static String? expiryDateError(String? value, {DateTime? now}) {
    final expiry = _parseDateOnly(value);
    if (expiry == null) return 'err_expiry_min_days';
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    final diffDays = expiry.difference(today).inDays;
    if (diffDays < 10) {
      return 'err_expiry_min_days';
    }
    return null;
  }

  /// 校验红区住址证明签发日期（对齐 Web `poaIssueDateError`：必填且不能晚于今天）
  static String? poaIssueDateError(String? value, {DateTime? now}) {
    final poaDate = _parseDateOnly(value);
    if (poaDate == null) return 'err_poa_issue_required';
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    if (poaDate.isAfter(today)) {
      return 'err_poa_issue_future';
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
