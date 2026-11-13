import 'dart:convert';
import 'package:flutter/widgets.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_kyc_options_data.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_common/msx_request/msx_error_feedback.dart';

/// 全球速汇付款人/收款人 KYC 动态表单契约解析与校验工具
///
/// 严格对齐 Web 端 `src/view/global-transfer/payer-kyc.jsx` 与 `payee-kyc.jsx`：
/// 1. 解析 `POST /api/xcard/gt/availableFieldParams` 下发的 `sender` / `receiver` 字段定义、排序、必填项与下拉枚举；
/// 2. 兼容 `extData` 为 `Map` 或 JSON 字符串的编辑回显，自动将 `senderIdType` / `receiverIdType` 与 `selectValues` 对齐；
/// 3. 执行必填、最小/最大字符数及币种专属正则校验（含 THB/TWD/CNY/INR/USD 规则）；
/// 4. 统一处理写接口成功判定（兼容 `MSXDioWrapper.responseWrapper` 在 `code=0, data=null` 时返回 `null`）与 `MSXJCBizError` 错误提示防覆盖。
class MSXKycDynamicFieldHelper {
  const MSXKycDynamicFieldHelper._();

  /// 安全解析付款人/收款人记录中的 `extData`（兼容后端返回 `Map` 或 JSON 序列化字符串）
  static Map<String, dynamic> extractExtDataMap(Map<String, dynamic>? party) {
    if (party == null) return <String, dynamic>{};
    final raw = party['extData'];
    if (raw is Map) {
      return Map<String, dynamic>.from(raw);
    }
    if (raw is String && raw.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          return Map<String, dynamic>.from(decoded);
        }
      } catch (e) {
        debugPrint(
          '[MSXKycDynamicFieldHelper] decode extData string fallback: ${e.runtimeType}',
        );
      }
    }
    return <String, dynamic>{};
  }

  /// 从 `availableFieldParams` 响应体中提取指定角色（`sender` / `receiver`）的字段列表并按 `sorting` 升序排列
  static List<Map<String, dynamic>> extractFieldParamsList(
    dynamic response, {
    required String fieldUserType,
  }) {
    List<dynamic>? rawList;
    if (response is List) {
      rawList = response;
    } else if (response is Map) {
      if (response['fieldParams'] is List) {
        rawList = response['fieldParams'] as List;
      } else if (response['data'] is Map &&
          (response['data'] as Map)['fieldParams'] is List) {
        rawList = (response['data'] as Map)['fieldParams'] as List;
      }
    }
    if (rawList == null || rawList.isEmpty) {
      return const <Map<String, dynamic>>[];
    }

    // 过滤目标角色字段；收款人侧按 Web 端 payee-kyc.jsx 规范忽略 fieldName == 'transferType'
    final filtered = <Map<String, dynamic>>[];
    for (final item in rawList) {
      if (item is! Map) continue;
      final map = Map<String, dynamic>.from(item);
      if (map['fieldUserType']?.toString() != fieldUserType) continue;
      final fieldName = map['fieldName']?.toString().trim() ?? '';
      if (fieldName.isEmpty) continue;
      if (fieldUserType == 'receiver' && fieldName == 'transferType') {
        continue;
      }
      filtered.add(map);
    }

    filtered.sort((a, b) {
      final sa = int.tryParse(a['sorting']?.toString() ?? '') ?? 999999;
      final sb = int.tryParse(b['sorting']?.toString() ?? '') ?? 999999;
      return sa.compareTo(sb);
    });
    return filtered;
  }

  /// 解包 `fieldsTranslation` 接口返回的字段翻译字典
  static Map<String, dynamic> extractFieldsTranslationMap(dynamic response) {
    if (response is Map) {
      if (response['data'] is Map) {
        return Map<String, dynamic>.from(response['data'] as Map);
      }
      return Map<String, dynamic>.from(response);
    }
    return <String, dynamic>{};
  }

  /// 判断动态字段是否为必填项（兼容 bool / int / String 表示）
  static bool isFieldRequired(Map<String, dynamic> field) {
    final raw = field['required'];
    if (raw is bool) return raw;
    if (raw is num) return raw != 0;
    final str = raw?.toString().trim().toLowerCase() ?? '';
    return str == 'true' || str == '1';
  }

  /// 判断动态字段是否携带固定只读值（对齐 Web 端 `hasFixedValue`）
  static bool hasFixedValue(Map<String, dynamic> field) {
    final fv = field['fixedValue'];
    return fv != null && fv.toString().trim().isNotEmpty;
  }

  /// 判断是否为自动填充当前付款币种的货币字段（对齐 Web 端 `isAutoCurrencyField`）
  static bool isAutoCurrencyField(String fieldName) {
    final lower = fieldName.trim().toLowerCase();
    return lower == 'payoutcurrency' ||
        lower == 'paycurrency' ||
        lower == 'receivercurrency' ||
        lower.endsWith('currency');
  }

  /// 判断是否为国家/地区下拉字段
  static bool isCountryField(String fieldName) {
    final trimmed = fieldName.trim();
    const countryKeys = <String>{
      'senderNationality',
      'senderCountry',
      'senderIdIssueCountry',
      'receiverNationality',
      'receiverCountry',
      'receiverIdIssueCountry',
      'nationality',
      'country',
    };
    if (countryKeys.contains(trimmed)) return true;
    final lower = trimmed.toLowerCase();
    return lower.endsWith('nationality') || lower.endsWith('country');
  }

  /// 判断动态字段或展示标题是否为国籍字段（覆盖 senderNationality / receiverNationality / nationality 及服务端翻译为“国籍”的场景）
  static bool isNationalityField(String fieldName, {String? label}) {
    final lowerKey = fieldName.trim().toLowerCase();
    if (lowerKey == 'sendernationality' ||
        lowerKey == 'receivernationality' ||
        lowerKey == 'nationality' ||
        lowerKey.endsWith('nationality')) {
      return true;
    }
    final normalizedLabel = (label ?? '').trim();
    if (normalizedLabel.isNotEmpty) {
      final lowerLabel = normalizedLabel.toLowerCase();
      if (normalizedLabel.contains('国籍') ||
          normalizedLabel.contains('國籍') ||
          lowerLabel.contains('nationality')) {
        return true;
      }
      // 覆盖 11 种应用语言下的“国籍”标题识别，保证多语言弹窗搜索占位文案一致
      for (final lang in MSXGlobalTransferStrings.appSupportedLanguageCodes) {
        final localized =
            MSXGlobalTransferStrings.trForLang(lang, 'nationality')
                .trim()
                .toLowerCase();
        if (localized.isNotEmpty && lowerLabel.contains(localized)) {
          return true;
        }
      }
    }
    return false;
  }

  /// 判断动态字段或展示标题是否为非国籍的国家/地区选择字段（覆盖所在国家/地区、国家/地区、证件签发国等场景）
  static bool isCountryRegionField(String fieldName, {String? label}) {
    if (isNationalityField(fieldName, label: label)) {
      return false;
    }
    if (isCountryField(fieldName)) {
      return true;
    }
    final normalizedLabel = (label ?? '').trim();
    if (normalizedLabel.isNotEmpty) {
      final lowerLabel = normalizedLabel.toLowerCase();
      if (normalizedLabel.contains('国家') ||
          normalizedLabel.contains('國家') ||
          normalizedLabel.contains('地区') ||
          normalizedLabel.contains('地區') ||
          lowerLabel.contains('country') ||
          lowerLabel.contains('region')) {
        return true;
      }
      // 覆盖 11 种语言下的“国家/地区”“居住国家/地区”“证件签发国”标题识别
      for (final lang in MSXGlobalTransferStrings.appSupportedLanguageCodes) {
        for (final key in const <String>[
          'country_region',
          'region_residence',
          'id_issue_country',
        ]) {
          final localized = MSXGlobalTransferStrings.trForLang(lang, key)
              .trim()
              .toLowerCase();
          if (localized.isNotEmpty && lowerLabel.contains(localized)) {
            return true;
          }
        }
      }
    }
    return false;
  }

  /// 解析动态下拉底部弹窗的搜索框占位文案：国籍弹框展示“搜索国籍”，所在国家/地区及其它国家地区弹框展示“搜索国家/地区”
  static String? resolveSelectModalSearchHint({
    required BuildContext context,
    required String fieldName,
    String? label,
  }) {
    if (isNationalityField(fieldName, label: label)) {
      return MSXGlobalTransferStrings.tr(context, 'search_nationality');
    }
    if (isCountryRegionField(fieldName, label: label)) {
      return MSXGlobalTransferStrings.tr(context, 'search_country_region');
    }
    return null;
  }

  /// 判断是否为证件类型字段
  static bool isIdTypeField(String fieldName) {
    const idTypeKeys = <String>{
      'senderIdType',
      'receiverIdType',
      'idType',
    };
    return idTypeKeys.contains(fieldName.trim());
  }

  /// 根据当前字段值与服务端 `selectValues` 判断所选证件是否为护照（兼容 `valueId` 数值与文本枚举）
  static bool isPassportDocumentType(
    String rawValue, [
    List<dynamic> selectValues = const <dynamic>[],
  ]) {
    final trimmed = rawValue.trim();
    if (trimmed.isEmpty) return false;

    for (final opt in selectValues) {
      if (opt is! Map) continue;
      final vid = (opt['valueId'] ?? '').toString().trim();
      final val = (opt['value'] ?? '').toString().trim();
      if ((vid.isNotEmpty && vid.toLowerCase() == trimmed.toLowerCase()) ||
          (val.isNotEmpty && val.toLowerCase() == trimmed.toLowerCase())) {
        final semantic =
            (val.isNotEmpty ? val : (opt['label'] ?? '').toString())
                .trim()
                .toLowerCase();
        return semantic.contains('passport') || semantic.contains('护照');
      }
    }

    final lower = trimmed.toLowerCase();
    return lower == 'passport' ||
        lower.contains('passport') ||
        trimmed.contains('护照');
  }

  /// 根据当前字段值与服务端 `selectValues` 判断所选证件是否为身份证（用于 CNY 限制提示）
  static bool isIdCardDocumentType(
    String rawValue, [
    List<dynamic> selectValues = const <dynamic>[],
  ]) {
    final trimmed = rawValue.trim();
    if (trimmed.isEmpty) return false;

    for (final opt in selectValues) {
      if (opt is! Map) continue;
      final vid = (opt['valueId'] ?? '').toString().trim();
      final val = (opt['value'] ?? '').toString().trim();
      if ((vid.isNotEmpty && vid.toLowerCase() == trimmed.toLowerCase()) ||
          (val.isNotEmpty && val.toLowerCase() == trimmed.toLowerCase())) {
        final semantic =
            (val.isNotEmpty ? val : (opt['label'] ?? '').toString())
                .trim()
                .toLowerCase();
        return semantic.contains('identification') ||
            semantic.contains('id card') ||
            semantic == 'id_card' ||
            semantic.contains('身份证');
      }
    }

    final lower = trimmed.toLowerCase();
    return lower.contains('identification') ||
        lower.contains('id card') ||
        lower == 'id_card' ||
        trimmed.contains('身份证');
  }

  /// 将历史回显值或默认枚举值对齐为 `selectValues` 中的规范存储值（优先 `valueId`）
  static String normalizeStoredSelectValue(
    String fieldName,
    String rawValue,
    List<dynamic> selectValues,
  ) {
    final trimmed = rawValue.trim();
    if (trimmed.isEmpty || selectValues.isEmpty) return trimmed;
    final lower = trimmed.toLowerCase();

    // 1. 精确匹配 valueId 或 value
    for (final opt in selectValues) {
      if (opt is! Map) continue;
      final vid = (opt['valueId'] ?? '').toString().trim();
      final val = (opt['value'] ?? '').toString().trim();
      final canonical = vid.isNotEmpty ? vid : val;
      if (canonical.isEmpty) continue;
      if (vid.toLowerCase() == lower || val.toLowerCase() == lower) {
        return canonical;
      }
    }

    // 2. 语义别名匹配（兼容本地静态值 PASSPORT / ID_CARD / 1 / 2 / M / F）
    if (isIdTypeField(fieldName)) {
      final wantPassport = lower.contains('passport') || trimmed.contains('护照');
      final wantIdCard = lower == 'id_card' ||
          lower.contains('identification') ||
          lower.contains('id card') ||
          trimmed.contains('身份证');
      for (final opt in selectValues) {
        if (opt is! Map) continue;
        final vid = (opt['valueId'] ?? '').toString().trim();
        final val = (opt['value'] ?? '').toString().trim().toLowerCase();
        final canonical =
            vid.isNotEmpty ? vid : (opt['value'] ?? '').toString().trim();
        if (wantPassport && val.contains('passport')) return canonical;
        if (wantIdCard &&
            (val.contains('identification') || val.contains('id card'))) {
          return canonical;
        }
      }
    }

    if (fieldName.toLowerCase().contains('gender')) {
      final wantMale = lower == '1' || lower == 'm' || lower == 'male';
      final wantFemale = lower == '2' || lower == 'f' || lower == 'female';
      for (final opt in selectValues) {
        if (opt is! Map) continue;
        final vid = (opt['valueId'] ?? '').toString().trim();
        final val = (opt['value'] ?? '').toString().trim().toLowerCase();
        final canonical =
            vid.isNotEmpty ? vid : (opt['value'] ?? '').toString().trim();
        if (wantMale &&
            (val == 'male' || val == 'm' || vid.toLowerCase() == 'm')) {
          return canonical;
        }
        if (wantFemale &&
            (val == 'female' || val == 'f' || vid.toLowerCase() == 'f')) {
          return canonical;
        }
      }
    }

    return trimmed;
  }

  /// 提交前将 `senderIdType` / `receiverIdType` 转换为后端要求的 `valueId`（对齐 Web 端 `handleSubmit`）
  static String resolveSubmitIdTypeValue(
    String rawValue,
    List<dynamic> selectValues,
  ) {
    return normalizeStoredSelectValue('senderIdType', rawValue, selectValues);
  }

  /// 判断付款人动态字段所属 UI 分组（`basic` / `contact` / `identity`）
  static String classifyPayerSection(String fieldName) {
    switch (fieldName) {
      case 'senderFirstName':
      case 'senderLastName':
      case 'senderNativeFirstName':
      case 'senderNativeLastName':
      case 'senderGender':
      case 'senderDateOfBirth':
        return 'basic';
      case 'senderEmail':
      case 'senderMobileAreaCode':
      case 'senderMobileNumber':
      case 'senderOccupation':
        return 'contact';
      default:
        return 'identity';
    }
  }

  /// 判断收款人动态字段所属 UI 分组（`bank` / `basic` / `contact`）
  static String classifyPayeeSection(String fieldName) {
    final lower = fieldName.toLowerCase();
    if (isAutoCurrencyField(fieldName) ||
        lower.contains('bank') ||
        lower.contains('branch') ||
        lower.contains('account') ||
        lower == 'payoutmethod') {
      return 'bank';
    }
    switch (fieldName) {
      case 'receiverFirstName':
      case 'receiverLastName':
      case 'receiverNativeFirstName':
      case 'receiverNativeLastName':
      case 'receiverGender':
      case 'receiverDateOfBirth':
      case 'receiverNationality':
      case 'receiverOccupation':
      case 'receiverIdType':
      case 'receiverIdNumber':
      case 'receiverCardValidDate':
      case 'receiverIdIssueCountry':
        return 'basic';
      default:
        return 'contact';
    }
  }

  /// 判断正则是否要求输入中文字符（对齐 Web 端 `String(regex).includes('u4E00')`）
  static bool isChineseCharRegex(String? regex) {
    if (regex == null || regex.isEmpty) return false;
    return regex.contains('u4E00') ||
        regex.contains('u4e00') ||
        regex.contains('\u4E00');
  }

  /// 判断是否为 TWD 收款人中文姓名字段（对齐 Web 端 `isTwdChineseReceiverNameField`）
  static bool isTwdChineseReceiverNameField(
    Map<String, dynamic> field,
    String payoutCurrency,
  ) {
    final fieldName = field['fieldName']?.toString() ?? '';
    return payoutCurrency.toUpperCase() == 'TWD' &&
        (fieldName == 'receiverFirstName' || fieldName == 'receiverLastName') &&
        isChineseCharRegex(field['regex']?.toString());
  }

  /// 解析字段展示标题（严格对齐 Web 端 `payer-kyc.jsx` / `payee-kyc.jsx` label 优先级）
  static String resolveFieldLabel({
    required BuildContext? context,
    required Map<String, dynamic> field,
    required String payoutCurrency,
    Map<String, dynamic> fieldsTranslation = const <String, dynamic>{},
  }) {
    final name = field['fieldName']?.toString().trim() ?? '';
    final userType = field['fieldUserType']?.toString().trim() ?? '';

    // 1. Web 端固定覆盖的姓名、地址及收款货币专用多语言文案
    if (name == 'senderFirstName') {
      return MSXGlobalTransferStrings.tr(context, 'field_payer_english_name');
    }
    if (name == 'senderLastName') {
      return MSXGlobalTransferStrings.tr(
          context, 'field_payer_english_surname');
    }
    if (name == 'senderAddress') {
      return MSXGlobalTransferStrings.tr(
          context, 'field_payer_english_address');
    }
    if (name == 'senderMobileAreaCode') {
      return MSXGlobalTransferStrings.tr(
          context, 'field_payer_mobile_area_code');
    }
    if (userType == 'receiver' && isAutoCurrencyField(name)) {
      return MSXGlobalTransferStrings.tr(context, 'field_payee_currency');
    }
    if (name == 'receiverFirstName') {
      return MSXGlobalTransferStrings.tr(
        context,
        isTwdChineseReceiverNameField(field, payoutCurrency)
            ? 'field_payee_chinese_name'
            : 'field_payee_english_name',
      );
    }
    if (name == 'receiverLastName') {
      return MSXGlobalTransferStrings.tr(
        context,
        isTwdChineseReceiverNameField(field, payoutCurrency)
            ? 'field_payee_chinese_surname'
            : 'field_payee_english_surname',
      );
    }
    if (name == 'receiverNativeFirstName') {
      return MSXGlobalTransferStrings.tr(context, 'field_payee_chinese_name');
    }
    if (name == 'receiverNativeLastName') {
      return MSXGlobalTransferStrings.tr(
          context, 'field_payee_chinese_surname');
    }
    if (name == 'receiverAddress') {
      return MSXGlobalTransferStrings.tr(
          context, 'field_payee_english_address');
    }
    if (name == 'receiverMobileAreaCode') {
      return MSXGlobalTransferStrings.tr(
          context, 'field_payee_mobile_area_code');
    }

    // 2. 服务端 fieldsTranslation 动态翻译字典（兼容 String 与 {title} Map）
    // 当 id/ms/tr（请求头回退 en）或非拉丁语种遇到纯 ASCII 英文服务端兜底且本地存在标准字段映射时，优先使用本地 11 语种词条
    final dictLang = MSXGlobalTransferStrings.getCurrentLanguageCode(context);
    final localKey = _knownFieldLabelKey(name);
    final dynamic trans = fieldsTranslation[name];
    String? serverTitle;
    if (trans is String && trans.trim().isNotEmpty) {
      serverTitle = trans.trim();
    } else if (trans is Map &&
        trans['title']?.toString().trim().isNotEmpty == true) {
      serverTitle = trans['title'].toString().trim();
    }
    if (serverTitle != null &&
        !(localKey != null &&
            MSXPurposeFieldL10n.prefersLocalOverAsciiServerFallback(dictLang) &&
            MSXPurposeFieldL10n.isPureAsciiEnglishText(serverTitle))) {
      return serverTitle;
    }

    // 3. 本地已知标准字段多语言兜底
    if (localKey != null) {
      return MSXGlobalTransferStrings.tr(context, localKey);
    }
    if (serverTitle != null) {
      return serverTitle;
    }

    // 4. 服务端原始 fieldTitle / fieldLabel 兜底
    final rawTitle = field['fieldTitle']?.toString().trim() ?? '';
    if (rawTitle.isNotEmpty) return rawTitle;
    final rawLabel = field['fieldLabel']?.toString().trim() ?? '';
    if (rawLabel.isNotEmpty) return rawLabel;
    return name;
  }

  /// 解析字段输入框占位提示文案
  static String resolveFieldHint({
    required BuildContext? context,
    required Map<String, dynamic> field,
    required String payoutCurrency,
    Map<String, dynamic> fieldsTranslation = const <String, dynamic>{},
  }) {
    final name = field['fieldName']?.toString().trim() ?? '';
    final hintKey = _knownFieldHintKey(name);
    if (hintKey != null) {
      return MSXGlobalTransferStrings.tr(context, hintKey);
    }
    return resolveFieldLabel(
      context: context,
      field: field,
      payoutCurrency: payoutCurrency,
      fieldsTranslation: fieldsTranslation,
    );
  }

  static String? _knownFieldLabelKey(String fieldName) {
    switch (fieldName) {
      case 'senderGender':
      case 'receiverGender':
        return 'gender';
      case 'senderDateOfBirth':
      case 'receiverDateOfBirth':
        return 'birth_date';
      case 'senderEmail':
      case 'receiverEmail':
        return 'email';
      case 'senderMobileNumber':
      case 'receiverMobileNumber':
        return 'phone_number';
      case 'senderOccupation':
      case 'receiverOccupation':
        return 'occupation';
      case 'senderNationality':
      case 'receiverNationality':
        return 'nationality';
      case 'senderIdType':
        return 'id_type';
      case 'receiverIdType':
        return 'field_payee_id_type';
      case 'senderIdNumber':
      case 'receiverIdNumber':
        return 'id_number';
      case 'senderCardValidDate':
      case 'receiverCardValidDate':
        return 'document_expiry_date';
      case 'senderIdIssueCountry':
      case 'receiverIdIssueCountry':
        return 'id_issue_country';
      case 'senderCountry':
        return 'region_residence';
      case 'receiverCountry':
        return 'country_region';
      case 'senderRegion':
      case 'receiverRegion':
        return 'region';
      case 'senderState':
      case 'receiverState':
        return 'province_state';
      case 'senderCity':
      case 'receiverCity':
        return 'city';
      case 'senderZipCode':
      case 'receiverZipCode':
        return 'postal_code';
      case 'receiverBankAccountType':
      case 'senderBankAccountType':
        return 'field_payee_bank_account_type';
      case 'receiverBankAccountNumber':
      case 'senderBankAccountNumber':
        return 'bank_account';
      case 'receiverBankName':
      case 'senderBankName':
        return 'bank_name';
      case 'receiverBankCode':
      case 'senderBankCode':
        return 'bank_code';
      case 'receiverBankBranchName':
      case 'senderBankBranchName':
        return 'branch_name';
      case 'receiverBankBranchCode':
      case 'receiverBranchCode':
      case 'senderBankBranchCode':
        return 'branch_code';
      case 'receiverBankState':
      case 'senderBankState':
        return 'bank_province';
      case 'receiverBankCity':
      case 'senderBankCity':
        return 'bank_city';
      case 'receiverAccountHolderName':
      case 'senderAccountHolderName':
        return 'account_holder';
      case 'payoutMethod':
        return 'payment_method';
      default:
        return null;
    }
  }

  static String? _knownFieldHintKey(String fieldName) {
    switch (fieldName) {
      case 'senderGender':
      case 'receiverGender':
        return 'select_gender';
      case 'senderDateOfBirth':
      case 'receiverDateOfBirth':
        return 'select_birth_date';
      case 'senderMobileAreaCode':
      case 'receiverMobileAreaCode':
        return 'please_select_area_code';
      case 'senderOccupation':
      case 'receiverOccupation':
        return 'please_select_occupation';
      case 'senderNationality':
      case 'receiverNationality':
        return 'please_select_nationality';
      case 'senderIdType':
      case 'receiverIdType':
        return 'select_id_type';
      case 'senderCardValidDate':
      case 'receiverCardValidDate':
        return 'please_select_document_expiry_date';
      case 'senderCountry':
        return 'please_select_region_residence';
      case 'receiverCountry':
      case 'senderIdIssueCountry':
      case 'receiverIdIssueCountry':
        return 'please_select_country';
      case 'receiverBankAccountType':
      case 'senderBankAccountType':
        return 'please_select_account_type';
      default:
        return null;
    }
  }

  /// 构建动态 `select` 字段的模态选择项列表（优先使用服务端 `selectValues`，自动完成多语言展示映射）
  static List<KycSelectOption<String>> buildSelectOptions({
    required BuildContext context,
    required String fieldName,
    required List<dynamic> selectValues,
    Map<String, dynamic> fieldsTranslation = const <String, dynamic>{},
  }) {
    // 国家/地区类字段在服务端未单独限制枚举列表时使用完整 ISO-3 国家字典（与 Web COUNTRY_LIST 对齐）
    if (isCountryField(fieldName) && selectValues.isEmpty) {
      return MSXKYCOptionsData.getCountryOptions(context);
    }

    if (selectValues.isEmpty) {
      final lower = fieldName.toLowerCase();
      if (lower.contains('gender')) {
        return MSXKYCOptionsData.getGenderOptions(context);
      }
      if (isIdTypeField(fieldName)) {
        return MSXKYCOptionsData.getIdTypeOptions(context);
      }
      if (lower.contains('occupation')) {
        return MSXKYCOptionsData.getOccupationOptions(context);
      }
      if (lower.contains('bankaccounttype')) {
        return MSXKYCOptionsData.getBankAccountTypeOptions(context);
      }
      return const <KycSelectOption<String>>[];
    }

    final dynamic rawFieldTrans = fieldsTranslation[fieldName];
    final Map? fieldContentMap =
        (rawFieldTrans is Map && rawFieldTrans['fieldContent'] is Map)
            ? (rawFieldTrans['fieldContent'] as Map)
            : null;

    final options = <KycSelectOption<String>>[];
    for (final raw in selectValues) {
      if (raw is! Map) continue;
      final valId = (raw['valueId'] ?? '').toString().trim();
      final valText = (raw['value'] ?? '').toString().trim();
      final rawLabel = (raw['label'] ?? '').toString().trim();
      final storedValue = valId.isNotEmpty ? valId : valText;
      if (storedValue.isEmpty) continue;

      String displayLabel = valText.isNotEmpty
          ? valText
          : (rawLabel.isNotEmpty ? rawLabel : valId);

      // 优先使用服务端翻译字典中的枚举翻译
      if (fieldContentMap != null) {
        final translated =
            fieldContentMap[storedValue] ?? fieldContentMap[valText];
        if (translated != null && translated.toString().trim().isNotEmpty) {
          displayLabel = translated.toString().trim();
        }
      }

      displayLabel = _localizeSelectOptionLabel(
        context: context,
        fieldName: fieldName,
        storedValue: storedValue,
        rawValueText: valText,
        fallbackLabel: displayLabel,
      );

      options.add(
        KycSelectOption<String>(
          value: storedValue,
          label: displayLabel,
          subLabel: '$storedValue $valText $rawLabel',
        ),
      );
    }
    return options;
  }

  static String _localizeSelectOptionLabel({
    required BuildContext context,
    required String fieldName,
    required String storedValue,
    required String rawValueText,
    required String fallbackLabel,
  }) {
    final lowerField = fieldName.toLowerCase();
    final semantic = (rawValueText.isNotEmpty ? rawValueText : fallbackLabel)
        .trim()
        .toLowerCase();

    if (isCountryField(fieldName)) {
      return MSXKYCOptionsData.findCountryDisplayName(context, storedValue);
    }

    if (isIdTypeField(fieldName)) {
      if (semantic.contains('passport')) {
        return MSXGlobalTransferStrings.tr(context, 'passport');
      }
      if (semantic.contains('identification') ||
          semantic.contains('id card') ||
          semantic == 'id_card') {
        return MSXGlobalTransferStrings.tr(context, 'id_card');
      }
      if (semantic.contains('work') && semantic.contains('permit')) {
        return MSXGlobalTransferStrings.tr(context, 'work_permit');
      }
      if (semantic.startsWith('other') || semantic.contains('others')) {
        return MSXGlobalTransferStrings.tr(context, 'other');
      }
      return fallbackLabel;
    }

    if (lowerField.contains('gender')) {
      if (semantic == 'male' ||
          semantic == 'm' ||
          storedValue.toUpperCase() == 'M') {
        return MSXGlobalTransferStrings.tr(context, 'male');
      }
      if (semantic == 'female' ||
          semantic == 'f' ||
          storedValue.toUpperCase() == 'F') {
        return MSXGlobalTransferStrings.tr(context, 'female');
      }
      return fallbackLabel;
    }

    if (lowerField.contains('bankaccounttype')) {
      if (semantic == 'private' || semantic.contains('personal')) {
        return MSXGlobalTransferStrings.tr(context, 'personal_account');
      }
      if (semantic == 'saving' || semantic == 'savings') {
        return MSXGlobalTransferStrings.tr(context, 'savings_account');
      }
      if (semantic == 'current') {
        return MSXGlobalTransferStrings.tr(context, 'current_account');
      }
      if (semantic == 'checking') {
        return MSXGlobalTransferStrings.tr(context, 'checking_account');
      }
      return fallbackLabel;
    }

    if (lowerField.contains('occupation')) {
      const occupationKeyById = <String, String>{
        '1': 'occupation_pmet',
        '2': 'occupation_blue_collar',
        '3': 'occupation_sales_marketing',
        '4': 'occupation_it_security',
        '5': 'occupation_student',
        '6': 'occupation_engineer',
        '7': 'occupation_customer_service',
        '8': 'occupation_business_owner',
        '9': 'occupation_retired',
      };
      final key = occupationKeyById[storedValue];
      if (key != null) {
        return MSXGlobalTransferStrings.tr(context, key);
      }
    }

    return fallbackLabel;
  }

  /// 解析动态输入框允许的最大字符长度（对齐 Web 端 `field.max` 与 THB/TWD 姓名兜底上限）
  static int? resolveInputMaxLength(
    Map<String, dynamic> field,
    String payoutCurrency,
  ) {
    final parsedMax = int.tryParse(field['max']?.toString() ?? '');
    if (parsedMax != null && parsedMax > 0) {
      return parsedMax;
    }
    final name = field['fieldName']?.toString() ?? '';
    final upperCcy = payoutCurrency.toUpperCase();
    if (upperCcy == 'THB' &&
        (name == 'senderFirstName' ||
            name == 'senderLastName' ||
            name == 'receiverFirstName' ||
            name == 'receiverLastName')) {
      return 30;
    }
    if (isTwdChineseReceiverNameField(field, payoutCurrency)) {
      return 50;
    }
    return null;
  }

  /// 执行单个动态字段校验（必填 + 最大/最小长度 + 正则，完全对齐 Web 端 `validateField`）
  ///
  /// 校验通过返回 `null`，未通过返回已本地化的用户可读提示语。
  static String? validateField({
    required BuildContext? context,
    required Map<String, dynamic> field,
    required String value,
    required String payoutCurrency,
    Map<String, dynamic> fieldsTranslation = const <String, dynamic>{},
  }) {
    final name = field['fieldName']?.toString().trim() ?? '';
    final label = resolveFieldLabel(
      context: context,
      field: field,
      payoutCurrency: payoutCurrency,
      fieldsTranslation: fieldsTranslation,
    );
    final trimmed = value.trim();
    final upperCcy = payoutCurrency.toUpperCase();

    // 1. 必填非空校验
    if (isFieldRequired(field) && trimmed.isEmpty) {
      return MSXGlobalTransferStrings.tr(context, 'field_required')
          .replaceAll('{name}', label);
    }

    if (trimmed.isEmpty) {
      return null;
    }

    // 2. 最大/最小字符长度校验（对齐 Web：min 存在且不等于 1 时生效）
    final maxLen = resolveInputMaxLength(field, payoutCurrency);
    if (maxLen != null && trimmed.length > maxLen) {
      return MSXGlobalTransferStrings.tr(context, 'field_max_length')
          .replaceAll('{name}', label)
          .replaceAll('{length}', maxLen.toString());
    }

    final minLen = int.tryParse(field['min']?.toString() ?? '');
    if (minLen != null &&
        minLen > 0 &&
        minLen != 1 &&
        trimmed.length < minLen) {
      return MSXGlobalTransferStrings.tr(context, 'field_min_length')
          .replaceAll('{name}', label)
          .replaceAll('{length}', minLen.toString());
    }

    // 3. 正则格式校验（含 Web 端无服务端 regex 时的默认姓名与地址规则）
    final rawServerRegex = field['regex']?.toString().trim() ?? '';
    final hasServerRegex = rawServerRegex.isNotEmpty;
    String effectiveRegex = rawServerRegex;

    final isSenderNameField =
        name == 'senderFirstName' || name == 'senderLastName';
    final isReceiverNameField =
        name == 'receiverFirstName' || name == 'receiverLastName';
    final isThbSenderName = upperCcy == 'THB' && isSenderNameField;
    final isThbReceiverName = upperCcy == 'THB' && isReceiverNameField;
    final isTwdChineseName =
        isTwdChineseReceiverNameField(field, payoutCurrency);

    if (effectiveRegex.isEmpty && isSenderNameField) {
      effectiveRegex = isThbSenderName ? r'^[a-zA-Z ]+$' : r'^[A-Za-z0-9]+$';
    } else if (effectiveRegex.isEmpty && isThbReceiverName) {
      effectiveRegex = r'^[a-zA-Z ]+$';
    } else if (effectiveRegex.isEmpty &&
        (name == 'senderAddress' || name == 'receiverAddress')) {
      effectiveRegex = r'^[A-Za-z0-9 .,-]+$';
    }

    if (effectiveRegex.isNotEmpty) {
      try {
        final regExp = RegExp(effectiveRegex);
        if (!regExp.hasMatch(trimmed)) {
          return _resolveRegexErrorMessage(
            context: context,
            fieldName: name,
            label: label,
            payoutCurrency: upperCcy,
            hasServerRegex: hasServerRegex,
            regexSource:
                rawServerRegex.isNotEmpty ? rawServerRegex : effectiveRegex,
            isTwdChineseName: isTwdChineseName,
          );
        }
      } catch (e) {
        // 服务端下发非法正则时不阻塞表单提交，记录异常类型便于排查
        debugPrint(
          '[MSXKycDynamicFieldHelper] invalid regex on $name: ${e.runtimeType}',
        );
      }
    }

    return null;
  }

  static String _joinLabelAndRule(
    BuildContext? context,
    String label,
    String ruleKey,
  ) {
    final rule = MSXGlobalTransferStrings.tr(context, ruleKey);
    final lang = MSXGlobalTransferStrings.getCurrentLanguageCode(context);
    return (lang == 'zh' || lang == 'zh_TW' || lang == 'ja')
        ? '$label$rule'
        : '$label: $rule';
  }

  static String _resolveRegexErrorMessage({
    required BuildContext? context,
    required String fieldName,
    required String label,
    required String payoutCurrency,
    required bool hasServerRegex,
    required String regexSource,
    required bool isTwdChineseName,
  }) {
    // 中文姓名正则（含 u4E00）
    if (isChineseCharRegex(regexSource)) {
      if (fieldName == 'receiverNativeFirstName' ||
          (payoutCurrency == 'TWD' && fieldName == 'receiverFirstName')) {
        return MSXGlobalTransferStrings.tr(
          context,
          'field_payee_bank_account_type_invalid',
        ).replaceAll('{name}', label);
      }
      if (fieldName == 'receiverNativeLastName' ||
          (payoutCurrency == 'TWD' && fieldName == 'receiverLastName')) {
        return MSXGlobalTransferStrings.tr(
          context,
          'field_payee_bank_account_type_invalid_last_name',
        ).replaceAll('{name}', label);
      }
    }

    final isSenderName =
        fieldName == 'senderFirstName' || fieldName == 'senderLastName';
    final isReceiverName =
        fieldName == 'receiverFirstName' || fieldName == 'receiverLastName';

    if (isSenderName && !hasServerRegex) {
      return _joinLabelAndRule(
        context,
        label,
        payoutCurrency == 'THB'
            ? 'field_payee_currency_invalid_format_description_3'
            : 'field_payee_currency_invalid_format_description_2',
      );
    }

    if (isSenderName) {
      return _joinLabelAndRule(
        context,
        label,
        (payoutCurrency == 'CNY' || payoutCurrency == 'THB')
            ? 'field_payee_currency_invalid_format_description_3'
            : 'field_payee_currency_invalid_format',
      );
    }

    if (isReceiverName && !isTwdChineseName) {
      return _joinLabelAndRule(
        context,
        label,
        payoutCurrency == 'THB'
            ? 'field_payee_currency_invalid_format_description_3'
            : 'field_payee_currency_invalid_format_description_4',
      );
    }

    if (fieldName == 'senderMobileNumber' || fieldName == 'receiverBankCode') {
      return _joinLabelAndRule(context, label, 'field_payee_currency_invalid');
    }

    if (fieldName == 'senderIdNumber') {
      return _joinLabelAndRule(
        context,
        label,
        payoutCurrency == 'CNY'
            ? 'field_payee_currency_invalid_id_card'
            : 'field_payee_currency_invalid_format_description_2',
      );
    }

    if (fieldName == 'receiverIdNumber' || fieldName == 'senderZipCode') {
      return _joinLabelAndRule(
          context, label, 'field_payee_currency_invalid_end');
    }

    if (fieldName == 'receiverZipCode' || fieldName == 'receiverMobileNumber') {
      return _joinLabelAndRule(
        context,
        label,
        'field_payee_currency_invalid_number_only',
      );
    }

    if (fieldName == 'receiverBankAccountNumber') {
      return _joinLabelAndRule(
        context,
        label,
        payoutCurrency == 'CNY'
            ? 'field_payee_currency_invalid_format_description_2'
            : 'field_payee_currency_invalid_number_only',
      );
    }

    if (fieldName == 'receiverBankBranchCode' ||
        fieldName == 'receiverBranchCode') {
      return _joinLabelAndRule(
        context,
        label,
        payoutCurrency == 'INR'
            ? 'field_payee_currency_invalid_format_description'
            : 'field_payee_currency_invalid_number_only',
      );
    }

    if (fieldName == 'senderCity') {
      return _joinLabelAndRule(
        context,
        label,
        payoutCurrency == 'USD'
            ? 'field_payee_currency_invalid_characters'
            : 'field_payee_currency_invalid_format',
      );
    }

    if (fieldName == 'receiverCity') {
      return _joinLabelAndRule(
        context,
        label,
        'field_payee_currency_invalid_characters',
      );
    }

    if (fieldName == 'senderAddress' ||
        fieldName == 'receiverAddress' ||
        fieldName == 'senderRegion') {
      return _joinLabelAndRule(
          context, label, 'field_payee_currency_invalid_format');
    }

    return MSXGlobalTransferStrings.tr(context, 'field_format_invalid')
        .replaceAll('{name}', label);
  }

  /// 判定 KYC / RFI 写操作接口返回值是否成功
  ///
  /// 注意：`MSXDioWrapper.responseWrapper` 在后端返回 `{"code": 0, "data": null}` 或 `{"code": 200, "data": null}` 时，
  /// 不抛异常而是直接返回 `null`；若后端返回非 0/200 错误码则会直接抛出 [MSXJCBizError]。
  /// 因此未抛异常且未显式返回 `false` / 错误 `code` 时均表示提交成功。
  static bool isBizWriteResponseSuccess(dynamic response) {
    if (response == false) return false;
    if (response is Map) {
      if (response['success'] == false) return false;
      final code = response['code'];
      if (code != null &&
          code != 0 &&
          code != 200 &&
          code != '0' &&
          code != '200') {
        return false;
      }
    }
    return true;
  }

  /// 解析提交接口抛出的异常提示语：
  /// - 若全局拦截器已通过 `MSXErrorFeedback.markHandled` 弹出过业务错误，或属于 401 登录态失效，返回 `null` 避免重复或用“网络异常”覆盖真实业务错误；
  /// - 若属于未处理的 [MSXJCBizError]（如 `code=11031` 必填字段校验错误），优先提取后端返回的 `msg` / `message`；
  /// - 其余真实网络异常返回 `network_anomaly`。
  static String? resolveSubmitErrorToast(
    BuildContext? context,
    Object error, {
    String fallbackKey = 'save_failed_retry',
  }) {
    if (MSXErrorFeedback.wasHandled(error)) {
      return null;
    }
    if (error is MSXJCBizError) {
      if (error.type == MSXJCErrorType.unauthorized) {
        return null;
      }
      final body = error.responseBody;
      if (body is Map) {
        final msg = body['msg']?.toString().trim() ?? '';
        if (msg.isNotEmpty) return msg;
        final msgInfo = body['msgInfo'];
        if (msgInfo is Map) {
          final tpl = msgInfo['template']?.toString().trim() ?? '';
          if (tpl.isNotEmpty) return tpl;
        }
      }
      if (error.message.trim().isNotEmpty) {
        return error.message.trim();
      }
      return MSXGlobalTransferStrings.tr(context, fallbackKey);
    }
    return MSXGlobalTransferStrings.tr(context, 'network_anomaly');
  }
}
