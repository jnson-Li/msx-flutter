import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_depth_precision_controller.dart';

void main() {
  const btcList = ['0.01', '0.1', '1', '10', '100'];

  group('shouldResetDepthPrecision', () {
    test('首次进入没有步进时重置为最小档位', () {
      expect(
          shouldResetDepthPrecision(
              precisionList: btcList, currentPrecision: null, force: false),
          isTrue);
    });

    test('强制刷新时重置', () {
      expect(
          shouldResetDepthPrecision(
              precisionList: btcList, currentPrecision: '1', force: true),
          isTrue);
    });

    test('已有步进且仍在档位列表内时保留用户选择', () {
      expect(
          shouldResetDepthPrecision(
              precisionList: btcList, currentPrecision: '1', force: false),
          isFalse);
    });

    test('切换市场后旧步进不在新档位列表内时重置', () {
      expect(
          shouldResetDepthPrecision(
              precisionList: ['0.0001', '0.001', '0.01'],
              currentPrecision: '100',
              force: false),
          isTrue);
    });

    test('档位列表为空时不重置，避免越界取值', () {
      expect(
          shouldResetDepthPrecision(
              precisionList: const [], currentPrecision: null, force: true),
          isFalse);
    });
  });

  group('resolveSelectedDepthPrecision', () {
    test('本地选择有效时优先使用本地值', () {
      expect(
          resolveSelectedDepthPrecision(
              precisionList: btcList,
              localPrecision: '10',
              pagePrecision: '0.01'),
          '10');
    });

    test('盘口重建后本地值为空时回退页面持有的步进', () {
      expect(
          resolveSelectedDepthPrecision(
              precisionList: btcList, localPrecision: '', pagePrecision: '1'),
          '1');
    });

    test('页面步进也缺失时回退档位列表首项', () {
      expect(
          resolveSelectedDepthPrecision(
              precisionList: btcList, localPrecision: '', pagePrecision: null),
          '0.01');
    });

    test('切换市场后本地和页面步进都失效时回退新市场最小档位', () {
      expect(
          resolveSelectedDepthPrecision(
              precisionList: ['0.0001', '0.001'],
              localPrecision: '100',
              pagePrecision: '10'),
          '0.0001');
    });

    test('档位列表为空时保持本地值，不抛异常', () {
      expect(
          resolveSelectedDepthPrecision(
              precisionList: const [], localPrecision: '', pagePrecision: '1'),
          '');
    });
  });
}
