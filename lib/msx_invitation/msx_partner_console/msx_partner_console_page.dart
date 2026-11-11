import 'package:extended_tabs/extended_tabs.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_controller_scope.dart';
import 'package:msx/msx_invitation/msx_partner_console/msx_partner_console_menu.dart';
import 'package:msx/msx_invitation/msx_partner_console/msx_partner_console_shell_controller.dart';
import 'package:msx/msx_invitation/msx_partner_console/msx_partner_console_tab_content.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';
import 'package:msx/msx_widgets/msx_divider_line.dart';
import 'package:msx/msx_widgets/msx_tabs.dart';

/// 合伙人管理后台外壳页：一级模块 Tab + 模块页，多页模块在模块页内再放二级 Tab + 二级页。
///
/// 交互与行情页一致：Tab 指示线和文字颜色跟随手指；二级页滑到首尾后继续拖动会带动一级页。
class MSXPartnerConsolePage extends StatelessWidget {
  const MSXPartnerConsolePage({
    super.key,
    this.initialTab = MSXConsoleTab.dashboard,
  });

  final MSXConsoleTab initialTab;

  static const moduleTabsKey = Key('partner_console_module_tabs');
  static const subTabsKey = Key('partner_console_sub_tabs');

  static Key moduleTabKey(MSXConsoleModule module) =>
      Key('partner_console_module_tab_${module.id}');

  static Key subTabKey(MSXConsoleTab tab) =>
      Key('partner_console_sub_tab_${tab.id}');

  static Key tabSlotKey(MSXConsoleTab tab) =>
      Key('partner_console_tab_slot_${tab.id}');

  @override
  Widget build(BuildContext context) {
    return MSXConsoleControllerScope<MSXPartnerConsoleShellController>(
      create: () => MSXPartnerConsoleShellController(initialTab: initialTab),
      builder: (context, controller) => Scaffold(
        backgroundColor: context.cvColors().bgFirst,
        appBar: MSXJCAppBar(title: context.l10n().partner_console_title),
        body: _ConsoleTabsBody(shell: controller),
      ),
    );
  }
}

/// 持有一级、二级 TabController，并与外壳 Controller 的当前页双向同步。
///
/// 滑动或点击 Tab 时由 TabController 回写当前页；页面内跳转修改当前页时，
/// 先把目标模块的二级位置定好，再切一级，保证一级切换动画落在正确的二级页上。
class _ConsoleTabsBody extends StatefulWidget {
  const _ConsoleTabsBody({required this.shell});

  final MSXPartnerConsoleShellController shell;

  @override
  State<_ConsoleTabsBody> createState() => _ConsoleTabsBodyState();
}

