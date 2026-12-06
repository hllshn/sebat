import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/clock.dart';
import 'notify/notifier.dart';
import 'setup/setup_screen.dart';
import 'core/theme.dart';
import 'exam/exam_screen.dart';
import 'exam/exam_store.dart';
import 'books/book_store.dart';
import 'books/books_screen.dart';
import 'kitchen/dessert.dart';
import 'kitchen/kitchen_screen.dart';
import 'kitchen/ratings.dart';
import 'prayer/prayer_repo.dart';
import 'program/done_store.dart';
import 'program/models.dart';
import 'score/score.dart';
import 'today/today_screen.dart';
import 'weight/weight_screen.dart';
import 'water/water.dart';
import 'weight/weight_store.dart';
import 'widget/widget_plan.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  initClock();
  final prefs = await SharedPreferences.getInstance();
  final notifier = Notifier();
  await notifier.init();
  runApp(SebatApp(prefs: prefs, notifier: notifier));
}

class SebatApp extends StatefulWidget {
  const SebatApp({super.key, required this.prefs, this.day, this.notifier});
  final SharedPreferences prefs;

  /// Testlerde null: bildirim eklentisi yok.
  final Notifier? notifier;

  /// Testler için başlangıç günü; uygulamada bugün.
  final DateTime? day;

  @override
  State<SebatApp> createState() => _SebatAppState();
}

class _SebatAppState extends State<SebatApp> {
  late bool _setupDone = widget.prefs.getBool('setupDone') ?? false;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Sebat',
        debugShowCheckedModeBanner: false,
        theme: sebatTheme(Brightness.light),
        darkTheme: sebatTheme(Brightness.dark),
        home: !_setupDone && widget.notifier != null
            ? SetupScreen(
                notifier: widget.notifier!,
                onDone: () async {
                  await widget.prefs.setBool('setupDone', true);
                  setState(() => _setupDone = true);
                },
              )
            : HomeShell(prefs: widget.prefs, day: widget.day, notifier: widget.notifier),
      );
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.prefs, this.day, this.notifier});
  final SharedPreferences prefs;
  final DateTime? day;
  final Notifier? notifier;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  late final repo = PrayerRepo(widget.prefs);
  late final done = DoneStore(widget.prefs);
  late final weights = WeightStore(widget.prefs);
  late final books = BookStore(widget.prefs);
  late final exams = ExamStore(widget.prefs);
  late final ratings = RecipeRatings(widget.prefs);
  late final dessert = DessertAllowance(widget.prefs);
  late final water = WaterStore(widget.prefs);
  late final score = Score(widget.prefs);
  final _meal = ValueNotifier<Meal?>(null);
  bool _notifOff = false;
  int _tab = 0;

  void _openMeal(Meal meal) {
    _meal.value = meal;
    setState(() => _tab = 5);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _reschedule(force: true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _meal.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _reschedule();
  }

  /// Açılışta ve her günün ilk dönüşünde önümüzdeki 7 günü yeniden planlar.
  Future<void> _reschedule({bool force = false}) async {
    final n = widget.notifier;
    if (n == null) return;
    await saveWidgetPlan(widget.prefs, repo);
    final off = !await n.enabled();
    if (mounted && off != _notifOff) setState(() => _notifOff = off);
    final today = dateKey(nowTr());
    if (!force && widget.prefs.getString('scheduledOn') == today) return;
    await repo.sync();
    await saveWidgetPlan(widget.prefs, repo); // Diyanet vakitleriyle tekrar
    await n.scheduleWeek();
    await widget.prefs.setString('scheduledOn', today);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      TodayScreen(
          prefs: widget.prefs, repo: repo, done: done, weights: weights, books: books, water: water, onOpenMeal: _openMeal, initialDay: widget.day),
      WeightScreen(store: weights),
      WaterScreen(store: water, weights: weights, score: score, books: books),
      ExamScreen(store: exams),
      BooksScreen(store: books),
      KitchenScreen(meal: _meal, ratings: ratings, dessert: dessert),
    ];
    return Scaffold(
      body: Column(children: [
        if (_notifOff)
          MaterialBanner(
            content: const Text('Bildirimler kapalı, tartı hatırlatması gelmez.'),
            leading: const Icon(Icons.notifications_off_outlined),
            actions: [
              TextButton(
                onPressed: () async {
                  await widget.notifier!.requestPermission();
                  await _reschedule(force: true);
                },
                child: const Text('Aç'),
              ),
            ],
          ),
        Expanded(child: IndexedStack(index: _tab, children: pages)),
      ]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.today_outlined), selectedIcon: Icon(Icons.today), label: 'Bugün'),
          NavigationDestination(icon: Icon(Icons.monitor_weight_outlined), selectedIcon: Icon(Icons.monitor_weight), label: 'Kilo'),
          NavigationDestination(icon: Icon(Icons.water_drop_outlined), selectedIcon: Icon(Icons.water_drop), label: 'Su'),
          NavigationDestination(icon: Icon(Icons.school_outlined), selectedIcon: Icon(Icons.school), label: 'Sınav'),
          NavigationDestination(icon: Icon(Icons.auto_stories_outlined), selectedIcon: Icon(Icons.auto_stories), label: 'Kitaplar'),
          NavigationDestination(icon: Icon(Icons.restaurant_menu_outlined), selectedIcon: Icon(Icons.restaurant_menu), label: 'Mutfak'),
        ],
      ),
    );
  }
}
