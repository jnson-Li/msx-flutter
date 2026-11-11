import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:msx/msx_widgets/msx_modal.dart';
import 'package:msx/msx_widgets/msx_popup_filter.dart';

/// 浮层里的一个可选项。
class MSXConsoleOption {
  const MSXConsoleOption({required this.id, required this.label});

  final String id;
  final String label;
}

/// 后台浮层底部的「重置 + 确定」按钮组，单选浮层和筛选面板共用。
class MSXConsoleSheetFooter extends StatelessWidget {
  const MSXConsoleSheetFooter({
    super.key,
    required this.onReset,
    required this.onConfirm,
    this.confirmLabel,
  });

  final VoidCallback onReset;
  final VoidCallback onConfirm;

  /// 主按钮文案，默认「确定」
  final String? confirmLabel;

  static const resetKey = Key('partner_console_sheet_reset');
  static const confirmKey = Key('partner_console_sheet_confirm');

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    return Padding(
      padding: const EdgeInsets.all(MSXUIConstants.spacing16),
      child: Row(
        children: [
          Expanded(
            child: KeyedSubtree(
              key: resetKey,
              child: MSXGeneralButton(
                label: l10n.reset,
                style: MSXGeneralButtonStyle.secondary,
                size: MSXGeneralButtonSize.s40,
                expanded: true,
                onTap: onReset,
              ),
            ),
          ),
          const SizedBox(width: MSXUIConstants.spacing12),
          Expanded(
            child: KeyedSubtree(
              key: confirmKey,
              child: MSXGeneralButton(
                label: confirmLabel ?? l10n.jc_sure,
                size: MSXGeneralButtonSize.s40,
                expanded: true,
                onTap: onConfirm,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 弹出带搜索的单选浮层。点选只改变待确认项，点「确定」才返回；关闭浮层返回 null。
///
/// [defaultId] 为「重置」后回到的选项，例如「全部」；[searchHint] 为空时不展示搜索框。
Future<String?> showMSXConsoleSelectSheet(
  BuildContext context, {
  required String title,
  required List<MSXConsoleOption> options,
  String? selectedId,
  String? defaultId,
  String? searchHint,
}) {
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: context.cvColors().bgMask,
    isScrollControlled: true,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
      ),
      child: MSXConsoleSelectPanel(
        title: title,
        options: options,
        selectedId: selectedId,
        defaultId: defaultId,
        searchHint: searchHint,
        onClose: () => Navigator.of(sheetContext).pop(),
        onConfirm: (id) => Navigator.of(sheetContext).pop(id),
      ),
    ),
  );
}

/// 单选浮层内容：标题、可选搜索框、选项列表和底部按钮组。
class MSXConsoleSelectPanel extends StatefulWidget {
  const MSXConsoleSelectPanel({
    super.key,
    required this.title,
    required this.options,
    this.selectedId,
    this.defaultId,
    this.searchHint,
    required this.onClose,
    required this.onConfirm,
  });

  final String title;
  final List<MSXConsoleOption> options;
  final String? selectedId;
  final String? defaultId;
  final String? searchHint;
  final VoidCallback onClose;
  final ValueChanged<String?> onConfirm;

  static const emptyKey = Key('partner_console_select_empty');

  @override
  State<MSXConsoleSelectPanel> createState() => _MSXConsoleSelectPanelState();
}

class _MSXConsoleSelectPanelState extends State<MSXConsoleSelectPanel> {
  late String? _pending = widget.selectedId ?? widget.defaultId;
  String _keyword = '';

  /// 按关键词过滤选项，忽略大小写；关键词为空时展示全部。
  List<MSXConsoleOption> get _visibleOptions {
    final keyword = _keyword.trim().toLowerCase();
    if (keyword.isEmpty) {
      return widget.options;
    }
    return widget.options
        .where((option) => option.label.toLowerCase().contains(keyword))
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final options = _visibleOptions;
    final maxListHeight = MediaQuery.sizeOf(context).height * 0.5;
    return MSXModal(
      title: widget.title,
      showFooter: false,
      showClose: false,
      showDragHandle: true,
      showSearch: widget.searchHint != null,
      searchHint: widget.searchHint,
      onSearchChanged: (value) => setState(() => _keyword = value),
      bodyPadding: EdgeInsets.zero,
      onClose: widget.onClose,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxListHeight),
            child: options.isEmpty
                ? Padding(
                    key: MSXConsoleSelectPanel.emptyKey,
                    padding: const EdgeInsets.symmetric(
                      vertical: MSXUIConstants.spacing24,
                    ),
                    child: Center(
                      child: Text(
                        context.l10n().no_data,
                        style: colors.textThird.s14W400,
                      ),
                    ),
                  )
                : SingleChildScrollView(
                    child: MSXPopupFilter(
                      selectedId: _pending,
                      items: [
                        for (final option in options)
                          MSXPopupFilterItem(
                              id: option.id, label: option.label),
                      ],
                      onSelected: (id) => setState(() => _pending = id),
                    ),
                  ),
          ),
          MSXConsoleSheetFooter(
            onReset: () => setState(() => _pending = widget.defaultId),
            onConfirm: () => widget.onConfirm(_pending),
          ),
        ],
      ),
    );
  }
}
