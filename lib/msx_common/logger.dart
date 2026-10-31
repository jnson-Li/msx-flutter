import 'package:flutter_mana/flutter_mana.dart';
import 'package:logger/logger.dart';

var logger = createAppLogger();

/// 只在调试助手启用后采集；控制台与 Mana 接收同一个保留级别的 OutputEvent。
/// 内部 Release 包也需放行日志，普通构建继续使用 Logger 默认过滤器。
Logger createAppLogger({bool collectForMana = false, LogOutput? consoleOutput}) {
  final console = consoleOutput ?? ConsoleOutput();
  return Logger(
    filter: collectForMana ? ProductionFilter() : null,
    output: collectForMana
        ? MultiOutput([console, ManaLoggerCollector()])
        : console,
  );
}
