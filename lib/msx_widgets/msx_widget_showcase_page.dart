import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_widgets/msx_DashLine.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_biz/msx_main/msx_widget/msx_home_nav_bar_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_widget/msx_home_tab_widget.dart';
import 'package:msx/msx_home/msx_new/msx_dialog/msx_mode_selection_dialog.dart';
import 'package:msx/msx_home/msx_new/msx_navigation/msx_home_navigation_bar.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_app_bar_with_logo.dart' hide appBarTitle;
import 'package:msx/msx_widgets/msx_dash_line.dart';
import 'package:msx/msx_widgets/msx_vertica_dashed_line.dart';
import 'package:msx/msx_widgets/msx_checkbox.dart';
import 'package:msx/msx_widgets/msx_loading_widget.dart';
import 'package:msx/msx_biz/msx_2fa/msx_widget/msx_pinput_example.dart';
import 'package:msx/msx_biz/msx_finance/msx_order/msx_date_picker.dart';
import 'package:msx/msx_pay/msx_card/msx_widget/msx_cexcard_date_picker.dart';
import 'package:msx/msx_widgets/flutter_cupertino_datetime_picker/flutter_cupertino_datetime_picker.dart';

// ============================================================
// 组件展示目录页（开发调试用，文案硬编码中文）
//
// 结构说明：主页面只渲染分类入口，每个分类是独立子页面。
// 这样做是为了避免把 TabBarView / SmartRefresher / ListView 等
// 竖向滚动组件塞进同一个 SingleChildScrollView，
// 触发 semantics parentDataDirty 断言导致黑屏和日志刷屏。
// ============================================================

/// 分类入口数据
class MSXShowcaseEntry {
  final String title;
  final WidgetBuilder builder;

  const MSXShowcaseEntry(this.title, this.builder);
}

class MSXWidgetShowcasePage extends StatelessWidget {
  const MSXWidgetShowcasePage({super.key});

  /// 分类入口列表，测试用于逐个构建每个分类页做冒烟校验
  static final List<MSXShowcaseEntry> entries = [
    MSXShowcaseEntry('Colors 颜色', (_) => const _ColorsPage()),
    MSXShowcaseEntry('Divider / Dash 分割线', (_) => const _DividerPage()),
    MSXShowcaseEntry('Font 字阶', (_) => const _FontScalePage()),
    MSXShowcaseEntry('Icon 图标', (_) => const _IconPage()),
    MSXShowcaseEntry('Radius 圆角', (_) => const _RadiusPage()),
    MSXShowcaseEntry('Spacing 间距', (_) => const _SpacingPage()),
    MSXShowcaseEntry('Selector 选择器', (_) => const _SelectorPage()),
    MSXShowcaseEntry('Checkbox 复选框', (_) => const _CheckboxPage()),
    MSXShowcaseEntry('Radio 单选框', (_) => const _RadioPage()),
    MSXShowcaseEntry('Loading 加载', (_) => const _LoadingPage()),
    MSXShowcaseEntry('Switch 开关', (_) => const _SwitchPage()),
    MSXShowcaseEntry('ActionSheet 动作面板', (_) => const _ActionSheetPage()),
    MSXShowcaseEntry('AlertTop 吸顶警示', (_) => const _AlertTopPage()),
    MSXShowcaseEntry('Button 按钮', (_) => const _ButtonPage()),
    MSXShowcaseEntry('Dialog 对话框', (_) => const _DialogPage()),
    MSXShowcaseEntry('DropdownMenu 下拉菜单', (_) => const _DropdownMenuPage()),
    MSXShowcaseEntry('Modal 弹出层', (_) => const _ModalPage()),
    MSXShowcaseEntry('Notification 通知提醒框', (_) => const _NotificationPage()),
    MSXShowcaseEntry('PopupFilter 筛选面板', (_) => const _PopupFilterPage()),
    MSXShowcaseEntry('Reminder 说明提示', (_) => const _ReminderPage()),
    MSXShowcaseEntry('Result 结果页', (_) => const _ResultPage()),
    MSXShowcaseEntry('ShareModal 分享弹窗', (_) => const _ShareModalPage()),
    MSXShowcaseEntry('Steps 步骤条', (_) => const _StepsPage()),
    MSXShowcaseEntry('Toast 轻提示', (_) => const _ToastPage()),
    MSXShowcaseEntry('Tooltips 文字气泡', (_) => const _TooltipPage()),
    MSXShowcaseEntry('UserGuide 新手引导', (_) => const _UserGuidePage()),
    MSXShowcaseEntry('AppBar 导航栏', (_) => const _AppBarPage()),
    MSXShowcaseEntry('Tabs 标签栏', (_) => const _TabsPage()),
    MSXShowcaseEntry('TabsCard 选项卡', (_) => const _TabsCardPage()),
    MSXShowcaseEntry('Avatar 头像', (_) => const _AvatarPage()),
    MSXShowcaseEntry('Badge 徽标', (_) => const _BadgePage()),
    MSXShowcaseEntry('Carousel 轮播指示器', (_) => const _CarouselPage()),
    MSXShowcaseEntry('Cell 单元格', (_) => const _CellPage()),
    MSXShowcaseEntry('Collapse 下拉收起+文本展开', (_) => const _CollapsePage()),
    MSXShowcaseEntry('Countdown 倒计时', (_) => const _CountdownPage()),
    MSXShowcaseEntry('CryptoCell 币种单元格', (_) => const _CryptoCellPage()),
    MSXShowcaseEntry('Description 描述列表', (_) => const _DescriptionPage()),
    MSXShowcaseEntry('Empty 空状态', (_) => const _EmptyPage()),
    MSXShowcaseEntry('NumberView 数值显示', (_) => const _NumberViewPage()),
    MSXShowcaseEntry('Progress 进度条', (_) => const _ProgressPage()),
    MSXShowcaseEntry('Tag 标签', (_) => const _TagPage()),
    MSXShowcaseEntry('Input 输入框', (_) => const _InputPage()),
    MSXShowcaseEntry('NumberInput 数字输入框', (_) => const _NumberInputPage()),
    MSXShowcaseEntry('Search 搜索框', (_) => const _SearchPage()),
    MSXShowcaseEntry('Slider 滑动条', (_) => const _SliderPage()),
    MSXShowcaseEntry('Stepper 步进器', (_) => const _StepperPage()),
    MSXShowcaseEntry('TimePicker 时间选择器', (_) => const _TimePickerPage()),
    MSXShowcaseEntry('Upload 上传', (_) => const _UploadPage()),
    MSXShowcaseEntry(
      'MarketSessionTag 交易时段标签',
      (_) => const _MarketSessionTagPage(),
    ),
    MSXShowcaseEntry(
      'StockQuoteInfo 股票行情信息',
      (_) => const _StockQuoteInfoPage(),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return Scaffold(
      backgroundColor: colors.bgFirst,
      appBar: const MSXJCAppBar(title: '通用组件展示'),
      body: ListView.separated(
        itemCount: entries.length,
        separatorBuilder: (_, __) => const MSXCommonDividerLine(),
        itemBuilder: (context, index) {
          final entry = entries[index];
          return InkWell(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: entry.builder),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(entry.title, style: colors.textFirst.s14W400),
                  ),
                  Icon(Icons.chevron_right, size: 18, color: colors.textThird),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ============================================================
// 公共骨架与辅助
// ============================================================

/// 分类子页骨架：可滚动内容区（内部禁止再嵌套竖向滚动组件）
class _DemoScaffold extends StatelessWidget {
  const _DemoScaffold({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.cvColors().bgFirst,
      appBar: MSXJCAppBar(title: title),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    );
  }
}

/// 小标题：标注下方演示的组件与状态
Widget _label(BuildContext context, String text) {
  return Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 8),
    child: Text(text, style: context.cvColors().textThird.s12W400),
  );
}

// ============================================================
// Colors 颜色
// ============================================================

/// 单个色值展示项：字段名 + 色值
class _ColorItem {
  const _ColorItem(this.name, this.color);

  final String name;
  final Color color;
}

/// 一组同色系色值，对应 MSXJCBaseColor 中的一个分区
class _ColorGroup {
  const _ColorGroup(this.title, this.items);

  final String title;
  final List<_ColorItem> items;
}

class _ColorsPage extends StatelessWidget {
  const _ColorsPage();

  /// 色板分组：与 msx_Colors.dart 中 MSXJCBaseColor 的分区一一对应，
  /// 顺序为 alpha、品牌色、红色、绿色、橙色、中性色
  static const List<_ColorGroup> _groups = [
    _ColorGroup('Alpha 透明色', [
      _ColorItem('alpha1', MSXJCBaseColor.alpha1),
      _ColorItem('alpha2', MSXJCBaseColor.alpha2),
    ]),
    _ColorGroup('品牌色 Primary', [
      _ColorItem('primary1', MSXJCBaseColor.primary1),
      _ColorItem('primary2', MSXJCBaseColor.primary2),
      _ColorItem('primary3', MSXJCBaseColor.primary3),
      _ColorItem('primary4', MSXJCBaseColor.primary4),
      _ColorItem('primary5', MSXJCBaseColor.primary5),
      _ColorItem('primary6', MSXJCBaseColor.primary6),
      _ColorItem('primary7', MSXJCBaseColor.primary7),
      _ColorItem('primary8', MSXJCBaseColor.primary8),
      _ColorItem('primary9', MSXJCBaseColor.primary9),
      _ColorItem('primary10', MSXJCBaseColor.primary10),
      _ColorItem('primary11', MSXJCBaseColor.primary11),
    ]),
    _ColorGroup('功能色 · 红色 Red', [
      _ColorItem('red1', MSXJCBaseColor.red1),
      _ColorItem('red2', MSXJCBaseColor.red2),
      _ColorItem('red3', MSXJCBaseColor.red3),
      _ColorItem('red4', MSXJCBaseColor.red4),
      _ColorItem('red5', MSXJCBaseColor.red5),
      _ColorItem('red6', MSXJCBaseColor.red6),
      _ColorItem('red7', MSXJCBaseColor.red7),
      _ColorItem('red8', MSXJCBaseColor.red8),
      _ColorItem('red9', MSXJCBaseColor.red9),
      _ColorItem('red10', MSXJCBaseColor.red10),
      _ColorItem('red11', MSXJCBaseColor.red11),
      _ColorItem('red12', MSXJCBaseColor.red12),
      _ColorItem('red13', MSXJCBaseColor.red13),
    ]),
    _ColorGroup('功能色 · 绿色 Green', [
      _ColorItem('green1', MSXJCBaseColor.green1),
      _ColorItem('green2', MSXJCBaseColor.green2),
      _ColorItem('green3', MSXJCBaseColor.green3),
      _ColorItem('green4', MSXJCBaseColor.green4),
      _ColorItem('green5', MSXJCBaseColor.green5),
      _ColorItem('green6', MSXJCBaseColor.green6),
      _ColorItem('green7', MSXJCBaseColor.green7),
      _ColorItem('green8', MSXJCBaseColor.green8),
      _ColorItem('green9', MSXJCBaseColor.green9),
      _ColorItem('green10', MSXJCBaseColor.green10),
      _ColorItem('green11', MSXJCBaseColor.green11),
      _ColorItem('green12', MSXJCBaseColor.green12),
      _ColorItem('green13', MSXJCBaseColor.green13),
    ]),
    _ColorGroup('功能色 · 橙色 Orange', [
      _ColorItem('orange1', MSXJCBaseColor.orange1),
      _ColorItem('orange2', MSXJCBaseColor.orange2),
      _ColorItem('orange3', MSXJCBaseColor.orange3),
      _ColorItem('orange4', MSXJCBaseColor.orange4),
      _ColorItem('orange5', MSXJCBaseColor.orange5),
      _ColorItem('orange6', MSXJCBaseColor.orange6),
      _ColorItem('orange7', MSXJCBaseColor.orange7),
      _ColorItem('orange8', MSXJCBaseColor.orange8),
      _ColorItem('orange9', MSXJCBaseColor.orange9),
      _ColorItem('orange10', MSXJCBaseColor.orange10),
      _ColorItem('orange11', MSXJCBaseColor.orange11),
    ]),
    _ColorGroup('中性色 Neutral', [
      _ColorItem('gray1', MSXJCBaseColor.gray1),
      _ColorItem('gray2', MSXJCBaseColor.gray2),
      _ColorItem('gray3', MSXJCBaseColor.gray3),
      _ColorItem('gray4', MSXJCBaseColor.gray4),
      _ColorItem('gray5', MSXJCBaseColor.gray5),
      _ColorItem('gray6', MSXJCBaseColor.gray6),
      _ColorItem('gray7', MSXJCBaseColor.gray7),
      _ColorItem('gray8', MSXJCBaseColor.gray8),
      _ColorItem('gray9', MSXJCBaseColor.gray9),
      _ColorItem('gray10', MSXJCBaseColor.gray10),
      _ColorItem('gray11', MSXJCBaseColor.gray11),
      _ColorItem('gray12', MSXJCBaseColor.gray12),
      _ColorItem('gray13', MSXJCBaseColor.gray13),
      _ColorItem('gray14', MSXJCBaseColor.gray14),
      _ColorItem('gray15', MSXJCBaseColor.gray15),
      _ColorItem('gray16', MSXJCBaseColor.gray16),
      _ColorItem('gray17', MSXJCBaseColor.gray17),
      _ColorItem('gray18', MSXJCBaseColor.gray18),
      _ColorItem('black', MSXJCBaseColor.black),
    ]),
  ];

  /// 转成 #AARRGGBB 文本，便于和设计稿核对
  static String _hex(Color color) {
    return '#${color.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase()}';
  }

  @override
  Widget build(BuildContext context) {
    return _DemoScaffold(
      title: 'Colors 颜色',
      children: [
        for (final group in _groups) ...[
          _label(context, group.title),
          // 色块按固定宽度换行排列，宽度不足时自动折行
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final item in group.items) _swatch(context, item),
            ],
          ),
        ],
      ],
    );
  }

  /// 单个色块：色值方块 + 字段名 + 十六进制值
  Widget _swatch(BuildContext context, _ColorItem item) {
    final colors = context.cvColors();
    return SizedBox(
      width: 76,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 56,
            decoration: BoxDecoration(
              color: item.color,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: colors.borderSubtle),
            ),
          ),
          const SizedBox(height: 4),
          Text(item.name, style: colors.textFirst.s12W400),
          Text(_hex(item.color), style: colors.textThird.s10W400),
        ],
      ),
    );
  }
}

// ============================================================
// Divider / Dash
// ============================================================
class _DividerPage extends StatelessWidget {
  const _DividerPage();

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return _DemoScaffold(
      title: 'Divider / Dash',
      children: [
        _label(context, 'MSXCommonDividerLine · 默认 0.5'),
        const MSXCommonDividerLine(),
        _label(context, 'MSXCommonDividerLine · 自定义颜色与高度'),
        MSXCommonDividerLine(color: colors.main, lineHeight: 2),
        _label(context, 'MSXDashLine · 水平'),
        SizedBox(
          height: 1,
          child: MSXDashLine(
            dashLength: 4,
            dashSpacing: 4,
            color: colors.borderSubtle,
          ),
        ),
        _label(context, 'MSXDashLine · 水平加粗（dashWidth=3）'),
        SizedBox(
          height: 3,
          child: MSXDashLine(
            dashLength: 8,
            dashSpacing: 4,
            dashWidth: 3,
            color: colors.main,
          ),
        ),
        _label(context, 'MSXDashLine · 垂直'),
        Row(
          children: [
            SizedBox(
              width: 1,
              height: 48,
              child: MSXDashLine(
                direction: Axis.vertical,
                dashLength: 4,
                dashSpacing: 4,
                color: colors.borderSubtle,
              ),
            ),
            const SizedBox(width: 12),
            Text('垂直虚线', style: colors.textSecond.s12W400),
          ],
        ),
        _label(context, 'MSXDashedLine（CustomPaint 版）'),
        SizedBox(
          height: 1,
          child: MSXDashedLine(height: 1, color: colors.borderSubtle),
        ),
        _label(context, 'MSXVerticalDashedLine · 默认 / 自定义'),
        Row(
          children: [
            MSXVerticalDashedLine(height: 48, color: colors.borderSubtle),
            const SizedBox(width: 24),
            MSXVerticalDashedLine(
              height: 48,
              dashWidth: 8,
              dashSpace: 3,
              strokeWidth: 2,
              color: colors.main,
            ),
            const SizedBox(width: 12),
            Text('右侧为自定义参数', style: colors.textSecond.s12W400),
          ],
        ),
      ],
    );
  }
}

// ============================================================
// Font 字阶
// ============================================================
class _FontScalePage extends StatelessWidget {
  const _FontScalePage();

  /// 统一的三行示例文本：数字、英文、中文各一行，便于对比行高与字形
  static const String _sample = '0123456789\nMSX Decentralized\n去中心化交易所';

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    // 用主文字色取样式，四种字重按 Bold / Semibold / Medium / Normal 顺序展示
    final c = colors.textFirst;
    return _DemoScaffold(
      title: 'Font 字阶',
      children: [
        _scale(context, 56, 68, [c.s56W700, c.s56W600, c.s56W500, c.s56W400]),
        _scale(context, 38, 48, [c.s38W700, c.s38W600, c.s38W500, c.s38W400]),
        _scale(context, 28, 36, [c.s28W700, c.s28W600, c.s28W500, c.s28W400]),
        _scale(context, 24, 32, [c.s24W700, c.s24W600, c.s24W500, c.s24W400]),
        _scale(context, 20, 28, [c.s20W700, c.s20W600, c.s20W500, c.s20W400]),
        _scale(context, 18, 24, [c.s18W700, c.s18W600, c.s18W500, c.s18W400]),
        _scale(context, 16, 24, [c.s16W700, c.s16W600, c.s16W500, c.s16W400]),
        _scale(context, 15, 22, [c.s15W700, c.s15W600, c.s15W500, c.s15W400]),
        _scale(context, 14, 20, [c.s14W700, c.s14W600, c.s14W500, c.s14W400]),
        _scale(context, 13, 18, [c.s13W700, c.s13W600, c.s13W500, c.s13W400]),
        _scale(context, 12, 16, [c.s12W700, c.s12W600, c.s12W500, c.s12W400]),
        _scale(context, 11, 16, [c.s11W700, c.s11W600, c.s11W500, c.s11W400]),
        _scale(context, 10, 14, [c.s10W700, c.s10W600, c.s10W500, c.s10W400]),
        _scale(context, 9, 12, [c.s09W700, c.s09W600, c.s09W500, c.s09W400]),
        _scale(context, 8, 12, [c.s08W700, c.s08W600, c.s08W500, c.s08W400]),
      ],
    );
  }

  /// 一个字阶分组：标题标注字号与行高，下方依次展示四种字重的示例文本
  Widget _scale(
    BuildContext context,
    int size,
    int lineHeight,
    List<TextStyle> styles,
  ) {
    const weightNames = [
      'Bold w700',
      'Semibold w600',
      'Medium w500',
      'Normal w400'
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _label(context, '$size 号 · 行高 ${lineHeight}px'),
        for (var i = 0; i < styles.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  weightNames[i],
                  style: context.cvColors().textThird.s10W400,
                ),
                Text(_sample, style: styles[i]),
              ],
            ),
          ),
      ],
    );
  }
}

// ============================================================
// Icon 图标
// ============================================================

/// 图标展示页
///
/// 图标清单在运行时从 AssetManifest 读取，不做硬编码：
/// 新增图标只要放进 [_IconPageState._iconDirs] 中的目录并在 pubspec.yaml 声明，本页即可自动展示。
class _IconPage extends StatefulWidget {
  const _IconPage();

  @override
  State<_IconPage> createState() => _IconPageState();
}

class _IconPageState extends State<_IconPage> {
  /// 展示的图标目录，与 pubspec.yaml 中声明的 assets 条目保持一致，按此顺序分组展示
  static const List<String> _iconDirs = [
    'assets/msxImage/',
    'assets/images/logo/',
    'assets/images/icon/',
    'assets/images/personal_center/',
    'assets/images/message_center/',
    'assets/images/crypto/',
    'assets/images/vip/',
    'assets/images/media/',
    'assets/images/country/',
    'assets/images/currency/',
    'assets/images/status/',
  ];

  /// 可预览的图片后缀，目录内其他文件（如 .DS_Store）直接过滤掉
  static const List<String> _supportedExtensions = [
    '.svg',
    '.png',
    '.webp',
    '.jpg',
    '.jpeg',
  ];

  /// 资源清单只读取一次并缓存，避免 build 重复触发加载
  Future<Map<String, List<String>>>? _iconPathsFuture;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 读取资源清单依赖 DefaultAssetBundle，需等依赖就绪后再发起，且只发起一次
    _iconPathsFuture ??= _loadIconPaths(DefaultAssetBundle.of(context));
  }

  /// 从资源清单筛出各图标目录下的可预览文件
  ///
  /// 按 [_iconDirs] 的声明顺序分组，组内按文件名排序，保证展示顺序稳定。
  Future<Map<String, List<String>>> _loadIconPaths(AssetBundle bundle) async {
    final manifest = await AssetManifest.loadFromAssetBundle(bundle);
    final allPaths = manifest.listAssets();
    final grouped = <String, List<String>>{};
    for (final dir in _iconDirs) {
      final paths = allPaths.where((path) {
        if (!path.startsWith(dir)) return false;
        final lowerPath = path.toLowerCase();
        return _supportedExtensions.any(lowerPath.endsWith);
      }).toList();
      paths.sort();
      grouped[dir] = paths;
    }
    return grouped;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return _DemoScaffold(
      title: 'Icon 图标',
      children: [
        // 图标清单为异步读取，分别处理加载中、读取失败和正常三种状态
        FutureBuilder<Map<String, List<String>>>(
          future: _iconPathsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (snapshot.hasError) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  '图标清单读取失败：${snapshot.error}',
                  style: colors.textSecond.s12W400,
                ),
              );
            }
            final grouped = snapshot.data ?? const <String, List<String>>{};
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final dir in _iconDirs)
                  _iconSection(context, dir, grouped[dir] ?? const []),
              ],
            );
          },
        ),
      ],
    );
  }

  /// 单个目录分组：目录名与数量标题 + 图标网格，空目录给出资源未声明的提示
  Widget _iconSection(BuildContext context, String dir, List<String> paths) {
    final colors = context.cvColors();
    if (paths.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(
          '$dir 下暂无可预览的图标，请确认资源已在 pubspec.yaml 中声明',
          style: colors.textSecond.s12W400,
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _label(context, '$dir · 共 ${paths.length} 个'),
        // 图标按固定宽度换行排列，宽度不足时自动折行
        Wrap(
          spacing: 12,
          runSpacing: 16,
          children: [
            for (final path in paths) _iconItem(context, path),
          ],
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  /// 单个图标：图标本体 + 文件名
  Widget _iconItem(BuildContext context, String path) {
    final colors = context.cvColors();
    final fileName = path.substring(path.lastIndexOf('/') + 1);
    return SizedBox(
      width: 104,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 图标原始尺寸不一（24×24 / 64×24 / 76×76），统一等比缩放到同一高度便于对比
          SizedBox(
            height: 32,
            child: FittedBox(
              fit: BoxFit.contain,
              child: _iconPreview(context, path),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            fileName,
            textAlign: TextAlign.center,
            style: colors.textFirst.s10W400,
          ),
        ],
      ),
    );
  }

  /// 按后缀选择渲染方式：SVG 交给 flutter_svg，位图走 Image
  ///
  /// 图标中声明为 currentColor 的部分会取 [SvgTheme.currentColor]，这里注入文本主色，
  /// 保证深色模式下单色图标不会因为沿用浅色模式的近黑色而看不见；
  /// 图标自带的语义色（涨跌红绿、收藏黄、失效灰）不受影响，仍按原色渲染。
  Widget _iconPreview(BuildContext context, String path) {
    if (path.toLowerCase().endsWith('.svg')) {
      return SvgPicture.asset(
        path,
        theme: SvgTheme(currentColor: context.cvColors().textFirst),
      );
    }
    return Image.asset(path);
  }
}

// ============================================================
// Radius 圆角
// ============================================================
class _RadiusPage extends StatelessWidget {
  const _RadiusPage();

  /// 圆角档位：与 MSXUIConstants 中的 radius* 常量一一对应
  static const List<MapEntry<String, double>> _radii = [
    MapEntry('radius0', MSXUIConstants.radius0),
    MapEntry('radius2', MSXUIConstants.radius2),
    MapEntry('radius4', MSXUIConstants.radius4),
    MapEntry('radius6', MSXUIConstants.radius6),
    MapEntry('radius8', MSXUIConstants.radius8),
    MapEntry('radius12', MSXUIConstants.radius12),
    MapEntry('radius999', MSXUIConstants.radius999),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return _DemoScaffold(
      title: 'Radius 圆角',
      children: [
        _label(context, '填充色块 · 全部档位'),
        // 色块按固定宽度换行排列，直观对比各档位圆角大小
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final item in _radii) _block(context, item, filled: true),
          ],
        ),
        _label(context, '描边色块 · 全部档位'),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final item in _radii) _block(context, item, filled: false),
          ],
        ),
        _label(context, 'radius999 · 胶囊按钮效果'),
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            decoration: BoxDecoration(
              color: colors.main,
              borderRadius: BorderRadius.circular(MSXUIConstants.radius999),
            ),
            child: Text('胶囊按钮', style: colors.colorBlack.s14W500),
          ),
        ),
      ],
    );
  }

  /// 单个圆角示例：色块 + 常量名 + 数值
  Widget _block(
    BuildContext context,
    MapEntry<String, double> item, {
    required bool filled,
  }) {
    final colors = context.cvColors();
    return SizedBox(
      width: 100,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 56,
            decoration: BoxDecoration(
              color: filled ? colors.bgThird : Colors.transparent,
              borderRadius: BorderRadius.circular(item.value),
              border: Border.all(
                color: filled ? Colors.transparent : colors.main,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(item.key, style: colors.textFirst.s12W400),
          Text('${item.value.toInt()}', style: colors.textThird.s10W400),
        ],
      ),
    );
  }
}

// ============================================================
// Selector 选择器
// ============================================================

/// Selector 分类页：覆盖 Style / Status / Size / Check，以及点击选中交互
class _SelectorPage extends StatefulWidget {
  const _SelectorPage();

  @override
  State<_SelectorPage> createState() => _SelectorPageState();
}

class _SelectorPageState extends State<_SelectorPage> {
  int _selectedIndex = 1;

  @override
  Widget build(BuildContext context) {
    return _DemoScaffold(
      title: 'Selector 选择器',
      children: [
        _label(context, '交互 · 点击 Default 进入 Active，Disable 不响应'),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (var i = 0; i < 3; i++)
              MSXSelector(
                label: 'Option',
                selected: _selectedIndex == i,
                enabled: i != 2,
                size: MSXSelectorSize.s40,
                onTap: () => setState(() => _selectedIndex = i),
              ),
          ],
        ),
        _label(context, 'Fill · Default / Active / Disable'),
        _selectorRow(const [
          MSXSelector(label: 'Option', size: MSXSelectorSize.s40),
          MSXSelector(
            label: 'Option',
            selected: true,
            size: MSXSelectorSize.s40,
          ),
          MSXSelector(
            label: 'Option',
            enabled: false,
            size: MSXSelectorSize.s40,
          ),
        ]),
        _label(context, 'Border · Default / Active / Disable'),
        _selectorRow(const [
          MSXSelector(
            label: 'Option',
            style: MSXSelectorStyle.border,
            size: MSXSelectorSize.s40,
          ),
          MSXSelector(
            label: 'Option',
            style: MSXSelectorStyle.border,
            selected: true,
            size: MSXSelectorSize.s40,
          ),
          MSXSelector(
            label: 'Option',
            style: MSXSelectorStyle.border,
            enabled: false,
            size: MSXSelectorSize.s40,
          ),
        ]),
        _label(context, '尺寸 · Fill 32 / 40 / 48，Border 40'),
        _selectorRow(const [
          MSXSelector(label: 'Option', size: MSXSelectorSize.s32),
          MSXSelector(label: 'Option', size: MSXSelectorSize.s40),
          MSXSelector(label: 'Option'),
          MSXSelector(
            label: 'Option',
            style: MSXSelectorStyle.border,
            size: MSXSelectorSize.s40,
          ),
        ]),
        _label(context, 'Check · Active + True / False'),
        _selectorRow(const [
          MSXSelector(
            label: 'Option',
            selected: true,
            size: MSXSelectorSize.s40,
          ),
          MSXSelector(
            label: 'Option',
            selected: true,
            showCheck: false,
            size: MSXSelectorSize.s40,
          ),
        ]),
        _label(context, '默认样式 · Fill / Border · Size=48 · Check=True'),
        _selectorRow(const [
          MSXSelector(label: 'Option'),
          MSXSelector(label: 'Option', style: MSXSelectorStyle.border),
        ]),
      ],
    );
  }

  /// 选项横排：宽度不足时自动折行，避免挤进竖向滚动组件
  Widget _selectorRow(List<Widget> children) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: children,
    );
  }
}

// ============================================================
// Spacing 间距
// ============================================================
class _SpacingPage extends StatelessWidget {
  const _SpacingPage();

  /// 间距档位：与 MSXUIConstants 中的 spacing* 常量一一对应
  static const List<MapEntry<String, double>> _spacings = [
    MapEntry('spacing0', MSXUIConstants.spacing0),
    MapEntry('spacing2', MSXUIConstants.spacing2),
    MapEntry('spacing4', MSXUIConstants.spacing4),
    MapEntry('spacing6', MSXUIConstants.spacing6),
    MapEntry('spacing8', MSXUIConstants.spacing8),
    MapEntry('spacing10', MSXUIConstants.spacing10),
    MapEntry('spacing12', MSXUIConstants.spacing12),
    MapEntry('spacing16', MSXUIConstants.spacing16),
    MapEntry('spacing20', MSXUIConstants.spacing20),
    MapEntry('spacing24', MSXUIConstants.spacing24),
    MapEntry('spacing32', MSXUIConstants.spacing32),
    MapEntry('spacing40', MSXUIConstants.spacing40),
    MapEntry('spacing48', MSXUIConstants.spacing48),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return _DemoScaffold(
      title: 'Spacing 间距',
      children: [
        _label(context, '全部档位 · 色条宽度即为实际间距值'),
        for (final item in _spacings) _bar(context, item),
        _label(context, '垂直间距示例 · 全部档位'),
        // 每档三条色块，块之间用该档位隔开，用于直观对比疏密程度
        for (final item in _spacings)
          Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${item.key} · 间隔 ${item.value.toInt()}',
                  style: colors.textThird.s10W400,
                ),
                const SizedBox(height: 4),
                _stripe(colors.bgThird),
                SizedBox(height: item.value),
                _stripe(colors.bgThird),
                SizedBox(height: item.value),
                _stripe(colors.bgThird),
              ],
            ),
          ),
        _label(context, '内边距示例 · 全部档位'),
        // 外层半透明品牌色显示 padding 区域，内层灰块为内容区
        for (final item in _spacings)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'EdgeInsets.all(${item.key})',
                  style: colors.textThird.s10W400,
                ),
                const SizedBox(height: 4),
                Container(
                  color: colors.main.withValues(alpha: 0.15),
                  child: Padding(
                    padding: EdgeInsets.all(item.value),
                    child: Container(
                      height: 32,
                      color: colors.bgThird,
                      alignment: Alignment.center,
                      child: Text('内容区', style: colors.textFirst.s12W400),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  /// 单档间距：左侧常量名，中间等宽色条，右侧数值
  Widget _bar(BuildContext context, MapEntry<String, double> item) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 88,
            child: Text(item.key, style: colors.textFirst.s12W400),
          ),
          Container(width: item.value, height: 16, color: colors.main),
          const SizedBox(width: 8),
          Text('${item.value.toInt()}', style: colors.textThird.s10W400),
        ],
      ),
    );
  }

  /// 演示用的水平色条
  Widget _stripe(Color color) => Container(height: 16, color: color);
}

// ============================================================
// Checkbox 复选框
// ============================================================

/// Checkbox 分类页：展示项目中所有 Checkbox 变体的各种状态
class _CheckboxPage extends StatefulWidget {
  const _CheckboxPage();

  @override
  State<_CheckboxPage> createState() => _CheckboxPageState();
}

