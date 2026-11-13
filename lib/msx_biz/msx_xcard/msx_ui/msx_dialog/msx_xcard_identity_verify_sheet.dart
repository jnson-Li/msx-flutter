import 'package:msx/msx_biz/msx_xcard/msx_data/msx_xcard_open_card_region_helper.dart';
import 'package:msx/msx_biz/msx_xcard/msx_data/msx_xcard_open_card_strings.dart';
import 'package:msx/msx_common/msx_common_export.dart';

/// 展示 B2C 开卡前身份验证引导底部弹窗（对齐设计稿 `未 KYC · APP.png` 与 Web `IdentityVerifySheet.jsx`）
Future<bool?> showXCardIdentityVerifySheet(
  BuildContext context, {
  VoidCallback? onConfirm,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) => MSXXCardIdentityVerifySheet(
      onConfirm: () {
        Navigator.of(sheetCtx).pop(true);
        onConfirm?.call();
      },
      onCancel: () => Navigator.of(sheetCtx).pop(false),
    ),
  );
}

/// 展示证件类型选择底部弹窗（对齐设计稿 `请选择证件类型 · APP.png` 与 Web `DocumentTypeSheet.jsx`）
Future<String?> showXCardDocumentTypeSheet(
  BuildContext context, {
  required String? nationalityCode,
  required String? initialType,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) => MSXXCardDocumentTypeSheet(
      nationalityCode: nationalityCode,
      initialType: initialType,
    ),
  );
}

