"""从同一次测试的 LCOV 生成统一口径报告；不将未采集源码伪装成零覆盖或已覆盖。"""
import argparse
import csv
import fnmatch
import json
import re
from datetime import datetime, timezone
from pathlib import Path
import xml.etree.ElementTree as ET


OUTPUTS = ('lcov.filtered.info', 'summary.json',
           '模块覆盖率.csv', '单测覆盖率报告.md')

# 说明仅用于展示，不参与过滤；实际生效的模式始终来自 coverage_exclusions.txt。
# 报告和后台交付文档共用这组用途说明，避免把排除生成实现误解为跳过业务测试。
EXCLUSION_DETAILS = {
    '**/*.g.dart': (
        '生成的 Dart 辅助实现；当前项目主要为 JSON 序列化与反序列化代码',
        '接口响应、缓存或钱包记录与 Model 之间的字段转换',
        '排除生成器产物；手写 Model、字段兼容和业务转换仍需测试'),
    '**/*.freezed.dart': (
        'Freezed 生成的不可变数据类、copyWith、相等性和联合类型辅助实现',
        '使用 Freezed 定义状态或数据对象时生成；保留规则以覆盖后续生成文件',
        '排除生成的样板实现；源数据定义与状态流转仍需测试'),
    'lib/generated/*': (
        '资源路径常量；当前为 jc_assets.dart 中图片、图标等本地资源的 Dart 引用',
        '页面通过常量加载 assets/ 下的图片、SVG 和其他资源',
        '排除资源索引生成文件；不排除使用资源的页面和交互逻辑'),
    'lib/l10n/generated/*': (
        '由 ARB 和本地化生成器生成的文案访问、消息查找及语言加载实现',
        '页面初始化语言、读取翻译文案及切换语言',
        '生成代码容易被页面测试附带执行，不计入手写代码覆盖率；手写本地化配置和业务行为仍需测试'),
    'lib/msx_apis/pigeon/AppHostApi.dart': (
        'Pigeon 生成的 Flutter 与 Android/iOS 通信协议、消息通道和编解码实现',
        'Flutter 调用原生路由、Passkey、权限、屏幕方向等能力，或接收原生回调',
        '排除协议生成实现；手写桥接处理、权限和异常行为仍需测试'),
    'lib/msx_router/msx_generated_route_paths.dart': (
        '根据 routes_config.yaml 生成的路由枚举及路径映射',
        '导航时用类型化路由名获取路径，或由路径查找对应枚举',
        '排除路由配置展开的生成文件；手写路由映射、鉴权和导航行为仍需测试'),
    'lib/msx_router/msx_generated_typed_params.dart': (
        '根据 routes_config.yaml 生成的页面参数类及 toMap/fromMap 转换',
        'K 线等页面跳转时传递和读取 market、type 等类型化参数',
        '排除参数模板生成实现；调用方的参数校验、缺失和非法值处理仍需测试'),
    'lib/msx_widgets/msx_widget_showcase_page.dart': (
        '开发调试用组件展示页，包含演示布局和模拟交互',
        '通过 Debug 个人中心入口预览公共组件及交互效果',
        '精确排除开发演示页；实际公共组件继续统计和测试，不跳过测试执行'),
}


def exclusion_table(patterns):
    rows = ['| 排除规则 | 文件用途 | 使用场景 | 排除原因与测试边界 |',
            '| --- | --- | --- | --- |']
    for pattern in patterns:
        details = EXCLUSION_DETAILS.get(pattern, ('未配置用途说明', '需核实使用场景', '需审核排除依据'))
        rows.append('| `' + pattern + '` | ' + ' | '.join(details) + ' |')
    return rows


def patterns_from(path):
    return [line.strip() for line in path.read_text(encoding='utf-8').splitlines()
            if line.strip() and not line.lstrip().startswith('#')]


def excluded(name, patterns):
    return any(fnmatch.fnmatchcase(name, pattern) for pattern in patterns)


