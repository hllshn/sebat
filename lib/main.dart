import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/clock.dart';
import 'core/theme.dart';
import 'prayer/prayer_repo.dart';
import 'program/done_store.dart';
import 'program/models.dart';
import 'today/today_screen.dart';
import 'weight/weight_screen.dart';
import 'weight/weight_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  initClock();
  final prefs = await SharedPreferences.getInstance();
  runApp(SebatApp(prefs: prefs));
}

class SebatApp extends StatelessWidget {
  const SebatApp({super.key, required this.prefs, this.day});
  final SharedPreferences prefs;

  /// Testler için başlangıç günü; uygulamada bugün.
  final DateTime? day;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Sebat',
        debugShowCheckedModeBanner: false,
        theme: sebatTheme(Brightness.light),
        darkTheme: sebatTheme(Brightness.dark),
        home: HomeShell(prefs: prefs, day: day),
      );
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.prefs, this.day});
  final SharedPreferences prefs;
  final DateTime? day;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late final repo = PrayerRepo(widget.prefs);
  late final done = DoneStore(widget.prefs);
  late final weights = WeightStore(widget.prefs);
  int _tab = 0;

  void _openMeal(Meal meal) => setState(() => _tab = 2);

  @override
  Widget build(BuildContext context) {
    final pages = [
      TodayScreen(repo: repo, done: done, onOpenMeal: _openMeal, initialDay: widget.day),
      WeightScreen(store: weights),
      const Center(child: Text('Mutfak')),
    ];
    return Scaffold(
      body: IndexedStack(index: _tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.today_outlined), selectedIcon: Icon(Icons.today), label: 'Bugün'),
          NavigationDestination(icon: Icon(Icons.monitor_weight_outlined), selectedIcon: Icon(Icons.monitor_weight), label: 'Kilo'),
          NavigationDestination(icon: Icon(Icons.restaurant_menu_outlined), selectedIcon: Icon(Icons.restaurant_menu), label: 'Mutfak'),
        ],
      ),
    );
  }
}
