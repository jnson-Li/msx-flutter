import 'package:flick_video_player/flick_video_player.dart';
import 'package:video_player/video_player.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_widget/msx_circle_indicator_widget.dart';

class MSXAutoDepositDialogWidget extends StatefulWidget {
  final ValueChanged<int>? onTabChanged;
  final int index;

  const MSXAutoDepositDialogWidget({
    Key? key,
    this.onTabChanged,
    this.index = 0,
  }) : super(key: key);

  @override
  MSX_AutoDepositDialogWidgetState createState() => MSX_AutoDepositDialogWidgetState();
}

class MSX_AutoDepositDialogWidgetState extends State<MSXAutoDepositDialogWidget> {
  int _selectedIndex = 0;
  FlickManager? flickManager;

  @override
  void initState() {
    flickManager = initPlayManager();
    super.initState();
    _selectedIndex = widget.index;
  }

  @override
  void dispose() {
    flickManager?.dispose();
    super.dispose();
  }

  /// 初始化播放管理器
  FlickManager initPlayManager() {
    return FlickManager(
      videoPlayerController: VideoPlayerController.networkUrl(
        Uri.parse(_getVideoUrl()),
      ),
      autoPlay: false,
    );
  }

  /// 获取教程视频Url
  String _getVideoUrl() {
    String language = MSXAppInfoManager().appInfo?.lang ?? '';
    switch (language) {
      case 'zh_TW':
      case 'zh_CN':
        return "https://web.webstatic.cc/video/crypto_assets_profile_cn.mp4";
      default:
        return "https://web.webstatic.cc/video/crypto_assets_profile_en.mp4";
    }
  }

  // 构建Tab选择器
  Widget _buildTabSelector() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: context.cvColors().bgSecond,
        borderRadius: BorderRadius.circular(6),
      ),
      padding: const EdgeInsets.all(2),
      child: Row(
        children: [
          // Override Tab
          Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _selectedIndex = 0;
                });
                widget.onTabChanged?.call(0);
              },
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  color: _selectedIndex == 0 ? context.cvColors().bgFirst : Colors.transparent,
                ),
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(
                  context.l10n().safety_wallet_overview,
                  textAlign: TextAlign.center,
                  style: context.font14().copyWith(
                      color: _selectedIndex == 0
                          ? context.cvColors().textFirst
                          : context.cvColors().textThird,
                      fontWeight: FontWeight.w500),
                ),
              ),
            ),
          ),
          // FAQ Tab
          Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _selectedIndex = 1;
                });
                widget.onTabChanged?.call(1);
              },
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  color: _selectedIndex == 1 ? context.cvColors().bgFirst : Colors.transparent,
                ),
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(
                  context.l10n().safety_wallet_faq,
                  textAlign: TextAlign.center,
                  style: context.font14().copyWith(
                      color: _selectedIndex == 1
                          ? context.cvColors().textFirst
                          : context.cvColors().textThird,
                      fontWeight: FontWeight.w500),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFirstTabContent() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 视频教程
          _buildVideoTutorials(),
          const SizedBox(height: 16),
          MSXCircleIndicatorWidget(text: context.l10n().safety_wallet_override_content1),
          const SizedBox(height: 16),
          MSXCircleIndicatorWidget(
            text: context.l10n().safety_wallet_override_content2,
          ),
        ],
      ),
    );
  }

  /// 构建视频教程Widget
  Widget _buildVideoTutorials() {
    return SizedBox(
      width: double.infinity,
      height: 246,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: FlickVideoPlayer(
          flickManager: flickManager!,
          flickVideoWithControls: FlickVideoWithControls(
            videoFit: BoxFit.fitWidth,
            backgroundColor: context.cvColors().bgSecond,
            playerLoadingFallback:
                Center(child: CircularProgressIndicator(color: context.cvColors().main)),
            controls: const MSXFlickPlayAndPauseControls(),
          ),
        ),
      ),
    );
  }

  Widget _buildSecondTabContent() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16,vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildFAQItem(
            question: context.l10n().safety_wallet_faq_title1,
            answer: context.l10n().safety_wallet_faq_content1,
          ),
          const SizedBox(height: 16),
          _buildFAQItem(
            question: context.l10n().safety_wallet_faq_title2,
            answer: context.l10n().safety_wallet_faq_content2,
          ),
          const SizedBox(height: 16),
          _buildFAQItem(
            question: context.l10n().safety_wallet_faq_title3,
            answer: context.l10n().safety_wallet_faq_content3,
          ),
        ],
      ),
    );
  }

  Widget _buildFAQItem({required String question, required String answer}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          question,
          style: context.font14().copyWith(
                fontWeight: MSXFontWeightXT.w500,
              ),
        ),
        const SizedBox(height: 4),
        Text(
          answer,
          style: context.font12().copyWith(
                color: context.cvColors().textSecond,
              ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          context.l10n().safety_wallet_auto_deposit,
          style: context.font18().copyWith(fontWeight: MSXFontWeightXT.w600),
        ),
        const SizedBox(
          height: 24,
        ),
        _buildTabSelector(),
        _selectedIndex == 0 ? _buildFirstTabContent() : _buildSecondTabContent(),
      ],
    );
  }
}

/// 视频播放暂停控制器
class MSXFlickPlayAndPauseControls extends StatelessWidget {
  const MSXFlickPlayAndPauseControls({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return FlickShowControlsAction(
      child: FlickSeekVideoAction(
        child: Center(
          child: FlickVideoBuffer(
            bufferingChild: CircularProgressIndicator(color: context.cvColors().main),
            child: FlickAutoHideChild(
              showIfVideoNotInitialized: false,
              child: FlickPlayToggle(
                size: 30,
                color: Colors.black,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white70,
                  borderRadius: BorderRadius.circular(40),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