def parse_lcov(path, root):
    # 使用源码相对路径并合并重复记录，输出计数从 DA 重算，避免信任不一致的 LF/LH。
    records, current = {}, None
    for number, line in enumerate(path.read_text(encoding='utf-8').splitlines(), 1):
        if line.startswith('SF:'):
            source = Path(line[3:])
            source = (root / source).resolve() if not source.is_absolute() else source.resolve()
            if not source.is_relative_to(root):
                raise ValueError(f'LCOV source outside project at line {number}')
            name = source.relative_to(root).as_posix()
            current = None
            if name.startswith('lib/') and name.endswith('.dart'):
                if not source.is_file():
                    raise ValueError(f'LCOV source missing: {name}')
                current = records.setdefault(name, {})
        elif line.startswith('DA:'):
            parts = line[3:].split(',')
            try:
                row, hits = int(parts[0]), int(parts[1])
                if row <= 0 or hits < 0:
                    raise ValueError()
            except (ValueError, IndexError) as error:
                raise ValueError(f'Invalid DA at line {number}') from error
            if current is not None:
                current[row] = current.get(row, 0) + hits
        elif line == 'end_of_record':
            current = None
    return records


def totals(records):
    return {'files': len(records), 'lines': sum(len(v) for v in records.values()),
            'covered': sum(sum(hits > 0 for hits in v.values()) for v in records.values())}


def ratio(values):
    return values['covered'] / values['lines'] if values['lines'] else 0


# 排查用途按源码声明和路径职责初筛，不输出源码字符串常量，避免泄露配置内容。
# 分类只给出核查方向；是否存在可执行行、是否被测试加载，仍需 Dart 工具和调用链确认。
MODULE_SCENARIOS = {
    'cex_copy_trade': '跟单交易', 'l10n': '语言切换及文案加载',
    'msx_apis': '接口访问与数据订阅', 'msx_common': '公共基础能力',
    'msx_common_page': '公共页面', 'msx_dev_tool': '开发调试入口',
    'msx_error_report': '错误采集与上报', 'msx_events_track': '事件埋点',
    'msx_futures': '合约交易', 'msx_home': '首页与充值展示',
    'msx_home_futures': '合约首页与跟单', 'msx_invitation': '邀请及合伙人',
    'msx_k_line': 'K 线与行情图表', 'msx_manager': '用户信息和服务管理',
    'msx_market': '行情及自选列表', 'msx_pay': '支付、卡及法币交易',
    'msx_quota': '行情筛选与展示', 'msx_quota_futures': '合约行情列表',
    'msx_router': '路由配置和导航', 'msx_single_webview': '内嵌网页',
    'msx_spot_funds_history': '现货资金流水', 'msx_spot_trade': '现货交易',
    'msx_untils': '公共运行时工具', 'msx_user_center': '个人中心',
    'msx_wallets': '资产及充提', 'msx_web3_wallet': 'Web3 钱包',
    'msx_welfare_center': '福利和优惠券', 'msx_widgets': '公共 UI 组件',
    'msx_finance': '理财和质押', 'msx_2fa': '二次验证',
    'msx_identity_verification': '身份验证', 'msx_login': '登录及账号绑定',
    'msx_main': '主入口、搜索及钱包展示', 'msx_security_center': '安全中心',
    'msx_settings': '通知与设置', 'msx_web3_assets': 'Web3 资产及保险库',
    'msx_xcard': 'XCard 申卡和 KYC',
}


