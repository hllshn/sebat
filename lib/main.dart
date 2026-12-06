import 'dart:convert';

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
import 'program/day_type.dart';
import 'program/done_store.dart';
import 'program/models.dart';
import 'program/schedule.dart';
import 'score/score.dart';
import 'score/score_card.dart';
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

  late final _dataChanged = Listenable.merge([weights, books, water]);
  late Map<String, Achievement> _earned;

  Map<String, Achievement> _earnedNow() =>
      {for (final b in score.badges(nowTr(), weights: weights, books: books)) if (b.earned) b.title: b};

  /// Yeni kazanılan her rozet için kutlama; program, su, tartı ve kitap değişikliklerinin hepsi buraya gelir.
  Future<void> _celebrateNewBadges() async {
    final now = _earnedNow();
    final fresh = [for (final e in now.entries) if (!_earned.containsKey(e.key)) e.value];
    _earned = now;
    for (final b in fresh) {
      if (!mounted) return;
      await showCelebration(context, b.icon, 'Yeni rozet: ${b.title}', b.desc);
    }
  }

  /// Kayıt çoğu zaman bir pencereden yapılır ve hemen ardından o pencere kapanır;
  /// kutlama bir sonraki karede açılsın ki kapanan pencere yerine kutlamayı kapatmasın.
  void _onDataChanged() => WidgetsBinding.instance.addPostFrameCallback((_) => _celebrateNewBadges());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _earned = _earnedNow();
    _dataChanged.addListener(_onDataChanged);
    water.addListener(_scheduleWater);
    _reschedule(force: true);
  }

  @override
  void dispose() {
    _dataChanged.removeListener(_onDataChanged);
    water.removeListener(_scheduleWater);
    WidgetsBinding.instance.removeObserver(this);
    _meal.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Ana ekran widget'ı arka planda su eklemiş olabilir; eski önbellekle üstüne yazmayalım.
      widget.prefs.reload().then((_) {
        water.refresh();
        _reschedule();
      });
    }
  }

  /// Açılışta ve her günün ilk dönüşünde önümüzdeki 7 günü yeniden planlar.
  Future<void> _reschedule({bool force = false}) async {
    final n = widget.notifier;
    if (n == null) return;
    await saveWidgetPlan(widget.prefs, repo);
    final off = !await n.enabled();
    if (mounted && off != _notifOff) setState(() => _notifOff = off);
    final today = dateKey(nowTr());
    if (force || widget.prefs.getString('scheduledOn') != today) {
      await repo.sync();
      await saveWidgetPlan(widget.prefs, repo); // Diyanet vakitleriyle tekrar
      await n.scheduleWeek(); // bekleyenlerin hepsini siler, su hatırlatmaları ondan sonra
      await widget.prefs.setString('scheduledOn', today);
    }
    await _scheduleWater();
  }

  /// Bugünün su hatırlatmaları; her açılışta ve her bardakta yeniden kurulur.
  Future<void> _scheduleWater() async {
    final day = todayTr();
    final kg = weights.latest() ?? startKg;
    // Ana ekran widget'ı hedefi hesaplayamaz; önümüzdeki 7 günün hedefini yazarız.
    await widget.prefs.setString('waterTargets', jsonEncode({
      for (var i = 0; i < 7; i++) dateKey(day.add(Duration(days: i))): water.target(day.add(Duration(days: i)), kg),
    }));
    final n = widget.notifier;
    if (n == null) return;
    final t = repo.forDay(day);
    final fasting = buildDay(day, t, dayTypeFor(day, t.hijri, ramadanStart: ramadanStartOf(widget.prefs)))
        .any((i) => i.id == 'iftar');
    await n.scheduleWater(planWater(day, nowTr(), water.on(day), water.target(day, kg),
        iftar: fasting ? t.aksam : null));
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      TodayScreen(
          prefs: widget.prefs, repo: repo, done: done, weights: weights, books: books, water: water, onBadges: _celebrateNewBadges, onOpenMeal: _openMeal, initialDay: widget.day),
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