class _CheckboxPageState extends State<_CheckboxPage> {
  // 各组件的选中状态
  bool _cb1 = false;
  bool _cb1Checked = true;
  bool _cbRound = false;
  bool _cbRoundChecked = true;
  bool _cbView = false;
  bool _cbViewChecked = true;
  bool _cbViewDisabled = true;
  bool _cbUnderline = false;
  bool _cbUnderlineChecked = true;
  bool _cbShare = false;
  bool _cbShareChecked = true;
  bool _cbShareSingle = true;
  bool _cbWithText = false;
  bool _cbWithTextChecked = true;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return _DemoScaffold(
      title: 'Checkbox 复选框',
      children: [
        // ---- MSXCheckbox（方形）----
        _section('MSXCheckbox（多选）'),
        Wrap(
          spacing: 24,
          runSpacing: 12,
          children: [
            MSXCheckbox(
              value: _cb1,
              title: '未选中',
              onChanged: (v) => setState(() => _cb1 = v ?? false),
            ),
            MSXCheckbox(
              value: _cb1Checked,
              title: '已选中',
              onChanged: (v) => setState(() => _cb1Checked = v ?? true),
            ),
            const MSXCheckbox(value: false, title: '无回调'),
          ],
        ),
        const SizedBox(height: 24),

        // ---- MSXCheckboxView（可配置方形）----
        _section('MSXCheckboxView（多选，可配置）'),
        Wrap(
          spacing: 24,
          runSpacing: 12,
          children: [
            SizedBox(
              width: 120,
              child: MSXCheckboxView(
                value: _cbView,
                title: '默认',
                onChanged: (v) => setState(() => _cbView = v ?? false),
              ),
            ),
            SizedBox(
              width: 120,
              child: MSXCheckboxView(
                value: _cbViewChecked,
                title: '已选中',
                onChanged: (v) => setState(() => _cbViewChecked = v ?? true),
              ),
            ),
            SizedBox(
              width: 120,
              child: MSXCheckboxView(
                value: _cbViewDisabled,
                title: '禁用 已选中',
                isClickable: false,
              ),
            ),
            SizedBox(
              width: 120,
              child: MSXCheckboxView(
                value: !_cbViewDisabled,
                title: '禁用 未选中',
                isClickable: false,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  /// 小节标题
  Widget _section(String title) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(title, style: colors.textSecond.s12W400),
    );
  }
}

// ============================================================
// Radio 单选框
// ============================================================

/// Radio 分类页：展示 MSXRadio 组件的所有状态组合
class _RadioPage extends StatefulWidget {
  const _RadioPage();

  @override
  State<_RadioPage> createState() => _RadioPageState();
}

class _RadioPageState extends State<_RadioPage> {
  // 16px 互斥选中索引
  int _selected16 = 0;
  // 12px 互斥选中索引
  int _selected12 = 0;

  @override
  Widget build(BuildContext context) {
    return _DemoScaffold(
      title: 'Radio 单选框',
      children: [
        // ---- Size=16 正常态 ----
        _section('Size=16 正常态（互斥选中）'),
        Wrap(
          spacing: 24,
          runSpacing: 12,
          children: [
            for (var i = 0; i < 3; i++)
              MSXRadio(
                value: _selected16 == i,
                label: 'Option ${i + 1}',
                onChanged: (_) => setState(() => _selected16 = i),
              ),
          ],
        ),
        const SizedBox(height: 24),

        // ---- Size=16 禁用态 ----
        _section('Size=16 禁用态'),
        const Wrap(
          spacing: 24,
          runSpacing: 12,
          children: [
            MSXRadio(value: true, label: 'Active', enabled: false),
            MSXRadio(value: false, label: 'Inactive', enabled: false),
          ],
        ),
        const SizedBox(height: 24),

        // ---- Size=12 正常态 ----
        _section('Size=12 正常态（互斥选中）'),
        Wrap(
          spacing: 16,
          runSpacing: 12,
          children: [
            for (var i = 0; i < 3; i++)
              MSXRadio(
                value: _selected12 == i,
                label: 'Option ${i + 1}',
                size: MSXRadioSize.s12,
                onChanged: (_) => setState(() => _selected12 = i),
              ),
          ],
        ),
        const SizedBox(height: 24),

        // ---- Size=12 禁用态 ----
        _section('Size=12 禁用态'),
        const Wrap(
          spacing: 16,
          runSpacing: 12,
          children: [
            MSXRadio(
              value: true,
              label: 'Active',
              size: MSXRadioSize.s12,
              enabled: false,
            ),
            MSXRadio(
              value: false,
              label: 'Inactive',
              size: MSXRadioSize.s12,
              enabled: false,
            ),
          ],
        ),
        const SizedBox(height: 24),

        // ---- 无文字 ----
        _section('无文字（仅图标）'),
        const Wrap(
          spacing: 16,
          runSpacing: 12,
          children: [
            MSXRadio(value: true),
            MSXRadio(value: false),
            MSXRadio(value: true, size: MSXRadioSize.s12),
            MSXRadio(value: false, size: MSXRadioSize.s12),
          ],
        ),
      ],
    );
  }

  Widget _section(String title) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(title, style: colors.textSecond.s12W400),
    );
  }
}

// ============================================================
// Loading 加载
// ============================================================

/// Loading 分类页：展示通用加载动画组件的所有样式
class _LoadingPage extends StatelessWidget {
  const _LoadingPage();

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final themeColor = colors.textFirst;

    return _DemoScaffold(
      title: 'Loading 加载',
      children: [
        // ---- 品牌 Logo Loading ----
        _section(context, 'Brand（品牌 Logo 动画， New）'),
        _section(context, '60x60 大小'),
        const SizedBox(
          height: 80,
          child: Center(
            child: MSXJCLoadingWidget(type: MSXJCLoadingType.brand, size: 60),
          ),
        ),
        const SizedBox(height: 8),
        _section(context, '40x40 大小'),
        const SizedBox(
          height: 60,
          child: Center(
            child: MSXJCLoadingWidget(type: MSXJCLoadingType.brand, size: 40),
          ),
        ),

        // ---- 顶部进度条 Loading ----
        _section(context, 'ProgressBar（顶部进度条， New）'),
        MSXJCLoadingWidget(
          type: MSXJCLoadingType.progressBar,
          size: 2,
          color: themeColor,
        ),
        const SizedBox(height: 24),

        // ---- 圆弧旋转 Loading ----
        _section(context, 'CircleArc（圆弧旋转， New）'),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            MSXJCLoadingWidget(
                type: MSXJCLoadingType.circleArc, size: 16, color: themeColor),
            MSXJCLoadingWidget(
                type: MSXJCLoadingType.circleArc, size: 24, color: themeColor),
            MSXJCLoadingWidget(
                type: MSXJCLoadingType.circleArc, size: 36, color: themeColor),
          ],
        ),
        const SizedBox(height: 24),

        // ---- 7 种旧的动画类型总览 ----
        _section(context, '7 种动画类型总览 ==== Old ===='),
        Wrap(
          spacing: 12,
          runSpacing: 16,
          children: [
            _typeItem(context, 'Circle', MSXJCLoadingType.circle, themeColor),
            _typeItem(context, 'Wave', MSXJCLoadingType.wave, themeColor),
            _typeItem(context, 'Double\nBounce', MSXJCLoadingType.doubleBounce,
                themeColor),
            _typeItem(context, 'Pulse', MSXJCLoadingType.pulse, themeColor),
            _typeItem(context, 'Three\nBounce', MSXJCLoadingType.threeBounce,
                themeColor),
            _typeItem(context, 'Fading\nCircle', MSXJCLoadingType.fadingCircle,
                themeColor),
            _typeItem(context, 'Chasing\nDots', MSXJCLoadingType.chasingDots,
                themeColor),
          ],
        ),
        const SizedBox(height: 24),

        // ---- 不同尺寸 ----
        _section(context, '不同尺寸（20 / 36 / 50）'),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            MSXJCLoadingWidget(
                type: MSXJCLoadingType.circle, size: 20, color: themeColor),
            MSXJCLoadingWidget(
                type: MSXJCLoadingType.circle, size: 36, color: themeColor),
            MSXJCLoadingWidget(
                type: MSXJCLoadingType.circle, size: 50, color: themeColor),
          ],
        ),
        const SizedBox(height: 24),

        // ---- 带文字 ----
        _section(context, '带提示文字'),
        Center(
          child: MSXJCLoadingWidget(
            type: MSXJCLoadingType.fadingCircle,
            text: '加载中...',
            size: 36,
            color: themeColor,
            textStyle: colors.textSecond.s12W400,
          ),
        ),
        const SizedBox(height: 24),

        // ---- 自定义颜色 ----
        _section(context, '自定义颜色'),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _colorItem(Colors.red),
            _colorItem(Colors.blue),
            _colorItem(Colors.green),
            _colorItem(const Color(0xFFBCFF2F)),
          ],
        ),
        const SizedBox(height: 24),

        // ---- 带遮罩背景 ----
        _section(context, '带遮罩背景'),
        const SizedBox(
          height: 120,
          child: Center(
            child: MSXJCLoadingWidget(
              type: MSXJCLoadingType.circle,
              text: '请稍候...',
              size: 36,
              color: Colors.white,
              showMask: true,
              textStyle: TextStyle(
                color: Colors.white,
                fontSize: 12,
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  /// 单种动画展示卡片，直接使用 MSXJCLoadingWidget 但限制容器大小避免溢出
  Widget _typeItem(
    BuildContext context,
    String name,
    MSXJCLoadingType type,
    Color color,
  ) {
    final colors = context.cvColors();
    return SizedBox(
      width: 72,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 40,
            height: 40,
            child: FittedBox(
              fit: BoxFit.contain,
              child: MSXJCLoadingWidget(type: type, size: 24, color: color),
            ),
          ),
          const SizedBox(height: 6),
          Text(name,
              style: colors.textSecond.s10W400,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }

  Widget _section(BuildContext context, String title) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(title, style: colors.textSecond.s12W400),
    );
  }

  /// 自定义颜色卡片，用 SizedBox + FittedBox 限制大小避免溢出
  Widget _colorItem(Color color) {
    return SizedBox(
      width: 64,
      height: 40,
      child: FittedBox(
        fit: BoxFit.contain,
        child: MSXJCLoadingWidget(
            type: MSXJCLoadingType.wave, size: 32, color: color),
      ),
    );
  }
}

// ============================================================
// Switch 开关
// ============================================================

/// Switch 分类页：按设计稿展示状态、尺寸、禁用、Loading 和圆形滑块内容
class _SwitchPage extends StatefulWidget {
  const _SwitchPage();

  @override
  State<_SwitchPage> createState() => _SwitchPageState();
}

class _SwitchPageState extends State<_SwitchPage> {
  bool _switchOn = true;
  bool _switchOff = false;
  bool _iconOn = true;
  bool _imageOn = false;
  bool _settingNotify = true;
  bool _settingSound = false;
  bool _asyncValue = false;
  bool _asyncLoading = false;

  @override
  Widget build(BuildContext context) {
    return _DemoScaffold(
      title: 'Switch 开关',
      children: [
        // 默认样式：Size=24 · Active · 可点击切换
        _section('默认样式 · Size=24'),
        Wrap(
          spacing: 24,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _switchItem(
              context,
              'Active',
              MSXJCSwitch(
                value: _switchOn,
                onToggle: (v) => setState(() => _switchOn = v),
              ),
            ),
            _switchItem(
              context,
              'Inactive',
              MSXJCSwitch(
                value: _switchOff,
                onToggle: (v) => setState(() => _switchOff = v),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),

        // 模拟提交：点击后先 Loading，请求结束后再切换并恢复常态
        _section('交互 · 点击后 Loading，完成后开关'),
        _switchItem(
          context,
          _asyncLoading ? '同步中…' : (_asyncValue ? '已开启' : '已关闭'),
          MSXJCSwitch(
            value: _asyncValue,
            loading: _asyncLoading,
            onToggle: _toggleWithLoading,
          ),
        ),
        const SizedBox(height: 24),

        // 禁用保持当前开/关位置，轨道和滑块使用 disable token
        _section('禁用 · Active / Inactive'),
        Wrap(
          spacing: 24,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _switchItem(
              context,
              'Active · Disabled',
              MSXJCSwitch(
                value: true,
                enabled: false,
                onToggle: (_) {},
              ),
            ),
            _switchItem(
              context,
              'Inactive · Disabled',
              MSXJCSwitch(
                value: false,
                enabled: false,
                onToggle: (_) {},
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),

        // Loading 画在圆形滑块上，不改变开/关底色，期间不可点
        _section('Loading · 圆形滑块'),
        Wrap(
          spacing: 24,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _switchItem(
              context,
              'Active · Loading',
              MSXJCSwitch(
                value: true,
                loading: true,
                onToggle: (_) {},
              ),
            ),
            _switchItem(
              context,
              'Inactive · Loading',
              MSXJCSwitch(
                value: false,
                loading: true,
                onToggle: (_) {},
              ),
            ),
            _switchItem(
              context,
              '16 · Loading',
              MSXJCSwitch(
                value: true,
                loading: true,
                size: MSXSwitchSize.s16,
                onToggle: (_) {},
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),

        // 圆形滑块可放图标或图片，Loading 时优先显示加载动画
        _section('圆形滑块 · 图标 / 图片'),
        Wrap(
          spacing: 24,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _switchItem(
              context,
              '图标',
              MSXJCSwitch(
                value: _iconOn,
                thumbIcon: Icon(
                  Icons.check,
                  color: context.cvColors().switchBgOn,
                ),
                onToggle: (v) => setState(() => _iconOn = v),
              ),
            ),
            _switchItem(
              context,
              '图片',
              MSXJCSwitch(
                value: _imageOn,
                thumbImage: const AssetImage(
                  'assets/images/crypto/asset_btc.png',
                ),
                onToggle: (v) => setState(() => _imageOn = v),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),

        _section('设置行 · 标题 + 开关'),
        _settingRow(
          context,
          title: '消息通知',
          child: MSXJCSwitch(
            value: _settingNotify,
            onToggle: (v) => setState(() => _settingNotify = v),
          ),
        ),
        const MSXCommonDividerLine(),
        _settingRow(
          context,
          title: '声音提醒',
          child: MSXJCSwitch(
            value: _settingSound,
            onToggle: (v) => setState(() => _settingSound = v),
          ),
        ),
      ],
    );
  }

  /// 点击后保持当前开/关并进入 Loading，延迟结束后再落地目标状态
  Future<void> _toggleWithLoading(bool next) async {
    if (_asyncLoading) return;
    setState(() => _asyncLoading = true);
    await Future<void>.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;
    setState(() {
      _asyncValue = next;
      _asyncLoading = false;
    });
  }

  Widget _section(String title) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(title, style: colors.textSecond.s12W400),
    );
  }

  /// 开关 + 状态文案，方便对比开/关外观
  Widget _switchItem(BuildContext context, String label, Widget child) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        child,
        const SizedBox(width: 8),
        Text(label, style: context.cvColors().textFirst.s12W400),
      ],
    );
  }

  /// 模拟设置页一行：左侧标题，右侧开关
  Widget _settingRow(
    BuildContext context, {
    required String title,
    required Widget child,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: context.cvColors().textFirst.s14W400),
          ),
          child,
        ],
      ),
    );
  }
}

// ============================================================
// ActionSheet 动作面板
// ============================================================

/// ActionSheet 分类页：按设计稿展示 Type / State，并提供真实弹层预览
class _ActionSheetPage extends StatefulWidget {
  const _ActionSheetPage();

  @override
  State<_ActionSheetPage> createState() => _ActionSheetPageState();
}

class _ActionSheetPageState extends State<_ActionSheetPage> {
  String _lastResult = '尚未选择';

  void _setResult(String text) {
    if (!mounted) return;
    setState(() => _lastResult = text);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return _DemoScaffold(
      title: 'ActionSheet 动作面板',
      children: [
        Text('最近操作：$_lastResult', style: colors.textSecond.s12W400),
        _label(context, '弹出预览 · Type'),
        _sheetButton(context, 'Action', _openActionType),
        _sheetButton(context, 'Title', _openTitleType),
        _sheetButton(context, 'Title + Description', _openTitleDescriptionType),
        _label(context, '弹出预览 · State'),
        _sheetButton(context, 'Delete 放在倒数第二项', _openDeleteState),
        _sheetButton(context, 'Disabled 不可点', _openDisabledState),
        _sheetButton(context, 'Action + Badge', _openBadgeState),
        _label(context, 'Type · 面板内嵌预览'),
        _previewCard(
          context,
          title: 'Action',
          child: MSXActionSheet(
            actions: _previewActions(includeBadge: true, includeDelete: true),
            cancelText: 'Cancel',
            onCancel: () => _setResult('内嵌 Action · 取消'),
          ),
        ),
        _previewCard(
          context,
          title: 'Title',
          child: MSXActionSheet(
            title: '删除后，将不再出现在本地消息中',
            actions: const [
              MSXActionSheetItem(label: 'Action'),
              MSXActionSheetItem(label: 'Action'),
              MSXActionSheetItem(
                label: 'Delete',
                type: MSXActionSheetItemType.delete,
              ),
            ],
            cancelText: 'Cancel',
            onCancel: () => _setResult('内嵌 Title · 取消'),
          ),
        ),
        _previewCard(
          context,
          title: 'Title + Description',
          child: MSXActionSheet(
            title: 'Title',
            description: '删除后，将不再出现在本地消息中\n删除后',
            actions: const [
              MSXActionSheetItem(label: 'Action'),
              MSXActionSheetItem(label: 'Action'),
              MSXActionSheetItem(
                label: 'Delete',
                type: MSXActionSheetItemType.delete,
              ),
            ],
            cancelText: 'Cancel',
            onCancel: () => _setResult('内嵌 Title+Description · 取消'),
          ),
        ),
        _label(context, 'State · 选项 Default / Pressed'),
        _itemStateGrid(context),
      ],
    );
  }

  /// 选项状态矩阵：Action / Delete / Disabled 与是否带徽标、是否 Pressed
  Widget _itemStateGrid(BuildContext context) {
    return Column(
      children: [
        _itemStateCard(
          context,
          label: 'Action',
          type: MSXActionSheetItemType.action,
          enabled: true,
        ),
        _itemStateCard(
          context,
          label: 'Delete',
          type: MSXActionSheetItemType.delete,
          enabled: true,
        ),
        _itemStateCard(
          context,
          label: 'Disabled',
          type: MSXActionSheetItemType.action,
          enabled: false,
        ),
      ],
    );
  }

  Widget _itemStateCard(
    BuildContext context, {
    required String label,
    required MSXActionSheetItemType type,
    required bool enabled,
  }) {
    return _previewCard(
      context,
      title: '$label · Default / Pressed',
      child: Column(
        children: [
          MSXActionSheetItemButton(
            item:
                MSXActionSheetItem(label: label, type: type, enabled: enabled),
          ),
          MSXActionSheetItemButton(
            forcePressed: true,
            item:
                MSXActionSheetItem(label: label, type: type, enabled: enabled),
          ),
          MSXActionSheetItemButton(
            item: MSXActionSheetItem(
              label: label,
              type: type,
              enabled: enabled,
              showBadge: true,
            ),
          ),
          MSXActionSheetItemButton(
            forcePressed: true,
            item: MSXActionSheetItem(
              label: label,
              type: type,
              enabled: enabled,
              showBadge: true,
            ),
          ),
        ],
      ),
    );
  }

  /// 内嵌面板外框：展示页背景与弹层背景对比
  Widget _previewCard(
    BuildContext context, {
    required String title,
    required Widget child,
  }) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(title, style: colors.textThird.s12W400),
          ),
          Container(
            color: colors.bgSecond,
            child: child,
          ),
        ],
      ),
    );
  }

  Widget _sheetButton(BuildContext context, String title, VoidCallback onTap) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: colors.borderSubtle),
          ),
          child: Text(title, style: colors.textFirst.s14W400),
        ),
      ),
    );
  }

  List<MSXActionSheetItem> _previewActions({
    bool includeBadge = false,
    bool includeDelete = false,
  }) {
    return [
      MSXActionSheetItem(
        label: 'Action',
        onTap: () => _setResult('Action'),
      ),
      const MSXActionSheetItem(
        label: 'Disabled',
        enabled: false,
      ),
      if (includeBadge)
        MSXActionSheetItem(
          label: 'Action',
          showBadge: true,
          onTap: () => _setResult('Action + Badge'),
        ),
      if (includeDelete)
        MSXActionSheetItem(
          label: 'Delete',
          type: MSXActionSheetItemType.delete,
          onTap: () => _setResult('Delete'),
        ),
    ];
  }

  Future<void> _openActionType() {
    return showMSXActionSheet(
      context,
      actions: _previewActions(includeBadge: true, includeDelete: true),
      onCancel: () => _setResult('Action · 取消'),
    );
  }

  Future<void> _openTitleType() {
    return showMSXActionSheet(
      context,
      title: '删除后，将不再出现在本地消息中',
      actions: [
        MSXActionSheetItem(
            label: 'Action', onTap: () => _setResult('Title · Action')),
        MSXActionSheetItem(
            label: 'Action', onTap: () => _setResult('Title · Action 2')),
        MSXActionSheetItem(
          label: 'Delete',
          type: MSXActionSheetItemType.delete,
          onTap: () => _setResult('Title · Delete'),
        ),
      ],
      onCancel: () => _setResult('Title · 取消'),
    );
  }

  Future<void> _openTitleDescriptionType() {
    return showMSXActionSheet(
      context,
      title: 'Title',
      description: '删除后，将不再出现在本地消息中\n删除后',
      actions: [
        MSXActionSheetItem(
          label: 'Action',
          onTap: () => _setResult('Title+Description · Action'),
        ),
        MSXActionSheetItem(
          label: 'Action',
          onTap: () => _setResult('Title+Description · Action 2'),
        ),
        MSXActionSheetItem(
          label: 'Delete',
          type: MSXActionSheetItemType.delete,
          onTap: () => _setResult('Title+Description · Delete'),
        ),
      ],
      onCancel: () => _setResult('Title+Description · 取消'),
    );
  }

  Future<void> _openDeleteState() {
    return showMSXActionSheet(
      context,
      actions: [
        MSXActionSheetItem(
            label: 'Action', onTap: () => _setResult('Delete 示例 · Action')),
        MSXActionSheetItem(
            label: 'Action', onTap: () => _setResult('Delete 示例 · Action 2')),
        MSXActionSheetItem(
            label: 'Action', onTap: () => _setResult('Delete 示例 · Action 3')),
        MSXActionSheetItem(
          label: 'Delete',
          type: MSXActionSheetItemType.delete,
          onTap: () => _setResult('Delete 示例 · Delete'),
        ),
      ],
      onCancel: () => _setResult('Delete 示例 · 取消'),
    );
  }

  Future<void> _openDisabledState() {
    return showMSXActionSheet(
      context,
      actions: const [
        MSXActionSheetItem(label: 'Action', enabled: false),
        MSXActionSheetItem(label: 'Disabled', enabled: false),
        MSXActionSheetItem(label: 'Action', enabled: false, showBadge: true),
        MSXActionSheetItem(
          label: 'Delete',
          type: MSXActionSheetItemType.delete,
          enabled: false,
        ),
      ],
      onCancel: () => _setResult('Disabled 示例 · 取消'),
    );
  }

  Future<void> _openBadgeState() {
    return showMSXActionSheet(
      context,
      actions: [
        MSXActionSheetItem(
          label: 'Action',
          showBadge: true,
          onTap: () => _setResult('Badge · Action'),
        ),
        MSXActionSheetItem(
          label: 'Delete',
          type: MSXActionSheetItemType.delete,
          showBadge: true,
          onTap: () => _setResult('Badge · Delete'),
        ),
        const MSXActionSheetItem(
          label: 'Disabled',
          enabled: false,
          showBadge: true,
        ),
      ],
      onCancel: () => _setResult('Badge · 取消'),
    );
  }
}

// ============================================================
// AlertTop 吸顶警示
// ============================================================

/// AlertTop 分类页：按设计稿展示 Style / Jump / Expand / Close / 显示属性
class _AlertTopPage extends StatefulWidget {
  const _AlertTopPage();

  @override
  State<_AlertTopPage> createState() => _AlertTopPageState();
}

class _AlertTopPageState extends State<_AlertTopPage> {
  static const _longDescription =
      'This is a info message. This is a info message. This is a info message. This is a info message.';

  String _lastResult = '尚未操作';
  bool _closableVisible = true;
  bool _errorExpanded = true;

  void _setResult(String text) {
    if (!mounted) return;
    setState(() => _lastResult = text);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return Scaffold(
      backgroundColor: colors.bgFirst,
      appBar: const MSXJCAppBar(title: 'AlertTop 吸顶警示'),
      // 吸顶条全宽贴边；分区标题单独保留 16 边距，避免把警示条缩进内容区
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 40),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child:
                  Text('最近操作：$_lastResult', style: colors.textSecond.s12W400),
            ),
            _sectionLabel(context, 'Style'),
            _alert(
              style: MSXAlertTopStyle.normal,
              title: 'Title',
              description: 'This is a info message.',
              onClose: () => _setResult('Normal · 关闭'),
            ),
            _alert(
              style: MSXAlertTopStyle.brand,
              title: 'Title',
              description: 'This is a info message.',
              onClose: () => _setResult('Brand · 关闭'),
            ),
            _alert(
              style: MSXAlertTopStyle.warning,
              title: 'Title Warning',
              description: 'This is a warning message.',
              onClose: () => _setResult('Warning · 关闭'),
            ),
            _alert(
              style: MSXAlertTopStyle.error,
              title: 'Title Error',
              description: 'This is a error message.',
              onClose: () => _setResult('Error · 关闭'),
            ),
            _sectionLabel(context, '交互变体'),
            _alert(
              title: 'Title',
              description: 'This is a info message.',
              showClose: false,
            ),
            _alert(
              title: 'Title',
              description: 'This is a info message.',
              jump: true,
              onJump: () => _setResult('Jump · 整条跳转'),
            ),
            _alert(
              title: 'Title',
              description: _longDescription,
              expandable: true,
              onExpandChanged: (expanded) =>
                  _setResult(expanded ? 'Expand · 展开' : 'Expand · 收起'),
            ),
            if (_closableVisible)
              _alert(
                title: 'Title',
                description: 'This is a info message.',
                onClose: () {
                  setState(() => _closableVisible = false);
                  _setResult('Close · 已关闭');
                },
              )
            else
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: InkWell(
                  onTap: () => setState(() => _closableVisible = true),
                  child: Text('重新显示可关闭示例', style: colors.textBrand.s12W400),
                ),
              ),
            _sectionLabel(context, '显示属性'),
            _alert(
              title: 'Title',
              description: 'This is a info message.',
              showButton: true,
              onButtonTap: () => _setResult('More · 点击'),
              onClose: () => _setResult('More · 关闭'),
            ),
            _alert(
              description: 'This is a info message.',
              onClose: () => _setResult('无标题 · 关闭'),
            ),
            _alert(
              title: 'Title',
              onClose: () => _setResult('无描述 · 关闭'),
            ),
            _alert(
              title: 'Title',
              description: 'This is a info message.',
              showIcon: false,
              onClose: () => _setResult('无图标 · 关闭'),
            ),
            _alert(
              title: 'Title',
              description: 'This is a info message.',
              jump: true,
              showButton: true,
              onJump: () => _setResult('Jump + More · 右侧跳转'),
              onButtonTap: () => _setResult('Jump + More · More'),
            ),
            _sectionLabel(context, '展开与极限文案'),
            _alert(
              style: MSXAlertTopStyle.error,
              title: 'Title Error',
              description: _longDescription,
              expandable: true,
              expanded: _errorExpanded,
              onExpandChanged: (expanded) {
                setState(() => _errorExpanded = expanded);
                _setResult(
                    expanded ? 'Error Expand · 展开' : 'Error Expand · 收起');
              },
            ),
            _alert(
              title:
                  'Title Title Title Title Title Title Title Title Title Title',
              description: 'This is a info message.',
              onClose: () => _setResult('超长标题 · 关闭'),
            ),
          ],
        ),
      ),
    );
  }

  /// 分区标题：说明下方一组吸顶条对应的设计属性
  Widget _sectionLabel(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(text, style: context.cvColors().textThird.s12W400),
    );
  }

  /// 全宽吸顶条：取消页面左右留白，还原贴顶展示
  Widget _alert({
    MSXAlertTopStyle style = MSXAlertTopStyle.normal,
    String? title,
    String? description,
    bool showIcon = true,
    bool showClose = true,
    bool showButton = false,
    bool jump = false,
    bool expandable = false,
    bool? expanded,
    VoidCallback? onClose,
    VoidCallback? onJump,
    VoidCallback? onButtonTap,
    ValueChanged<bool>? onExpandChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: MSXAlertTop(
        style: style,
        title: title,
        description: description,
        showIcon: showIcon,
        showClose: showClose,
        showButton: showButton,
        jump: jump,
        expandable: expandable,
        expanded: expanded,
        onClose: onClose,
        onJump: onJump,
        onButtonTap: onButtonTap,
        onExpandChanged: onExpandChanged,
      ),
    );
  }
}

// ============================================================
// Button 按钮
// ============================================================

/// Button 分类页：按设计稿展示 Style / Status / Size / Icon / Max Radius
class _ButtonPage extends StatefulWidget {
  const _ButtonPage();

  @override
  State<_ButtonPage> createState() => _ButtonPageState();
}

class _ButtonPageState extends State<_ButtonPage> {
  String _lastResult = '尚未点击';
  bool _loading = false;

  void _setResult(String text) {
    if (!mounted) return;
    setState(() => _lastResult = text);
  }

  Future<void> _runLoading() async {
    setState(() => _loading = true);
    await Future<void>.delayed(const Duration(seconds: 2));
    if (!mounted) return;
    setState(() => _loading = false);
    _setResult('Loading · 完成');
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    // 按设计属性分区展示：Style、Status、Size、图标、圆角，以及 Footer 组合
    return _DemoScaffold(
      title: 'Button 按钮',
      children: [
        Text('最近操作：$_lastResult', style: colors.textSecond.s12W400),
        _label(context, 'Style'),
        _styleRow(const [
          MSXGeneralButtonStyle.primary,
          MSXGeneralButtonStyle.brand,
          MSXGeneralButtonStyle.secondary,
        ]),
        const SizedBox(height: 8),
        _styleRow(const [
          MSXGeneralButtonStyle.green,
          MSXGeneralButtonStyle.red,
        ]),
        _label(context, 'Status'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            MSXGeneralButton(
              label: 'Default',
              onTap: () => _setResult('Default'),
            ),
            const MSXGeneralButton(label: 'Disabled', enabled: false),
            MSXGeneralButton(
              label: 'Loading',
              loading: _loading,
              onTap: _runLoading,
            ),
          ],
        ),
        _label(context, 'Size'),
        const Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            MSXGeneralButton(label: '56', size: MSXGeneralButtonSize.s56),
            MSXGeneralButton(label: '48', size: MSXGeneralButtonSize.s48),
            MSXGeneralButton(label: '40', size: MSXGeneralButtonSize.s40),
            MSXGeneralButton(label: '36', size: MSXGeneralButtonSize.s36),
            MSXGeneralButton(label: '32', size: MSXGeneralButtonSize.s32),
            MSXGeneralButton(label: '24', size: MSXGeneralButtonSize.s24),
          ],
        ),
        _label(context, 'Prefix / Suffix'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            MSXGeneralButton(
              label: 'Copy',
              prefixIcon: const MSXGeneralButtonIcon(MSXGeneralButtonIcon.copy),
              onTap: () => _setResult('Prefix · copy'),
            ),
            MSXGeneralButton(
              label: 'Search',
              suffixIcon:
                  const MSXGeneralButtonIcon(MSXGeneralButtonIcon.search),
              onTap: () => _setResult('Suffix · search'),
            ),
          ],
        ),
        _label(context, 'Only Icon · 传入任意图标'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _iconButton(MSXGeneralButtonIcon.copy, 'copy'),
            _iconButton(MSXGeneralButtonIcon.add, 'add'),
            _iconButton(MSXGeneralButtonIcon.close, 'close'),
            _iconButton(MSXGeneralButtonIcon.search, 'search'),
            _iconButton(MSXGeneralButtonIcon.share, 'share'),
          ],
        ),
        _label(context, 'Max Radius'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            MSXGeneralButton(
              label: 'True · 全圆角',
              onTap: () => _setResult('Max Radius True'),
            ),
            MSXGeneralButton(
              label: 'False · 8px',
              maxRadius: false,
              onTap: () => _setResult('Max Radius False'),
            ),
          ],
        ),
        _label(context, 'Footer 组合 · 1 Button / 2 Button'),
        MSXGeneralButton(
          label: 'Button',
          size: MSXGeneralButtonSize.s40,
          expanded: true,
          onTap: () => _setResult('Footer · 1 Button'),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: MSXGeneralButton(
                label: 'Button',
                style: MSXGeneralButtonStyle.secondary,
                size: MSXGeneralButtonSize.s40,
                expanded: true,
                onTap: () => _setResult('Footer · Secondary'),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: MSXGeneralButton(
                label: 'Button',
                size: MSXGeneralButtonSize.s40,
                expanded: true,
                onTap: () => _setResult('Footer · Primary'),
              ),
            ),
          ],
        ),
        // 文字按钮：Style / 字号 / 下划线 / 自定义后缀图标
        _label(context, 'ButtonText 文字按钮 · Style / Size / Underline'),
        Wrap(
          spacing: 16,
          runSpacing: 12,
          children: [
            MSXGeneralTextButton(
              label: 'Black',
              onTap: () => _setResult('Text · Black'),
            ),
            MSXGeneralTextButton(
              label: 'Gray',
              style: MSXGeneralTextButtonStyle.gray,
              onTap: () => _setResult('Text · Gray'),
            ),
            MSXGeneralTextButton(
              label: 'Brand',
              style: MSXGeneralTextButtonStyle.brand,
              onTap: () => _setResult('Text · Brand'),
            ),
            const MSXGeneralTextButton(label: 'Disabled', enabled: false),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 16,
          runSpacing: 12,
          children: [
            MSXGeneralTextButton(
              label: 'Size 12',
              size: MSXGeneralTextButtonSize.s12,
              onTap: () => _setResult('Text · 12'),
            ),
            MSXGeneralTextButton(
              label: 'Solid',
              underline: MSXGeneralTextButtonUnderline.solid,
              onTap: () => _setResult('Text · Solid'),
            ),
            MSXGeneralTextButton(
              label: 'Dash',
              underline: MSXGeneralTextButtonUnderline.dash,
              onTap: () => _setResult('Text · Dash'),
            ),
            MSXGeneralTextButton(
              label: 'Arrow',
              suffixIcon:
                  const MSXGeneralButtonIcon(MSXGeneralButtonIcon.arrowRight),
              onTap: () => _setResult('Text · Arrow'),
            ),
            MSXGeneralTextButton(
              label: 'Info',
              suffixIcon: const MSXGeneralButtonIcon(MSXGeneralButtonIcon.info),
              onTap: () => _setResult('Text · Info'),
            ),
          ],
        ),
      ],
    );
  }

  /// 纯 Icon 按钮：只负责套一层业务图标，不绑定固定 glyph
  Widget _iconButton(String assetPath, String name) {
    return MSXGeneralButton(
      onlyIcon: true,
      icon: MSXGeneralButtonIcon(assetPath),
      onTap: () => _setResult('Only Icon · $name'),
    );
  }

  Widget _styleRow(List<MSXGeneralButtonStyle> styles) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final style in styles)
          MSXGeneralButton(
            label: style.name,
            style: style,
            size: MSXGeneralButtonSize.s40,
            onTap: () => _setResult('Style · ${style.name}'),
          ),
      ],
    );
  }
}

