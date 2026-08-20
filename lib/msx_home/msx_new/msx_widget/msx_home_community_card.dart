import 'package:collection/collection.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:flutter/foundation.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_home_community_controller.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_community_model.dart';
import 'package:msx/msx_home/msx_model/msx_home_model.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:msx/msx_common/msx_context_extension.dart';

class MSXHomeCommunityCard extends StatefulWidget {
  const MSXHomeCommunityCard({
    super.key,
    this.discoverMaxToShow = 10,
    this.announcementMaxToShow = 20,
    this.onViewMoreDiscover,
    this.onViewMoreAnnouncements,
    this.onDiscoverItemTap,
    this.onAnnouncementItemTap,
  });

  final int discoverMaxToShow;
  final int announcementMaxToShow;
  final Function(BuildContext)? onViewMoreDiscover;
  final Function(BuildContext)? onViewMoreAnnouncements;
  final Function(MSXCommunityModel)? onDiscoverItemTap;
  final Function(MSXHomeArticleModel)? onAnnouncementItemTap;

  @override
  State<MSXHomeCommunityCard> createState() => MSX_HomeCommunityCardState();
}

class MSX_HomeCommunityCardState extends State<MSXHomeCommunityCard> {
  @override
  void initState() {
    super.initState();
    // 内容标签页曝光埋点
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _trackContentTabExposure();
    });
  }

  /// 内容标签页曝光埋点
  void _trackContentTabExposure() {
    MSXHomeEventsTracker.trackContentTabShow();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final controller = Get.find<MSXHomeCommunityController>();
      if (!MSXUserInfoManager().isLogin() ||
          !controller.isInitialized.value ||
          !controller.showAnnouncementModule.value) {
        return const SizedBox.shrink();
      }

      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          SizedBox(
            height: 44,
            child: _buildTabs(context, controller),
          ),
          Obx(() {
            if (controller.isLoading.value) {
              return const MSX_DiscoverListShimmerWidget();
            }

            const isDiscover = false;

            return AnimatedSize(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeInOut,
              alignment: Alignment.topCenter,
              child: isDiscover
                  ? MSX_DiscoverList(
                      items: controller.discover.value,
                      onViewMore: widget.onViewMoreDiscover ?? (context) => controller.navigateToCommunity(),
                      onItemTap: widget.onDiscoverItemTap ?? (model) => controller.navigateToDiscoverDetail(model),
                    )
                  : MSX_AnnouncementsList(
                      items: controller.announcements.value,
                      onViewMore: widget.onViewMoreAnnouncements ?? (context) => controller.navigateToAnnouncements(),
                      onItemTap: widget.onAnnouncementItemTap ?? (model) => controller.navigateToAnnouncementDetail(model),
                    ),
            );
          }),
        ],
      );
    });
  }

  Widget _buildTabs(BuildContext context, MSXHomeCommunityController controller) {
    String tab0 = context
        .l10n()
        .home_discover;
    String tab1 = context
        .l10n()
        .home_announcements;
    return Align(
      alignment: Alignment.centerLeft,
      child: TabBar(
        controller: controller.tabController,
        isScrollable: true,
        // indicatorWeight: 0,
        labelPadding: const EdgeInsets.symmetric(horizontal: 20),
        indicator: const BoxDecoration(),
        labelStyle: context
            .cvColors()
            .textFirst
            .s18W600,
        unselectedLabelStyle: context
            .cvColors()
            .textThird
            .s18W600,
        unselectedLabelColor: context.cvColors().textThird,
        onTap: (index) {
          _trackContentTabClick(index);
        },
        tabs: [
          // Tab(text: tab0),
          Tab(text: tab1),
        ],
      ),
    );
  }

  /// 内容标签页点击埋点
  void _trackContentTabClick(int index) {
    String objText = index == 0 ? 'Discover' : 'Announcements';
    MSXHomeEventsTracker.trackContentTabClick(objText: objText);
  }
}

class MSX_DiscoverList extends StatelessWidget {
  const MSX_DiscoverList({
    super.key,
    required this.items,
    this.onViewMore,
    this.onItemTap,
  });

