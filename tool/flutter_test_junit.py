#!/usr/bin/env python3
"""Convert Flutter's additional JSON reporter to GitLab JUnit, without rerunning tests."""
import argparse
import json
from pathlib import Path
import re
import sys
import xml.etree.ElementTree as ET


def clean(value):
    # XML 1.0 cannot contain terminal control characters; ElementTree escapes markup.
    return re.sub(r'[\x00-\x08\x0b\x0c\x0e-\x1f]', '', str(value))


def convert(source, output):
    suites, tests, completed = {}, {}, False
    problem = None
    try:
        with source.open(encoding='utf-8') as stream:
            for line in stream:
                event = json.loads(line)
                kind = event['type']
                if kind == 'suite':
                    suite = event['suite']
                    suites[suite['id']] = suite.get('path', 'flutter')
                elif kind == 'testStart':
                    test = event['test']
                    tests[test['id']] = dict(test, start=event.get('time', 0), errors=[])
                elif kind == 'error':
                    tests[event['testID']]['errors'].append(
                        clean(event.get('error', '')) + '\n' + clean(event.get('stackTrace', '')))
                elif kind == 'testDone':
                    tests[event['testID']]['done'] = event
                elif kind == 'done':
                    completed = True
                    if not event.get('success'):
                        problem = 'Flutter test run did not succeed'
    except (OSError, ValueError, KeyError, TypeError):
        # Do not print raw JSON: it may include application logs or session information.
        problem = 'Flutter test report is missing or malformed'
    if not completed:
        problem = problem or 'Flutter test run has no completion event'

    root = ET.Element('testsuites')
    groups, names = {}, set()
    for ident, test in tests.items():
        done = test.get('done', {})
        failed = bool(test['errors']) or done.get('result') in ('failure', 'error')
        # Successful loader/setup/teardown events are hidden and are not user test cases.
        if done.get('hidden') and not failed:
            continue
        path = suites.get(test.get('suiteID'), 'flutter')
        try:
            path = Path(path).resolve().relative_to(Path.cwd().resolve()).as_posix()
        except ValueError:
            path = str(path)
        if path not in groups:
            groups[path] = ET.SubElement(root, 'testsuite', name=clean(path))
        name = clean(test.get('name', ident))
        if (path, name) in names:
            name += f' [id={ident}]'
        names.add((path, name))
        case = ET.SubElement(groups[path], 'testcase', classname=clean(path),
                             name=name, file=clean(path),
                             time=str(max(0, done.get('time', test['start']) - test['start']) / 1000))
        if failed:
            ET.SubElement(case, 'failure', message='Flutter test failed').text = '\n'.join(test['errors'])
        elif not done:
            ET.SubElement(case, 'error', message='Test did not finish')
        elif done.get('skipped'):
            ET.SubElement(case, 'skipped')

    has_failure = any(case.find('failure') is not None or case.find('error') is not None
                      for suite in root for case in suite)
    if problem and not has_failure:
        suite = ET.SubElement(root, 'testsuite', name='flutter.runner')
        case = ET.SubElement(suite, 'testcase', classname='flutter.runner',
                             name='Test run incomplete', time='0')
        ET.SubElement(case, 'error', message=problem)
    for node in [*root, root]:
        cases = list(node.iter('testcase'))
        node.set('tests', str(len(cases)))
        node.set('failures', str(sum(c.find('failure') is not None for c in cases)))
        node.set('errors', str(sum(c.find('error') is not None for c in cases)))
        node.set('skipped', str(sum(c.find('skipped') is not None for c in cases)))
        node.set('time', str(sum(float(c.get('time', '0')) for c in cases)))
    output.parent.mkdir(parents=True, exist_ok=True)
    ET.ElementTree(root).write(output, encoding='utf-8', xml_declaration=True)
    return 1 if problem or has_failure else 0


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source', type=Path)
    parser.add_argument('output', type=Path)
    args = parser.parse_args()
    sys.exit(convert(args.source, args.output))
