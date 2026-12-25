import 'dart:async';
import 'dart:ui' as ui;
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform;
import 'package:image_picker/image_picker.dart';

import 'repository.dart';
import 'capture.dart';
import 'products.dart';
import 'catalog.dart';
import 'instructions.dart';
import 'store.dart';
import 'planner.dart';
import 'ui.dart';
import 'motion.dart';

part 'planning.dart';
part 'shopping.dart';
part 'pantry.dart';
part 'cooking.dart';
part 'setup.dart';
part 'profile.dart';
part 'intake.dart';
part 'review.dart';
part 'lot_form.dart';
part 'comparison.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const Bootstrap());
}

class Bootstrap extends StatefulWidget {
  const Bootstrap({super.key});
  @override
  State<Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends State<Bootstrap> {
  Future<Session> load() async => Session.load(await DeviceRepository.open());
  late Future<Session> data = load();
  @override
  Widget build(BuildContext c) => FutureBuilder<Session>(
    future: data,
    builder: (c, s) {
      if (s.hasData) return Debber(session: s.data!);
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: theme(),
        home: Scaffold(
          body: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: col([
                h('debber', 36),
                if (s.hasError) ...[
                  sub(
                    'Impossible d’ouvrir les données locales. Vérifiez le stockage de cet appareil.',
                  ),
                  btn('Réessayer', () => setState(() => data = load())),
                ] else ...[
                  for (final height in [54.0, 168.0, 80.0])
                    box(SizedBox(height: height), color: sand),
                  const LinearProgressIndicator(),
                ],
              ]),
            ),
          ),
        ),
      );
    },
  );
}

class Debber extends StatelessWidget {
  final Session session;
  const Debber({super.key, required this.session});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Debber',
    locale: const Locale('fr'),
    supportedLocales: const [Locale('fr')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: theme(),
    debugShowCheckedModeBanner: false,
    builder: (context, child) => ColoredBox(
      color: ink,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: child,
        ),
      ),
    ),
    home: Home(session),
  );
}

class Home extends StatefulWidget {
  final Session session;
  final ProductLookup products;
  final Future<Uint8List?> Function()? gallery;
  final FoodRecognition recognition;
  const Home(
    this.session, {
    super.key,
    this.gallery,
    this.products = const LocalProducts(),
    this.recognition = const OfflineRecognition(),
  });
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> with WidgetsBindingObserver {
  Session get session => widget.session;
  late Kitchen k;
  Preferences get p => k.prefs;
  int get today => k.today;
  int tab = 0, category = 0, location = 0, urgency = 0;
  String stockQuery = "";
  int filterEpoch = 0;
  void clearFilters() {
    filterEpoch++;
    stockQuery = "";
    category = 0;
    location = 0;
    urgency = 0;
  }

  late int day, lastSlot;
  late bool welcome;
  bool byRecipe = false;
  Timer? tick;
  @override
  void initState() {
    super.initState();
    welcome = session.active == null;
    k = session.active ?? Kitchen(clock: session.clock);
    if (!welcome) k.focusNext();
    day = k.upcoming.isNotEmpty ? k.upcoming.first ~/ 2 : p.start;
    lastSlot = k.earliest;
    WidgetsBinding.instance.addObserver(this);
    tick = Timer.periodic(const Duration(minutes: 1), (_) => rollover());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (session.draft != null && session.mode == 'setup') configure();
      recoverPicker();
      for (final asset in ['9107f40c59ab6361', ...photos.take(2)]) {
        final source = AssetImage('assets/$asset.png');
        if (asset == photos.first || asset == photos[1]) {
          for (final width in [186, 210, 228]) {
            precacheImage(ResizeImage(source, width: width), context);
          }
        } else {
          precacheImage(source, context);
        }
      }
    });
  }

  void rollover() {
    if (!mounted || lastSlot == k.earliest) return;
    lastSlot = k.earliest;
    if (tab == 0 && ModalRoute.of(context)?.isCurrent == true) {
      k.focusNext();
      day = k.upcoming.isEmpty ? today : k.upcoming.first ~/ 2;
    }
    k.update();
    refresh();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) rollover();
  }

  @override
  void dispose() {
    tick?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void logout() {
    go(0);
    session.mode = 'welcome';
    session.save();
    welcome = true;
    refresh();
  }

  Future<bool> saved(BuildContext c) async {
    final ok = await session.flush();
    if (!ok && c.mounted) {
      toast(c, 'Enregistrement local impossible. Réessayez avant de quitter.');
    }
    return ok;
  }

  void refresh() => setState(() {});
  void go(int i) {
    Navigator.of(context).popUntil((r) => r.isFirst);
    setState(() {
      tab = i;
      welcome = false;
      if (i == 0) {
        k.focusNext();
        day = k.upcoming.isEmpty ? p.start : k.upcoming.first ~/ 2;
      }
    });
  }

  void start(Kitchen next) {
    session.use(next);
    k = next;
    lastSlot = k.earliest;
    day = p.start;
    clearFilters();
    byRecipe = false;
    go(0);
  }

  @override
  Widget build(BuildContext context) {
    if (welcome) return welcomeScreen();
    return ListenableBuilder(
      listenable: k,
      builder: (c, _) {
        final items = [
          'House',
          'CalendarDays',
          'ScanBarcode',
          'ShoppingBag',
          'Refrigerator',
        ];
        return Scaffold(
          body: SafeArea(
            child: Stack(
              children: [
                Positioned.fill(
                  child: swap(
                    ListView(
                      key: ValueKey(tab),
                      padding: EdgeInsets.fromLTRB(
                        20,
                        max(20, 48 - MediaQuery.viewPaddingOf(context).top),
                        20,
                        tab == 3 ? 206 : 122,
                      ),
                      children: [
                        switch (tab) {
                          0 => dashboard(),
                          1 => planning(),
                          3 => shopping(),
                          _ => pantry(),
                        },
                      ],
                    ),
                    tab,
                  ),
                ),
                const Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  height: 92,
                  child: IgnorePointer(child: ColoredBox(color: cream)),
                ),
                if (tab == 3)
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 90,
                    child: purchaseBar(),
                  ),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: ValueListenableBuilder<bool>(
                    valueListenable: session.error,
                    builder: (c, error, _) => error
                        ? Align(
                            alignment: Alignment.topCenter,
                            child: btn(
                              'Sauvegarde impossible · Réessayer',
                              session.save,
                              color: peach,
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ),
                Positioned(
                  bottom: 26,
                  left: 16,
                  right: 16,
                  child: box(
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        for (int i = 0; i < 5; i++)
                          Tooltip(
                            message: [
                              'Accueil',
                              'Planning',
                              'Scanner',
                              'Courses',
                              'Garde-manger',
                            ][i],
                            child: circle(
                              items[i],
                              () => i == 2 ? addMenu(context, k) : go(i),
                              color: i == tab
                                  ? sun
                                  : i == 2
                                  ? orange
                                  : ink,
                              fg: i == tab ? ink : white,
                              size: 47,
                            ),
                          ),
                      ],
                    ),
                    color: ink,
                    pad: 8,
                    radius: 32,
                    shadow: true,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