// ============================================================
// Dialog 对话框
// ============================================================

/// Dialog 分类页：按设计稿展示 Type / Close / Reminder / Checkbox / Scroll Bar
class _DialogPage extends StatefulWidget {
  const _DialogPage();

  @override
  State<_DialogPage> createState() => _DialogPageState();
}

class _DialogPageState extends State<_DialogPage> {
  static const _description =
      'This is a text description of a dialog Lorem ipsum. This is a dialog.';
  static const _longDescription =
      'This is a text description of a dialog Lorem ipsum. This is a dialog. '
      'This is a text description of a dialog Lorem ipsum. This is a dialog.';

  String _lastResult = '尚未操作';
  bool _checkboxValue = true;

  void _setResult(String text) {
    if (!mounted) return;
    setState(() => _lastResult = text);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return _DemoScaffold(
      title: 'Dialog 对话框',
      children: [
        Text('最近操作：$_lastResult', style: colors.textSecond.s12W400),
        _label(context, '弹出预览 · Type'),
        _sheetButton(context, 'No Title', _openNoTitle),
        _sheetButton(context, 'Title', _openTitle),
        _sheetButton(context, 'Image · Success', _openImage),
        _sheetButton(context, 'Image · Warning', _openImageWarning),
        _sheetButton(context, 'Image · Error', _openImageError),
        _label(context, '弹出预览 · 可选属性'),
        _sheetButton(context, 'Close=True', _openClose),
        _sheetButton(context, 'Reminder=True', _openReminder),
        _sheetButton(context, 'Checkbox=True', _openCheckbox),
        _sheetButton(context, 'Scroll Bar=True', _openScrollBar),
        _label(context, '弹出预览 · Modal 插画弹层'),
        _sheetButton(context, 'Modal · 无按钮', _openPromo),
        _sheetButton(context, 'Modal · 双按钮', _openPromoButtons),
        _label(context, 'Type · 卡片内嵌预览'),
        _previewCard(
          context,
          title: 'No Title',
          child: MSXDialog(
            type: MSXDialogType.noTitle,
            description: _description,
            onConfirm: () => _setResult('内嵌 No Title · Button'),
          ),
        ),
        _previewCard(
          context,
          title: 'Title',
          child: const MSXDialog(
            title: 'Title',
            description: _description,
          ),
        ),
        // Image 状态预览：默认成功图标，Warning / Error 通过 image 传入对应实心图标
        _previewCard(
          context,
          title: 'Image · Success',
          child: const MSXDialog(
            type: MSXDialogType.image,
            title: 'Title',
            description: _description,
          ),
        ),
        _previewCard(
          context,
          title: 'Image · Warning',
          child: MSXDialog(
            type: MSXDialogType.image,
            title: 'Title',
            description: _description,
            image: _statusImage(
              colors.textWarning,
              'assets/images/icon/circle_filled_warning.svg',
            ),
          ),
        ),
        _previewCard(
          context,
          title: 'Image · Error',
          child: MSXDialog(
            type: MSXDialogType.image,
            title: 'Title',
            description: _description,
            image: _statusImage(
              colors.textError,
              'assets/images/icon/circle_filled_error.svg',
            ),
          ),
        ),
        _label(context, 'Close · False / True'),
        _previewCard(
          context,
          title: 'Close=False',
          child: const MSXDialog(
            title: 'Title',
            description: _description,
          ),
        ),
        _previewCard(
          context,
          title: 'Close=True',
          child: MSXDialog(
            title: 'Title',
            description: _description,
            showClose: true,
            onClose: () => _setResult('内嵌 Close · 关闭'),
          ),
        ),
        _label(context, 'Reminder / Checkbox / Scroll Bar'),
        _previewCard(
          context,
          title: 'Reminder=True',
          child: const MSXDialog(
            title: 'Title',
            description: _description,
            showReminder: true,
          ),
        ),
        _previewCard(
          context,
          title: 'Checkbox=True',
          child: MSXDialog(
            title: 'Title',
            description: _description,
            showCheckbox: true,
            checkboxValue: _checkboxValue,
            onCheckboxChanged: (value) {
              setState(() => _checkboxValue = value);
              _setResult(value ? 'Checkbox · 选中' : 'Checkbox · 取消');
            },
          ),
        ),
        _previewCard(
          context,
          title: 'Scroll Bar=True',
          child: const MSXDialog(
            title: 'Title',
            description: _longDescription,
            showScrollBar: true,
          ),
        ),
        _label(context, 'Modal · 卡片内嵌预览'),
        _previewCard(
          context,
          title: 'Button=False',
          child: MSXPromoDialog(
            subtitle: 'Welcome to MSX',
            titleSpans: _promoTitleSpans(colors),
            onClose: () => _setResult('内嵌 Modal · 关闭'),
          ),
        ),
        _previewCard(
          context,
          title: 'Button=True',
          child: MSXPromoDialog(
            subtitle: 'Welcome to MSX',
            titleSpans: _promoTitleSpans(colors),
            showButtons: true,
            onCancel: () => _setResult('内嵌 Modal · 次级按钮'),
            onConfirm: () => _setResult('内嵌 Modal · 主按钮'),
            onClose: () => _setResult('内嵌 Modal · 关闭'),
          ),
        ),
      ],
    );
  }

  List<InlineSpan> _promoTitleSpans(MSXColors colors) {
    return [
      TextSpan(
        text: 'Complete tasks to\nGet ',
        style: colors.textFirst.s24W600.copyWith(height: 1.3),
      ),
      TextSpan(
        text: '\$6,666',
        style: colors.primary.s24W600.copyWith(height: 1.3),
      ),
    ];
  }

  Widget _previewCard(
    BuildContext context, {
    required String title,
    required Widget child,
  }) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(title, style: colors.textThird.s12W400),
          ),
          ColoredBox(
            color: colors.bgThird,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(child: child),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sheetButton(BuildContext context, String title, VoidCallback onTap) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: colors.borderSubtle),
          ),
          child: Text(title, style: colors.textFirst.s14W400),
        ),
      ),
    );
  }

  Future<void> _openNoTitle() {
    return showMSXDialog(
      context,
      type: MSXDialogType.noTitle,
      description: _description,
      onConfirm: () => _setResult('No Title · 确认'),
    );
  }

  Future<void> _openTitle() {
    return showMSXDialog(
      context,
      title: 'Title',
      description: _description,
      onConfirm: () => _setResult('Title · 确认'),
    );
  }

  Widget _statusImage(Color color, String asset) {
    return SvgPicture.asset(
      asset,
      width: MSXUIConstants.px_64,
      height: MSXUIConstants.px_64,
      theme: SvgTheme(currentColor: color),
    );
  }

  Future<void> _openImage() {
    return showMSXDialog(
      context,
      type: MSXDialogType.image,
      title: 'Title',
      description: _description,
      onConfirm: () => _setResult('Image · Success · 确认'),
    );
  }

  Future<void> _openImageWarning() {
    final colors = context.cvColors();
    return showMSXDialog(
      context,
      type: MSXDialogType.image,
      title: 'Title',
      description: _description,
      image: _statusImage(
        colors.textWarning,
        'assets/images/icon/circle_filled_warning.svg',
      ),
      onConfirm: () => _setResult('Image · Warning · 确认'),
    );
  }

  Future<void> _openImageError() {
    final colors = context.cvColors();
    return showMSXDialog(
      context,
      type: MSXDialogType.image,
      title: 'Title',
      description: _description,
      image: _statusImage(
        colors.textError,
        'assets/images/icon/circle_filled_error.svg',
      ),
      onConfirm: () => _setResult('Image · Error · 确认'),
    );
  }

  Future<void> _openClose() {
    return showMSXDialog(
      context,
      title: 'Title',
      description: _description,
      showClose: true,
      onConfirm: () => _setResult('Close · 确认'),
      onClose: () => _setResult('Close · 关闭'),
    );
  }

  Future<void> _openReminder() {
    return showMSXDialog(
      context,
      title: 'Title',
      description: _description,
      showReminder: true,
      onConfirm: () => _setResult('Reminder · 确认'),
    );
  }

  Future<void> _openCheckbox() {
    return showMSXDialog(
      context,
      title: 'Title',
      description: _description,
      showCheckbox: true,
      checkboxValue: true,
      onCheckboxChanged: (value) =>
          _setResult(value ? '弹出 Checkbox · 选中' : '弹出 Checkbox · 取消'),
      onConfirm: () => _setResult('Checkbox · 确认'),
    );
  }

  Future<void> _openScrollBar() {
    return showMSXDialog(
      context,
      title: 'Title',
      description: _longDescription,
      showScrollBar: true,
      onConfirm: () => _setResult('Scroll Bar · 确认'),
    );
  }

  Future<void> _openPromo() {
    final colors = context.cvColors();
    return showMSXPromoDialog(
      context,
      subtitle: 'Welcome to MSX',
      titleSpans: _promoTitleSpans(colors),
      onClose: () => _setResult('Modal · 关闭'),
    );
  }

  Future<void> _openPromoButtons() {
    final colors = context.cvColors();
    return showMSXPromoDialog(
      context,
      subtitle: 'Welcome to MSX',
      titleSpans: _promoTitleSpans(colors),
      showButtons: true,
      onCancel: () => _setResult('Modal · 次级按钮'),
      onConfirm: () => _setResult('Modal · 主按钮'),
      onClose: () => _setResult('Modal · 关闭'),
    );
  }
}

// ============================================================
// DropdownMenu 下拉菜单
// ============================================================

/// DropdownMenu 分类页：按设计稿展示 Size / Icon / Status / More
class _DropdownMenuPage extends StatefulWidget {
  const _DropdownMenuPage();

  @override
  State<_DropdownMenuPage> createState() => _DropdownMenuPageState();
}

class _DropdownMenuPageState extends State<_DropdownMenuPage> {
  static const _stopIcon = 'assets/images/icon/stop_circle.svg';
  final _popupKey = GlobalKey();

  String _lastResult = '尚未操作';

  void _setResult(String text) {
    if (!mounted) return;
    setState(() => _lastResult = text);
  }

  List<MSXDropdownMenuItem> _items({
    required bool showIcon,
    ValueChanged<String>? onTap,
  }) {
    return [
      for (var i = 0; i < 4; i++)
        MSXDropdownMenuItem(
          label: 'Popover Text',
          icon: showIcon ? _stopIcon : null,
          onTap: () => onTap?.call('Popover Text'),
        ),
      MSXDropdownMenuItem(
        label: 'More',
        more: true,
        onTap: () => onTap?.call('More'),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return _DemoScaffold(
      title: 'DropdownMenu 下拉菜单',
      children: [
        Text('最近操作：$_lastResult', style: colors.textSecond.s12W400),
        _label(context, '弹出预览'),
        _sheetButton(
          context,
          '弹出 · Size=40 Icon=False',
          () => _openMenu(showIcon: false),
          key: _popupKey,
        ),
        _sheetButton(
          context,
          '弹出 · Size=40 Icon=True',
          () => _openMenu(showIcon: true),
        ),
        _sheetButton(
          context,
          '弹出 · Size=32 Icon=True',
          () => _openMenu(size: MSXDropdownMenuSize.s32, showIcon: true),
        ),
        _label(context, 'Type · Size / Icon'),
        _previewCard(
          context,
          title: 'Size=40 · Icon=False',
          child: MSXDropdownMenu(
            items: _items(
              showIcon: false,
              onTap: (label) => _setResult('内嵌 40 · $label'),
            ),
          ),
        ),
        _previewCard(
          context,
          title: 'Size=40 · Icon=True',
          child: MSXDropdownMenu(
            showIcon: true,
            items: _items(
              showIcon: true,
              onTap: (label) => _setResult('内嵌 40 Icon · $label'),
            ),
          ),
        ),
        _previewCard(
          context,
          title: 'Size=32 · Icon=False',
          child: MSXDropdownMenu(
            size: MSXDropdownMenuSize.s32,
            items: _items(
              showIcon: false,
              onTap: (label) => _setResult('内嵌 32 · $label'),
            ),
          ),
        ),
        _previewCard(
          context,
          title: 'Size=32 · Icon=True',
          child: MSXDropdownMenu(
            size: MSXDropdownMenuSize.s32,
            showIcon: true,
            items: _items(
              showIcon: true,
              onTap: (label) => _setResult('内嵌 32 Icon · $label'),
            ),
          ),
        ),
        // Status 对照：Default 透明底，Focus 预览 cellClick
        _label(context, 'Status · Default / Focus'),
        _previewCard(
          context,
          title: 'Size=40 · Default / Focus / More',
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              MSXDropdownMenuItemButton(
                item: MSXDropdownMenuItem(label: 'Popover Text'),
              ),
              MSXDropdownMenuItemButton(
                item: MSXDropdownMenuItem(label: 'Popover Text'),
                forceFocused: true,
              ),
              MSXDropdownMenuItemButton(
                item: MSXDropdownMenuItem(label: 'More', more: true),
              ),
              MSXDropdownMenuItemButton(
                item: MSXDropdownMenuItem(label: 'More', more: true),
                forceFocused: true,
              ),
            ],
          ),
        ),
        _previewCard(
          context,
          title: 'Size=40 Icon · Default / Focus / More',
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              MSXDropdownMenuItemButton(
                showIcon: true,
                item: MSXDropdownMenuItem(
                  label: 'Popover Text',
                  icon: _stopIcon,
                ),
              ),
              MSXDropdownMenuItemButton(
                showIcon: true,
                forceFocused: true,
                item: MSXDropdownMenuItem(
                  label: 'Popover Text',
                  icon: _stopIcon,
                ),
              ),
              MSXDropdownMenuItemButton(
                showIcon: true,
                item: MSXDropdownMenuItem(label: 'More', more: true),
              ),
              MSXDropdownMenuItemButton(
                showIcon: true,
                forceFocused: true,
                item: MSXDropdownMenuItem(label: 'More', more: true),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _previewCard(
    BuildContext context, {
    required String title,
    required Widget child,
  }) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(title, style: colors.textThird.s12W400),
          ),
          ColoredBox(
            color: colors.bgThird,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
              child: Center(child: child),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sheetButton(
    BuildContext context,
    String title,
    VoidCallback onTap, {
    Key? key,
  }) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        key: key,
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: colors.borderSubtle),
          ),
          child: Text(title, style: colors.textFirst.s14W400),
        ),
      ),
    );
  }

  Future<void> _openMenu({
    MSXDropdownMenuSize size = MSXDropdownMenuSize.s40,
    bool showIcon = false,
  }) {
    return showMSXDropdownMenu(
      context,
      size: size,
      showIcon: showIcon,
      anchorKey: _popupKey,
      items: _items(
        showIcon: showIcon,
        onTap: (label) => _setResult('弹出 $label'),
      ),
    );
  }
}

// ============================================================
// Modal 弹出层
// ============================================================

/// Modal 分类页：按设计稿展示 Style / Max / Footer / Header
class _ModalPage extends StatefulWidget {
  const _ModalPage();

  @override
  State<_ModalPage> createState() => _ModalPageState();
}

class _ModalPageState extends State<_ModalPage> {
  String _lastResult = '尚未操作';

  void _setResult(String text) {
    if (!mounted) return;
    setState(() => _lastResult = text);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return _DemoScaffold(
      title: 'Modal 弹出层',
      children: [
        Text('最近操作：$_lastResult', style: colors.textSecond.s12W400),
        _label(context, '弹出预览 · Style / Footer'),
        _sheetButton(context, 'Hug · Footer=True', _openHugFooter),
        _sheetButton(context, 'Hug · Footer=False', _openHugNoFooter),
        _sheetButton(
            context, 'Fixed · Max=True · Footer=True', _openFixedFooter),
        _sheetButton(
          context,
          'Fixed · Max=True · Footer=False',
          _openFixedNoFooter,
        ),
        _label(context, '弹出预览 · Search / Tabs / Steps'),
        _sheetButton(context, 'Search 可输入', _openSearch),
        _sheetButton(context, 'Title + Tabs', _openTabs),
        _sheetButton(context, 'Title + Steps', _openSteps),
        // 内嵌对照：默认 Hug+页脚，无页脚改拖拽条，Fixed+Max 拉高并显示滚动条
        _label(context, 'Type · 卡片内嵌预览'),
        _previewCard(
          context,
          title: 'Hug · Footer=True',
          child: MSXModal(
            title: 'Title',
            confirmText: 'Button',
            onClose: () => _setResult('内嵌 Hug · 关闭'),
            onConfirm: () => _setResult('内嵌 Hug · 确认'),
          ),
        ),
        _previewCard(
          context,
          title: 'Hug · Footer=False',
          child: const MSXModal(
            title: 'Title',
            showFooter: false,
            showClose: false,
            showDragHandle: true,
          ),
        ),
        _previewCard(
          context,
          title: 'Fixed · Max=True · Footer=True',
          child: MSXModal(
            style: MSXModalStyle.fixed,
            max: true,
            maxHeight: 420,
            showScrollBar: true,
            title: 'Title',
            confirmText: 'Button',
            onClose: () => _setResult('内嵌 Fixed · 关闭'),
            onConfirm: () => _setResult('内嵌 Fixed · 确认'),
          ),
        ),
        // Header 变体：副标题、可输入搜索、下划线 Tabs、水平 Steps
        _label(context, 'Header · Title / Subtitle / Search / Tabs / Steps'),
        _previewCard(
          context,
          title: 'Title + Subtitle',
          child: const MSXModal(
            title: 'Title',
            subtitle: 'Subtitle',
            confirmText: 'Button',
          ),
        ),
        _previewCard(
          context,
          title: 'Search 可输入',
          child: MSXModal(
            title: 'Title',
            showSearch: true,
            confirmText: 'Button',
            onSearchChanged: (value) => _setResult('搜索：$value'),
            onSearchSubmitted: (value) => _setResult('搜索提交：$value'),
          ),
        ),
        _previewCard(
          context,
          title: 'Title + Tabs',
          child: MSXModal(
            title: 'Title',
            confirmText: 'Button',
            tabs: const ['Tab1', 'Tab2', 'Tab3', 'Tab4'],
            onTabChanged: (index) => _setResult('Tab：$index'),
          ),
        ),
        _previewCard(
          context,
          title: 'Tabs + Filter',
          child: MSXModal(
            title: 'Title',
            confirmText: 'Button',
            tabs: const ['Tab1', 'Tab2', 'Tab3'],
            showTabFilter: true,
            onTabChanged: (index) => _setResult('Tab：$index'),
            onTabFilterTap: () => _setResult('Tabs · 筛选'),
          ),
        ),
        _previewCard(
          context,
          title: 'Title + Steps',
          child: const MSXModal(
            title: 'Title',
            confirmText: 'Button',
            showSteps: true,
            stepCount: 5,
            currentStep: 0,
          ),
        ),
      ],
    );
  }

  Widget _previewCard(
    BuildContext context, {
    required String title,
    required Widget child,
  }) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(title, style: colors.textThird.s12W400),
          ),
          ColoredBox(
            color: colors.bgThird,
            child: child,
          ),
        ],
      ),
    );
  }

  Widget _sheetButton(BuildContext context, String title, VoidCallback onTap) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: colors.borderSubtle),
          ),
          child: Text(title, style: colors.textFirst.s14W400),
        ),
      ),
    );
  }

  Future<void> _openHugFooter() {
    return showMSXModal(
      context,
      title: 'Title',
      onConfirm: () => _setResult('Hug · 确认'),
      onClose: () => _setResult('Hug · 关闭'),
    );
  }

  Future<void> _openHugNoFooter() {
    return showMSXModal(
      context,
      title: 'Title',
      showFooter: false,
      showClose: false,
      showDragHandle: true,
      onClose: () => _setResult('Hug 无按钮 · 关闭'),
    );
  }

  Future<void> _openFixedFooter() {
    return showMSXModal(
      context,
      style: MSXModalStyle.fixed,
      max: true,
      showScrollBar: true,
      title: 'Title',
      onConfirm: () => _setResult('Fixed · 确认'),
      onClose: () => _setResult('Fixed · 关闭'),
    );
  }

  Future<void> _openFixedNoFooter() {
    return showMSXModal(
      context,
      style: MSXModalStyle.fixed,
      max: true,
      showFooter: false,
      showClose: false,
      showDragHandle: true,
      showScrollBar: true,
      title: 'Title',
      onClose: () => _setResult('Fixed 无按钮 · 关闭'),
    );
  }

  Future<void> _openSearch() {
    return showMSXModal(
      context,
      title: 'Title',
      showSearch: true,
      onSearchChanged: (value) => _setResult('搜索：$value'),
      onSearchSubmitted: (value) => _setResult('搜索提交：$value'),
      onConfirm: () => _setResult('Search · 确认'),
      onClose: () => _setResult('Search · 关闭'),
    );
  }

  Future<void> _openTabs() {
    return showMSXModal(
      context,
      title: 'Title',
      tabs: const ['Tab1', 'Tab2', 'Tab3', 'Tab4'],
      showTabFilter: true,
      onTabChanged: (index) => _setResult('Tab：$index'),
      onTabFilterTap: () => _setResult('Tabs · 筛选'),
      onConfirm: () => _setResult('Tabs · 确认'),
      onClose: () => _setResult('Tabs · 关闭'),
    );
  }

  Future<void> _openSteps() {
    return showMSXModal(
      context,
      title: 'Title',
      showSteps: true,
      stepCount: 5,
      currentStep: 0,
      onConfirm: () => _setResult('Steps · 确认'),
      onClose: () => _setResult('Steps · 关闭'),
    );
  }
}

// ============================================================
// Notification 通知提醒框
// ============================================================

/// Notification 分类页：按设计稿展示 Style / Boolean / Button
class _NotificationPage extends StatefulWidget {
  const _NotificationPage();

  @override
  State<_NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<_NotificationPage> {
  String _lastResult = '尚未操作';
  OverlayEntry? _entry;

  void _setResult(String text) {
    if (!mounted) return;
    setState(() => _lastResult = text);
  }

  @override
  void dispose() {
    _entry?.remove();
    _entry = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return _DemoScaffold(
      title: 'Notification 通知提醒框',
      children: [
        Text('最近操作：$_lastResult', style: colors.textSecond.s12W400),
        _label(context, '弹出预览'),
        _sheetButton(context, '弹出 · Neutral', () => _open()),
        _sheetButton(
          context,
          '弹出 · Success + 主按钮',
          () => _open(
            style: MSXNotificationStyle.success,
            buttons: MSXNotificationButtons.primary,
          ),
        ),
        _label(context, 'Style'),
        for (final style in MSXNotificationStyle.values)
          _previewCard(
            context,
            title: style.name[0].toUpperCase() + style.name.substring(1),
            child: MSXNotification(
              style: style,
              title: 'Title',
              description: 'This is a description message',
              onClose: () => _setResult('${style.name} · 关闭'),
            ),
          ),
        // Boolean 对照：无图标、无标题、无关闭、带底部按钮
        _label(context, 'Boolean properties'),
        _previewCard(
          context,
          title: 'Prefix Icon = False',
          child: const MSXNotification(
            showPrefixIcon: false,
            title: 'Title',
            description: 'This is a description message',
          ),
        ),
        _previewCard(
          context,
          title: 'Title = False',
          child: const MSXNotification(
            showTitle: false,
            description: 'This is a description message',
          ),
        ),
        _previewCard(
          context,
          title: 'Close = False',
          child: const MSXNotification(
            showClose: false,
            title: 'Title',
            description: 'This is a description message',
          ),
        ),
        _previewCard(
          context,
          title: 'Button = True',
          child: MSXNotification(
            buttons: MSXNotificationButtons.primary,
            title: 'Notification title',
            description: 'This is a description message',
            onPrimary: () => _setResult('主按钮'),
            onClose: () => _setResult('Button · 关闭'),
          ),
        ),
        _label(context, 'Button 组合'),
        _previewCard(
          context,
          title: 'Primary + Secondary',
          child: MSXNotification(
            buttons: MSXNotificationButtons.primaryAndSecondary,
            title: 'Title',
            description: 'This is a description message',
            onPrimary: () => _setResult('主按钮'),
            onSecondary: () => _setResult('次级按钮'),
          ),
        ),
        _previewCard(
          context,
          title: 'Secondary Pair',
          child: MSXNotification(
            buttons: MSXNotificationButtons.secondaryPair,
            title: 'Title',
            description: 'This is a description message',
            onPrimary: () => _setResult('右侧次级'),
            onSecondary: () => _setResult('左侧次级'),
          ),
        ),
      ],
    );
  }

  Widget _previewCard(
    BuildContext context, {
    required String title,
    required Widget child,
  }) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(title, style: colors.textThird.s12W400),
          ),
          ColoredBox(
            color: colors.bgThird,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Center(child: child),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sheetButton(BuildContext context, String title, VoidCallback onTap) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: colors.borderSubtle),
          ),
          child: Text(title, style: colors.textFirst.s14W400),
        ),
      ),
    );
  }

  void _open({
    MSXNotificationStyle style = MSXNotificationStyle.neutral,
    MSXNotificationButtons buttons = MSXNotificationButtons.none,
  }) {
    _entry?.remove();
    _entry = showMSXNotification(
      context,
      style: style,
      buttons: buttons,
      title: 'Title',
      description: 'This is a description message',
      onPrimary: () => _setResult('弹出 · 主按钮'),
      onClose: () {
        _entry = null;
        _setResult('弹出 · 关闭');
      },
    );
  }
}

// ============================================================
// PopupFilter 筛选面板
// ============================================================

/// PopupFilter 分类页：按设计稿展示 Type / Boolean / Cascading
class _PopupFilterPage extends StatefulWidget {
  const _PopupFilterPage();

  @override
  State<_PopupFilterPage> createState() => _PopupFilterPageState();
}

class _PopupFilterPageState extends State<_PopupFilterPage> {
  String _lastResult = '尚未操作';
  String _selectedId = '1';
  Set<String> _multiIds = {'1'};
  String _coinId = 'btc';
  Set<String> _multiCoinIds = {'btc'};
  String _countryId = 'au';
  String _displayId = 'd1';
  String _outlinedId = '1';
  String _selectorId = 's1';
  final Map<String, bool> _switches = {
    '1': true,
    '2': false,
    '3': false,
    '4': true,
    '5': true,
  };
  List<String?> _cascadeIds = ['p1', 's1'];

  void _setResult(String text) {
    if (!mounted) return;
    setState(() => _lastResult = text);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return _DemoScaffold(
      title: 'PopupFilter 筛选面板',
      children: [
        Text('最近操作：$_lastResult', style: colors.textSecond.s12W400),
        _label(context, '弹出预览 · 包在 Modal 内'),
        _sheetButton(context, 'Selected 单选', _openSelected),
        _sheetButton(context, 'Multi Select 多选', _openMulti),
        _sheetButton(context, 'Switch', _openSwitch),
        _sheetButton(context, 'Selector', _openSelector),
        // Type 对照：列表单选/多选/跳转/开关/描边，以及币种和国家
        _label(context, 'Type · 卡片内嵌预览'),
        _previewCard(
          context,
          title: 'Selected',
          child: MSXPopupFilter(
            type: MSXPopupFilterType.selected,
            selectedId: _selectedId,
            items: _options(),
            onSelected: (id) {
              setState(() => _selectedId = id);
              _setResult('Selected：$id');
            },
          ),
        ),
        _previewCard(
          context,
          title: 'Multi Select',
          child: MSXPopupFilter(
            type: MSXPopupFilterType.multiSelect,
            selectedIds: _multiIds,
            items: _options(),
            onSelectedIdsChanged: (ids) {
              setState(() => _multiIds = ids);
              _setResult('Multi：${ids.join(',')}');
            },
          ),
        ),
        _previewCard(
          context,
          title: 'Jump',
          child: MSXPopupFilter(
            type: MSXPopupFilterType.jump,
            items: _options(),
            onSelected: (id) => _setResult('Jump：$id'),
          ),
        ),
        _previewCard(
          context,
          title: 'Switch',
          child: MSXPopupFilter(
            type: MSXPopupFilterType.filterSwitch,
            items: _switchItems(),
          ),
        ),
        _previewCard(
          context,
          title: 'Outlined',
          child: MSXPopupFilter(
            type: MSXPopupFilterType.outlined,
            selectedId: _outlinedId,
            items: _options(count: 4),
            onSelected: (id) {
              setState(() => _outlinedId = id);
              _setResult('Outlined：$id');
            },
          ),
        ),
        _previewCard(
          context,
          title: 'Coin Select 28px',
          child: MSXPopupFilter(
            type: MSXPopupFilterType.coin,
            selectedId: _coinId,
            items: _coinItems(),
            onSelected: (id) {
              setState(() => _coinId = id);
              _setResult('Coin：$id');
            },
          ),
        ),
        _previewCard(
          context,
          title: 'Multi Coin Select 28px',
          child: MSXPopupFilter(
            type: MSXPopupFilterType.multiCoin,
            selectedIds: _multiCoinIds,
            items: _coinItems(),
            onSelectedIdsChanged: (ids) {
              setState(() => _multiCoinIds = ids);
              _setResult('MultiCoin：${ids.join(',')}');
            },
          ),
        ),
        _previewCard(
          context,
          title: 'Country',
          child: MSXPopupFilter(
            type: MSXPopupFilterType.country,
            selectedId: _countryId,
            items: _countryItems(colors),
            onSelected: (id) {
              setState(() => _countryId = id);
              _setResult('Country：$id');
            },
          ),
        ),
        _previewCard(
          context,
          title: 'Display',
          child: MSXPopupFilter(
            type: MSXPopupFilterType.display,
            selectedId: _displayId,
            displays: const [
              MSXPopupFilterDisplaySection(
                id: 'd1',
                title: 'Content title',
                description:
                    'This is a paragraph in the content area，This is a paragraph in the content area，This is a paragraph in the content area.',
              ),
              MSXPopupFilterDisplaySection(
                id: 'd2',
                title: 'Content title',
                description:
                    'This is a paragraph in the content area，This is a paragraph in the content area，This is a paragraph in the content area.',
              ),
            ],
            onSelected: (id) {
              setState(() => _displayId = id);
              _setResult('Display：$id');
            },
          ),
        ),
        _previewCard(
          context,
          title: 'Selector',
          child: MSXPopupFilter(
            type: MSXPopupFilterType.selector,
            selectedId: _selectorId,
            selectorGroups: _selectorGroups(),
            onSelected: (id) {
              setState(() => _selectorId = id);
              _setResult('Selector：$id');
            },
          ),
        ),
        _previewCard(
          context,
          title: 'Cascading',
          child: MSXPopupFilter(
            type: MSXPopupFilterType.cascading,
            cascadeColumns: _cascadeColumns(),
            onCascadeChanged: (ids) {
              setState(() => _cascadeIds = ids);
              _setResult('Cascading：${ids.join(',')}');
            },
          ),
        ),
        _previewCard(
          context,
          title: 'Slot',
          child: const MSXPopupFilter(type: MSXPopupFilterType.slot),
        ),
        // Boolean 对照：前缀、说明、禁用、滚动条示意
        _label(context, 'Boolean properties'),
        _previewCard(
          context,
          title: 'Prefix Icon = True',
          child: MSXPopupFilter(
            selectedId: _selectedId,
            items: _options(prefix: true),
            onSelected: (id) {
              setState(() => _selectedId = id);
              _setResult('Prefix：$id');
            },
          ),
        ),
        _previewCard(
          context,
          title: 'Description = True',
          child: MSXPopupFilter(
            selectedId: _selectedId,
            items: _options(description: true),
            onSelected: (id) {
              setState(() => _selectedId = id);
              _setResult('Description：$id');
            },
          ),
        ),
        _previewCard(
          context,
          title: 'Status = Disabled',
          child: const MSXPopupFilter(
            items: [
              MSXPopupFilterItem(
                  id: '1', label: 'Option', selected: true),
              MSXPopupFilterItem(
                id: '2',
                label: 'Option',
                enabled: false,
              ),
            ],
          ),
        ),
        _previewCard(
          context,
          title: 'Show Scrollbar = True',
          child: MSXPopupFilter(
            showScrollbar: true,
            maxHeight: 220,
            selectedId: _selectedId,
            items: _options(count: 8),
            onSelected: (id) {
              setState(() => _selectedId = id);
              _setResult('Scroll：$id');
            },
          ),
        ),
      ],
    );
  }

