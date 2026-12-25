import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'icons.dart';
import 'catalog.dart';

const ink = Color(0xff123922),
    green = Color(0xff19532b),
    cream = Color(0xfffbf8ef),
    lime = Color(0xffe6f3b6),
    sun = Color(0xffffca26),
    orange = Color(0xfff86015),
    sand = Color(0xfff4e9cc),
    muted = Color(0xff627667),
    peach = Color(0xffffdfc8),
    butter = Color(0xfffff0b1),
    white = Colors.white,
    red = Color(0xffb32918);
const quick = Duration(milliseconds: 240), ease = Curves.easeOutCubic;
Duration motion(BuildContext c) =>
    MediaQuery.disableAnimationsOf(c) ? Duration.zero : quick;
ThemeData theme() => ThemeData(
  fontFamily: 'DM Sans',
  scaffoldBackgroundColor: cream,
  colorScheme: ColorScheme.fromSeed(
    seedColor: green,
    primary: green,
    surface: cream,
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: white,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(20),
      borderSide: BorderSide.none,
    ),
  ),
);
Widget txt(
  String s, [
  double size = 15,
  Color color = ink,
  int weight = 600,
  bool title = false,
]) => Text(
  s,
  style: TextStyle(
    fontFamily: title ? 'Fredoka' : 'DM Sans',
    fontSize: size,
    height: title ? 1.1 : 1.32,
    letterSpacing: title ? -size * .016 : 0,
    fontVariations: [FontVariation('wght', weight.toDouble())],
    fontWeight: FontWeight.values[weight ~/ 100 - 1],
    color: color,
  ),
);
Widget h(String s, [double size = 29, Color color = ink]) =>
    txt(s, size, color, 700, true);
Widget sub(String s) => txt(s, 14, muted, 500);
Widget gap([double d = 12]) => SizedBox(height: d, width: d);
Widget row(Widget a, Widget b) => Row(
  children: [
    Expanded(child: a),
    gap(6),
    b,
  ],
);
Widget col(List<Widget> children, [double space = 8]) => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  mainAxisSize: MainAxisSize.min,
  spacing: space,
  children: children,
);
Widget glyph(String key, [double size = 20, Color color = ink]) =>
    SvgPicture.asset(
      'assets/${glyphs[key] ?? key}.svg',
      placeholderBuilder: (_) => SizedBox.square(
        dimension: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color.withValues(alpha: .14),
            shape: BoxShape.circle,
          ),
        ),
      ),
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );
Widget art(String id, double size) =>
    SvgPicture.asset('assets/$id.svg', width: size, height: size);
const photos = [
  'cb2bc82434ee68e3',
  '51882b9719087731',
  '6f9aa89421f34dbb',
  'a18ace54997332f1',
  '9a17189beb514de5',
  '66bcf149e3948f54',
  '1adc85aea563117e',
  '06ae9a1d53e26f90',
];

class FoodPlaceholder extends StatelessWidget {
  const FoodPlaceholder({super.key});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    duration: motion(context) * 2,
    tween: Tween(begin: -1, end: 1),
    builder: (_, v, child) => DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment(v - 1, -1),
          end: Alignment(v + 1, 1),
          colors: const [sand, cream, butter],
        ),
      ),
      child: child,
    ),
    child: Center(child: glyph('Leaf', 24, muted)),
  );
}

Widget img(String id, double w, [double? height, double radius = 18]) =>
    ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.asset(
        'assets/$id.png',
        width: w,
        height: height ?? w,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => SizedBox(
          width: w,
          height: height ?? w,
          child: const FoodPlaceholder(),
        ),
        frameBuilder: (_, child, frame, _) => frame == null
            ? SizedBox(
                width: w,
                height: height ?? w,
                child: const FoodPlaceholder(),
              )
            : child,
        cacheWidth: w.isFinite ? (w * 3).round() : 900,
      ),
    );
Widget dish(int id, double w, [double? height, double radius = 18]) =>
    img(photos[id], w, height, radius);
Widget sprite(String asset, int i, double size, {int count = 4}) =>
    SizedBox.square(
      dimension: size,
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment(
            -1 + 2 * (i % count) / (count - 1),
            -1 + 2 * (i ~/ count) / (count - 1),
          ),
          minWidth: size * count,
          maxWidth: size * count,
          minHeight: size * count,
          maxHeight: size * count,
          child: Image.asset(
            'assets/$asset.png',
            fit: BoxFit.fill,
            frameBuilder: (_, child, frame, _) =>
                frame == null ? const FoodPlaceholder() : child,
          ),
        ),
      ),
    );