def missing_source_details(root, name):
    source = (root / name).read_text(encoding='utf-8')
    # 词法初筛不等同于 Dart AST：移除注释后仅提取标识符，分类结论保持为待核查。
    code = re.sub(r'/\*.*?\*/|//[^\n]*', '', source, flags=re.S)
    symbols = re.findall(r'^\s*(?:(?:abstract|final|base|sealed|interface)\s+)*'
                         r'(?:class|enum|mixin|extension|typedef)\s+(\w+)', code, re.M)
    identity = '；声明：' + '、'.join(symbols[:3]) if symbols else ''
    parts = name.split('/')
    module = parts[2] if len(parts) > 2 and parts[1] == 'msx_biz' else parts[1]
    scenario = MODULE_SCENARIOS.get(module, '项目公共代码；具体调用入口待确认')
    lower = name.lower()
    if not code.strip():
        purpose, use, reason = ('空文件或仅注释的候选文件', '核对是否仅为占位或历史保留文件',
                                '未采集；优先确认是否没有可执行行，不按零覆盖或自动排除处理')
    elif re.fullmatch(r"\s*(?:(?:export|import|library|part)\b[^;]*;\s*)+", code):
        purpose, use, reason = ('库导出或组合入口', '供调用方集中 import/export 模块能力',
                                '未采集；入口可能只有指令，应追踪实际实现文件的覆盖记录')
    elif '/l10n/generated/' in name:
        purpose, use, reason = ('本地化生成的消息初始化或分发实现', '初始化对应语言的消息查找与加载',
                                '默认口径纳入但未采集；核对语言初始化和加载路径，不按零覆盖或自动排除处理')
    elif '.sql.dart' in name:
        purpose, use, reason = ('数据库相关 Dart 文件（是否仍为有效实现待确认）', '核对钱包本地数据读写及建表入口',
                                '未采集；确认文件实际内容、调用入口及数据库测试是否加载它')
    elif re.search(r'\babstract\s+(?:interface\s+)?class\b|\btypedef\b|\benum\b', code) and not re.search(r'\bextends\s+(?:State|StatelessWidget|StatefulWidget)\b', code):
        purpose, use, reason = ('接口、回调或枚举定义候选', '为模块定义协作契约、回调类型或状态取值',
                                '未采集；核对是否只有声明，或还包含构造、扩展方法及映射逻辑；后者需要对应测试')
    elif any(word in lower for word in ('widget', 'dialog', 'page', 'sheet', 'view', 'painter')) or re.search(r'\bextends\s+(?:State|StatelessWidget|StatefulWidget)\b', code):
        purpose, use, reason = ('页面、弹窗或 UI 组件', '页面进入、组件构建、用户操作及状态展示',
                                '未采集；核对 Widget 测试是否构建此组件、相关路由和交互分支是否进入，并检查采集路径')
    elif 'repository' in lower or 'service' in lower or 'controller' in lower or 'provider' in lower or 'tickers_map' in lower:
        purpose, use, reason = ('数据访问、服务或状态管理实现', '初始化、请求/订阅、状态更新和资源释放',
                                '未采集；核对测试是否仅 mock 了实现、真实实例是否加载及依赖是否隔离，按实际行为补测')
    elif 'model' in lower or 'entity' in lower:
        purpose, use, reason = ('数据模型或实体', '接口/缓存数据解析、字段承载及数据转换',
                                '未采集；核对是否只有字段声明；有解析、默认值或转换行为时检查对应输入与边界测试')
    elif 'binding' in lower:
        purpose, use, reason = ('依赖绑定实现', '进入对应路由时注册 Controller 或服务依赖',
                                '未采集；核对路由测试是否经过绑定，以及依赖创建、清理是否有验证')
    elif any(word in lower for word in ('const', 'enum', 'typedef', 'keys', 'params', 'final_data')):
        purpose, use, reason = ('配置、常量或参数定义候选', '提供共享配置、标识及调用参数',
                                '未采集；区分静态定义与运行时 getter/校验逻辑，有可执行逻辑时继续核对调用和测试')
    else:
        purpose, use, reason = ('工具或模块实现，具体职责需结合声明确认', '调用辅助方法、格式化、计算或模块初始化',
                                '未采集；追踪调用方和对应测试，区分未加载、无可执行行与采集范围问题')
    return purpose + identity, scenario + '：' + use, reason


def missing_sources_table(root, missing):
    rows = ['以下为源码声明与文件角色初筛，用途不代表已确认线上使用；共同排查原因是本次覆盖率数据中没有该文件的记录。',
            '缺失记录无法单独证明未测试、未使用或应被排除；下面列出逐文件用途及下一步核查方向。', '',
            '| 文件 | 用途（源码初筛） | 使用场景 | 排查原因与建议 |',
            '| --- | --- | --- | --- |']
    for name in missing:
        values = missing_source_details(root, name)
        rows.append('| `' + name + '` | ' + ' | '.join(v.replace('|', '\\|').replace('\n', ' ') for v in values) + ' |')
    return rows


