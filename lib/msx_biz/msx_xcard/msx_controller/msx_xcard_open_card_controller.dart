import 'dart:typed_data';
import 'package:get/get.dart';
import 'package:msx/msx_biz/msx_xcard/msx_data/msx_xcard_open_card_region_helper.dart';
import 'package:msx/msx_biz/msx_xcard/msx_data/msx_xcard_open_card_validators.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_repository/msx_global_transfer_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';

/// XCard B2C 开卡实名申请控制器
///
/// 严格对齐 Web 端 `src/view/xcard/open-card/index.jsx` 的状态流转、地区级联、S3 图片上传与 `v2/created` 提交契约。
class MSXXCardOpenCardController extends GetxController {
  final MSXXCardRepository repository;
  final MSXGlobalTransferRepository uploadRepository;

  late String cardNumber;
  late String email;

  /// 当前步骤：0 = 选择国籍（CountryStep），1 = 提交身份证明材料（DocumentStep）
  final RxInt step = 0.obs;
  final RxBool isLoadingNationalities = false.obs;
  final RxBool isLoadingRegions = false.obs;
  final RxBool isSubmitting = false.obs;
  final RxString uploadingKey = ''.obs;
  final RxSet<String> uploadingKeys = <String>{}.obs;
  final RxMap<String, Uint8List> localPhotoBytes = <String, Uint8List>{}.obs;
  final Map<String, int> _uploadSeq = <String, int>{};

  /// 可选国籍与居住国家列表
  final RxList<MSXXCardCountryOption> countries = <MSXXCardCountryOption>[].obs;
  final RxList<MSXXCardCountryOption> residenceCountries =
      <MSXXCardCountryOption>[].obs;
  final RxList<dynamic> rawTowns = <dynamic>[].obs;

  /// 表单核心字段（初始均为空，对齐 Web `INITIAL_FORM`）
  final RxString countryCode = ''.obs;
  final RxString residenceCountry = ''.obs;
  final RxString phoneRegion = ''.obs;
  final RxString documentType = ''.obs;
  final RxString gender = ''.obs;
  final RxString firstName = ''.obs;
  final RxString lastName = ''.obs;
  final RxString birthday = ''.obs;
  final RxString areaCode = ''.obs;
  final RxString mobile = ''.obs;
  final RxString street = ''.obs;
  final RxString city = ''.obs;
  final RxString stateName = ''.obs;
  final RxString zip = ''.obs;
  final RxString certificateNumber = ''.obs;
  final RxString issueDate = ''.obs;
  final RxString expiryDate = ''.obs;
  final RxBool expiryLongTerm = false.obs;
  final RxString longTermExpiryDate = ''.obs;
  final RxString poaIssueDate = ''.obs;

  /// 已上传图片的 S3 URL（front->obverse, back->reverse, face->holderPhoto, poa->poa）
  final RxMap<String, String> photoUrls = <String, String>{
    'front': '',
    'back': '',
    'face': '',
    'poa': '',
  }.obs;

  /// 字段错误字典（key -> 多语言词条 key）
  final RxMap<String, String> errors = <String, String>{}.obs;

  MSXXCardOpenCardController({
    String initialCardNumber = '',
    String initialEmail = '',
    MSXXCardRepository? repository,
    MSXGlobalTransferRepository? uploadRepository,
  })  : repository = repository ?? MSXXCardRepository(),
        uploadRepository = uploadRepository ?? MSXGlobalTransferRepository() {
    cardNumber = initialCardNumber.trim();
    email = initialEmail.trim();
  }

  /// 当前国籍是否命中红区规则（17 国红区需额外上传 POA 住址证明与签发日期）
  bool get isRedMarketCountry =>
      MSXXCardOpenCardRegionHelper.isRedMarket(countryCode.value);

  /// 手机区号可选国家列表（对齐 Web `areaCountries`：跟随国籍列表并过滤含有效国际区号的地区）
  List<MSXXCardCountryOption> get areaCountries => countries
      .where((item) => item.areaCode.isNotEmpty)
      .toList(growable: false);

  /// 当前居住国对应的一级州/省选项列表
  List<MSXXCardTownOption> get stateOptions =>
      MSXXCardOpenCardRegionHelper.statesForCountry(
        rawTowns,
        residenceCountry.value,
      );

