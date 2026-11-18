import '../msx_state/msx_security_level_state.dart';
import 'package:msx/msx_biz/msx_security_center/msx_passkeys/msx_passkey_operation.dart';
import 'package:msx/msx_common/msx_request/msx_error_feedback.dart';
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
  bool _authorizing = false;

  final _passkeyOperation = MSXPasskeyOperation();

  @override
  void dispose() {
    if (_passkeyOperation.busy) MSXLoading.dismiss();
    _passkeyOperation.dispose();
    _refreshController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _refreshController.loadNoData();
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        // 未开通通行密钥时不再弹起引导弹窗，改为在列表空态内嵌展示引导内容。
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
      appBar: const MSXJCAppBar(title: ""),
      body: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom),
        // 空列表时整页只展示开通引导子 widget；加载中或有数据时展示列表子 widget（含底部添加按钮）
        child: list != null && list.isEmpty
            ? MSXPasskeysManagerEmptyView(onCompleted: _onRefresh)
            : MSXPasskeysManagerListView(
                items: list,
                refreshController: _refreshController,
                onRefresh: _onRefresh,
                onAddPasskey: _addPasskey,
                onEdit: _onEdit,
                onDelete: (item) =>
                    _authorizePasskeyChange(deleteId: item.id),
              ),
      ),
    );
  }

  Future<void> _addPasskey() => _authorizePasskeyChange();

  // 绑定／删除前完成同一个安全验证，阻止连点创建多条 challenge 或删除错误条目。
  Future<void> _authorizePasskeyChange({int? deleteId}) async {
    if (_authorizing || _passkeyOperation.busy || !mounted) return;
    _authorizing = true;
    final business = deleteId == null ? MSXFaBizType.createPasskeys : MSXFaBizType.delPasskeys;
    try {
      final value = await getFaCheckItem(faBizType: business.value, faCheckId: null, userName: null);
      if (!mounted) return;
      if (value == null) throw StateError('Missing security verification context');
      if (value.faLastEnable != true && value.faItems?.isEmpty != true) {
        final result = await MSXSecurityAuthenticationRouters().flutterPushToAuth(
          context, faBizType: business, model: value, puzzleValidateString: '');
        if (!mounted || result?.isNotNullOrBlank != true) return;
      }
      if (!mounted) return;
      final isCurrent = ModalRoute.of(context)?.isCurrent;
      if (isCurrent != true) return;
      if (deleteId == null) {
        await _beginRegisterPasskeys();
      } else {
        _deleteId = deleteId;
        await _deletePasskeys();
      }
    } catch (error) {
      logger.w('Passkey security verification failed: ${error.runtimeType}');
      if (mounted && !MSXErrorFeedback.wasHandled(error)) {
        XCMToast.message(context.l10n().auth_request_failed);
      }
    } finally {
      _authorizing = false;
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
      if (!mounted) return;
      _refreshController.refreshCompleted();
      if (value != null) {
        setState(() {
          _list = value
              .map((e) => MSXPasskeysItemWidgetModel.fromPasskeys(e))
              .toList();
        });
      }
    }).onError((error, stackTrace) {
      if (!mounted) return;
      _refreshController.refreshFailed();
      setState(() {
        _list = [];
      });
      logger.w('Passkey management request failed: ${error.runtimeType}');
    });
  }

  /// 重命名
  void _renamePasskeys(
      {required int id, required String displayName, VoidCallback? complete}) {
    MSXLoading.show();
    _repository.renamePasskeys(id: id, displayName: displayName).then((value) {
      if (!mounted) return;
      _onRefresh();
      MSXLoading.dismiss();
      XCMToast.success(context.l10n().jc_operation_successful);
      complete?.call();
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
    });
  }

  /// 删除需要等到服务器确认，再刷新列表；失败保留原条目供用户重试。
  Future<void> _deletePasskeys() async {
    final id = _deleteId;
    if (id == null) return;
    MSXLoading.show();
    try {
      await _repository.deletePasskeys(id: id);
      await MSXSecurityLevelState.instance.refresh(force: true);
      if (mounted) _onRefresh();
    } finally {
      MSXLoading.dismiss();
      _deleteId = null;
    }
  }

  /// 完成系统绑定与后端确认后才刷新列表；取消不弹失败提示、不提交空凭证。
  Future<void> _beginRegisterPasskeys() async {
    if (!mounted || _passkeyOperation.busy) return;
    try {
      final result = await _passkeyOperation.run<int>(
        registration: true,
        onLoading: (show) { if (show) { MSXLoading.show(); } else { MSXLoading.dismiss(); } },
        begin: () async {
          final value = await _repository.passkeysRegistrationBegin();
          return MSXPasskeyChallenge(value?.requestId, value?.authOptions);
        },
        native: _hostRepository.hostAppInfoApi.passkeysRegister,
        finish: (requestId, credential) async {
          final value = await _repository.passkeysRegistrationFinish(
            data: MSXPasskeysRegistrationFinishDTO(requestId: requestId, credential: credential));
          return value?.id;
        },
      );
      if (!mounted || result == null) return;
      XCMToast.success(context.l10n().create_passkeys_success);
      await MSXSecurityLevelState.instance.refresh(force: true);
      if (mounted) _onRefresh();
    } catch (error) {
      logger.w('Passkey registration failed: ${error.runtimeType}');
      if (mounted && !MSXErrorFeedback.wasHandled(error)) {
        XCMToast.message(context.l10n().passkey_useing_error);
      }
    }
  }
}