  final List<MSXCommunityModel> items;
  final Function(BuildContext)? onViewMore;
  final Function(MSXCommunityModel)? onItemTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ...items.map((e) =>
            MSX_DiscoverItem(
              model: e,
              onTap: onItemTap,
            )),
        MSX_ViewMoreButton(
          onTap: () {
            if (onViewMore != null) {
              onViewMore!(context);
            }
          },
        ),
      ],
    );
  }
}

class MSX_AnnouncementsList extends StatelessWidget {
  const MSX_AnnouncementsList({
    super.key,
    required this.items,
    this.onViewMore,
    this.onItemTap,
  });

  final List<MSXHomeArticleModel> items;
  final Function(BuildContext)? onViewMore;
  final Function(MSXHomeArticleModel)? onItemTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ...items.mapIndexed((index, e) =>
            MSX_AnnouncementItem(
              model: e,
              index: index,
              onTap: onItemTap,
            )),
        MSX_ViewMoreButton(
          onTap: () {
            if (onViewMore != null) {
              onViewMore!(context);
            }
          },
        ),
      ],
    );
  }
}

class MSX_ViewMoreButton extends StatefulWidget {
  const MSX_ViewMoreButton({required this.onTap});

  final VoidCallback onTap;

  @override
  State<MSX_ViewMoreButton> createState() => MSX_ViewMoreButtonState();
}

class MSX_ViewMoreButtonState extends State<MSX_ViewMoreButton> {
  @override
  void initState() {
    super.initState();
    // 查看更多内容曝光埋点
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _trackViewMoreContentExposure();
    });
  }

  /// 查看更多内容曝光埋点
  void _trackViewMoreContentExposure() {
    MSXHomeEventsTracker.trackViewMoreContentShow();
  }

  /// 查看更多内容点击埋点
  void _trackViewMoreContentClick() {
    MSXHomeEventsTracker.trackViewMoreContentClick();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 32,
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration:
          BoxDecoration(color: context.cvColors().bgInput, borderRadius: BorderRadius.circular(6)),
      child: InkWell(
        onTap: () {
          _trackViewMoreContentClick();
          widget.onTap();
        },
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              context.l10n().see_more,
              style: context.cvColors().textFirst.s12W500,
            ),
          ],
        ),
      ),
    );
  }
}

class MSX_DiscoverItem extends StatefulWidget {
  const MSX_DiscoverItem({required this.model, this.onTap});

  final MSXCommunityModel model;
  final Function(MSXCommunityModel)? onTap;

  @override
  State<MSX_DiscoverItem> createState() => MSX_DiscoverItemState();
}

