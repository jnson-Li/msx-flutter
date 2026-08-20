import 'dart:io';

import 'package:app_installer/app_installer.dart';
import 'package:dartx/dartx.dart';
import 'package:easy_debounce/easy_throttle.dart';
import 'package:msx/msx_apis/msx_starter/msx_starter_repository.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:msx/msx_biz/msx_user_center/msx_model/msx_app_version_model.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:background_downloader/background_downloader.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:path/path.dart' as p;

import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

void showCheckVersionDialog(
    BuildContext context, MSXAppVersionModel appVersionModel) {
  showModalBottomSheet(
    isDismissible: appVersionModel.alertType == 0 ? false : true,
    enableDrag: false,
    isScrollControlled: true,
    context: context,
    barrierColor: context.cvColors().toastBackground,
    backgroundColor: Colors.transparent,
    builder: (BuildContext context) {
      return PopScope(
          canPop: appVersionModel.alertType == 0 ? false : true,
          child: MSXCheckVersionDialogPage(appVersionModel));
    },
  );
}

class MSXCheckVersionDialogPage extends ConsumerStatefulWidget {
  final MSXAppVersionModel appVersionModel;

  const MSXCheckVersionDialogPage(this.appVersionModel, {Key? key})
      : super(key: key);

  @override
  ConsumerState<MSXCheckVersionDialogPage> createState() =>
      MSXCheckVersionDialogPageState();
}

