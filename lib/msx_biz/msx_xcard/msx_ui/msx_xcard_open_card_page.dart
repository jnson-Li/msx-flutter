import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:image_picker/image_picker.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_open_card_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_data/msx_xcard_open_card_region_helper.dart';
import 'package:msx/msx_biz/msx_xcard/msx_data/msx_xcard_open_card_strings.dart';
import 'package:msx/msx_biz/msx_xcard/msx_data/msx_xcard_open_card_validators.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_kyc_options_data.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_repository/msx_global_transfer_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_widget/msx_kyc_step_widgets.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_country_select_sheet.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_identity_verify_sheet.dart';
import 'package:msx/msx_common/msx_common_export.dart';

/// 选择的照片字节与文件名封装模型
class MSXXCardPickedPhoto {
  final Uint8List bytes;
  final String fileName;
  final String? mimeType;

  const MSXXCardPickedPhoto({
    required this.bytes,
    required this.fileName,
    this.mimeType,
  });
}

/// 照片选择回调签名（支持在 Widget 单测中注入模拟图片字节与文件名）
typedef MSXXCardPhotoPickCallback = Future<MSXXCardPickedPhoto?> Function(
  String slotKey,
);

/// XCard B2C 开卡实名申请分步表单页（严格对齐设计稿 `选择国家或地区 · APP.png`、`提交身份证明材料 · APP.png` 与 Web `open-card/index.jsx`）
class MSXXCardOpenCardPage extends StatefulWidget {
  static const String routePath = '/xcard/open-card';
  static const String resultRoutePath = '/xcard/open-card/result';
  final String? initialCardNumber;
  final String? initialEmail;
  final MSXXCardOpenCardController? controller;
  final ImagePicker? imagePicker;
  final MSXXCardPhotoPickCallback? onPickPhoto;
  final void Function(String cardNumber)? onSubmittedSuccess;

  const MSXXCardOpenCardPage({
    super.key,
    this.initialCardNumber,
    this.initialEmail,
    this.controller,
    this.imagePicker,
    this.onPickPhoto,
    this.onSubmittedSuccess,
  });

  @override
  State<MSXXCardOpenCardPage> createState() => _MSXXCardOpenCardPageState();
}

class _MSXXCardOpenCardPageState extends State<MSXXCardOpenCardPage> {
  late final MSXXCardOpenCardController _controller;
  late final bool _ownsController;
  late final ImagePicker _picker;
  final ScrollController _scrollController = ScrollController();
  final Map<String, TextEditingController> _textControllers =
      <String, TextEditingController>{};
  final Map<String, FocusNode> _focusNodes = <String, FocusNode>{};
  final Map<String, File> _localPhotoFiles = <String, File>{};

  @override
  void initState() {
    super.initState();
    _picker = widget.imagePicker ?? ImagePicker();
    if (widget.controller != null) {
      _controller = widget.controller!;
      _ownsController = false;
    } else if (Get.isRegistered<MSXXCardOpenCardController>()) {
      _controller = Get.find<MSXXCardOpenCardController>();
      _ownsController = false;
    } else {
      _controller = Get.put(
        MSXXCardOpenCardController(
          initialCardNumber: widget.initialCardNumber ?? '',
          initialEmail: widget.initialEmail ?? '',
        ),
      );
      _ownsController = true;
    }
    if ((widget.initialCardNumber ?? '').trim().isNotEmpty &&
        _controller.cardNumber.isEmpty) {
      _controller.cardNumber = widget.initialCardNumber!.trim();
    }
    if ((widget.initialEmail ?? '').trim().isNotEmpty &&
        _controller.email.isEmpty) {
      _controller.email = widget.initialEmail!.trim();
    }
    if (_controller.countries.isEmpty &&
        !_controller.isLoadingNationalities.value &&
        !_controller.isLoadingRegions.value) {
      _controller.loadInitialRegions();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    for (final node in _focusNodes.values) {
      node.dispose();
    }
    _focusNodes.clear();
    for (final ctrl in _textControllers.values) {
      ctrl.dispose();
    }
    _textControllers.clear();
    if (_ownsController && Get.isRegistered<MSXXCardOpenCardController>()) {
      Get.delete<MSXXCardOpenCardController>();
    }
    super.dispose();
  }

  /// 获取指定输入框绑定的持久化 FocusNode
  FocusNode _focusNodeFor(String key) {
    return _focusNodes.putIfAbsent(key, FocusNode.new);
  }

  /// 获取并同步指定字段的 TextEditingController：仅在输入框未持有焦点时同步外部值，避免编辑或滚动期间覆写光标触发自动滚回
  TextEditingController _syncTextController(String key, String currentValue) {
    final ctrl = _textControllers.putIfAbsent(
      key,
      () => TextEditingController(text: currentValue),
    );
    final hasFocus = _focusNodes[key]?.hasFocus ?? false;
    if (!hasFocus && ctrl.text != currentValue) {
      ctrl.value = ctrl.value.copyWith(
        text: currentValue,
        selection: TextSelection.collapsed(offset: currentValue.length),
      );
    }
    return ctrl;
  }

  /// 呼出性别下拉选择弹窗（对齐全球速汇添加付款人/收款人的 MSXKYCOptionsData.showKycSelectModal）
  Future<void> _showGenderPicker(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final current = _controller.gender.value.trim();
    final res = await MSXKYCOptionsData.showKycSelectModal<String>(
      context: context,
      title: MSXXCardOpenCardStrings.tr(context, 'gender_placeholder'),
      options: <KycSelectOption<String>>[
        KycSelectOption<String>(
          value: 'M',
          label: MSXXCardOpenCardStrings.tr(context, 'gender_male'),
        ),
        KycSelectOption<String>(
          value: 'F',
          label: MSXXCardOpenCardStrings.tr(context, 'gender_female'),
        ),
      ],
      selectedValue: current.isNotEmpty ? current : null,
    );
    if (res != null && mounted) {
      _controller.updateField('gender', res);
    }
  }

  /// 读取指定日期字段当前的 YYYY-MM-DD 字符串值
  String _getDateFieldValue(String fieldKey) {
    switch (fieldKey) {
      case 'birthday':
        return _controller.birthday.value.trim();
      case 'poaIssueDate':
        return _controller.poaIssueDate.value.trim();
      case 'issueDate':
        return _controller.issueDate.value.trim();
      case 'expiryDate':
        return _controller.expiryDate.value.trim();
      default:
        return '';
    }
  }

  /// 呼出日期选择器（对齐全球速汇添加付款人/收款人的 _showDatePickerForField，支持回显已有 YYYY-MM-DD 日期）
  Future<void> _showDatePickerForField(
    BuildContext context,
    String fieldKey,
  ) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final now = DateTime.now();
    final isBirth = fieldKey == 'birthday';
    final isExpiry = fieldKey == 'expiryDate';
    final firstDate = isBirth
        ? DateTime(1900, 1, 1)
        : (isExpiry ? now : DateTime(1950, 1, 1));
    final lastDate = isExpiry ? DateTime(2099, 12, 31) : now;

    DateTime initialDate = isBirth
        ? DateTime(1990, 1, 1)
        : (isExpiry ? DateTime(now.year + 5, now.month, now.day) : now);
    final existing = DateTime.tryParse(_getDateFieldValue(fieldKey));
    if (existing != null &&
        !existing.isBefore(firstDate) &&
        !existing.isAfter(lastDate)) {
      initialDate = existing;
    }

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (picked != null && mounted) {
      final y = picked.year.toString().padLeft(4, '0');
      final m = picked.month.toString().padLeft(2, '0');
      final d = picked.day.toString().padLeft(2, '0');
      _controller.updateField(fieldKey, '$y-$m-$d');
    }
  }

