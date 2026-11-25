import 'package:flutter/services.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';
import 'package:msx/msx_common/msx_common_export.dart';

typedef MSXXCardSetHolderConfirmCallback = Future<void> Function(
  String firstName,
  String lastName,
);

/// 持卡人姓名格式化与校验工具（严格对齐 Web `SetCardHolderSheet.jsx`）
class MSXXCardHolderNameHelper {
  static const int maxNameLength = 16;

  static final RegExp cardholderNameRegex = RegExp(
    r"^[\u4e00-\u9fff\u3040-\u30ff\uac00-\ud7a3a-zA-Z\s·.•\-']+$",
    unicode: true,
  );
  static final RegExp cjkRegex = RegExp(
    r'[\u4e00-\u9fff\u3040-\u30ff\uac00-\ud7a3]',
  );
  static final RegExp latinRegex = RegExp(r'[a-zA-Z]');

  static const Set<String> surnameFirstLocales = <String>{
    'zh',
    'ja',
    'ko',
  };

  static bool isPureCjkName(String name) =>
      cjkRegex.hasMatch(name) && !latinRegex.hasMatch(name);

  static bool isPureLatinName(String name) =>
      latinRegex.hasMatch(name) && !cjkRegex.hasMatch(name);

  static bool isSameScriptName(String first, String last) =>
      (isPureCjkName(first) && isPureCjkName(last)) ||
      (isPureLatinName(first) && isPureLatinName(last));

  /// 格式化持卡人姓名：中日韩纯字符无空格按「姓+名」拼接；英文或混用按「First Last」空格拼接
  static String formatCardholderName([String? firstName, String? lastName]) {
    final first = (firstName ?? '').trim();
    final last = (lastName ?? '').trim();
    if (first.isEmpty && last.isEmpty) return '';
    if (isPureCjkName(first) && isPureCjkName(last)) {
      return '$last$first';
    }
    return <String>[first, last].where((s) => s.isNotEmpty).join(' ');
  }

  /// 判断当前语境是否采用「姓在前、名在后」的表单顺序（对齐 Web `SURNAME_FIRST_LOCALES`）
  /// 优先级：1. App 全局语言配置 `MSXAppInfoManager().appInfo?.lang`（兼容服务端 `cn` 简写）
  ///        2. Widget 树 `Localizations.maybeLocaleOf(context)`
  ///        3. `MSXGlobalTransferStrings.getCurrentLanguageCode` 归一化语言码兜底
  static bool isSurnameFirstLocale([BuildContext? context]) {
    final appLang =
        MSXAppInfoManager().appInfo?.lang?.trim().toLowerCase() ?? '';
    if (appLang.isNotEmpty) {
      return appLang == 'cn' ||
          surnameFirstLocales.any((prefix) => appLang.startsWith(prefix));
    }
    final localeCode = context != null
        ? Localizations.maybeLocaleOf(context)?.languageCode.toLowerCase()
        : null;
    final normalized = (localeCode != null && localeCode.isNotEmpty)
        ? localeCode
        : MSXGlobalTransferStrings.getCurrentLanguageCode(context);
    return surnameFirstLocales.any((prefix) => normalized.startsWith(prefix));
  }

  /// 校验持卡人姓氏与名字，返回多语言错误提示；通过时返回 null
  static String? validate(
    BuildContext context, {
    required String firstName,
    required String lastName,
  }) {
    final first = firstName.trim();
    final last = lastName.trim();
    if (last.isEmpty && first.isEmpty) {
      return MSXGlobalTransferStrings.tr(
        context,
        'xcard_cardholder_name_required',
      );
    }
    if (last.isEmpty) {
      return MSXGlobalTransferStrings.tr(
        context,
        'xcard_input_cardholder_last_name',
      );
    }
    if (first.isEmpty) {
      return MSXGlobalTransferStrings.tr(
        context,
        'xcard_input_cardholder_first_name',
      );
    }
    if (first.characters.length > maxNameLength ||
        last.characters.length > maxNameLength ||
        !cardholderNameRegex.hasMatch(first) ||
        !cardholderNameRegex.hasMatch(last)) {
      return MSXGlobalTransferStrings.tr(
        context,
        'xcard_cardholder_name_invalid',
      );
    }
    if (!isSameScriptName(first, last)) {
      return MSXGlobalTransferStrings.tr(
        context,
        'xcard_cardholder_name_script_mismatch',
      );
    }
    return null;
  }
}

/// 唤起 XCard 设置/编辑持卡人底部弹窗（对齐 Web `SetCardHolderSheet.jsx`）
Future<void> showXCardSetCardholderSheet(
  BuildContext context, {
  String initialFirstName = '',
  String initialLastName = '',
  required MSXXCardSetHolderConfirmCallback onConfirm,
}) {
  return showModalBottomSheet<void>(
    isScrollControlled: true,
    isDismissible: true,
    context: context,
    barrierColor: context.cvColors().toastBackground,
    backgroundColor: context.cvColors().bgFirst,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetContext) {
      return Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
        ),
        child: MSXXCardSetCardholderSheet(
          initialFirstName: initialFirstName,
          initialLastName: initialLastName,
          onConfirm: onConfirm,
        ),
      );
    },
  );
}

class MSXXCardSetCardholderSheet extends StatefulWidget {
  final String initialFirstName;
  final String initialLastName;
  final MSXXCardSetHolderConfirmCallback onConfirm;

  const MSXXCardSetCardholderSheet({
    super.key,
    this.initialFirstName = '',
    this.initialLastName = '',
    required this.onConfirm,
  });

  @override
  State<MSXXCardSetCardholderSheet> createState() =>
      _MSXXCardSetCardholderSheetState();
}

