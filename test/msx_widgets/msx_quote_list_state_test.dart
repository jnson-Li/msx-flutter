import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_widgets/msx_quote_list_state.dart';

void main() {
  test('有条目时保留列表，失败优先于加载，加载结束的空列表才是暂无数据', () {
    expect(
      msxQuoteListBody(loading: true, failed: false, hasItems: false),
      MSXQuoteListBody.loading,
    );
    expect(
      msxQuoteListBody(loading: true, failed: true, hasItems: false),
      MSXQuoteListBody.network,
    );
    expect(
      msxQuoteListBody(loading: false, failed: true, hasItems: false),
      MSXQuoteListBody.network,
    );
    expect(
      msxQuoteListBody(loading: false, failed: false, hasItems: false),
      MSXQuoteListBody.empty,
    );
    expect(
      msxQuoteListBody(loading: false, failed: true, hasItems: true),
      MSXQuoteListBody.content,
    );
  });
}