class MSX_DiscoverItemState extends State<MSX_DiscoverItem> {
  @override
  void initState() {
    super.initState();
    // 发现卡片曝光埋点
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _trackDiscoverCardExposure();
    });
  }

  /// 发现卡片曝光埋点
  void _trackDiscoverCardExposure() {
    final contentId = widget.model.id?.toString() ?? '';
    if (contentId.isNotEmpty) {
      MSXHomeEventsTracker.trackDiscoverCardShow(contentId: contentId);
    }
  }

  /// 发现卡片点击埋点
  void _trackDiscoverCardClick() {
    final contentId = widget.model.id?.toString() ?? '';
    if (contentId.isNotEmpty) {
      MSXHomeEventsTracker.trackDiscoverCardClick(contentId: contentId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap != null ? () {
        _trackDiscoverCardClick();
        widget.onTap!(widget.model);
      } : null,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    SizedBox(
                      height: 32,
                      width: 32,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: MSXJCNetWorkImage(
                          widget.model.userAvatar ?? '',
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.model.userNickname ?? '', style: context
                              .cvColors()
                              .textFirst
                              .s16W600),
                          Text(_formatTime(widget.model.createdTime), style: context
                              .cvColors()
                              .textThird
                              .s12W400),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(widget.model.title ?? '-', style: context
                    .cvColors()
                    .textFirst
                    .s14W600),
                if ((widget.model.content ?? '').isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    widget.model.content ?? '',
                    style: context
                        .cvColors()
                        .textFirst
                        .s14W400,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                if (widget.model.hasImages) ...[
                  const SizedBox(height: 10),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      // 计算图片宽度：屏幕宽度减去32(左右padding)再减去24(图片间距)，然后三等分
                      final screenWidth = MediaQuery
                          .of(context)
                          .size
                          .width;
                      final availableWidth = screenWidth - 32 - 24;
                      final imageWidth = availableWidth / 3;

                      final finalImageHeight = (imageWidth * 136) / 106;

                      // 安全获取图片列表
                      final images = widget.model.images;
                      if (images == null || images.isEmpty) {
                        return const SizedBox.shrink();
                      }

                      // 限制最多显示3张图片
                      final displayImages = images.take(3).toList();

                      return Row(
                        children: [
                          for (int i = 0; i < displayImages.length; i++) ...[
                            if (i > 0) const SizedBox(width: 12), // 图片间距
                            SizedBox(
                              width: imageWidth,
                              height: finalImageHeight,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: MSXJCNetWorkImage(
                                  displayImages[i],
                                  fit: BoxFit.cover,
                                  borderRadius: 8,
                                  enableMemoryOptimization: true,
                                  placeholderWidget: Container(
                                    color: context
                                        .cvColors()
                                        .bgSecond,
                                    child: const Center(
                                      child: Icon(Icons.image, color: Colors.grey),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          MSXCommonDividerLine(
            color: context
                .cvColors()
                .borderSubtle,
          ),
        ],
        ),
      ),
    );
  }
}

class MSX_AnnouncementItem extends StatelessWidget {
  const MSX_AnnouncementItem({required this.model, required this.index, this.onTap});

  final MSXHomeArticleModel model;
  final int index;
  final Function(MSXHomeArticleModel)? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap != null ? () => onTap!(model) : null,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (index > 0)
              MSXCommonDividerLine(
                color: context.cvColors().borderSubtle,
              ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(model.title ?? '-', style: context
                      .cvColors()
                      .textFirst
                      .s14W500),
                  const SizedBox(height: 8),
                  Text(_formatTime(model.createdAt ?? 0), style: context
                      .cvColors()
                      .textThird
                      .s12W400),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class MSX_DiscoverListShimmerWidget extends StatelessWidget {
  const MSX_DiscoverListShimmerWidget();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SizedBox(
                    height: 32,
                    width: 32,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: MSXJCNetWorkImage(
                        '',
                        fit: BoxFit.cover,
                      ),
                    ),
                  ).intoShimmer(context),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_formatTime(0), style: context
                            .cvColors()
                            .textThird
                            .s10W400).intoShimmer(context),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text('------------', style: context
                  .cvColors()
                  .textFirst
                  .s12W600).intoShimmer(context),
              Text(
                '-------------------------------------------------------------',
                style: context
                    .cvColors()
                    .textFirst
                    .s12W400,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
              ).intoShimmer(context),
            ],
          ),
        ),
      ],
    );
  }
}

String _formatTime(dynamic time) {
  if (time == null) return '-';

  try {
    if (time is String) {
      final dateTime = DateTime.parse(time);
      // 自动使用设备系统时区
      final localDateTime = dateTime.toLocal();
      return '${localDateTime.year}-${localDateTime.month.toString().padLeft(2, '0')}-${localDateTime.day.toString().padLeft(
          2, '0')} ${localDateTime.hour.toString().padLeft(2, '0')}:${localDateTime.minute.toString().padLeft(2, '0')}';
    }

    // 如果是时间戳（int）
    if (time is int) {
      // 支持 10位或13位时间戳：统一转换为毫秒
      final millis = time > 1000000000000 ? time : time * 1000;
      final dateTime = DateTime.fromMillisecondsSinceEpoch(millis);
      return '${dateTime.year}-${dateTime.month.toString().padLeft(2, '0')}-${dateTime.day.toString().padLeft(
          2, '0')} ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
    }
  } catch (e) {
    // 如果解析失败，返回默认值
    return '-';
  }

  return '-';
}