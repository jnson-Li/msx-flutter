import 'package:msx/msx_biz/msx_user_center/msx_widget/msx_user_head_widget.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';
import 'package:msx/msx_user_center/msx_user_center_routers.dart';
import 'package:msx/msx_user_center/msx_widget/msx_message_center_tab_page.dart';
import 'package:msx/msx_user_center/msx_widget/msx_personal_data_tab_page.dart';
import 'package:msx/msx_user_center/msx_widget/msx_security_center_tab_page.dart';
import '../msx_model/msx_avatar_model.dart';

/// 账号信息页
class MSXUserAccountInfoPage extends StatefulWidget {
  const MSXUserAccountInfoPage({super.key, this.showLoginOutBtn = true,this.pageIndex = 0});

  final bool showLoginOutBtn;
  final int pageIndex;

  @override
  State<StatefulWidget> createState() {
    return MSXUserAccountInfoPageState();
  }
}

class MSXUserAccountInfoPageState extends State<MSXUserAccountInfoPage>
    with TickerProviderStateMixin {
  late TabController _tabController;
  MSXUserInfoModel? _userInfoModel = MSXUserInfoManager().getUserInfo();

  /// 默认头像列表
  MSXCopyTradeSysAvatarTagsConfig? avatarConfig;

  late final List<Widget> _cachedPages;

  final GlobalKey _tabBarKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this, initialIndex: widget.pageIndex);

    _cachedPages = [
      MSXPersonalDataTabPage(showLoginOutBtn: widget.showLoginOutBtn, userInfoModel: _userInfoModel),
      const MSXSecurityCenterTabPage(),
      const MSXMessageCenterTabPage(),
    ];

    getUserInfo();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    List<String> tabTitles = [
      context.l10n().personal_data,
      context.l10n().center_security_center,
      context.l10n().message_center,
    ];

    return Scaffold(
      appBar: MSXJCAppBar(title: context.l10n().user_center_title),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: _buildUserProfileSection(),
          ),
          SizedBox(
            height: 44,
            child: Align(
              alignment: Alignment.bottomLeft,
              child: TabBar(
                key: _tabBarKey,
                controller: _tabController,
                dividerHeight: 0,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                indicatorWeight: 2,
                labelPadding: const EdgeInsets.only(left: 16),
                labelColor: context.cvColors().textFirst,
                unselectedLabelColor: context.cvColors().textThird,
                labelStyle: context.cvColors().textFirst.s16W500,
                unselectedLabelStyle: context.cvColors().textThird.s16W500,
                indicator: const MSXJCCustomIndicator(radius: 1),
                physics: const ClampingScrollPhysics(),
                onTap: (index) {
                  _handleTabTap(index, tabTitles.length);
                },
                tabs: tabTitles.map((title) => Tab(text: title)).toList(),
              ),
            ),
          ),
          // Padding(
          //   padding: const EdgeInsets.only(bottom: 8),
          //   child: MSXCommonDividerLine(color: context.cvColors().borderSubtle),
          // ),
          const SizedBox(height: 15,),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              physics: const ClampingScrollPhysics(),
              children: _cachedPages,
            ),
          ),
        ],
      ),
    );
  }

  void _handleTabTap(int index, int totalTabs) {
    if (index == totalTabs - 1) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _ensureLastTabVisibleOptimized();
      });
    }
  }

  /// 最后一个 tab 可见
  void _ensureLastTabVisibleOptimized() {
    if (!mounted) return;

    try {
      final RenderBox? tabBarRenderBox = _tabBarKey.currentContext?.findRenderObject() as RenderBox?;
      if (tabBarRenderBox == null) return;
      final tabBarWidth = tabBarRenderBox.size.width;
      final screenWidth = MediaQuery.of(context).size.width;
      if (tabBarWidth <= screenWidth) return;
      final scrollableState = Scrollable.of(_tabBarKey.currentContext!);
      final scrollController = scrollableState.widget.controller;
      if (scrollController == null) return;

      // 计算需要滚动的距离
      final maxScrollExtent = scrollController.position.maxScrollExtent;
      final currentOffset = scrollController.offset;

      // 只有当前没有滚动到最右边时才执行滚动
      if (currentOffset < maxScrollExtent) {
        // 使用更平滑的动画参数
        scrollController.animateTo(
          maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    } catch (e) {
    }
  }

  /// 用户头像和名称区域
  Widget _buildUserProfileSection() {
    String userName = MSXUserInfoManager().getUserInfo()?.nickName ?? '';
    String email = MSXUserInfoManager().getUserInfo()?.email ?? '';
    String maskedEmail = _maskEmail(email);
    return Column(
      children: [
        _buildAvatarSection(),
        const SizedBox(height: 12),
        // 用户名
        Text(
          userName,
          textAlign: TextAlign.center,
          style: context.cvColors().textFirst.s16W500,
        ),
        if (maskedEmail.isNotEmpty) ...[
          const SizedBox(height: 4),
          // 脱敏邮箱
          Text(
            maskedEmail,
            textAlign: TextAlign.center,
            style: context.cvColors().textSecond.s12W400,
          ),
        ],
      ],
    );
  }

  /// 头像 + 右下角铅笔编辑图标
  Widget _buildAvatarSection() {
    return GestureDetector(
      onTap: () {
        MSXUserCenterRouters.editAccountInfoPage(context);
      },
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          MSXUserHeadWidget(
            imageUrl: MSXUserInfoManager().getUserInfo()?.headImgUrl,
            size: 64,
          ),
          // 右下角铅笔编辑图标
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: context.cvColors().bgFirst,
                shape: BoxShape.circle,
                border: Border.all(
                  width: 1,
                  color: context.cvColors().borderSubtle,
                ),
              ),
              child: Center(
                child: SvgPicture.asset(
                  ImagesIconAsset.assetSvgEditSimpleLine,
                  width: 16,
                  height: 16,
                  fit: BoxFit.fill,
                  colorFilter: ColorFilter.mode(
                    context.cvColors().textFirst,
                    BlendMode.srcATop,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 邮箱脱敏：保留前3位和@后域名，中间用***替代
  String _maskEmail(String email) {
    if (email.isEmpty || !email.contains('@')) return email;
    final parts = email.split('@');
    final localPart = parts[0];
    final domain = parts[1];
    if (localPart.length <= 3) return '***@$domain';
    return '${localPart.substring(0, 3)}***@$domain';
  }

  // 数据获取方法
  void getUserInfo() {
    MSXUserInfoManager().getUserInfoFromApi().then((value) {
      if (mounted) {
        setState(() {
          _userInfoModel = value;
        });
      }
    }).catchError((error) {
    });
  }

}
