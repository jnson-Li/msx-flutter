import 'dart:async';

import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:lifecycle/lifecycle.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_reset_title_widget.dart';

class MSX_Question {
  String question;
  List<String> options;

  MSX_Question({
    required this.question,
    required this.options,
  });
}

class MSXResetFaItemAnswerPage extends StatefulWidget {
  const MSXResetFaItemAnswerPage({
    super.key,
    required this.faBizType,
    required this.faCheckId,
    required this.faResultId,
    this.faResetAuthId,
    this.onAddResetPageNum,
  });

  final MSXFaBizType faBizType;
  final String faCheckId;
  final String faResultId;
  final String? faResetAuthId;

  /// 可选注入答题统计上报回调（用于单元测试隔离网络请求）
  final VoidCallback? onAddResetPageNum;

  @override
  State<MSXResetFaItemAnswerPage> createState() => MSX_ResetFaItemAnswerPageState();
}

class MSX_ResetFaItemAnswerPageState extends State<MSXResetFaItemAnswerPage>
    with LifecycleAware, LifecycleMixin {
  /// 是否可提交
  bool _submitEnable = false;

  late List<MSXResetAnswerModel> _answers;

  Timer? _timer;

  int _seconds = 300;

  @override
  void initState() {
    super.initState();

    var index = [1, 2, 3];
    index.shuffle();
    _answers = index.mapIndexed((index, element) {
      return MSXResetAnswerModel(webNum: index + 1, finalNum: element);
    }).toList();
  }

  @override
  void dispose() {
    _cancelTimer();
    super.dispose();
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        _addResetPageNum();
        _startTimer();
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        break;
      case LifecycleEvent.pop:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final questions = [
      MSX_Question(question: context.l10n().tfa_question1, options: [
        'BTC',
        'ETH',
        'USDT',
        'EOS',
        'XRP',
        'ADA',
        'XWC',
        context.l10n().tfa_ans_other
      ]),
      MSX_Question(question: context.l10n().tfa_question2, options: [
        context.l10n().count_number.format(['≦10']),
        context.l10n().count_number.format(['≦50']),
        context.l10n().count_number.format(['≦100']),
        context.l10n().count_number.format(['≦200']),
        context.l10n().count_number.format(['≦300']),
        context.l10n().tfa_ans_other
      ]),
      MSX_Question(question: context.l10n().tfa_question3, options: [
        'BTC',
        'ETH',
        'USDT',
        'EOS',
        'XRP',
        'ADA',
        'XWC',
        context.l10n().tfa_ans_other
      ]),
    ];

    final m = _seconds ~/ 60;
    final s = _seconds % 60;
    return Scaffold(
      appBar: const MSXJCAppBar(title: ' '),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const MSXResetTitleWidget(),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              height: 1,
              decoration: BoxDecoration(
                color: context.cvColors().bgStrokeTertiaryLine,
              ),
            ),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        context.l10n().tfa_kyc_answer,
                        style: context
                            .h3()
                            .copyWith(fontWeight: MSXFontWeightXT.medium),
                      ),
                      Text(
                        '${context.l10n().tfa_kyc_answer_outtime} ${m < 10 ? '0$m' : m}:${s < 10 ? '0$s' : s}',
                        style: context
                            .h3()
                            .copyWith(fontWeight: MSXFontWeightXT.medium),
                      ),
                    ],
                  ),
                  const SizedBox(height: 35),
                  _questionWidget(context,
                      answer: _answers[0], questions: questions),
                  _separatorWidget(context),
                  _questionWidget(context,
                      answer: _answers[1], questions: questions),
                  _separatorWidget(context),
                  _questionWidget(context,
                      answer: _answers[2], questions: questions),
                  const SizedBox(height: 40),
                  // 底部下一步按钮：采用全圆角胶囊样式，可用态遵循明暗反色主按钮（浅色黑底白字、深色白底黑字），禁用态使用灰底与禁用文字色
                  MSXRoundedButton(
                    context.l10n().copytrade_next_step,
                    onPressed: _onNext,
                    height: 44,
                    borderRadius: 22,
                    textColor: _submitEnable
                        ? context.cvColors().textInverseMain
                        : context.cvColors().textDisable,
                    backgroundColor: _submitEnable
                        ? context.cvColors().bgInversePrimary
                        : context.cvColors().bgInput,
                  ),
                ],
              ),
            ),
            SizedBox(height: MediaQuery.of(context).padding.bottom + 10),
          ],
        ),
      ),
    );
  }

  /// 问题
  Widget _questionWidget(BuildContext context,
      {required MSXResetAnswerModel answer, required List<MSX_Question> questions}) {
    final option = answer.option;
    return MSX_QuestionWidget(
      index: answer.webNum,
      question: questions[answer.finalNum - 1],
      selectOptionIndex: option != null ? option - 1 : null,
      onSelectOption: (option) {
        setState(() {
          answer.option = option + 1;
        });
        _checkData();
      },
    );
  }

  /// 分割线
  Widget _separatorWidget(BuildContext context) {
    return Container(
      height: 1,
      margin: const EdgeInsets.symmetric(vertical: 20),
      color: context.cvColors().bgStrokePrimaryLine,
    );
  }

  /// 检查数据
  void _checkData() {
    final unAnswers = _answers.filter((element) => element.option == null);
    setState(() {
      _submitEnable = unAnswers.isEmpty;
    });
  }

  /// 下一步
  void _onNext() {
    if (_submitEnable) {
      MSXSecurityCenterRouters.goResetFaItemKycPage(
        context,
        faBizType: widget.faBizType,
        faCheckId: widget.faCheckId,
        faResultId: widget.faResultId,
        faResetAuthId: widget.faResetAuthId,
        answerArr: _answers.map((e) => e.toJson()).toList(),
      );
    }
  }

  /// 开始倒计时
  void _startTimer() {
    if (_timer == null) {
      const period = Duration(seconds: 1);
      _timer = Timer.periodic(period, (timer) {
        setState(() {
          _seconds--;
        });
        if (_seconds <= 0) {
          _cancelTimer();
          XCMToast.warning(context.l10n().tfa_answer_tip1);
          context.popUntil(MSXSecurityCenterRouters.resetFaItemMain);
        }
      });
    }
  }

  /// 结束倒计时
  void _cancelTimer() {
    if (_timer != null) {
      _timer?.cancel();
      _timer = null;
    }
  }

  /// 增加答题统计次数
  _addResetPageNum() {
    if (widget.onAddResetPageNum != null) {
      widget.onAddResetPageNum!();
      return;
    }
    MSXSecurityCenterRepository().addResetPageNum(faResultId: widget.faResultId);
  }
}

