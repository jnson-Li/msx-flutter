import 'dart:async';

import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_content.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_content_repository.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

/// RWA 现货、合约新闻和研报详情。列表只带摘要，正文从详情接口补齐。
class MSXRwaKlineContentDetailPage extends StatefulWidget {
  const MSXRwaKlineContentDetailPage({
    super.key,
    required this.market,
    required this.item,
  });

  final MSXRwaContentMarket market;
  final MSXRwaContentItem item;

  static Future<void> open(
    BuildContext context, {
    required MSXRwaContentMarket market,
    required MSXRwaContentItem item,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MSXRwaKlineContentDetailPage(
          market: market,
          item: item,
        ),
      ),
    );
  }

  @override
  State<MSXRwaKlineContentDetailPage> createState() =>
      _MSXRwaKlineContentDetailPageState();
}

class _MSXRwaKlineContentDetailPageState
    extends State<MSXRwaKlineContentDetailPage> {
  final MSXRwaContentRepository _repository = MSXRwaContentRepository();
  int _ticket = 0;
  bool _loading = true;
  bool _failed = false;
  String? _body;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  /// 按内容 id 拉正文。页面退出或重新请求后，旧结果不再写回。
  Future<void> _load() async {
    final ticket = ++_ticket;
    try {
      final detail = await _repository.fetchDetail(
        market: widget.market,
        id: widget.item.id,
      );
      if (!mounted || ticket != _ticket) {
        return;
      }
      setState(() {
        _body = detail.body;
        _loading = false;
        _failed = false;
      });
    } catch (error, stackTrace) {
      logger.e(
        'RWA内容详情失败 market=${widget.market.name} id=${widget.item.id} '
        'type=${error.runtimeType}',
        stackTrace: stackTrace,
      );
      if (!mounted || ticket != _ticket) {
        return;
      }
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  void _retry() {
    setState(() {
      _loading = true;
      _failed = false;
    });
    unawaited(_load());
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final body = msxRwaContentDetailText(
      body: _body,
      summary: widget.item.summary,
    );
    return Scaffold(
      backgroundColor: colors.bgFirst,
      // 设计稿导航栏只有返回，标题留在正文区。
      appBar: const MSXJCAppBar(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 标题 16/medium，时间与正文 12、14 regular，间距 12，行高 1.3。
            Text(
              widget.item.title,
              style: colors.textFirst.s16W500.copyWith(height: 1.3),
            ),
            const SizedBox(height: 12),
            Text(
              widget.item.timeText,
              style: colors.textSecond.s12W400.copyWith(height: 1.3),
            ),
            if (_loading) ...[
              const SizedBox(height: 12),
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ],
            if (_failed) ...[
              const SizedBox(height: 12),
              GestureDetector(
                onTap: _retry,
                behavior: HitTestBehavior.opaque,
                child: Text(
                  context.l10n().network_error_and_retry,
                  style: colors.textSecond.s14W400.copyWith(height: 1.3),
                ),
              ),
            ],
            if (body.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                body,
                style: colors.textSecond.s14W400.copyWith(height: 1.3),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
