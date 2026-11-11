import 'dart:typed_data';

import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_state.dart';

/// Mock 数据源模拟的返回场景，用于在页面上查看有数据、空数据和失败三种状态。
enum MSXConsoleMockScenario { normal, empty, error }

/// Mock 数据源抛出的异常，只在示例数据阶段使用。
class MSXConsoleMockException implements Exception {
  const MSXConsoleMockException([this.message = 'mock request failed']);

  final String message;

  @override
  String toString() => 'MSXConsoleMockException: $message';
}

/// 后台 Mock 数据源的公共工具：模拟网络延迟、失败和分页。
///
/// 仅供接口接入前的示例数据使用，接入真实接口后由 Remote 数据源替换。
class MSXConsoleMock {
  MSXConsoleMock._();

  /// 模拟网络延迟；单测中设为 [Duration.zero]。
  static Duration latency = const Duration(milliseconds: 300);

  /// 示例导出文件内容：xlsx 为 zip 格式，以 PK 开头
  static final Uint8List xlsxBytes =
      Uint8List.fromList(const [0x50, 0x4b, 0x03, 0x04]);

  /// 延迟后返回 [builder] 的结果；[scenario] 为 error 时抛出 [MSXConsoleMockException]。
  static Future<T> respond<T>(
    T Function() builder, {
    MSXConsoleMockScenario scenario = MSXConsoleMockScenario.normal,
  }) async {
    if (latency > Duration.zero) {
      await Future<void>.delayed(latency);
    }
    if (scenario == MSXConsoleMockScenario.error) {
      throw const MSXConsoleMockException();
    }
    return builder();
  }

  /// 把完整示例列表按页切分，[page] 从 1 开始；empty 场景始终返回空页。
  static MSXConsolePage<T> paginate<T>(
    List<T> all, {
    required int page,
    required int pageSize,
    MSXConsoleMockScenario scenario = MSXConsoleMockScenario.normal,
  }) {
    if (scenario == MSXConsoleMockScenario.empty || page < 1 || pageSize < 1) {
      return const MSXConsolePage.empty();
    }
    final start = (page - 1) * pageSize;
    if (start >= all.length) {
      return const MSXConsolePage.empty();
    }
    final end = start + pageSize > all.length ? all.length : start + pageSize;
    return MSXConsolePage(
      items: all.sublist(start, end),
      hasMore: end < all.length,
    );
  }
}