class _ConsoleTabsBodyState extends State<_ConsoleTabsBody>
    with TickerProviderStateMixin {
  late final TabController _moduleController;

  /// 每个多页模块各自的二级 TabController，切走后保留该模块停留的二级页。
  final Map<MSXConsoleModule, TabController> _subControllers = {};
  late final Worker _currentWorker;

  MSXPartnerConsoleShellController get _shell => widget.shell;

  @override
  void initState() {
    super.initState();
    final initial = _shell.current.value;
    _moduleController = TabController(
      length: MSXConsoleModule.values.length,
      initialIndex: initial.module.index,
      vsync: this,
    )..addListener(_onModuleChanged);
    for (final module in MSXConsoleModule.values) {
      if (!module.hasSubTabs) {
        continue;
      }
      _subControllers[module] = TabController(
        length: module.tabs.length,
        initialIndex:
            module == initial.module ? module.tabs.indexOf(initial) : 0,
        vsync: this,
      )..addListener(() => _onSubChanged(module));
    }
    _currentWorker = ever<MSXConsoleTab>(_shell.current, _syncFromShell);
  }

  @override
  void dispose() {
    _currentWorker.dispose();
    _moduleController.dispose();
    for (final controller in _subControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  /// TabController 当前指向的二级页：一级所在模块 + 该模块的二级位置。
  MSXConsoleTab get _tabOfControllers {
    final module = MSXConsoleModule.values[_moduleController.index];
    final sub = _subControllers[module];
    return sub == null ? module.defaultTab : module.tabs[sub.index];
  }

  /// 正在按外壳当前页驱动 TabController，期间产生的回调不回写，避免把目标页改回旧页。
  bool _syncingFromShell = false;

  /// 滑动或点击一级 Tab 后回写外壳当前页；值未变化时 Rx 不会重复通知。
  void _onModuleChanged() {
    if (!_syncingFromShell) {
      _shell.selectTab(_tabOfControllers);
    }
  }

  /// 只有当前一级模块的二级切换才回写；其他模块的二级位置仅作为下次进入时的落点。
  void _onSubChanged(MSXConsoleModule module) {
    if (!_syncingFromShell && _moduleController.index == module.index) {
      _shell.selectTab(_tabOfControllers);
    }
  }

  /// 外壳当前页由页面内跳转改变时，驱动 TabController 切到目标页并收起键盘。
  void _syncFromShell(MSXConsoleTab tab) {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!mounted || tab == _tabOfControllers) {
      return;
    }
    _syncingFromShell = true;
    try {
      final sub = _subControllers[tab.module];
      final subIndex = tab.module.tabs.indexOf(tab);
      if (sub != null && sub.index != subIndex) {
        if (_moduleController.index == tab.module.index) {
          sub.animateTo(subIndex);
        } else {
          sub.index = subIndex;
        }
      }
      if (_moduleController.index != tab.module.index) {
        _moduleController.animateTo(tab.module.index);
      }
    } finally {
      _syncingFromShell = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    return Column(
      children: [
        _ConsoleTabBar(
          key: MSXPartnerConsolePage.moduleTabsKey,
          controller: _moduleController,
          size: MSXTabsSize.size16,
          showIndicator: true,
          tabs: [
            for (final module in MSXConsoleModule.values)
              Tab(
                key: MSXPartnerConsolePage.moduleTabKey(module),
                text: module.label(l10n),
              ),
          ],
        ),
        const MSXCommonDividerLine(lineHeight: MSXUIConstants.px_0_5),
        Expanded(
          child: ExtendedTabBarView(
            controller: _moduleController,
            physics: const LessSpringClampingScrollPhysics(),
            children: [
              for (final module in MSXConsoleModule.values)
                _ModulePage(
                  module: module,
                  subController: _subControllers[module],
                  shell: _shell,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 一级模块页：单页模块直接展示内容；多页模块展示二级 Tab 和可横滑的二级页。
///
/// 二级页滑到首尾后继续拖动，由 ExtendedTabBarView 的 link 带动一级页切换。
class _ModulePage extends StatefulWidget {
  const _ModulePage({
    required this.module,
    required this.subController,
    required this.shell,
  });

  final MSXConsoleModule module;
  final TabController? subController;
  final MSXPartnerConsoleShellController shell;

  @override
  State<_ModulePage> createState() => _ModulePageState();
}

class _ModulePageState extends State<_ModulePage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final subController = widget.subController;
    if (subController == null) {
      return _TabSlot(
        key: MSXPartnerConsolePage.tabSlotKey(widget.module.defaultTab),
        tab: widget.module.defaultTab,
        shell: widget.shell,
      );
    }
    final l10n = context.l10n();
    final tabs = widget.module.tabs;
    return Column(
      children: [
        _ConsoleTabBar(
          key: MSXPartnerConsolePage.subTabsKey,
          controller: subController,
          size: MSXTabsSize.size14,
          showIndicator: false,
          tabs: [
            for (final tab in tabs)
              Tab(
                key: MSXPartnerConsolePage.subTabKey(tab),
                text: tab.label(l10n),
              ),
          ],
        ),
        Expanded(
          child: ExtendedTabBarView(
            controller: subController,
            physics: const LessSpringClampingScrollPhysics(),
            children: [
              for (final tab in tabs)
                _TabSlot(
                  key: MSXPartnerConsolePage.tabSlotKey(tab),
                  tab: tab,
                  shell: widget.shell,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 后台 Tab 栏：字号、间距沿用设计系统 MSXTabs，选中与未选中只区分颜色，不放大文字。
///
/// 基于 TabBar，指示线位置和文字颜色随 TabController 动画连续变化，超出宽度时自动滚动选中项。
class _ConsoleTabBar extends StatelessWidget {
  const _ConsoleTabBar({
    super.key,
    required this.controller,
    required this.size,
    required this.showIndicator,
    required this.tabs,
  });

  final TabController controller;
  final MSXTabsSize size;
  final bool showIndicator;
  final List<Tab> tabs;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final visual = MSXTabsVisual.resolve(size);
    final halfGap = visual.gap / 2;
    return SizedBox(
      height: visual.barHeight,
      width: double.infinity,
      child: TabBar(
        controller: controller,
        tabs: [
          for (final tab in tabs)
            Tab(key: tab.key, text: tab.text, height: visual.barHeight),
        ],
        tabAlignment: TabAlignment.start,
        isScrollable: true,
        dividerHeight: 0,
        indicatorWeight: 0,
        indicator: showIndicator
            ? MSXJCCustomIndicator(
                indWidth: MSXTabs.underlineWidth,
                indHeight: MSXTabs.underlineHeight,
                radius: 1,
                color: colors.textFirst,
              )
            : const BoxDecoration(),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        splashFactory: NoSplash.splashFactory,
        padding: EdgeInsets.symmetric(
          horizontal: MSXUIConstants.spacing16 - halfGap,
        ),
        labelPadding: EdgeInsets.symmetric(horizontal: halfGap),
        labelColor: colors.textFirst,
        unselectedLabelColor: colors.textThird,
        labelStyle: visual.labelStyle(colors.textFirst),
        unselectedLabelStyle: visual.labelStyle(colors.textThird),
      ),
    );
  }
}

/// 单个二级页的容器。滑走后保持存活，用于保留页面状态和 Controller。
class _TabSlot extends StatefulWidget {
  const _TabSlot({super.key, required this.tab, required this.shell});

  final MSXConsoleTab tab;
  final MSXPartnerConsoleShellController shell;

  @override
  State<_TabSlot> createState() => _TabSlotState();
}

class _TabSlotState extends State<_TabSlot> with AutomaticKeepAliveClientMixin {
  late final Widget _content = buildConsoleTabContent(widget.tab, widget.shell);

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return _content;
  }
}
