import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_k_line/msx_utils/msx_kline_chart_slot.dart';

void main() {
  test('loading chart slot matches the chart instead of the 400 placeholder',
      () {
    // 进入详情或切换最新价/标记价时数据为空。主图 373、无副图时图表是 437，
    // 旧逻辑仍占 400，底部就会溢出 37。
    const chartHeight = 373.0;
    final block = msxKlineChartBlockHeight(
      showKChart: true,
      chartHeight: chartHeight,
      secondaryCount: 0,
    );
    final slot = msxKlineHeaderChartSlotHeight(
      isOpen: true,
      loadFailed: false,
      showKChart: true,
      chartHeight: chartHeight,
      secondaryCount: 0,
    );

    expect(block, 437);
    expect(slot, block);
    expect(block - msxKlineClosedChartSlotHeight, 37);
  });

  test('chart slot follows chart height and secondary panes while open', () {
    expect(
      msxKlineHeaderChartSlotHeight(
        isOpen: true,
        loadFailed: false,
        showKChart: true,
        chartHeight: 300,
        secondaryCount: 0,
      ),
      364,
    );
    expect(
      msxKlineHeaderChartSlotHeight(
        isOpen: true,
        loadFailed: false,
        showKChart: true,
        chartHeight: 330,
        secondaryCount: 1,
      ),
      458,
    );
    expect(
      msxKlineChartBlockHeight(
        showKChart: true,
        chartHeight: 330,
        secondaryCount: 1,
      ),
      458,
    );
  });

  test('depth, closed market and load failure keep their own slot', () {
    expect(
      msxKlineHeaderChartSlotHeight(
        isOpen: true,
        loadFailed: false,
        showKChart: false,
        chartHeight: 373,
        secondaryCount: 2,
      ),
      332,
    );
    expect(
      msxKlineChartBlockHeight(
        showKChart: false,
        chartHeight: 373,
        secondaryCount: 2,
      ),
      332,
    );
    expect(
      msxKlineHeaderChartSlotHeight(
        isOpen: false,
        loadFailed: false,
        showKChart: true,
        chartHeight: 373,
        secondaryCount: 0,
      ),
      msxKlineClosedChartSlotHeight,
    );
    expect(
      msxKlineHeaderChartSlotHeight(
        isOpen: true,
        loadFailed: true,
        showKChart: true,
        chartHeight: 373,
        secondaryCount: 0,
      ),
      msxKlineClosedChartSlotHeight,
    );
  });
}
