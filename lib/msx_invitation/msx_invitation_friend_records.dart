import 'package:msx/msx_apis/msx_invitation/msx_invitation_repository.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:msx/msx_invitation/msx_model/msx_invitation_model.dart';

class MSXInvitationFriendRecord extends ConsumerStatefulWidget{
  const MSXInvitationFriendRecord({super.key});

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
        if (!mounted) return;
        setState(() {
          _profileInfo = value;
        });
      }).onError((error, stackTrace) {
        // 失败提示由请求层统一弹出；角色未知时按普通用户字段展示比例
        debugPrint("好友记录页获取用户返佣信息失败 errorType=${error.runtimeType}");
      });
    }
  }
  void _refreshInvitationFriends(){
    if (MSXUserInfoManager().isLogin()) {
      _invitationRepository.getInvitationFriends(limite,  null).then((value) {
        if (!mounted) return;
        _hasNextPage=value?.hasNext??false;
        setState(() {
          _invitationFriend=value?.items??[];
        });
        _finishLoad();
      }).onError((error, stackTrace) {
        debugPrint("刷新被邀请人列表失败 errorType=${error.runtimeType}");
        if (!mounted) return;
        _refreshController.refreshFailed();
        _finishLoad();
      });

    }
  }

  @override
  Widget build(BuildContext context) {
   // 列表项固定高度：6 行内容 + 5 个行间距 + 上下内边距 + 分割线，合伙人与普通用户一致
   const double height = _rowCount * _rowHeight + (_rowCount - 1) * _rowGap + _itemVerticalPadding * 2 + 1;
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
        if (!mounted) return;
        _hasNextPage=value?.hasNext??false;
        setState(() {
          _invitationFriend.addAll(value?.items??[]);
        });
        _finishLoad();
      }).onError((error, stackTrace) {
        // 加载更多失败使用 loadFailed，保持下拉刷新状态不受影响
        debugPrint("加载更多被邀请人失败 errorType=${error.runtimeType}");
        if (!mounted) return;
        _refreshController.loadFailed();
      });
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

  // 邀请记录列表项布局常量，用于计算 ListView 固定行高，修改行数或间距时需同步
  static const int _rowCount = 6;
  static const double _rowHeight = 20;
  static const double _rowGap = 8;
  static const double _itemVerticalPadding = 16;

  //好友列表子项：好友 ID、加入时间、我的/好友返佣（合约/现货）、账户状态、是否交易
  Widget getFriendList(int index){
    final item = _invitationFriend[index];
    // 合伙人读取实际返佣率字段，普通用户读取份额字段；角色未知（用户信息未返回）时按普通用户处理
    final isPartner = _profileInfo?.isPartner == true;
    // 字段字典未保证以下字段非空，缺失时按「-- / 正常 / 否」展示，避免强制解包导致列表崩溃
    final rows = <MapEntry<String, String>>[
      MapEntry(context.l10n().friend_id, item?.userId?.toString() ?? '--'),
      MapEntry(context.l10n().invitation_record_join_time, _formatRegTime(item?.regTime)),
      MapEntry(context.l10n().invitation_plan_my_rebate_future_spot,
          item?.getSelfFutureSpotRateText(isPartner: isPartner) ?? '--/--'),
      MapEntry(context.l10n().invitation_plan_friend_rebate_future_spot,
          item?.getFriendFutureSpotRateText(isPartner: isPartner) ?? '--/--'),
      MapEntry(
          context.l10n().invitation_record_account_status,
          (item?.isLoginLimit ?? false)
              ? context.l10n().invitation_friend_item_state_prohibit
              : context.l10n().invitation_friend_item_state_normal),
      MapEntry(context.l10n().invitation_firend_item_trade,
          (item?.isTrade ?? false) ? context.l10n().yes : context.l10n().no),
    ];
    assert(rows.length == _rowCount);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0) const SizedBox(height: _rowGap),
          getFirendItem(rows[i].key, rows[i].value),
        ],
      ],
    ).intoPadding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: _itemVerticalPadding));
  }

  String _formatRegTime(int? regTime) => regTime == null ? '--' : formatTime(regTime);

  Widget getFirendItem(String title,String content){
    return  SizedBox(
      height: _rowHeight,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // 标签过长时单行省略，避免在固定行高内折行被裁切
          Expanded(child: Text(title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.cvColors().textSecond.s14W400)),
          const SizedBox(width: 12),
          Text(
              content,
              style: context.cvColors().textFirst.s14W500
              ),
        ],
      ),
    );
  }

}