import 'dart:async';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_notifications/msx_widget/msx_notification_popular_activity_widget.dart';
import 'package:text_scroll/text_scroll.dart';

typedef AnnouncementClickCallback = void Function(MSXNotificationPopularActivityModel activity);


/// 公告Widget
class MSXTradeAnnouncementWidget extends StatefulWidget {
  final List<MSXNotificationPopularActivityModel> announcements;
  final VoidCallback? onClose;
  final AnnouncementClickCallback? onAnnouncementClickCallback;

  const MSXTradeAnnouncementWidget({
    super.key,
    required this.announcements,
    this.onClose,
    this.onAnnouncementClickCallback,
  });

  @override
  State<MSXTradeAnnouncementWidget> createState() => MSXTradeAnnouncementWidgetState();
}

class MSXTradeAnnouncementWidgetState extends State<MSXTradeAnnouncementWidget> {
  late final CarouselSliderController _carouselController;

  Timer? _autoPlayTimer;
  Timer? _userInteractionTimer;

  bool _isUserInteracting = false;
  List<MSXNotificationPopularActivityModel> _sortedAnnouncements = const [];

  @override
  void initState() {
    super.initState();
    _carouselController = CarouselSliderController();
    _sortedAnnouncements = _sortAnnouncements(widget.announcements);
    _startAutoPlay();
  }

  @override
  void dispose() {
    _autoPlayTimer?.cancel();
    _userInteractionTimer?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(MSXTradeAnnouncementWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextSorted = _sortAnnouncements(widget.announcements);
    if (!_hasSameAnnouncements(_sortedAnnouncements, nextSorted)) {
      _sortedAnnouncements = nextSorted;
      _userInteractionTimer?.cancel();
      _userInteractionTimer = null;
      _isUserInteracting = false;
      _startAutoPlay();
      if (_sortedAnnouncements.length > 1) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted &&
              _sortedAnnouncements.length > 1 &&
              _carouselController.ready) {
            _carouselController.jumpToPage(0);
          }
        });
      }
    }
  }

  List<MSXNotificationPopularActivityModel> _sortAnnouncements(
    List<MSXNotificationPopularActivityModel> source,
  ) {
    return List<MSXNotificationPopularActivityModel>.from(source)
      ..sort((a, b) => (b.time ?? 0).compareTo(a.time ?? 0));
  }

  bool _hasSameAnnouncements(
    List<MSXNotificationPopularActivityModel> a,
    List<MSXNotificationPopularActivityModel> b,
  ) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      final itemA = a[i];
      final itemB = b[i];
      if (itemA.id != itemB.id ||
          itemA.title != itemB.title ||
          itemA.content != itemB.content ||
          itemA.time != itemB.time ||
          itemA.appClickUrl != itemB.appClickUrl ||
          itemA.type != itemB.type) {
        return false;
      }
    }
    return true;
  }

  /// 开始自动播放
  void _startAutoPlay() {
    _autoPlayTimer?.cancel();
    _autoPlayTimer = null;
    if (_sortedAnnouncements.length <= 1) {
      _userInteractionTimer?.cancel();
      _userInteractionTimer = null;
      _isUserInteracting = false;
      return;
    }

    _autoPlayTimer = Timer.periodic(const Duration(seconds: 6), (timer) {
      if (!_isUserInteracting && mounted) {
        _nextAnnouncement();
      }
    });
  }

  /// 重置用户交互计时器
  void _resetUserInteractionTimer() {
    _userInteractionTimer?.cancel();
    _isUserInteracting = true;
    _userInteractionTimer = Timer(const Duration(seconds: 2), () {
      if (!mounted) return;
      _isUserInteracting = false;
      _startAutoPlay();
    });
  }

  /// 下一个公告
  void _nextAnnouncement() {
    if (!mounted || _sortedAnnouncements.length <= 1) return;
    if (_carouselController.ready) {
      _carouselController.nextPage();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_sortedAnnouncements.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      height: 32,
      decoration: BoxDecoration(
        color: context.cvColors().bgSecond,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(width: 16),
          SvgPicture.asset(
            ImagesIconAsset.assetSvgCircleFilledInfo,
            key: const ValueKey('msx_trade_announcement_info_icon'),
            width: 16,
            height: 16,
            colorFilter: ColorFilter.mode(
                context.cvColors().textFirst, BlendMode.srcIn),
          ),
          const SizedBox(width: 8),
          // 公告内容区域
          Expanded(
            child: _sortedAnnouncements.length == 1
                ? _buildSingleAnnouncement(_sortedAnnouncements.first)
                : _buildMultipleAnnouncements(_sortedAnnouncements),
          ),
          const SizedBox(width: 16),
          // 关闭按钮
          InkWell(
            key: const ValueKey('msx_trade_announcement_close_button'),
            onTap: widget.onClose,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 0),
              child: SvgPicture.asset(
                ImagesIconAsset.assetSvgClose,
                width: 16,
                height: 16,
                colorFilter: ColorFilter.mode(
                    context.cvColors().textFirst, BlendMode.srcIn),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 构建单个公告
  Widget _buildSingleAnnouncement(MSXNotificationPopularActivityModel announcement) {
    return GestureDetector(
      onTap: () {
        widget.onAnnouncementClickCallback?.call(announcement);
        final uri = announcement.appClickUrl;
        if (uri != null && uri.isNotEmpty) {
          pushTo(context, uri: uri);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: 8,
        ),
        child: Row(
          children: [
            Expanded(
              child: TextScroll(
                announcement.title ?? '',
                velocity: const Velocity(pixelsPerSecond: Offset(30, 0)),
                delayBefore: const Duration(seconds: 1),
                pauseBetween: const Duration(milliseconds: 600),
                mode: TextScrollMode.endless,
                fadedBorder: true,
                fadeBorderSide: FadeBorderSide.right,
                style: context.cvColors().textFirst.s12W400.copyWith(height: 1.3),
                textAlign: TextAlign.left,
                selectable: false,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建多个公告
  Widget _buildMultipleAnnouncements(
    List<MSXNotificationPopularActivityModel> items,
  ) {
    return CarouselSlider(
      carouselController: _carouselController,
      options: CarouselOptions(
        height: 32,
        viewportFraction: 1.0,
        enableInfiniteScroll: true, // 真正的无限循环
        autoPlay: false, // 我们手动控制自动播放
        scrollDirection: Axis.vertical,
        onPageChanged: (index, reason) {
          if (reason == CarouselPageChangedReason.manual) {
            _resetUserInteractionTimer();
          }
        },
      ),
      items: items.map(_buildSingleAnnouncement).toList(),
    );
  }
}
