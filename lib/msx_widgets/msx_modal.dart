import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:msx/msx_widgets/msx_divider_line.dart';

/// Modal 高度策略，对应设计稿 Style
enum MSXModalStyle {
  /// 内容撑开高度
  hug,

  /// 固定高度；[MSXModal.max] 为 true 时拉到最大高度
  fixed,
}

/// 设计系统 Modal 弹出层，还原 Figma MSX Popup
///
/// 底部弹出、顶圆角 12。默认 Style=Hug、Max=False、Footer Button=True、
/// 标题 + 关闭。内容区是插槽，由 [child] 填入。
class MSXModal extends StatefulWidget {
  const MSXModal({
    super.key,
    this.style = MSXModalStyle.hug,
    this.max = false,
    this.showFooter = true,
    this.showClose = true,
    this.showDragHandle = false,
    this.showSearch = false,
    this.title,
    this.subtitle,
    this.searchHint,
    this.searchText,
    this.searchController,
    this.onSearchChanged,
    this.onSearchSubmitted,
    this.tabs,
    this.selectedTabIndex = 0,
    this.onTabChanged,
    this.showTabFilter = false,
    this.onTabFilterTap,
    this.showSteps = false,
    this.stepCount = 5,
    this.currentStep = 0,
    this.child,
    this.confirmText,
    this.onConfirm,
    this.onClose,
    this.maxHeight,
    this.showScrollBar = false,
    this.bodyPadding,
  });

  /// Hug 随内容；Fixed 使用 [maxHeight]
  final MSXModalStyle style;

  /// Fixed 时是否拉满最大高度，对应 Max
  final bool max;

  /// 底部主按钮，对应 Footer Button
  final bool showFooter;

  /// 右上角 16 关闭
  final bool showClose;

  /// 顶部 31×3 拖拽条
  final bool showDragHandle;

  /// 标题行下方的搜索框，对应 Search
  final bool showSearch;

  /// 18 Medium 标题
  final String? title;

  /// 12 Regular 次级副标题
  final String? subtitle;

  /// 搜索框占位，空时使用 Search
  final String? searchHint;

  /// 搜索框初始文案；[searchController] 优先
  final String? searchText;

  /// 外部搜索控制器；为空时组件内部创建并释放
  final TextEditingController? searchController;

  /// 搜索内容变化
  final ValueChanged<String>? onSearchChanged;

  /// 键盘搜索提交
  final ValueChanged<String>? onSearchSubmitted;

  /// 下划线 Tabs；非空时展示，对应 Tabs Underline
  final List<String>? tabs;

  /// 当前选中 Tab，从 0 起
  final int selectedTabIndex;

  final ValueChanged<int>? onTabChanged;

  /// Tabs 右侧 20 筛选图标
  final bool showTabFilter;

  final VoidCallback? onTabFilterTap;

  /// 水平步骤条，对应 Steps
  final bool showSteps;

  /// 步骤段数，默认 5
  final int stepCount;

  /// 当前步骤，从 0 起；小于等于该下标的段为已完成色
  final int currentStep;

  /// 内容插槽；为空时展示虚线占位
  final Widget? child;

  /// 主按钮文案，空时使用 Button
  final String? confirmText;

  final VoidCallback? onConfirm;
  final VoidCallback? onClose;

  /// Fixed 最大高度；弹出时由 [showMSXModal] 计算
  final double? maxHeight;

  /// Fixed + Max 时长内容右侧 3×28 滑块
  final bool showScrollBar;

  /// 内容区外边距。为空时上 16、下 8。筛选列自己带上下 8 时传零，避免和标题之间再空一截。
  final EdgeInsetsGeometry? bodyPadding;

  static const closeButtonKey = Key('msx_modal_close');
  static const confirmButtonKey = Key('msx_modal_confirm');
  static const dragHandleKey = Key('msx_modal_drag_handle');
  static const searchKey = Key('msx_modal_search');
  static const searchClearKey = Key('msx_modal_search_clear');
  static const scrollBarKey = Key('msx_modal_scrollbar');
  static const slotKey = Key('msx_modal_slot');
  static const tabsKey = Key('msx_modal_tabs');
  static const tabFilterKey = Key('msx_modal_tab_filter');
  static const stepsKey = Key('msx_modal_steps');