class _MSXXCardSetCardholderSheetState
    extends State<MSXXCardSetCardholderSheet> {
  late final TextEditingController _firstNameController;
  late final TextEditingController _lastNameController;
  String? _errorMsg;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _firstNameController = TextEditingController(
      text: widget.initialFirstName.trim(),
    );
    _lastNameController = TextEditingController(
      text: widget.initialLastName.trim(),
    );
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    super.dispose();
  }

  Future<void> _handleConfirm() async {
    if (_isSubmitting) return;
    final first = _firstNameController.text.trim();
    final last = _lastNameController.text.trim();
    final validationError = MSXXCardHolderNameHelper.validate(
      context,
      firstName: first,
      lastName: last,
    );
    if (validationError != null) {
      setState(() {
        _errorMsg = validationError;
      });
      XCMToast.message(validationError);
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _errorMsg = null;
      _isSubmitting = true;
    });
    try {
      await widget.onConfirm(first, last);
    } catch (e) {
      debugPrint(
        '[MSXXCardSetCardholderSheet] onConfirm failed: ${e.runtimeType}',
      );
      if (mounted) {
        final fallbackErr = MSXGlobalTransferStrings.tr(
          context,
          'xcard_operation_failed_retry',
        );
        setState(() {
          _errorMsg = fallbackErr;
        });
        XCMToast.message(fallbackErr);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  Widget _buildNameField(
    BuildContext context, {
    required Key inputKey,
    required String label,
    required String placeholder,
    required TextEditingController controller,
    required bool isDark,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: context.font14().copyWith(
                color: context.cvColors().textFirst,
                fontWeight: MSXFontWeightXT.regular,
              ),
        ),
        const SizedBox(height: 12),
        Container(
          height: 48,
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1F2126) : const Color(0xFFF7F8FA),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isDark ? const Color(0xFF2B2E33) : const Color(0xFFE5E6EB),
            ),
          ),
          alignment: Alignment.center,
          child: TextField(
            key: inputKey,
            controller: controller,
            inputFormatters: [
              LengthLimitingTextInputFormatter(
                MSXXCardHolderNameHelper.maxNameLength,
              ),
            ],
            onChanged: (_) {
              if (_errorMsg != null) {
                setState(() {
                  _errorMsg = null;
                });
              }
            },
            style: context.font14().copyWith(
                  color: context.cvColors().textFirst,
                  fontWeight: MSXFontWeightXT.medium,
                ),
            decoration: InputDecoration(
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              border: InputBorder.none,
              hintText: placeholder,
              hintStyle: context.font14().copyWith(
                    color: context.cvColors().textThird,
                    fontWeight: MSXFontWeightXT.regular,
                  ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomSafe = MediaQuery.of(context).padding.bottom;
    final surnameFirst = MSXXCardHolderNameHelper.isSurnameFirstLocale(context);

    final lastNameWidget = _buildNameField(
      context,
      inputKey: const Key('xcard_set_holder_last_name_input'),
      label: MSXGlobalTransferStrings.tr(context, 'xcard_cardholder_last_name'),
      placeholder: MSXGlobalTransferStrings.tr(
        context,
        'xcard_input_cardholder_last_name',
      ),
      controller: _lastNameController,
      isDark: isDark,
    );

    final firstNameWidget = _buildNameField(
      context,
      inputKey: const Key('xcard_set_holder_first_name_input'),
      label:
          MSXGlobalTransferStrings.tr(context, 'xcard_cardholder_first_name'),
      placeholder: MSXGlobalTransferStrings.tr(
        context,
        'xcard_input_cardholder_first_name',
      ),
      controller: _firstNameController,
      isDark: isDark,
    );

    return Container(
      padding: EdgeInsets.only(
        top: 24,
        left: 16,
        right: 16,
        bottom: bottomSafe > 0 ? bottomSafe + 16 : 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  MSXGlobalTransferStrings.tr(context, 'xcard_set_cardholder'),
                  style: context.font20().copyWith(
                        color: context.cvColors().textFirst,
                        fontWeight: MSXFontWeightXT.bold,
                      ),
                ),
              ),
              GestureDetector(
                key: const Key('xcard_set_holder_close_btn'),
                onTap: () => Navigator.of(context).pop(),
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    Icons.close,
                    size: 22,
                    color: context.cvColors().textFirst,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (surnameFirst) ...[
            lastNameWidget,
            const SizedBox(height: 24),
            firstNameWidget,
          ] else ...[
            firstNameWidget,
            const SizedBox(height: 24),
            lastNameWidget,
          ],
          if (_errorMsg != null && _errorMsg!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              _errorMsg!,
              key: const Key('xcard_set_holder_error_text'),
              style: context.font12().copyWith(
                    color: const Color(0xFFF53F3F),
                  ),
            ),
          ],
          const SizedBox(height: 36),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  key: const Key('xcard_set_holder_cancel_btn'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF2B2E33)
                          : const Color(0xFFF2F4F6),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Text(
                      MSXGlobalTransferStrings.tr(context, 'cancel'),
                      style: context.font16().copyWith(
                            color: context.cvColors().textFirst,
                            fontWeight: MSXFontWeightXT.medium,
                          ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: GestureDetector(
                  key: const Key('xcard_set_holder_confirm_btn'),
                  behavior: HitTestBehavior.opaque,
                  onTap: _handleConfirm,
                  child: Container(
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: context.cvColors().textFirst,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: _isSubmitting
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: context.cvColors().bgFirst,
                            ),
                          )
                        : Text(
                            MSXGlobalTransferStrings.tr(
                              context,
                              'xcard_complete',
                            ),
                            style: context.font16().copyWith(
                                  color: context.cvColors().bgFirst,
                                  fontWeight: MSXFontWeightXT.bold,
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