class MSX_QuestionWidget extends StatelessWidget {
  const MSX_QuestionWidget({
    required this.index,
    required this.question,
    this.selectOptionIndex,
    required this.onSelectOption,
  });

  final int index;
  final MSX_Question question;
  final int? selectOptionIndex;
  final ValueChanged<int> onSelectOption;

  @override
  Widget build(BuildContext context) {
    const crossAxisCount = 2;
    const mainAxisSpacing = 12.0;
    const crossAxisSpacing = 16.0;
    const itemHeight = 30.0;
    final itemWidth =
        (MediaQuery.of(context).size.width - 32 - crossAxisSpacing) /
            crossAxisCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$index. ${question.question}', style: context.h3()),
        GridView.builder(
          shrinkWrap: true,
          itemCount: question.options.length,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.only(top: 15),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            mainAxisSpacing: mainAxisSpacing,
            crossAxisSpacing: crossAxisSpacing,
            childAspectRatio: itemWidth / itemHeight,
          ),
          itemBuilder: (context, index) {
            return InkWell(
              onTap: () {
                onSelectOption.call(index);
              },
              // 答题选项按钮：选中态遵循明暗反色样式（浅色黑底白字、深色白底黑字）
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(3),
                  color: index == selectOptionIndex
                      ? context.cvColors().bgInversePrimary
                      : context.cvColors().bgThird,
                ),
                child: Text(
                  question.options[index],
                  style: context.h3().copyWith(
                      color: index == selectOptionIndex
                          ? context.cvColors().textInverseMain
                          : context.cvColors().textFirst),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