  /// 呼出州/省下拉选择弹窗（对齐全球速汇收款人州/省与城市级联选择）
  Future<void> _showStatePicker(BuildContext context) async {
    final states = _controller.stateOptions;
    if (states.isEmpty) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final options = states
        .map(
          (item) => KycSelectOption<String>(
            value: item.name,
            label: item.name,
            subLabel: item.code,
          ),
        )
        .toList();
    final res = await MSXKYCOptionsData.showKycSelectModal<String>(
      context: context,
      title: MSXXCardOpenCardStrings.tr(context, 'state_province'),
      options: options,
      selectedValue: _controller.stateName.value.trim(),
      enableSearch: options.length > 8,
    );
    if (res != null && mounted) {
      _controller.setStateName(res);
    }
  }

  /// 呼出城市下拉选择弹窗（对齐全球速汇收款人州/省与城市级联选择）
  Future<void> _showCityPicker(BuildContext context) async {
    final cities = _controller.cityOptions;
    if (cities.isEmpty) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final options = cities
        .map(
          (item) => KycSelectOption<String>(
            value: item.name,
            label: item.name,
            subLabel: item.code,
          ),
        )
        .toList();
    final res = await MSXKYCOptionsData.showKycSelectModal<String>(
      context: context,
      title: MSXXCardOpenCardStrings.tr(context, 'city'),
      options: options,
      selectedValue: _controller.city.value.trim(),
      enableSearch: options.length > 8,
    );
    if (res != null && mounted) {
      _controller.updateField('city', res);
    }
  }

  /// 根据证件类型枚举码返回多语言词条 key
  String _docTypeLabelKey(String docType) {
    switch (docType) {
      case 'ID_CARD':
        return 'id_card';
      case 'HK_HKID':
        return 'hk_hkid';
      case 'PASSPORT':
      default:
        return 'passport';
    }
  }

  /// 选取并上传照片（对齐全球速汇添加付款人/收款人的拍照与相册选择弹窗、上传 loading 及预览体验）
  Future<void> _handlePickAndUploadPhoto(String slotKey) async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (_controller.uploadingKeys.contains(slotKey)) return;

    Uint8List? pickedBytes;
    String? pickedFileName;
    String? pickedMimeType;