  List<MSXPopupFilterItem> _options({
    int count = 5,
    bool prefix = false,
    bool description = false,
  }) {
    return [
      for (var i = 1; i <= count; i++)
        MSXPopupFilterItem(
          id: '$i',
          label: 'Option',
          prefixIcon: prefix ? MSXPopupFilter.infoIcon : null,
          description: description ? 'This is a description.' : null,
        ),
    ];
  }

  List<MSXPopupFilterItem> _switchItems() {
    return [
      for (final id in _switches.keys)
        MSXPopupFilterItem(
          id: id,
          label: 'Option',
          switchValue: _switches[id] ?? false,
          onSwitchChanged: (value) {
            setState(() => _switches[id] = value);
            _setResult('Switch：$id=$value');
          },
        ),
    ];
  }

  List<MSXPopupFilterItem> _coinItems() {
    return [
      for (final id in const ['btc', 'eth', 'sol', 'usdt', 'xrp'])
        MSXPopupFilterItem(
          id: id,
          label: id.toUpperCase(),
          leading: const _PopupFilterCoinAvatar(),
        ),
    ];
  }

  List<MSXPopupFilterItem> _countryItems(MSXColors colors) {
    const countries = <List<String>>[
      ['au', 'Australia', '+61'],
      ['sg', 'Singapore', '+65'],
      ['jp', 'Japan', '+81'],
      ['us', 'United States', '+1'],
      ['kr', 'Korea', '+82'],
    ];
    return [
      for (final country in countries)
        MSXPopupFilterItem(
          id: country[0],
          label: country[1],
          areaCode: country[2],
          leading: _PopupFilterFlagAvatar(colors: colors),
        ),
    ];
  }

  List<MSXPopupFilterSelectorGroup> _selectorGroups() {
    return [
      MSXPopupFilterSelectorGroup(
        title: 'Group label',
        items: [
          for (var i = 1; i <= 6; i++)
            MSXPopupFilterItem(id: 's$i', label: 'Option'),
        ],
      ),
      const MSXPopupFilterSelectorGroup(
        title: 'Subtitle',
        titleSize: MSXPopupFilterGroupTitleSize.sm14,
        items: [
          MSXPopupFilterItem(id: 't1', label: 'Option'),
          MSXPopupFilterItem(id: 't2', label: 'Option'),
          MSXPopupFilterItem(id: 't3', label: 'Option'),
          MSXPopupFilterItem(id: 't4', label: 'Option'),
        ],
      ),
    ];
  }

  List<MSXPopupFilterCascadeColumn> _cascadeColumns() {
    return [
      MSXPopupFilterCascadeColumn(
        selectedId: _cascadeIds.isNotEmpty ? _cascadeIds[0] : null,
        items: const [
          MSXPopupFilterItem(id: 'p1', label: 'Primary'),
          MSXPopupFilterItem(id: 'p2', label: 'Primary filter'),
          MSXPopupFilterItem(id: 'p3', label: 'Primary filter'),
        ],
      ),
      MSXPopupFilterCascadeColumn(
        selectedId: _cascadeIds.length > 1 ? _cascadeIds[1] : null,
        items: const [
          MSXPopupFilterItem(id: 's1', label: 'Secondary filter'),
          MSXPopupFilterItem(
            id: 's2',
            label: 'Secondary filter',
            hasChildren: true,
          ),
          MSXPopupFilterItem(id: 's3', label: 'Secondary filter'),
        ],
      ),
    ];
  }

  Widget _previewCard(
    BuildContext context, {
    required String title,
    required Widget child,
  }) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(title, style: colors.textThird.s12W400),
          ),
          ColoredBox(
            color: colors.bgThird,
            child: child,
          ),
        ],
      ),
    );
  }

  Widget _sheetButton(BuildContext context, String title, VoidCallback onTap) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: colors.borderSubtle),
          ),
          child: Text(title, style: colors.textFirst.s14W400),
        ),
      ),
    );
  }

  Future<void> _openSelected() {
    return showMSXPopupFilter(
      context,
      title: 'Title',
      type: MSXPopupFilterType.selected,
      selectedId: _selectedId,
      items: _options(),
      onSelected: (id) {
        setState(() => _selectedId = id);
        _setResult('弹出 Selected：$id');
      },
      onClose: () => _setResult('弹出 Selected · 关闭'),
    );
  }

  Future<void> _openMulti() {
    return showMSXPopupFilter(
      context,
      title: 'Title',
      type: MSXPopupFilterType.multiSelect,
      selectedIds: _multiIds,
      items: _options(),
      onSelectedIdsChanged: (ids) {
        setState(() => _multiIds = ids);
        _setResult('弹出 Multi：${ids.join(',')}');
      },
      onClose: () => _setResult('弹出 Multi · 关闭'),
    );
  }

  Future<void> _openSwitch() {
    return showMSXPopupFilter(
      context,
      title: 'Title',
      type: MSXPopupFilterType.filterSwitch,
      items: _switchItems(),
      onClose: () => _setResult('弹出 Switch · 关闭'),
    );
  }

  Future<void> _openSelector() {
    return showMSXPopupFilter(
      context,
      title: 'Title',
      type: MSXPopupFilterType.selector,
      selectedId: _selectorId,
      selectorGroups: _selectorGroups(),
      onSelected: (id) {
        setState(() => _selectorId = id);
        _setResult('弹出 Selector：$id');
      },
      onClose: () => _setResult('弹出 Selector · 关闭'),
    );
  }
}

class _PopupFilterCoinAvatar extends StatelessWidget {
  const _PopupFilterCoinAvatar();

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: Image.asset(
        'assets/images/crypto/asset_btc.png',
        width: MSXPopupFilter.avatarSize,
        height: MSXPopupFilter.avatarSize,
        fit: BoxFit.cover,
      ),
    );
  }
}

class _PopupFilterFlagAvatar extends StatelessWidget {
  const _PopupFilterFlagAvatar({required this.colors});

  final MSXColors colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: MSXPopupFilter.avatarSize,
      height: MSXPopupFilter.avatarSize,
      decoration: BoxDecoration(
        color: colors.bgFirst,
        shape: BoxShape.circle,
        border: Border.all(
          color: colors.borderSubtle,
          width: MSXUIConstants.px_1,
        ),
      ),
      alignment: Alignment.center,
      child: Text('AU', style: colors.textFirst.s10W500),
    );
  }
}

// ============================================================
// Reminder 说明提示
// ============================================================

/// Reminder 分类页：按设计稿展示 Style / Boolean / ItemIcon
class _ReminderPage extends StatefulWidget {
  const _ReminderPage();

  @override
  State<_ReminderPage> createState() => _ReminderPageState();
}

class _ReminderPageState extends State<_ReminderPage> {
  String _lastResult = '尚未操作';
  bool _dropdownActive = false;

  void _setResult(String text) {
    if (!mounted) return;
    setState(() => _lastResult = text);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return _DemoScaffold(
      title: 'Reminder 说明提示',
      children: [
        Text('最近操作：$_lastResult', style: colors.textSecond.s12W400),
        _label(context, 'Style'),
        for (final style in MSXReminderStyle.values)
          _previewCard(
            context,
            title: style.name[0].toUpperCase() + style.name.substring(1),
            child: MSXReminder(
              style: style,
              onClose: () => _setResult('${style.name} · 关闭'),
            ),
          ),
        // Boolean 对照：标题、右侧图标、More 按钮
        _label(context, 'Boolean properties'),
        _previewCard(
          context,
          title: 'Title = False',
          child: const MSXReminder(),
        ),
        _previewCard(
          context,
          title: 'Title = True',
          child: const MSXReminder(showTitle: true),
        ),
        _previewCard(
          context,
          title: 'Prefix Icon = False',
          child: const MSXReminder(itemIcon: MSXReminderItemIcon.none),
        ),
        _previewCard(
          context,
          title: 'Prefix Icon = True',
          child: const MSXReminder(),
        ),
        _previewCard(
          context,
          title: 'Button = False',
          child: const MSXReminder(),
        ),
        _previewCard(
          context,
          title: 'Button = True',
          child: MSXReminder(
            showButton: true,
            onButton: () => _setResult('More'),
            onClose: () => _setResult('Button · 关闭'),
          ),
        ),
        _previewCard(
          context,
          title: 'Title + Button',
          child: MSXReminder(
            showTitle: true,
            showButton: true,
            title: 'Title',
            onButton: () => _setResult('Title+Button · More'),
            onClose: () => _setResult('Title+Button · 关闭'),
          ),
        ),
        // ItemIcon：Close 与 Dropdown，Active 切换箭头方向
        _label(context, 'ItemIcon'),
        _previewCard(
          context,
          title: 'Type = Close',
          child: MSXReminder(
            onClose: () => _setResult('Close'),
          ),
        ),
        _previewCard(
          context,
          title:
              'Type = Dropdown · Active=${_dropdownActive ? 'True' : 'False'}',
          child: MSXReminder(
            itemIcon: MSXReminderItemIcon.dropdown,
            dropdownActive: _dropdownActive,
            message: _dropdownActive
                ? 'This is a reminder message. Expanded content stays in the business layer.'
                : 'This is a reminder message.',
            onDropdownChanged: (active) {
              setState(() => _dropdownActive = active);
              _setResult('Dropdown · Active=$active');
            },
          ),
        ),
        _label(context, '极端文案'),
        _previewCard(
          context,
          title: '长标题换行',
          child: const MSXReminder(
            showTitle: true,
            title:
                'This is an extremely long reminder title that should wrap instead of being truncated.',
          ),
        ),
        _previewCard(
          context,
          title: '长正文换行',
          child: const MSXReminder(
            showTitle: true,
            title: 'Title',
            message:
                'This is an extremely long reminder message that should grow with the content and keep wrapping.',
          ),
        ),
      ],
    );
  }

  Widget _previewCard(
    BuildContext context, {
    required String title,
    required Widget child,
  }) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(title, style: colors.textThird.s12W400),
          ),
          child,
        ],
      ),
    );
  }
}

// ============================================================
// Result 结果页
// ============================================================

/// Result 分类页：按设计稿展示 State / Type / Boolean
class _ResultPage extends StatefulWidget {
  const _ResultPage();

  @override
  State<_ResultPage> createState() => _ResultPageState();
}

class _ResultPageState extends State<_ResultPage> {
  String _lastResult = '尚未操作';

  void _setResult(String text) {
    if (!mounted) return;
    setState(() => _lastResult = text);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return _DemoScaffold(
      title: 'Result 结果页',
      children: [
        Text('最近操作：$_lastResult', style: colors.textSecond.s12W400),
        _label(context, '弹出预览'),
        _sheetButton(context, 'Page · Success', () => _openPage()),
        _sheetButton(
          context,
          'Page · Failed',
          () => _openPage(status: MSXResultStatus.failed),
        ),
        _sheetButton(
          context,
          'Page · Ongoing',
          () => _openPage(status: MSXResultStatus.ongoing),
        ),
        _sheetButton(context, 'Popup · Success', () => _openPopup()),
        _sheetButton(
          context,
          'Popup · Failed',
          () => _openPopup(status: MSXResultStatus.failed),
        ),
        _label(context, 'State'),
        for (final status in MSXResultStatus.values)
          _previewCard(
            context,
            title: status.name[0].toUpperCase() + status.name.substring(1),
            child: MSXResult(status: status),
          ),
        _label(context, 'Type'),
        _previewCard(
          context,
          title: 'Page',
          child: const MSXResult(),
        ),
        _previewCard(
          context,
          title: 'Popup',
          child: const MSXResult(type: MSXResultType.popup),
        ),
        _label(context, 'Boolean properties'),
        _previewCard(
          context,
          title: 'Title = False',
          child: const MSXResult(showTitle: false),
        ),
        _previewCard(
          context,
          title: 'Subtitle = False',
          child: const MSXResult(showSubtitle: false),
        ),
        _label(context, '极端文案'),
        _previewCard(
          context,
          title: '长标题换行',
          child: const MSXResult(
            title:
                'This is an extremely long result title that should wrap instead of being truncated.',
            showSubtitle: false,
          ),
        ),
        _previewCard(
          context,
          title: '长描述换行',
          child: const MSXResult(
            subtitle:
                'This is an extremely long result description that should grow with the content and keep wrapping across multiple lines.',
          ),
        ),
      ],
    );
  }

  Widget _previewCard(
    BuildContext context, {
    required String title,
    required Widget child,
  }) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(title, style: colors.textThird.s12W400),
          ),
          child,
        ],
      ),
    );
  }

  Widget _sheetButton(BuildContext context, String title, VoidCallback onTap) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: colors.borderSubtle),
          ),
          child: Text(title, style: colors.textFirst.s14W400),
        ),
      ),
    );
  }

  /// 整页结果：导航栏下方 80，底部 40 主按钮
  void _openPage({MSXResultStatus status = MSXResultStatus.success}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (pageContext) {
          final colors = pageContext.cvColors();
          return Scaffold(
            backgroundColor: colors.bgFirst,
            appBar: const MSXJCAppBar(title: 'Title'),
            body: Column(
              children: [
                const SizedBox(height: MSXUIConstants.px_80),
                MSXResult(status: status),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                  child: MSXGeneralButton(
                    label: 'Button',
                    size: MSXGeneralButtonSize.s40,
                    expanded: true,
                    onTap: () {
                      Navigator.of(pageContext).pop();
                      _setResult('Page · ${status.name} · Button');
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _openPopup({MSXResultStatus status = MSXResultStatus.success}) {
    showMSXModal(
      context,
      title: 'Title',
      confirmText: 'Button',
      child: MSXResult(
        type: MSXResultType.popup,
        status: status,
      ),
      onConfirm: () => _setResult('Popup · ${status.name} · Button'),
      onClose: () => _setResult('Popup · ${status.name} · 关闭'),
    );
  }
}

// ============================================================
// ShareModal 分享弹窗
// ============================================================

/// ShareModal 分类页：按设计稿展示 Type / 登录态 / Multiline
class _ShareModalPage extends StatefulWidget {
  const _ShareModalPage();

  @override
  State<_ShareModalPage> createState() => _ShareModalPageState();
}

class _ShareModalPageState extends State<_ShareModalPage> {
  String _lastResult = '尚未操作';

  void _setResult(String text) {
    if (!mounted) return;
    setState(() => _lastResult = text);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return _DemoScaffold(
      title: 'ShareModal 分享弹窗',
      children: [
        Text('最近操作：$_lastResult', style: colors.textSecond.s12W400),
        _label(context, '弹出预览'),
        _sheetButton(
          context,
          '3:4 · Logged In',
          () => _open(),
        ),
        _sheetButton(
          context,
          '3:4 · Logged Out',
          () => _open(loginState: MSXShareLoginState.loggedOut),
        ),
        _sheetButton(
          context,
          '分享占位 · Logged In',
          () => _open(type: MSXShareModalType.slot),
        ),
        _sheetButton(
          context,
          '分享占位 · Multiline',
          () => _open(type: MSXShareModalType.slot, multiline: true),
        ),
        _label(context, 'Type'),
        _previewCard(
          context,
          title: 'Type = 3：4占位',
          child: const MSXShareModal(),
        ),
        _previewCard(
          context,
          title: 'Type = 分享占位',
          child: const MSXShareModal(type: MSXShareModalType.slot),
        ),
        _label(context, 'Share/footer Type'),
        _previewCard(
          context,
          title: 'Logged In',
          child: const MSXShareModal(),
        ),
        _previewCard(
          context,
          title: 'Logged Out',
          child: const MSXShareModal(loginState: MSXShareLoginState.loggedOut),
        ),
        _label(context, 'Multiline'),
        _previewCard(
          context,
          title: 'Logged In · Multiline=True',
          child: const MSXShareModal(
            multiline: true,
            rewardSuffix:
                ' reward Sign up and win up Sign up and win up Sign up and win up',
          ),
        ),
        _previewCard(
          context,
          title: 'Logged Out · Multiline=True',
          child: const MSXShareModal(
            loginState: MSXShareLoginState.loggedOut,
            multiline: true,
            rewardSuffix:
                ' reward! Sign up and win up Sign up and win up Sign up and win up',
          ),
        ),
        _label(context, '插槽内容'),
        _previewCard(
          context,
          title: '分享占位 + child',
          child: MSXShareModal(
            type: MSXShareModalType.slot,
            child: ColoredBox(
              color: colors.mainA10,
              child: Center(
                child: Text('Slot', style: colors.main.s14W600),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _previewCard(
    BuildContext context, {
    required String title,
    required Widget child,
  }) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(title, style: colors.textThird.s12W400),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: child,
          ),
        ],
      ),
    );
  }

  Widget _sheetButton(BuildContext context, String title, VoidCallback onTap) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: colors.borderSubtle),
          ),
          child: Text(title, style: colors.textFirst.s14W400),
        ),
      ),
    );
  }

  void _open({
    MSXShareModalType type = MSXShareModalType.image,
    MSXShareLoginState loginState = MSXShareLoginState.loggedIn,
    bool multiline = false,
  }) {
    showMSXShareModal(
      context,
      type: type,
      loginState: loginState,
      multiline: multiline,
      onClose: () => _setResult(
        '${type.name} · ${loginState.name}${multiline ? ' · Multiline' : ''} · 关闭',
      ),
    );
  }
}

// ============================================================
// Steps 步骤条
// ============================================================

/// Steps 分类页：按设计稿展示 Type / Status / 水平条
class _StepsPage extends StatelessWidget {
  const _StepsPage();

  @override
  Widget build(BuildContext context) {
    return _DemoScaffold(
      title: 'Steps 步骤条',
      children: [
        _label(context, 'Default · Status'),
        for (final status in MSXStepsStatus.values)
          _preview(
            context,
            'Type=Default · Status=${_statusLabel(status)}',
            MSXSteps(
              items: [MSXStepItem(status: status)],
            ),
          ),
        _label(context, 'Dot · Status'),
        for (final status in MSXStepsStatus.values)
          _preview(
            context,
            'Type=Dot · Status=${_statusLabel(status)}',
            MSXSteps(
              type: MSXStepsType.dot,
              items: [MSXStepItem(status: status)],
            ),
          ),
        _label(context, 'Steps horizontal'),
        _preview(
          context,
          'Status=Active',
          const MSXSteps(
            type: MSXStepsType.horizontal,
            currentStep: 0,
          ),
        ),
        _preview(
          context,
          'Status=Inactive',
          const MSXSteps(
            type: MSXStepsType.horizontal,
            currentStep: -1,
          ),
        ),
        _preview(
          context,
          'Current=2 / 5',
          const MSXSteps(
            type: MSXStepsType.horizontal,
            currentStep: 2,
          ),
        ),
        _label(context, '编排规则'),
        _preview(
          context,
          'Default · Success → Process → Wait',
          const MSXSteps(
            items: [
              MSXStepItem(status: MSXStepsStatus.success),
              MSXStepItem(status: MSXStepsStatus.process),
              MSXStepItem(status: MSXStepsStatus.wait),
            ],
          ),
        ),
        _preview(
          context,
          'Dot · Success → Process → Wait',
          const MSXSteps(
            type: MSXStepsType.dot,
            items: [
              MSXStepItem(status: MSXStepsStatus.success),
              MSXStepItem(status: MSXStepsStatus.process),
              MSXStepItem(status: MSXStepsStatus.wait),
            ],
          ),
        ),
        _label(context, 'Boolean properties'),
        _preview(
          context,
          'Line = False',
          const MSXSteps(
            items: [
              MSXStepItem(
                status: MSXStepsStatus.process,
                showLine: false,
              ),
            ],
          ),
        ),
        _preview(
          context,
          'Description = False',
          const MSXSteps(
            showDescription: false,
            items: [
              MSXStepItem(status: MSXStepsStatus.process),
            ],
          ),
        ),
        _label(context, '极端文案'),
        _preview(
          context,
          '长标题换行',
          const MSXSteps(
            items: [
              MSXStepItem(
                status: MSXStepsStatus.process,
                title:
                    'This is an extremely long steps title that should wrap instead of being truncated.',
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _statusLabel(MSXStepsStatus status) {
    switch (status) {
      case MSXStepsStatus.success:
        return 'Success';
      case MSXStepsStatus.process:
        return 'Process';
      case MSXStepsStatus.wait:
        return 'Wait';
      case MSXStepsStatus.error:
        return 'Error';
    }
  }

  Widget _preview(BuildContext context, String title, Widget child) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(title, style: colors.textThird.s12W400),
          ),
          child,
        ],
      ),
    );
  }
}

// ============================================================
// Toast 轻提示
// ============================================================

/// Toast 分类页：按设计稿展示 Status / 弹出 / 长文案
class _ToastPage extends StatefulWidget {
  const _ToastPage();

  @override
  State<_ToastPage> createState() => _ToastPageState();
}

class _ToastPageState extends State<_ToastPage> {
  String _lastResult = '尚未操作';

  void _setResult(String text) {
    if (!mounted) return;
    setState(() => _lastResult = text);
  }

  @override
  void dispose() {
    hideMSXToast();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return _DemoScaffold(
      title: 'Toast 轻提示',
      children: [
        Text('最近操作：$_lastResult', style: colors.textSecond.s12W400),
        _label(context, '弹出预览'),
        for (final status in MSXToastStatus.values)
          _sheetButton(
            context,
            _statusLabel(status),
            () => _open(status),
          ),
        _sheetButton(
          context,
          '长文案换行',
          () => _open(
            MSXToastStatus.warning,
            message:
                'This is an extremely long toast message that should wrap within 60% of the screen width.',
          ),
        ),
        _label(context, 'Status'),
        for (final status in MSXToastStatus.values)
          _previewCard(
            context,
            title: _statusLabel(status),
            child: MSXToast(status: status),
          ),
        _label(context, '极限文案'),
        _previewCard(
          context,
          title: '长文案换行 · 最大屏宽 60%',
          child: const MSXToast(
            status: MSXToastStatus.success,
            message:
                'This is an extremely long toast message that should wrap within 60% of the screen width.',
          ),
        ),
        _previewCard(
          context,
          title: '中文内容',
          child: const MSXToast(
            status: MSXToastStatus.info,
            message: '这是一条信息提示',
          ),
        ),
      ],
    );
  }

  String _statusLabel(MSXToastStatus status) {
    switch (status) {
      case MSXToastStatus.info:
        return 'Info';
      case MSXToastStatus.success:
        return 'Success';
      case MSXToastStatus.warning:
        return 'Warning';
      case MSXToastStatus.error:
        return 'Error';
    }
  }

  Widget _previewCard(
    BuildContext context, {
    required String title,
    required Widget child,
  }) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(title, style: colors.textThird.s12W400),
          ),
          child,
        ],
      ),
    );
  }

  Widget _sheetButton(BuildContext context, String title, VoidCallback onTap) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: colors.borderSubtle),
          ),
          child: Text(title, style: colors.textFirst.s14W400),
        ),
      ),
    );
  }

  void _open(MSXToastStatus status, {String? message}) {
    showMSXToast(
      context,
      status: status,
      message: message,
    );
    _setResult(_statusLabel(status));
  }
}

// ============================================================
// Tooltips 文字气泡
// ============================================================

/// Tooltips 分类页：按设计稿展示 Type / Position / Plus，以及长按复制流程
class _TooltipPage extends StatefulWidget {
  const _TooltipPage();

  @override
  State<_TooltipPage> createState() => _TooltipPageState();
}

class _TooltipPageState extends State<_TooltipPage> {
  final GlobalKey _popupAnchorKey = GlobalKey();
  final GlobalKey _longPressKey = GlobalKey();
  String _lastResult = '尚未操作';

  void _setResult(String text) {
    if (!mounted) return;
    setState(() => _lastResult = text);
  }

  @override
  void dispose() {
    hideMSXTooltip();
    hideMSXToast();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    // 展示区：弹出预览、长按复制流程，以及 Type / Position / Plus 静态样例
    return _DemoScaffold(
      title: 'Tooltips 文字气泡',
      children: [
        Text('最近操作：$_lastResult', style: colors.textSecond.s12W400),
        _label(context, '弹出预览'),
        _sheetButton(context, 'Default · Top', () => _open()),
        _sheetButton(
          context,
          'Close',
          () => _open(type: MSXTooltipType.close),
        ),
        _sheetButton(
          context,
          'Copy',
          () => _open(type: MSXTooltipType.copy),
        ),
        _sheetButton(
          context,
          'Multi Icon',
          () => _open(
            type: MSXTooltipType.multiIcon,
            actions: _multiActions(),
          ),
        ),
        _sheetButton(
          context,
          'Only Icon',
          () => _open(
            type: MSXTooltipType.onlyIcon,
            actions: _onlyActions(),
          ),
        ),
        _sheetButton(
          context,
          'Plus=True',
          () => _open(plus: true),
        ),
        Center(
          child: Text(
            '预览锚点',
            key: _popupAnchorKey,
            style: colors.textThird.s12W400,
          ),
        ),
        _label(context, '长按文本'),
        _longPressDemo(context),
        _label(context, '类型'),
        _preview(
          context,
          'Default',
          const MSXTooltip(),
        ),
        _preview(
          context,
          'Close',
          MSXTooltip(
            type: MSXTooltipType.close,
            onClose: () => _setResult('关闭'),
          ),
        ),
        _preview(
          context,
          'Copy',
          MSXTooltip(
            type: MSXTooltipType.copy,
            onCopy: () => _setResult('复制'),
          ),
        ),
        _preview(
          context,
          'Multi Icon',
          MSXTooltip(
            type: MSXTooltipType.multiIcon,
            actions: _multiActions(),
          ),
        ),
        _preview(
          context,
          'Only Icon',
          MSXTooltip(
            type: MSXTooltipType.onlyIcon,
            actions: _onlyActions(),
          ),
        ),
        _label(context, '位置'),
        for (final position in MSXTooltipPosition.values)
          _preview(
            context,
            _positionLabel(position),
            MSXTooltip(position: position),
          ),
        _label(context, '尺寸'),
        _preview(
          context,
          'Plus=False',
          const MSXTooltip(),
        ),
        _preview(
          context,
          'Plus=True',
          const MSXTooltip(plus: true),
        ),
        _preview(
          context,
          '中文内容',
          const MSXTooltip(message: '这是一条文字气泡'),
        ),
      ],
    );
  }

  Widget _longPressDemo(BuildContext context) {
    final colors = context.cvColors();
    return GestureDetector(
      key: _longPressKey,
      onLongPress: _showLongPressTooltip,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: colors.borderSubtle),
        ),
        child: Text(
          '长按文本，弹出多功能气泡',
          textAlign: TextAlign.center,
          style: colors.textFirst.s14W400,
        ),
      ),
    );
  }

  Widget _preview(BuildContext context, String title, Widget child) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(title, style: colors.textThird.s12W400),
          ),
          child,
        ],
      ),
    );
  }

  Widget _sheetButton(BuildContext context, String title, VoidCallback onTap) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: colors.borderSubtle),
          ),
          child: Text(title, style: colors.textFirst.s14W400),
        ),
      ),
    );
  }

  List<MSXTooltipAction> _multiActions() {
    return [
      for (var i = 0; i < 5; i++)
        MSXTooltipAction(
          icon: MSXTooltip.copyIcon,
          label: 'Copy',
          onTap: () => _copySuccess(),
        ),
    ];
  }

  List<MSXTooltipAction> _onlyActions() {
    return [
      MSXTooltipAction(
        icon: MSXTooltip.favoriteIcon,
        onTap: () => _setResult('收藏'),
      ),
      MSXTooltipAction(
        icon: MSXTooltip.arrowLineUpIcon,
        onTap: () => _setResult('置顶'),
      ),
      MSXTooltipAction(
        icon: MSXTooltip.shareIcon,
        onTap: () => _setResult('分享'),
      ),
    ];
  }

  String _positionLabel(MSXTooltipPosition position) {
    switch (position) {
      case MSXTooltipPosition.top:
        return 'Top';
      case MSXTooltipPosition.topLeft:
        return 'TopLeft';
      case MSXTooltipPosition.topRight:
        return 'TopRight';
      case MSXTooltipPosition.bottom:
        return 'Bottom';
      case MSXTooltipPosition.bottomLeft:
        return 'BottomLeft';
      case MSXTooltipPosition.bottomRight:
        return 'BottomRight';
      case MSXTooltipPosition.left:
        return 'Left';
      case MSXTooltipPosition.right:
        return 'Right';
    }
  }

  void _open({
    MSXTooltipPosition position = MSXTooltipPosition.top,
    MSXTooltipType type = MSXTooltipType.text,
    bool plus = false,
    List<MSXTooltipAction> actions = const [],
  }) {
    showMSXTooltip(
      context,
      position: position,
      type: type,
      plus: plus,
      actions: actions,
      anchorKey: _popupAnchorKey,
      onClose: () => _setResult('关闭'),
      onCopy: () => _copySuccess(),
    );
    _setResult(_positionLabel(position));
  }

  void _showLongPressTooltip() {
    showMSXTooltip(
      context,
      anchorKey: _longPressKey,
      type: MSXTooltipType.multiIcon,
      actions: _multiActions(),
    );
    _setResult('长按文本');
  }

  void _copySuccess() {
    showMSXToast(
      context,
      status: MSXToastStatus.success,
      message: 'This is a success toast',
      duration: const Duration(milliseconds: 3500),
    );
    _setResult('复制成功');
  }
}

// ============================================================
// UserGuide 新手引导
// ============================================================

/// UserGuide 分类页：按设计稿展示 Position / Item / Step Status
class _UserGuidePage extends StatefulWidget {
  const _UserGuidePage();

  @override
  State<_UserGuidePage> createState() => _UserGuidePageState();
}

class _UserGuidePageState extends State<_UserGuidePage> {
  final GlobalKey _popupAnchorKey = GlobalKey();
  String _lastResult = '尚未操作';

  void _setResult(String text) {
    if (!mounted) return;
    setState(() => _lastResult = text);
  }

