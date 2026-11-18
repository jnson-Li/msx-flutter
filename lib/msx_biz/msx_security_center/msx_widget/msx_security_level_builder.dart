import 'package:msx/msx_common/msx_common_export.dart';
import '../msx_state/msx_security_level_state.dart';

/// 同一路由上的各等级展示共用状态；请求始终在生命周期内启动。
class MSXSecurityLevelBuilder extends StatefulWidget {
  const MSXSecurityLevelBuilder({super.key, required this.builder, this.state});
  final Widget Function(BuildContext, MSXSecurityLevelSnapshot?) builder;
  final MSXSecurityLevelState? state;

  @override
  State<MSXSecurityLevelBuilder> createState() =>
      _MSXSecurityLevelBuilderState();
}

class _MSXSecurityLevelBuilderState extends State<MSXSecurityLevelBuilder>
    with LifecycleAware, LifecycleMixin {
  late final state = widget.state ?? MSXSecurityLevelState.instance;

  @override
  void initState() {
    super.initState();
    state.attach();
    _refreshWhenMounted();
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    if (event == LifecycleEvent.visible) _refreshWhenMounted();
  }

  void _refreshWhenMounted() {
    Future.microtask(() {
      if (mounted) state.refresh();
    });
  }

  @override
  void dispose() {
    state.detach();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: state,
        builder: (context, _) => widget.builder(context, state.snapshot),
      );
}
