import 'dart:async';
import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_events_track/msx_events_constant.dart';
import 'package:msx/msx_events_track/msx_events_track_util.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_model/msx_home_ad_util.dart';
import 'package:msx/msx_home/msx_model/msx_home_model.dart';
import 'package:msx/msx_widgets/msx_checkbox.dart';

Future<dynamic> showAdDialogV2(BuildContext context,
    {required List<MSXHomeAdModel?> ads}) {
  return showDialog(
    context: context,
    builder: (context) {
      return Center(
        child: MSXHomeAdDialogWidget(ads: ads),
      );
    },
  );
}

class MSXHomeAdDialogWidget extends StatefulWidget {
  const MSXHomeAdDialogWidget({
    required this.ads,
    super.key,
  });

  final List<MSXHomeAdModel?> ads;

  @override
  MSXHomeAdDialogWidgetState createState() => MSXHomeAdDialogWidgetState();
}

class MSXHomeAdDialogWidgetState extends State<MSXHomeAdDialogWidget> {
  final _pageController = PageController(keepPage: true);
  int _index = 0;
  Timer? _bannerLoopTimer;
  bool checked = false;
  final _repository = MSXHomeRepository();
  DateTime _currentDate = DateTime.now();

  @override
  void initState() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startLoop();
      MSXHomeAdUtil().getOverTimeTypeV2().then((checked) {
        setState(() {
          this.checked = checked;
        });
      });
    });
    super.initState();
  }

  void _startLoop() {
    var currentDate = DateTime.now();
    _stopLoop();
    int sec = 3;
    if (currentDate.difference(_currentDate).inSeconds < 3) {
      sec = 5;
    }
    _bannerLoopTimer = Timer.periodic(Duration(seconds: sec), (Timer t) {
      if (_pageController.hasClients && _pageController.page != null) {
        _pageController.nextPage(
            duration: const Duration(milliseconds: 200), curve: Curves.linear);
      }
    });
    _currentDate = DateTime.now();
  }

  void _stopLoop() {
    _bannerLoopTimer?.cancel();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final double maxAdWidth = 375;
    final double padding =
        screenWidth > 600 ? (screenWidth - maxAdWidth) / 2 : 33;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: padding),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
              borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(10),
                  topRight: Radius.circular(10),
                  bottomLeft: Radius.circular(0),
                  bottomRight: Radius.circular(0)),
              child: Container(
                  alignment: Alignment.center,
                  width: screenWidth - 2 * padding,
                  height: (screenWidth - 2 * padding) * 360 / 310,
                  child: PageView.builder(
                      controller: _pageController,
                      physics: ClampingScrollPhysics(),
                      onPageChanged: (index) {
                        setState(() {
                          _index = index;
                        });
                        _startLoop();
                      },
                      itemBuilder: (BuildContext context, int index) {
                        return _buildItem(index);
                      }))),
          Container(
            padding: const EdgeInsets.all(16),
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: context.cvColors().bgFirst,
                borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(0),
                    topRight: Radius.circular(0),
                    bottomLeft: Radius.circular(10),
                    bottomRight: Radius.circular(10))),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                MSXCheckboxView(
                  title: context.l10n().home_ad_dialog_hide_today,
                  paddingTop: 0,
                  textStyle: context.cvColors().textFirst.s13W400,
                  value: checked,
                  onChanged: (value) {
                    setState(() {
                      checked = value ?? false;
                    });
                    if (value == true) {
                      MSXEventsTrackUtil.track(MSXHomeAdsEvent.todayClick.name);
                    }
                  },
                ),
                Text(
                  "${_index % widget.ads.length + 1}/${widget.ads.length}",
                  style: context.cvColors().textFirst.s12W400,
                )
              ],
            ),
          ),
          SizedBox(height: 18),
          MSXCommonButton(
            context.l10n().learn_more,
            onTap: () {
              context.popHybrid();
              MSXHomeAdModel? model = widget.ads[_index % widget.ads.length];
              pushTo(context, uri: model?.clickLink);
              _repository.reportAdEvent(code: model?.code);
              MSXHomeAdUtil().saveLastOpenV2(type: checked ? 1 : 0);
              MSXEventsTrackUtil.track(MSXHomeAdsEvent.adClick.name, properties: {
                "ad_id": model?.code,
                "tab_index": _index + 1,
                "entry_area": "entry_learn_more"
              });
            },
          ),
          const SizedBox(height: 18),
          InkWell(
            onTap: () {
              MSXHomeAdModel? model = widget.ads[_index % widget.ads.length];
              context.popHybrid();
              MSXHomeAdUtil().saveLastOpenV2(type: checked ? 1 : 0);
              MSXEventsTrackUtil.track(MSXHomeAdsEvent.adClose.name,
                  properties: {"ad_id": model?.code, "tab_index": _index + 1});
            },
            child: Image(
              image: AssetImage(
                context.asset(MsximageAsset.assetPngMsxHomeClose, noDark: true),
              ),
              width: 24,
              height: 24,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItem(int index) {
    MSXHomeAdModel? model = widget.ads[index % widget.ads.length];
    String? url = model?.imgUrl;
    return InkWell(
      onTap: () {
        context.popHybrid();
        pushTo(context, uri: model?.clickLink);
        _repository.reportAdEvent(code: model?.code);
        MSXHomeAdUtil().saveLastOpenV2(type: checked ? 1 : 0);
        MSXEventsTrackUtil.track(MSXHomeAdsEvent.adClick.name, properties: {
          "ad_id": model?.code,
          "tab_index": _index + 1,
          "entry_area": "entry_activity_area"
        });
      },
      child: ClipRRect(
        borderRadius: BorderRadius.only(
            topLeft: Radius.circular(0),
            topRight: Radius.circular(0),
            bottomLeft: Radius.circular(0),
            bottomRight: Radius.circular(0)),
        child: url == null
            ? SizedBox()
            : CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.fill,
              ),
      ),
    );
  }
}
