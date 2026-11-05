import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_onchain/msx_request/msx_base_rpc_request.dart';
import 'package:flutter_mana/flutter_mana.dart';
import 'dart:convert';
import 'dart:async';

import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_dev_tool/msx_dev_tool_config.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:msx/msx_env_config.dart';
import 'package:msx/msx_dev_tool/msx_environment_switch.dart';
import 'package:msx/msx_dev_tool/msx_environment_restart_app.dart';
import 'package:msx/main.dart' show Global;
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/logger.dart';

const _msxDevIconData = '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';
final _msxDevIconBytes = base64Decode(_msxDevIconData);

final msxDevIconDataImage = MemoryImage(_msxDevIconBytes);

class MSXJCDevTool extends StatefulWidget implements ManaPluggable {
  const MSXJCDevTool({super.key});

  @override
  State<MSXJCDevTool> createState() => MSX_JCDevToolState();

  @override
  Widget? buildWidget(BuildContext? context) => this;

  @override
  String getLocalizedDisplayName(Locale locale) {
    return '网络配置';
  }

  @override
  ImageProvider<Object> get iconImageProvider => msxDevIconDataImage;

  @override
  String get name => '网络配置';

  @override
  void onTrigger() {}
}

class MSX_JCDevToolState extends State<MSXJCDevTool> {
  final MSXEnv _selectedEnv = jcEnv;
  bool _switchInProgress = false;
  VoidCallback? _dismissEnvironmentConfirmation;
  final _ipController = TextEditingController(text: MSXDevToolConfig.proxyIp);
  final _portController = TextEditingController(text: MSXDevToolConfig.proxyPort);


  final pipController = TextEditingController();