def generate(root, source, exclusions, output, summary_only=False, print_only=False):
    patterns = patterns_from(exclusions)
    records = parse_lcov(source, root)
    filtered = {p: v for p, v in records.items() if not excluded(p, patterns)}
    raw, actual = totals(records), totals(filtered)
    if actual['lines'] == 0:
        raise ValueError('No executable lib lines after filtering')
    # 简要模式只解析本次数据；CI 的 print_only 不写报告文件，仅在成功时打印结果。
    # 本地仍可使用 summary_only 或完整模式生成文件，过滤口径保持一致。
    if summary_only or print_only:
        summary = {'generated_at_utc': datetime.now(timezone.utc).isoformat(),
                   'scope': 'lib', 'input': str(source.relative_to(root)),
                   'exclusions': patterns, 'raw': raw, 'filtered': actual,
                   'coverage_percent': round(ratio(actual) * 100, 4)}
        headline = (f'最新单测行覆盖率：{ratio(actual):.2%}'
                    f'（已覆盖 {actual["covered"]:,} / 可执行 {actual["lines"]:,} 行，'
                    f'已记录 {actual["files"]:,} 个文件）')
        if not print_only:
            output.mkdir(parents=True, exist_ok=True)
            (output / 'summary.json').write_text(json.dumps(summary, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
            (output / '单测覆盖率报告.md').write_text(
                '# 最新单测覆盖率\n\n' + headline + '\n\n'
                + f'生成时间（UTC）：{summary["generated_at_utc"]}\n\n'
                + '范围：lib/，按当前排除清单过滤；仅统计测试工具已记录的可执行行。\n',
                encoding='utf-8')
        print(headline, flush=True)
        print(f'FILTERED_LINE_COVERAGE={ratio(actual) * 100:.2f}%', flush=True)
        return
    sources = {p.relative_to(root).as_posix() for p in (root / 'lib').rglob('*.dart')
               if not excluded(p.relative_to(root).as_posix(), patterns)}
    missing = sorted(sources - filtered.keys())
    modules = {}
    for name, lines in filtered.items():
        parts = name.split('/')
        module = parts[1] if len(parts) > 2 else '(lib 根目录)'
        modules.setdefault(module, {})[name] = lines
    summary = {'generated_at_utc': datetime.now(timezone.utc).isoformat(),
               'scope': 'lib', 'input': str(source.relative_to(root)),
               'exclusions': patterns, 'raw': raw, 'filtered': actual,
               'coverage_percent': round(ratio(actual) * 100, 4),
               'additional_covered_lines_for_20_percent': max(0, (actual['lines'] + 4) // 5 - actual['covered']),
               'additional_covered_lines_for_40_percent': max(0, (actual['lines'] * 2 + 4) // 5 - actual['covered']),
               'non_generated_source_files': len(sources), 'missing_sources': missing,
               'modules': {k: totals(v) for k, v in sorted(modules.items())}}
    output.mkdir(parents=True, exist_ok=True)
    (output / 'summary.json').write_text(json.dumps(summary, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    lcov = []
    for name, lines in sorted(filtered.items()):
        lcov += ['SF:' + name] + [f'DA:{row},{hits}' for row, hits in sorted(lines.items())]
        lcov += [f'LF:{len(lines)}', f'LH:{sum(v > 0 for v in lines.values())}', 'end_of_record']
    (output / 'lcov.filtered.info').write_text('\n'.join(lcov) + '\n', encoding='utf-8')
    # GitLab 百分比与逐行标注共享 filtered 数据，XML 不虚构分支覆盖率。
    xml_directory = output / 'cobertura'
    xml_directory.mkdir(exist_ok=True)
    for previous in xml_directory.glob('coverage-*.xml'):
        previous.unlink()
    for index, (module, entries) in enumerate(sorted(modules.items())):
        values = totals(entries)
        coverage = ET.Element('coverage', {'line-rate': str(ratio(values)), 'branch-rate': '0',
                              'lines-covered': str(values['covered']), 'lines-valid': str(values['lines']),
                              'branches-covered': '0', 'branches-valid': '0', 'version': '1'})
        sources_xml = ET.SubElement(coverage, 'sources')
        ET.SubElement(sources_xml, 'source').text = str(root)
        packages = ET.SubElement(coverage, 'packages')
        package = ET.SubElement(packages, 'package', {'name': module, 'line-rate': str(ratio(values)), 'branch-rate': '0'})
        classes = ET.SubElement(package, 'classes')
        for name, lines in sorted(entries.items()):
            cls = ET.SubElement(classes, 'class', {'name': name, 'filename': name,
                                'line-rate': str(ratio(totals({name: lines}))), 'branch-rate': '0'})
            ET.SubElement(cls, 'methods')
            xml_lines = ET.SubElement(cls, 'lines')
            for row, hits in sorted(lines.items()):
                ET.SubElement(xml_lines, 'line', {'number': str(row), 'hits': str(hits), 'branch': 'false'})
        xml_path = xml_directory / f'coverage-{index:03}.xml'
        ET.ElementTree(coverage).write(xml_path, encoding='utf-8', xml_declaration=True)
        if xml_path.stat().st_size > 10 * 1024 * 1024:
            raise ValueError(f'Cobertura module exceeds GitLab 10 MiB limit: {module}')
    rows = [(module, v['covered'], v['lines'], f'{ratio(v):.2%}', v['files'])
            for module, v in sorted(summary['modules'].items(), key=lambda item: item[1]['lines'], reverse=True)]
    with (output / '模块覆盖率.csv').open('w', encoding='utf-8-sig', newline='') as file:
        writer = csv.writer(file)
        writer.writerow(['模块', '已覆盖行', '可执行行', '行覆盖率', '已记录文件数'])
        writer.writerows(rows)
    text = ['# 单测覆盖率报告', '', f'生成时间（UTC）：{summary["generated_at_utc"]}', '',
            f'原始 lib 行覆盖率：{ratio(raw):.2%}（{raw["covered"]}/{raw["lines"]}）。',
            f'按排除清单过滤后：{ratio(actual):.2%}（{actual["covered"]}/{actual["lines"]}）。', '',
            '本报告是测试行覆盖率，包含单元和 Widget 测试，不是线上使用率或分支覆盖率。',
            '可执行代码行指能够执行的语句所在行，不等于源文件的全部文本行；LCOV 是保存这些覆盖率数据的文件格式。',
            '分母仅为测试工具已记录的可执行代码行；未被测试工具记录的文件不被视为零覆盖或已覆盖。',
            f'统计范围内源码文件 {len(sources)} 个，其中 {len(missing)} 个未被测试工具记录，需继续核对声明文件与采集缺口。',
            f'若分母不变，达到 20% 还需覆盖 {summary["additional_covered_lines_for_20_percent"]} 行；达到 40% 还需覆盖 {summary["additional_covered_lines_for_40_percent"]} 行。这是统计缺口，不代表测试工作量。',
            '由测试成功后的流程生成；跳过项及测试数量以同一次测试日志为准。', '',
            '## 按模块统计（按排除清单过滤）', '',
            '| 模块 | 已覆盖行 | 可执行行 | 行覆盖率 | 已记录文件数 |',
            '| --- | ---: | ---: | ---: | ---: |']
    text += ['| ' + ' | '.join(map(str, row)) + ' |' for row in rows]
    text += ['', '## 排除清单', '',
             '以下规则仅过滤覆盖率统计，不跳过测试执行；手写业务代码继续纳入统计。', '']
    text += exclusion_table(patterns)
    text += ['', '## 统计范围内未被测试工具记录的文件', ''] + missing_sources_table(root, missing)
    (output / '单测覆盖率报告.md').write_text('\n'.join(text) + '\n', encoding='utf-8')
    print(f'FILTERED_LINE_COVERAGE={ratio(actual) * 100:.2f}%')
    print(f'MISSING_SOURCE_FILES={len(missing)}')


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--root', type=Path, default=Path.cwd())
    parser.add_argument('--input', default='coverage/lcov.raw.info')
    parser.add_argument('--output', default='coverage')
    parser.add_argument('--exclusions', default='tool/coverage_exclusions.txt')
    parser.add_argument('--clean', action='store_true')
    modes = parser.add_mutually_exclusive_group()
    modes.add_argument('--summary-only', action='store_true')
    modes.add_argument('--print-only', action='store_true')
    args = parser.parse_args()
    root = args.root.resolve()
    output, source = (root / args.output).resolve(), (root / args.input).resolve()
    if not output.is_relative_to(root) or not source.is_relative_to(root):
        parser.error('input/output must stay inside project')
    if source in [output / p for p in OUTPUTS]:
        parser.error('raw input must differ from generated output')
    if args.clean:
        for path in [source] + [output / p for p in OUTPUTS]:
            path.unlink(missing_ok=True)
        for path in (output / 'cobertura').glob('coverage-*.xml'):
            path.unlink()
        return
    generate(root, source, root / args.exclusions, output,
             summary_only=args.summary_only, print_only=args.print_only)


if __name__ == '__main__':
    main()