    if (widget.onPickPhoto != null) {
      final picked = await widget.onPickPhoto!(slotKey);
      if (picked == null || !mounted) return;
      pickedBytes = picked.bytes;
      pickedFileName = picked.fileName;
      pickedMimeType = picked.mimeType;
    } else {
      // 弹出与全球速汇添加付款人/收款人一致的底部操作表供用户选择拍照或从相册选择
      final source = await showModalBottomSheet<ImageSource>(
        context: context,
        backgroundColor: context.cvColors().bgFirst,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        builder: (ctx) {
          return SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.camera_alt),
                  title: Text(MSXGlobalTransferStrings.tr(ctx, 'take_photo')),
                  onTap: () => Navigator.of(ctx).pop(ImageSource.camera),
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library),
                  title: Text(
                    MSXGlobalTransferStrings.tr(ctx, 'choose_from_gallery'),
                  ),
                  onTap: () => Navigator.of(ctx).pop(ImageSource.gallery),
                ),
                ListTile(
                  leading: const Icon(Icons.close),
                  title: Text(MSXGlobalTransferStrings.tr(ctx, 'cancel')),
                  onTap: () => Navigator.of(ctx).pop(null),
                ),
              ],
            ),
          );
        },
      );
      if (source == null || !mounted) return;

      final XFile? file = await _picker.pickImage(
        source: source,
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 75,
      );
      if (file == null || !mounted) return;

      if (file.path.isNotEmpty) {
        final diskFile = File(file.path);
        if (diskFile.existsSync()) {
          setState(() {
            _localPhotoFiles[slotKey] = diskFile;
          });
        }
      }
      pickedBytes = await file.readAsBytes();
      pickedFileName = file.name;
      pickedMimeType = file.mimeType;
    }

    if (pickedBytes.length > MSXXCardOpenCardValidators.maxOpenCardImageBytes) {
      final compressed = await _tryDownscaleImageUnder2Mb(
        pickedBytes,
        fileName: pickedFileName,
      );
      if (!mounted) return;
      if (compressed != null) {
        pickedBytes = compressed.bytes;
        pickedFileName = compressed.fileName;
        pickedMimeType = compressed.mimeType;
      }
    }

    try {
      final url = await _controller.uploadPhoto(
        key: slotKey,
        bytes: pickedBytes,
        fileName: pickedFileName,
        mimeType: pickedMimeType,
      );
      if (!mounted || url == null) return;
      if (url.isNotEmpty) {
        XCMToast.message(
          MSXGlobalTransferStrings.tr(context, 'upload_success'),
        );
      } else {
        setState(() {
          _localPhotoFiles.remove(slotKey);
        });
        XCMToast.message(
          MSXXCardOpenCardStrings.tr(context, 'upload_failed_retry'),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _localPhotoFiles.remove(slotKey);
        });
        if (!MSXGlobalTransferRepository.isUnauthorizedUploadError(e)) {
          XCMToast.message(
            MSXXCardOpenCardStrings.resolveUploadErrorToast(context, e),
          );
        }
      }
    }
  }

  /// 对齐 Web `imageCompression(maxSizeMB: 2)`：对仍超过 2MB 的 JPG/PNG 原图按阶梯缩比解码降采样至 2MB 以内
  Future<MSXXCardPickedPhoto?> _tryDownscaleImageUnder2Mb(
    Uint8List rawBytes, {
    required String fileName,
  }) async {
    final isPngMagic = rawBytes.length >= 4 &&
        rawBytes[0] == 0x89 &&
        rawBytes[1] == 0x50 &&
        rawBytes[2] == 0x4E &&
        rawBytes[3] == 0x47;
    final isJpegMagic = rawBytes.length >= 3 &&
        rawBytes[0] == 0xFF &&
        rawBytes[1] == 0xD8 &&
        rawBytes[2] == 0xFF;
    if (!isPngMagic && !isJpegMagic) return null;

    final dotIdx = fileName.lastIndexOf('.');
    final stem = dotIdx > 0 ? fileName.substring(0, dotIdx) : 'compressed';
    for (final targetWidth in const <int>[1280, 960, 720, 540]) {
      ui.Codec? codec;
      ui.Image? frameImage;
      try {
        codec = await ui.instantiateImageCodec(
          rawBytes,
          targetWidth: targetWidth,
        );
        final frame = await codec.getNextFrame();
        frameImage = frame.image;
        final data =
            await frameImage.toByteData(format: ui.ImageByteFormat.png);
        if (data != null &&
            data.lengthInBytes > 0 &&
            data.lengthInBytes <=
                MSXXCardOpenCardValidators.maxOpenCardImageBytes) {
          return MSXXCardPickedPhoto(
            bytes: data.buffer.asUint8List(),
            fileName: '$stem.png',
            mimeType: 'image/png',
          );
        }
      } catch (_) {
        return null;
      } finally {
        frameImage?.dispose();
        codec?.dispose();
      }
    }
    return null;
  }

  /// 删除已上传或正在上传的照片（对齐全球速汇右上角删除重传行为）
  void _handleDeletePhoto(String slotKey) {
    setState(() {
      _localPhotoFiles.remove(slotKey);
    });
    _controller.deletePhoto(slotKey);
  }

  /// 处理「确认提交」点击并在成功后跳转至审核结果页
  Future<void> _handleSubmit() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final result = await _controller.submitHolder();
    if (!mounted) return;
    if (result.isSuccess) {
      if (widget.onSubmittedSuccess != null) {
        widget.onSubmittedSuccess!(_controller.cardNumber);
      } else if (GoRouter.maybeOf(context) != null) {
        context.pushReplacement(
          MSXXCardOpenCardPage.resultRoutePath,
          extra: {'cardNumber': _controller.cardNumber},
        );
      } else {
        Get.offNamed(
          MSXXCardOpenCardPage.resultRoutePath,
          arguments: {'cardNumber': _controller.cardNumber},
        );
      }
      return;
    }
    final errMsgOrKey = result.errorMessage ?? 'submit_failed_retry';
    final localized = MSXXCardOpenCardStrings.tr(context, errMsgOrKey);
    XCMToast.message(localized);
  }

  /// 构建带前置红色星号的必填项标签（对齐 `提交身份证明材料 · APP.png`）
  Widget _buildRequiredLabel(BuildContext context, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          '* ',
          style: TextStyle(
            color: Color(0xFFEF4444),
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        Flexible(
          child: Text(
            text,
            style: context.font14().copyWith(
                  color: context.cvColors().textFirst,
                  fontWeight: FontWeight.w400,
                ),
          ),
        ),
      ],
    );
  }

  /// 构建第一步：选择国籍与开卡资格说明（对齐 `选择国家或地区 · APP.png`，底部「继续」按钮固定在屏幕底部）
  Widget _buildCountryStep(BuildContext context, bool isDark, bool isZh) {
    final borderColor =
        isDark ? const Color(0xFF333741) : const Color(0xFFEAECF0);
    final cardBg = isDark ? const Color(0xFF1F242F) : const Color(0xFFF2F4F6);
    final isNationalityLoading = _controller.isLoadingNationalities.value;

    final natOpt = isNationalityLoading
        ? null
        : MSXXCardOpenCardRegionHelper.findCountryByCode(
            _controller.countryCode.value,
          );

    // 第一步可滚动主体：顶部说明文案 + 国籍选择框 + 分割线 + 开卡资格说明
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          MSXXCardOpenCardStrings.tr(context, 'step1_subtitle'),
          style: context.font14().copyWith(
                color: context.cvColors().textFirst,
                height: 1.5,
              ),
        ),
        const SizedBox(height: 24),
        // 国籍选择项（第一步标签无星号；接口未返回前展示 loading 并禁止点击）
        _buildSelectRow(
          context: context,
          rowKey: const Key('xcard_open_card_nationality_selector'),
          label: MSXXCardOpenCardStrings.tr(context, 'nationality'),
          requiredField: false,
          isLoading: isNationalityLoading,
          leadingEmoji: natOpt?.flagEmoji,
          valueText: natOpt?.displayName(isZh: isZh) ?? '',
          placeholderText:
              MSXXCardOpenCardStrings.tr(context, 'please_select_nationality'),
          cardBg: cardBg,
          onTap: isNationalityLoading
              ? null
              : () async {
                  final selected = await showXCardCountrySelectSheet(
                    context,
                    title: MSXXCardOpenCardStrings.tr(
                      context,
                      'select_nationality',
                    ),
                    options: _controller.countries,
                    initialCode: _controller.countryCode.value,
                  );
                  if (selected != null) {
                    _controller.setCountryCode(selected.code);
                  }
                },
        ),
        const SizedBox(height: 24),
        Container(height: 1, color: borderColor),
        const SizedBox(height: 24),
        // 开卡资格说明区块
        Text(
          MSXXCardOpenCardStrings.tr(context, 'title_eligibility'),
          style: context.font16().copyWith(
                color: context.cvColors().textFirst,
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 16),
        Text(
          MSXXCardOpenCardStrings.tr(context, 'eligibility_1'),
          style: context.font14().copyWith(
                color: context.cvColors().textSecond,
                height: 1.55,
              ),
        ),
        const SizedBox(height: 12),
        Text(
          MSXXCardOpenCardStrings.tr(context, 'eligibility_2'),
          style: context.font14().copyWith(
                color: context.cvColors().textSecond,
                height: 1.55,
              ),
        ),
        const SizedBox(height: 8),
        Text(
          MSXXCardOpenCardStrings.tr(context, 'eligibility_hk_permanent'),
          style: context.font14().copyWith(
                color: context.cvColors().textSecond,
                height: 1.55,
              ),
        ),
        Text(
          MSXXCardOpenCardStrings.tr(context, 'eligibility_hk_non_permanent'),
          style: context.font14().copyWith(
                color: context.cvColors().textSecond,
                height: 1.55,
              ),
        ),
        Text(
          MSXXCardOpenCardStrings.tr(context, 'eligibility_permit'),
          style: context.font14().copyWith(
                color: context.cvColors().textSecond,
                height: 1.55,
              ),
        ),
        Text(
          MSXXCardOpenCardStrings.tr(context, 'eligibility_other'),
          style: context.font14().copyWith(
                color: context.cvColors().textSecond,
                height: 1.55,
              ),
        ),
        const SizedBox(height: 12),
        Text(
          MSXXCardOpenCardStrings.tr(context, 'eligibility_3'),
          style: context.font14().copyWith(
                color: context.cvColors().textSecond,
                height: 1.55,
              ),
        ),
      ],
    );
  }

  /// 构建第一步底部常驻固定的全圆角「继续」按钮栏（国籍接口未返回或未选择前禁用点击）
  Widget _buildCountryStepBottomBar(BuildContext context, bool isDark) {
    final canContinue = !_controller.isLoadingNationalities.value &&
        _controller.countryCode.value.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: SizedBox(
        width: double.infinity,
        height: 48,
        child: ElevatedButton(
          key: const Key('xcard_open_card_next_step_btn'),
          onPressed: canContinue
              ? () {
                  FocusManager.instance.primaryFocus?.unfocus();
                  _controller.step.value = 1;
                  if (_scrollController.hasClients) {
                    _scrollController.jumpTo(0);
                  }
                }
              : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: isDark ? Colors.white : const Color(0xFF101828),
            foregroundColor: isDark ? const Color(0xFF101828) : Colors.white,
            disabledBackgroundColor:
                isDark ? const Color(0xFF1F242F) : const Color(0xFFD0D5DD),
            disabledForegroundColor:
                isDark ? const Color(0xFF667085) : Colors.white,
            elevation: 0,
            shape: const StadiumBorder(),
          ),
          child: Text(
            MSXXCardOpenCardStrings.tr(context, 'next_step'),
            style: context.font15().copyWith(
                  color: canContinue
                      ? (isDark ? const Color(0xFF101828) : Colors.white)
                      : (isDark ? const Color(0xFF667085) : Colors.white),
                  fontWeight: FontWeight.w500,
                ),
          ),
        ),
      ),
    );
  }

  /// 构建第二步：基础信息、账单地址与身份证明材料三段式表单（对齐 `提交身份证明材料 · APP.png`）
  Widget _buildDocumentStep(BuildContext context, bool isDark, bool isZh) {
    final borderColor =
        isDark ? const Color(0xFF333741) : const Color(0xFFEAECF0);
    final cardBg = isDark ? const Color(0xFF1F242F) : const Color(0xFFF2F4F6);
    final resOpt = MSXXCardOpenCardRegionHelper.findCountryByCode(
      _controller.residenceCountry.value,
    );

    // 第二步主体：基础信息分组 + 账单地址分组 + 身份证明材料分组 + 底部确认提交胶囊按钮
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. 基础信息分组
        Text(
          MSXXCardOpenCardStrings.tr(context, 'section_basic'),
          style: context.font16().copyWith(
                color: context.cvColors().textFirst,
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 16),
        _buildTextField(
          context: context,
          fieldKey: 'lastName',
          label: MSXXCardOpenCardStrings.tr(context, 'last_name'),
          placeholder:
              MSXXCardOpenCardStrings.tr(context, 'last_name_placeholder'),
          initialValue: _controller.lastName.value,
          cardBg: cardBg,
        ),
        const SizedBox(height: 16),
        _buildTextField(
          context: context,
          fieldKey: 'firstName',
          label: MSXXCardOpenCardStrings.tr(context, 'first_name'),
          placeholder:
              MSXXCardOpenCardStrings.tr(context, 'first_name_placeholder'),
          initialValue: _controller.firstName.value,
          cardBg: cardBg,
        ),
        const SizedBox(height: 16),
        _buildSelectRow(
          context: context,
          rowKey: const Key('xcard_open_card_gender_selector'),
          label: MSXXCardOpenCardStrings.tr(context, 'gender_label'),
          valueText: _controller.gender.value == 'F'
              ? MSXXCardOpenCardStrings.tr(context, 'gender_female')
              : (_controller.gender.value == 'M'
                  ? MSXXCardOpenCardStrings.tr(context, 'gender_male')
                  : ''),
          placeholderText:
              MSXXCardOpenCardStrings.tr(context, 'gender_placeholder'),
          errorKey: _controller.errors['gender'],
          cardBg: cardBg,
          onTap: () => _showGenderPicker(context),
        ),
        const SizedBox(height: 16),
        _buildSelectRow(
          context: context,
          rowKey: const Key('xcard_open_card_birthday_selector'),
          label: MSXXCardOpenCardStrings.tr(context, 'birthday'),
          valueText: _controller.birthday.value,
          placeholderText:
              MSXXCardOpenCardStrings.tr(context, 'birthday_placeholder'),
          errorKey: _controller.errors['birthday'],
          cardBg: cardBg,
          onTap: () => _showDatePickerForField(context, 'birthday'),
        ),
        const SizedBox(height: 16),
        _buildRequiredLabel(
          context,
          MSXXCardOpenCardStrings.tr(context, 'mobile'),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            InkWell(
              key: const Key('xcard_open_card_area_code_selector'),
              borderRadius: BorderRadius.circular(8),
              onTap: () async {
                FocusManager.instance.primaryFocus?.unfocus();
                final selected = await showXCardCountrySelectSheet(
                  context,
                  title: MSXXCardOpenCardStrings.tr(
                    context,
                    'select_area_code',
                  ),
                  options: _controller.countries,
                  initialCode: _controller.countryCode.value,
                  showAreaCode: true,
                );
                if (selected != null && selected.areaCode.isNotEmpty) {
                  _controller.updateField('areaCode', '+${selected.areaCode}');
                }
              },
              child: Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _controller.areaCode.value,
                      style: context.font14().copyWith(
                            color: context.cvColors().textFirst,
                            fontWeight: FontWeight.w500,
                          ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      Icons.keyboard_arrow_down,
                      size: 18,
                      color: context.cvColors().textFirst,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Container(
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _controller.errors['mobile'] != null
                        ? const Color(0xFFEF4444)
                        : Colors.transparent,
                  ),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: TextFormField(
                  key: const Key('xcard_open_card_input_mobile'),
                  controller: _syncTextController(
                    'mobile',
                    _controller.mobile.value,
                  ),
                  focusNode: _focusNodeFor('mobile'),
                  keyboardType: TextInputType.phone,
                  onTapOutside: (_) =>
                      FocusManager.instance.primaryFocus?.unfocus(),
                  onChanged: (val) => _controller.updateField('mobile', val),
                  style: context.font14().copyWith(
                        color: context.cvColors().textFirst,
                      ),
                  decoration: InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    hintText: MSXXCardOpenCardStrings.tr(
                      context,
                      'mobile_placeholder',
                    ),
                    hintStyle: context.font14().copyWith(
                          color: context.cvColors().textSecond,
                        ),
                  ),
                ),
              ),
            ),
          ],
        ),
        if ((_controller.errors['mobile'] ?? '').isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            MSXXCardOpenCardStrings.tr(context, _controller.errors['mobile']!),
            style: context.font12().copyWith(color: const Color(0xFFEF4444)),
          ),
        ],

        const SizedBox(height: 24),
        Container(height: 1, color: borderColor),
        const SizedBox(height: 24),

        // 2. 账单地址分组
        Text(
          MSXXCardOpenCardStrings.tr(context, 'section_address'),
          style: context.font16().copyWith(
                color: context.cvColors().textFirst,
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 8),
        Text(
          MSXXCardOpenCardStrings.tr(context, 'hint_address_english'),
          style: context.font13().copyWith(
                color: context.cvColors().textSecond,
                height: 1.5,
              ),
        ),
        const SizedBox(height: 16),
        _buildTextField(
          context: context,
          fieldKey: 'street',
          label: MSXXCardOpenCardStrings.tr(context, 'street_address'),
          placeholder:
              MSXXCardOpenCardStrings.tr(context, 'street_address_placeholder'),
          initialValue: _controller.street.value,
          cardBg: cardBg,
        ),
        const SizedBox(height: 16),
        _buildTextField(
          context: context,
          fieldKey: 'city',
          label: MSXXCardOpenCardStrings.tr(context, 'city'),
          placeholder: MSXXCardOpenCardStrings.tr(context, 'city_placeholder'),
          initialValue: _controller.city.value,
          cardBg: cardBg,
          onTapSuffix: _controller.cityOptions.isNotEmpty
              ? () => _showCityPicker(context)
              : null,
        ),
        const SizedBox(height: 16),
        _buildTextField(
          context: context,
          fieldKey: 'stateName',
          label: MSXXCardOpenCardStrings.tr(context, 'state_province'),
          placeholder:
              MSXXCardOpenCardStrings.tr(context, 'state_province_placeholder'),
          initialValue: _controller.stateName.value,
          cardBg: cardBg,
          onTapSuffix: _controller.stateOptions.isNotEmpty
              ? () => _showStatePicker(context)
              : null,
        ),
        const SizedBox(height: 16),
        _buildTextField(
          context: context,
          fieldKey: 'zip',
          label: MSXXCardOpenCardStrings.tr(context, 'zip_code'),
          placeholder:
              MSXXCardOpenCardStrings.tr(context, 'zip_code_placeholder'),
          initialValue: _controller.zip.value,
          cardBg: cardBg,
        ),
        const SizedBox(height: 16),
        _buildSelectRow(
          context: context,
          rowKey: const Key('xcard_open_card_residence_selector'),
          label: MSXXCardOpenCardStrings.tr(context, 'country_of_residence'),
          isLoading: _controller.isLoadingRegions.value &&
              _controller.residenceCountries.isEmpty,
          leadingEmoji: resOpt?.flagEmoji,
          valueText: resOpt?.displayName(isZh: isZh) ?? '',
          placeholderText:
              MSXXCardOpenCardStrings.tr(context, 'country_placeholder'),
          errorKey: _controller.errors['residenceCountry'],
          cardBg: cardBg,
          onTap: (_controller.isLoadingRegions.value &&
                  _controller.residenceCountries.isEmpty)
              ? null
              : () async {
                  final selected = await showXCardCountrySelectSheet(
                    context,
                    title: MSXXCardOpenCardStrings.tr(
                      context,
                      'select_country_of_residence',
                    ),
                    options: _controller.residenceCountries,
                    initialCode: _controller.residenceCountry.value,
                  );
                  if (selected != null) {
                    _controller.setResidenceCountry(selected.code);
                  }
                },
        ),
        if (_controller.isRedMarketCountry) ...[
          const SizedBox(height: 16),
          _buildPhotoSlot(
            context: context,
            slotKey: 'poa',
            label: MSXXCardOpenCardStrings.tr(context, 'upload_poa_photo'),
            subtitle: MSXXCardOpenCardStrings.tr(context, 'upload_poa_hint'),
          ),
          const SizedBox(height: 16),
          _buildSelectRow(
            context: context,
            rowKey: const Key('xcard_open_card_poa_issue_date_selector'),
            label: MSXXCardOpenCardStrings.tr(context, 'poa_issue_date'),
            valueText: _controller.poaIssueDate.value,
            placeholderText: MSXXCardOpenCardStrings.tr(
              context,
              'poa_issue_date_placeholder',
            ),
            errorKey: _controller.errors['poaIssueDate'],
            cardBg: cardBg,
            onTap: () => _showDatePickerForField(context, 'poaIssueDate'),
          ),
        ],

        const SizedBox(height: 24),
        Container(height: 1, color: borderColor),
        const SizedBox(height: 24),

        // 3. 身份证明材料分组
        Text(
          MSXXCardOpenCardStrings.tr(context, 'section_documents'),
          style: context.font16().copyWith(
                color: context.cvColors().textFirst,
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 8),
        Text(
          MSXXCardOpenCardStrings.tr(context, 'hint_documents'),
          style: context.font13().copyWith(
                color: context.cvColors().textSecond,
                height: 1.5,
              ),
        ),
        const SizedBox(height: 16),
        _buildSelectRow(
          context: context,
          rowKey: const Key('xcard_open_card_doc_type_selector'),
          label: MSXXCardOpenCardStrings.tr(context, 'document_type'),
          valueText: _controller.documentType.value.isNotEmpty
              ? MSXXCardOpenCardStrings.tr(
                  context,
                  _docTypeLabelKey(_controller.documentType.value),
                )
              : '',
          placeholderText:
              MSXXCardOpenCardStrings.tr(context, 'select_document_type'),
          errorKey: _controller.errors['documentType'],
          cardBg: cardBg,
          onTap: () async {
            final docType = await showXCardDocumentTypeSheet(
              context,
              nationalityCode: _controller.countryCode.value,
              initialType: _controller.documentType.value,
            );
            if (docType != null) {
              _controller.updateField('documentType', docType);
            }
          },
        ),
        const SizedBox(height: 16),
        _buildTextField(
          context: context,
          fieldKey: 'certificateNumber',
          label: MSXXCardOpenCardStrings.tr(context, 'certificate_number'),
          placeholder: MSXXCardOpenCardStrings.tr(
            context,
            'certificate_number_placeholder',
          ),
          initialValue: _controller.certificateNumber.value,
          cardBg: cardBg,
        ),
        const SizedBox(height: 16),
        _buildSelectRow(
          context: context,
          rowKey: const Key('xcard_open_card_issue_date_selector'),
          label: MSXXCardOpenCardStrings.tr(context, 'issue_date'),
          valueText: _controller.issueDate.value,
          placeholderText:
              MSXXCardOpenCardStrings.tr(context, 'issue_date_placeholder'),
          errorKey: _controller.errors['issueDate'],
          cardBg: cardBg,
          onTap: () => _showDatePickerForField(context, 'issueDate'),
        ),
        const SizedBox(height: 16),
        _buildSelectRow(
          context: context,
          rowKey: const Key('xcard_open_card_expiry_date_selector'),
          label: MSXXCardOpenCardStrings.tr(context, 'expiry_date'),
          valueText: _controller.expiryDate.value,
          placeholderText:
              MSXXCardOpenCardStrings.tr(context, 'expiry_date_placeholder'),
          errorKey: _controller.errors['expiryDate'],
          cardBg: cardBg,
          onTap: () => _showDatePickerForField(context, 'expiryDate'),
        ),
        const SizedBox(height: 16),
        _buildPhotoSlot(
          context: context,
          slotKey: 'front',
          label: MSXXCardOpenCardStrings.tr(context, 'upload_id_front_photo'),
        ),
        const SizedBox(height: 16),
        _buildPhotoSlot(
          context: context,
          slotKey: 'back',
          label: MSXXCardOpenCardStrings.tr(context, 'upload_id_back_photo'),
        ),
        const SizedBox(height: 16),
        _buildPhotoSlot(
          context: context,
          slotKey: 'face',
          label: MSXXCardOpenCardStrings.tr(context, 'upload_passport_photo'),
          isPortrait: true,
        ),
        const SizedBox(height: 12),
        Text(
          MSXXCardOpenCardStrings.tr(context, 'hint_face'),
          style: context.font13().copyWith(
                color: context.cvColors().textSecond,
                height: 1.5,
              ),
        ),
        const SizedBox(height: 28),
        // 第二步底部提交胶囊按钮：提交中禁用重复点击，展示亮/暗双色对比禁用底色与内联转圈指示器
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            key: const Key('xcard_open_card_submit_btn'),
            onPressed: _controller.isSubmitting.value ? null : _handleSubmit,
            style: ElevatedButton.styleFrom(
              backgroundColor: isDark ? Colors.white : const Color(0xFF101828),
              foregroundColor: isDark ? const Color(0xFF101828) : Colors.white,
              disabledBackgroundColor: isDark
                  ? const Color(0xB3FFFFFF)
                  : const Color(0xB3101828),
              disabledForegroundColor:
                  isDark ? const Color(0xFF101828) : Colors.white,
              elevation: 0,
              shape: const StadiumBorder(),
            ),
            child: _controller.isSubmitting.value
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        key: const Key('xcard_open_card_submit_btn_spinner'),
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            isDark ? const Color(0xFF101828) : Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        MSXXCardOpenCardStrings.tr(context, 'submitting'),
                        style: context.font15().copyWith(
                              color: isDark
                                  ? const Color(0xFF101828)
                                  : Colors.white,
                              fontWeight: FontWeight.w500,
                            ),
                      ),
                    ],
                  )
                : Text(
                    MSXXCardOpenCardStrings.tr(context, 'submit_application'),
                    style: context.font15().copyWith(
                          color:
                              isDark ? const Color(0xFF101828) : Colors.white,
                          fontWeight: FontWeight.w500,
                        ),
                  ),
          ),
        ),
      ],
    );
  }

  /// 构建通用下拉选择或日期选择卡片行（对齐全球速汇添加付款人/收款人的 _buildSelectFieldContainer）
  Widget _buildSelectRow({
    required BuildContext context,
    required Key rowKey,
    required String label,
    bool requiredField = true,
    bool isLoading = false,
    String? leadingEmoji,
    required String valueText,
    String? placeholderText,
    String? errorKey,
    required Color cardBg,
    required VoidCallback? onTap,
  }) {
    final hasValue = valueText.trim().isNotEmpty;
    final displayText = hasValue ? valueText : (placeholderText ?? '');
    final hasError = errorKey != null && errorKey.trim().isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (requiredField)
          _buildRequiredLabel(context, label)
        else
          Text(
            label,
            style: context.font14().copyWith(
                  color: context.cvColors().textFirst,
                  fontWeight: FontWeight.w400,
                ),
          ),
        const SizedBox(height: 8),
        InkWell(
          key: rowKey,
          borderRadius: BorderRadius.circular(8),
          onTap: (isLoading || onTap == null)
              ? null
              : () {
                  FocusManager.instance.primaryFocus?.unfocus();
                  onTap();
                },
          child: Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: hasError ? const Color(0xFFEF4444) : Colors.transparent,
              ),
            ),
            child: Row(
              children: [
                if (hasValue &&
                    leadingEmoji != null &&
                    leadingEmoji.isNotEmpty) ...[
                  Text(leadingEmoji, style: const TextStyle(fontSize: 18)),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    displayText,
                    style: context.font14().copyWith(
                          color: hasValue
                              ? context.cvColors().textFirst
                              : context.cvColors().textSecond,
                          fontWeight:
                              hasValue ? FontWeight.w500 : FontWeight.w400,
                        ),
                  ),
                ),
                if (isLoading)
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        context.cvColors().textSecond,
                      ),
                    ),
                  )
                else
                  Icon(
                    Icons.keyboard_arrow_down,
                    size: 20,
                    color: context.cvColors().textFirst,
                  ),
              ],
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 4),
          Text(
            MSXXCardOpenCardStrings.tr(context, errorKey),
            style: context.font12().copyWith(color: const Color(0xFFEF4444)),
          ),
        ],
      ],
    );
  }

  /// 构建单个照片上传槽位卡片（直接复用全球速汇添加付款人/收款人的 MSXDocumentUploadCard 组件）
  Widget _buildPhotoSlot({
    required BuildContext context,
    required String slotKey,
    required String label,
    String? subtitle,
    bool isPortrait = false,
  }) {
    final uploadedUrl = _controller.photoUrls[slotKey] ?? '';
    final isUploading = _controller.uploadingKeys.contains(slotKey) ||
        _controller.uploadingKey.value == slotKey;
    final localBytes = _controller.localPhotoBytes[slotKey];
    final localFile = (isUploading ||
            uploadedUrl.isNotEmpty ||
            (localBytes != null && localBytes.isNotEmpty))
        ? _localPhotoFiles[slotKey]
        : null;
    final errKey = _controller.errors[slotKey];

    return MSXDocumentUploadCard(
      cardKey: Key('xcard_open_card_photo_$slotKey'),
      deleteButtonKey: Key('xcard_open_card_photo_delete_$slotKey'),
      title: label,
      subtitle: subtitle,
      placeholderText: MSXXCardOpenCardStrings.tr(context, 'click_to_upload'),
      errorText: (errKey != null && errKey.isNotEmpty)
          ? MSXXCardOpenCardStrings.tr(context, errKey)
          : null,
      isRequired: true,
      isPortrait: isPortrait,
      imageUrl: uploadedUrl,
      localFile: localFile,
      localBytes: localBytes,
      isUploading: isUploading,
      onTap: () => _handlePickAndUploadPhoto(slotKey),
      onDelete: () => _handleDeletePhoto(slotKey),
    );
  }

  /// 构建带错误提示与可选下拉辅助按钮的表单文本输入框
  Widget _buildTextField({
    required BuildContext context,
    required String fieldKey,
    required String label,
    required String placeholder,
    required String initialValue,
    required Color cardBg,
    VoidCallback? onTapSuffix,
  }) {
    final errKey = _controller.errors[fieldKey];
    final textCtrl = _syncTextController(fieldKey, initialValue);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildRequiredLabel(context, label),
        const SizedBox(height: 8),
        Container(
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color:
                  errKey != null ? const Color(0xFFEF4444) : Colors.transparent,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              Expanded(
                child: TextFormField(
                  key: Key('xcard_open_card_input_$fieldKey'),
                  controller: textCtrl,
                  focusNode: _focusNodeFor(fieldKey),
                  onTapOutside: (_) =>
                      FocusManager.instance.primaryFocus?.unfocus(),
                  onChanged: (val) => _controller.updateField(fieldKey, val),
                  style: context.font14().copyWith(
                        color: context.cvColors().textFirst,
                      ),
                  decoration: InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    hintText: placeholder,
                    hintStyle: context.font14().copyWith(
                          color: context.cvColors().textSecond,
                        ),
                  ),
                ),
              ),
              if (onTapSuffix != null)
                GestureDetector(
                  key: Key('xcard_open_card_suffix_$fieldKey'),
                  behavior: HitTestBehavior.opaque,
                  onTap: onTapSuffix,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Icon(
                      Icons.keyboard_arrow_down,
                      size: 20,
                      color: context.cvColors().textFirst,
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (errKey != null && errKey.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            MSXXCardOpenCardStrings.tr(context, errKey),
            style: context.font12().copyWith(color: const Color(0xFFEF4444)),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final lang = MSXGlobalTransferStrings.getCurrentLanguageCode(context);
    final isZh = lang.startsWith('zh');

    return Obx(
      () => Scaffold(
        backgroundColor: isDark ? const Color(0xFF0C111D) : Colors.white,
        appBar: AppBar(
          backgroundColor: isDark ? const Color(0xFF0C111D) : Colors.white,
          elevation: 0,
          leading: IconButton(
            key: const Key('xcard_open_card_back_btn'),
            icon: Icon(
              Icons.arrow_back_ios_new,
              size: 18,
              color: context.cvColors().textFirst,
            ),
            onPressed: _controller.isSubmitting.value
                ? null
                : () {
                    FocusManager.instance.primaryFocus?.unfocus();
                    if (_controller.step.value > 0) {
                      _controller.step.value = 0;
                      if (_scrollController.hasClients) {
                        _scrollController.jumpTo(0);
                      }
                    } else {
                      Navigator.of(context).maybePop();
                    }
                  },
          ),
          title: Text(
            MSXXCardOpenCardStrings.tr(
              context,
              _controller.step.value == 0 ? 'step1_title' : 'step2_title',
            ),
            style: context.font18().copyWith(
                  color: context.cvColors().textFirst,
                  fontWeight: FontWeight.w600,
                ),
          ),
          centerTitle: true,
        ),
        body: SafeArea(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
            child: Column(
              children: [
                Expanded(
                  child: _controller.step.value == 0
                      ? Stack(
                          children: [
                            AbsorbPointer(
                              absorbing:
                                  _controller.isLoadingNationalities.value,
                              child: SingleChildScrollView(
                                controller: _scrollController,
                                keyboardDismissBehavior:
                                    ScrollViewKeyboardDismissBehavior.onDrag,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 16,
                                ),
                                child: _buildCountryStep(context, isDark, isZh),
                              ),
                            ),
                            if (_controller.isLoadingNationalities.value)
                              Positioned.fill(
                                child: Container(
                                  key: const Key(
                                    'xcard_open_card_step1_loading',
                                  ),
                                  color: isDark
                                      ? const Color(0x730C111D)
                                      : const Color(0x73FFFFFF),
                                  alignment: Alignment.center,
                                  child: const SizedBox(
                                    width: 32,
                                    height: 32,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        )
                      // 第二步材料提交容器：提交申请期间通过 AbsorbPointer 锁定表单操作并叠加居中 loading 遮罩
                      : Stack(
                          children: [
                            AbsorbPointer(
                              absorbing: _controller.isSubmitting.value,
                              child: SingleChildScrollView(
                                controller: _scrollController,
                                keyboardDismissBehavior:
                                    ScrollViewKeyboardDismissBehavior.onDrag,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 16,
                                ),
                                child:
                                    _buildDocumentStep(context, isDark, isZh),
                              ),
                            ),
                            if (_controller.isSubmitting.value)
                              Positioned.fill(
                                child: Container(
                                  key: const Key(
                                    'xcard_open_card_step2_loading',
                                  ),
                                  color: isDark
                                      ? const Color(0x730C111D)
                                      : const Color(0x73FFFFFF),
                                  alignment: Alignment.center,
                                  child: const SizedBox(
                                    width: 32,
                                    height: 32,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                ),
                if (_controller.step.value == 0)
                  _buildCountryStepBottomBar(context, isDark),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