  @override
  Widget build(BuildContext context) {
    // 获取状态栏和安全区高度
    final statusBarHeight = MediaQuery.of(context).padding.top;
    final safeAreaHeight = MediaQuery.of(context).padding.bottom;
    final availableHeight = MediaQuery.of(context).size.height - statusBarHeight - safeAreaHeight;

    return ManaFloatingWindow(
      name: widget.name,
      showModal: false,
      initialWidth: double.infinity,
      initialHeight: availableHeight,
      position: PositionType.bottom,
      drag: false,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.blue.shade50.withValues(alpha: 0.8),
              Colors.indigo.shade50.withValues(alpha: 0.6),
              Colors.purple.shade50.withValues(alpha: 0.4),
            ],
            stops: const [0.0, 0.5, 1.0],
          ),
        ),
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 24.0),
          children: [
            // 页面标题
            _buildPageHeader(),
            const SizedBox(height: 32),
            
            // 环境切换卡片
            _buildSectionCard(
              title: '🌍 环境切换',
              icon: Icons.cloud,
              color: Colors.blue,
              children: [
                _buildEnvSelector(),
                const SizedBox(height: 16),
                _buildCurrentEnvInfo(),
              ],
            ),
            
            const SizedBox(height: 20),
            
            // 代理配置卡片
            _buildSectionCard(
              title: '🔧 代理配置',
              icon: Icons.settings,
              color: Colors.green,
              children: [
                _buildProxyConfig(),
              ],
            ),
            
            const SizedBox(height: 20),
            
            // 调试工具控制卡片
            _buildSectionCard(
              title: '⚙️ 调试工具',
              icon: Icons.build,
              color: Colors.orange,
              children: [
                _buildDebugToolControl(),
              ],
            ),
            
            const SizedBox(height: 50),
          ],
        ),
      ),
    );
  }

  Future<void> _requestEnvironmentSwitch(MSXEnv? value) async {
    if (value == null || value == jcEnv || _switchInProgress) return;
    // Mana 浮层属于独立 WidgetsApp，不含业务 Lt 和 Navigator；从主应用取弹窗上下文。
    final appContext = Global.navigatorKey.currentState?.context;
    if (appContext == null || !appContext.mounted) {
      logger.w('Environment switch unavailable: app navigator not ready');
      return;
    }
    final strings = Localizations.of<Lt>(appContext, Lt);
    if (strings == null) {
      logger.w('Environment switch unavailable: app localizations not ready');
      return;
    }
    _switchInProgress = true;
    final locale = Localizations.localeOf(appContext);
    // 确认框插入 Mana 顶层 Overlay；主 Navigator 的路由会被 DevTool 覆盖。
    // 无论取消、关闭浮层或弹窗异常，都要释放点击锁，且确认之前不改任何环境数据。
    bool confirmed;
    try {
      confirmed = await _showEnvironmentConfirmation(
        appContext,
        strings,
        value,
      );
    } finally {
      _switchInProgress = false;
    }
    if (!mounted) return;
    if (!confirmed) return;
    final current = jcEnv.name;
    // 用阻断页替换业务树，目标只保存到下一进程，防止半切换后继续操作。
    runApp(
      MSXEnvironmentRestartApp(
        locale: locale,
        currentEnvironment: current,
        targetEnvironment: value.name,
        prepare: () => MSXEnvironmentSwitch.stage(value),
      ),
    );
  }

  Future<bool> _showEnvironmentConfirmation(
    BuildContext appContext,
    Lt strings,
    MSXEnv target,
  ) async {
    final overlay = manaOverlayKey.currentState;
    if (overlay == null) {
      logger.w('Environment switch unavailable: DevTool overlay not ready');
      return false;
    }
    final result = Completer<bool>();
    void close(bool confirmed) {
      if (!result.isCompleted) result.complete(confirmed);
    }

    // Mana 与业务树独立：借用业务语言和主题，确认框及遮罩放在 DevTool 上方。
    // 取消只结束弹窗；页面销毁也按取消处理，防止遗留遮罩或异步继续切换。
    final dialog = Localizations.override(
        context: appContext,
        child: Theme(
          data: Theme.of(appContext),
          child: FocusScope(
            autofocus: true,
            child: Stack(
              children: [
                ModalBarrier(
                  color: Colors.black54,
                  dismissible: true,
                  onDismiss: () => close(false),
                  semanticsLabel: MaterialLocalizations.of(
                    appContext,
                  ).modalBarrierDismissLabel,
                ),
                Center(
                  child: AlertDialog(
                    title: Text(
                      '${strings.dev_env_switch_title} · ${target.name}',
                    ),
                    content: Text(strings.dev_env_switch_confirm),
                    actions: [
                      TextButton(
                        onPressed: () => close(false),
                        child: Text(strings.cancel),
                      ),
                      TextButton(
                        onPressed: () => close(true),
                        child: Text(strings.confirm),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
    );
    final entry = OverlayEntry(builder: (_) => dialog);
    _dismissEnvironmentConfirmation = () => close(false);
    overlay.insert(entry);
    try {
      return await result.future;
    } finally {
      _dismissEnvironmentConfirmation = null;
      entry.remove();
      entry.dispose();
    }
  }

  @override
  void dispose() {
    _dismissEnvironmentConfirmation?.call();
    _ipController.dispose();
    _portController.dispose();
    pipController.dispose();
    super.dispose();
  }

  Widget _buildEnvRadio(MSXEnv env, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Radio<MSXEnv>(
          value: env,
          groupValue: _selectedEnv,
          onChanged: _requestEnvironmentSwitch,
        ),
        InkWell(
          onTap: () => _requestEnvironmentSwitch(env),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(label),
          ),
        ),
      ],
    );
  }

  String _envName(MSXEnv env) {
    switch (env) {
      case MSXEnv.develop:
        return '开发环境';
      case MSXEnv.test:
        return '测试环境';
      case MSXEnv.pre:
        return '预发布环境';
      case MSXEnv.prd:
        return '生产环境';
    }
  }

  /// 构建页面标题
  Widget _buildPageHeader() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.blue.shade600,
            Colors.indigo.shade600,
            Colors.purple.shade600,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [0.0, 0.5, 1.0],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withValues(alpha: 0.4),
            blurRadius: 20,
            offset: const Offset(0, 8),
            spreadRadius: 2,
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.3),
                width: 1,
              ),
            ),
            child: const Icon(
              Icons.cloud_sync,
              color: Colors.white,
              size: 32,
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '🌐 网络配置工具',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '环境切换与代理配置管理',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.95),
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 构建分组卡片
  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Color color,
    required List<Widget> children,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.15),
            blurRadius: 12,
            offset: const Offset(0, 4),
            spreadRadius: 1,
          ),
        ],
        border: Border.all(
          color: color.withValues(alpha: 0.25),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 分组标题
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  color.withValues(alpha: 0.15),
                  color.withValues(alpha: 0.08),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    icon,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: TextStyle(
                    color: color,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          
          // 分组内容
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: children,
            ),
          ),
        ],
      ),
    );
  }

  /// 构建环境选择器
  Widget _buildEnvSelector() {
    // 浮层无法继承主应用本地化；仅在主 Navigator 就绪后读取对应语言的说明。
    final appContext = Global.navigatorKey.currentState?.context;
    final strings = appContext == null ? null : Localizations.of<Lt>(appContext, Lt);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Debug 允许手动切换；说明同一构建与重新构建覆盖安装时的环境优先级。
        if (kDebugMode && strings != null) ...[
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.amber.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.amber.shade300),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Debug · ${jcEnv.name}',
                    style: const TextStyle(color: Colors.black87,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Text(strings.dev_env_debug_policy,
                    style: const TextStyle(color: Colors.black87)),
              ],
            ),
          ),
        ],
        Text(
          '选择环境：',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.grey.shade700,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _buildEnvRadio(MSXEnv.develop, 'dev'),
            _buildEnvRadio(MSXEnv.test, 'test'),
            _buildEnvRadio(MSXEnv.pre, 'pre'),
            _buildEnvRadio(MSXEnv.prd, 'prd'),
          ],
        ),
        Row(
          children: [
            Expanded(child: Container(
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.grey.shade300,
                  width: 1,
                ),
              ),
              child: TextField(controller: pipController,
                  decoration: InputDecoration(
                    labelText: '泳道id（如1/2, 可为空）',
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                    labelStyle: TextStyle(color: Colors.grey.shade600),
                  ),
                  keyboardType: TextInputType.number,),
            ),),
            const SizedBox(width: 12,),
            TextButton.icon(
              onPressed: () {
                setState(() {
                  MSXDevToolConfig.pipId = pipController.text.trim();
                  FocusScope.of(context).requestFocus(FocusNode());
                  pipController.text = '';
                });
              },
              label: const Text('确定'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green.shade600,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            )
          ],
        ),
      ],
    );
  }

  /// 构建当前环境信息
  Widget _buildCurrentEnvInfo() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.blue.shade200,
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.info_outline,
            color: Colors.blue.shade600,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              '当前环境：${_envName(_selectedEnv)} \n泳道：${MSXDevToolConfig.pipId.isNotEmpty ? MSXDevToolConfig.pipId : '未设置'}',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.blue.shade700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 构建代理配置
  Widget _buildProxyConfig() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '手机系统代理无需设置',
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
            fontStyle: FontStyle.italic,
          ),
        ),
        const SizedBox(height: 16),
        
        // IP地址输入
        Container(
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.grey.shade300,
              width: 1,
            ),
          ),
          child: TextField(
            controller: _ipController,
            decoration: InputDecoration(
              labelText: 'Mac的IP地址',
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              labelStyle: TextStyle(color: Colors.grey.shade600),
            ),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
        ),
        
        const SizedBox(height: 12),
        
        // 端口输入
        Container(
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.grey.shade300,
              width: 1,
            ),
          ),
          child: TextField(
            controller: _portController,
            decoration: InputDecoration(
              labelText: '代理端口（如8888）',
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              labelStyle: TextStyle(color: Colors.grey.shade600),
            ),
            keyboardType: TextInputType.number,
          ),
        ),
        
        const SizedBox(height: 16),
        
        // 当前代理状态
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: MSXDevToolConfig.proxyIp.isNotEmpty ? Colors.green.shade50 : Colors.grey.shade50,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: MSXDevToolConfig.proxyIp.isNotEmpty ? Colors.green.shade200 : Colors.grey.shade300,
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                MSXDevToolConfig.proxyIp.isNotEmpty ? Icons.check_circle : Icons.cancel,
                color: MSXDevToolConfig.proxyIp.isNotEmpty ? Colors.green.shade600 : Colors.grey.shade600,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '当前代理：${MSXDevToolConfig.proxyIp.isNotEmpty ? "${MSXDevToolConfig.proxyIp}:${MSXDevToolConfig.proxyPort}" : "未设置"}',
                  style: TextStyle(
                    fontSize: 13,
                    color: MSXDevToolConfig.proxyIp.isNotEmpty ? Colors.green.shade700 : Colors.grey.shade700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: MSXDevToolConfig.proxyIp.isNotEmpty ? Colors.green.shade100 : Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  MSXDevToolConfig.proxyIp.isNotEmpty ? "已开启" : "已关闭",
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: MSXDevToolConfig.proxyIp.isNotEmpty ? Colors.green.shade700 : Colors.grey.shade700,
                  ),
                ),
              ),
            ],
          ),
        ),
        
        const SizedBox(height: 20),
        
        // 操作按钮
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () {
                  setState(() {
                    MSXDevToolConfig.proxyIp = _ipController.text.trim();
                    MSXDevToolConfig.proxyPort = _portController.text.trim();
                    MSXRequest().configProxy();
                    MSXRpcRequest().configProxy();
                  });
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('代理已设置为 ${_ipController.text}:${_portController.text}'),
                      backgroundColor: Colors.green.shade600,
                    ),
                  );
                },
                icon: const Icon(Icons.check, size: 18),
                label: const Text('应用代理'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green.shade600,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () {
                  setState(() {
                    MSXDevToolConfig.proxyIp = '';
                    MSXDevToolConfig.proxyPort = '';
                    MSXRequest().resetProxy();
                    MSXRpcRequest().resetProxy();
                  });
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text('已关闭代理'),
                      backgroundColor: Colors.orange.shade600,
                    ),
                  );
                },
                icon: const Icon(Icons.close, size: 18),
                label: const Text('关闭代理'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange.shade600,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// 构建调试工具控制
  Widget _buildDebugToolControl() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: MSXDevToolConfig.devOpen ? Colors.orange.shade50 : Colors.grey.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: MSXDevToolConfig.devOpen ? Colors.orange.shade200 : Colors.grey.shade300,
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                MSXDevToolConfig.devOpen ? Icons.warning_amber : Icons.info_outline,
                color: MSXDevToolConfig.devOpen ? Colors.orange.shade600 : Colors.grey.shade600,
                size: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  MSXDevToolConfig.devOpen
                      ? '调试工具当前已开启'
                      : '调试工具已关闭',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: MSXDevToolConfig.devOpen ? Colors.orange.shade700 : Colors.grey.shade700,
                  ),
                ),
              ),
            ],
          ),
        ),
        
        const SizedBox(height: 20),
        
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () {
              setState(() {
                MSXDevToolConfig.devOpen = false;
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('调试工具已关闭，重启应用即可完全退出'),
                  backgroundColor: Colors.red.shade600,
                ),
              );
            },
            icon: const Icon(Icons.power_settings_new, size: 18),
            label: Text(
              MSXDevToolConfig.devOpen
                  ? '关闭调试工具'
                  : '已关闭(重启即可退出)',
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: MSXDevToolConfig.devOpen ? Colors.red.shade600 : Colors.grey.shade400,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