  static Key tabItemKey(int index) => Key('msx_modal_tab_$index');

  static Key stepItemKey(int index) => Key('msx_modal_step_$index');

  /// 拖拽条距弹窗顶边的距离，与 App 其他底部弹窗的拖拽条保持一致
  static const dragHandleTopSpacing = MSXUIConstants.spacing8;

  static const closeIcon = 'assets/images/icon/close.svg';
  static const searchIcon = 'assets/images/icon/search.svg';
  static const filterIcon = 'assets/images/icon/filter.svg';

  @override
  State<MSXModal> createState() => _MSXModalState();
}

class _MSXModalState extends State<MSXModal> {
  late TextEditingController _searchController;
  late bool _ownsSearchController;
  late int _selectedTab;

  bool get _hasTitle => widget.title != null && widget.title!.isNotEmpty;

  bool get _hasSubtitle =>
      widget.subtitle != null && widget.subtitle!.isNotEmpty;

  bool get _hasTabs => widget.tabs != null && widget.tabs!.isNotEmpty;

  bool get _expandBody => widget.style == MSXModalStyle.fixed && widget.max;

  int get _safeStepCount => widget.stepCount < 1 ? 1 : widget.stepCount;

  int get _safeCurrentStep {
    if (widget.currentStep < 0) {
      return 0;
    }
    if (widget.currentStep >= _safeStepCount) {
      return _safeStepCount - 1;
    }
    return widget.currentStep;
  }

  @override
  void initState() {
    super.initState();
    _ownsSearchController = widget.searchController == null;
    _searchController = widget.searchController ??
        TextEditingController(text: widget.searchText ?? '');
    _searchController.addListener(_onSearchTick);
    _selectedTab = widget.selectedTabIndex;
  }

