import 'package:lifecycle/lifecycle.dart';
import 'package:msx/msx_common/msx_common_export.dart';

/// APP 首页TAB
class MSXJCApplicationPage extends StatefulWidget {
  const MSXJCApplicationPage({super.key});

  @override
  State<MSXJCApplicationPage> createState() => MSX_JCApplicationPageState();
}

class MSX_JCApplicationPageState extends State<MSXJCApplicationPage>
    with SingleTickerProviderStateMixin, LifecycleAware, LifecycleMixin {
  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Container();
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.visible:
        ///刷新页面
        break;
      default:
    }
  }
}
