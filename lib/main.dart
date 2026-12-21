import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class GymColors {
  static const background = Color(0xFF09090F);
  static const backgroundSecondary = Color(0xFF10101A);
  static const surface = Color(0xFF171622);
  static const surfaceElevated = Color(0xFF201B2C);

  static const primary = Color(0xFF9333EA);
  static const neonPurple = Color(0xFFA855F7);
  static const darkPurple = Color(0xFF6D28D9);

  static const textPrimary = Color(0xFFFAF9FF);
  static const textSecondary = Color(0xFF9692A6);
  static const border = Color(0xFF292536);

  static const primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, darkPurple],
  );

  static const cardGlow = [
    BoxShadow(color: Color(0x40A855F7), blurRadius: 20),
  ];

  static const buttonGlow = [
    BoxShadow(color: Color(0x33A855F7), blurRadius: 18),
  ];
}

ThemeData buildGymDarkTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: const ColorScheme.dark(
      primary: GymColors.primary,
      secondary: GymColors.neonPurple,
      surface: GymColors.surface,
      onPrimary: GymColors.textPrimary,
      onSurface: GymColors.textPrimary,
      outline: GymColors.border,
    ),
    scaffoldBackgroundColor: GymColors.background,
    appBarTheme: const AppBarTheme(
      backgroundColor: GymColors.background,
      foregroundColor: GymColors.textPrimary,
      elevation: 0,
    ),
    cardTheme: CardThemeData(
      color: GymColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: GymColors.border),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: GymColors.backgroundSecondary,
      hintStyle: const TextStyle(color: GymColors.textSecondary),
      labelStyle: const TextStyle(color: GymColors.textSecondary),
      contentPadding: const EdgeInsets.all(14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: GymColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: GymColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: GymColors.neonPurple, width: 1.5),
      ),
    ),
  );
}

class GymCard extends StatelessWidget {
  final Widget child;
  final bool glow;
  final EdgeInsetsGeometry padding;
  const GymCard({
    super.key,
    required this.child,
    this.glow = false,
    this.padding = const EdgeInsets.all(20),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: GymColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: GymColors.border),
        boxShadow: glow ? GymColors.cardGlow : null,
      ),
      child: child,
    );
  }
}

class PrimaryGlowButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  const PrimaryGlowButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
  });

  @override
  State<PrimaryGlowButton> createState() => _PrimaryGlowButtonState();
}