Widget product(String name, [double size = 46]) {
  final id = const {
    'Pommes de terre': '03b62b0cfc781639',
    'Oignons': '1e55ed02f9722259',
    'Œufs': '0c6454b062eaf486',
    'Semoule': 'd3b6115025c99a88',
  }[name];
  if (id != null) return img(id, size, size, 12);
  final i = const {
    'Tomates': 0,
    'Courgettes': 1,
    'Lait': 2,
    'Pain': 3,
    'Coriandre': 4,
    'Pois chiches': 5,
    'Concentré': 6,
    'Huile': 7,
    'Agneau': 8,
    'Frik': 9,
    'Lentilles': 10,
    'Poulet': 12,
    'Penne rigate': 13,
    'Macaroni': 13,
    'Ras el-hanout': 15,
  }[name];
  if (i != null) return sprite('9107f40c59ab6361', i, size);
  final recipe = recipes.indexWhere((r) => r.name == name && name != 'Rechta');
  return recipe < 0
      ? CircleAvatar(
          radius: size / 2,
          backgroundColor: lime,
          child: glyph("Leaf", size * .5, green),
        )
      : dish(recipe, size);
}

Widget tap(VoidCallback? on, Widget child) => on == null
    ? child
    : Semantics(
        button: true,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: on,
            borderRadius: BorderRadius.circular(21),
            child: child,
          ),
        ),
      );
Widget box(
  Widget child, {
  Color color = white,
  double pad = 16,
  double radius = 22,
  VoidCallback? on,
  bool shadow = false,
}) => Builder(
  builder: (c) => AnimatedContainer(
    duration: motion(c),
    curve: ease,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: shadow
          ? [
              const BoxShadow(
                color: Color(0x11123922),
                blurRadius: 14,
                offset: Offset(0, 5),
              ),
            ]
          : null,
    ),
    child: tap(on, Padding(padding: EdgeInsets.all(pad), child: child)),
  ),
);
Widget circle(
  String key,
  VoidCallback? on, {
  Color color = white,
  Color fg = ink,
  double size = 44,
  String? label,
}) => Semantics(
  label: on == null
      ? null
      : label ??
            const {
              'ArrowLeft': 'Retour',
              'ArrowRight': 'Suivant',
              'Refrigerator': 'Garde-manger',
              'Plus': 'Ajouter',
              'Minus': 'Diminuer',
              'X': 'Fermer',
              'Search': 'Rechercher',
              'Zap': 'Flash',
              'Share2': 'Partager la liste',
              'Pencil': 'Modifier',
              'User': 'Profil',
            }[key],
  button: on != null,
  child: box(
    SizedBox.square(
      dimension: size,
      child: Center(child: glyph(key, 20, fg)),
    ),
    on: on,
    pad: 0,
    color: color,
    radius: size,
  ),
);
Widget btn(
  String label,
  VoidCallback? on, {
  Color color = green,
  Color? fg,
  String? icon,
  bool small = false,
}) {
  final textColor = fg ?? (color == green || color == ink ? white : ink);
  return FilledButton(
    onPressed: on,
    style: FilledButton.styleFrom(
      backgroundColor: color,
      foregroundColor: textColor,
      minimumSize: Size(0, small ? 40 : 54),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      padding: EdgeInsets.symmetric(horizontal: small ? 13 : 18, vertical: 6),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[glyph(icon, small ? 15 : 20, textColor), gap(6)],
        Flexible(
          child: txt(
            label,
            small ? 13 : 16,
            on == null ? muted : textColor,
            700,
          ),
        ),
      ],
    ),
  );
}

Widget link(String s, VoidCallback fn) =>
    TextButton(onPressed: fn, child: txt(s, 14, green, 700));
Widget tag(String s, [Color bg = lime, Color fg = ink]) =>
    box(txt(s, 12, fg, 700), pad: 8, color: bg);
