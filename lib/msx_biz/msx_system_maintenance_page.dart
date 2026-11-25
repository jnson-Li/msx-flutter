
import 'dart:io';

import 'package:lifecycle/lifecycle.dart';

import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_home_model.dart';
import 'package:msx/generated/jc_assets.dart';

/// 系统维护页面
class MSXSystemMaintenancePage extends StatefulWidget {
  const MSXSystemMaintenancePage({super.key, this.serverStatusModel});

  final MSXServerStatusModel? serverStatusModel;
  @override
  State<MSXSystemMaintenancePage> createState() => MSX_SystemMaintainPageState();
}

class MSX_SystemMaintainPageState extends State<MSXSystemMaintenancePage> with LifecycleAware, LifecycleMixin{

  final _repository = MSXHomeRepository();

  MSXServerStatusModel? _serverStatusModel;

  late MSXHostAppRepository hostAppRepository;

  int _lastBackClickTimeMS = 0;
  @override
  void initState() {
    super.initState();
    _serverStatusModel = widget.serverStatusModel;
    hostAppRepository = MSXHostAppRepository();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvoked: (b) async {
        if(Platform.isAndroid){
          final currentTime = DateTime.now().millisecondsSinceEpoch;
          if (currentTime - _lastBackClickTimeMS > 2000) {
            XCMToast.warning(context.l10n().click_double_exit);
            _lastBackClickTimeMS = currentTime;
          }else {
            hostAppRepository.hostAppInfoApi.moveTaskToBackGround();
          }
        }
      },
      child: Scaffold(
        body: _buildBody(context),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    return Container(
      color: const Color(0xFF121212),
      child: Center(
        child: Stack(
          children: [
            Image.asset(MsximageAsset.assetWebpMsxHomeIconSystemBg),
            Positioned(
                left: 0,
                right: 0,
                top: 0,
                bottom: 0,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Image.asset('assets/home/msx_icon_system_logo.webp',width: 180,height: 180,),
                    const SizedBox(height: 20,),
                    Text(context.l10n().system_maintain_title,textAlign:TextAlign.center,style: context.h1().copyWith(color: Colors.white)),
                    const SizedBox(height: 20,),
                    Text('${context.l10n().system_maintain_time}${_serverStatusModel?.endTime ?? ''}',textAlign:TextAlign.center,style: context.h4().copyWith(color: const Color(0xFF999999))),
                    const SizedBox(height: 20,),
                    InkWell(
                      onTap: (){
                        _getServerStatus(isActiveRefresher: true);
                      },
                      child: Image.asset(MsximageAsset.assetWebpMsxHomeIconRefresh,width: 20,height: 20,),)
                  ],
                )),
          ],
        ),
      ),
    );
  }

  void _getServerStatus({bool? isActiveRefresher}) {
    _repository.serverStatus().then((value) {
       if(value?.flag != true){
         context.popHybrid();
       }
      if(isActiveRefresher == true){
        XCMToast.success(context.l10n().jc_operation_successful);
      }
        setState(() {
          _serverStatusModel = value;
        });
    });
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    if(event == LifecycleEvent.visible){
      _getServerStatus();
    }
  }
}
