import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_home_ranking_follow_gate.dart';

void main() {
  test('旧榜单销毁不能取消新榜单已经开始的第一次加载', () {
    final gate = MSXHomeRankingFollowGate();

    final first = gate.begin();
    final second = gate.begin();

    expect(first.shouldStart, isTrue);
    expect(second.shouldStart, isFalse);
    expect(gate.end(first.generation), isFalse);
    expect(gate.isRunning, isTrue);

    expect(gate.end(second.generation), isTrue);
    expect(gate.isRunning, isFalse);
    expect(gate.end(second.generation), isFalse);
  });

  test('停止之后再次进入首页会重新开始加载', () {
    final gate = MSXHomeRankingFollowGate();
    final first = gate.begin();
    expect(gate.end(first.generation), isTrue);

    final second = gate.begin();
    expect(second.shouldStart, isTrue);
    expect(second.generation, isNot(first.generation));
    expect(gate.isRunning, isTrue);
  });
}
