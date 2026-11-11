import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_cards.dart';
import 'package:msx/msx_widgets/msx_button.dart';

/// 后台搜索框：32 高灰色胶囊、16 搜索图标、14 号文字，有内容时展示清除按钮。
///
/// [text] 由外部筛选条件驱动：条件被重置时输入框同步清空；用户输入只在提交时回调。
class MSXConsoleSearchField extends StatefulWidget {
  const MSXConsoleSearchField({
    super.key,
    required this.hint,
    this.text = '',
    required this.onSubmitted,
  });

  final String hint;
  final String text;
  final ValueChanged<String> onSubmitted;

  static const inputKey = Key('partner_console_search_input');
  static const clearKey = Key('partner_console_search_clear');
  static const searchIcon = 'assets/images/icon/search.svg';
  static const closeIcon = 'assets/images/icon/close.svg';

  @override
  State<MSXConsoleSearchField> createState() => _MSXConsoleSearchFieldState();
}

class _MSXConsoleSearchFieldState extends State<MSXConsoleSearchField> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.text);

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onChanged);
  }

  @override
  void didUpdateWidget(covariant MSXConsoleSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.text != oldWidget.text && widget.text != _controller.text) {
      _controller.text = widget.text;
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onChanged);
    _controller.dispose();
    super.dispose();
  }

  void _onChanged() => setState(() {});

  void _submit(String value) => widget.onSubmitted(value.trim());

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return Container(
      height: MSXUIConstants.px_32,
      padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.spacing12),
      decoration: BoxDecoration(
        color: colors.bgInput,
        borderRadius: BorderRadius.circular(MSXUIConstants.radius999),
      ),
      child: Row(
        children: [
          SvgPicture.asset(
            MSXConsoleSearchField.searchIcon,
            width: MSXUIConstants.px_16,
            height: MSXUIConstants.px_16,
            theme: SvgTheme(currentColor: colors.textThird),
          ),
          const SizedBox(width: MSXUIConstants.spacing6),
          Expanded(
            child: TextField(
              key: MSXConsoleSearchField.inputKey,
              controller: _controller,
              textInputAction: TextInputAction.search,
              cursorColor: colors.textFirst,
              style: colors.textFirst.s14W400.copyWith(height: 1.3),
              onSubmitted: _submit,
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: widget.hint,
                hintStyle: colors.textThird.s14W400.copyWith(height: 1.3),
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          if (_controller.text.isNotEmpty)
            GestureDetector(
              key: MSXConsoleSearchField.clearKey,
              behavior: HitTestBehavior.opaque,
              onTap: () {
                _controller.clear();
                _submit('');
              },
              child: SvgPicture.asset(
                MSXConsoleSearchField.closeIcon,
                width: MSXUIConstants.px_16,
                height: MSXUIConstants.px_16,
                theme: SvgTheme(currentColor: colors.textThird),
              ),
            ),
        ],
      ),
    );
  }
}

/// 列表页顶部筛选条：搜索框 + 时间入口 + 重置 / 筛选按钮，整体包在分区卡片里。
class MSXConsoleFilterBar extends StatelessWidget {
  const MSXConsoleFilterBar({
    super.key,
    required this.searchHint,
    this.keyword = '',
    required this.onSearch,
    this.timeLabel,
    this.onTimeTap,
    required this.onReset,
    this.onFilter,
  });

  final String searchHint;
  final String keyword;
  final ValueChanged<String> onSearch;

  /// 当前时间范围文案，例如「全部时间」；为空时不展示时间入口
  final String? timeLabel;
  final VoidCallback? onTimeTap;
  final VoidCallback onReset;

  /// 打开筛选面板；为空时不展示筛选按钮
  final VoidCallback? onFilter;

  static const timeKey = Key('partner_console_filter_time');
  static const resetKey = Key('partner_console_filter_reset');
  static const filterKey = Key('partner_console_filter_open');
  static const chevronIcon = 'assets/images/icon/chevron_down.svg';

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final l10n = context.l10n();
    return MSXConsoleSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MSXConsoleSearchField(
            hint: searchHint,
            text: keyword,
            onSubmitted: onSearch,
          ),
          const SizedBox(height: MSXUIConstants.spacing12),
          // 操作行：左侧时间范围入口（文案过长时省略），右侧重置 / 筛选。
          // 按钮按文案自适应，但各自不超过行宽的 32%，保证时间入口在长文案语言下仍有位置。
          LayoutBuilder(
            builder: (context, constraints) => Row(
              children: [
                Expanded(
                  child: timeLabel == null
                      ? const SizedBox.shrink()
                      : Align(
                          alignment: Alignment.centerLeft,
                          child: GestureDetector(
                            key: timeKey,
                            behavior: HitTestBehavior.opaque,
                            onTap: onTimeTap,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    timeLabel!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: colors.textFirst.s14W500
                                        .copyWith(height: 1.3),
                                  ),
                                ),
                                const SizedBox(width: MSXUIConstants.spacing4),
                                SvgPicture.asset(
                                  chevronIcon,
                                  width: MSXUIConstants.px_16,
                                  height: MSXUIConstants.px_16,
                                  theme:
                                      SvgTheme(currentColor: colors.textFirst),
                                ),
                              ],
                            ),
                          ),
                        ),
                ),
                const SizedBox(width: MSXUIConstants.spacing8),
                _cappedButton(
                  key: resetKey,
                  maxWidth: constraints.maxWidth * 0.32,
                  label: l10n.reset,
                  onTap: onReset,
                ),
                if (onFilter != null) ...[
                  const SizedBox(width: MSXUIConstants.spacing8),
                  _cappedButton(
                    key: filterKey,
                    maxWidth: constraints.maxWidth * 0.32,
                    label: l10n.screen,
                    onTap: onFilter!,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 按文案自适应宽度、超过 [maxWidth] 时截断文字的次级按钮。
  Widget _cappedButton({
    required Key key,
    required double maxWidth,
    required String label,
    required VoidCallback onTap,
  }) {
    return ConstrainedBox(
      key: key,
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: IntrinsicWidth(
        child: MSXGeneralButton(
          label: label,
          style: MSXGeneralButtonStyle.secondary,
          size: MSXGeneralButtonSize.s40,
          onTap: onTap,
        ),
      ),
    );
  }
}
