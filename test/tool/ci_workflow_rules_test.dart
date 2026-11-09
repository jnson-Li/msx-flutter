import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

void main() {
  final ci = loadYaml(File('.gitlab-ci.yml').readAsStringSync()) as YamlMap;
  final rules = ci['workflow']['rules'] as YamlList;

  // 按顺序读取真实 YAML 规则；当前规则只使用 Bash 与 GitLab 语义一致的
  // 字符串判空、相等比较和 &&，不模拟 GitLab 的完整表达式语言。
  // CI 变量通过独立环境传入，避免本地或 Runner 的变量影响测试场景。
  String matchingWhen(Map<String, String> variables, {YamlList? jobRules}) {
    for (final rule in (jobRules ?? rules).cast<YamlMap>()) {
      final condition = rule['if'] as String?;
      if (condition != null) {
        final result = Process.runSync(
          '/bin/bash',
          ['-c', 'if [[ $condition ]]; then exit 0; else exit 1; fi'],
          environment: variables,
          includeParentEnvironment: false,
        );
        expect(result.stderr, isEmpty, reason: condition);
        expect(result.exitCode, anyOf(0, 1), reason: condition);
        if (result.exitCode != 0) continue;
      }
      return rule['when'] as String? ?? 'on_success';
    }
    return 'never';
  }

  bool allows(Map<String, String> variables, {YamlList? jobRules}) =>
      matchingWhen(variables, jobRules: jobRules) != 'never';

  test('push with an open MR creates only the MR pipeline', () {
    const context = {
      'CI_COMMIT_BRANCH': 'feature/example',
      'CI_OPEN_MERGE_REQUESTS': 'app/flutter_jc!123',
    };
    expect(allows({...context, 'CI_PIPELINE_SOURCE': 'push'}), isFalse);
    expect(
      allows({...context, 'CI_PIPELINE_SOURCE': 'merge_request_event'}),
      isTrue,
    );
  });

  test(
      'new commits cancel interruptible checks while iOS uploads stay protected',
      () {
    expect(ci['workflow']['auto_cancel']['on_new_commit'], 'interruptible');
    expect(ci['.ios_job']['interruptible'], isFalse);
  });

  test('each new commit pushed to an existing MR can start a new pipeline', () {
    for (final sha in ['old-commit', 'new-commit']) {
      expect(
        allows({
          'CI_PIPELINE_SOURCE': 'merge_request_event',
          'CI_COMMIT_SHA': sha,
          'CI_OPEN_MERGE_REQUESTS': 'app/flutter_jc!123',
        }),
        isTrue,
      );
    }
  });

  test('branch pushes without an open MR still run', () {
    expect(
      allows({
        'CI_PIPELINE_SOURCE': 'push',
        'CI_COMMIT_BRANCH': 'feature/example',
      }),
      isTrue,
    );
  });

  test('target branch pushes after merging still run', () {
    expect(
      allows({'CI_PIPELINE_SOURCE': 'push', 'CI_COMMIT_BRANCH': 'main'}),
      isTrue,
    );
  });

  test('main_qa push pipeline remains available when it is also an MR source', () {
    const context = {
      'CI_PIPELINE_SOURCE': 'push',
      'CI_COMMIT_BRANCH': 'main_qa',
      'CI_OPEN_MERGE_REQUESTS': 'app/flutter_jc!456',
    };
    expect(allows(context), isTrue);
  });

  test('tag pushes still run', () {
    expect(
      allows({'CI_PIPELINE_SOURCE': 'push', 'CI_COMMIT_TAG': 'v1.0.0'}),
      isTrue,
    );
  });

  for (final source in ['web', 'api', 'trigger', 'pipeline', 'schedule']) {
    test('$source remains available on a branch with an open MR', () {
      expect(
        allows({
          'CI_PIPELINE_SOURCE': source,
          'CI_COMMIT_BRANCH': 'feature/example',
          'CI_OPEN_MERGE_REQUESTS': 'app/flutter_jc!123',
        }),
        isTrue,
      );
    });
  }

  test('approval does not change pipeline eligibility or skip MR checks', () {
    for (final approved in ['true', 'false']) {
      for (final type in ['detached', 'merged_result', 'merge_train']) {
        expect(
          allows({
            'CI_PIPELINE_SOURCE': 'merge_request_event',
            'CI_MERGE_REQUEST_APPROVED': approved,
            'CI_MERGE_REQUEST_EVENT_TYPE': type,
          }),
          isTrue,
          reason: 'approved=$approved, type=$type',
        );
      }
    }
  });

  test('unmatched pipeline sources without a branch or tag remain excluded',
      () {
    expect(allows({'CI_PIPELINE_SOURCE': 'api'}), isFalse);
  });

  Map<String, String> selectedJobs(Map<String, String> context) {
    final jobs = <String, String>{};
    for (final entry in ci.entries) {
      final name = entry.key as String;
      final job = entry.value;
      if (name.startsWith('.') || job is! YamlMap) continue;
      if (job['script'] == null && job['trigger'] == null && job['extends'] == null) {
        continue;
      }
      final parent = job['extends'] as String?;
      final jobRules = (job['rules'] ??
          (parent == null ? null : ci[parent]['rules'])) as YamlList;
      final when = matchingWhen(context, jobRules: jobRules);
      if (when != 'never') jobs[name] = when;
    }
    return jobs;
  }

  const scheduled = {
    'CI_PIPELINE_SOURCE': 'schedule',
    'CI_COMMIT_BRANCH': 'main_qa',
  };

  test('coverage schedule runs only flutter-coverage', () {
    expect(selectedJobs({...scheduled, 'MSX_SCHEDULE_TASK': 'coverage'}),
        {'flutter-coverage': 'on_success'});
  });

  test('8 PM schedule automatically runs only test Android FIR, iOS FIR and iOS TestFlight', () {
    expect(selectedJobs({...scheduled, 'MSX_SCHEDULE_TASK': 'package'}), {
      'android_test_fir': 'on_success',
      'ios_test_adhoc_fir': 'on_success',
      'ios_test_store_testflight_public': 'on_success',
    });
    expect(selectedJobs({
      ...scheduled,
      'CI_COMMIT_BRANCH': 'main',
      'MSX_SCHEDULE_TASK': 'package',
    }), isEmpty);
  });

  test('missing or unknown schedule selectors do not start any jobs', () {
    expect(selectedJobs(scheduled), isEmpty);
    expect(selectedJobs({...scheduled, 'MSX_SCHEDULE_TASK': 'unknown'}), isEmpty);
  });

  test('schedule selectors do not make ordinary builds automatic', () {
    for (final source in ['push', 'web', 'api', 'trigger', 'merge_request_event']) {
      final jobs = selectedJobs({
        ...scheduled,
        'CI_PIPELINE_SOURCE': source,
        'MSX_SCHEDULE_TASK': 'package',
      });
      expect(jobs['android_test_fir'], 'manual', reason: source);
      expect(jobs['ios_test_adhoc_fir'], 'manual', reason: source);
      expect(jobs['ios_test_store_testflight_public'], 'manual', reason: source);
      expect(jobs, isNot(contains('flutter-coverage')), reason: source);
    }
  });

  test('MR description check rejects blank descriptions without logging them',
      () {
    final job = ci['check-mr-description'] as YamlMap;
    final commands = (job['script'] as YamlList).cast<String>();
    const cases = <String?, int>{
      null: 1,
      '': 1,
      ' \t\r\n': 1,
      '修复说明': 0,
      ' \n## Summary\nFix the pipeline.\n': 0,
    };
    for (final entry in cases.entries) {
      final description = entry.key;
      final result = Process.runSync(
        '/bin/sh',
        ['-ec', commands.join('\n')],
        environment: {
          if (description != null) 'CI_MERGE_REQUEST_DESCRIPTION': description,
        },
        includeParentEnvironment: false,
      );
      expect(result.exitCode, entry.value);
      expect(result.stdout, isEmpty);
      if (entry.value == 1) {
        expect(result.stderr, contains('Run pipeline'));
      } else {
        expect(result.stderr, isEmpty);
      }
    }
  });

  test('MR description gates analysis and the test child only', () {
    final description = ci['check-mr-description'] as YamlMap;
    final analysis = ci['flutter-analyze'] as YamlMap;
    final bridge = ci['flutter-test-mr'] as YamlMap;
    final template = ci[analysis['extends']] as YamlMap;
    expect(description['allow_failure'], isFalse);
    expect(analysis['needs'] ?? template['needs'], ['check-mr-description']);
    expect(bridge['needs'], ['flutter-analyze']);
    expect(template['needs'], isEmpty);
    for (final source in ['merge_request_event', 'push', 'schedule', 'parent_pipeline']) {
      final context = {'CI_PIPELINE_SOURCE': source};
      final isMr = source == 'merge_request_event';
      for (final rules in [description['rules'], template['rules'], bridge['rules']]) {
        expect(allows(context, jobRules: rules as YamlList), isMr, reason: source);
      }
    }
  });

  // 验证两个检查任务实际继承的规则，防止只修改模板却被任务自身规则覆盖。
  // MR 直接运行分析，由独立入口生成自动/手动测试子流水线；
  // 普通 flutter-test 仅在生成的 MR 子流水线中启用。
  for (final name in ['flutter-analyze', 'flutter-test']) {
    final job = ci[name] as YamlMap;
    final template = ci[job['extends']] as YamlMap;
    final checkRules = (job['rules'] ?? template['rules']) as YamlList?;

    test('$name can be canceled when a newer MR commit arrives', () {
      expect(job['interruptible'] ?? template['interruptible'], isTrue);
    });

    test('$name has the expected eligibility during MR review', () {
      expect(checkRules, isNotNull);
      expect(job['allow_failure'], isNot(true));
      expect(template['allow_failure'], isNot(true));
      for (final approved in ['true', 'false']) {
        for (final type in ['detached', 'merged_result', 'merge_train']) {
          expect(
            allows({
              'CI_PIPELINE_SOURCE': 'merge_request_event',
              'CI_MERGE_REQUEST_APPROVED': approved,
              'CI_MERGE_REQUEST_EVENT_TYPE': type,
            }, jobRules: checkRules),
            name == 'flutter-analyze',
            reason: 'approved=$approved, type=$type',
          );
        }
      }
    });

    for (final branch in ['main_qa', 'main']) {
      test('$name is excluded from post-merge pushes to $branch', () {
        expect(checkRules, isNotNull);
        final context = {
          'CI_PIPELINE_SOURCE': 'push',
          'CI_COMMIT_BRANCH': branch,
          'CI_COMMIT_MESSAGE': '修复交易页面显示',
        };
        expect(allows(context), isTrue);
        expect(allows(context, jobRules: checkRules), isFalse);
      });
    }

    test('$name does not run on manual or scheduled main_qa pipelines', () {
      for (final source in ['web', 'api', 'trigger', 'pipeline', 'schedule']) {
        expect(allows({
          'CI_PIPELINE_SOURCE': source, 'CI_COMMIT_BRANCH': 'main_qa',
        }, jobRules: checkRules), isFalse, reason: source);
      }
    });

    test('$name excludes feature pushes, tags and manual pipelines',
        () {
      expect(checkRules, isNotNull);
      for (final source in ['push', 'web', 'api', 'trigger', 'schedule']) {
        expect(
          allows({
            'CI_PIPELINE_SOURCE': source,
            'CI_COMMIT_BRANCH': 'feature/example',
          }, jobRules: checkRules),
          isFalse,
          reason: source,
        );
      }
      expect(
        allows({
          'CI_PIPELINE_SOURCE': 'push',
          'CI_COMMIT_TAG': 'v1.0.0',
        }, jobRules: checkRules),
        isFalse,
      );
    });
  }
}
