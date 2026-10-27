import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_invitation/msx_invitation_repository.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:msx/msx_invitation/msx_invitation_provider.dart';
import 'package:msx/msx_invitation/msx_model/msx_invitation_model.dart';

class MSXInvitationFriendRecord extends ConsumerStatefulWidget{

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSXInvitationFriendsRecordState();

}

class MSXInvitationFriendsRecordState extends ConsumerState<MSXInvitationFriendRecord>{
  List<MSXInvitationFriendItem?> _invitationFriend=[];
  final _invitationRepository = MSXInvitationRepository();
  late bool _hasNextPage = false;
  final RefreshController _refreshController =
  RefreshController(initialRefresh: false);
  final int limite=10;
  MSXProfileInfo? _profileInfo; // 用户信息

  @override
  void initState() {
    super.initState();
    _getUserInfo();
    _refreshInvitationFriends();
    _refreshController.loadNoData();
  }

  void _getUserInfo() {
    // 获取用户信息，包括 isPartner 状态
    if (MSXUserInfoManager().isLogin()) {
      _invitationRepository.getProfileInfo().then((value) {
        setState(() {
          _profileInfo = value;
        });
      }).onError((error, stackTrace) {
        // 处理错误
      });
    }
  }
  void _refreshInvitationFriends(){
    if (MSXUserInfoManager().isLogin()) {
      _invitationRepository.getInvitationFriends(limite,  null).then((value) {
        _hasNextPage=value?.hasNext??false;
        setState(() {
          _invitationFriend=value?.items??[];
        });
        _finishLoad();
      }).onError((error, stackTrace) {
        _refreshController.refreshFailed();
        _finishLoad();
      });

    }
  }

  @override
  Widget build(BuildContext context) {
   double height = _profileInfo?.isPartner == true ? 198 : 170;
   return Scaffold(
       appBar: MSXJCAppBar(
         title: context.l10n().invitation_records,
       ),
       body: SmartRefresher(
       controller: _refreshController,
       enablePullUp: _hasNextPage,
       enablePullDown: MSXUserInfoManager().isLogin()?true:false,
       onRefresh: _refreshInvitationFriends,
       onLoading: _loadInvitationFriends,
       child:_invitationFriend.isEmpty? const MSXEmptyDataWidget():
       ListView.builder(
         itemExtent: height,
         itemCount: _invitationFriend.length,
         itemBuilder: (BuildContext context,index){
           return Column(
             children: [
               getFriendList(index),
               MSXCommonDividerLine(color: context.cvColors().divideSecondLine,),
             ],
           );
       },
       ),
     ),
   );
  }

  void _loadInvitationFriends(){
    if(MSXUserInfoManager().isLogin()) {
      var id = (_invitationFriend.last as MSXInvitationFriendItem).id;
      _invitationRepository.getInvitationFriends(
          limite,id).then((value) {
        _hasNextPage=value?.hasNext??false;
        setState(() {
          _invitationFriend.addAll(value?.items??[]);
        });
        _finishLoad();
      }).onError((error, stackTrace) {
        _refreshController.refreshFailed();
        _finishLoad();
      });;
    }
  }

  _finishLoad() {
    if (_refreshController.isLoading) {
      _refreshController.loadComplete();
    }
    if (_refreshController.isRefresh) {
      _refreshController.refreshCompleted();
    }
  }

  //好友列表子项
  Widget getFriendList(int index){
    return  Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          getFirendItem(context.l10n().invitation_firend_item_id, _invitationFriend[index]!.userId.toString()),
          const SizedBox(height: 12,),
          // 根据 isPartner 状态显示不同的返佣比例
          if (_profileInfo?.isPartner == true) ...[
            // 合伙人模式：显示现货和合约返佣比例
            getFirendItem(context.l10n().invitation_partner_list_spot, '${_partnerValue(_invitationFriend[index]?.selfSpotCommissionRate)}/${_partnerValue(_invitationFriend[index]?.inviteeSpotCommissionRate)}'),
            const SizedBox(height: 8,),
            getFirendItem(context.l10n().invitation_partner_list_future, '${_partnerValue(_invitationFriend[index]?.selfFuturesCommissionRate)}/${_partnerValue(_invitationFriend[index]?.inviteeFuturesCommissionRate)}'),
          ] else ...[
            // 普通用户模式：显示原有的返佣比例
            getFirendItem(context.l10n().invitation_firend_item_rebate_ratio, '${_transValue(_invitationFriend[index]?.selfCommissionRate)}/${_transValue(_invitationFriend[index]?.inviteeCommissionRate)}'),
          ],
          const SizedBox(height: 8,),
          getFirendItem(context.l10n().invitation_firend_item_trade, _invitationFriend[index]!.isTrade! ? context.l10n().yes:context.l10n().no),
          const SizedBox(height: 8,),
          getFirendItem(context.l10n().reg_time , formatTime(_invitationFriend[index]!.regTime!)),
          const SizedBox(height: 8,),
          getFirendItem(context.l10n().welfare_center_coupon_status, _invitationFriend[index]!.isLoginLimit! ?context.l10n().invitation_friend_item_state_prohibit:context.l10n().invitation_friend_item_state_normal),
        ],
      ).intoPadding(padding:const EdgeInsets.only(left: 20, right: 20,top: 16,bottom: 16));
  }

  //接口返回的数据转换成ui展示的数据
  String _transValue(double? value) {
    final invitationCommissionRate = ref.watch(invitationCommissionRateTextProvider);
    final rate = invitationCommissionRate.toDouble() * (value ?? 0) * 100;
    return "${rate.toString().toPercentsString(scale: 2, mode: MSXRoundingMode.truncate) ?? "--"}%";
  }

  //接口返回的数据转换成ui展示的数据
  String _partnerValue(double? value) {
    final rate = (value ?? 0) * 100;
    return "${rate.toString().toPercentsString(scale: 2, mode: MSXRoundingMode.truncate) ?? "--"}%";
  }
  
  Widget getFirendItem(String title,String content){
    return  SizedBox(
      height: 20,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(child: Text(title,
              style: context.font14().copyWith(
                  color: context.cvColors().textSecond,
                  fontWeight: MSXUIConstants.fontWeight400))),
          Text(
              content,
              style: context.font14().copyWith(
                  color: context.cvColors().textFirst,
                fontWeight: MSXUIConstants.fontWeight500
              )),
        ],
      ),
    );
  }

}