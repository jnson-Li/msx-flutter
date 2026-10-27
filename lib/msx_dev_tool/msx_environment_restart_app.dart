import 'dart:async';

import 'package:flutter/material.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_dev_tool/msx_environment_switch.dart';

/// 切换确认后替换整个业务树；没有返回入口，避免用户带着旧单例继续交易。
/// 确认切换后清理成功再延迟退出原生进程，失败时留在此页供重试。
class MSXEnvironmentRestartApp extends StatefulWidget {
  const MSXEnvironmentRestartApp({
    super.key,
    this.prepare,
    this.failed = false,
    this.locale,
    this.currentEnvironment,
    this.targetEnvironment,
  });

  final Future<void> Function()? prepare;
  final bool failed;
  final Locale? locale;
  final String? currentEnvironment;
  final String? targetEnvironment;

  @override
  State<MSXEnvironmentRestartApp> createState() =>
      _MSXEnvironmentRestartAppState();
}

class _MSXEnvironmentRestartAppState extends State<MSXEnvironmentRestartApp> {
  bool _busy = false;
  late bool _failed;

  @override
  void initState() {
    super.initState();
    _failed = widget.failed;
    if (widget.prepare != null) unawaited(_prepare());
  }

  Future<void> _prepare() async {
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      await widget.prepare!().timeout(const Duration(seconds: 30));
      if (!mounted) return;
      setState(() => _busy = false);
      // 给用户两秒阅读重新打开提示；清理异常或页面已销毁时不结束进程。
      await Future<void>.delayed(const Duration(seconds: 2));
      if (!mounted) return;
      await MSXEnvironmentSwitch.terminate();
    } catch (error) {
      logger.e('Environment switch blocked: ${error.runtimeType}');
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: widget.locale,
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Builder(builder: (context) {
        final strings = Lt.of(context);
        // 安全阻断页：状态说明、当前／目标环境、失败重试；不挂载业务路由或客服入口。
        return PopScope(
          canPop: false,
          child: Scaffold(
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(strings.dev_env_switch_title,
                          style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 20),
                      if (_busy) const CircularProgressIndicator(),
                      const SizedBox(height: 20),
                      Text(
                          _busy
                              ? strings.dev_env_switch_busy
                              : _failed
                                  ? strings.dev_env_switch_failed
                                  : strings.dev_env_switch_restart,
                          textAlign: TextAlign.center),
                      if (widget.currentEnvironment != null) ...[
                        const SizedBox(height: 20),
                        Text(
                            '${strings.dev_env_current}: ${widget.currentEnvironment}'),
                        Text(
                            '${strings.dev_env_pending}: ${widget.targetEnvironment}'),
                      ],
                      if (!_busy && _failed && widget.prepare != null) ...[
                        const SizedBox(height: 20),
                        FilledButton(
                            onPressed: _prepare,
                            child: Text(strings.auth_retry)),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}
