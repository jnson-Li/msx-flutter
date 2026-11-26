library;

/// 插件接口
export 'src/mana_pluggable.dart' show ManaPluggable;

/// 插件管理
export 'src/mana_plugin_manager.dart' show ManaPluginManager, ManaPluginEvent;
export 'src/mana_widget.dart' show ManaWidget, manaRootKey, manaOverlayKey;

/// 内置插件
export 'src/plugins/plugins.dart';
export 'src/plugins/mana_fps_monitor/rendered_fps.dart' show manaRenderedFps;

/// 工具
export 'src/utils/hit_test_utils.dart' show HitTestUtils;

/// 内置组件
export 'src/widgets/check_icon_button.dart' show CheckIconButton;

/// 内置组件
export 'src/widgets/mana_floating_window.dart'
    show ManaFloatingWindow, PositionType;
