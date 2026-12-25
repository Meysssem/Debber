import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'catalog.dart';
import 'instructions.dart';
import 'store.dart';
import 'ui.dart';
import 'motion.dart';

part 'planning.dart';
part 'shopping.dart';
part 'pantry.dart';
part 'cooking.dart';
part 'setup.dart';
part 'profile.dart';

void main() => runApp(const Debber());

class Debber extends StatelessWidget {
  const Debber({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Debber',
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
    home: const Home(),
  );
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  Kitchen k = Kitchen(DemoRepository());
  Preferences get p => k.prefs;
  int tab = 0, day = 14, category = 0;
  bool byRecipe = false, welcome = false;
  void refresh() => setState(() {});
  void go(int i) {
    Navigator.of(context).popUntil((r) => r.isFirst);
    setState(() {
      tab = i;
      welcome = false;
      if (i == 0) {
        day = k.future.firstOrNull == null ? p.start : k.future.first ~/ 2;
      }
    });
  }

  void start(Kitchen next) {
    k = next;
    day = p.start;
    category = 0;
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
                        122,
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