  @override
  void dispose() {
    hideMSXUserGuide();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    // 展示区：弹出预览、页内步骤，以及 Position / Item / Controls 静态样例
    return _DemoScaffold(
      title: 'UserGuide 新手引导',
      children: [
        Text('最近操作：$_lastResult', style: colors.textSecond.s12W400),
        _label(context, '弹出预览'),
        _sheetButton(context, 'Default · Top', () => _open()),
        _sheetButton(
          context,
          'Bottom',
          () => _open(position: MSXUserGuidePosition.bottom),
        ),
        _sheetButton(
          context,
          'Left',
          () => _open(position: MSXUserGuidePosition.left),
        ),
        _sheetButton(
          context,
          'Right',
          () => _open(position: MSXUserGuidePosition.right),
        ),
        _sheetButton(
          context,
          'Close=True',
          () => _open(showClose: true),
        ),
        _sheetButton(
          context,
          'Page arrow',
          () => _open(controls: MSXUserGuideControls.pageArrow),
        ),
        _sheetButton(
          context,
          'Last page · Done',
          () => _open(currentPage: 3),
        ),
        Center(
          child: Text(
            '预览锚点',
            key: _popupAnchorKey,
            style: colors.textThird.s12W400,
          ),
        ),
        _label(context, '页内步骤'),
        _preview(
          context,
          'Button · 可翻页',
          _LiveUserGuide(
            showClose: true,
            onAction: _setResult,
          ),
        ),
        _preview(
          context,
          'Page arrow · 可翻页',
          _LiveUserGuide(
            showClose: true,
            controls: MSXUserGuideControls.pageArrow,
            onAction: _setResult,
          ),
        ),
        _label(context, '默认样式'),
        _preview(context, 'Top · Default', const MSXUserGuide()),
        _label(context, 'Position'),
        for (final position in MSXUserGuidePosition.values)
          _preview(
            context,
            _positionLabel(position),
            MSXUserGuide(position: position),
          ),
        _label(context, 'Item Content'),
        _preview(
          context,
          'Title + Description',
          const MSXUserGuide(
            showClose: true,
            controls: MSXUserGuideControls.none,
          ),
        ),
        _preview(
          context,
          'Only Title',
          const MSXUserGuide(
            content: MSXUserGuideContent.onlyTitle,
            showClose: true,
            controls: MSXUserGuideControls.none,
          ),
        ),
        _preview(
          context,
          'Body',
          const MSXUserGuide(
            content: MSXUserGuideContent.body,
            showClose: true,
            controls: MSXUserGuideControls.none,
          ),
        ),
        _label(context, 'Item · Button'),
        _preview(
          context,
          'Title · Button=True',
          const MSXUserGuide(showClose: true),
        ),
        _preview(
          context,
          'Only Title · Button=True',
          const MSXUserGuide(
            content: MSXUserGuideContent.onlyTitle,
            showClose: true,
          ),
        ),
        _preview(
          context,
          'Body · Button=True',
          const MSXUserGuide(
            content: MSXUserGuideContent.body,
            showClose: true,
          ),
        ),
        _label(context, 'Item · Page arrow'),
        _preview(
          context,
          'Title · Page arrow=True',
          _LiveUserGuide(
            showClose: true,
            controls: MSXUserGuideControls.pageArrow,
            onAction: _setResult,
          ),
        ),
        _preview(
          context,
          'Only Title · Page arrow=True',
          _LiveUserGuide(
            content: MSXUserGuideContent.onlyTitle,
            showClose: true,
            controls: MSXUserGuideControls.pageArrow,
            onAction: _setResult,
          ),
        ),
        _preview(
          context,
          'Body · Page arrow=True',
          _LiveUserGuide(
            content: MSXUserGuideContent.body,
            showClose: true,
            controls: MSXUserGuideControls.pageArrow,
            onAction: _setResult,
          ),
        ),
        _label(context, 'Step Status'),
        _preview(
          context,
          'Button · First page',
          const MSXUserGuide(currentPage: 1),
        ),
        _preview(
          context,
          'Button · Middle page',
          const MSXUserGuide(currentPage: 2),
        ),
        _preview(
          context,
          'Button · Last page',
          const MSXUserGuide(currentPage: 3),
        ),
        _preview(
          context,
          'Page arrow · First page',
          const MSXUserGuide(
            controls: MSXUserGuideControls.pageArrow,
            currentPage: 1,
          ),
        ),
        _preview(
          context,
          'Page arrow · Middle page',
          const MSXUserGuide(
            controls: MSXUserGuideControls.pageArrow,
            currentPage: 2,
          ),
        ),
        _preview(
          context,
          'Page arrow · Last page',
          const MSXUserGuide(
            controls: MSXUserGuideControls.pageArrow,
            currentPage: 3,
          ),
        ),
        _preview(
          context,
          '中文内容',
          const MSXUserGuide(
            title: '新手引导',
            description: '这是一条新手引导说明，用于介绍当前功能。',
            skipText: '跳过',
            nextText: '下一步',
          ),
        ),
      ],
    );
  }

  Widget _preview(BuildContext context, String title, Widget child) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(title, style: colors.textThird.s12W400),
          ),
          child,
        ],
      ),
    );
  }

  Widget _sheetButton(BuildContext context, String title, VoidCallback onTap) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: colors.borderSubtle),
          ),
          child: Text(title, style: colors.textFirst.s14W400),
        ),
      ),
    );
  }

  String _positionLabel(MSXUserGuidePosition position) {
    switch (position) {
      case MSXUserGuidePosition.top:
        return 'Top';
      case MSXUserGuidePosition.topLeft:
        return 'TopLeft';
      case MSXUserGuidePosition.topRight:
        return 'TopRight';
      case MSXUserGuidePosition.bottom:
        return 'Bottom';
      case MSXUserGuidePosition.bottomLeft:
        return 'BottomLeft';
      case MSXUserGuidePosition.bottomRight:
        return 'BottomRight';
      case MSXUserGuidePosition.left:
        return 'Left';
      case MSXUserGuidePosition.leftTop:
        return 'LeftTop';
      case MSXUserGuidePosition.leftBottom:
        return 'LeftBottom';
      case MSXUserGuidePosition.right:
        return 'Right';
      case MSXUserGuidePosition.rightTop:
        return 'RightTop';
      case MSXUserGuidePosition.rightBottom:
        return 'RightBottom';
    }
  }

  void _open({
    MSXUserGuidePosition position = MSXUserGuidePosition.top,
    bool showClose = false,
    MSXUserGuideControls controls = MSXUserGuideControls.button,
    int currentPage = 1,
  }) {
    showMSXUserGuide(
      context,
      position: position,
      showClose: showClose,
      controls: controls,
      currentPage: currentPage,
      anchorKey: _popupAnchorKey,
      onClose: () => _setResult('关闭'),
      onSkip: () => _setResult('Skip'),
      onNext: () => _setResult('Next'),
      onPrevious: () => _setResult('Previous'),
      onDone: () => _setResult('Done'),
    );
    _setResult(_positionLabel(position));
  }
}

/// 展示页内可翻页的 UserGuide，Next / 箭头会更新当前页
class _LiveUserGuide extends StatefulWidget {
  const _LiveUserGuide({
    this.content = MSXUserGuideContent.title,
    this.showClose = false,
    this.controls = MSXUserGuideControls.button,
    this.onAction,
  });

  final MSXUserGuideContent content;
  final bool showClose;
  final MSXUserGuideControls controls;
  final ValueChanged<String>? onAction;

  @override
  State<_LiveUserGuide> createState() => _LiveUserGuideState();
}

class _LiveUserGuideState extends State<_LiveUserGuide> {
  static const _total = 3;
  int _page = 1;

  void _setPage(int page, String action) {
    setState(() => _page = page);
    widget.onAction?.call('$action · $_page / $_total');
  }

  @override
  Widget build(BuildContext context) {
    return MSXUserGuide(
      content: widget.content,
      showClose: widget.showClose,
      controls: widget.controls,
      currentPage: _page,
      totalPages: _total,
      onClose: () => _setPage(1, '关闭'),
      onSkip: () => _setPage(1, 'Skip'),
      onNext: () {
        if (_page < _total) {
          _setPage(_page + 1, 'Next');
        }
      },
      onPrevious: () {
        if (_page > 1) {
          _setPage(_page - 1, 'Previous');
        }
      },
      onDone: () => _setPage(1, 'Done'),
    );
  }
}

// ============================================================
// AppBar 导航栏
// ============================================================

/// AppBar 分类页：展示普通顶栏、带 Logo 顶栏、首页底栏
class _AppBarPage extends StatefulWidget {
  const _AppBarPage();

  @override
  State<_AppBarPage> createState() => _AppBarPageState();
}

class _AppBarPageState extends State<_AppBarPage> {
  String _lastResult = '尚未操作';
  int _bottomIndex = 0;
  int _twoTabIndex = 0;
  int _multiTabIndex = 0;

  void _setResult(String text) {
    if (!mounted) return;
    setState(() => _lastResult = text);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return _DemoScaffold(
      title: 'AppBar 导航栏',
      children: [
        Text('最近操作：$_lastResult', style: colors.textSecond.s12W400),
        _label(context, '整页预览'),
        _sheetButton(context, '默认顶栏', () => _openPage()),
        _sheetButton(
          context,
          '无返回 + 右侧操作',
          () => _openPage(showBack: false, showActions: true),
        ),
        _sheetButton(
          context,
          '文字返回',
          () => _openPage(backText: true),
        ),
        _sheetButton(
          context,
          '标题左对齐',
          () => _openPage(titleLeft: true),
        ),
        _sheetButton(
          context,
          '双 Tab + 双图标',
          () => _openPage(tabTitles: const ['现货', '合约'], showActions: true),
        ),
        _sheetButton(
          context,
          '多 Tab + 双图标',
          () => _openPage(
            tabTitles: _multiTabTitles,
            showActions: true,
          ),
        ),
        _sheetButton(context, '首页顶部导航栏', _openHomeTopBar),
        _label(context, 'MSXJCAppBar'),
        _previewBar(
          context,
          '双 Tab + 右侧双图标',
          MSXJCAppBar(
            spaceBar: false,
            titleLeft: true,
            titleWidgetCenter: true,
            onWillPop: _blockPop,
            titleWidget: _AppBarTitleTabs(
              titles: const ['现货', '合约'],
              selected: _twoTabIndex,
              onSelect: (index) {
                setState(() => _twoTabIndex = index);
                _setResult('双 Tab · ${['现货', '合约'][index]}');
              },
            ),
            actions: _twoActionIcons(context),
          ),
        ),
        _previewBar(
          context,
          '多 Tab + 右侧双图标',
          MSXJCAppBar(
            spaceBar: false,
            titleLeft: true,
            onWillPop: _blockPop,
            titleWidget: _AppBarTitleTabs(
              titles: _multiTabTitles,
              selected: _multiTabIndex,
              scrollable: true,
              onSelect: (index) {
                setState(() => _multiTabIndex = index);
                _setResult('多 Tab · ${_multiTabTitles[index]}');
              },
            ),
            actions: _twoActionIcons(context),
          ),
        ),
        _previewBar(
          context,
          '默认 · 标题 + 返回',
          const MSXJCAppBar(
            title: '页面标题',
            spaceBar: false,
            onWillPop: _blockPop,
          ),
        ),
        _previewBar(
          context,
          '无返回',
          const MSXJCAppBar(
            title: '页面标题',
            backIconShow: false,
            spaceBar: false,
          ),
        ),
        _previewBar(
          context,
          '文字返回',
          const MSXJCAppBar(
            title: '页面标题',
            isBackText: true,
            spaceBar: false,
            onWillPop: _blockPop,
          ),
        ),
        _previewBar(
          context,
          '右侧双图标',
          MSXJCAppBar(
            title: '页面标题',
            spaceBar: false,
            onWillPop: _blockPop,
            actions: _twoActionIcons(context),
          ),
        ),
        _previewBar(
          context,
          '自定义标题 Widget',
          MSXJCAppBar(
            spaceBar: false,
            onWillPop: _blockPop,
            titleWidget: Text('自定义标题', style: colors.textFirst.s16W500),
          ),
        ),
        _label(context, 'MSXJCAppBarWithLogo'),
        _previewBar(
          context,
          'Logo + 标题',
          const MSXJCAppBarWithLogo(
            logoTitle: 'BTC/USDT',
            spaceBar: false,
            onWillPop: _blockPop,
          ),
        ),
        _label(context, '首页顶部导航 · MSXHomeNavigationBar'),
        _previewHomeTopBar(context),
        _label(
            context, '首页底部导航 · MSXHomeNavBarWidget · 暂时保持现状，确定第四个 tab 内容后修改'),
        _preview(
          context,
          '当前 Tab：${_tabLabels[_bottomIndex]}',
          MSXHomeNavBarWidget(
            tabs: _bottomTabs(),
            currentIndex: _bottomIndex,
            loginRequiredTabIndex: -1,
            onTap: (index) {
              setState(() => _bottomIndex = index);
              _setResult('底部导航 · ${_tabLabels[index]}');
            },
          ),
        ),
      ],
    );
  }

  static const _tabLabels = ['首页', '行情', '交易', '合约', '资产'];
  static const _multiTabTitles = [
    'tab1',
    'tab2',
    'tab3',
    'tab4',
    'tab5',
    'tab6',
    'tab7',
    'tab8',
    'tab9',
    'tab10',
  ];

  List<MSXNavItemData> _bottomTabs() {
    return const [
      MSXNavItemData(
        path: MsximageAsset.assetSvgMsxIconsNavTabHomeInactive,
        activePath: MsximageAsset.assetSvgMsxIconsNavTabHomeActive,
        label: '首页',
      ),
      MSXNavItemData(
        path: MsximageAsset.assetSvgMsxIconsNavTabMarketsInactive,
        activePath: MsximageAsset.assetSvgMsxIconsNavTabMarketsActive,
        label: '行情',
      ),
      MSXNavItemData(
        path: MsximageAsset.assetSvgMsxIconsNavTabTradeInactive,
        activePath: MsximageAsset.assetSvgMsxIconsNavTabTradeActive,
        label: '交易',
      ),
      MSXNavItemData(
        path: MsximageAsset.assetSvgMsxIconsNavTabFutureInactive,
        activePath: MsximageAsset.assetSvgMsxIconsNavTabFutureActive,
        label: '合约',
      ),
      MSXNavItemData(
        path: MsximageAsset.assetSvgMsxIconsNavTabAssetsInactive,
        activePath: MsximageAsset.assetSvgMsxIconsNavTabAssetsActive,
        label: '资产',
      ),
    ];
  }

  List<Widget> _twoActionIcons(BuildContext context) {
    final color = context.cvColors().textFirst;
    return [
      _actionIcon(
        context,
        asset: MsximageAsset.assetSvgMsxIconsIconSearch,
        color: color,
        label: '搜索',
      ),
      const SizedBox(width: 12),
      _actionIcon(
        context,
        asset: MsximageAsset.assetSvgMsxSpotHistoryIcon,
        color: color,
        label: '历史',
      ),
    ];
  }

  Widget _actionIcon(
    BuildContext context, {
    required String asset,
    required Color color,
    required String label,
  }) {
    return GestureDetector(
      onTap: () => _setResult(label),
      child: SvgPicture.asset(
        asset,
        width: 24,
        height: 24,
        colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
      ),
    );
  }

  /// 内嵌预览去掉状态栏占位，只展示头像、搜索框、通知和客服
  Widget _previewHomeTopBar(BuildContext context) {
    final bar = MSXHomeNavigationBar(
      currentModeType: MSXHomeModeSelectionType.exchange,
      onUser: () => _setResult('首页顶栏 · 头像'),
      onNotice: () => _setResult('首页顶栏 · 通知'),
    );
    return _preview(
      context,
      '头像 + 搜索 + 通知/客服',
      MediaQuery.removePadding(
        context: context,
        removeTop: true,
        child: SizedBox(
          height: bar.preferredSize.height,
          width: double.infinity,
          child: bar,
        ),
      ),
    );
  }

  Widget _previewBar(
    BuildContext context,
    String title,
    PreferredSizeWidget bar,
  ) {
    return _preview(
      context,
      title,
      SizedBox(
        height: bar.preferredSize.height,
        width: double.infinity,
        child: bar,
      ),
    );
  }

  Widget _preview(BuildContext context, String title, Widget child) {
    final colors = context.cvColors();
    // 内嵌预览：去掉状态栏占位，并加底部分割，方便对照多种顶栏形态
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(title, style: colors.textThird.s12W400),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(color: colors.borderSubtle),
              borderRadius: BorderRadius.circular(8),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: child,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sheetButton(BuildContext context, String title, VoidCallback onTap) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: colors.borderSubtle),
          ),
          child: Text(title, style: colors.textFirst.s14W400),
        ),
      ),
    );
  }

  void _openPage({
    bool showBack = true,
    bool showActions = false,
    bool backText = false,
    bool titleLeft = false,
    List<String>? tabTitles,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (pageContext) {
          return _AppBarPreviewPage(
            showBack: showBack,
            showActions: showActions,
            backText: backText,
            titleLeft: titleLeft,
            tabTitles: tabTitles,
          );
        },
      ),
    );
    _setResult('整页预览');
  }

  void _openHomeTopBar() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (pageContext) {
          final top = MediaQuery.paddingOf(pageContext).top;
          const bar = MSXHomeNavigationBar(
            currentModeType: MSXHomeModeSelectionType.exchange,
          );
          // 组件自身会叠状态栏占位，preferredSize 只有内容高度，这里补齐避免裁切
          return Scaffold(
            backgroundColor: pageContext.cvColors().bgFirst,
            appBar: PreferredSize(
              preferredSize: Size.fromHeight(top + bar.preferredSize.height),
              child: bar,
            ),
            body: Center(
              child: Text(
                '首页顶部导航栏整页预览',
                style: pageContext.cvColors().textSecond.s14W400,
              ),
            ),
          );
        },
      ),
    );
    _setResult('整页预览 · 首页顶栏');
  }
}

/// 整页预览：标题可为双 Tab / 多 Tab，右侧可放搜索和历史两个图标
class _AppBarPreviewPage extends StatefulWidget {
  const _AppBarPreviewPage({
    required this.showBack,
    required this.showActions,
    required this.backText,
    required this.titleLeft,
    this.tabTitles,
  });

  final bool showBack;
  final bool showActions;
  final bool backText;
  final bool titleLeft;
  final List<String>? tabTitles;

  @override
  State<_AppBarPreviewPage> createState() => _AppBarPreviewPageState();
}

class _AppBarPreviewPageState extends State<_AppBarPreviewPage> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final tabs = widget.tabTitles;
    return Scaffold(
      backgroundColor: colors.bgFirst,
      appBar: MSXJCAppBar(
        title: tabs == null ? '页面标题' : null,
        backIconShow: widget.showBack,
        isBackText: widget.backText,
        titleLeft: tabs != null || widget.titleLeft,
        titleWidgetCenter: tabs != null && tabs.length <= 2,
        titleWidget: tabs == null
            ? null
            : _AppBarTitleTabs(
                titles: tabs,
                selected: _tabIndex,
                scrollable: tabs.length > 2,
                onSelect: (index) => setState(() => _tabIndex = index),
              ),
        actions:
            widget.showActions ? _appBarTwoActionIcons(colors.textFirst) : null,
      ),
      body: Center(
        child: Text(
          tabs == null ? '这是整页预览，点返回可退出' : '当前 Tab：${tabs[_tabIndex]}',
          style: colors.textSecond.s14W400,
        ),
      ),
    );
  }
}

/// AppBar 标题 Tab：选中主色，未选中三级色
class _AppBarTitleTabs extends StatelessWidget {
  const _AppBarTitleTabs({
    required this.titles,
    required this.selected,
    required this.onSelect,
    this.scrollable = false,
  });

  final List<String> titles;
  final int selected;
  final ValueChanged<int> onSelect;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    // 多 Tab 标题超过顶栏宽度时横向滚动，避免与返回、右侧图标重叠
    final tabs = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < titles.length; i++) ...[
          if (i > 0) const SizedBox(width: 12),
          GestureDetector(
            onTap: () => onSelect(i),
            child: Text(
              titles[i],
              style:
                  (i == selected ? colors.textFirst : colors.textThird).s18W600,
            ),
          ),
        ],
      ],
    );
    if (!scrollable) {
      return tabs;
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: tabs,
    );
  }
}

List<Widget> _appBarTwoActionIcons(Color color) {
  return [
    SvgPicture.asset(
      MsximageAsset.assetSvgMsxIconsIconSearch,
      width: 24,
      height: 24,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    ),
    const SizedBox(width: 12),
    SvgPicture.asset(
      MsximageAsset.assetSvgMsxSpotHistoryIcon,
      width: 24,
      height: 24,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    ),
  ];
}

bool _blockPop() => false;

// ============================================================
// Tabs 标签栏
// ============================================================

/// Tabs 分类页：按设计稿展示 Font Size / Line / Variable / Suffix
class _TabsPage extends StatefulWidget {
  const _TabsPage();

  @override
  State<_TabsPage> createState() => _TabsPageState();
}

class _TabsPageState extends State<_TabsPage> {
  String _lastResult = '尚未操作';
  int _webIndex = 0;
  int _navbarIndex = 0;
  int _underlineIndex = 0;
  int _text14Index = 0;
  int _capsuleIndex = 0;
  int _lineIndex = 0;
  int _variableIndex = 0;
  int _suffixOneIndex = 0;
  int _suffixTwoIndex = 0;
  int _suffixMoreIndex = 0;
  int _level24Index = 0;
  int _level16Index = 0;
  int _level12Index = 0;

  void _setResult(String text) {
    if (!mounted) return;
    setState(() => _lastResult = text);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return _DemoScaffold(
      title: 'Tabs 标签栏',
      children: [
        Text('最近操作：$_lastResult', style: colors.textSecond.s12W400),
        _label(context, 'Font Size'),
        _preview(
          context,
          '24 · Web',
          MSXTabs(
            size: MSXTabsSize.size24,
            selectedIndex: _webIndex,
            items: const [
              MSXTabItem(text: 'Web'),
              MSXTabItem(text: 'Web'),
              MSXTabItem(text: 'Web'),
            ],
            onChanged: (index) {
              setState(() => _webIndex = index);
              _setResult('24 · Web $index');
            },
          ),
        ),
        _preview(
          context,
          '18 · AppNavbar',
          MSXTabs(
            selectedIndex: _navbarIndex,
            items: const [
              MSXTabItem(text: 'Navbar'),
              MSXTabItem(text: 'Navbar'),
              MSXTabItem(text: 'Navbar'),
              MSXTabItem(text: 'Navbar'),
            ],
            onChanged: (index) {
              setState(() => _navbarIndex = index);
              _setResult('18 · Navbar $index');
            },
          ),
        ),
        _preview(
          context,
          '16 · 下划线',
          MSXTabs(
            size: MSXTabsSize.size16,
            selectedIndex: _underlineIndex,
            items: const [
              MSXTabItem(text: '1Tabs'),
              MSXTabItem(text: '1Tabs'),
              MSXTabItem(text: '1Tabs'),
              MSXTabItem(text: '1Tabs'),
              MSXTabItem(text: '1Tabs'),
            ],
            onChanged: (index) {
              setState(() => _underlineIndex = index);
              _setResult('16 · 1Tabs $index');
            },
          ),
        ),
        _preview(
          context,
          '14',
          MSXTabs(
            size: MSXTabsSize.size14,
            selectedIndex: _text14Index,
            items: const [
              MSXTabItem(text: '2Tabs'),
              MSXTabItem(text: '2Tabs'),
              MSXTabItem(text: '2Tabs'),
              MSXTabItem(text: '2Tabs'),
              MSXTabItem(text: '2Tabs'),
            ],
            onChanged: (index) {
              setState(() => _text14Index = index);
              _setResult('14 · 2Tabs $index');
            },
          ),
        ),
        _preview(
          context,
          '12 · 胶囊',
          MSXTabs(
            size: MSXTabsSize.size12,
            selectedIndex: _capsuleIndex,
            items: const [
              MSXTabItem(text: '3Tabs'),
              MSXTabItem(text: '3Tabs'),
              MSXTabItem(text: '3Tabs'),
              MSXTabItem(text: '3Tabs'),
              MSXTabItem(text: '3Tabs'),
            ],
            onChanged: (index) {
              setState(() => _capsuleIndex = index);
              _setResult('12 · 3Tabs $index');
            },
          ),
        ),
        _label(context, 'Line'),
        _preview(
          context,
          '16 · Line=False',
          MSXTabs(
            size: MSXTabsSize.size16,
            showLine: false,
            selectedIndex: _lineIndex,
            items: const [
              MSXTabItem(text: '1Tabs'),
              MSXTabItem(text: '1Tabs'),
              MSXTabItem(text: '1Tabs'),
            ],
            onChanged: (index) {
              setState(() => _lineIndex = index);
              _setResult('Line=False $index');
            },
          ),
        ),
        _label(context, 'Variable'),
        _preview(
          context,
          'Dropdown / Tag / Hot / Badge',
          MSXTabs(
            size: MSXTabsSize.size16,
            selectedIndex: _variableIndex,
            items: const [
              MSXTabItem(text: 'Navbar', dropdown: true),
              MSXTabItem(text: 'Navbar', tag: true),
              MSXTabItem(text: 'Navbar', hot: true),
              MSXTabItem(text: 'Navbar', badge: true),
            ],
            onChanged: (index) {
              setState(() => _variableIndex = index);
              _setResult('Variable $index');
            },
            onDropdown: (index) => _setResult('Dropdown $index'),
          ),
        ),
        _label(context, 'Suffix Icon'),
        _preview(
          context,
          '1 Icon',
          MSXTabs(
            size: MSXTabsSize.size16,
            selectedIndex: _suffixOneIndex,
            suffix: MSXTabsSuffix.icon,
            items: const [
              MSXTabItem(text: '1Tabs'),
              MSXTabItem(text: '1Tabs'),
              MSXTabItem(text: '1Tabs'),
            ],
            onChanged: (index) {
              setState(() => _suffixOneIndex = index);
              _setResult('1 Icon · $index');
            },
            onSuffix: () => _setResult('Suffix · Filter'),
          ),
        ),
        _preview(
          context,
          '2 Icons',
          MSXTabs(
            size: MSXTabsSize.size16,
            selectedIndex: _suffixTwoIndex,
            suffix: MSXTabsSuffix.twoIcons,
            items: const [
              MSXTabItem(text: '1Tabs'),
              MSXTabItem(text: '1Tabs'),
              MSXTabItem(text: '1Tabs'),
            ],
            onChanged: (index) {
              setState(() => _suffixTwoIndex = index);
              _setResult('2 Icons · $index');
            },
            onSuffix: () => _setResult('Suffix · Filter'),
            onSuffixSecond: () => _setResult('Suffix · Settings'),
          ),
        ),
        _preview(
          context,
          'More',
          MSXTabs(
            size: MSXTabsSize.size16,
            selectedIndex: _suffixMoreIndex,
            suffix: MSXTabsSuffix.more,
            items: const [
              MSXTabItem(text: '1Tabs'),
              MSXTabItem(text: '1Tabs'),
              MSXTabItem(text: '1Tabs'),
            ],
            onChanged: (index) {
              setState(() => _suffixMoreIndex = index);
              _setResult('More · $index');
            },
            onMore: () => _setResult('Suffix · More'),
          ),
        ),
        _label(context, '层级'),
        _preview(
          context,
          'Primary 24 / Secondary 16 / Tertiary 12',
          Column(
            children: [
              MSXTabs(
                size: MSXTabsSize.size24,
                showDivider: false,
                selectedIndex: _level24Index,
                items: const [
                  MSXTabItem(text: 'Web'),
                  MSXTabItem(text: 'Web'),
                  MSXTabItem(text: 'Web'),
                ],
                onChanged: (index) {
                  setState(() => _level24Index = index);
                  _setResult('层级 24 · $index');
                },
              ),
              MSXTabs(
                size: MSXTabsSize.size16,
                selectedIndex: _level16Index,
                items: const [
                  MSXTabItem(text: '1Tabs'),
                  MSXTabItem(text: '1Tabs'),
                  MSXTabItem(text: '1Tabs'),
                ],
                onChanged: (index) {
                  setState(() => _level16Index = index);
                  _setResult('层级 16 · $index');
                },
              ),
              MSXTabs(
                size: MSXTabsSize.size12,
                selectedIndex: _level12Index,
                items: const [
                  MSXTabItem(text: '3Tabs'),
                  MSXTabItem(text: '3Tabs'),
                  MSXTabItem(text: '3Tabs'),
                ],
                onChanged: (index) {
                  setState(() => _level12Index = index);
                  _setResult('层级 12 · $index');
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _preview(BuildContext context, String title, Widget child) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(title, style: colors.textThird.s12W400),
          ),
          child,
        ],
      ),
    );
  }
}

// ============================================================
// TabsCard 选项卡
// ============================================================

/// TabsCard 分类页：按设计稿展示 Layout / Size / Item / Corner / BuySell
class _TabsCardPage extends StatefulWidget {
  const _TabsCardPage();

  @override
  State<_TabsCardPage> createState() => _TabsCardPageState();
}

class _TabsCardPageState extends State<_TabsCardPage> {
  String _lastResult = '尚未操作';
  final _indexes = <String, int>{};

  void _setResult(String text) {
    if (!mounted) return;
    setState(() => _lastResult = text);
  }

  int _index(String key) => _indexes[key] ?? 0;

  void _select(String key, int index, String result) {
    setState(() => _indexes[key] = index);
    _setResult(result);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return _DemoScaffold(
      title: 'TabsCard 选项卡',
      children: [
        // 分组：Layout / Size / Item / Corner / BuySell，均可点选切换
        Text('最近操作：$_lastResult', style: colors.textSecond.s12W400),
        _label(context, 'Layout'),
        _preview(
          context,
          'Fixed · 2 items',
          MSXTabsCard(
            selectedIndex: _index('fixed2'),
            items: const [
              MSXTabsCardItem(text: 'Tabs'),
              MSXTabsCardItem(text: 'Tabs'),
            ],
            onChanged: (index) => _select('fixed2', index, 'Fixed 2 · $index'),
          ),
        ),
        _preview(
          context,
          'Fill · 2 items',
          MSXTabsCard(
            layout: MSXTabsCardLayout.fill,
            selectedIndex: _index('fill2'),
            items: const [
              MSXTabsCardItem(text: 'Tabs'),
              MSXTabsCardItem(text: 'Tabs'),
            ],
            onChanged: (index) => _select('fill2', index, 'Fill 2 · $index'),
          ),
        ),
        _label(context, 'Size'),
        for (final size in MSXTabsCardSize.values)
          _preview(
            context,
            _sizeLabel(size),
            MSXTabsCard(
              size: size,
              selectedIndex: _index('size${size.name}'),
              items: size == MSXTabsCardSize.s24
                  ? const [
                      MSXTabsCardItem(),
                      MSXTabsCardItem(),
                    ]
                  : const [
                      MSXTabsCardItem(text: 'Tabs'),
                      MSXTabsCardItem(text: 'Tabs'),
                    ],
              onChanged: (index) => _select(
                'size${size.name}',
                index,
                '${_sizeLabel(size)} · $index',
              ),
            ),
          ),
        _label(context, 'Item'),
        _preview(
          context,
          'Fixed · 3 items',
          MSXTabsCard(
            selectedIndex: _index('fixed3'),
            items: const [
              MSXTabsCardItem(text: 'Tabs'),
              MSXTabsCardItem(text: 'Tabs'),
              MSXTabsCardItem(text: 'Tabs'),
            ],
            onChanged: (index) => _select('fixed3', index, 'Fixed 3 · $index'),
          ),
        ),
        _preview(
          context,
          'Fill · 3 items',
          MSXTabsCard(
            layout: MSXTabsCardLayout.fill,
            selectedIndex: _index('fill3'),
            items: const [
              MSXTabsCardItem(text: 'Tabs'),
              MSXTabsCardItem(text: 'Tabs'),
              MSXTabsCardItem(text: 'Tabs'),
            ],
            onChanged: (index) => _select('fill3', index, 'Fill 3 · $index'),
          ),
        ),
        _label(context, 'Corner'),
        _preview(
          context,
          'Rounded=True',
          MSXTabsCard(
            rounded: true,
            selectedIndex: _index('rounded'),
            items: const [
              MSXTabsCardItem(text: 'Tabs'),
              MSXTabsCardItem(text: 'Tabs'),
            ],
            onChanged: (index) => _select('rounded', index, 'Rounded · $index'),
          ),
        ),
        _preview(
          context,
          'Fill · Rounded=True · 3 items',
          MSXTabsCard(
            layout: MSXTabsCardLayout.fill,
            rounded: true,
            selectedIndex: _index('rounded3'),
            items: const [
              MSXTabsCardItem(text: 'Tabs'),
              MSXTabsCardItem(text: 'Tabs'),
              MSXTabsCardItem(text: 'Tabs'),
            ],
            onChanged: (index) =>
                _select('rounded3', index, 'Rounded Fill 3 · $index'),
          ),
        ),
        _label(context, 'Buy / Sell'),
        _preview(
          context,
          '买卖切换',
          MSXTabsCard(
            size: MSXTabsCardSize.s28,
            layout: MSXTabsCardLayout.fill,
            style: MSXTabsCardStyle.buySell,
            width: MSXUIConstants.px_200,
            selectedIndex: _index('buySell'),
            items: const [
              MSXTabsCardItem(text: 'Buy'),
              MSXTabsCardItem(text: 'Sell'),
            ],
            onChanged: (index) => _select(
              'buySell',
              index,
              index == 0 ? 'Buy' : 'Sell',
            ),
          ),
        ),
      ],
    );
  }

  String _sizeLabel(MSXTabsCardSize size) {
    switch (size) {
      case MSXTabsCardSize.s40:
        return '40';
      case MSXTabsCardSize.s36:
        return '36';
      case MSXTabsCardSize.s32:
        return '32';
      case MSXTabsCardSize.s28:
        return '28';
      case MSXTabsCardSize.s24:
        return '24 · Icon';
    }
  }

  Widget _preview(BuildContext context, String title, Widget child) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(title, style: colors.textThird.s12W400),
          ),
          child,
        ],
      ),
    );
  }
}

