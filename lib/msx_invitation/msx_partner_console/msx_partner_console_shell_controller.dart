import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_keyword_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/msx_partner_console_menu.dart';

/// 合伙人后台外壳的导航状态：当前二级页、各模块上次停留的二级页。
///
/// 隐藏的二级页不会成为当前页，传入时回落到所属模块的默认页。
class MSXPartnerConsoleShellController extends GetxController {
  MSXPartnerConsoleShellController({
    MSXConsoleTab initialTab = MSXConsoleTab.dashboard,
  }) : current = initialTab.visible.obs {
    _lastTabOfModule[initialTab.module] = initialTab.visible;
  }

  final Rx<MSXConsoleTab> current;

  final Map<MSXConsoleModule, MSXConsoleTab> _lastTabOfModule = {};

  MSXConsoleModule get currentModule => current.value.module;

  /// 切换一级模块时回到该模块上次停留的二级页，首次进入用模块默认页。
  void selectModule(MSXConsoleModule module) {
    selectTab(_lastTabOfModule[module] ?? module.defaultTab);
  }

  void selectTab(MSXConsoleTab tab) {
    final target = tab.visible;
    _lastTabOfModule[target.module] = target;
    current.value = target;
  }

  /// 跨页面带搜索关键词跳转，例如直属直客「查看订单」打开合约订单并预填 UID。
  ///
  /// 关键词按二级页暂存，目标页面创建或已存在时通过 [takeKeyword] 取走，只生效一次。
  final RxMap<MSXConsoleTab, String> pendingKeywords =
      <MSXConsoleTab, String>{}.obs;

  void openWithKeyword(MSXConsoleTab tab, String keyword) {
    pendingKeywords[tab] = keyword;
    selectTab(tab);
  }

  String? takeKeyword(MSXConsoleTab tab) => pendingKeywords.remove(tab);

  /// 供目标页面读取和监听某个二级页的跳转关键词。
  MSXConsoleKeywordSource keywordSourceOf(MSXConsoleTab tab) =>
      _ShellKeywordSource(this, tab);
}

class _ShellKeywordSource implements MSXConsoleKeywordSource {
  _ShellKeywordSource(this._shell, this._tab);

  final MSXPartnerConsoleShellController _shell;
  final MSXConsoleTab _tab;

  @override
  String? takeKeyword() => _shell.takeKeyword(_tab);

  @override
  void Function() listen(VoidCallback onKeyword) {
    final worker = ever<Map<MSXConsoleTab, String>>(
      _shell.pendingKeywords,
      (pending) {
        if (pending.containsKey(_tab)) {
          onKeyword();
        }
      },
    );
    return worker.dispose;
  }
}