Widget tile(
  String title,
  VoidCallback on, {
  String? detail,
  Widget? start,
  Widget? end,
  bool selected = false,
  Color? color,
}) => box(
  Row(
    children: [
      if (start != null) ...[start, gap()],
      Expanded(
        child: col([
          txt(title, 16, ink, 700),
          if (detail != null) sub(detail),
        ], 4),
      ),
      gap(4),
      end ??
          (selected
              ? circle('Check', null, color: green, fg: white, size: 26)
              : glyph('ChevronRight', 16)),
    ],
  ),
  color: color ?? (selected ? lime : white),
  on: on,
  pad: 15,
);
Widget tabs(List<String> names, int selected, ValueChanged<int> on) => box(
  Row(
    children: [
      for (int i = 0; i < names.length; i++)
        Expanded(
          child: btn(
            names[i],
            () => on(i),
            color: i == selected ? green : Colors.transparent,
            small: true,
          ),
        ),
    ],
  ),
  pad: 4,
  color: sand,
  radius: 26,
);
Widget counter(int n, ValueChanged<int> set, {int low = 1, int high = 99}) =>
    box(
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          circle('Minus', n > low ? () => set(n - 1) : null, size: 36),
          SizedBox(
            width: 40,
            child: Center(child: swap(txt('$n', 16, ink, 700), n)),
          ),
          circle(
            'Plus',
            n < high ? () => set(n + 1) : null,
            color: n < high ? green : sand,
            fg: white,
            size: 36,
          ),
        ],
      ),
      pad: 4,
    );
Widget swap(Widget child, Object key) => Builder(
  builder: (c) => AnimatedSwitcher(
    duration: motion(c),
    switchInCurve: ease,
    child: KeyedSubtree(key: ValueKey(key), child: child),
  ),
);
Widget gauge(int value, int max, {bool dark = false}) => Builder(
  builder: (c) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: (value / max).clamp(0, 1).toDouble()),
    duration: motion(c),
    builder: (_, v, child) => LinearProgressIndicator(
      value: v,
      color: value > max
          ? orange
          : dark
          ? sun
          : green,
      backgroundColor: dark ? const Color(0xff46784b) : white,
      minHeight: 8,
      borderRadius: BorderRadius.circular(5),
    ),
  ),
);
Widget field(
  String label,
  String initial,
  ValueChanged<String> on, {
  bool number = false,
  bool decimal = false,
  String? error,
  Key? key,
}) => TextFormField(
  key: key,
  initialValue: initial,
  onChanged: on,
  keyboardType: decimal
      ? const TextInputType.numberWithOptions(decimal: true)
      : number
      ? TextInputType.number
      : TextInputType.text,
  decoration: InputDecoration(
    labelText: label,
    errorText: error,
    errorMaxLines: 3,
  ),
);
Widget header(BuildContext c, String title, [Widget? action]) => Row(
  children: [
    circle('ArrowLeft', () => Navigator.pop(c)),
    gap(),
    Expanded(child: h(title, 23)),
    ?action,
  ],
);
Widget page(
  List<Widget> items, {
  Widget? top,
  Widget? bottom,
  Color color = cream,
  double pad = 20,
}) => Scaffold(
  backgroundColor: color,
  body: SafeArea(
    child: Column(
      children: [
        if (top != null)
          Padding(padding: EdgeInsets.fromLTRB(20, 16, 20, 4), child: top),
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(pad, 16, pad, 24),
            children: [col(items, 14)],
          ),
        ),
        if (bottom != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: col([bottom]),
          ),
      ],
    ),
  ),
);
void toast(BuildContext c, String msg) {
  ScaffoldMessenger.of(c)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: txt(msg, 14, white),
        backgroundColor: ink,
        margin: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          MediaQuery.sizeOf(c).height - MediaQuery.viewInsetsOf(c).bottom > 410
              ? 166
              : 12,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        duration: const Duration(milliseconds: 1700),
        behavior: SnackBarBehavior.floating,
      ),
    );
}

Future<T?> push<T>(BuildContext context, WidgetBuilder builder) =>
    Navigator.push<T>(context, MaterialPageRoute(builder: builder));
Future<T?> sheet<T>(
  BuildContext c,
  Widget Function(BuildContext, VoidCallback) build,
) => showModalBottomSheet<T>(
  context: c,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: cream,
  showDragHandle: true,
  builder: (context) => StatefulBuilder(
    builder: (context, set) => SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        26 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: build(context, () => set(() {})),
    ),
  ),
);
Future<bool> confirm(
  BuildContext c,
  String title,
  String message, [
  String label = 'Confirmer',
]) async =>
    await sheet<bool>(
      c,
      (ctx, _) => col([
        h(title, 25),
        sub(message),
        gap(),
        btn(label, () => Navigator.pop(ctx, true)),
        link('Annuler', () => Navigator.pop(ctx)),
      ]),
    ) ??
    false;