// ============================================================
// Avatar 头像
// ============================================================

/// Avatar 分类页：按设计稿展示默认样式 / 类型 / 尺寸 / Edit / 点击热区
class _AvatarPage extends StatefulWidget {
  const _AvatarPage();

  @override
  State<_AvatarPage> createState() => _AvatarPageState();
}

class _AvatarPageState extends State<_AvatarPage> {
  String _lastResult = '尚未操作';

  void _setResult(String text) {
    if (!mounted) return;
    setState(() => _lastResult = text);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return _DemoScaffold(
      title: 'Avatar 头像',
      children: [
        Text('最近操作：$_lastResult', style: colors.textSecond.s12W400),
        _label(context, '默认样式'),
        const MSXAvatar(),
        _label(context, '类型'),
        const Wrap(
          spacing: MSXUIConstants.spacing32,
          runSpacing: MSXUIConstants.spacing16,
          children: [
            _AvatarLabeled(
                title: 'Default', child: MSXAvatar(size: MSXAvatarSize.size64)),
            _AvatarLabeled(
              title: 'Edit',
              child: MSXAvatar(size: MSXAvatarSize.size64, edit: true),
            ),
          ],
        ),
        // 九档尺寸从大到小，与指南 Size 列一致
        _label(context, '尺寸'),
        Wrap(
          spacing: MSXUIConstants.spacing16,
          runSpacing: MSXUIConstants.spacing16,
          children: [
            for (final size in MSXAvatarSize.values.reversed)
              _AvatarLabeled(
                title:
                    '${MSXAvatarVisual.resolve(size: size, edit: false).size.toInt()}px',
                child: MSXAvatar(size: size),
              ),
          ],
        ),
        _label(context, '变量'),
        const Wrap(
          spacing: MSXUIConstants.spacing32,
          runSpacing: MSXUIConstants.spacing16,
          children: [
            _AvatarLabeled(
              title: 'Edit=True',
              child: MSXAvatar(size: MSXAvatarSize.size64, edit: true),
            ),
            _AvatarLabeled(
              title: 'Edit=False',
              child: MSXAvatar(size: MSXAvatarSize.size64),
            ),
          ],
        ),
        _label(context, '导航栏独立使用 · 28px'),
        const MSXAvatar(size: MSXAvatarSize.size28),
        _label(context, '点击热区'),
        MSXAvatar(
          size: MSXAvatarSize.size64,
          edit: true,
          onTap: () => _setResult('Avatar · 点击'),
        ),
      ],
    );
  }
}

class _AvatarLabeled extends StatelessWidget {
  const _AvatarLabeled({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        child,
        const SizedBox(height: MSXUIConstants.spacing8),
        Text(title, style: colors.textThird.s12W400),
      ],
    );
  }
}

// ============================================================
// Badge 徽标
// ============================================================

/// Badge 分类页：默认红点、五类 Type、位置规范、99+ 截断与点击热区
class _BadgePage extends StatefulWidget {
  const _BadgePage();

  @override
  State<_BadgePage> createState() => _BadgePageState();
}

class _BadgePageState extends State<_BadgePage> {
  String _lastResult = '尚未操作';

  void _setResult(String text) {
    if (!mounted) return;
    setState(() => _lastResult = text);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return _DemoScaffold(
      title: 'Badge 徽标',
      children: [
        Text('最近操作：$_lastResult', style: colors.textSecond.s12W400),
        _label(context, '默认样式'),
        const MSXBadge(),
        // 类型区：与指南 Type 列一致，Digit 由 count 推导变体
        _label(context, '类型'),
        const Wrap(
          spacing: MSXUIConstants.spacing32,
          runSpacing: MSXUIConstants.spacing16,
          children: [
            _BadgeLabeled(title: 'Dot', child: MSXBadge()),
            _BadgeLabeled(title: '1-9', child: MSXBadge.digit(count: 1)),
            _BadgeLabeled(title: '10-99', child: MSXBadge.digit(count: 99)),
            _BadgeLabeled(title: '99+', child: MSXBadge.digit(count: 100)),
            _BadgeLabeled(title: 'New', child: MSXBadge.tag()),
          ],
        ),
        _label(context, '位置规范 · 图标半重叠'),
        Padding(
          padding: const EdgeInsets.symmetric(
            vertical: MSXUIConstants.spacing16,
            horizontal: MSXUIConstants.spacing16,
          ),
          child: Wrap(
            spacing: MSXUIConstants.spacing32,
            runSpacing: MSXUIConstants.spacing24,
            children: [
              _BadgeLabeled(
                title: 'Dot',
                child: MSXBadgeAnchor(
                  badge: const MSXBadge(),
                  child: _badgeIconHost(colors),
                ),
              ),
              _BadgeLabeled(
                title: '1-9',
                child: MSXBadgeAnchor(
                  badge: const MSXBadge.digit(count: 1),
                  child: _badgeIconHost(colors),
                ),
              ),
              _BadgeLabeled(
                title: '10-99',
                child: MSXBadgeAnchor(
                  badge: const MSXBadge.digit(count: 99),
                  child: _badgeIconHost(colors),
                ),
              ),
              _BadgeLabeled(
                title: '99+',
                child: MSXBadgeAnchor(
                  badge: const MSXBadge.digit(count: 128),
                  child: _badgeIconHost(colors),
                ),
              ),
            ],
          ),
        ),
        _label(context, '位置规范 · 文案半重叠'),
        Padding(
          padding: const EdgeInsets.symmetric(
            vertical: MSXUIConstants.spacing16,
            horizontal: MSXUIConstants.spacing16,
          ),
          child: Wrap(
            spacing: MSXUIConstants.spacing32,
            runSpacing: MSXUIConstants.spacing24,
            children: [
              _BadgeLabeled(
                title: 'Dot',
                child: MSXBadgeAnchor(
                  host: MSXBadgeHost.text,
                  badge: const MSXBadge(),
                  child: Text('Inbox', style: colors.textFirst.s16W500),
                ),
              ),
              _BadgeLabeled(
                title: 'Digit',
                child: MSXBadgeAnchor(
                  host: MSXBadgeHost.text,
                  badge: const MSXBadge.digit(count: 8),
                  child: Text('Inbox', style: colors.textFirst.s16W500),
                ),
              ),
              _BadgeLabeled(
                title: 'Tag',
                child: MSXBadgeAnchor(
                  host: MSXBadgeHost.text,
                  badge: const MSXBadge.tag(),
                  child: Text('Inbox', style: colors.textFirst.s16W500),
                ),
              ),
            ],
          ),
        ),
        _label(context, '极端原则'),
        const Wrap(
          spacing: MSXUIConstants.spacing32,
          runSpacing: MSXUIConstants.spacing16,
          children: [
            _BadgeLabeled(title: '红点单独存在', child: MSXBadge()),
            _BadgeLabeled(
              title: '128 → 99+',
              child: MSXBadge.digit(count: 128),
            ),
          ],
        ),
        _label(context, '点击热区'),
        MSXBadge.digit(
          count: 99,
          onTap: () => _setResult('Badge · 点击'),
        ),
      ],
    );
  }

  /// 24 占位图标，用来对照指南「距图标上/右间距」
  Widget _badgeIconHost(MSXColors colors) {
    return Container(
      width: MSXUIConstants.px_24,
      height: MSXUIConstants.px_24,
      decoration: BoxDecoration(
        color: colors.layerCard,
        borderRadius: BorderRadius.circular(MSXUIConstants.radius6),
      ),
    );
  }
}

class _BadgeLabeled extends StatelessWidget {
  const _BadgeLabeled({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        child,
        const SizedBox(height: MSXUIConstants.spacing8),
        Text(title, style: colors.textThird.s12W400),
      ],
    );
  }
}

// ============================================================
// Carousel 轮播指示器
// ============================================================

/// Carousel 分类页：默认 5 段、Item 类型、Active/Inactive、变量与点击切换
class _CarouselPage extends StatefulWidget {
  const _CarouselPage();

  @override
  State<_CarouselPage> createState() => _CarouselPageState();
}

class _CarouselPageState extends State<_CarouselPage> {
  int _index = 0;
  int _itemCount = 5;

  void _setIndex(int index) {
    if (!mounted) return;
    setState(() => _index = index);
  }

  void _setItemCount(int count) {
    if (!mounted) return;
    setState(() {
      _itemCount = count;
      if (_index >= count) {
        _index = count - 1;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return _DemoScaffold(
      title: 'Carousel 轮播指示器',
      children: [
        Text('当前：Item=$_itemCount · index=$_index',
            style: colors.textSecond.s12W400),
        _label(context, '默认样式'),
        const MSXCarousel(),
        // 类型区：与指南 Item=5/4/3/2 一致
        _label(context, '类型'),
        const Wrap(
          spacing: MSXUIConstants.spacing32,
          runSpacing: MSXUIConstants.spacing16,
          children: [
            _CarouselLabeled(title: 'Item=5', child: MSXCarousel(itemCount: 5)),
            _CarouselLabeled(title: 'Item=4', child: MSXCarousel(itemCount: 4)),
            _CarouselLabeled(title: 'Item=3', child: MSXCarousel(itemCount: 3)),
            _CarouselLabeled(title: 'Item=2', child: MSXCarousel(itemCount: 2)),
          ],
        ),
        _label(context, '状态'),
        const Wrap(
          spacing: MSXUIConstants.spacing32,
          runSpacing: MSXUIConstants.spacing16,
          children: [
            _CarouselLabeled(
              title: 'Active',
              child: MSXCarouselItem(),
            ),
            _CarouselLabeled(
              title: 'Inactive',
              child: MSXCarouselItem(active: false),
            ),
          ],
        ),
        _label(context, '变量'),
        const Wrap(
          spacing: MSXUIConstants.spacing32,
          runSpacing: MSXUIConstants.spacing16,
          children: [
            _CarouselLabeled(title: '2', child: MSXCarousel(itemCount: 2)),
            _CarouselLabeled(title: '3', child: MSXCarousel(itemCount: 3)),
            _CarouselLabeled(title: '4', child: MSXCarousel(itemCount: 4)),
            _CarouselLabeled(title: '5', child: MSXCarousel(itemCount: 5)),
          ],
        ),
        _label(context, '点击热区 · 切换高亮'),
        Wrap(
          spacing: MSXUIConstants.spacing8,
          children: [
            for (final count in const [2, 3, 4, 5])
              TextButton(
                onPressed: () => _setItemCount(count),
                child: Text('Item=$count'),
              ),
          ],
        ),
        const SizedBox(height: MSXUIConstants.spacing16),
        MSXCarousel(
          itemCount: _itemCount,
          index: _index,
          onChanged: _setIndex,
        ),
      ],
    );
  }
}

class _CarouselLabeled extends StatelessWidget {
  const _CarouselLabeled({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        child,
        const SizedBox(height: MSXUIConstants.spacing8),
        Text(title, style: colors.textThird.s12W400),
      ],
    );
  }
}

// ============================================================
// Cell 单元格
// ============================================================

/// Cell 分类页：默认样式 / 类型 / Suffix / Title / Multi Select / 点击热区 / 长文本
class _CellPage extends StatefulWidget {
  const _CellPage();

  @override
  State<_CellPage> createState() => _CellPageState();
}

class _CellPageState extends State<_CellPage> {
  String _lastResult = '尚未操作';
  bool _switchOn = true;
  bool _multiActive = true;
  bool _expanded = true;

  void _setResult(String text) {
    if (!mounted) return;
    setState(() => _lastResult = text);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return _DemoScaffold(
      title: 'Cell 单元格',
      children: [
        Text('最近操作：$_lastResult', style: colors.textSecond.s12W400),
        _label(context, '默认样式'),
        const MSXCell(),
        _label(context, '类型'),
        const MSXCell(suffix: MSXCellSuffix.arrow()),
        const _CellCaption('Suffix'),
        const MSXCell(showPrefixIcon: true),
        const _CellCaption('Prefix Icon'),
        const MSXCell(description: 'Description'),
        const _CellCaption('Description'),
        _label(context, 'Suffix'),
        const MSXCell(showBadge: false, suffix: MSXCellSuffix.arrow()),
        const _CellCaption('arrow'),
        MSXCell(
          showBadge: false,
          suffix: MSXCellSuffix.icon(
            onIconTap: () => _setResult('Cell · 复制'),
          ),
        ),
        const _CellCaption('Icon'),
        const MSXCell(showBadge: false, suffix: MSXCellSuffix.text('Text')),
        const _CellCaption('Text'),
        const MSXCell(
          showBadge: false,
          suffix: MSXCellSuffix.subtitle('Subtitle'),
        ),
        const _CellCaption('Subtitle'),
        MSXCell(
          showBadge: false,
          suffix: MSXCellSuffix.tag(
            'Tag',
            onTagTap: () => _setResult('Cell · Tag'),
          ),
        ),
        const _CellCaption('Tag'),
        MSXCell(
          showBadge: false,
          suffix: MSXCellSuffix.toggle(
            switchValue: _switchOn,
            onSwitchChanged: (value) {
              if (!mounted) return;
              setState(() => _switchOn = value);
              _setResult('Cell · Switch ${value ? 'on' : 'off'}');
            },
          ),
        ),
        const _CellCaption('Switch'),
        MSXCell(
          showBadge: false,
          suffix: MSXCellSuffix.multiSelect(
            multiSelect: _multiActive
                ? MSXCellMultiSelectStatus.active
                : MSXCellMultiSelectStatus.inactive,
            onMultiSelectTap: () {
              if (!mounted) return;
              setState(() => _multiActive = !_multiActive);
              _setResult('Cell · Multi Select');
            },
          ),
        ),
        const _CellCaption('Multi Select'),
        MSXCell(
          showBadge: false,
          suffix: MSXCellSuffix.button(
            'Button',
            onButtonTap: () => _setResult('Cell · Button'),
          ),
        ),
        const _CellCaption('Button'),
        const MSXCell(showBadge: false, suffix: MSXCellSuffix.upArrow()),
        const _CellCaption('Icon + arrow'),
        const MSXCell(
          showBadge: false,
          suffix: MSXCellSuffix.text('Text', arrow: true),
        ),
        const _CellCaption('Text + arrow'),
        const MSXCell(
          showBadge: false,
          suffix: MSXCellSuffix.subtitle('Subtitle', text: 'Text'),
        ),
        const _CellCaption('Subtitle + Text'),
        _label(context, 'Cell/Title'),
        const MSXCell.title(),
        const _CellCaption('Secondary'),
        MSXCell.title(
          titleStyle: MSXCellTitleStyle.prominent,
          expand: _expanded,
          collapse: !_expanded,
          onTap: () {
            if (!mounted) return;
            setState(() => _expanded = !_expanded);
            _setResult('Cell · Title expand');
          },
        ),
        const _CellCaption('Prominent'),
        _label(context, 'Multi Select'),
        const Wrap(
          spacing: MSXUIConstants.spacing32,
          runSpacing: MSXUIConstants.spacing16,
          children: [
            _CellIconLabeled(
              title: 'Active',
              child: MSXCellMultiSelect(),
            ),
            _CellIconLabeled(
              title: 'Inactive',
              child: MSXCellMultiSelect(
                status: MSXCellMultiSelectStatus.inactive,
              ),
            ),
          ],
        ),
        _label(context, '点击热区'),
        const MSXCell(click: true),
        const _CellCaption('Click = on'),
        MSXCell(
          showPrefixIcon: true,
          suffix: const MSXCellSuffix.arrow(),
          onPrefixTap: () => _setResult('Cell · Prefix'),
          onTap: () => _setResult('Cell · 整行'),
        ),
        const _CellCaption('整行 / Prefix'),
        _label(context, '极端原则 · 长文本'),
        const MSXCell(
          title:
              'This is an extremely long cell title that should wrap or ellipsis',
          suffix: MSXCellSuffix.button('Button'),
        ),
        const MSXCell(
          title: 'This is an extremely long cell title that should ellipsis',
          description:
              'This is an extremely long description that should ellipsis',
        ),
        const MSXCell(
          showBadge: false,
          title: 'Option',
          suffix: MSXCellSuffix.text(
            'This is an extremely long suffix text that should ellipsis',
          ),
        ),
      ],
    );
  }
}

class _CellCaption extends StatelessWidget {
  const _CellCaption(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: MSXUIConstants.spacing8),
      child: Text(
        title,
        textAlign: TextAlign.center,
        style: context.cvColors().textThird.s12W400,
      ),
    );
  }
}

class _CellIconLabeled extends StatelessWidget {
  const _CellIconLabeled({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        child,
        const SizedBox(height: MSXUIConstants.spacing8),
        Text(title, style: colors.textThird.s12W400),
      ],
    );
  }
}

// ============================================================
// Collapse 下拉收起 + 文本展开
// ============================================================

/// Collapse 分类页：FAQ Size/Expand/Jump 与文本 Arrow/Collapse 四态
class _CollapsePage extends StatefulWidget {
  const _CollapsePage();

  @override
  State<_CollapsePage> createState() => _CollapsePageState();
}

class _CollapsePageState extends State<_CollapsePage> {
  String _lastResult = '尚未操作';
  bool _faqExpanded = false;
  bool _textExpanded = false;

  void _setResult(String text) {
    if (!mounted) return;
    setState(() => _lastResult = text);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    // 按指南顺序：默认、类型、Size、Expand、Jump、文本四态、点击热区
    return _DemoScaffold(
      title: 'Collapse 下拉收起+文本展开',
      children: [
        Text('最近操作：$_lastResult', style: colors.textSecond.s12W400),
        _label(context, '默认样式'),
        const MSXCollapse(),
        _label(context, '类型'),
        const MSXCollapse(),
        const _CellCaption('FAQ'),
        const MSXCollapseText(),
        const _CellCaption('文本展开'),
        _label(context, 'Size'),
        const MSXCollapse(),
        const _CellCaption('MD-16px'),
        const MSXCollapse(size: MSXCollapseSize.lg18),
        const _CellCaption('LG-18px'),
        _label(context, 'Expand'),
        const MSXCollapse(),
        const _CellCaption('False'),
        const MSXCollapse(expanded: true),
        const _CellCaption('True · MD'),
        const MSXCollapse(
          size: MSXCollapseSize.lg18,
          expanded: true,
          subtitle: MSXCollapseVisual.defaultSubtitle,
        ),
        const _CellCaption('True · LG'),
        _label(context, 'Jump'),
        MSXCollapse(
          jump: true,
          onJump: () => _setResult('Collapse · Jump'),
        ),
        const _CellCaption('True'),
        const MSXCollapse(),
        const _CellCaption('False'),
        _label(context, '文本 · Arrow / Collapse'),
        const MSXCollapseText(),
        const _CellCaption('Arrow=False · Collapse=False'),
        const MSXCollapseText(expanded: true),
        const _CellCaption('Arrow=False · Collapse=True'),
        const MSXCollapseText(arrow: true),
        const _CellCaption('Arrow=True · Collapse=False'),
        const MSXCollapseText(arrow: true, expanded: true),
        const _CellCaption('Arrow=True · Collapse=True'),
        _label(context, '点击热区'),
        MSXCollapse(
          expanded: _faqExpanded,
          onExpandedChanged: (value) {
            if (!mounted) return;
            setState(() => _faqExpanded = value);
            _setResult('Collapse · FAQ ${value ? '展开' : '收起'}');
          },
        ),
        const _CellCaption('FAQ 整行标题'),
        MSXCollapseText(
          expanded: _textExpanded,
          onExpandedChanged: (value) {
            if (!mounted) return;
            setState(() => _textExpanded = value);
            _setResult('Collapse · 文本 ${value ? '展开' : '收起'}');
          },
        ),
        const _CellCaption('整段文本'),
      ],
    );
  }
}

// ============================================================
// Countdown 倒计时
// ============================================================

/// Countdown 分类页：默认 / Type / Style / Size / Group / 零天 / 走秒
class _CountdownPage extends StatefulWidget {
  const _CountdownPage();

  @override
  State<_CountdownPage> createState() => _CountdownPageState();
}

class _CountdownPageState extends State<_CountdownPage> {
  String _lastResult = '尚未操作';

  void _setResult(String text) {
    if (!mounted) return;
    setState(() => _lastResult = text);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    // 按指南顺序：默认、Type、Style、Size、变量、Group、零天与完整单位、走秒
    return _DemoScaffold(
      title: 'Countdown 倒计时',
      children: [
        Text('最近结束：$_lastResult', style: colors.textSecond.s12W400),
        _label(context, '默认样式'),
        const MSXCountdown(),
        _label(context, '类型'),
        const MSXCountdown(),
        const _CellCaption('HH/MM/SS'),
        const MSXCountdown(time: MSXCountdownTime.ddhhmmss),
        const _CellCaption('DD/HH/MM/SS'),
        _label(context, 'Style'),
        const MSXCountdown(),
        const _CellCaption('Black'),
        const MSXCountdown(style: MSXCountdownStyle.gray),
        const _CellCaption('Gray'),
        const MSXCountdown(style: MSXCountdownStyle.text),
        const _CellCaption('Text'),
        const MSXCountdown(style: MSXCountdownStyle.largeGray),
        const _CellCaption('Large-Gray'),
        _label(context, 'Size'),
        const MSXCountdown(),
        const _CellCaption('Black · 20px'),
        const MSXCountdown(style: MSXCountdownStyle.text),
        const _CellCaption('Text · 20px'),
        const MSXCountdown(style: MSXCountdownStyle.largeGray),
        const _CellCaption('Large-Gray · 40px'),
        _label(context, '变量'),
        const MSXCountdown(time: MSXCountdownTime.ddhhmmss),
        const _CellCaption('Black'),
        const MSXCountdown(
          style: MSXCountdownStyle.gray,
          time: MSXCountdownTime.ddhhmmss,
        ),
        const _CellCaption('Gray'),
        const MSXCountdown(
          style: MSXCountdownStyle.text,
          time: MSXCountdownTime.ddhhmmss,
        ),
        const _CellCaption('Text'),
        const MSXCountdown(
          style: MSXCountdownStyle.largeGray,
          time: MSXCountdownTime.ddhhmmss,
        ),
        const _CellCaption('Large-Gray'),
        _label(context, 'Group'),
        const MSXCountdown(type: MSXCountdownType.group),
        const _CellCaption('Black · HH/MM/SS'),
        const MSXCountdown(
          type: MSXCountdownType.group,
          time: MSXCountdownTime.ddhhmmss,
        ),
        const _CellCaption('Black · DD/HH/MM/SS'),
        const MSXCountdown(
          style: MSXCountdownStyle.gray,
          type: MSXCountdownType.group,
        ),
        const _CellCaption('Gray · HH/MM/SS'),
        const MSXCountdown(
          style: MSXCountdownStyle.gray,
          type: MSXCountdownType.group,
          time: MSXCountdownTime.ddhhmmss,
        ),
        const _CellCaption('Gray · DD/HH/MM/SS'),
        _label(context, '使用规范'),
        const MSXCountdown(
          remaining: Duration(hours: 3, minutes: 59, seconds: 23),
          time: MSXCountdownTime.ddhhmmss,
        ),
        const _CellCaption('天数为 0 时不展示天'),
        const MSXCountdown(daySuffix: '天', time: MSXCountdownTime.ddhhmmss),
        const _CellCaption('天数单位 · 天'),
        const MSXCountdown(
          remaining: Duration(hours: 3, minutes: 9, seconds: 4),
        ),
        const _CellCaption('完整时/分/秒 · 03:09:04'),
        _label(context, '走秒'),
        MSXCountdown(
          remaining: const Duration(seconds: 12),
          onFinished: () => _setResult('Countdown · 结束'),
        ),
        const _CellCaption('12 秒后结束'),
      ],
    );
  }
}

// ============================================================
// CryptoCell 币种单元格
// ============================================================

/// CryptoCell 分类页：默认 / Style / Status / Star / Click / 模块 / 热区
class _CryptoCellPage extends StatefulWidget {
  const _CryptoCellPage();

  @override
  State<_CryptoCellPage> createState() => _CryptoCellPageState();
}

class _CryptoCellPageState extends State<_CryptoCellPage> {
  static const _btcCoin = 'assets/images/crypto/asset_btc.png';
  static const _tslaCoin = 'assets/images/crypto/stock_tsla_alt.svg';

  String _lastResult = '尚未操作';

  void _setResult(String text) {
    if (!mounted) return;
    setState(() => _lastResult = text);
  }

  /// 展示页示例数据，组件本身不内置这些文案
  MSXCryptoCell _futuresCell({
    MSXCryptoCellStatus status = MSXCryptoCellStatus.down,
    String change = '-16.86%',
    String? tag,
    bool star = false,
    bool click = false,
    bool hot = false,
    VoidCallback? onTap,
    VoidCallback? onStarTap,
  }) {
    return MSXCryptoCell(
      title: 'BTCUSDT',
      name: 'Bitcoin',
      price: r'$9,412.44',
      change: change,
      coinAsset: _btcCoin,
      tag: tag,
      status: status,
      star: star,
      click: click,
      hot: hot,
      onTap: onTap,
      onStarTap: star
          ? (onStarTap ?? () => _setResult('CryptoCell · Star'))
          : onStarTap,
    );
  }

  MSXCryptoCell _spotCell({String? tag}) {
    return MSXCryptoCell(
      title: 'BTC',
      quote: '/USDT',
      name: 'Bitcoin',
      price: r'$9,412.44',
      change: '-16.86%',
      coinAsset: _btcCoin,
      tag: tag,
    );
  }

  MSXCryptoCell _rwaCell({
    MSXCryptoCellStatus status = MSXCryptoCellStatus.down,
    String change = '-16.86%',
    bool star = false,
  }) {
    return MSXCryptoCell(
      title: 'TSLAUSDT',
      name: 'Tesla,Inc.',
      price: r'$9,412.44',
      change: change,
      coinAsset: _tslaCoin,
      status: status,
      star: star,
      onStarTap: star ? () => _setResult('CryptoCell · Star') : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    // 按指南顺序：默认、类型、Status、Star、Click、模块、变量、使用规范、热区
    return _DemoScaffold(
      title: 'CryptoCell 币种单元格',
      children: [
        Text('最近操作：$_lastResult', style: colors.textSecond.s12W400),
        _label(context, '默认样式'),
        _futuresCell(),
        _label(context, '类型'),
        _futuresCell(),
        const _CellCaption('Crypto Futures'),
        _spotCell(),
        const _CellCaption('Crypto'),
        _rwaCell(),
        const _CellCaption('RWA Futures'),
        _label(context, 'Status'),
        _futuresCell(),
        const _CellCaption('-'),
        _futuresCell(
          status: MSXCryptoCellStatus.disabled,
          change: '0.00%',
        ),
        const _CellCaption('Disable'),
        _futuresCell(
          status: MSXCryptoCellStatus.up,
          change: '+16.86%',
        ),
        const _CellCaption('+'),
        _label(context, 'Star'),
        _futuresCell(),
        const _CellCaption('False'),
        _futuresCell(star: true),
        const _CellCaption('True'),
        _label(context, 'Click'),
        _futuresCell(),
        const _CellCaption('False'),
        _futuresCell(click: true),
        const _CellCaption('True'),
        _label(context, '模块'),
        const MSXCryptoCellTitle(title: 'BTCUSDT'),
        const _CellCaption('Title'),
        const MSXCryptoCellTitle(
          title: 'BTC',
          quote: '/USDT',
        ),
        const _CellCaption('Title · Divider'),
        const MSXCryptoCellTitle(
          title: 'BTCUSDT',
          tag: '10X',
          hot: true,
        ),
        const _CellCaption('Title · Tag + Hot'),
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            MSXCryptoCellPrice(price: r'$9,412.44'),
            MSXCryptoCellPrice(
              price: '9,412.44',
              subPrice: r'$9,412,321.00',
            ),
          ],
        ),
        const _CellCaption('Price · Subtext False / True'),
        _label(context, '变量'),
        _futuresCell(tag: '10X', hot: true),
        const _CellCaption('Crypto Futures · Tag + Hot'),
        _spotCell(tag: '10X'),
        const _CellCaption('Crypto · Tag'),
        _rwaCell(
          status: MSXCryptoCellStatus.up,
          change: '+16.86%',
          star: true,
        ),
        const _CellCaption('RWA Futures · + · Star'),
        _label(context, '使用规范'),
        _futuresCell(),
        const _CellCaption('Available'),
        _futuresCell(
          status: MSXCryptoCellStatus.disabled,
          change: '0.00%',
        ),
        const _CellCaption('Disable'),
        _label(context, '点击热区'),
        _futuresCell(
          onTap: () => _setResult('CryptoCell · 整行'),
        ),
        const _CellCaption('整行'),
        _futuresCell(
          star: true,
          onTap: () => _setResult('CryptoCell · 整行'),
          onStarTap: () => _setResult('CryptoCell · Star'),
        ),
        const _CellCaption('整行 / Star'),
      ],
    );
  }
}

// ============================================================
// Description 描述列表
// ============================================================

/// Description 分类页：默认 / Size / Position / Underline / Countdown / 模块 / 热区
class _DescriptionPage extends StatefulWidget {
  const _DescriptionPage();

  @override
  State<_DescriptionPage> createState() => _DescriptionPageState();
}

class _DescriptionPageState extends State<_DescriptionPage> {
  static const _btcCoin = 'assets/images/crypto/asset_btc.png';
  static const _countdown = Duration(
    days: 3,
    hours: 3,
    minutes: 59,
    seconds: 23,
  );

  String _lastResult = '尚未操作';

  void _setResult(String text) {
    if (!mounted) return;
    setState(() => _lastResult = text);
  }

  /// 展示页示例数据，组件本身不内置这些文案
  MSXDescription _item({
    String leftText = 'Left text',
    String rightText = 'Right text',
    MSXDescriptionSize size = MSXDescriptionSize.medium,
    MSXDescriptionLayout layout = MSXDescriptionLayout.leftRight,
    bool leftInfo = true,
    bool leftPrefix = false,
    bool leftSuffix = false,
    bool underline = false,
    bool arrow = true,
    bool rightInfo = false,
    bool rightPrefix = false,
    bool rightSuffix = false,
    bool avatar = false,
    bool coin = false,
    String? prefixTag,
    String? suffixTag,
    bool countdown = false,
    VoidCallback? onTap,
    VoidCallback? onLeftInfoTap,
    VoidCallback? onArrowTap,
  }) {
    return MSXDescription(
      leftText: leftText,
      rightText: rightText,
      size: size,
      layout: layout,
      leftInfo: leftInfo,
      leftPrefix: leftPrefix,
      leftSuffix: leftSuffix,
      underline: underline,
      arrow: arrow,
      rightInfo: rightInfo,
      rightPrefix: rightPrefix,
      rightSuffix: rightSuffix,
      avatar: avatar,
      coin: coin,
      coinAsset: coin ? _btcCoin : null,
      prefixTag: prefixTag,
      suffixTag: suffixTag,
      countdown: countdown,
      countdownRemaining: countdown ? _countdown : null,
      onTap: onTap,
      onLeftInfoTap: onLeftInfoTap,
      onArrowTap: onArrowTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    // 按指南顺序：默认、Size、Position、Left/Right、Underline、Countdown、模块、热区
    return _DemoScaffold(
      title: 'Description 描述列表',
      children: [
        Text('最近操作：$_lastResult', style: colors.textSecond.s12W400),
        _label(context, '默认样式'),
        _item(),
        _label(context, 'Size'),
        _item(size: MSXDescriptionSize.xSmall),
        const _CellCaption('10px'),
        _item(size: MSXDescriptionSize.small),
        const _CellCaption('12px'),
        _item(),
        const _CellCaption('14px'),
        _label(context, 'Position'),
        _item(),
        const _CellCaption('Left-right'),
        _item(layout: MSXDescriptionLayout.left, arrow: false),
        const _CellCaption('Left'),
        _item(layout: MSXDescriptionLayout.right),
        const _CellCaption('Right'),
        _item(
          leftText: 'Subtext',
          layout: MSXDescriptionLayout.up,
        ),
        const _CellCaption('Up'),
        _label(context, 'Left'),
        _item(
          size: MSXDescriptionSize.xSmall,
          layout: MSXDescriptionLayout.left,
        ),
        const _CellCaption('10px'),
        _item(
          size: MSXDescriptionSize.small,
          layout: MSXDescriptionLayout.left,
        ),
        const _CellCaption('12px'),
        _item(layout: MSXDescriptionLayout.left),
        const _CellCaption('14px'),
        _item(
          layout: MSXDescriptionLayout.left,
          underline: true,
        ),
        const _CellCaption('Underline'),
        _label(context, 'Right'),
        _item(
          size: MSXDescriptionSize.xSmall,
          layout: MSXDescriptionLayout.right,
        ),
        const _CellCaption('10px'),
        _item(
          size: MSXDescriptionSize.small,
          layout: MSXDescriptionLayout.right,
        ),
        const _CellCaption('12px'),
        _item(layout: MSXDescriptionLayout.right),
        const _CellCaption('14px'),
        _item(
          size: MSXDescriptionSize.small,
          layout: MSXDescriptionLayout.right,
          countdown: true,
        ),
        const _CellCaption('12px + Countdown'),
        _label(context, 'Underline'),
        _item(
          size: MSXDescriptionSize.small,
          layout: MSXDescriptionLayout.left,
        ),
        const _CellCaption('False'),
        _item(
          size: MSXDescriptionSize.small,
          layout: MSXDescriptionLayout.left,
          underline: true,
        ),
        const _CellCaption('True'),
        _item(
          leftText: 'Subtext',
          layout: MSXDescriptionLayout.up,
          underline: true,
        ),
        const _CellCaption('Up · True'),
        _label(context, 'Countdown'),
        _item(size: MSXDescriptionSize.small),
        const _CellCaption('False'),
        _item(
          size: MSXDescriptionSize.small,
          countdown: true,
        ),
        const _CellCaption('True'),
        _label(context, '模块'),
        const MSXDescriptionLeft(text: 'Left text'),
        const _CellCaption('Left'),
        const MSXDescriptionRight(text: 'Right text'),
        const _CellCaption('Right'),
        const MSXDescriptionLeft(text: 'Subtext'),
        const _CellCaption('Up'),
        _label(context, '变量'),
        _item(leftPrefix: true, leftSuffix: true),
        const _CellCaption('Left · Prefix + Suffix'),
        _item(
          avatar: true,
          coin: true,
          prefixTag: 'New',
          suffixTag: 'New',
          rightPrefix: true,
          rightSuffix: true,
          rightInfo: true,
        ),
        const _CellCaption('Right · Avatar / Coin / Tag / Icon'),
        _item(
          leftText: 'Subtext',
          layout: MSXDescriptionLayout.up,
          leftPrefix: true,
          leftSuffix: true,
        ),
        const _CellCaption('Up · Prefix + Suffix'),
        _label(context, '使用规范'),
        _item(),
        const _CellCaption('Available'),
        _item(countdown: true),
        const _CellCaption('Countdown'),
        _label(context, '点击热区'),
        _item(
          onTap: () => _setResult('Description · 整行'),
        ),
        const _CellCaption('整行'),
        _item(
          onTap: () => _setResult('Description · 整行'),
          onLeftInfoTap: () => _setResult('Description · Info'),
          onArrowTap: () => _setResult('Description · Arrow'),
        ),
        const _CellCaption('整行 / Info / Arrow'),
      ],
    );
  }
}

// ============================================================
// Empty 空状态
// ============================================================

/// Empty 分类页：默认 / Type / Size / Variants / 双按钮 / 热区
class _EmptyPage extends StatefulWidget {
  const _EmptyPage();