  /// 当前选中州/省下属的二级城市选项列表
  List<MSXXCardTownOption> get cityOptions =>
      MSXXCardOpenCardRegionHelper.cityOptionsForState(
        stateOptions,
        stateName.value,
      );

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is Map) {
      final argCard = (args['cardNumber'] ?? '').toString().trim();
      final argEmail = (args['email'] ?? '').toString().trim();
      if (argCard.isNotEmpty) cardNumber = argCard;
      if (argEmail.isNotEmpty) email = argEmail;
    }
    loadInitialRegions();
  }

  /// 独立并发拉取国籍白名单与居住国省市树（对齐 Web `getXcardNationalityList` + `getXcardTownList`）：
  /// `nationality-list` 返回后立即解锁第一步国籍展示与点击，不被体量较大的 `region-options` 省市树阻塞。
  Future<void> loadInitialRegions() async {
    isLoadingNationalities.value = true;
    isLoadingRegions.value = true;

    final natTask = repository
        .getXcardNationalityList()
        .catchError((_) => const <dynamic>[])
        .then((natRes) {
      final allowedNat = <String>[];
      final rawList = (natRes is Map && natRes['data'] is List)
          ? natRes['data'] as List
          : (natRes is List ? natRes : const <dynamic>[]);
      for (final item in rawList) {
        if (item is String && item.trim().isNotEmpty) {
          allowedNat.add(item.trim().toUpperCase());
        } else if (item is Map && item['code'] != null) {
          allowedNat.add(item['code'].toString().trim().toUpperCase());
        }
      }
      countries.assignAll(
        MSXXCardOpenCardRegionHelper.buildCountryOptions(
          allowedIso2Codes: allowedNat.isEmpty ? null : allowedNat,
        ),
      );
    }).whenComplete(() {
      isLoadingNationalities.value = false;
    });

    final townTask = repository
        .getXcardTownList({
          if (cardNumber.isNotEmpty) 'cardNumber': cardNumber,
        })
        .catchError((_) => const <dynamic>[])
        .then((townRes) {
          if (townRes is List) {
            rawTowns.assignAll(townRes);
          } else if (townRes is Map && townRes['data'] is List) {
            rawTowns.assignAll(townRes['data'] as List);
          }
          final townCountryCodes =
              MSXXCardOpenCardRegionHelper.countryCodesInTowns(rawTowns);
          residenceCountries.assignAll(
            MSXXCardOpenCardRegionHelper.buildCountryOptions(
              allowedIso2Codes:
                  townCountryCodes.isEmpty ? null : townCountryCodes,
            ),
          );
        });

    try {
      await Future.wait<void>(<Future<void>>[natTask, townTask]);
    } finally {
      isLoadingNationalities.value = false;
      isLoadingRegions.value = false;
    }
  }

  /// 写入或清除指定字段错误码（空字符串或 null 均移除该字段错误）
  void _setOrClearError(String key, String? errKey) {
    if (errKey != null && errKey.isNotEmpty) {
      errors[key] = errKey;
    } else {
      errors.remove(key);
    }
  }

  /// 更新国籍并联动清理非香港籍的 HK_HKID 及非红区的 POA 字段（对齐 Web `CountrySelectSheet` 选择国籍回调）
  void setCountryCode(String code) {
    final normalized = code.trim().toUpperCase();
    countryCode.value = normalized;
    if (normalized != 'HK' && documentType.value == 'HK_HKID') {
      documentType.value = '';
      errors.remove('documentType');
    }
    if (!MSXXCardOpenCardRegionHelper.isRedMarket(normalized)) {
      _uploadSeq['poa'] = (_uploadSeq['poa'] ?? 0) + 1;
      uploadingKeys.remove('poa');
      uploadingKey.value = uploadingKeys.isEmpty ? '' : uploadingKeys.first;
      localPhotoBytes.remove('poa');
      poaIssueDate.value = '';
      photoUrls['poa'] = '';
      errors.remove('poa');
      errors.remove('poaIssueDate');
    }
  }

  /// 更新手机区号及对应地区码（对齐 Web `form.phoneRegion` + `form.areaCode` 并联动重验已填手机号）
  void setAreaCountry(MSXXCardCountryOption option) {
    if (option.areaCode.isEmpty) return;
    phoneRegion.value = option.code.trim().toUpperCase();
    areaCode.value = '+${option.areaCode}';
    if (mobile.value.trim().isNotEmpty) {
      _setOrClearError(
        'mobile',
        MSXXCardOpenCardValidators.mobileError(
          mobile.value,
          phoneRegion: phoneRegion.value,
        ),
      );
    } else {
      errors.remove('mobile');
    }
  }

  /// 更新居住国家/地区并重置下级州省与城市（对齐 Web `sheet === 'residence'` 选择逻辑）
  void setResidenceCountry(String code) {
    final normalized = code.trim().toUpperCase();
    _setOrClearError(
      'residenceCountry',
      RegExp(r'^[A-Za-z]{2}$').hasMatch(normalized)
          ? null
          : 'error_country_required',
    );
    if (normalized == residenceCountry.value) return;
    residenceCountry.value = normalized;
    stateName.value = '';
    city.value = '';
    errors.remove('stateName');
    errors.remove('city');
  }

  /// 更新州/省并按 Web `handleStateChange` 实时校验州省文本、在命中州省变更时清空已选城市
  void setStateName(String value, {bool fromPicker = true}) {
    final nextValue = MSXXCardOpenCardValidators.normalizeFieldValue(
      'stateName',
      fromPicker ? value.trim() : value,
    );
    final prevState = MSXXCardOpenCardRegionHelper.resolveTownState(
      stateOptions,
      stateName.value,
    );
    final nextState = MSXXCardOpenCardRegionHelper.resolveTownState(
      stateOptions,
      nextValue,
    );
    final prevCode = prevState?.code ?? '';
    final nextCode = nextState?.code ?? '';
    final shouldClearCity = prevCode != nextCode ||
        (fromPicker &&
            stateOptions.isNotEmpty &&
            stateName.value.trim().toLowerCase() !=
                nextValue.trim().toLowerCase());
    stateName.value = nextValue;
    _setOrClearError(
      'stateName',
      MSXXCardOpenCardValidators.asciiTextError(
        nextValue,
        fieldKey: 'stateName',
      ),
    );
    if (shouldClearCity) {
      city.value = '';
      errors.remove('city');
    }
  }

  /// 更新单个文本、下拉或日期字段并立即执行与 Web `updateField` 一致的实时校验
  void updateField(String field, String rawValue, {DateTime? now}) {
    if (field == 'stateName') {
      setStateName(rawValue, fromPicker: false);
      return;
    }
    final normalized =
        MSXXCardOpenCardValidators.normalizeFieldValue(field, rawValue);
    switch (field) {
      case 'firstName':
        firstName.value = normalized;
        _setOrClearError(
          'firstName',
          MSXXCardOpenCardValidators.englishNameError(
            normalized,
            fieldKey: 'firstName',
          ),
        );
        break;
      case 'lastName':
        lastName.value = normalized;
        _setOrClearError(
          'lastName',
          MSXXCardOpenCardValidators.englishNameError(
            normalized,
            fieldKey: 'lastName',
          ),
        );
        break;
      case 'gender':
        gender.value = normalized;
        _setOrClearError(
          'gender',
          normalized.trim().isEmpty ? 'error_gender_required' : null,
        );
        break;
      case 'birthday':
        birthday.value = normalized;
        _setOrClearError(
          'birthday',
          MSXXCardOpenCardValidators.birthdayError(normalized, now: now),
        );
        break;
      case 'areaCode':
        final trimmedArea = normalized.trim();
        areaCode.value = trimmedArea.isEmpty
            ? ''
            : (trimmedArea.startsWith('+') ? trimmedArea : '+$trimmedArea');
        final areaErr = MSXXCardOpenCardValidators.areaCodeError(
          areaCode.value,
        );
        if (areaErr != null) {
          errors['mobile'] = areaErr;
        } else if (mobile.value.trim().isNotEmpty) {
          _setOrClearError(
            'mobile',
            MSXXCardOpenCardValidators.mobileError(
              mobile.value,
              phoneRegion: phoneRegion.value,
            ),
          );
        } else {
          errors.remove('mobile');
        }
        break;
      case 'mobile':
        mobile.value = normalized;
        _setOrClearError(
          'mobile',
          MSXXCardOpenCardValidators.mobileError(
            normalized,
            phoneRegion: phoneRegion.value,
          ),
        );
        break;
      case 'street':
        street.value = normalized;
        _setOrClearError(
          'street',
          MSXXCardOpenCardValidators.streetError(normalized),
        );
        break;
      case 'city':
        city.value = normalized;
        _setOrClearError(
          'city',
          MSXXCardOpenCardValidators.asciiTextError(
            normalized,
            fieldKey: 'city',
          ),
        );
        break;
      case 'zip':
        zip.value = normalized;
        _setOrClearError(
          'zip',
          MSXXCardOpenCardValidators.zipError(normalized),
        );
        break;
      case 'documentType':
        documentType.value = normalized;
        _setOrClearError(
          'documentType',
          normalized.trim().isEmpty ? 'error_document_type_required' : null,
        );
        break;
      case 'certificateNumber':
        certificateNumber.value = normalized;
        _setOrClearError(
          'certificateNumber',
          MSXXCardOpenCardValidators.certificateNumberError(normalized),
        );
        break;
      case 'issueDate':
        issueDate.value = normalized;
        _setOrClearError(
          'issueDate',
          MSXXCardOpenCardValidators.issueDateError(
            normalized,
            expiryValue: resolveEffectiveExpiryDate(now: now),
            now: now,
          ),
        );
        break;
      case 'expiryDate':
        expiryDate.value = normalized;
        if (!expiryLongTerm.value) {
          _setOrClearError(
            'expiryDate',
            MSXXCardOpenCardValidators.expiryDateError(normalized, now: now),
          );
        }
        if (issueDate.value.trim().isNotEmpty ||
            errors.containsKey('issueDate')) {
          _setOrClearError(
            'issueDate',
            MSXXCardOpenCardValidators.issueDateError(
              issueDate.value,
              expiryValue: resolveEffectiveExpiryDate(now: now),
              now: now,
            ),
          );
        }
        break;
      case 'poaIssueDate':
        poaIssueDate.value = normalized;
        _setOrClearError(
          'poaIssueDate',
          MSXXCardOpenCardValidators.poaIssueDateError(normalized, now: now),
        );
        break;
    }
  }

  /// 解析当前生效的证件到期日（`YYYY-MM-DD`，对齐 Web `expiryLongTerm ? longTermExpiry || dayjs().add(30, 'year') : form.expiryDate`）
  String resolveEffectiveExpiryDate({DateTime? now}) {
    if (expiryLongTerm.value) {
      final cached = longTermExpiryDate.value.trim();
      if (cached.isNotEmpty) return cached;
      return MSXXCardOpenCardValidators.computeLongTermExpiryDate(now: now);
    }
    return expiryDate.value.trim();
  }

  /// 切换证件到期时间“长期”勾选态（对齐 Web `handleExpiryLongTermChange`：勾选时顺延 30 年并清空到期日报错，取消勾选时恢复原所选到期日及校验）
  void setExpiryLongTerm(bool checked, {DateTime? now}) {
    if (checked && longTermExpiryDate.value.trim().isEmpty) {
      longTermExpiryDate.value =
          MSXXCardOpenCardValidators.computeLongTermExpiryDate(now: now);
    }
    expiryLongTerm.value = checked;
    final effectiveExpiry = resolveEffectiveExpiryDate(now: now);

    if (checked) {
      errors.remove('expiryDate');
    } else {
      _setOrClearError(
        'expiryDate',
        MSXXCardOpenCardValidators.expiryDateError(
          expiryDate.value,
          now: now,
        ),
      );
    }

    if (issueDate.value.trim().isNotEmpty) {
      _setOrClearError(
        'issueDate',
        MSXXCardOpenCardValidators.issueDateError(
          issueDate.value,
          expiryValue: effectiveExpiry,
          now: now,
        ),
      );
    }
  }

  /// 上传证件或住址证明图片至 S3 并记录返回 URL：
  /// 1. 严格对齐 Web 端 `isJpgOrPng` 仅允许 JPG/PNG 且单张图片不超过 2MB；
  /// 2. 继续复用全球速汇 `uploadRepository.uploadXCardFile`（`POST /ex/user/file/upload`，`type=XCARD`）。
  Future<String?> uploadPhoto({
    required String key,
    required Uint8List bytes,
    required String fileName,
    String? mimeType,
  }) async {
    final seq = (_uploadSeq[key] ?? 0) + 1;
    _uploadSeq[key] = seq;
    localPhotoBytes[key] = bytes;
    uploadingKeys.add(key);
    uploadingKey.value = key;
    errors.remove(key);
    try {
      final normalized =
          MSXXCardOpenCardValidators.validateAndNormalizeOpenCardImage(
        bytes: bytes,
        fileName: fileName,
        mimeType: mimeType,
      );
      final url = await uploadRepository.uploadXCardFile(
        bytes: bytes,
        fileName: normalized.fileName,
        mimeType: normalized.contentType,
      );
      if (_uploadSeq[key] != seq) return null;
      if (url.isEmpty) {
        localPhotoBytes.remove(key);
        photoUrls[key] = '';
        return '';
      }
      photoUrls[key] = url;
      errors.remove(key);
      return url;
    } catch (_) {
      if (_uploadSeq[key] == seq) {
        localPhotoBytes.remove(key);
        photoUrls[key] = '';
      }
      rethrow;
    } finally {
      if (_uploadSeq[key] == seq) {
        uploadingKeys.remove(key);
        uploadingKey.value = uploadingKeys.isEmpty ? '' : uploadingKeys.first;
      }
    }
  }

  /// 删除已上传或正在上传的指定槽位图片（递增槽位序号防止历史在途回调回写）
  void deletePhoto(String key) {
    _uploadSeq[key] = (_uploadSeq[key] ?? 0) + 1;
    uploadingKeys.remove(key);
    uploadingKey.value = uploadingKeys.isEmpty ? '' : uploadingKeys.first;
    localPhotoBytes.remove(key);
    photoUrls[key] = '';
    errors.remove(key);
  }

  /// 执行全量表单校验（对齐 Web `handleSubmit` 校验矩阵与页面自上而下展示顺序）
  bool validateForm({DateTime? now}) {
    final nextErrors = <String, String>{};
    void putIfErr(String key, String? errKey) {
      if (errKey != null && errKey.isNotEmpty) {
        nextErrors[key] = errKey;
      }
    }

    putIfErr(
      'lastName',
      MSXXCardOpenCardValidators.englishNameError(
        lastName.value,
        fieldKey: 'lastName',
      ),
    );
    putIfErr(
      'firstName',
      MSXXCardOpenCardValidators.englishNameError(
        firstName.value,
        fieldKey: 'firstName',
      ),
    );
    if (gender.value.trim().isEmpty) {
      nextErrors['gender'] = 'error_gender_required';
    }
    putIfErr(
      'birthday',
      MSXXCardOpenCardValidators.birthdayError(birthday.value, now: now),
    );

    final areaErr = MSXXCardOpenCardValidators.areaCodeError(areaCode.value);
    if (areaErr != null) {
      nextErrors['mobile'] = areaErr;
    } else if (mobile.value.trim().isNotEmpty &&
        !RegExp(r'^[A-Za-z]{2}$').hasMatch(phoneRegion.value.trim())) {
      nextErrors['mobile'] = 'error_mobile_format';
    } else {
      putIfErr(
        'mobile',
        MSXXCardOpenCardValidators.mobileError(
          mobile.value,
          phoneRegion: phoneRegion.value,
        ),
      );
    }

    if (!RegExp(r'^[A-Za-z]{2}$').hasMatch(residenceCountry.value)) {
      nextErrors['residenceCountry'] = 'error_country_required';
    }
    putIfErr(
      'stateName',
      MSXXCardOpenCardValidators.asciiTextError(
        stateName.value,
        fieldKey: 'stateName',
      ),
    );
    putIfErr(
      'city',
      MSXXCardOpenCardValidators.asciiTextError(
        city.value,
        fieldKey: 'city',
      ),
    );
    putIfErr(
      'street',
      MSXXCardOpenCardValidators.streetError(street.value),
    );
    putIfErr('zip', MSXXCardOpenCardValidators.zipError(zip.value));

    if (isRedMarketCountry) {
      if ((photoUrls['poa'] ?? '').isEmpty) {
        nextErrors['poa'] = 'error_poa_required';
      }
      putIfErr(
        'poaIssueDate',
        MSXXCardOpenCardValidators.poaIssueDateError(
          poaIssueDate.value,
          now: now,
        ),
      );
    }

    if (documentType.value.trim().isEmpty) {
      nextErrors['documentType'] = 'error_document_type_required';
    }
    putIfErr(
      'certificateNumber',
      MSXXCardOpenCardValidators.certificateNumberError(
        certificateNumber.value,
      ),
    );
    final effectiveExpiry = resolveEffectiveExpiryDate(now: now);
    putIfErr(
      'issueDate',
      MSXXCardOpenCardValidators.issueDateError(
        issueDate.value,
        expiryValue: effectiveExpiry,
        now: now,
      ),
    );
    if (!expiryLongTerm.value) {
      putIfErr(
        'expiryDate',
        MSXXCardOpenCardValidators.expiryDateError(expiryDate.value, now: now),
      );
    }
    if ((photoUrls['front'] ?? '').isEmpty) {
      nextErrors['front'] = 'error_photo_front';
    }
    if ((photoUrls['back'] ?? '').isEmpty) {
      nextErrors['back'] = 'error_photo_back';
    }
    if ((photoUrls['face'] ?? '').isEmpty) {
      nextErrors['face'] = 'error_photo_face';
    }

    errors.assignAll(nextErrors);
    return nextErrors.isEmpty;
  }

  /// 构建 `POST /api/xcard/card/v2/created` 请求体（严格对齐 Web `buildCreatedPayload`，无独立“长期”布尔字段，复用 `idNoExpiryDate` 提交顺延 30 年日期）
  Map<String, dynamic> buildCreatedPayload({
    String? overrideEmail,
    DateTime? now,
  }) {
    final normalizedArea = areaCode.value.trim().isEmpty
        ? ''
        : (areaCode.value.trim().startsWith('+')
            ? areaCode.value.trim()
            : '+${areaCode.value.trim()}');
    final payload = <String, dynamic>{
      'cardNumber': cardNumber,
      'certificateNumber': certificateNumber.value.trim(),
      'obverse': photoUrls['front'] ?? '',
      'reverse': photoUrls['back'] ?? '',
      'holderPhoto': photoUrls['face'] ?? '',
      'idType': documentType.value.trim(),
      'nationality': countryCode.value.trim(),
      'issueDate': issueDate.value.trim(),
      'idNoExpiryDate': resolveEffectiveExpiryDate(now: now),
      'firstName': firstName.value.trim(),
      'lastName': lastName.value.trim(),
      'gender': gender.value.trim(),
      'birthday': birthday.value.trim(),
      'areaCode': normalizedArea,
      'mobile': mobile.value.trim(),
      'street': street.value.trim(),
      'city': city.value.trim(),
      'state': stateName.value.trim(),
      'zip': zip.value.trim(),
      'country': residenceCountry.value.trim(),
    };
    if (isRedMarketCountry) {
      payload['poa'] = photoUrls['poa'] ?? '';
      payload['poaIssueDate'] = poaIssueDate.value.trim();
    }
    final targetEmail = (overrideEmail ?? email).trim();
    if (targetEmail.isNotEmpty) {
      payload['email'] = targetEmail;
    }
    return payload;
  }

  /// 提交开卡实名申请并返回动作结果
  Future<MSXXCardActionResult> submitHolder({
    DateTime? now,
    String? overrideEmail,
  }) async {
    if (isSubmitting.value ||
        uploadingKey.value.isNotEmpty ||
        uploadingKeys.isNotEmpty) {
      return const MSXXCardActionResult.failure(
        errorMessage: 'submitting',
      );
    }
    if (cardNumber.trim().isEmpty) {
      return const MSXXCardActionResult.failure(
        errorMessage: 'error_card_number_missing',
      );
    }
    if (!validateForm(now: now)) {
      return MSXXCardActionResult.failure(
        errorMessage: errors.values.first,
      );
    }

    isSubmitting.value = true;
    try {
      final res = await repository.xcardCardV2Created(
        buildCreatedPayload(overrideEmail: overrideEmail, now: now),
      );
      if (res is Map && res.containsKey('code') && res['code'] != 0) {
        return MSXXCardActionResult.failure(
          errorCode: res['code']?.toString(),
          errorMessage: res['msg']?.toString(),
        );
      }
      return MSXXCardActionResult.success(data: res);
    } catch (e) {
      return MSXXCardRepository.mapActionException(e);
    } finally {
      isSubmitting.value = false;
    }
  }
}