class MSXCheckVersionDialogPageState
    extends ConsumerState<MSXCheckVersionDialogPage> {
  DownloadTask? _currentDownloadTask;
  double _downloadProgress = 0;
  bool _isDownloading = false;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    if (_currentDownloadTask != null) {
      FileDownloader().cancelTaskWithId(_currentDownloadTask!.taskId);
    }
    _currentDownloadTask = null;
    _isDownloading = false;
    _downloadProgress = 0;
    super.dispose();
  }

  /// 下载APK
  void _doDownload() async {
    if (_isDownloading) {
      return;
    }
    final connectivityResults = await Connectivity().checkConnectivity();
    final hasNetwork = connectivityResults
        .any((result) => result != ConnectivityResult.none);
    if (!hasNetwork) {
      XCMToast.warning(context.l10n().http_server_error_toast);
      return;
    }
    final String downloadUrl = widget.appVersionModel.url ?? "";
    if (downloadUrl.isEmpty) {
      XCMToast.warning(context.l10n().http_server_error_toast);
      return;
    }

    final String fileName =
        'mxcm_${widget.appVersionModel.version ?? ''}.apk';
    final task = DownloadTask(
      url: downloadUrl,
      filename: fileName,
      baseDirectory: BaseDirectory.applicationSupport,
      directory: 'updates',
    );

    setState(() {
      _isDownloading = true;
      _downloadProgress = 0;
      _currentDownloadTask = task;
    });

    try {
      // 下载前清理旧文件并确保目录存在
      try {
        final existingPath = await task.filePath();
        final parentDir = Directory(p.dirname(existingPath));
        if (!await parentDir.exists()) {
          await parentDir.create(recursive: true);
        }
        final existingFile = File(existingPath);
        if (await existingFile.exists()) {
          await existingFile.delete();
        }
      } catch (e) {
      }

      final TaskStatusUpdate result = await FileDownloader().download(
        task,
        onStatus: (s) {

        },
        onProgress: (p) {
          if (!mounted) {
            return;
          }
          setState(() {
            _downloadProgress = p;
          });
        },
        onElapsedTime: (d) {
        },
        elapsedTimeInterval: const Duration(seconds: 2),
      );

      if (!mounted) {
        return;
      }

      if (result.status == TaskStatus.complete) {
        final savedPath = await task.filePath();
        try {
          XCMToast.warning(context.l10n().version_update_complete);
          AppInstaller.installApk(savedPath);
        } catch (e) {
        }
      } else if (result.status != TaskStatus.canceled) {
        XCMToast.warning(context.l10n().c2c_upgrade_merchant_failure);
      } else {
      }
    } catch (e, stackTrace) {
      if (mounted) {
        XCMToast.warning(context.l10n().c2c_upgrade_merchant_failure);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isDownloading = false;
          _currentDownloadTask = null;
          _downloadProgress = 0;
        });
      } else {
        _isDownloading = false;
        _currentDownloadTask = null;
        _downloadProgress = 0;
      }
    }
  }

  /// 判断是否可以下载APK
  bool _canDownloadApk() {
    String downloadUrl = widget.appVersionModel.url ?? "";
    if (Platform.isAndroid &&
        MSXAppInfoManager().appInfo?.appChannel != "google-play" &&
        downloadUrl.isNotEmpty) {
      return true;
    }
    return false;
  }

  /// 跳转APP Store
  void _launchAppStore() async {
    if (widget.appVersionModel.url != null &&
        widget.appVersionModel.url.isNotNullOrBlank) {
      if (Platform.isAndroid) {
        if (MSXAppInfoManager().appInfo?.appChannel == "google-play") {
          /// 谷歌市场处理 - 直接跳转到Google Play
          if (await canLaunch(widget.appVersionModel.url!)) {
            await launch(widget.appVersionModel.url!);
            return;
          }
        }
      } else {
        ///跳转APP Store
        if (await canLaunch(widget.appVersionModel.url!)) {
          await launch(widget.appVersionModel.url!);
          return;
        }
      }
    }

    /// 跳官网
    MSXStarterRepository().launchURL(
        '${MSXAppInfoManager().getScheme()}://${MSXLineSwitchManager().h5Host}/${MSXAppInfoManager().getWebLang()}/app');
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final containerWidth = screenSize.width - 32 * 2;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32.0),
      child: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ClipRRect(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(12),
              topRight: Radius.circular(12),
            ),
            child: Image.asset(
              context.asset(MsximageAsset.assetPngMsxUserAboutAppLogo),
              width: containerWidth,
              fit: BoxFit.fitWidth,
            ),
          ),
          Container(
            width: containerWidth,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: context.cvColors().bgFirst,
              border: Border.all(
                color: context.cvColors().bgFirst,
                width: 1,
              ),
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(12),
                bottomRight: Radius.circular(12),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    '${context.l10n().dialog_update_title} V${widget.appVersionModel.version}',
                    style: context.cvColors().textFirst.s18W600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(widget.appVersionModel.description ?? "",
                    style: context.cvColors().textFirst.s14W400),
                const SizedBox(height: 8),
                Text(context.l10n().dialog_update_apk_tip,
                    style: context.cvColors().linkNormal.s14W500),
                const SizedBox(height: 20),
                Center(
                  child: InkWell(
                    onTap: _isDownloading
                        ? null
                        : () {
                            //防止抖动连点
                            EasyThrottle.throttle(
                              'do-download',
                              const Duration(milliseconds: 1000),
                              () {
                                if (_canDownloadApk()) {
                                  _doDownload();
                                } else {
                                  _launchAppStore();
                                }
                              },
                            );
                          },
                    child: Container(
                      height: 40,
                      // width: 156,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                          color: _isDownloading
                              ? context.cvColors().main.withOpacity(0.6)
                              : context.cvColors().main,
                          borderRadius: BorderRadius.circular(40)),
                      child: _isDownloading
                          ? Text(
                              '${context.l10n().dialog_update_apk_text} (${(_downloadProgress * 100).clamp(0, 100).toStringAsFixed(0)}%)',
                              style: context.cvColors().textFirst.s15W500,
                            )
                          : Text(
                              context.l10n().dialog_update_apk_text,
                              style: context.cvColors().textFirst.s15W500,
                            ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Visibility(
                  visible: _canDownloadApk(),
                  child: Center(
                    child: InkWell(
                      onTap: () {
                        //防止抖动连点
                        EasyThrottle.throttle(
                            'do-download', const Duration(milliseconds: 1000),
                            () {
                          _launchAppStore();
                        });
                      },
                      child: Container(
                        height: 40,
                        margin: const EdgeInsets.only(bottom: 12),
                        // width: 156,
                        alignment: Alignment.center,
                        child: Text(
                          context.l10n().official_website_download,
                          style: context.cvColors().textFirst.s15W500,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          /// 强制升级不显示关闭按钮
          widget.appVersionModel.alertType != 0
              ? InkWell(
                  onTap: () {
                    Navigator.of(context).pop();
                  },
                  child: Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: SvgPicture.asset(
                      context.assetNoDark(
                          MsximageAsset.assetSvgMsxIconsIconDialogUpdateClose),
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ]),
      ),
    );
  }
}