  @override
  State<_EmptyPage> createState() => _EmptyPageState();
}

class _EmptyPageState extends State<_EmptyPage> {
  String _lastResult = '尚未操作';

  void _setResult(String text) {
    if (!mounted) return;
    setState(() => _lastResult = text);
  }

  /// 展示页示例数据，组件本身不内置这些文案
  MSXEmpty _item({
    MSXEmptyType type = MSXEmptyType.order,
    MSXEmptySize size = MSXEmptySize.large,
    bool showTitle = true,
    bool showDescription = true,
    bool showButton = true,
    String title = 'No Data',
    String description =
        'No Data This is a descriptive text for an empty state',
    String buttonLabel = 'Button',
    String? secondaryButtonLabel,
    MSXGeneralButtonStyle buttonStyle = MSXGeneralButtonStyle.secondary,
    VoidCallback? onButtonTap,
    VoidCallback? onSecondaryButtonTap,
  }) {
    return MSXEmpty(
      type: type,
      size: size,
      showTitle: showTitle,
      showDescription: showDescription,
      showButton: showButton,
      title: title,
      description: description,
      buttonLabel: buttonLabel,
      secondaryButtonLabel: secondaryButtonLabel,
      buttonStyle: buttonStyle,
      onButtonTap: onButtonTap,
      onSecondaryButtonTap: onSecondaryButtonTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    // 按指南顺序：默认、Type、Size、Variants、双按钮、使用规范、热区
    return _DemoScaffold(
      title: 'Empty 空状态',
      children: [
        Text('最近操作：$_lastResult', style: colors.textSecond.s12W400),
        _label(context, '默认样式'),
        _item(),
        _label(context, 'Type'),
        _item(),
        const _CellCaption('无订单'),
        _item(
          type: MSXEmptyType.search,
          title: 'No results found',
          description:
              'No results found This is a descriptive text for an empty state',
        ),
        const _CellCaption('无搜索结果'),
        _item(
          type: MSXEmptyType.wallet,
          title: 'Wallet with no assets',
          description: 'Wallet with no assets This is a descriptive text',
        ),
        const _CellCaption('无资产'),
        _item(
          type: MSXEmptyType.service,
          title: 'No community',
          description: 'No people Group This is a descriptive text',
        ),
        const _CellCaption('无服务'),
        _item(
          type: MSXEmptyType.network,
          title: 'No connection',
          description: 'The network is not awesome, please refresh again',
        ),
        const _CellCaption('无网络'),
        _label(context, 'Size'),
        _item(),
        const _CellCaption('96px'),
        _item(size: MSXEmptySize.small),
        const _CellCaption('56px'),
        _label(context, 'Variants'),
        _item(),
        const _CellCaption('Title + Description + Button'),
        _item(showDescription: false),
        const _CellCaption('Title'),
        _item(showTitle: false),
        const _CellCaption('Description'),
        _item(showButton: false),
        const _CellCaption('Button False'),
        _label(context, '按钮'),
        _item(),
        const _CellCaption('Single · Secondary'),
        _item(buttonStyle: MSXGeneralButtonStyle.primary),
        const _CellCaption('Single · Primary · 强引导'),
        _item(
          secondaryButtonLabel: 'Button',
        ),
        const _CellCaption('Double · 20px'),
        _label(context, '使用规范'),
        _item(),
        const _CellCaption('Available'),
        _item(showButton: false),
        const _CellCaption('无按钮'),
        _label(context, '点击热区'),
        _item(
          onButtonTap: () => _setResult('Empty · Button'),
        ),
        const _CellCaption('单按钮'),
        _item(
          secondaryButtonLabel: 'Cancel',
          buttonLabel: 'Confirm',
          onSecondaryButtonTap: () => _setResult('Empty · Secondary'),
          onButtonTap: () => _setResult('Empty · Primary'),
        ),
        const _CellCaption('双按钮'),
      ],
    );
  }
}

// ============================================================
// NumberView 数值显示
// ============================================================

/// NumberView 分类页：默认 / Type / Position / Size / Subtext / Final
class _NumberViewPage extends StatefulWidget {
  const _NumberViewPage();

  @override
  State<_NumberViewPage> createState() => _NumberViewPageState();
}

class _NumberViewPageState extends State<_NumberViewPage> {
  String _lastResult = '尚未操作';
  bool _hidden = false;

  void _setResult(String text) {
    if (!mounted) return;
    setState(() => _lastResult = text);
  }

  /// 展示页示例数据，组件本身不内置这些文案
  MSXNumberView _item({
    MSXNumberViewType type = MSXNumberViewType.subtitleFirst,
    MSXNumberViewAlign align = MSXNumberViewAlign.left,
    MSXNumberViewSize size = MSXNumberViewSize.s24,
    String value = '86,139.52',
    String suffix = 'USDT',
    String subtitle = 'Subtitle',
    bool showSubtitle = true,
    bool showSuffix = true,
    bool showIcon = false,
    bool underline = false,
    bool hidden = false,
    VoidCallback? onIconTap,
  }) {
    return MSXNumberView(
      type: type,
      align: align,
      size: size,
      value: value,
      suffix: suffix,
      subtitle: subtitle,
      showSubtitle: showSubtitle,
      showSuffix: showSuffix,
      showIcon: showIcon,
      underline: underline,
      hidden: hidden,
      onIconTap: onIconTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    // 按指南顺序：默认、类型、对齐、字号、辅助模块、末尾状态、间距、热区
    return _DemoScaffold(
      title: 'NumberView 数值显示',
      children: [
        Text('最近操作：$_lastResult', style: colors.textSecond.s12W400),
        _label(context, '默认样式'),
        _item(),
        const _CellCaption('上轻下重 · 24px · Left'),
        _label(context, 'Type'),
        _item(),
        const _CellCaption('上轻下重'),
        _item(type: MSXNumberViewType.valueFirst),
        const _CellCaption('上重下轻'),
        _label(context, 'Position'),
        _item(),
        const _CellCaption('Left'),
        _item(align: MSXNumberViewAlign.middle),
        const _CellCaption('Middle'),
        _item(align: MSXNumberViewAlign.right),
        const _CellCaption('Right'),
        _label(context, 'Size'),
        _item(size: MSXNumberViewSize.s14),
        const _CellCaption('14px'),
        _item(size: MSXNumberViewSize.s16),
        const _CellCaption('16px'),
        _item(size: MSXNumberViewSize.s18),
        const _CellCaption('18px'),
        _item(size: MSXNumberViewSize.s20),
        const _CellCaption('20px'),
        _item(),
        const _CellCaption('24px'),
        _item(size: MSXNumberViewSize.s28),
        const _CellCaption('28px'),
        _item(size: MSXNumberViewSize.s32),
        const _CellCaption('32px'),
        _item(size: MSXNumberViewSize.s38),
        const _CellCaption('38px'),
        _item(size: MSXNumberViewSize.s56),
        const _CellCaption('56px'),
        _label(context, '辅助模块'),
        _item(),
        const _CellCaption('Icon=no'),
        _item(showIcon: true, onIconTap: () => _setResult('NumberView · Show')),
        const _CellCaption('Icon=yes'),
        _item(),
        const _CellCaption('Line=no'),
        _item(underline: true),
        const _CellCaption('Line=yes'),
        _label(context, '末尾状态'),
        _item(showIcon: true, onIconTap: () => _setResult('NumberView · Show')),
        const _CellCaption('hide=no'),
        _item(
          showIcon: true,
          hidden: true,
          onIconTap: () => _setResult('NumberView · Hide'),
        ),
        const _CellCaption('hide=yes'),
        _label(context, '使用规范'),
        _item(),
        const _CellCaption('副标题与数值间距 0 · 数值与 USDT 间距 4'),
        _label(context, '点击热区'),
        _item(
          showIcon: true,
          hidden: _hidden,
          onIconTap: () {
            setState(() => _hidden = !_hidden);
            _setResult(_hidden ? 'NumberView · Hide' : 'NumberView · Show');
          },
        ),
        const _CellCaption('仅 14 显隐图标可点'),
      ],
    );
  }
}

// ============================================================
// Progress 进度条
// ============================================================

/// Progress 分类页：默认 / Type / 线性 / 环形 / 间距
class _ProgressPage extends StatelessWidget {
  const _ProgressPage();

  /// 展示页示例数据，组件本身不内置这些文案
  Widget _item({
    MSXProgressType type = MSXProgressType.line,
    MSXProgressLineSize lineSize = MSXProgressLineSize.xSmall,
    MSXProgressRoundSize roundSize = MSXProgressRoundSize.medium,
    MSXProgressVariant variant = MSXProgressVariant.standard,
    double value = 0.25,
    String? label = '25%',
    String? leftLabel,
    String? rightLabel,
    bool showText = true,
  }) {
    final progress = MSXProgress(
      type: type,
      lineSize: lineSize,
      roundSize: roundSize,
      variant: variant,
      value: value,
      label: label,
      leftLabel: leftLabel,
      rightLabel: rightLabel,
      showText: showText,
    );
    if (type == MSXProgressType.round) {
      return progress;
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: MSXUIConstants.spacing8),
      child: progress,
    );
  }

  @override
  Widget build(BuildContext context) {
    // 按指南顺序：默认、类型、线性进度、环形进度、间距
    return _DemoScaffold(
      title: 'Progress 进度条',
      children: [
        _label(context, '默认样式'),
        _item(),
        const _CellCaption('Line · 4px · Text'),
        _label(context, 'Type'),
        _item(),
        const _CellCaption('Line'),
        Center(
          child: _item(
            type: MSXProgressType.round,
            label: '10',
            value: 0.1,
          ),
        ),
        const _CellCaption('Round'),
        _label(context, '线性进度'),
        _item(),
        const _CellCaption('4px / Text'),
        _item(
          variant: MSXProgressVariant.trade,
          value: 0.64,
          leftLabel: 'L 64%',
          rightLabel: '36% S',
        ),
        const _CellCaption('4px / Trade'),
        _item(
          variant: MSXProgressVariant.web3,
          value: 0.5,
          showText: false,
        ),
        const _CellCaption('6px / Web3'),
        _item(showText: false),
        const _CellCaption('4px'),
        _label(context, '环形进度'),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _item(
              type: MSXProgressType.round,
              roundSize: MSXProgressRoundSize.medium,
              value: 0.1,
              label: '10',
            ),
            _item(
              type: MSXProgressType.round,
              roundSize: MSXProgressRoundSize.large,
              value: 0.2,
              label: '1/5',
            ),
          ],
        ),
        const _CellCaption('32px · 56px'),
        _label(context, '使用规范'),
        _item(),
        const _CellCaption('宽 343 · 条与文案间距 4'),
      ],
    );
  }
}

// ============================================================
// Tag 标签
// ============================================================

/// Tag 分类页：默认 / Type / State / 附加 / 使用规范
class _TagPage extends StatelessWidget {
  const _TagPage();

  Widget _icon(String asset, Color color, double size) {
    return SvgPicture.asset(
      asset,
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );
  }

  Widget _row(List<Widget> children, {double gap = MSXUIConstants.spacing4}) {
    return Wrap(
      spacing: gap,
      runSpacing: MSXUIConstants.spacing8,
      children: children,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final edit = _icon(
      'assets/images/icon/edit_simple_line.svg',
      colors.textFirst,
      12,
    );
    final fall = _icon('assets/images/icon/fall.svg', colors.colorBlack, 12);
    final fire = SvgPicture.asset(
      'assets/images/icon/hot.svg',
      width: 12,
      height: 12,
    );

    // 按指南顺序：默认、类型、状态、附加属性、文案搭配与间距
    return _DemoScaffold(
      title: 'Tag 标签',
      children: [
        _label(context, '默认样式'),
        const MSXTag(label: 'Tag'),
        const _CellCaption('通用 · 16 · Black'),
        _label(context, 'Type'),
        _row(const [
          MSXTag(label: 'Tag'),
          MSXTag(type: MSXTagType.primary, label: 'New/Hot'),
          MSXTag(
            type: MSXTagType.pd,
            size: MSXTagSize.medium,
            pdStyle: MSXTagPdStyle.rise,
            label: 'BTC',
            secondaryLabel: '+0.34%',
          ),
          MSXTag(
            type: MSXTagType.trade,
            color: MSXTagColor.red,
            label: 'Sell',
          ),
        ]),
        const _CellCaption('通用 · Primary · 涨跌 · 买卖'),
        _label(context, '通用 Color / Size / Weight'),
        _row(const [
          MSXTag(color: MSXTagColor.black, label: 'Tag'),
          MSXTag(color: MSXTagColor.brand, label: 'Tag'),
          MSXTag(color: MSXTagColor.red, label: 'Tag'),
          MSXTag(color: MSXTagColor.green, label: 'Tag'),
          MSXTag(color: MSXTagColor.orange, label: 'Tag'),
          MSXTag(color: MSXTagColor.gray, label: 'Tag'),
        ]),
        const _CellCaption('16 · 400'),
        _row(const [
          MSXTag(
            size: MSXTagSize.medium,
            weight: MSXTagWeight.medium,
            color: MSXTagColor.black,
            label: 'Tag',
          ),
          MSXTag(
            size: MSXTagSize.medium,
            weight: MSXTagWeight.medium,
            color: MSXTagColor.brand,
            label: 'Tag',
          ),
          MSXTag(
            size: MSXTagSize.medium,
            weight: MSXTagWeight.medium,
            color: MSXTagColor.red,
            label: 'Tag',
          ),
          MSXTag(
            size: MSXTagSize.medium,
            weight: MSXTagWeight.medium,
            color: MSXTagColor.green,
            label: 'Tag',
          ),
        ]),
        const _CellCaption('20 · 500'),
        _label(context, 'State'),
        _row(const [
          MSXTag(label: 'Tag'),
          MSXTag(enabled: false, label: 'Tag'),
        ]),
        const _CellCaption('Active · Disable'),
        _label(context, '附加属性'),
        _row([
          MSXTag(prefix: edit, label: 'Tag'),
          const MSXTag(showClose: true, label: 'Tag'),
          const MSXTag(
            type: MSXTagType.primary,
            label: 'Bonus',
            coinUrl: 'assets/images/crypto/asset_btc.png',
          ),
          const MSXTag(
            type: MSXTagType.pd,
            size: MSXTagSize.medium,
            pdStyle: MSXTagPdStyle.fall,
            label: 'BTC',
            secondaryLabel: '-0.34%',
          ),
        ]),
        const _CellCaption('Icon · Close · Coin · 涨跌'),
        _row([
          const MSXTag(showInfo: true, label: 'Tag'),
          const MSXTag(showDash: true, label: 'Tag'),
          MSXTag(
            type: MSXTagType.primary,
            prefix: fall,
            label: 'New/Hot',
          ),
          MSXTag(
            type: MSXTagType.primary,
            label: 'New/Hot',
            suffix: fall,
          ),
        ]),
        const _CellCaption('Info · Dash · Primary 前后缀'),
        _label(context, 'Primary Size'),
        _row([
          const MSXTag(
            type: MSXTagType.primary,
            size: MSXTagSize.xSmall,
            label: 'New/Hot',
          ),
          const MSXTag(type: MSXTagType.primary, label: 'New/Hot'),
          const MSXTag(
            type: MSXTagType.primary,
            size: MSXTagSize.medium,
            label: 'New/Hot',
          ),
        ]),
        const _CellCaption('14 · 16 · 20'),
        _label(context, '涨跌'),
        _row(const [
          MSXTag(type: MSXTagType.pd, pdStyle: MSXTagPdStyle.greenUp),
          MSXTag(type: MSXTagType.pd, pdStyle: MSXTagPdStyle.redDown),
          MSXTag(type: MSXTagType.pd, pdStyle: MSXTagPdStyle.redUp),
          MSXTag(type: MSXTagType.pd, pdStyle: MSXTagPdStyle.greenDown),
        ]),
        const _CellCaption('16 箭头'),
        _row(const [
          MSXTag(
            type: MSXTagType.pd,
            size: MSXTagSize.medium,
            pdStyle: MSXTagPdStyle.rise,
            label: 'BTC',
            secondaryLabel: '+0.34%',
          ),
          MSXTag(
            type: MSXTagType.pd,
            size: MSXTagSize.large,
            pdStyle: MSXTagPdStyle.rise,
            label: 'BTC',
            secondaryLabel: '+0.34%',
          ),
          MSXTag(
            type: MSXTagType.pd,
            size: MSXTagSize.medium,
            pdStyle: MSXTagPdStyle.fall,
            label: 'BTC',
            secondaryLabel: '-0.34%',
          ),
        ]),
        const _CellCaption('24 · 28'),
        _label(context, '买卖'),
        _row(const [
          MSXTag(
            type: MSXTagType.trade,
            color: MSXTagColor.red,
            label: 'Sell',
          ),
          MSXTag(
            type: MSXTagType.trade,
            color: MSXTagColor.green,
            label: 'Buy',
          ),
          MSXTag(
            type: MSXTagType.trade,
            size: MSXTagSize.medium,
            weight: MSXTagWeight.medium,
            color: MSXTagColor.red,
            label: 'Sell',
          ),
          MSXTag(
            type: MSXTagType.trade,
            size: MSXTagSize.medium,
            weight: MSXTagWeight.medium,
            color: MSXTagColor.green,
            label: 'Buy',
          ),
        ]),
        const _CellCaption('16 / 20 · 400 / 500'),
        _label(context, '使用规范'),
        _row([
          MSXTag(
            type: MSXTagType.primary,
            prefix: fire,
            label: 'New/Hot',
          ),
          const MSXTag(
            type: MSXTagType.primary,
            label: 'Bonus',
            coinUrl: 'assets/images/crypto/asset_btc.png',
          ),
        ]),
        const _CellCaption('运营火焰 · 币种叠加'),
        _row(
          const [
            MSXTag(label: 'Tag'),
            MSXTag(label: 'Tag'),
          ],
          gap: MSXTagVisual.groupGap16,
        ),
        const _CellCaption('16 组间距 4'),
        _row(
          const [
            MSXTag(size: MSXTagSize.medium, label: 'Tag'),
            MSXTag(size: MSXTagSize.medium, label: 'Tag'),
          ],
          gap: MSXTagVisual.groupGap20,
        ),
        const _CellCaption('20 组间距 8'),
        Row(
          children: [
            Text(
              'This is a helper text',
              style: colors.textFirst.s16W400,
            ),
            const SizedBox(width: MSXTagVisual.labelGap),
            const MSXTag(size: MSXTagSize.medium, label: 'Tag'),
          ],
        ),
        const _CellCaption('标签在文字后，间距 4'),
      ],
    );
  }
}

// ============================================================
// Input 输入框
// ============================================================

/// Input 分类页：默认 / Type / Size / Status / Label / Help / 左右配件
class _InputPage extends StatefulWidget {
  const _InputPage();

  @override
  State<_InputPage> createState() => _InputPageState();
}

class _InputPageState extends State<_InputPage> {
  final _numberController = TextEditingController();
  final _tradeController = TextEditingController(text: '12.5');
  final _passwordController = TextEditingController();
  final _textareaController = TextEditingController();
  var _obscure = true;
  var _leftCoin = 'BTC';
  var _rightUnit = 'USDT';
  var _country = '+86';

  static const _coinOptions = [
    MSXInputOption(value: 'BTC', label: 'BTC'),
    MSXInputOption(value: 'ETH', label: 'ETH'),
    MSXInputOption(value: 'SOL', label: 'SOL'),
  ];
  static const _unitOptions = [
    MSXInputOption(value: 'USDT', label: 'USDT'),
    MSXInputOption(value: 'USDC', label: 'USDC'),
  ];
  static const _maxAmount = '1000';

  @override
  void dispose() {
    _numberController.dispose();
    _tradeController.dispose();
    _passwordController.dispose();
    _textareaController.dispose();
    super.dispose();
  }

  Widget _icon(String asset, Color color, double size) {
    return SvgPicture.asset(
      asset,
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );
  }

  Widget _coin() {
    return ClipOval(
      child: Image.asset(
        'assets/images/crypto/asset_btc.png',
        width: MSXUIConstants.px_20,
        height: MSXUIConstants.px_20,
        fit: BoxFit.cover,
      ),
    );
  }

  Widget _flag([String code = 'CN']) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(MSXUIConstants.px_12),
      child: Image.asset(
        code == 'US'
            ? 'assets/images/country/US.png'
            : 'assets/images/country/CN.png',
        width: MSXInputVisual.flagSize,
        height: MSXInputVisual.flagSize,
        fit: BoxFit.cover,
      ),
    );
  }

  List<MSXInputOption> get _countryOptions => [
        MSXInputOption(value: '+86', label: '+86', leading: _flag('CN')),
        MSXInputOption(value: '+1', label: '+1', leading: _flag('US')),
      ];

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final edit = _icon(
      MSXInputVisual.editAsset,
      colors.textFirst,
      MSXUIConstants.px_20,
    );

    // 按设计稿顺序：默认、形态、尺寸、状态、标题、辅助、左右配件
    return _DemoScaffold(
      title: 'Input 输入框',
      children: [
        _label(context, '默认样式'),
        const MSXInput(
          label: '标题',
          hint: '请输入',
          helper: '辅助说明',
        ),
        const _CellCaption('通用 · 48'),
        _label(context, 'Type'),
        const MSXInput(
          hint: '请输入',
        ),
        const _CellCaption('普通输入框'),
        MSXInput(
          type: MSXInputType.number,
          controller: _numberController,
          hint: '0',
          min: 0,
          max: 10,
        ),
        const _CellCaption('数字输入框 · 0–10'),
        const MSXInput(
          type: MSXInputType.trade,
          hint: '价格',
        ),
        const _CellCaption('交易输入框 · 空'),
        MSXInput(
          type: MSXInputType.trade,
          controller: _tradeController,
          hint: '价格',
          tradeHint: '价格',
        ),
        const _CellCaption('交易输入框 · 已填写'),
        MSXInput(
          type: MSXInputType.login,
          hint: '手机号',
          leftStyle: MSXInputLeftStyle.iconDropdown,
          leftOptions: _countryOptions,
          leftValue: _country,
          onLeftChanged: (option) => setState(() => _country = option.value),
        ),
        const _CellCaption('登录输入框 · 手机号'),
        MSXInput(
          type: MSXInputType.login,
          controller: _passwordController,
          hint: '密码',
          obscureText: _obscure,
          showObscure: true,
          onObscureTap: () => setState(() => _obscure = !_obscure),
        ),
        const _CellCaption('登录输入框 · 密码'),
        MSXInput(
          type: MSXInputType.textarea,
          controller: _textareaController,
          hint: '请输入描述',
          maxLength: 100,
        ),
        const _CellCaption('富文本输入框'),
        _label(context, 'Size'),
        const MSXInput(
          hint: '请输入',
        ),
        const _CellCaption('48'),
        const MSXInput(
          size: MSXInputSize.medium,
          hint: '请输入',
        ),
        const _CellCaption('40'),
        const MSXInput(
          size: MSXInputSize.small,
          hint: '请输入',
        ),
        const _CellCaption('32'),
        _label(context, 'Status'),
        const MSXInput(
          hint: '请输入',
        ),
        const _CellCaption('Default'),
        const MSXInput(
          hint: '请输入',
          errorText: '格式不正确',
        ),
        const _CellCaption('Error'),
        const MSXInput(
          enabled: false,
          hint: '不可输入',
        ),
        const _CellCaption('Disable'),
        _label(context, 'Label'),
        const MSXInput(
          label: '标题',
          labelRequired: true,
          hint: '请输入',
        ),
        const _CellCaption('必填'),
        const MSXInput(
          label: '标题',
          labelInfo: true,
          hint: '请输入',
        ),
        const _CellCaption('标题说明'),
        const MSXInput(
          label: '标题',
          labelDescription: '补充说明',
          hint: '请输入',
        ),
        const _CellCaption('标题描述'),
        const MSXInput(
          label: '标题',
          labelSuffix: '操作',
          hint: '请输入',
        ),
        const _CellCaption('LabelSuffix'),
        _label(context, 'Help'),
        const MSXInput(
          hint: '请输入',
          helper: '辅助说明',
        ),
        const _CellCaption('默认'),
        const MSXInput(
          hint: '请输入',
          helper: '辅助说明',
          helperInfo: true,
        ),
        const _CellCaption('带说明'),
        const MSXInput(
          hint: '请输入',
          helper: '可用额度',
          helperDescription: '1,000',
        ),
        const _CellCaption('带数值'),
        const MSXInput(
          hint: '请输入',
          helper: '辅助说明',
          helperAction: '操作',
        ),
        const _CellCaption('带操作'),
        const MSXInput(
          hint: '请输入',
          helper: '辅助说明',
          helperUnderline: true,
        ),
        const _CellCaption('下划线'),
        _label(context, '左侧样式'),
        MSXInput(
          hint: '请输入',
          leftStyle: MSXInputLeftStyle.icon,
          leftIcon: _coin(),
        ),
        const _CellCaption('Icon'),
        MSXInput(
          hint: '请输入',
          leftStyle: MSXInputLeftStyle.dropdown,
          leftOptions: _coinOptions,
          leftValue: _leftCoin,
          onLeftChanged: (option) => setState(() => _leftCoin = option.value),
        ),
        const _CellCaption('Dropdown'),
        MSXInput(
          hint: '请输入',
          leftStyle: MSXInputLeftStyle.iconDropdown,
          leftIcon: _coin(),
          leftOptions: _coinOptions,
          leftValue: _leftCoin,
          onLeftChanged: (option) => setState(() => _leftCoin = option.value),
        ),
        const _CellCaption('Icon + Dropdown'),
        MSXInput(
          type: MSXInputType.number,
          hint: '0',
          min: 0,
          max: 10,
          leftStyle: MSXInputLeftStyle.dropdown,
          leftOptions: _coinOptions,
          leftValue: _leftCoin,
          onLeftChanged: (option) => setState(() => _leftCoin = option.value),
        ),
        const _CellCaption('下拉 + 加减 · 0–10'),
        _label(context, '右侧样式'),
        MSXInput(
          hint: '请输入',
          rightStyle: MSXInputRightStyle.icon,
          rightIcon: edit,
        ),
        const _CellCaption('Icon'),
        MSXInput(
          hint: '请输入',
          rightStyle: MSXInputRightStyle.dualIcon,
          rightIcon: edit,
          rightSecondIcon: edit,
        ),
        const _CellCaption('双 Icon'),
        const MSXInput(
          hint: '请输入',
          rightStyle: MSXInputRightStyle.text,
          rightText: 'USDT',
        ),
        const _CellCaption('Text'),
        const MSXInput(
          hint: '请输入',
          rightStyle: MSXInputRightStyle.textButton,
          rightButton: '全部',
          maxValue: _maxAmount,
        ),
        const _CellCaption('Text Button'),
        MSXInput(
          hint: '请输入',
          rightStyle: MSXInputRightStyle.dropdown,
          rightOptions: _unitOptions,
          rightValue: _rightUnit,
          onRightChanged: (option) => setState(() => _rightUnit = option.value),
        ),
        const _CellCaption('Dropdown'),
        MSXInput(
          hint: '请输入',
          rightStyle: MSXInputRightStyle.buttonDropdown,
          rightButton: '全部',
          maxValue: _maxAmount,
          rightOptions: _unitOptions,
          rightValue: _rightUnit,
          onRightChanged: (option) => setState(() => _rightUnit = option.value),
        ),
        const _CellCaption('Button + Dropdown'),
        MSXInput(
          hint: '请输入',
          rightStyle: MSXInputRightStyle.textIcon,
          rightText: 'USDT',
          rightIcon: edit,
        ),
        const _CellCaption('Text + Icon'),
        const MSXInput(
          hint: '请输入',
          rightStyle: MSXInputRightStyle.textTextButton,
          rightText: 'USDT',
          rightButton: '全部',
          maxValue: _maxAmount,
        ),
        const _CellCaption('Text + Text Button'),
        const MSXInput(
          hint: '0',
          min: 0,
          max: 10,
          rightStyle: MSXInputRightStyle.stepper,
        ),
        const _CellCaption('箭头 · 0–10'),
        const MSXInput(
          hint: '0',
          min: 0,
          max: 10,
          rightStyle: MSXInputRightStyle.textStepper,
          rightText: 'USDT',
        ),
        const _CellCaption('文字 + 箭头 · 0–10'),
        const MSXInput(
          hint: '0',
          min: 0,
          max: 10,
          rightStyle: MSXInputRightStyle.buttonStepper,
          rightButton: 'Max',
          maxValue: _maxAmount,
        ),
        const _CellCaption('按钮 + 箭头 · 0–10'),
      ],
    );
  }
}

// ============================================================
// NumberInput 数字输入框（6 格验证码 / PIN）
// ============================================================

/// NumberInput 分类页：明文、密文、粘贴/清空，对应安全验证页的 MSXPinputExample
class _NumberInputPage extends StatefulWidget {
  const _NumberInputPage();

  @override
  State<_NumberInputPage> createState() => _NumberInputPageState();
}

class _NumberInputPageState extends State<_NumberInputPage> {
  final _plainKey = GlobalKey<MSXPinputExampleState>();
  final _obscureKey = GlobalKey<MSXPinputExampleState>();
  var _plainCode = '';
  var _obscureCode = '';

