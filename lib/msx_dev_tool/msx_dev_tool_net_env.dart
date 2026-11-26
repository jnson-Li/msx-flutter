import 'package:msx/msx_common/msx_common_export.dart';
import 'package:flutter_mana/flutter_mana.dart';
import 'dart:async';
import 'dart:convert';

import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_dev_tool/msx_dev_tool_config.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:msx/msx_env_config.dart';
import 'package:msx/msx_dev_tool/msx_environment_switch.dart';
import 'package:msx/msx_dev_tool/msx_environment_restart_app.dart';
import 'package:msx/main.dart' show Global;
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/logger.dart';

final msxDevIconDataImage = MemoryImage(base64Decode(_networkConfigIconData));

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

}

// 此图标仅供调试工具使用，由 Dart 代码持有以便正式包裁剪。
const _networkConfigIconData =
    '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'
    'qaHwfhiSAAAAAElFTkSuQmCC';