/// 开卡前身份验证引导弹窗组件（严格对齐 `未 KYC · APP.png` 与 `IdentityVerifySheet.jsx`）
class MSXXCardIdentityVerifySheet extends StatelessWidget {
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  const MSXXCardIdentityVerifySheet({
    super.key,
    required this.onConfirm,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF161B26) : Colors.white;
    final tipBgColor =
        isDark ? const Color(0xFF2C2312) : const Color(0xFFFFFAEB);
    final secondaryBtnBg =
        isDark ? const Color(0xFF2B2E33) : const Color(0xFFF2F4F6);

    // 底部弹窗主体容器：顶部左右对称标题栏、两段合规说明文案、浅黄隐私加密提示框与底部全圆角双胶囊按钮
    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).padding.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. 顶部标题栏：左侧粗体标题，右侧关闭按钮 ×
          Row(
            children: [
              Expanded(
                child: Text(
                  MSXXCardOpenCardStrings.tr(context, 'identity_verify_title'),
                  style: context.font18().copyWith(
                        color: context.cvColors().textFirst,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
              GestureDetector(
                key: const Key('xcard_identity_verify_close_btn'),
                onTap: onCancel,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    Icons.close,
                    size: 20,
                    color: context.cvColors().textFirst,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 2. 合规要求与验证耗时两段左对齐说明文案
          Text(
            MSXXCardOpenCardStrings.tr(context, 'identity_verify_desc'),
            style: context.font14().copyWith(
                  color: context.cvColors().textFirst,
                  height: 1.5,
                ),
          ),
          const SizedBox(height: 16),
          Text(
            MSXXCardOpenCardStrings.tr(context, 'identity_verify_duration'),
            style: context.font14().copyWith(
                  color: context.cvColors().textFirst,
                  height: 1.5,
                ),
          ),
          const SizedBox(height: 16),

          // 3. 浅黄背景隐私加密提示横幅
          Container(
            key: const Key('xcard_identity_verify_privacy_box'),
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: tipBgColor,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Icon(
                    Icons.error,
                    size: 16,
                    color: Color(0xFFF79009),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    MSXXCardOpenCardStrings.tr(
                      context,
                      'identity_verify_privacy',
                    ),
                    style: context.font13().copyWith(
                          color: context.cvColors().textFirst,
                          height: 1.45,
                        ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // 4. 底部稍后再说与去认证全圆角胶囊按钮栏
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: TextButton(
                    key: const Key('xcard_identity_verify_cancel_btn'),
                    onPressed: onCancel,
                    style: TextButton.styleFrom(
                      backgroundColor: secondaryBtnBg,
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      MSXXCardOpenCardStrings.tr(
                        context,
                        'identity_verify_later_btn',
                      ),
                      style: context.font14().copyWith(
                            color: context.cvColors().textFirst,
                            fontWeight: FontWeight.w500,
                          ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: ElevatedButton(
                    key: const Key('xcard_identity_verify_confirm_btn'),
                    onPressed: onConfirm,
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          isDark ? Colors.white : const Color(0xFF101828),
                      foregroundColor:
                          isDark ? const Color(0xFF101828) : Colors.white,
                      elevation: 0,
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      MSXXCardOpenCardStrings.tr(
                        context,
                        'identity_verify_btn',
                      ),
                      style: context.font14().copyWith(
                            color:
                                isDark ? const Color(0xFF101828) : Colors.white,
                            fontWeight: FontWeight.w500,
                          ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 证件类型选择弹窗组件（严格对齐 `请选择证件类型 · APP.png` 与 `DocumentTypeSheet.jsx`）
class MSXXCardDocumentTypeSheet extends StatefulWidget {
  final String? nationalityCode;
  final String? initialType;

  const MSXXCardDocumentTypeSheet({
    super.key,
    required this.nationalityCode,
    required this.initialType,
  });

  @override
  State<MSXXCardDocumentTypeSheet> createState() =>
      _MSXXCardDocumentTypeSheetState();
}

class _MSXXCardDocumentTypeSheetState extends State<MSXXCardDocumentTypeSheet> {
  late String _selectedType;

  @override
  void initState() {
    super.initState();
    final available = MSXXCardOpenCardRegionHelper.documentTypesForNationality(
      widget.nationalityCode,
    );
    final initTrimmed = (widget.initialType ?? '').trim();
    if (initTrimmed.isNotEmpty && available.contains(initTrimmed)) {
      _selectedType = initTrimmed;
    } else {
      _selectedType = '';
    }
  }

  /// 将证件类型枚举码映射为多语言词条 key（对齐 Web `DOCUMENT_LABEL_KEYS`）
  String _labelKeyForDocType(String docType) {
    switch (docType) {
      case 'GOVERNMENT_ISSUED_ID_CARD':
      case 'ID_CARD':
        return 'id_card';
      case 'DLN':
        return 'driver_license';
      case 'HK_HKID':
        return 'hk_hkid';
      case 'PASSPORT':
      default:
        return 'passport';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF161B26) : Colors.white;
    final secondaryBtnBg =
        isDark ? const Color(0xFF2B2E33) : const Color(0xFFF2F4F6);
    final options = MSXXCardOpenCardRegionHelper.documentTypesForNationality(
      widget.nationalityCode,
    );

    // 证件类型底部选择容器：包含标题栏、无边框证件选项列表与底部取消/确定胶囊按钮
    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).padding.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  MSXXCardOpenCardStrings.tr(context, 'select_document_type'),
                  style: context.font18().copyWith(
                        color: context.cvColors().textFirst,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    Icons.close,
                    size: 20,
                    color: context.cvColors().textFirst,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...options.map((docType) {
            final isSelected = _selectedType == docType;
            return InkWell(
              key: Key('xcard_doc_type_option_$docType'),
              onTap: () {
                setState(() {
                  _selectedType = docType;
                });
              },
              child: SizedBox(
                height: 56,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        MSXXCardOpenCardStrings.tr(
                          context,
                          _labelKeyForDocType(docType),
                        ),
                        style: context.font16().copyWith(
                              color: context.cvColors().textFirst,
                              fontWeight: FontWeight.w400,
                            ),
                      ),
                    ),
                    if (isSelected)
                      Icon(
                        Icons.check_circle,
                        size: 20,
                        color: isDark ? Colors.white : const Color(0xFF101828),
                      ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: TextButton(
                    key: const Key('xcard_doc_type_cancel_btn'),
                    onPressed: () => Navigator.of(context).pop(),
                    style: TextButton.styleFrom(
                      backgroundColor: secondaryBtnBg,
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      MSXXCardOpenCardStrings.tr(context, 'cancel'),
                      style: context.font14().copyWith(
                            color: context.cvColors().textFirst,
                            fontWeight: FontWeight.w500,
                          ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: ElevatedButton(
                    key: const Key('xcard_doc_type_confirm_btn'),
                    onPressed: _selectedType.isEmpty
                        ? null
                        : () => Navigator.of(context).pop(_selectedType),
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          isDark ? Colors.white : const Color(0xFF101828),
                      foregroundColor:
                          isDark ? const Color(0xFF101828) : Colors.white,
                      disabledBackgroundColor: isDark
                          ? const Color(0xFF1F242F)
                          : const Color(0xFFD0D5DD),
                      disabledForegroundColor:
                          isDark ? const Color(0xFF667085) : Colors.white,
                      elevation: 0,
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      MSXXCardOpenCardStrings.tr(context, 'confirm'),
                      style: context.font14().copyWith(
                            color: _selectedType.isNotEmpty
                                ? (isDark
                                    ? const Color(0xFF101828)
                                    : Colors.white)
                                : (isDark
                                    ? const Color(0xFF667085)
                                    : Colors.white),
                            fontWeight: FontWeight.w500,
                          ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