/// 空列表子 widget：无通行密钥时整页仅展示开通引导（无关闭按钮），
/// 引导内注册成功后通过 onCompleted 通知宿主刷新列表。
class MSXPasskeysManagerEmptyView extends StatelessWidget {
  const MSXPasskeysManagerEmptyView({super.key, this.onCompleted});

  final VoidCallback? onCompleted;

  @override
  Widget build(BuildContext context) {
    // 引导子 widget 自身处理滚动与按钮贴底，宿主只需给足有界高度
    return MSXPasskeysOpenTipWidget(
      showCloseButton: false,
      onCompleted: onCompleted,
    );
  }
}

/// 有数据/加载中子 widget：下拉刷新的通行密钥列表 + 底部添加按钮。
/// items 为 null 时展示骨架屏占位，加载完成后展示真实条目。
class MSXPasskeysManagerListView extends StatelessWidget {
  const MSXPasskeysManagerListView({
    super.key,
    required this.items,
    required this.refreshController,
    required this.onRefresh,
    required this.onAddPasskey,
    required this.onEdit,
    required this.onDelete,
  });

  final List<MSXPasskeysItemWidgetModel>? items;
  final RefreshController refreshController;
  final VoidCallback onRefresh;
  final VoidCallback onAddPasskey;
  final ValueChanged<MSXPasskeysItemWidgetModel> onEdit;
  final ValueChanged<MSXPasskeysItemWidgetModel> onDelete;

  @override
  Widget build(BuildContext context) {
    final list = items;
    return Column(
      children: [
        Expanded(
          child: SmartRefresher(
            enablePullDown: true,
            enablePullUp: false,
            onRefresh: onRefresh,
            controller: refreshController,
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: list == null ? 5 : list.length,
              itemBuilder: (context, index) {
                if (list == null) {
                  // shimmer
                  return const MSXPasskeysShimmerItemWidget();
                }
                final item = list[index];
                return MSXPasskeysItemWidget(
                  model: item,
                  onEdit: () {
                    onEdit(item);
                  },
                  onDelete: () => onDelete(item),
                );
              },
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          // 底部添加按钮：仅在列表子 widget 中展示，空列表引导自带添加入口
          child: MSXGeneralButton(
            label: context.l10n().passkey_add_button,
            style: MSXGeneralButtonStyle.primary,
            size: MSXGeneralButtonSize.s48,
            expanded: true,
            onTap: onAddPasskey,
          ),
        ),
      ],
    );
  }
}