  Future<void> _pasteInto(GlobalKey<MSXPinputExampleState> key) async {
    final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
    if (text == null) {
      return;
    }
    final digits = text.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) {
      return;
    }
    key.currentState?.pasteFromButton(
      digits.length > 6 ? digits.substring(0, 6) : digits,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    // 验证码格子区：复用业务页 MSXPinputExample，附带粘贴、清空和当前值
    return _DemoScaffold(
      title: 'NumberInput 数字输入框',
      children: [
        _label(context, '默认 · 6 位明文'),
        MSXPinputExample(
          key: _plainKey,
          onChanage: (value) => setState(() => _plainCode = value),
          onCompleted: (value) => setState(() => _plainCode = value),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            InkWell(
              onTap: () => _pasteInto(_plainKey),
              child: Text('粘贴', style: colors.main.s14W500),
            ),
            const SizedBox(width: 16),
            InkWell(
              onTap: () {
                _plainKey.currentState?.cleanAllCode();
                setState(() => _plainCode = '');
              },
              child: Text('清空', style: colors.textSecond.s14W500),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          _plainCode.isEmpty ? '未输入' : '当前值：$_plainCode',
          style: colors.textThird.s12W400,
        ),
        const _CellCaption('安全验证 / 谷歌验证码'),
        _label(context, '密文 · 支付密码'),
        MSXPinputExample(
          key: _obscureKey,
          obscureText: true,
          onChanage: (value) => setState(() => _obscureCode = value),
          onCompleted: (value) => setState(() => _obscureCode = value),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            InkWell(
              onTap: () => _pasteInto(_obscureKey),
              child: Text('粘贴', style: colors.main.s14W500),
            ),
            const SizedBox(width: 16),
            InkWell(
              onTap: () {
                _obscureKey.currentState?.cleanAllCode();
                setState(() => _obscureCode = '');
              },
              child: Text('清空', style: colors.textSecond.s14W500),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          _obscureCode.isEmpty ? '未输入' : '已输入 ${_obscureCode.length} 位',
          style: colors.textThird.s12W400,
        ),
        const _CellCaption('obscureText=true'),
      ],
    );
  }
}

// ============================================================
// Search 搜索框
// ============================================================

/// Search 分类页：默认 / Status / Size / Cancel / Scan / 交互
class _SearchPage extends StatefulWidget {
  const _SearchPage();

  @override
  State<_SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<_SearchPage> {
  final _typingController = TextEditingController(text: 'Text field');
  final _completedController = TextEditingController(text: 'Text field');
  final _liveController = TextEditingController();
  var _lastResult = '无';

  @override
  void dispose() {
    _typingController.dispose();
    _completedController.dispose();
    _liveController.dispose();
    super.dispose();
  }

  Widget _box(Widget child) {
    return Align(
      alignment: Alignment.centerLeft,
      child: SizedBox(width: MSXSearchVisual.fieldWidth, child: child),
    );
  }

  void _setResult(String value) => setState(() => _lastResult = value);

  @override
  Widget build(BuildContext context) {
    // 按指南顺序：默认、状态、尺寸、变量、使用规范、可输入示例
    return _DemoScaffold(
      title: 'Search 搜索框',
      children: [
        Text('最近操作：$_lastResult', style: context.cvColors().textSecond.s12W400),
        _label(context, '默认样式'),
        _box(const MSXSearch(hint: '搜索')),
        const _CellCaption('Status=默认 · Size=40 · Cancel=False · Scan=False'),
        _label(context, '状态'),
        _box(const MSXSearch(hint: '搜索')),
        const _CellCaption('默认'),
        _box(const MSXSearch(hint: '搜索')),
        const _CellCaption('点击 · 点按后进入'),
        _box(
          MSXSearch(
            controller: _typingController,
            hint: '搜索',
          ),
        ),
        const _CellCaption('输入中 · 点按后显示清除'),
        _box(
          MSXSearch(
            controller: _completedController,
            hint: '搜索',
          ),
        ),
        const _CellCaption('输入完成'),
        _label(context, '尺寸'),
        _box(const MSXSearch(hint: '搜索')),
        const _CellCaption('Size=40'),
        _box(
          const MSXSearch(
            size: MSXSearchSize.medium,
            hint: '搜索',
          ),
        ),
        const _CellCaption('Size=32'),
        _label(context, '变量'),
        _box(
          const MSXSearch(
            hint: '搜索',
            showCancel: true,
            cancelText: '取消',
          ),
        ),
        const _CellCaption('Cancel=True'),
        _box(
          const MSXSearch(
            hint: '搜索',
            showScan: true,
          ),
        ),
        const _CellCaption('Scan=True'),
        _box(
          const MSXSearch(
            hint: '搜索',
            showCancel: true,
            cancelText: '取消',
            showScan: true,
          ),
        ),
        const _CellCaption('Cancel=True · Scan=True'),
        _label(context, '使用规范'),
        _box(const MSXSearch(hint: '搜索')),
        const _CellCaption('宽 358 · 高 40/32 · Padding 12 · 图标 20 · 间距 6'),
        _label(context, '交互'),
        _box(
          MSXSearch(
            controller: _liveController,
            hint: '搜索',
            showCancel: true,
            cancelText: '取消',
            showScan: true,
            onChanged: (value) => _setResult(
              value.isEmpty ? '已清空' : '搜索：$value',
            ),
            onSubmitted: (value) => _setResult('提交：$value'),
            onClear: () => _setResult('清除'),
            onCancel: () => _setResult('取消'),
            onScan: () => _setResult('扫一扫'),
          ),
        ),
        const _CellCaption('输入中替换扫一扫为清除 · 取消退出并清空'),
      ],
    );
  }
}
// ============================================================
// Slider 滑动条
// ============================================================

/// Slider 分类页：默认 / Style / Percentage / Steps / 交互
class _SliderPage extends StatefulWidget {
  const _SliderPage();

  @override
  State<_SliderPage> createState() => _SliderPageState();
}

class _SliderPageState extends State<_SliderPage> {
  var _defaultValue = 0.5;
  var _textValue = 0.5;
  var _tooltipValue = 0.5;

  Widget _box(Widget child) {
    return Align(
      alignment: Alignment.centerLeft,
      child: SizedBox(width: MSXSliderVisual.width, child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 按指南顺序：默认、Style、Percentage、Steps、可拖动示例
    return _DemoScaffold(
      title: 'Slider 滑动条',
      children: [
        _label(context, '默认样式'),
        _box(const MSXSlider()),
        const _CellCaption('Default · 0% · Steps=5'),
        _label(context, 'Style'),
        _box(const MSXSlider(value: 0.5)),
        const _CellCaption('Default'),
        _box(const MSXSlider(style: MSXSliderStyle.text, value: 0.5)),
        const _CellCaption('Text'),
        _box(const MSXSlider(style: MSXSliderStyle.tooltip, value: 0.5)),
        const _CellCaption('Tooltip'),
        _label(context, 'Percentage'),
        _box(const MSXSlider(value: 0)),
        const _CellCaption('0%'),
        _box(const MSXSlider(value: 0.25)),
        const _CellCaption('25%'),
        _box(const MSXSlider(value: 0.5)),
        const _CellCaption('50%'),
        _box(const MSXSlider(value: 0.75)),
        const _CellCaption('75%'),
        _box(const MSXSlider(value: 1)),
        const _CellCaption('100%'),
        _label(context, 'Steps'),
        _box(
          const MSXSlider(
            style: MSXSliderStyle.text,
            value: 0.5,
            steps: 3,
          ),
        ),
        const _CellCaption('Steps=3'),
        _box(
          const MSXSlider(
            style: MSXSliderStyle.text,
            value: 0.5,
            steps: 5,
          ),
        ),
        const _CellCaption('Steps=5'),
        _label(context, '交互'),
        _box(
          MSXSlider(
            value: _defaultValue,
            onChanged: (value) => setState(() => _defaultValue = value),
          ),
        ),
        const _CellCaption('Default · 拖动吸附 5 档'),
        _box(
          MSXSlider(
            style: MSXSliderStyle.text,
            value: _textValue,
            onChanged: (value) => setState(() => _textValue = value),
          ),
        ),
        const _CellCaption('Text · 档位文案随进度'),
        _box(
          MSXSlider(
            style: MSXSliderStyle.tooltip,
            value: _tooltipValue,
            onChanged: (value) => setState(() => _tooltipValue = value),
          ),
        ),
        const _CellCaption('Tooltip · 当前值气泡'),
        _label(context, '使用规范'),
        _box(const MSXSlider(value: 0)),
        const _CellCaption('宽 240 · 当前节点 10 · 其余 6 · 轨道 1.5'),
      ],
    );
  }
}

// ============================================================
// Stepper 步进器
// ============================================================

/// Stepper 分类页：默认 / Status / Size / Label / Helper / 交互
class _StepperPage extends StatefulWidget {
  const _StepperPage();

  @override
  State<_StepperPage> createState() => _StepperPageState();
}

class _StepperPageState extends State<_StepperPage> {
  num? _value = 10;
  num? _stepTenth = 0.1;
  num? _stepHundredth = 0.01;

  Widget _box(Widget child) {
    return Align(
      alignment: Alignment.centerLeft,
      child: SizedBox(width: MSXStepperVisual.width, child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 按指南顺序：默认、状态、尺寸、标题/辅助、可加减与步长示例
    return _DemoScaffold(
      title: 'Stepper 步进器',
      children: [
        _label(context, '默认样式'),
        _box(
          const MSXStepper(
            min: -20,
            max: 20,
            hint: '-20~20',
            unit: '%',
          ),
        ),
        const _CellCaption('Normal · Large-48px'),
        _label(context, 'Status'),
        _box(
          const MSXStepper(
            min: -20,
            max: 20,
            hint: '-20~20',
            unit: '%',
          ),
        ),
        const _CellCaption('Normal'),
        _box(
          const MSXStepper(
            value: 10,
            fractionDigits: 2,
            unit: '%',
          ),
        ),
        const _CellCaption('Finished'),
        _box(
          const MSXStepper(
            value: 10,
            fractionDigits: 2,
            unit: '%',
            errorText: 'Error',
          ),
        ),
        const _CellCaption('Error'),
        _box(
          const MSXStepper(
            value: 10,
            fractionDigits: 2,
            unit: '%',
            enabled: false,
          ),
        ),
        const _CellCaption('Disabled'),
        _label(context, 'Size'),
        _box(
          const MSXStepper(
            min: -20,
            max: 20,
            hint: '-20~20',
            unit: '%',
          ),
        ),
        const _CellCaption('Large-48px'),
        _box(
          const MSXStepper(
            size: MSXStepperSize.medium,
            min: -20,
            max: 20,
            hint: '-20~20',
            unit: '%',
          ),
        ),
        const _CellCaption('Medium-40px'),
        _box(
          const MSXStepper(
            size: MSXStepperSize.small,
            min: -20,
            max: 20,
            hint: '-20~20',
            unit: '%',
          ),
        ),
        const _CellCaption('Small-32px'),
        _label(context, 'Label / Helper'),
        _box(
          const MSXStepper(
            label: 'Label',
            min: -20,
            max: 20,
            hint: '-20~20',
            unit: '%',
          ),
        ),
        const _CellCaption('Label=True'),
        _box(
          const MSXStepper(
            helper: 'Helper text',
            min: -20,
            max: 20,
            hint: '-20~20',
            unit: '%',
          ),
        ),
        const _CellCaption('Helper=True'),
        _label(context, '交互'),
        _box(
          MSXStepper(
            value: _value,
            min: -20,
            max: 20,
            step: 1,
            fractionDigits: 2,
            hint: '-20~20',
            unit: '%',
            onChanged: (value) => setState(() => _value = value),
          ),
        ),
        const _CellCaption('step=1 · 加减吸附 · -20~20'),
        // 步长示例：同一区间下对比 0.1 / 0.01
        _box(
          MSXStepper(
            value: _stepTenth,
            min: -20,
            max: 20,
            step: 0.1,
            hint: '-20~20',
            unit: '%',
            onChanged: (value) => setState(() => _stepTenth = value),
          ),
        ),
        const _CellCaption('step=0.1'),
        _box(
          MSXStepper(
            value: _stepHundredth,
            min: -20,
            max: 20,
            step: 0.01,
            hint: '-20~20',
            unit: '%',
            onChanged: (value) => setState(() => _stepHundredth = value),
          ),
        ),
        const _CellCaption('step=0.01'),
        _label(context, '使用规范'),
        _box(
          const MSXStepper(
            min: -20,
            max: 20,
            hint: '-20~20',
            unit: '%',
          ),
        ),
        const _CellCaption('宽 350 · 48/40/32 · 图标 20/16'),
      ],
    );
  }
}

// ============================================================
// TimePicker 时间选择器
// 展示现有业务封装和底层 Cupertino 滚轮，不新增设计系统组件
// ============================================================

enum _TimePickerDemoMode { date, time, datetime }

/// 现有时间/日期选择器预览：上方固定高度滚轮，下方用按钮打开底部弹窗
class _TimePickerPage extends StatefulWidget {
  const _TimePickerPage();

  @override
  State<_TimePickerPage> createState() => _TimePickerPageState();
}

class _TimePickerPageState extends State<_TimePickerPage> {
  DateTime _selected = DateTime.now();
  _TimePickerDemoMode _mode = _TimePickerDemoMode.date;

  String get _dateFormat {
    switch (_mode) {
      case _TimePickerDemoMode.date:
        return 'yyyy,MM,dd';
      case _TimePickerDemoMode.time:
        return 'HH:mm:ss';
      case _TimePickerDemoMode.datetime:
        return 'yyyy,MM,dd,HH,mm';
    }
  }

  String get _selectedText {
    final y = _selected.year.toString().padLeft(4, '0');
    final m = _selected.month.toString().padLeft(2, '0');
    final d = _selected.day.toString().padLeft(2, '0');
    final h = _selected.hour.toString().padLeft(2, '0');
    final min = _selected.minute.toString().padLeft(2, '0');
    final s = _selected.second.toString().padLeft(2, '0');
    switch (_mode) {
      case _TimePickerDemoMode.date:
        return '$y-$m-$d';
      case _TimePickerDemoMode.time:
        return '$h:$min:$s';
      case _TimePickerDemoMode.datetime:
        return '$y-$m-$d $h:$min';
    }
  }

  /// 与业务入口 showDatePickerForDate 共用设计系统皮肤
  DateTimePickerTheme _pickerTheme(BuildContext context,
      {required bool showTitle}) {
    return msxDateTimePickerTheme(
      context,
      title: 'Title',
      showHeader: showTitle,
      showFooter: showTitle,
    );
  }

  void _onPicked(DateTime dateTime) {
    if (!mounted) return;
    setState(() => _selected = dateTime);
  }

  void _openSheet({
    required String dateFormat,
    DateTimePickerMode pickerMode = DateTimePickerMode.date,
  }) {
    DatePicker.showDatePicker(
      context,
      pickerMode: pickerMode,
      minDateTime: DateTime(2000),
      maxDateTime: DateTime(2100),
      initialDateTime: _selected,
      dateFormat: dateFormat,
      pickerTheme: _pickerTheme(context, showTitle: true),
      barrierColor: context.cvColors().bgMask,
      onConfirm: (dateTime, _) => _onPicked(dateTime),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    // 滚轮本身是竖向滚动，不能再塞进页面 SingleChildScrollView
    return Scaffold(
      backgroundColor: colors.bgFirst,
      appBar: const MSXJCAppBar(title: 'TimePicker 时间选择器'),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Text(
                '最近选择：$_selectedText',
                style: colors.textSecond.s12W400,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Text('内嵌滚轮', style: colors.textThird.s12W400),
            ),
            _modeChips(colors),
            SizedBox(
              height: MSXDatePickerVisual.pickerHeight +
                  MSXDatePickerVisual.pickerPadding.vertical,
              child: DateTimePickerWidget(
                key: ValueKey(_mode),
                minDateTime: DateTime(2000),
                maxDateTime: DateTime(2100),
                initDateTime: _selected,
                dateFormat: _dateFormat,
                pickerTheme: _pickerTheme(context, showTitle: false),
                onChange: (dateTime, _) => _onPicked(dateTime),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
                children: [
                  _label(context, '底部弹窗 · 业务入口'),
                  _sheetButton(
                    'showDatePickerForDate · yyyy,MM,dd',
                    () => showDatePickerForDate(
                      context,
                      title: 'Title',
                      initialDateTime: _selected,
                      onConfirmBlock: (dateTime, _) => _onPicked(dateTime),
                    ),
                  ),
                  _sheetButton(
                    '年月 · yyyy,MM',
                    () => showDatePickerForDate(
                      context,
                      title: 'Title',
                      initialDateTime: _selected,
                      dateFormat: 'yyyy,MM',
                      onConfirmBlock: (dateTime, _) => _onPicked(dateTime),
                    ),
                  ),
                  _label(context, '底部弹窗 · 底层 DatePicker'),
                  _sheetButton(
                    'Time · HH:mm',
                    () => _openSheet(
                      dateFormat: 'HH:mm',
                      pickerMode: DateTimePickerMode.time,
                    ),
                  ),
                  _sheetButton(
                    'Time · HH:mm:ss',
                    () => _openSheet(
                      dateFormat: 'HH:mm:ss',
                      pickerMode: DateTimePickerMode.time,
                    ),
                  ),
                  _sheetButton(
                    'DateTime · yyyy,MM,dd,HH,mm',
                    () => _openSheet(
                      dateFormat: 'yyyy,MM,dd,HH,mm',
                      pickerMode: DateTimePickerMode.datetime,
                    ),
                  ),
                  _label(context, '底部弹窗 · JuCard 定制'),
                  _sheetButton(
                    'JuCard 生日选择器',
                    () => showMSXCardDatePickerWithCustomButtons(
                      context,
                      initialDateTime: _selected,
                      maxDateTime: DateTime.now(),
                      onConfirmBlock: (dateTime, _) => _onPicked(dateTime),
                    ),
                  ),
                  _label(context, '说明'),
                  Text(
                    '现有入口是 showDatePickerForDate，样式已按 TimePicker 设计稿调整。'
                    '选值、范围和回调没变；JuCard 生日选择器仍走自己的皮肤。',
                    style: colors.textThird.s12W400,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _modeChips(MSXColors colors) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Row(
        children: [
          _modeChip(colors, _TimePickerDemoMode.date, 'Date'),
          const SizedBox(width: 8),
          _modeChip(colors, _TimePickerDemoMode.time, 'Time'),
          const SizedBox(width: 8),
          _modeChip(colors, _TimePickerDemoMode.datetime, 'DateTime'),
        ],
      ),
    );
  }

  Widget _modeChip(MSXColors colors, _TimePickerDemoMode mode, String label) {
    final selected = _mode == mode;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _mode = mode),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? colors.bgSecond : colors.bgFirst,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected ? colors.textFirst : colors.borderSubtle,
            ),
          ),
          child: Text(label, style: colors.textFirst.s12W400),
        ),
      ),
    );
  }

  Widget _sheetButton(String title, VoidCallback onTap) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: colors.borderSubtle),
          ),
          child: Text(title, style: colors.textFirst.s14W400),
        ),
      ),
    );
  }
}

// ============================================================
// Upload 上传
// ============================================================

/// Upload 分类页：默认 / 状态 / Label / 使用规范 / 交互
class _UploadPage extends StatefulWidget {
  const _UploadPage();

  @override
  State<_UploadPage> createState() => _UploadPageState();
}

class _UploadPageState extends State<_UploadPage> {
  var _status = MSXUploadStatus.before;
  MemoryImage? _image;
  var _lastResult = '无';
  var _busy = false;

  Widget _box(Widget child) {
    return Align(
      alignment: Alignment.centerLeft,
      child: child,
    );
  }

  void _setResult(String value) => setState(() => _lastResult = value);

  /// 选图后进入 Progress，成功再进 Delete；取消或失败保持 Before
  Future<void> _onPick() async {
    if (_busy || _status != MSXUploadStatus.before) {
      return;
    }
    _busy = true;
    XFile? file;
    try {
      file = await ImagePicker().pickImage(source: ImageSource.gallery);
    } catch (error) {
      debugPrint('MSXUpload showcase pick failed: $error');
      if (mounted) {
        _setResult('选图失败');
      }
      _busy = false;
      return;
    }
    if (!mounted) {
      _busy = false;
      return;
    }
    if (file == null) {
      _setResult('已取消');
      _busy = false;
      return;
    }
    final bytes = await file.readAsBytes();
    if (!mounted) {
      _busy = false;
      return;
    }
    setState(() {
      _status = MSXUploadStatus.progress;
      _image = MemoryImage(bytes);
      _lastResult = '上传中';
    });
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (!mounted) {
      _busy = false;
      return;
    }
    setState(() {
      _status = MSXUploadStatus.delete;
      _lastResult = '上传完成';
      _busy = false;
    });
  }

  void _onDelete() {
    setState(() {
      _status = MSXUploadStatus.before;
      _image = null;
      _lastResult = '已删除';
      _busy = false;
    });
  }

  /// 指南：失败退出 Progress，由业务层提示，组件无 Error variant
  Future<void> _simulateFail() async {
    if (_busy) {
      return;
    }
    _busy = true;
    setState(() {
      _status = MSXUploadStatus.progress;
      _image = null;
      _lastResult = '模拟上传失败';
    });
    await Future<void>.delayed(const Duration(milliseconds: 800));
    if (!mounted) {
      _busy = false;
      return;
    }
    setState(() {
      _status = MSXUploadStatus.before;
      _lastResult = '上传失败，已回到 Before Upload';
      _busy = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    // 按指南顺序：默认、状态、Label、使用规范、交互
    return _DemoScaffold(
      title: 'Upload 上传',
      children: [
        Text('最近操作：$_lastResult', style: context.cvColors().textSecond.s12W400),
        _label(context, '默认样式'),
        _box(const MSXUpload()),
        const _CellCaption('Type=Image · Status=Before Upload · Label=False'),
        _label(context, '状态'),
        _box(const MSXUpload()),
        const _CellCaption('Before Upload'),
        _box(const MSXUpload(status: MSXUploadStatus.progress)),
        const _CellCaption('Progress Props'),
        _box(
          const MSXUpload(
            status: MSXUploadStatus.delete,
            preview: _UploadDemoPreview(),
          ),
        ),
        const _CellCaption('Delete'),
        _label(context, 'Label'),
        _box(const MSXUpload()),
        const _CellCaption('Label = False'),
        _box(const MSXUpload(label: 'Label')),
        const _CellCaption('Label = True'),
        _label(context, '使用规范'),
        _box(const MSXUpload()),
        const _CellCaption('104 × 104 · icon 24 · Radius 6'),
        _box(const MSXUpload(status: MSXUploadStatus.progress)),
        const _CellCaption('104 × 104 · spinner 24'),
        _box(
          const MSXUpload(
            status: MSXUploadStatus.delete,
            preview: _UploadDemoPreview(),
          ),
        ),
        const _CellCaption('104 × 104 · close 20 / offset 4 · Radius 8'),
        _label(context, '极限 / 本地化'),
        _box(const MSXUpload(label: '上传图片')),
        const _CellCaption('中文 / 推荐'),
        _box(const MSXUpload(label: 'Upload image')),
        const _CellCaption('English / Recommended'),
        _label(context, '交互'),
        _box(
          MSXUpload(
            status: _status,
            label: '上传图片',
            image: _image,
            preview: _image == null && _status == MSXUploadStatus.delete
                ? const _UploadDemoPreview()
                : null,
            onPick: _onPick,
            onDelete: _onDelete,
          ),
        ),
        const _CellCaption('Before → 选图 → Progress → Delete → 删除回 Before'),
        const SizedBox(height: 8),
        _failButton(context),
        const _CellCaption('失败退出 Progress，组件无独立 Error'),
      ],
    );
  }

  /// 展示失败回退：业务退出 Progress，不新增 Error 外观
  Widget _failButton(BuildContext context) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: _simulateFail,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: colors.borderSubtle),
          ),
          child: Text('模拟上传失败', style: colors.textFirst.s14W400),
        ),
      ),
    );
  }
}

/// 设计稿 Delete 态占位预览，仅展示页使用
class _UploadDemoPreview extends StatelessWidget {
  const _UploadDemoPreview();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFF6B6B),
            Color(0xFFFFD166),
            Color(0xFF12D6A1),
            Color(0xFF128AB2),
          ],
        ),
      ),
      child: SizedBox.expand(),
    );
  }
}

// ============================================================
// MarketSessionTag 交易时段标签
// ============================================================

/// 交易时段标签：同一组件按传入时段切换文案与图标
class _MarketSessionTagPage extends StatelessWidget {
  const _MarketSessionTagPage();

  static const _captions = {
    MSXMarketSession.preMarket: 'preMarket · 盘前 · 太阳 · textBrand',
    MSXMarketSession.regular: 'regular · 盘中 · 圆环 · textSuccess',
    MSXMarketSession.afterHours: 'afterHours · 盘后 · 太阳 · textWarning',
    MSXMarketSession.closed: 'closed · 休市 · 月亮 · textSecond',
    MSXMarketSession.nonTrading: 'nonTrading · 非交易时段 · 无图标',
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    // 按设计稿顺序：默认、全部时段、参数对照、导航栏组合、窄容器
    return _DemoScaffold(
      title: 'MarketSessionTag 交易时段标签',
      children: [
        _label(context, '默认样式'),
        const MSXMarketSessionTag(session: MSXMarketSession.preMarket),
        const _CellCaption('Session=preMarket · 16 · Radius 4'),
        _label(context, '全部时段'),
        Wrap(
          spacing: MSXUIConstants.spacing4,
          runSpacing: MSXUIConstants.spacing8,
          children: [
            for (final session in MSXMarketSession.values)
              MSXMarketSessionTag(session: session),
          ],
        ),
        const _CellCaption('盘前 · 盘中 · 盘后 · 休市 · 非交易时段'),
        _label(context, '参数对照'),
        for (final session in MSXMarketSession.values) ...[
          MSXMarketSessionTag(session: session),
          _CellCaption(_captions[session]!),
        ],
        _label(context, '导航栏组合'),
        // 币种名称 + 时段标签，对齐币种详情导航栏标题区
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'NVDA.M/USDT',
              style: colors.textFirst.s18W500.copyWith(height: 1.3),
            ),
            const MSXMarketSessionTag(session: MSXMarketSession.preMarket),
          ],
        ),
        const _CellCaption('标题 18 · 标签 16'),
        _label(context, '窄容器'),
        const SizedBox(
          width: 48,
          child: MSXMarketSessionTag(session: MSXMarketSession.nonTrading),
        ),
        const _CellCaption('宽度不足时文案省略，不溢出'),
        _label(context, '点击弹出 · 实时美股排期'),
        _liveTag(),
        const _CellCaption('按当前时间自动判断时段与冬/夏令时，倒计时每秒刷新'),
        _label(context, '点击弹出 · 设计稿数据模拟 4 个时段'),
        Wrap(
          spacing: MSXUIConstants.spacing8,
          runSpacing: MSXUIConstants.spacing8,
          children: [
            for (final time in _designTimes)
              MSXMarketSessionTag(
                session: _designSchedule.periodAt(time)!.session,
                schedule: _designSchedule,
                clock: () => time,
              ),
          ],
        ),
        const _CellCaption('当前时段色条实色、其余 45% 透明，游标按时间定位'),
      ],
    );
  }

  /// 设计稿上的时段数据（UTC）：盘前 20:00、盘中 04:00、盘后 09:30、休市 16:00
  static const _designSchedule = MSXMarketSessionSchedule(
    periods: [
      MSXMarketSessionPeriod(
        session: MSXMarketSession.preMarket,
        start: Duration(hours: 20),
        end: Duration(hours: 4),
        liquidity: 3,
      ),
      MSXMarketSessionPeriod(
        session: MSXMarketSession.regular,
        start: Duration(hours: 4),
        end: Duration(hours: 9, minutes: 30),
        liquidity: 4,
      ),
      MSXMarketSessionPeriod(
        session: MSXMarketSession.afterHours,
        start: Duration(hours: 9, minutes: 30),
        end: Duration(hours: 16),
        liquidity: 2,
      ),
      MSXMarketSessionPeriod(
        session: MSXMarketSession.closed,
        start: Duration(hours: 16),
        end: Duration(hours: 20),
      ),
    ],
  );

  /// 分别落在 4 个时段内的模拟时刻
  static final _designTimes = [
    DateTime.utc(2026, 1, 6, 23, 49, 30),
    DateTime.utc(2026, 1, 6, 6, 50),
    DateTime.utc(2026, 1, 6, 12, 50),
    DateTime.utc(2026, 1, 6, 17, 54),
  ];

  Widget _liveTag() {
    final now = DateTime.now();
    final schedule = MSXMarketSessionSchedule.usStockAt(now);
    return MSXMarketSessionTag(
      session: schedule.periodAt(now)?.session ?? MSXMarketSession.nonTrading,
      schedule: schedule,
    );
  }
}

// ============================================================
// StockQuoteInfo 股票行情信息
// ============================================================

/// 股票行情信息：mock 数据演示收起、展开、涨跌、缺省与外部控制展开
class _StockQuoteInfoPage extends StatefulWidget {
  const _StockQuoteInfoPage();

  @override
  State<_StockQuoteInfoPage> createState() => _StockQuoteInfoPageState();
}

class _StockQuoteInfoPageState extends State<_StockQuoteInfoPage> {
  bool _controlledExpanded = false;

  /// 设计稿 NVDA.M 上涨行情
  static const _upData = MSXStockQuoteData(
    price: '228.72',
    fiatPrice: '≈\$228.72',
    changePercent: '+0.59%',
    trend: MSXQuoteTrend.up,
    metrics: {
      MSXStockQuoteMetric.high: '229.60',
      MSXStockQuoteMetric.open: '226.94',
      MSXStockQuoteMetric.low: '226.50',
      MSXStockQuoteMetric.prevClose: '227.38',
      MSXStockQuoteMetric.turnover: '71.15亿',
      MSXStockQuoteMetric.volume: '3120.58万',
      MSXStockQuoteMetric.turnoverRate: '0.13%',
      MSXStockQuoteMetric.week52High: '236.00',
      MSXStockQuoteMetric.week52Low: '163.89',
      MSXStockQuoteMetric.allTimeHigh: '236.00',
      MSXStockQuoteMetric.allTimeLow: '0.03',
      MSXStockQuoteMetric.peTtm: '28.89',
      MSXStockQuoteMetric.peStatic: '46.63',
      MSXStockQuoteMetric.pb: '24.05',
      MSXStockQuoteMetric.bidAskRatio: '-25.36%',
      MSXStockQuoteMetric.volumeRatio: '1.05',
      MSXStockQuoteMetric.avgPrice: '228.01',
      MSXStockQuoteMetric.dividendYieldTtm: '0.12%',
      MSXStockQuoteMetric.marketCap: '5.5万亿',
      MSXStockQuoteMetric.totalShares: '241亿',
      MSXStockQuoteMetric.floatCap: '5.33万亿',
      MSXStockQuoteMetric.floatShares: '233.3亿',
      MSXStockQuoteMetric.amplitude: '1.36%',
      MSXStockQuoteMetric.dividendTtm: '0.28',
    },
  );

  /// 下跌行情，只给出当日行情，展开后其余指标展示占位符
  static const _downData = MSXStockQuoteData(
    price: '224.71',
    fiatPrice: '≈\$224.71',
    changePercent: '-1.17%',
    trend: MSXQuoteTrend.down,
    metrics: {
      MSXStockQuoteMetric.high: '227.90',
      MSXStockQuoteMetric.open: '227.10',
      MSXStockQuoteMetric.low: '224.05',
      MSXStockQuoteMetric.prevClose: '227.38',
    },
  );

  static const _preMarket = MSXStockExtendedQuote(
    session: MSXMarketSession.preMarket,
    price: '226.04',
    currency: 'USD',
    change: '-0.03',
    changePercent: '-0.01%',
    trend: MSXQuoteTrend.down,
    time: '11:14',
  );

  static const _afterHours = MSXStockExtendedQuote(
    session: MSXMarketSession.afterHours,
    price: '225.12',
    currency: 'USD',
    change: '+0.41',
    changePercent: '+0.18%',
    trend: MSXQuoteTrend.up,
    time: '17:32',
  );

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    // 组件自带左右 16 内边距，页面不再加横向 padding 以还原通栏宽度
    return Scaffold(
      backgroundColor: colors.bgFirst,
      appBar: const MSXJCAppBar(title: 'StockQuoteInfo 股票行情信息'),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _section(context, '收起状态（默认）'),
              const MSXStockQuoteInfo(
                data: _upData,
                extendedQuote: _preMarket,
              ),
              _section(context, '展开状态'),
              const MSXStockQuoteInfo(
                data: _upData,
                extendedQuote: _preMarket,
                expanded: true,
              ),
              _section(context, '下跌 · 盘后 · 指标缺省'),
              const MSXStockQuoteInfo(
                data: _downData,
                extendedQuote: _afterHours,
              ),
              _section(context, '仅最新价 · 无延长时段'),
              const MSXStockQuoteInfo(
                data: MSXStockQuoteData(price: '228.72'),
              ),
              _section(context, '外部控制展开'),
              MSXStockQuoteInfo(
                data: _upData,
                extendedQuote: _preMarket,
                expanded: _controlledExpanded,
                onExpandedChanged: (value) {
                  setState(() => _controlledExpanded = value);
                },
              ),
              const SizedBox(height: MSXUIConstants.spacing8),
              _CellCaption('当前：${_controlledExpanded ? '展开' : '收起'}'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.spacing16),
      child: _label(context, title),
    );
  }
}