class _PrimaryGlowButtonState extends State<PrimaryGlowButton> {
  bool _pressed = false;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onPressed,
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          decoration: BoxDecoration(
            gradient: GymColors.primaryGradient,
            borderRadius: BorderRadius.circular(14),
            boxShadow: GymColors.buttonGlow,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.icon != null) ...[
                Icon(widget.icon, color: GymColors.textPrimary, size: 20),
                const SizedBox(width: 8),
              ],
              Text(
                widget.label,
                style: const TextStyle(
                  color: GymColors.textPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String dayKeyOf([DateTime? dt]) {
  final d = (dt ?? DateTime.now()).toLocal();
  return '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}

Future<Database> openGymDatabase() async {
  final dbPath = p.join(await getDatabasesPath(), 'gym_offline.db');
  return openDatabase(
    dbPath,
    version: 1,
    onConfigure: (db) async => db.execute('PRAGMA foreign_keys = ON'),
    onCreate: (db, version) async {
      await db.execute('''
        CREATE TABLE exercises (
          id TEXT PRIMARY KEY, name_ar TEXT NOT NULL, name_en TEXT NOT NULL,
          muscle TEXT NOT NULL, equipment TEXT NOT NULL, is_custom INTEGER NOT NULL DEFAULT 0
        )
      ''');
      await db.execute('''
        CREATE TABLE workouts (
          id TEXT PRIMARY KEY, day_key TEXT NOT NULL, split_day_id TEXT,
          started_at TEXT NOT NULL, duration_minutes INTEGER NOT NULL DEFAULT 0,
          total_volume REAL NOT NULL DEFAULT 0
        )
      ''');
      await db.execute('CREATE INDEX idx_workouts_day_key ON workouts(day_key)');
      await db.execute('''
        CREATE TABLE workout_sets (
          id TEXT PRIMARY KEY, workout_id TEXT NOT NULL, exercise_id TEXT NOT NULL,
          set_number INTEGER NOT NULL, weight_kg REAL NOT NULL, reps INTEGER NOT NULL,
          estimated_1rm REAL NOT NULL, completed INTEGER NOT NULL DEFAULT 1,
          FOREIGN KEY (workout_id) REFERENCES workouts(id) ON DELETE CASCADE,
          FOREIGN KEY (exercise_id) REFERENCES exercises(id)
        )
      ''');
      await db.execute('''
        CREATE TABLE foods (
          id INTEGER PRIMARY KEY, name TEXT NOT NULL, category TEXT NOT NULL,
          serving_unit TEXT, serving_weight_g REAL, calories REAL NOT NULL,
          protein_g REAL NOT NULL, carbs_g REAL NOT NULL, fat_g REAL NOT NULL,
          tbsp_weight_g REAL, tsp_weight_g REAL
        )
      ''');
      await db.execute('''
        CREATE TABLE nutrition_logs (
          id TEXT PRIMARY KEY, day_key TEXT NOT NULL, meal_type TEXT NOT NULL,
          food_id INTEGER, food_name TEXT NOT NULL, unit TEXT NOT NULL,
          quantity REAL NOT NULL, grams REAL NOT NULL,
          is_manual_override INTEGER NOT NULL DEFAULT 0,
          calories REAL NOT NULL, protein_g REAL NOT NULL, carbs_g REAL NOT NULL, fat_g REAL NOT NULL
        )
      ''');
      await db.execute('CREATE INDEX idx_nutrition_day_key ON nutrition_logs(day_key)');
    },
  );
}

Future<void> seedOfflineCatalog(Database db) async {
  final exCount = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM exercises')) ?? 0;
  if (exCount == 0) {
    final raw = await rootBundle.loadString('assets/exercises_offline.json');
    final List list = jsonDecode(raw);
    final batch = db.batch();
    for (final item in list) {
      batch.insert('exercises', {
        'id': item['id'],
        'name_ar': item['name_ar'],
        'name_en': item['name_en'],
        'muscle': item['muscle'],
        'equipment': item['equipment'],
        'is_custom': 0,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    await batch.commit(noResult: true);
  }

  final foodCount = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM foods')) ?? 0;
  if (foodCount == 0) {
    try {
      final raw = await rootBundle.loadString('assets/egyptian_foods_352.json');
      final List list = jsonDecode(raw);
      final batch = db.batch();
      for (final item in list) {
        batch.insert('foods', {
          'id': item['id'],
          'name': item['name'],
          'category': item['category'],
          'serving_unit': item['serving_unit'],
          'serving_weight_g': item['serving_weight_g'],
          'calories': item['calories'],
          'protein_g': item['protein_g'],
          'carbs_g': item['carbs_g'],
          'fat_g': item['fat_g'],
          'tbsp_weight_g': item['tbsp_weight_g'],
          'tsp_weight_g': item['tsp_weight_g'],
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
      await batch.commit(noResult: true);
    } catch (_) {}
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = await openGymDatabase();
  await seedOfflineCatalog(db);
  runApp(GymOfflineApp(db: db));
}

class GymOfflineApp extends StatelessWidget {
  final Database db;
  const GymOfflineApp({super.key, required this.db});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Gym Offline',
      theme: buildGymDarkTheme(),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: _HomeShell(db: db),
      ),
    );
  }
}

class _HomeShell extends StatefulWidget {
  final Database db;
  const _HomeShell({required this.db});
  @override
  State<_HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<_HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final tabs = [
      _TodayScreen(db: widget.db, onStartWorkout: () => setState(() => _index = 1)),
      _ExercisesScreen(db: widget.db),
      _NutritionScreen(db: widget.db),
      _ReportsScreen(db: widget.db),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: tabs),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: GymColors.backgroundSecondary,
          border: Border(top: BorderSide(color: GymColors.border)),
        ),
        child: NavigationBar(
          backgroundColor: Colors.transparent,
          indicatorColor: GymColors.surfaceElevated,
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home, color: GymColors.neonPurple), label: 'اليوم'),
            NavigationDestination(icon: Icon(Icons.fitness_center_outlined), selectedIcon: Icon(Icons.fitness_center, color: GymColors.neonPurple), label: 'التمرين'),
            NavigationDestination(icon: Icon(Icons.restaurant_menu_outlined), selectedIcon: Icon(Icons.restaurant_menu, color: GymColors.neonPurple), label: 'التغذية'),
            NavigationDestination(icon: Icon(Icons.insights_outlined), selectedIcon: Icon(Icons.insights, color: GymColors.neonPurple), label: 'التقارير'),
          ],
        ),
      ),
    );
  }
}

class _TodayScreen extends StatefulWidget {
  final Database db;
  final VoidCallback onStartWorkout;
  const _TodayScreen({required this.db, required this.onStartWorkout});
  @override
  State<_TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<_TodayScreen> {
  double _cal = 0;
  int _days = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final key = dayKeyOf();
    final calRows = await widget.db.rawQuery('SELECT COALESCE(SUM(calories),0) c FROM nutrition_logs WHERE day_key = ?', [key]);
    final dayRows = await widget.db.rawQuery('SELECT COUNT(DISTINCT day_key) d FROM workouts');
    if (!mounted) return;
    setState(() {
      _cal = (calRows.first['c'] as num?)?.toDouble() ?? 0;
      _days = (dayRows.first['d'] as num?)?.toInt() ?? 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('اليوم'), actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _load)]),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GymCard(
            glow: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('سعرات اليوم', style: TextStyle(color: GymColors.textSecondary)),
                const SizedBox(height: 6),
                Text('${_cal.toStringAsFixed(0)} kcal', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Text('أيام التمرين المسجلة: $_days يوم'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          PrimaryGlowButton(label: 'ابدأ تمرين اليوم', icon: Icons.play_arrow_rounded, onPressed: widget.onStartWorkout),
        ],
      ),
    );
  }
}

