import 'package:dartx/dartx.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_passkeys_item_widget.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_passkeys_name_setting_widget.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet2.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_2fa_check_item_utils.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_passkeys_open_tip_widget.dart';

class MSXPasskeysManagerPage extends StatefulWidget {
  const MSXPasskeysManagerPage({super.key, required this.status});

  final MSXSecurityFaStatus status;

  @override
  State<MSXPasskeysManagerPage> createState() => MSX_PasskeysManagerPageState();
}

class MSX_PasskeysManagerPageState extends State<MSXPasskeysManagerPage>
    with LifecycleAware, LifecycleMixin {
  final _hostRepository = MSXHostAppRepository();
  final _repository = MSXSecurityCenterRepository();

  final RefreshController _refreshController =
      RefreshController(initialRefresh: false);

  List<MSXPasskeysItemWidgetModel>? _list;

  int? _deleteId;

  String? _requestId;

  @override
  void initState() {
    super.initState();
    _refreshController.loadNoData();
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
          if (widget.status != MSXSecurityFaStatus.enabled) {
            showPasskeysOpenTipWidget(context).then((value) {
              _onRefresh();
            });
          }
        });
        break;
      case LifecycleEvent.visible:
        _onRefresh();
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        break;
      case LifecycleEvent.pop:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _list;
    return Scaffold(
      appBar: MSXJCAppBar(title: context.l10n().passkey_fido_title),
      body: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom),
        child: Column(
          children: [
            Expanded(
              child: SmartRefresher(
                enablePullDown: true,
                enablePullUp: false,
                onRefresh: _onRefresh,
                controller: _refreshController,
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: list == null
                      ? 5
                      : list.isEmpty
                          ? 1
                          : list.length,
                  itemBuilder: _itemBuilder,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: MSXRoundedButton(
                context.l10n().add,
                onPressed: () {
                  getFaCheckItem(
                          faBizType: MSXFaBizType.createPasskeys.value,
                          faCheckId: null,
                          userName: null)
                      .then((value) {
                    if (value?.faLastEnable == true ||
                        value?.faItems?.isEmpty == true) {
                      _beginRegisterPasskeys();
                    } else {
                      MSXSecurityAuthenticationRouters()
                          .flutterPushToAuth(context,
                              faBizType: MSXFaBizType.createPasskeys,
                              model: value,
                              puzzleValidateString: "")
                          .then((faResultId) {
                        if (faResultId != null && faResultId.isNotNullOrBlank) {
                          final isCurrent = ModalRoute.of(context)?.isCurrent;
                          if (isCurrent != true) return;
                          _beginRegisterPasskeys();
                        }
                      });
                    }
                  });
                },
                height: 48,
                borderRadius: 24,
                textColor: context.cvColors().textFirstWhiteBlack,
                backgroundColor: context.cvColors().main,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    final list = _list;
    if (list == null) {
      // shimmer
      return const MSXPasskeysShimmerItemWidget();
    } else if (list.isEmpty) {
      // empty
      return Column(
        children: [
          const SizedBox(height: 150),
          SvgPicture.asset(
            context.asset('assets/security_center/passkeys_no_data.svg'),
            width: 120,
            height: 80,
          ),
          const SizedBox(height: 24),
          Text(
            context.l10n().passkey_list_empty,
            style: context
                .h3()
                .copyWith(color: context.cvColors().textDisable),
          ),
        ],
      );
    } else {
      final item = list[index];
      return MSXPasskeysItemWidget(
        model: item,
        onEdit: () {
          _onEdit(item);
        },
        onDelete: () {
          _deleteId = item.id;
          getFaCheckItem(
                  faBizType: MSXFaBizType.delPasskeys.value,
                  faCheckId: null,
                  userName: null)
              .then((value) {
            MSXSecurityAuthenticationRouters()
                .flutterPushToAuth(context,
                    faBizType: MSXFaBizType.delPasskeys,
                    model: value,
                    puzzleValidateString: "")
                .then((faResultId) {
              if (faResultId != null && faResultId.isNotNullOrBlank) {
                final isCurrent = ModalRoute.of(context)?.isCurrent;
                if (isCurrent != true) return;
                _deletePasskeys();
              }
            });
          });
        },
      );
    }
  }

  /// 编辑
  _onEdit(MSXPasskeysItemWidgetModel model) {
    showJCModalBottomSheet2(
      context,
      title: context.l10n().passkey_fido_rename,
      contentWidget: MSXPasskeysNameSettingWidget(
        text: model.displayName ?? context.l10n().passkey_fido_title,
        onSave: (text) {
          final id = model.id;
          if (id != null) {
            _renamePasskeys(
              id: id,
              displayName: text,
              complete: () {
                context.popHybrid();
              },
            );
          }
        },
      ),
    );
  }

  /// 刷新
  void _onRefresh() {
    _getData();
  }

  /// 获取数据
  void _getData() {
    _repository.getPasskeys().then((value) {
      _refreshController.refreshCompleted();
      if (value != null) {
        setState(() {
          _list = value
              .map((e) => MSXPasskeysItemWidgetModel.fromPasskeys(e))
              .toList();
        });
      }
    }).onError((error, stackTrace) {
      _refreshController.refreshFailed();
      setState(() {
        _list = [];
      });
      logger.e(error.toString());
    });
  }

  /// 重命名
  void _renamePasskeys(
      {required int id, required String displayName, VoidCallback? complete}) {
    MSXLoading.show();
    _repository.renamePasskeys(id: id, displayName: displayName).then((value) {
      _onRefresh();
      MSXLoading.dismiss();
      XCMToast.success(context.l10n().jc_operation_successful);
      complete?.call();
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
    });
  }

  /// 删除
  void _deletePasskeys() {
    final id = _deleteId;
    if (id == null) return;
    MSXLoading.show();
    _repository.deletePasskeys(id: id).then((value) {
      MSXLoading.dismiss();
      _deleteId = null;
      _onRefresh();
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
      _deleteId = null;
    });
  }

  /// 开始注册通行密钥
  void _beginRegisterPasskeys() {
    MSXLoading.show();
    _repository.passkeysRegistrationBegin().then((value) {
      MSXLoading.dismiss();
      final authOptions = value?.authOptions;
      if (authOptions != null) {
        _requestId = value?.requestId;
        _hostRepository.hostAppInfoApi
            .passkeysRegister(authOptions)
            .then((value) {
          _registerPasskeysFinish(credential: value);
        });
      }
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
      logger.e(error.toString());
    });
  }

  /// 完成注册通行密钥
  void _registerPasskeysFinish({required String credential}) {
    final requestId = _requestId;
    if (requestId == null) return;
    final data = MSXPasskeysRegistrationFinishDTO(
        requestId: requestId, credential: credential);
    MSXLoading.show();
    _repository.passkeysRegistrationFinish(data: data).then((value) {
      MSXLoading.dismiss();
      XCMToast.success(context.l10n().create_passkeys_success);
      _onRefresh();
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
      logger.e(error.toString());
    });
  }
}