  @override
  void didUpdateWidget(MSXModal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.searchController != widget.searchController) {
      _searchController.removeListener(_onSearchTick);
      if (_ownsSearchController) {
        _searchController.dispose();
      }
      _ownsSearchController = widget.searchController == null;
      _searchController = widget.searchController ??
          TextEditingController(text: widget.searchText ?? '');
      _searchController.addListener(_onSearchTick);
    } else if (_ownsSearchController &&
        widget.searchText != oldWidget.searchText &&
        widget.searchText != null &&
        widget.searchText != _searchController.text) {
      _searchController.text = widget.searchText!;
    }
    if (widget.selectedTabIndex != oldWidget.selectedTabIndex) {
      _selectedTab = widget.selectedTabIndex;
    }
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchTick);
    if (_ownsSearchController) {
      _searchController.dispose();
    }
    super.dispose();
  }

  void _onSearchTick() {
    if (mounted) {
      setState(() {});
    }
  }

  void _selectTab(int index) {
    if (_selectedTab == index) {
      return;
    }
    setState(() => _selectedTab = index);
    widget.onTabChanged?.call(index);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final sheet = DecoratedBox(
      decoration: BoxDecoration(
        color: colors.layerModel,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(MSXUIConstants.radius12),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: _expandBody ? MainAxisSize.max : MainAxisSize.min,
          children: [
            _header(colors),
            if (widget.showSearch) _search(colors),
            if (_hasTabs) _tabs(colors),
            if (widget.showSteps) _steps(colors),
            _body(colors),
            if (widget.showFooter) _footer(),
          ],
        ),
      ),
    );

    if (!_expandBody) {
      return sheet;
    }
    return SizedBox(
      height: widget.maxHeight ?? _defaultMaxHeight(context),
      width: double.infinity,
      child: sheet,
    );
  }

  double _defaultMaxHeight(BuildContext context) {
    final media = MediaQuery.of(context);
    return media.size.height - media.padding.top - MSXUIConstants.px_56;
  }

  /// 顶栏：可选拖拽条，以及标题 / 副标题 / 关闭
  Widget _header(MSXColors colors) {
    final showTitleRow = _hasTitle || _hasSubtitle || widget.showClose;
    return Column(
      children: [
        if (widget.showDragHandle)
          Padding(
            padding: const EdgeInsets.only(
              top: MSXModal.dragHandleTopSpacing,
              bottom: MSXUIConstants.spacing4,
            ),
            child: Center(
              child: Container(
                key: MSXModal.dragHandleKey,
                width: MSXUIConstants.px_31,
                height: MSXUIConstants.px_3,
                decoration: BoxDecoration(
                  color: colors.borderDefault,
                  borderRadius: BorderRadius.circular(MSXUIConstants.radius999),
                ),
              ),
            ),
          ),
        if (showTitleRow)
          Padding(
            padding: EdgeInsets.fromLTRB(
              MSXUIConstants.spacing16,
              MSXUIConstants.spacing12,
              MSXUIConstants.spacing16,
              _hasTabs ? MSXUIConstants.spacing4 : MSXUIConstants.spacing8,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      top: _hasSubtitle ? 0 : MSXUIConstants.spacing4,
                    ),
                    child: _titleBlock(colors),
                  ),
                ),
                if (widget.showClose) _closeButton(colors),
              ],
            ),
          ),
      ],
    );
  }

  Widget _titleBlock(MSXColors colors) {
    if (!_hasTitle && !_hasSubtitle) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_hasTitle)
          Text(
            widget.title!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: colors.textFirst.s18W500.copyWith(height: 1.3),
          ),
        if (_hasTitle && _hasSubtitle)
          const SizedBox(height: MSXUIConstants.spacing2),
        if (_hasSubtitle)
          Text(
            widget.subtitle!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: colors.textSecond.s12W400.copyWith(height: 1.3),
          ),
      ],
    );
  }

  Widget _closeButton(MSXColors colors) {
    return GestureDetector(
      key: MSXModal.closeButtonKey,
      behavior: HitTestBehavior.opaque,
      onTap: widget.onClose,
      child: Padding(
        padding: const EdgeInsets.only(
          top: MSXUIConstants.spacing8,
          bottom: MSXUIConstants.spacing4,
        ),
        child: SizedBox(
          width: MSXUIConstants.px_16,
          height: MSXUIConstants.px_16,
          child: SvgPicture.asset(
            MSXModal.closeIcon,
            width: MSXUIConstants.px_16,
            height: MSXUIConstants.px_16,
            theme: SvgTheme(currentColor: colors.textFirst),
          ),
        ),
      ),
    );
  }

  /// 可输入搜索：40 高胶囊，20 搜索图标，有内容时显示 16 清除
  Widget _search(MSXColors colors) {
    final hasText = _searchController.text.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        MSXUIConstants.spacing16,
        MSXUIConstants.spacing12,
        MSXUIConstants.spacing16,
        MSXUIConstants.spacing4,
      ),
      child: Container(
        height: MSXUIConstants.px_40,
        padding: const EdgeInsets.symmetric(
          horizontal: MSXUIConstants.spacing12,
        ),
        decoration: BoxDecoration(
          color: colors.bgInput,
          borderRadius: BorderRadius.circular(MSXUIConstants.radius999),
        ),
        child: Row(
          children: [
            SizedBox(
              width: MSXUIConstants.px_20,
              height: MSXUIConstants.px_20,
              child: SvgPicture.asset(
                MSXModal.searchIcon,
                width: MSXUIConstants.px_20,
                height: MSXUIConstants.px_20,
                theme: SvgTheme(currentColor: colors.textThird),
              ),
            ),
            const SizedBox(width: MSXUIConstants.spacing6),
            Expanded(
              child: TextField(
                key: MSXModal.searchKey,
                controller: _searchController,
                textInputAction: TextInputAction.search,
                cursorColor: colors.textFirst,
                style: colors.textFirst.s14W400.copyWith(height: 1.3),
                onChanged: widget.onSearchChanged,
                onSubmitted: widget.onSearchSubmitted,
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  hintText: widget.searchHint ?? 'Search',
                  hintStyle: colors.textThird.s14W400.copyWith(height: 1.3),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
            if (hasText)
              GestureDetector(
                key: MSXModal.searchClearKey,
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  _searchController.clear();
                  widget.onSearchChanged?.call('');
                },
                child: SizedBox(
                  width: MSXUIConstants.px_16,
                  height: MSXUIConstants.px_16,
                  child: SvgPicture.asset(
                    MSXModal.closeIcon,
                    width: MSXUIConstants.px_16,
                    height: MSXUIConstants.px_16,
                    theme: SvgTheme(currentColor: colors.textThird),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// 下划线 Tabs：高 40、14 Medium、选中 16×3 指示条
  Widget _tabs(MSXColors colors) {
    final labels = widget.tabs!;
    return Column(
      key: MSXModal.tabsKey,
      children: [
        SizedBox(
          height: MSXUIConstants.px_40,
          child: Row(
            children: [
              Expanded(
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.only(
                    left: MSXUIConstants.spacing16,
                    right: widget.showTabFilter
                        ? MSXUIConstants.spacing8
                        : MSXUIConstants.spacing16,
                  ),
                  itemCount: labels.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(width: MSXUIConstants.spacing16),
                  itemBuilder: (context, index) {
                    return _tabItem(colors, labels[index], index);
                  },
                ),
              ),
              if (widget.showTabFilter) _tabFilter(colors),
            ],
          ),
        ),
        MSXCommonDividerLine(
          lineHeight: MSXUIConstants.px_1,
          color: colors.borderSubtle,
        ),
      ],
    );
  }

  Widget _tabItem(MSXColors colors, String label, int index) {
    final selected = index == _selectedTab;
    return GestureDetector(
      key: MSXModal.tabItemKey(index),
      behavior: HitTestBehavior.opaque,
      onTap: () => _selectTab(index),
      child: SizedBox(
        height: MSXUIConstants.px_40,
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: Text(
                  label,
                  style: (selected ? colors.textFirst : colors.textThird)
                      .s14W500
                      .copyWith(height: 1.3),
                ),
              ),
            ),
            Container(
              width: MSXUIConstants.px_16,
              height: MSXUIConstants.px_3,
              color: selected ? colors.textFirst : Colors.transparent,
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabFilter(MSXColors colors) {
    return GestureDetector(
      key: MSXModal.tabFilterKey,
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTabFilterTap,
      child: Padding(
        padding: const EdgeInsets.only(
          left: MSXUIConstants.spacing8,
          right: MSXUIConstants.spacing16,
        ),
        child: SizedBox(
          width: MSXUIConstants.px_20,
          height: MSXUIConstants.px_20,
          child: SvgPicture.asset(
            MSXModal.filterIcon,
            width: MSXUIConstants.px_20,
            height: MSXUIConstants.px_20,
            theme: SvgTheme(currentColor: colors.textFirst),
          ),
        ),
      ),
    );
  }

  /// 水平步骤条：3 高、圆角 2、段间距 2
  Widget _steps(MSXColors colors) {
    return Padding(
      key: MSXModal.stepsKey,
      padding: const EdgeInsets.symmetric(
        horizontal: MSXUIConstants.spacing16,
        vertical: MSXUIConstants.spacing8,
      ),
      child: Row(
        children: [
          for (var index = 0; index < _safeStepCount; index++) ...[
            if (index > 0) const SizedBox(width: MSXUIConstants.spacing2),
            Expanded(
              child: Container(
                key: MSXModal.stepItemKey(index),
                height: MSXUIConstants.px_3,
                decoration: BoxDecoration(
                  color: index <= _safeCurrentStep
                      ? colors.textFirst
                      : colors.borderDefault,
                  borderRadius: BorderRadius.circular(MSXUIConstants.radius2),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// 内容插槽。默认上 16 下 8；[bodyPadding] 可改成零，让子组件自己留白。
  Widget _body(MSXColors colors) {
    final content = widget.child ?? _slotPlaceholder(colors);
    final padded = Padding(
      padding: widget.bodyPadding ??
          const EdgeInsets.only(
            top: MSXUIConstants.spacing16,
            bottom: MSXUIConstants.spacing8,
          ),
      child: content,
    );

    Widget body = padded;
    if (widget.showScrollBar) {
      body = Stack(
        children: [
          padded,
          const Positioned(
            right: MSXUIConstants.spacing8,
            top: 0,
            bottom: 0,
            child: Center(
              child: _ModalScrollBar(),
            ),
          ),
        ],
      );
    }

    if (_expandBody) {
      return Expanded(child: body);
    }
    return body;
  }

  Widget _slotPlaceholder(MSXColors colors) {
    return Container(
      key: MSXModal.slotKey,
      height: 214,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(MSXUIConstants.radius8),
        border: Border.all(color: colors.primary),
      ),
    );
  }

  Widget _footer() {
    return Padding(
      padding: const EdgeInsets.all(MSXUIConstants.spacing16),
      child: KeyedSubtree(
        key: MSXModal.confirmButtonKey,
        child: MSXGeneralButton(
          label: widget.confirmText ?? 'Button',
          size: MSXGeneralButtonSize.s40,
          expanded: true,
          onTap: widget.onConfirm,
        ),
      ),
    );
  }
}

class _ModalScrollBar extends StatelessWidget {
  const _ModalScrollBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: MSXModal.scrollBarKey,
      width: MSXUIConstants.px_3,
      height: MSXUIConstants.px_28,
      decoration: BoxDecoration(
        color: context.cvColors().borderDefault,
        borderRadius: BorderRadius.circular(MSXUIConstants.radius999),
      ),
    );
  }
}

/// 弹出设计系统 Modal，从底部滑出
Future<void> showMSXModal(
  BuildContext context, {
  MSXModalStyle style = MSXModalStyle.hug,
  bool max = false,
  bool showFooter = true,
  bool showClose = true,
  bool showDragHandle = false,
  bool showSearch = false,
  String? title,
  String? subtitle,
  String? searchHint,
  String? searchText,
  TextEditingController? searchController,
  ValueChanged<String>? onSearchChanged,
  ValueChanged<String>? onSearchSubmitted,
  List<String>? tabs,
  int selectedTabIndex = 0,
  ValueChanged<int>? onTabChanged,
  bool showTabFilter = false,
  VoidCallback? onTabFilterTap,
  bool showSteps = false,
  int stepCount = 5,
  int currentStep = 0,
  Widget? child,
  String? confirmText,
  VoidCallback? onConfirm,
  VoidCallback? onClose,
  bool showScrollBar = false,
  bool barrierDismissible = true,
  EdgeInsetsGeometry? bodyPadding,
}) {
  final media = MediaQuery.of(context);
  final maxHeight =
      media.size.height - media.padding.top - MSXUIConstants.px_56;
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: context.cvColors().bgMask,
    isScrollControlled: true,
    isDismissible: barrierDismissible,
    enableDrag: showDragHandle,
    builder: (sheetContext) {
      void close() {
        Navigator.of(sheetContext).pop();
      }

      return Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: MSXModal(
          style: style,
          max: max,
          showFooter: showFooter,
          showClose: showClose,
          showDragHandle: showDragHandle,
          showSearch: showSearch,
          title: title,
          subtitle: subtitle,
          searchHint: searchHint,
          searchText: searchText,
          searchController: searchController,
          onSearchChanged: onSearchChanged,
          onSearchSubmitted: onSearchSubmitted,
          tabs: tabs,
          selectedTabIndex: selectedTabIndex,
          onTabChanged: onTabChanged,
          showTabFilter: showTabFilter,
          onTabFilterTap: onTabFilterTap,
          showSteps: showSteps,
          stepCount: stepCount,
          currentStep: currentStep,
          maxHeight: maxHeight,
          showScrollBar: showScrollBar,
          bodyPadding: bodyPadding,
          confirmText: confirmText ?? context.l10n().confirm,
          child: child,
          onConfirm: () {
            close();
            onConfirm?.call();
          },
          onClose: () {
            close();
            onClose?.call();
          },
        ),
      );
    },
  );
}