class _ExercisesScreen extends StatelessWidget {
  final Database db;
  const _ExercisesScreen({required this.db});

  Future<void> _saveSet(String exerciseId, int setNumber, double weightKg, int reps) async {
    final key = dayKeyOf();
    final existing = await db.query('workouts', columns: ['id'], where: 'day_key = ?', whereArgs: [key], limit: 1);
    final workoutId = existing.isNotEmpty ? existing.first['id'] as String : 'wk_${DateTime.now().millisecondsSinceEpoch}';
    if (existing.isEmpty) {
      await db.insert('workouts', {
        'id': workoutId, 'day_key': key, 'started_at': DateTime.now().toIso8601String(),
        'duration_minutes': 0, 'total_volume': 0.0,
      });
    }
    await db.insert('workout_sets', {
      'id': '${workoutId}_${exerciseId}_$setNumber', 'workout_id': workoutId,
      'exercise_id': exerciseId, 'set_number': setNumber, 'weight_kg': weightKg,
      'reps': reps, 'estimated_1rm': weightKg * (1 + reps / 30.0), 'completed': 1,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    final volRow = await db.rawQuery('SELECT COALESCE(SUM(weight_kg*reps),0) v FROM workout_sets WHERE workout_id = ? AND completed = 1', [workoutId]);
    await db.update('workouts', {'total_volume': (volRow.first['v'] as num).toDouble()}, where: 'id = ?', whereArgs: [workoutId]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('مكتبة التمارين (71)')),
     body: FutureBuilder(
        future: db.query('exercises', orderBy: 'muscle ASC, name_ar ASC'),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final items = snap.data!;
          return ListView.separated(
            itemCount: items.length,
            separatorBuilder: (_, __) => const Divider(height: 1, color: GymColors.border),
            itemBuilder: (context, i) {
              final r = items[i];
              return ListTile(
                title: Text(r['name_ar'] as String),
                subtitle: Text('${r['muscle']} • ${r['equipment']}'),
                trailing: const Icon(Icons.chevron_left, color: GymColors.neonPurple),
                onTap: () => Navigator.push(context, MaterialPageRoute(
                  builder: (_) => Directionality(
                    textDirection: TextDirection.rtl,
                    child: _ActiveExerciseScreen(
                      db: db,
                      exerciseId: r['id'] as String,
                      exerciseName: r['name_ar'] as String,
                      onSaveSet: _saveSet,
                    ),
                  ),
                )),
              );
            },
          );
        },
      ),
    );
  }
}

