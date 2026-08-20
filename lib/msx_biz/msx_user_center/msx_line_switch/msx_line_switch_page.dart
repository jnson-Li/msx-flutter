import 'dart:async';
import 'dart:io';

import 'package:auto_size_text/auto_size_text.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_model.dart';

import 'package:msx/generated/jc_assets.dart';

class MSXLineSwitchPage extends ConsumerStatefulWidget {
  const MSXLineSwitchPage({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      MSXLineSwitchPageState();
}

class MSXLineSwitchPageState extends ConsumerState<MSXLineSwitchPage> {
  late StreamSubscription<List<MSXNetworkLine>> _lineListSubscription;
  List<MSXNetworkLine> _lineList = [];

  MSXNetworkLine get _currentLine => MSXLineSwitchManager().currentLine;

  String _deviceText = "";
  String _appVersion = "";
  ConnectivityResult? _networkType;
  late StreamSubscription<List<ConnectivityResult>> _connectionSubscription;

  Future<void> _initNetworkType() async {
    var connectivity = Connectivity();
    try {
      List<ConnectivityResult> results = await connectivity.checkConnectivity();
      _networkType =
          results.isNotEmpty ? results.first : ConnectivityResult.none;
    } catch (e) {
      _networkType = ConnectivityResult.none;
    }
    _connectionSubscription = connectivity.onConnectivityChanged
        .listen((List<ConnectivityResult> results) {
      _networkType =
          results.isNotEmpty ? results.first : ConnectivityResult.none;
    });
  }

  String _getNetworkType() {
    String res = "--";

    switch (_networkType) {
      case ConnectivityResult.wifi:
        res = "WIFI";
        break;
      case ConnectivityResult.mobile:
        res = "Mobile";
        break;
      case ConnectivityResult.none:
        res = context.l10n().common_no_network;
        break;
      default:
        break;
    }
    return res;
  }

  Future<void> _initAppVersion() async {
    final version = (await PackageInfo.fromPlatform()).version;
    final buildNumber = (await PackageInfo.fromPlatform()).buildNumber;
    setState(() {
      _appVersion = '$version ($buildNumber)';
    });
  }

  Future<void> _initDeviceInfo() async {
    DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();
    String deviceName = "--";
    String deviceVersion = "--";

    if (Platform.isAndroid) {
      AndroidDeviceInfo androidInfo = await deviceInfo.androidInfo;
      deviceName = androidInfo.brand;
    } else if (Platform.isIOS) {
      IosDeviceInfo iosInfo = await deviceInfo.iosInfo;
      deviceName = iosInfo.localizedModel;
    }

    if (Platform.isAndroid) {
      AndroidDeviceInfo androidInfo = await deviceInfo.androidInfo;
      deviceVersion = '${androidInfo.version.release}';
    } else if (Platform.isIOS) {
      IosDeviceInfo iosInfo = await deviceInfo.iosInfo;
      deviceVersion = '${iosInfo.systemVersion}';
    }
    setState(() {
      _deviceText = "$deviceName $deviceVersion";
    });
  }

  @override
  void initState() {
    super.initState();
    _lineList = MSXLineSwitchManager().networkLineList;
    _lineListSubscription =
        MSXLineSwitchManager().lineListStream.listen((list) {
      setState(() {
        _lineList = list;
      });
    });
    MSXLineSwitchManager().detectLineSpeed();
    Future(() {
      _initDeviceInfo();
      _initAppVersion();
      _initNetworkType();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().switch_line,
      ),
      body: _body(context),
    );
  }

  // 获取延迟显示颜色
  Color _getLatencyShowColor(MSXNetworkLine line) {
    if (line.latency == null) {
      return context.cvColors().textDisable;
    }
    int l = line.latency ?? 0;
    if (l >= 1000) {
      return Colors.orange;
    }
    if (l >= 0) {
      return Colors.green;
    }
    return Colors.red;
  }

  Widget _body(BuildContext context) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          _currentLineWidget(context),
          _dividerLine(top: 16),
          _buildLineHeaderWidget(context),
          _buildLineListWidget(),
          _dividerLine(),
          _buildItem(context.l10n().phone_model, _deviceText),
          _dividerLine(),
          _buildItem(context.l10n().app_information, _appVersion),
          _dividerLine(),
          _buildItem(context.l10n().network_information, _getNetworkType()),
          _dividerLine(),
          _bottomWidget(context),
        ],
      ),
    );
  }

  Widget _dividerLine({double top = 0}) {
    return Container(
      margin: EdgeInsets.only(top: top),
      height: 0.5,
      color: context.cvColors().divideFirstLine,
    );
  }

  Widget _currentLineWidget(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n().current_line,
            style: context
                .font14()
                .copyWith(color: context.cvColors().textFirst),
          ),
          Container(
            height: 48,
            child: Row(
              mainAxisSize: MainAxisSize.max,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  _currentLine.name ?? "--",
                  style: context.font18().copyWith(fontWeight: FontWeight.w500),
                ),
                GestureDetector(
                  onTap: () {
                    MSXLineSwitchManager().detectLineSpeed();
                  },
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: context.cvColors().orangeA10,
                      borderRadius: BorderRadius.circular(2),
                    ),
                    child: Text(
                      _currentLine.latency == null
                          ? context.l10n().measuring_speed
                          : context.l10n().line_switch_respeed,
                      style: context
                          .h6()
                          .copyWith(color: context.cvColors().orange),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLineHeaderWidget(BuildContext context) {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisSize: MainAxisSize.max,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              context.l10n().line_title,
              style: context.font14(),
            ),
          ),
          SizedBox(width: 20),
          Expanded(
            child: Text(
              'MSXAPI',
              style: context.font14(),
            ),
          ),
          SizedBox(width: 20),
          Expanded(
            child: Text(
              context.l10n().home_market,
              style: context.font14(),
            ),
          ),
          SizedBox(width: 20),
          SizedBox(
            width: 60,
            child: AutoSizeText(
              maxLines: 1,
              context.l10n().operation,
              style: context.font14(),
              textAlign: TextAlign.end,
            ),
          )
        ],
      ),
    );
  }

  Widget _buildLineListWidget() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: _lineList
          .asMap()
          .entries
          .map((e) => _buildLineItemWidget(e.value, e.key))
          .toList(),
    );
  }

  Widget _buildLineItemWidget(MSXNetworkLine line, int index) {
    String speed = "";
    switch (line.latency) {
      case -1:
        speed = context.l10n().connection_timeout;
        break;
      default:
        speed = '${line.latency}ms';
    }
    return Container(
      // height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.max,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 80,
                child: Text(
                  (line.name ?? 'Line${index + 1}'),
                  style: context.font14().copyWith(fontWeight: FontWeight.w500),
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Row(
                  children: [
                    if (null == line.latency)
                      SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: context.cvColors().blackWhiteA20,
                        ),
                      ),
                    if (null != line.latency)
                      Text(
                        speed,
                        style: TextStyle(
                          fontSize: 14,
                          color: _getLatencyShowColor(line),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 3,
                      backgroundColor: _getLatencyShowColor(line),
                    ),
                    const SizedBox(width: 4),
                    CircleAvatar(
                      radius: 3,
                      backgroundColor: _getLatencyShowColor(line),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              InkWell(
                onTap: () {
                  MSXLineSwitchManager().switchLine(line);
                  setState(() {});
                },
                child: Container(
                  width: 60,
                  height: 30,
                  alignment: Alignment.centerRight,
                  child: Consumer(
                    builder: (context, ref, child) {
                      final open = _currentLine.name == line.name;
                      return open ? SvgPicture.asset(context.asset(
                          MsximageAsset.assetSvgMsxIconsCommonCheckedIconV2)
                      ) : SvgPicture.asset(
                        width: 20,
                        height: 20,
                        context.assetNoDark(MsximageAsset.assetSvgMsxIconsCommonCircleUnselected),
                        colorFilter: ColorFilter.mode(
                          context.cvColors().borderStrong,
                          BlendMode.srcATop,
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildItem(String title, String value) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: context.font16().copyWith(
                  height: 24 / 17,
                ),
          ),
          Text(
            value,
            style: context.font14().copyWith(
                  height: 24 / 13,
                ),
          ),
        ],
      ),
    );
  }

  Widget _bottomWidget(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 44),
      child: Text(
        context.l10n().line_network_delay_preferred,
        style: context.font14(),
      ),
    );
  }
}