class _ActiveExerciseScreen extends StatefulWidget {
  final Database db;
  final String exerciseId;
  final String exerciseName;
  final Future<void> Function(String, int, double, int) onSaveSet;
  const _ActiveExerciseScreen({required this.db, required this.exerciseId, required this.exerciseName, required this.onSaveSet});
  @override
  State<_ActiveExerciseScreen> createState() => _ActiveExerciseScreenState();
}

class _ActiveExerciseScreenState extends State<_ActiveExerciseScreen> {
  final _w = TextEditingController();
  final _r = TextEditingController();
  int _setNum = 1;
  String? _prevText;

  @override
  void initState() {
    super.initState();
    _loadPrev();
  }

  Future<void> _loadPrev() async {
    final rows = await widget.db.rawQuery('''
      SELECT ws.weight_kg, ws.reps FROM workout_sets ws
      JOIN workouts w ON w.id = ws.workout_id
      WHERE ws.exercise_id = ? AND w.day_key < ?
      ORDER BY w.day_key DESC, ws.set_number DESC LIMIT 1
    ''', [widget.exerciseId, dayKeyOf()]);
    if (rows.isNotEmpty && mounted) {
      setState(() => _prevText = 'آخر مرة: ${rows.first['weight_kg']} كجم × ${rows.first['reps']} عدة');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.exerciseName)),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            if (_prevText != null) GymCard(padding: const EdgeInsets.all(14), child: Text(_prevText!)),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: TextField(controller: _w, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'الوزن (كجم)'))),
              const SizedBox(width: 10),
              Expanded(child: TextField(controller: _r, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'العدات'))),
            ]),
            const SizedBox(height: 16),
            PrimaryGlowButton(
              label: 'حفظ مجموعة $_setNum (تسجيل اليوم)',
              icon: Icons.check,
              onPressed: () async {
                final w = double.tryParse(_w.text.replaceAll(',', '.'));
                final r = int.tryParse(_r.text);
                if (w == null || r == null || r <= 0) return;
                await widget.onSaveSet(widget.exerciseId, _setNum, w, r);
                setState(() => _setNum++);
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم الحفظ أوفلاين')));
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _NutritionScreen extends StatefulWidget {
  final Database db;
  const _NutritionScreen({required this.db});
  @override
  State<_NutritionScreen> createState() => _NutritionScreenState();
}

class _NutritionScreenState extends State<_NutritionScreen> {
  final _q = TextEditingController();
  List<Map<String, Object?>> _foods = [];

  @override
  void initState() {
    super.initState();
    _search();
  }

  Future<void> _search() async {
    final rows = _q.text.trim().isEmpty
        ? await widget.db.query('foods', orderBy: 'id ASC')
        : await widget.db.query('foods', where: 'name LIKE ?', whereArgs: ['%${_q.text.trim()}%'], orderBy: 'id ASC');
    if (mounted) setState(() => _foods = rows);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('التغذية')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(controller: _q, onChanged: (_) => _search(), decoration: const InputDecoration(hintText: 'ابحث عن أكلة...', prefixIcon: Icon(Icons.search))),
          ),
          Expanded(
            child: ListView.separated(
              itemCount: _foods.length,
              separatorBuilder: (_, __) => const Divider(height: 1, color: GymColors.border),
              itemBuilder: (context, i) {
                final f = _foods[i];
                return ListTile(
                  title: Text(f['name'] as String),
                  subtitle: Text('${f['category']} • ${f['serving_weight_g'] ?? '-'} جم'),
                  trailing: Text('${(f['calories'] as num).toStringAsFixed(0)} kcal'),
                  onTap: () async {
                    final qtyCtrl = TextEditingController(text: '1');
                    await showModalBottomSheet(
                      context: context,
                      backgroundColor: GymColors.surface,
                      builder: (_) => Directionality(
                        textDirection: TextDirection.rtl,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(f['name'] as String, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                              const SizedBox(height: 12),
                              TextField(controller: qtyCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'عدد الحصص')),
                              const SizedBox(height: 12),
                              PrimaryGlowButton(
                                label: 'إضافة لليوم',
                                onPressed: () async {
                                  final qty = double.tryParse(qtyCtrl.text.replaceAll(',', '.')) ?? 1;
                                  final w = ((f['serving_weight_g'] as num?) ?? 100).toDouble() * qty;
                                  await widget.db.insert('nutrition_logs', {
                                    'id': 'nut_${DateTime.now().microsecondsSinceEpoch}',
                                    'day_key': dayKeyOf(), 'meal_type': 'غداء', 'food_id': f['id'],
                                    'food_name': f['name'], 'unit': 'serving', 'quantity': qty, 'grams': w,
                                    'is_manual_override': 0,
                                    'calories': (f['calories'] as num).toDouble() * qty,
                                    'protein_g': (f['protein_g'] as num).toDouble() * qty,
                                    'carbs_g': (f['carbs_g'] as num).toDouble() * qty,
                                    'fat_g': (f['fat_g'] as num).toDouble() * qty,
                                  });
                                  if (context.mounted) Navigator.pop(context);
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportsScreen extends StatefulWidget {
  final Database db;
  const _ReportsScreen({required this.db});
  @override
  State<_ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<_ReportsScreen> {
  int _daysWindow = 7;
  double _vol = 0, _prevVol = 0;
  int _daysCount = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final now = DateTime.now();
    final start = dayKeyOf(now.subtract(Duration(days: _daysWindow - 1)));
    final prevEnd = dayKeyOf(now.subtract(Duration(days: _daysWindow)));
    final prevStart = dayKeyOf(now.subtract(Duration(days: (_daysWindow * 2) - 1)));

    final cur = await widget.db.rawQuery('''
      SELECT COALESCE(SUM(ws.weight_kg*ws.reps),0) v, COUNT(DISTINCT w.day_key) d
      FROM workouts w LEFT JOIN workout_sets ws ON ws.workout_id = w.id AND ws.completed = 1
      WHERE w.day_key >= ?
    ''', [start]);
    final prev = await widget.db.rawQuery('''
      SELECT COALESCE(SUM(ws.weight_kg*ws.reps),0) v
      FROM workouts w LEFT JOIN workout_sets ws ON ws.workout_id = w.id AND ws.completed = 1
      WHERE w.day_key BETWEEN ? AND ?
    ''', [prevStart, prevEnd]);

    if (!mounted) return;
    setState(() {
      _vol = (cur.first['v'] as num?)?.toDouble() ?? 0;
      _daysCount = (cur.first['d'] as num?)?.toInt() ?? 0;
      _prevVol = (prev.first['v'] as num?)?.toDouble() ?? 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final double? delta = _prevVol > 0 ? ((_vol - _prevVol) / _prevVol) * 100 : null;
    return Scaffold(
      appBar: AppBar(title: const Text('التقارير')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 7, label: Text('أسبوعي')),
                ButtonSegment(value: 30, label: Text('شهري')),
                ButtonSegment(value: 365, label: Text('سنوي')),
              ],
              selected: {_daysWindow},
              onSelectionChanged: (s) {
                _daysWindow = s.first;
                _load();
              },
            ),
            const SizedBox(height: 16),
            GymCard(
              glow: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('إجمالي الحمل (Volume)', style: TextStyle(color: GymColors.textSecondary)),
                  Text('${_vol.toStringAsFixed(0)} كجم', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
                  Text('أيام التمرين: $_daysCount يوم'),
                  if (delta != null)
                    Text(
                      '${delta >= 0 ? '▲ +' : '▼ '}${delta.toStringAsFixed(1)}% مقارنة بالفترة السابقة',
                      style: TextStyle(color: delta >= 0 ? Colors.greenAccent : Colors.redAccent, fontWeight: FontWeight.bold),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
