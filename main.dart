import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

void main() {
  runApp(const MoneyStudyApp());
}

// ---------------- Dark Premium Theme ----------------
const kBg = Color(0xFF0B0B10);
const kSurface = Color(0xFF16161F);
const kSurface2 = Color(0xFF1E1E2A);
const kGold = Color(0xFFF5C542);
const kGreen = Color(0xFF2ECC71);
const kRed = Color(0xFFFF5A5A);
const kBlue = Color(0xFF4DA3FF);
const kText = Color(0xFFF2F2F7);
const kMuted = Color(0xFF9A9AB0);

// ---------------- Models ----------------

class Income {
  String id;
  double amount;
  String source;
  String method;
  String date;
  String note;
  Income({required this.id, required this.amount, required this.source, required this.method, required this.date, this.note = ''});
  Map<String, dynamic> toJson() => {'id': id, 'amount': amount, 'source': source, 'method': method, 'date': date, 'note': note};
  factory Income.fromJson(Map<String, dynamic> j) => Income(id: j['id'], amount: (j['amount'] as num).toDouble(), source: j['source'] ?? '', method: j['method'] ?? 'UPI', date: j['date'] ?? '', note: j['note'] ?? '');
}

class Expense {
  String id;
  double amount;
  String category;
  String date;
  String note;
  Expense({required this.id, required this.amount, required this.category, required this.date, this.note = ''});
  Map<String, dynamic> toJson() => {'id': id, 'amount': amount, 'category': category, 'date': date, 'note': note};
  factory Expense.fromJson(Map<String, dynamic> j) => Expense(id: j['id'], amount: (j['amount'] as num).toDouble(), category: j['category'] ?? '', date: j['date'] ?? '', note: j['note'] ?? '');
}

class Loan {
  String id;
  String name;
  double total;
  double monthly;
  double paid;
  String note;
  Loan({required this.id, required this.name, required this.total, this.monthly = 0, this.paid = 0, this.note = ''});
  double get remaining => total - paid;
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'total': total, 'monthly': monthly, 'paid': paid, 'note': note};
  factory Loan.fromJson(Map<String, dynamic> j) => Loan(id: j['id'], name: j['name'] ?? '', total: (j['total'] as num).toDouble(), monthly: (j['monthly'] as num?)?.toDouble() ?? 0, paid: (j['paid'] as num?)?.toDouble() ?? 0, note: j['note'] ?? '');
}

class Salary {
  String id;
  double amount;
  String date;
  Salary({required this.id, required this.amount, required this.date});
  Map<String, dynamic> toJson() => {'id': id, 'amount': amount, 'date': date};
  factory Salary.fromJson(Map<String, dynamic> j) => Salary(id: j['id'], amount: (j['amount'] as num).toDouble(), date: j['date'] ?? '');
}

class Topic {
  String id;
  String subject;
  String name;
  bool done;
  Topic({required this.id, required this.subject, required this.name, this.done = false});
  Map<String, dynamic> toJson() => {'id': id, 'subject': subject, 'name': name, 'done': done};
  factory Topic.fromJson(Map<String, dynamic> j) => Topic(id: j['id'], subject: j['subject'] ?? '', name: j['name'] ?? '', done: j['done'] ?? false);
}

class StudyLog {
  String id;
  String date;
  String subject;
  int minutes;
  String note;
  StudyLog({required this.id, required this.date, required this.subject, required this.minutes, this.note = ''});
  Map<String, dynamic> toJson() => {'id': id, 'date': date, 'subject': subject, 'minutes': minutes, 'note': note};
  factory StudyLog.fromJson(Map<String, dynamic> j) => StudyLog(id: j['id'], date: j['date'] ?? '', subject: j['subject'] ?? '', minutes: j['minutes'] ?? 0, note: j['note'] ?? '');
}

class Exam {
  String id;
  String name;
  String date;
  String note;
  Exam({required this.id, required this.name, this.date = '', this.note = ''});
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'date': date, 'note': note};
  factory Exam.fromJson(Map<String, dynamic> j) => Exam(id: j['id'], name: j['name'] ?? '', date: j['date'] ?? '', note: j['note'] ?? '');
}

class Todo {
  String id;
  String text;
  String date;
  bool done;
  Todo({required this.id, required this.text, required this.date, this.done = false});
  Map<String, dynamic> toJson() => {'id': id, 'text': text, 'date': date, 'done': done};
  factory Todo.fromJson(Map<String, dynamic> j) => Todo(id: j['id'], text: j['text'] ?? '', date: j['date'] ?? '', done: j['done'] ?? false);
}

class Playlist {
  String id;
  String name;
  String url;
  Playlist({required this.id, required this.name, required this.url});
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'url': url};
  factory Playlist.fromJson(Map<String, dynamic> j) => Playlist(id: j['id'], name: j['name'] ?? '', url: j['url'] ?? '');
}

// Ek combined transaction (income ya expense) - Transactions tab ke liye
class Txn {
  final bool isIncome;
  final double amount;
  final String title;
  final String subtitle;
  final String date;
  final String id;
  Txn({required this.isIncome, required this.amount, required this.title, required this.subtitle, required this.date, required this.id});
}

// ---------------- Store ----------------

class Store extends ChangeNotifier {
  List<Income> incomes = [];
  List<Expense> expenses = [];
  List<Loan> loans = [];
  List<Salary> salaries = [];
  List<Topic> topics = [];
  List<StudyLog> studyLogs = [];
  List<Exam> exams = [];
  List<Todo> todos = [];
  List<Playlist> playlists = [];
  Map<String, double> budgets = {};
  double savingsTarget = 0;
  double savingsSaved = 0;
  Map<String, bool> caDone = {};
  List<String> subjects = [];
  Map<String, String> subjectBooks = {};

  static String todayStr() {
    final d = DateTime.now();
    return '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  static String newId() => DateTime.now().microsecondsSinceEpoch.toString();

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('data_v3');
    if (raw == null) {
      await save();
      return;
    }
    final j = jsonDecode(raw) as Map<String, dynamic>;
    incomes = (j['incomes'] as List).map((e) => Income.fromJson(e)).toList();
    expenses = (j['expenses'] as List).map((e) => Expense.fromJson(e)).toList();
    loans = (j['loans'] as List).map((e) => Loan.fromJson(e)).toList();
    salaries = (j['salaries'] as List).map((e) => Salary.fromJson(e)).toList();
    topics = (j['topics'] as List).map((e) => Topic.fromJson(e)).toList();
    studyLogs = (j['studyLogs'] as List).map((e) => StudyLog.fromJson(e)).toList();
    exams = (j['exams'] as List).map((e) => Exam.fromJson(e)).toList();
    todos = (j['todos'] as List).map((e) => Todo.fromJson(e)).toList();
    playlists = ((j['playlists'] as List?) ?? []).map((e) => Playlist.fromJson(e)).toList();
    budgets = Map<String, dynamic>.from(j['budgets'] ?? {}).map((k, v) => MapEntry(k, (v as num).toDouble()));
    savingsTarget = (j['savingsTarget'] as num?)?.toDouble() ?? 0;
    savingsSaved = (j['savingsSaved'] as num?)?.toDouble() ?? 0;
    caDone = Map<String, bool>.from(j['caDone'] ?? {});
    subjects = List<String>.from(j['subjects'] ?? []);
    subjectBooks = Map<String, String>.from(j['subjectBooks'] ?? {});
    notifyListeners();
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    final j = {
      'incomes': incomes.map((e) => e.toJson()).toList(),
      'expenses': expenses.map((e) => e.toJson()).toList(),
      'loans': loans.map((e) => e.toJson()).toList(),
      'salaries': salaries.map((e) => e.toJson()).toList(),
      'topics': topics.map((e) => e.toJson()).toList(),
      'studyLogs': studyLogs.map((e) => e.toJson()).toList(),
      'exams': exams.map((e) => e.toJson()).toList(),
      'todos': todos.map((e) => e.toJson()).toList(),
      'playlists': playlists.map((e) => e.toJson()).toList(),
      'budgets': budgets,
      'savingsTarget': savingsTarget,
      'savingsSaved': savingsSaved,
      'caDone': caDone,
      'subjects': subjects,
      'subjectBooks': subjectBooks,
    };
    await p.setString('data_v3', jsonEncode(j));
    notifyListeners();
  }

  Salary? get currentSalary {
    if (salaries.isEmpty) return null;
    final sorted = [...salaries]..sort((a, b) => b.date.compareTo(a.date));
    return sorted.first;
  }

  String get cycleStart => currentSalary?.date ?? '2026-01-01';
  double get cycleIncome => incomes.where((i) => i.date.compareTo(cycleStart) >= 0).fold(0.0, (s, i) => s + i.amount);
  double get cycleExpense => expenses.where((e) => e.date.compareTo(cycleStart) >= 0).fold(0.0, (s, e) => s + e.amount);
  double get cycleBalance => (currentSalary?.amount ?? 0) + cycleIncome - cycleExpense;
  double get totalLoanRemaining => loans.fold(0.0, (s, l) => s + l.remaining);
  double get monthlyEmi => loans.fold(0.0, (s, l) => s + l.monthly);
  int get topicsDone => topics.where((t) => t.done).length;

  Map<String, double> get categorySpend {
    final map = <String, double>{};
    for (final e in expenses.where((e) => e.date.compareTo(cycleStart) >= 0)) {
      map[e.category] = (map[e.category] ?? 0) + e.amount;
    }
    return map;
  }

  double get dailyAverage {
    final start = DateTime.tryParse(cycleStart);
    if (start == null) return 0;
    final days = DateTime.now().difference(start).inDays + 1;
    if (days <= 0) return 0;
    return cycleExpense / days;
  }

  List<Txn> get allTransactions {
    final list = <Txn>[];
    for (final i in incomes) {
      list.add(Txn(isIncome: true, amount: i.amount, title: i.source, subtitle: '${i.method}${i.note.isEmpty ? '' : ' | ${i.note}'}', date: i.date, id: i.id));
    }
    for (final e in expenses) {
      list.add(Txn(isIncome: false, amount: e.amount, title: e.category, subtitle: e.note, date: e.date, id: e.id));
    }
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  int get caStreak {
    int streak = 0;
    var d = DateTime.now();
    while (true) {
      final key = '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      if (caDone[key] == true) {
        streak++;
        d = d.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }
    return streak;
  }
}

// ---------------- App ----------------

class MoneyStudyApp extends StatefulWidget {
  const MoneyStudyApp({super.key});
  @override
  State<MoneyStudyApp> createState() => _MoneyStudyAppState();
}

class _MoneyStudyAppState extends State<MoneyStudyApp> {
  final Store store = Store();
  int tab = 0;

  @override
  void initState() {
    super.initState();
    store.load();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Money and Study Manager',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: kBg,
        colorScheme: const ColorScheme.dark(primary: kGold, surface: kSurface, onSurface: kText),
        appBarTheme: const AppBarTheme(backgroundColor: kBg, foregroundColor: kText, elevation: 0),
        cardTheme: CardThemeData(color: kSurface, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: kSurface,
          indicatorColor: kGold.withValues(alpha: 0.2),
          labelTextStyle: WidgetStateProperty.all(const TextStyle(color: kText, fontSize: 11)),
          iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(color: states.contains(WidgetState.selected) ? kGold : kMuted)),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: kSurface2,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
          labelStyle: const TextStyle(color: kMuted),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(backgroundColor: kGold, foregroundColor: Colors.black, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
        ),
        checkboxTheme: CheckboxThemeData(
          fillColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? kGold : kSurface2),
          checkColor: WidgetStateProperty.all(Colors.black),
        ),
      ),
      home: AnimatedBuilder(
        animation: store,
        builder: (context, _) {
          final pages = [
            TodayPage(store: store),
            MoneyPage(store: store),
            TransactionsPage(store: store),
            StudyPage(store: store),
            ExamsPage(store: store),
          ];
          return Scaffold(
            appBar: AppBar(
              title: const Text('Money & Study', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5)),
              actions: const [
                Padding(padding: EdgeInsets.only(right: 16), child: Icon(Icons.workspace_premium, color: kGold)),
              ],
            ),
            body: pages[tab],
            bottomNavigationBar: NavigationBar(
              selectedIndex: tab,
              onDestinationSelected: (i) => setState(() => tab = i),
              destinations: const [
                NavigationDestination(icon: Icon(Icons.today_outlined), selectedIcon: Icon(Icons.today), label: 'Today'),
                NavigationDestination(icon: Icon(Icons.account_balance_wallet_outlined), selectedIcon: Icon(Icons.account_balance_wallet), label: 'Money'),
                NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: 'Transactions'),
                NavigationDestination(icon: Icon(Icons.menu_book_outlined), selectedIcon: Icon(Icons.menu_book), label: 'Study'),
                NavigationDestination(icon: Icon(Icons.assignment_outlined), selectedIcon: Icon(Icons.assignment), label: 'Exams'),
              ],
            ),
          );
        },
      ),
    );
  }
}

String rs(double v) => 'Rs. ${v.toStringAsFixed(0)}';

String categoryIcon(String cat) {
  final c = cat.toLowerCase();
  if (c.contains('khana') || c.contains('food') || c.contains('hotel') || c.contains('restaurant')) return '🍔';
  if (c.contains('travel') || c.contains('petrol') || c.contains('bike') || c.contains('car') || c.contains('bus')) return '🚗';
  if (c.contains('recharge') || c.contains('mobile') || c.contains('phone') || c.contains('jio')) return '📱';
  if (c.contains('bijli') || c.contains('bill') || c.contains('rent') || c.contains('kiraya')) return '🏠';
  if (c.contains('padhai') || c.contains('book') || c.contains('study') || c.contains('course')) return '📚';
  if (c.contains('dawa') || c.contains('health') || c.contains('medical')) return '💊';
  if (c.contains('kapda') || c.contains('cloth') || c.contains('shopping')) return '🛍️';
  if (c.contains('emi') || c.contains('loan')) return '🏦';
  return '💸';
}

Widget sectionTitle(String t) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 10),
      child: Text(t, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: kText)),
    );

Widget premiumCard({required Widget child, EdgeInsets margin = const EdgeInsets.symmetric(horizontal: 16, vertical: 6)}) {
  return Container(
    margin: margin,
    decoration: BoxDecoration(
      color: kSurface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
    ),
    child: child,
  );
}

AlertDialog darkDialog({required String title, required Widget content, required List<Widget> actions}) {
  return AlertDialog(
    backgroundColor: kSurface,
    title: Text(title, style: const TextStyle(color: kText)),
    content: content,
    actions: actions,
  );
}

Widget cancelBtn(BuildContext context) => TextButton(
      onPressed: () => Navigator.pop(context),
      child: const Text('Cancel', style: TextStyle(color: kMuted)),
    );

// ---------------- Today ----------------

class TodayPage extends StatelessWidget {
  final Store store;
  const TodayPage({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final today = Store.todayStr();
    final todaysTodos = store.todos.where((t) => t.date == today).toList();
    final pendingOld = store.todos.where((t) => t.date.compareTo(today) < 0 && !t.done).toList();
    return ListView(
      children: [
        Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(colors: [Color(0xFF2A2118), Color(0xFF16161F)], begin: Alignment.topLeft, end: Alignment.bottomRight),
            border: Border.all(color: kGold.withValues(alpha: 0.35)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('IS SALARY CYCLE ME BACHA HUA', style: TextStyle(fontSize: 11, color: kMuted, letterSpacing: 1.5)),
              const SizedBox(height: 8),
              Text(rs(store.cycleBalance), style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: kGold)),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _miniStat('Salary', rs(store.currentSalary?.amount ?? 0), kText),
                  _miniStat('Extra', rs(store.cycleIncome), kGreen),
                  _miniStat('Kharcha', rs(store.cycleExpense), kRed),
                ],
              ),
              const SizedBox(height: 12),
              Text('Cycle shuru: ${store.cycleStart}  |  EMI due: ${rs(store.monthlyEmi)}  |  Roz avg: ${rs(store.dailyAverage)}', style: const TextStyle(color: kMuted, fontSize: 12)),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: kGreen, foregroundColor: Colors.black),
                icon: const Icon(Icons.add),
                label: const Text('Income'),
                onPressed: () => _quickIncome(context),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: kRed, foregroundColor: Colors.white),
                icon: const Icon(Icons.remove),
                label: const Text('Kharcha'),
                onPressed: () => _quickExpense(context),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        premiumCard(
          child: CheckboxListTile(
            title: const Text('Aaj ka Current Affairs', style: TextStyle(color: kText, fontWeight: FontWeight.w600)),
            subtitle: Text('Daily Current Affairs  |  Streak: ${store.caStreak} din', style: const TextStyle(color: kMuted)),
            value: store.caDone[today] ?? false,
            onChanged: (v) {
              store.caDone[today] = v ?? false;
              store.save();
            },
          ),
        ),
        if (store.loans.any((l) => l.monthly > 0 && l.remaining > 0)) ...[
          sectionTitle('EMI Reminder'),
          ...store.loans.where((l) => l.monthly > 0 && l.remaining > 0).map((l) => premiumCard(
                child: ListTile(
                  leading: const CircleAvatar(backgroundColor: Color(0xFF2A2118), child: Icon(Icons.alarm, color: kGold, size: 18)),
                  title: Text(l.name, style: const TextStyle(color: kText, fontWeight: FontWeight.w600)),
                  subtitle: Text('EMI: ${rs(l.monthly)}  |  Baki: ${rs(l.remaining)}', style: const TextStyle(color: kMuted)),
                ),
              )),
        ],
        sectionTitle('Aaj ke To-Do'),
        ...pendingOld.map((t) => _todoTile(context, t, old: true)),
        ...todaysTodos.map((t) => _todoTile(context, t)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: FilledButton.icon(
            icon: const Icon(Icons.add),
            label: const Text('To-Do Add Karo'),
            onPressed: () => _addTodo(context),
          ),
        ),
        sectionTitle('Study Progress'),
        premiumCard(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                SizedBox(
                  width: 56,
                  height: 56,
                  child: CircularProgressIndicator(
                    value: store.topics.isEmpty ? 0 : store.topicsDone / store.topics.length,
                    strokeWidth: 6,
                    color: kGold,
                    backgroundColor: kSurface2,
                  ),
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${store.topicsDone} / ${store.topics.length} Topics', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: kText)),
                    const Text('Syllabus progress', style: TextStyle(color: kMuted)),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _miniStat(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: kMuted, fontSize: 11)),
        Text(value, style: TextStyle(color: color, fontSize: 15, fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _todoTile(BuildContext context, Todo t, {bool old = false}) {
    return premiumCard(
      child: CheckboxListTile(
        title: Text(t.text, style: TextStyle(color: kText, decoration: t.done ? TextDecoration.lineThrough : null)),
        subtitle: old ? Text('Purana pending (${t.date})', style: const TextStyle(color: kMuted)) : null,
        value: t.done,
        onChanged: (v) {
          t.done = v ?? false;
          store.save();
        },
        secondary: Row(mainAxisSize: MainAxisSize.min, children: [
          IconButton(icon: const Icon(Icons.edit_outlined, color: kMuted), onPressed: () => _editTodo(context, t)),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: kMuted),
            onPressed: () {
              store.todos.remove(t);
              store.save();
            },
          ),
        ]),
      ),
    );
  }

  void _editTodo(BuildContext context, Todo t) {
    final c = TextEditingController(text: t.text);
    showDialog(
      context: context,
      builder: (_) => darkDialog(
        title: 'To-Do Edit Karo',
        content: TextField(controller: c, style: const TextStyle(color: kText), decoration: const InputDecoration(labelText: 'Kaam likho'), autofocus: true),
        actions: [
          cancelBtn(context),
          FilledButton(
            onPressed: () {
              if (c.text.trim().isNotEmpty) {
                t.text = c.text.trim();
                store.save();
              }
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _quickIncome(BuildContext context) {
    final amt = TextEditingController();
    final src = TextEditingController();
    String method = 'UPI';
    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setS) => darkDialog(
          title: 'Income Add Karo',
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: amt, keyboardType: TextInputType.number, style: const TextStyle(color: kText), decoration: const InputDecoration(labelText: 'Amount'), autofocus: true),
            const SizedBox(height: 10),
            TextField(controller: src, style: const TextStyle(color: kText), decoration: const InputDecoration(labelText: 'Kisne diya')),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: method,
              dropdownColor: kSurface2,
              style: const TextStyle(color: kText),
              items: ['UPI', 'Cash', 'Online', 'Bank Transfer'].map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
              onChanged: (v) => setS(() => method = v ?? 'UPI'),
              decoration: const InputDecoration(labelText: 'Kaise aaya'),
            ),
          ]),
          actions: [
            cancelBtn(context),
            FilledButton(
              onPressed: () {
                final v = double.tryParse(amt.text) ?? 0;
                if (v > 0) {
                  store.incomes.add(Income(id: Store.newId(), amount: v, source: src.text.trim(), method: method, date: Store.todayStr()));
                  store.save();
                }
                Navigator.pop(context);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _quickExpense(BuildContext context) {
    final amt = TextEditingController();
    final cat = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => darkDialog(
        title: 'Kharcha Add Karo',
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: amt, keyboardType: TextInputType.number, style: const TextStyle(color: kText), decoration: const InputDecoration(labelText: 'Amount'), autofocus: true),
          const SizedBox(height: 10),
          TextField(controller: cat, style: const TextStyle(color: kText), decoration: const InputDecoration(labelText: 'Kis cheez par')),
        ]),
        actions: [
          cancelBtn(context),
          FilledButton(
            onPressed: () {
              final v = double.tryParse(amt.text) ?? 0;
              if (v > 0) {
                store.expenses.add(Expense(id: Store.newId(), amount: v, category: cat.text.trim(), date: Store.todayStr()));
                store.save();
              }
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _addTodo(BuildContext context) {
    final c = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => darkDialog(
        title: 'To-Do Add Karo',
        content: TextField(controller: c, style: const TextStyle(color: kText), decoration: const InputDecoration(labelText: 'Kaam likho'), autofocus: true),
        actions: [
          cancelBtn(context),
          FilledButton(
            onPressed: () {
              if (c.text.trim().isNotEmpty) {
                store.todos.add(Todo(id: Store.newId(), text: c.text.trim(), date: Store.todayStr()));
                store.save();
              }
              Navigator.pop(context);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}

// ---------------- Money ----------------

class MoneyPage extends StatefulWidget {
  final Store store;
  const MoneyPage({super.key, required this.store});
  @override
  State<MoneyPage> createState() => _MoneyPageState();
}

class _MoneyPageState extends State<MoneyPage> {
  String query = '';
  Store get store => widget.store;

  @override
  Widget build(BuildContext context) {
    final q = query.toLowerCase();
    final cycleIncomes = store.incomes.where((i) => i.date.compareTo(store.cycleStart) >= 0 && (q.isEmpty || i.source.toLowerCase().contains(q) || i.note.toLowerCase().contains(q))).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final cycleExpenses = store.expenses.where((e) => e.date.compareTo(store.cycleStart) >= 0 && (q.isEmpty || e.category.toLowerCase().contains(q) || e.note.toLowerCase().contains(q))).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final spendEntries = store.categorySpend.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final sortedSalaries = [...store.salaries]..sort((a, b) => a.date.compareTo(b.date));

    return ListView(
      children: [
        Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(colors: [Color(0xFF2A2118), Color(0xFF16161F)], begin: Alignment.topLeft, end: Alignment.bottomRight),
            border: Border.all(color: kGold.withValues(alpha: 0.35)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('SALARY CYCLE  •  ${store.cycleStart} SE', style: const TextStyle(fontSize: 11, color: kMuted, letterSpacing: 1.5)),
              const SizedBox(height: 8),
              Text(rs(store.cycleBalance), style: const TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: kGold)),
              const SizedBox(height: 6),
              Text('Salary ${rs(store.currentSalary?.amount ?? 0)} + Extra ${rs(store.cycleIncome)} - Kharcha ${rs(store.cycleExpense)}', style: const TextStyle(color: kMuted, fontSize: 12)),
              const SizedBox(height: 14),
              FilledButton.icon(
                icon: const Icon(Icons.payments),
                label: const Text('Salary Aaya - Record Karo'),
                onPressed: () => _salaryDialog(context),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            style: const TextStyle(color: kText),
            decoration: const InputDecoration(
              hintText: 'Search karo (naam / category)',
              hintStyle: TextStyle(color: kMuted),
              prefixIcon: Icon(Icons.search, color: kMuted),
            ),
            onChanged: (v) => setState(() => query = v),
          ),
        ),
        sectionTitle('Kharcha Chart (Category-wise)'),
        premiumCard(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: spendEntries.isEmpty
                ? const Text('Abhi koi kharcha nahi hai', style: TextStyle(color: kMuted))
                : Column(
                    children: spendEntries.map((e) {
                      final maxV = spendEntries.first.value;
                      final limit = store.budgets[e.key];
                      final over = limit != null && e.value > limit;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('${categoryIcon(e.key)} ${e.key}', style: const TextStyle(color: kText)),
                                Text(
                                  limit != null ? '${rs(e.value)} / ${rs(limit)}' : rs(e.value),
                                  style: TextStyle(color: over ? kRed : kMuted, fontWeight: over ? FontWeight.bold : FontWeight.normal),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(value: maxV == 0 ? 0 : e.value / maxV, minHeight: 10, color: over ? kRed : kGold, backgroundColor: kSurface2),
                            ),
                            if (over) const Text('Budget limit cross ho gaya!', style: TextStyle(color: kRed, fontSize: 11)),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: kGold, side: const BorderSide(color: kGold)),
            icon: const Icon(Icons.tune),
            label: const Text('Budget Limit Set Karo'),
            onPressed: () => _budgetDialog(context),
          ),
        ),
        sectionTitle('Savings Goal'),
        premiumCard(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (store.savingsTarget > 0) ...[
                  Text('Target: ${rs(store.savingsTarget)}  |  Bachaya: ${rs(store.savingsSaved)}', style: const TextStyle(color: kText, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: store.savingsTarget == 0 ? 0 : (store.savingsSaved / store.savingsTarget).clamp(0, 1),
                      minHeight: 12,
                      color: kGreen,
                      backgroundColor: kSurface2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('${((store.savingsSaved / store.savingsTarget) * 100).toStringAsFixed(0)}% complete  |  Roz ka average kharcha: ${rs(store.dailyAverage)}', style: const TextStyle(color: kMuted)),
                ] else
                  Text('Roz ka average kharcha: ${rs(store.dailyAverage)}', style: const TextStyle(color: kText)),
                const SizedBox(height: 12),
                FilledButton.icon(
                  icon: const Icon(Icons.savings_outlined),
                  label: const Text('Savings Goal Set / Update Karo'),
                  onPressed: () => _savingsDialog(context),
                ),
              ],
            ),
          ),
        ),
        sectionTitle('Paisa Aaya (Income)'),
        ...cycleIncomes.map((i) => premiumCard(
              child: ListTile(
                leading: const CircleAvatar(backgroundColor: Color(0xFF14301F), child: Icon(Icons.arrow_downward, color: kGreen, size: 18)),
                title: Text('${rs(i.amount)} - ${i.source}', style: const TextStyle(color: kText, fontWeight: FontWeight.w600)),
                subtitle: Text('${i.method} | ${i.date}${i.note.isEmpty ? '' : ' | ${i.note}'}', style: const TextStyle(color: kMuted)),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(icon: const Icon(Icons.edit_outlined, color: kMuted), onPressed: () => _incomeDialog(context, existing: i)),
                  IconButton(icon: const Icon(Icons.delete_outline, color: kMuted), onPressed: () { store.incomes.remove(i); store.save(); }),
                ]),
              ),
            )),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: kGreen, side: const BorderSide(color: kGreen)),
            icon: const Icon(Icons.add),
            label: const Text('Income Add Karo'),
            onPressed: () => _incomeDialog(context),
          ),
        ),
        sectionTitle('Paisa Gaya (Kharcha)'),
        ...cycleExpenses.map((e) => premiumCard(
              child: ListTile(
                leading: const CircleAvatar(backgroundColor: Color(0xFF331818), child: Icon(Icons.arrow_upward, color: kRed, size: 18)),
                title: Text('${categoryIcon(e.category)} ${rs(e.amount)} - ${e.category}', style: const TextStyle(color: kText, fontWeight: FontWeight.w600)),
                subtitle: Text('${e.date}${e.note.isEmpty ? '' : ' | ${e.note}'}', style: const TextStyle(color: kMuted)),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(icon: const Icon(Icons.edit_outlined, color: kMuted), onPressed: () => _expenseDialog(context, existing: e)),
                  IconButton(icon: const Icon(Icons.delete_outline, color: kMuted), onPressed: () { store.expenses.remove(e); store.save(); }),
                ]),
              ),
            )),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: kRed, side: const BorderSide(color: kRed)),
            icon: const Icon(Icons.add),
            label: const Text('Kharcha Add Karo'),
            onPressed: () => _expenseDialog(context),
          ),
        ),
        sectionTitle('Loans (Total baki: ${rs(store.totalLoanRemaining)})'),
        ...store.loans.map((l) => premiumCard(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(child: Text(l.name, style: const TextStyle(fontWeight: FontWeight.bold, color: kText))),
                      IconButton(icon: const Icon(Icons.edit_outlined, color: kMuted), onPressed: () => _loanDialog(context, existing: l)),
                      IconButton(icon: const Icon(Icons.delete_outline, color: kMuted), onPressed: () { store.loans.remove(l); store.save(); }),
                    ]),
                    Text('Total: ${rs(l.total)} | Paid: ${rs(l.paid)} | Baki: ${rs(l.remaining)}', style: const TextStyle(color: kMuted)),
                    if (l.monthly > 0) Text('Monthly EMI: ${rs(l.monthly)}', style: const TextStyle(color: kMuted)),
                    if (l.note.isNotEmpty) Text(l.note, style: const TextStyle(color: kMuted)),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(value: l.total == 0 ? 0 : l.paid / l.total, minHeight: 8, color: kGold, backgroundColor: kSurface2),
                    ),
                  ],
                ),
              ),
            )),
        Padding(
          padding: const EdgeInsets.all(16),
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: kGold, side: const BorderSide(color: kGold)),
            icon: const Icon(Icons.add),
            label: const Text('Loan Add Karo'),
            onPressed: () => _loanDialog(context),
          ),
        ),
        sectionTitle('Cycle Report (Income vs Kharcha)'),
        if (sortedSalaries.isEmpty)
          premiumCard(child: const Padding(padding: EdgeInsets.all(16), child: Text('Salary record karne par report dikhegi', style: TextStyle(color: kMuted))))
        else
          ...sortedSalaries.reversed.map((s) {
            final idx = sortedSalaries.indexOf(s);
            final end = idx + 1 < sortedSalaries.length ? sortedSalaries[idx + 1].date : '9999-12-31';
            final inc = store.incomes.where((i) => i.date.compareTo(s.date) >= 0 && i.date.compareTo(end) < 0).fold(0.0, (sum, i) => sum + i.amount);
            final exp = store.expenses.where((e) => e.date.compareTo(s.date) >= 0 && e.date.compareTo(end) < 0).fold(0.0, (sum, e) => sum + e.amount);
            final totalIn = s.amount + inc;
            final maxV = totalIn > exp ? totalIn : exp;
            return premiumCard(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Cycle: ${s.date} se', style: const TextStyle(color: kText, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    Text('Income: ${rs(totalIn)}', style: const TextStyle(color: kGreen)),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(value: maxV == 0 ? 0 : totalIn / maxV, minHeight: 10, color: kGreen, backgroundColor: kSurface2),
                    ),
                    const SizedBox(height: 8),
                    Text('Kharcha: ${rs(exp)}', style: const TextStyle(color: kRed)),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(value: maxV == 0 ? 0 : exp / maxV, minHeight: 10, color: kRed, backgroundColor: kSurface2),
                    ),
                    const SizedBox(height: 8),
                    Text('Bacha: ${rs(totalIn - exp)}', style: const TextStyle(color: kGold, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            );
          }),
        sectionTitle('Salary History'),
        ...([...store.salaries]..sort((a, b) => b.date.compareTo(a.date))).map((s) => premiumCard(
              child: ListTile(
                leading: const CircleAvatar(backgroundColor: Color(0xFF2A2118), child: Icon(Icons.payments_outlined, color: kGold, size: 18)),
                title: Text(rs(s.amount), style: const TextStyle(color: kText, fontWeight: FontWeight.w600)),
                subtitle: Text(s.date, style: const TextStyle(color: kMuted)),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(icon: const Icon(Icons.edit_outlined, color: kMuted), onPressed: () => _editSalary(context, s)),
                  IconButton(icon: const Icon(Icons.delete_outline, color: kMuted), onPressed: () { store.salaries.remove(s); store.save(); }),
                ]),
              ),
            )),
        const SizedBox(height: 24),
      ],
    );
  }

  void _salaryDialog(BuildContext context) {
    final amt = TextEditingController();
    final date = TextEditingController(text: Store.todayStr());
    showDialog(
      context: context,
      builder: (_) => darkDialog(
        title: 'Salary Record Karo',
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: amt, keyboardType: TextInputType.number, style: const TextStyle(color: kText), decoration: const InputDecoration(labelText: 'Amount')),
          const SizedBox(height: 10),
          TextField(controller: date, style: const TextStyle(color: kText), decoration: const InputDecoration(labelText: 'Date (yyyy-MM-dd)')),
        ]),
        actions: [
          cancelBtn(context),
          FilledButton(
            onPressed: () {
              final v = double.tryParse(amt.text) ?? 0;
              if (v > 0) {
                store.salaries.add(Salary(id: Store.newId(), amount: v, date: date.text.trim()));
                store.save();
              }
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _editSalary(BuildContext context, Salary s) {
    final amt = TextEditingController(text: s.amount.toStringAsFixed(0));
    final date = TextEditingController(text: s.date);
    showDialog(
      context: context,
      builder: (_) => darkDialog(
        title: 'Salary Edit Karo',
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: amt, keyboardType: TextInputType.number, style: const TextStyle(color: kText), decoration: const InputDecoration(labelText: 'Amount')),
          const SizedBox(height: 10),
          TextField(controller: date, style: const TextStyle(color: kText), decoration: const InputDecoration(labelText: 'Date (yyyy-MM-dd)')),
        ]),
        actions: [
          cancelBtn(context),
          FilledButton(
            onPressed: () {
              s.amount = double.tryParse(amt.text) ?? s.amount;
              s.date = date.text.trim();
              store.save();
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _budgetDialog(BuildContext context) {
    final cat = TextEditingController();
    final limit = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => darkDialog(
        title: 'Budget Limit Set Karo',
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: cat, style: const TextStyle(color: kText), decoration: const InputDecoration(labelText: 'Category (jaise: Khana)'), autofocus: true),
          const SizedBox(height: 10),
          TextField(controller: limit, keyboardType: TextInputType.number, style: const TextStyle(color: kText), decoration: const InputDecoration(labelText: 'Limit amount')),
          if (store.budgets.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text('Set ki hui limits:', style: TextStyle(color: kMuted)),
            ...store.budgets.entries.map((e) => Text('${e.key}: ${rs(e.value)}', style: const TextStyle(color: kText))),
          ],
        ]),
        actions: [
          cancelBtn(context),
          FilledButton(
            onPressed: () {
              final c = cat.text.trim();
              final v = double.tryParse(limit.text) ?? 0;
              if (c.isNotEmpty && v > 0) {
                store.budgets[c] = v;
                store.save();
              }
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _savingsDialog(BuildContext context) {
    final target = TextEditingController(text: store.savingsTarget > 0 ? store.savingsTarget.toStringAsFixed(0) : '');
    final saved = TextEditingController(text: store.savingsSaved > 0 ? store.savingsSaved.toStringAsFixed(0) : '');
    showDialog(
      context: context,
      builder: (_) => darkDialog(
        title: 'Savings Goal',
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: target, keyboardType: TextInputType.number, style: const TextStyle(color: kText), decoration: const InputDecoration(labelText: 'Target amount (kitna bachana hai)')),
          const SizedBox(height: 10),
          TextField(controller: saved, keyboardType: TextInputType.number, style: const TextStyle(color: kText), decoration: const InputDecoration(labelText: 'Ab tak kitna bachaya')),
        ]),
        actions: [
          cancelBtn(context),
          FilledButton(
            onPressed: () {
              store.savingsTarget = double.tryParse(target.text) ?? 0;
              store.savingsSaved = double.tryParse(saved.text) ?? 0;
              store.save();
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _incomeDialog(BuildContext context, {Income? existing}) {
    final amt = TextEditingController(text: existing?.amount.toStringAsFixed(0) ?? '');
    final src = TextEditingController(text: existing?.source ?? '');
    final date = TextEditingController(text: existing?.date ?? Store.todayStr());
    final note = TextEditingController(text: existing?.note ?? '');
    String method = existing?.method ?? 'UPI';
    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setS) => darkDialog(
          title: existing == null ? 'Income Add Karo' : 'Income Edit Karo',
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: amt, keyboardType: TextInputType.number, style: const TextStyle(color: kText), decoration: const InputDecoration(labelText: 'Amount')),
              const SizedBox(height: 10),
              TextField(controller: src, style: const TextStyle(color: kText), decoration: const InputDecoration(labelText: 'Kisne diya (source)')),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: method,
                dropdownColor: kSurface2,
                style: const TextStyle(color: kText),
                items: ['UPI', 'Cash', 'Online', 'Bank Transfer'].map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                onChanged: (v) => setS(() => method = v ?? 'UPI'),
                decoration: const InputDecoration(labelText: 'Kaise aaya'),
              ),
              const SizedBox(height: 10),
              TextField(controller: date, style: const TextStyle(color: kText), decoration: const InputDecoration(labelText: 'Date (yyyy-MM-dd)')),
              const SizedBox(height: 10),
              TextField(controller: note, style: const TextStyle(color: kText), decoration: const InputDecoration(labelText: 'Note (optional)')),
            ]),
          ),
          actions: [
            cancelBtn(context),
            FilledButton(
              onPressed: () {
                final v = double.tryParse(amt.text) ?? 0;
                if (existing == null) {
                  store.incomes.add(Income(id: Store.newId(), amount: v, source: src.text.trim(), method: method, date: date.text.trim(), note: note.text.trim()));
                } else {
                  existing.amount = v;
                  existing.source = src.text.trim();
                  existing.method = method;
                  existing.date = date.text.trim();
                  existing.note = note.text.trim();
                }
                store.save();
                Navigator.pop(context);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _expenseDialog(BuildContext context, {Expense? existing}) {
    final amt = TextEditingController(text: existing?.amount.toStringAsFixed(0) ?? '');
    final cat = TextEditingController(text: existing?.category ?? '');
    final date = TextEditingController(text: existing?.date ?? Store.todayStr());
    final note = TextEditingController(text: existing?.note ?? '');
    showDialog(
      context: context,
      builder: (_) => darkDialog(
        title: existing == null ? 'Kharcha Add Karo' : 'Kharcha Edit Karo',
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: amt, keyboardType: TextInputType.number, style: const TextStyle(color: kText), decoration: const InputDecoration(labelText: 'Amount')),
            const SizedBox(height: 10),
            TextField(controller: cat, style: const TextStyle(color: kText), decoration: const InputDecoration(labelText: 'Kis cheez par (category)')),
            const SizedBox(height: 10),
            TextField(controller: date, style: const TextStyle(color: kText), decoration: const InputDecoration(labelText: 'Date (yyyy-MM-dd)')),
            const SizedBox(height: 10),
            TextField(controller: note, style: const TextStyle(color: kText), decoration: const InputDecoration(labelText: 'Note (optional)')),
          ]),
        ),
        actions: [
          cancelBtn(context),
          FilledButton(
            onPressed: () {
              final v = double.tryParse(amt.text) ?? 0;
              if (existing == null) {
                store.expenses.add(Expense(id: Store.newId(), amount: v, category: cat.text.trim(), date: date.text.trim(), note: note.text.trim()));
              } else {
                existing.amount = v;
                existing.category = cat.text.trim();
                existing.date = date.text.trim();
                existing.note = note.text.trim();
              }
              store.save();
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _loanDialog(BuildContext context, {Loan? existing}) {
    final name = TextEditingController(text: existing?.name ?? '');
    final total = TextEditingController(text: existing?.total.toStringAsFixed(0) ?? '');
    final monthly = TextEditingController(text: existing?.monthly.toStringAsFixed(0) ?? '0');
    final paid = TextEditingController(text: existing?.paid.toStringAsFixed(0) ?? '0');
    final note = TextEditingController(text: existing?.note ?? '');
    showDialog(
      context: context,
      builder: (_) => darkDialog(
        title: existing == null ? 'Loan Add Karo' : 'Loan Edit Karo',
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: name, style: const TextStyle(color: kText), decoration: const InputDecoration(labelText: 'Loan ka naam')),
            const SizedBox(height: 10),
            TextField(controller: total, keyboardType: TextInputType.number, style: const TextStyle(color: kText), decoration: const InputDecoration(labelText: 'Total amount')),
            const SizedBox(height: 10),
            TextField(controller: monthly, keyboardType: TextInputType.number, style: const TextStyle(color: kText), decoration: const InputDecoration(labelText: 'Monthly EMI (0 agar nahi)')),
            const SizedBox(height: 10),
            TextField(controller: paid, keyboardType: TextInputType.number, style: const TextStyle(color: kText), decoration: const InputDecoration(labelText: 'Kitna paid ho gaya')),
            const SizedBox(height: 10),
            TextField(controller: note, style: const TextStyle(color: kText), decoration: const InputDecoration(labelText: 'Note (optional)')),
          ]),
        ),
        actions: [
          cancelBtn(context),
          FilledButton(
            onPressed: () {
              if (existing == null) {
                store.loans.add(Loan(id: Store.newId(), name: name.text.trim(), total: double.tryParse(total.text) ?? 0, monthly: double.tryParse(monthly.text) ?? 0, paid: double.tryParse(paid.text) ?? 0, note: note.text.trim()));
              } else {
                existing.name = name.text.trim();
                existing.total = double.tryParse(total.text) ?? 0;
                existing.monthly = double.tryParse(monthly.text) ?? 0;
                existing.paid = double.tryParse(paid.text) ?? 0;
                existing.note = note.text.trim();
              }
              store.save();
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

// ---------------- Transactions ----------------

class TransactionsPage extends StatefulWidget {
  final Store store;
  const TransactionsPage({super.key, required this.store});
  @override
  State<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends State<TransactionsPage> {
  String filter = 'All'; // All, Income, Expense
  String query = '';
  Store get store => widget.store;

  @override
  Widget build(BuildContext context) {
    var txns = store.allTransactions;
    if (filter == 'Income') txns = txns.where((t) => t.isIncome).toList();
    if (filter == 'Expense') txns = txns.where((t) => !t.isIncome).toList();
    if (query.isNotEmpty) {
      final q = query.toLowerCase();
      txns = txns.where((t) => t.title.toLowerCase().contains(q) || t.subtitle.toLowerCase().contains(q)).toList();
    }
    final totalIn = txns.where((t) => t.isIncome).fold(0.0, (s, t) => s + t.amount);
    final totalOut = txns.where((t) => !t.isIncome).fold(0.0, (s, t) => s + t.amount);

    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            style: const TextStyle(color: kText),
            decoration: const InputDecoration(
              hintText: 'Transaction search karo',
              hintStyle: TextStyle(color: kMuted),
              prefixIcon: Icon(Icons.search, color: kMuted),
            ),
            onChanged: (v) => setState(() => query = v),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: ['All', 'Income', 'Expense'].map((f) {
              final selected = filter == f;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(f),
                  selected: selected,
                  selectedColor: kGold,
                  backgroundColor: kSurface2,
                  labelStyle: TextStyle(color: selected ? Colors.black : kText),
                  onSelected: (_) => setState(() => filter = f),
                ),
              );
            }).toList(),
          ),
        ),
        premiumCard(
          margin: const EdgeInsets.all(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Total Aaya', style: TextStyle(color: kMuted, fontSize: 12)),
                  Text(rs(totalIn), style: const TextStyle(color: kGreen, fontSize: 18, fontWeight: FontWeight.bold)),
                ]),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Total Gaya', style: TextStyle(color: kMuted, fontSize: 12)),
                  Text(rs(totalOut), style: const TextStyle(color: kRed, fontSize: 18, fontWeight: FontWeight.bold)),
                ]),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Net', style: TextStyle(color: kMuted, fontSize: 12)),
                  Text(rs(totalIn - totalOut), style: const TextStyle(color: kGold, fontSize: 18, fontWeight: FontWeight.bold)),
                ]),
              ],
            ),
          ),
        ),
        if (txns.isEmpty)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: Text('Koi transaction nahi hai', style: TextStyle(color: kMuted))),
          )
        else
          ...txns.map((t) => premiumCard(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: t.isIncome ? const Color(0xFF14301F) : const Color(0xFF331818),
                    child: Icon(t.isIncome ? Icons.arrow_downward : Icons.arrow_upward, color: t.isIncome ? kGreen : kRed, size: 18),
                  ),
                  title: Text(t.isIncome ? t.title : '${categoryIcon(t.title)} ${t.title}', style: const TextStyle(color: kText, fontWeight: FontWeight.w600)),
                  subtitle: Text('${t.date}${t.subtitle.isEmpty ? '' : ' | ${t.subtitle}'}', style: const TextStyle(color: kMuted)),
                  trailing: Text(
                    '${t.isIncome ? '+' : '-'} ${rs(t.amount)}',
                    style: TextStyle(color: t.isIncome ? kGreen : kRed, fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                ),
              )),
        const SizedBox(height: 24),
      ],
    );
  }
}

// ---------------- Study ----------------

class StudyPage extends StatelessWidget {
  final Store store;
  const StudyPage({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final today = Store.todayStr();
    final todayLogs = store.studyLogs.where((l) => l.date == today).toList();
    final todayMinutes = todayLogs.fold(0, (s, l) => s + l.minutes);
    return ListView(
      children: [
        premiumCard(
          margin: const EdgeInsets.all(16),
          child: CheckboxListTile(
            title: const Text('Aaj ka Current Affairs', style: TextStyle(color: kText, fontWeight: FontWeight.w600)),
            subtitle: Text('Daily Current Affairs  |  Streak: ${store.caStreak} din', style: const TextStyle(color: kMuted)),
            value: store.caDone[today] ?? false,
            onChanged: (v) {
              store.caDone[today] = v ?? false;
              store.save();
            },
          ),
        ),
        sectionTitle('Meri Playlists (YouTube)'),
        ...store.playlists.map((pl) => premiumCard(
              child: ListTile(
                leading: const CircleAvatar(backgroundColor: Color(0xFF331818), child: Icon(Icons.play_arrow, color: kRed, size: 20)),
                title: Text(pl.name, style: const TextStyle(color: kText, fontWeight: FontWeight.w600)),
                subtitle: Text(pl.url, style: const TextStyle(color: kMuted, fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis),
                onTap: () async {
                  final uri = Uri.tryParse(pl.url);
                  if (uri != null && await canLaunchUrl(uri)) {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  }
                },
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(icon: const Icon(Icons.edit_outlined, color: kMuted), onPressed: () => _playlistDialog(context, existing: pl)),
                  IconButton(icon: const Icon(Icons.delete_outline, color: kMuted), onPressed: () { store.playlists.remove(pl); store.save(); }),
                ]),
              ),
            )),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: kRed, side: const BorderSide(color: kRed)),
            icon: const Icon(Icons.playlist_add),
            label: const Text('Add Playlist from YouTube'),
            onPressed: () => _playlistDialog(context),
          ),
        ),
        sectionTitle('Subjects (${store.topicsDone}/${store.topics.length} topics done)'),
        ...store.subjects.map((sub) {
          final subTopics = store.topics.where((t) => t.subject == sub).toList();
          final done = subTopics.where((t) => t.done).length;
          return premiumCard(
            child: ExpansionTile(
              iconColor: kGold,
              collapsedIconColor: kMuted,
              title: Row(children: [
                Expanded(child: Text(sub, style: const TextStyle(color: kText, fontWeight: FontWeight.w600))),
                IconButton(icon: const Icon(Icons.edit_outlined, color: kMuted, size: 20), onPressed: () => _editSubject(context, sub)),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: kMuted, size: 20),
                  onPressed: () {
                    store.subjects.remove(sub);
                    store.subjectBooks.remove(sub);
                    store.topics.removeWhere((t) => t.subject == sub);
                    store.save();
                  },
                ),
              ]),
              subtitle: Text('${store.subjectBooks[sub] ?? ''}  |  $done/${subTopics.length}', style: const TextStyle(color: kMuted)),
              children: [
                ...subTopics.map((t) => CheckboxListTile(
                      title: Text(t.name, style: TextStyle(color: kText, decoration: t.done ? TextDecoration.lineThrough : null)),
                      value: t.done,
                      onChanged: (v) {
                        t.done = v ?? false;
                        store.save();
                      },
                      secondary: Row(mainAxisSize: MainAxisSize.min, children: [
                        IconButton(icon: const Icon(Icons.edit_outlined, color: kMuted), onPressed: () => _editTopic(context, t)),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: kMuted),
                          onPressed: () {
                            store.topics.remove(t);
                            store.save();
                          },
                        ),
                      ]),
                    )),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(foregroundColor: kBlue, side: const BorderSide(color: kBlue)),
                    icon: const Icon(Icons.add),
                    label: Text('$sub me Topic Add Karo'),
                    onPressed: () => _addTopic(context, sub),
                  ),
                ),
              ],
            ),
          );
        }),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: kBlue, side: const BorderSide(color: kBlue)),
            icon: const Icon(Icons.add),
            label: const Text('Subject Add Karo'),
            onPressed: () => _addSubject(context),
          ),
        ),
        sectionTitle('Aaj ka Study Log (Total: $todayMinutes min)'),
        ...todayLogs.map((l) => premiumCard(
              child: ListTile(
                leading: const CircleAvatar(backgroundColor: Color(0xFF1A2A3D), child: Icon(Icons.timer_outlined, color: kBlue, size: 18)),
                title: Text('${l.subject} - ${l.minutes} min', style: const TextStyle(color: kText)),
                subtitle: l.note.isEmpty ? null : Text(l.note, style: const TextStyle(color: kMuted)),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(icon: const Icon(Icons.edit_outlined, color: kMuted), onPressed: () => _editLog(context, l)),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: kMuted),
                    onPressed: () {
                      store.studyLogs.remove(l);
                      store.save();
                    },
                  ),
                ]),
              ),
            )),
        Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
            icon: const Icon(Icons.add),
            label: const Text('Study Log Add Karo'),
            onPressed: () => _addLog(context),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  void _playlistDialog(BuildContext context, {Playlist? existing}) {
    final name = TextEditingController(text: existing?.name ?? '');
    final url = TextEditingController(text: existing?.url ?? '');
    showDialog(
      context: context,
      builder: (_) => darkDialog(
        title: existing == null ? 'Add Playlist from YouTube' : 'Playlist Edit Karo',
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, style: const TextStyle(color: kText), decoration: const InputDecoration(labelText: 'Playlist ka naam (jaise: Geography)'), autofocus: true),
          const SizedBox(height: 10),
          TextField(controller: url, style: const TextStyle(color: kText), decoration: const InputDecoration(labelText: 'YouTube playlist link paste karo')),
        ]),
        actions: [
          cancelBtn(context),
          FilledButton(
            onPressed: () {
              if (existing == null) {
                store.playlists.add(Playlist(id: Store.newId(), name: name.text.trim(), url: url.text.trim()));
              } else {
                existing.name = name.text.trim();
                existing.url = url.text.trim();
              }
              store.save();
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _editTopic(BuildContext context, Topic t) {
    final c = TextEditingController(text: t.name);
    showDialog(
      context: context,
      builder: (_) => darkDialog(
        title: 'Topic Edit Karo',
        content: TextField(controller: c, style: const TextStyle(color: kText), decoration: const InputDecoration(labelText: 'Topic ka naam'), autofocus: true),
        actions: [
          cancelBtn(context),
          FilledButton(
            onPressed: () {
              if (c.text.trim().isNotEmpty) {
                t.name = c.text.trim();
                store.save();
              }
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _editLog(BuildContext context, StudyLog l) {
    final mins = TextEditingController(text: l.minutes.toString());
    final note = TextEditingController(text: l.note);
    String subject = l.subject;
    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setS) => darkDialog(
          title: 'Study Log Edit Karo',
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            DropdownButtonFormField<String>(
              value: store.subjects.contains(subject) ? subject : (store.subjects.isNotEmpty ? store.subjects.first : subject),
              dropdownColor: kSurface2,
              style: const TextStyle(color: kText),
              items: store.subjects.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
              onChanged: (v) => setS(() => subject = v ?? subject),
              decoration: const InputDecoration(labelText: 'Subject'),
            ),
            const SizedBox(height: 10),
            TextField(controller: mins, keyboardType: TextInputType.number, style: const TextStyle(color: kText), decoration: const InputDecoration(labelText: 'Minutes')),
            const SizedBox(height: 10),
            TextField(controller: note, style: const TextStyle(color: kText), decoration: const InputDecoration(labelText: 'Note (optional)')),
          ]),
          actions: [
            cancelBtn(context),
            FilledButton(
              onPressed: () {
                l.subject = subject;
                l.minutes = int.tryParse(mins.text) ?? l.minutes;
                l.note = note.text.trim();
                store.save();
                Navigator.pop(context);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _addSubject(BuildContext context) {
    final name = TextEditingController();
    final book = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => darkDialog(
        title: 'Subject Add Karo',
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, style: const TextStyle(color: kText), decoration: const InputDecoration(labelText: 'Subject ka naam'), autofocus: true),
          const SizedBox(height: 10),
          TextField(controller: book, style: const TextStyle(color: kText), decoration: const InputDecoration(labelText: 'Book / Source (optional)')),
        ]),
        actions: [
          cancelBtn(context),
          FilledButton(
            onPressed: () {
              final n = name.text.trim();
              if (n.isNotEmpty && !store.subjects.contains(n)) {
                store.subjects.add(n);
                store.subjectBooks[n] = book.text.trim();
                store.save();
              }
              Navigator.pop(context);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  void _editSubject(BuildContext context, String oldName) {
    final name = TextEditingController(text: oldName);
    final book = TextEditingController(text: store.subjectBooks[oldName] ?? '');
    showDialog(
      context: context,
      builder: (_) => darkDialog(
        title: 'Subject Edit Karo',
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, style: const TextStyle(color: kText), decoration: const InputDecoration(labelText: 'Subject ka naam')),
          const SizedBox(height: 10),
          TextField(controller: book, style: const TextStyle(color: kText), decoration: const InputDecoration(labelText: 'Book / Source (optional)')),
        ]),
        actions: [
          cancelBtn(context),
          FilledButton(
            onPressed: () {
              final n = name.text.trim();
              if (n.isNotEmpty) {
                final idx = store.subjects.indexOf(oldName);
                if (idx >= 0) store.subjects[idx] = n;
                store.subjectBooks.remove(oldName);
                store.subjectBooks[n] = book.text.trim();
                for (final t in store.topics) {
                  if (t.subject == oldName) t.subject = n;
                }
                for (final l in store.studyLogs) {
                  if (l.subject == oldName) l.subject = n;
                }
                store.save();
              }
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _addTopic(BuildContext context, String subject) {
    final c = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => darkDialog(
        title: '$subject - Topic Add Karo',
        content: TextField(controller: c, style: const TextStyle(color: kText), decoration: const InputDecoration(labelText: 'Topic ka naam'), autofocus: true),
        actions: [
          cancelBtn(context),
          FilledButton(
            onPressed: () {
              if (c.text.trim().isNotEmpty) {
                store.topics.add(Topic(id: Store.newId(), subject: subject, name: c.text.trim()));
                store.save();
              }
              Navigator.pop(context);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  void _addLog(BuildContext context) {
    final mins = TextEditingController();
    final note = TextEditingController();
    String subject = store.subjects.isNotEmpty ? store.subjects.first : 'General';
    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setS) => darkDialog(
          title: 'Study Log Add Karo',
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            DropdownButtonFormField<String>(
              value: subject,
              dropdownColor: kSurface2,
              style: const TextStyle(color: kText),
              items: store.subjects.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
              onChanged: (v) => setS(() => subject = v ?? subject),
              decoration: const InputDecoration(labelText: 'Subject'),
            ),
            const SizedBox(height: 10),
            TextField(controller: mins, keyboardType: TextInputType.number, style: const TextStyle(color: kText), decoration: const InputDecoration(labelText: 'Minutes')),
            const SizedBox(height: 10),
            TextField(controller: note, style: const TextStyle(color: kText), decoration: const InputDecoration(labelText: 'Note (optional)')),
          ]),
          actions: [
            cancelBtn(context),
            FilledButton(
              onPressed: () {
                final m = int.tryParse(mins.text) ?? 0;
                if (m > 0) {
                  store.studyLogs.add(StudyLog(id: Store.newId(), date: Store.todayStr(), subject: subject, minutes: m, note: note.text.trim()));
                  store.save();
                }
                Navigator.pop(context);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------- Exams ----------------

class ExamsPage extends StatelessWidget {
  final Store store;
  const ExamsPage({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        sectionTitle('Target Exams'),
        ...store.exams.map((e) => premiumCard(
              child: ListTile(
                leading: const CircleAvatar(backgroundColor: Color(0xFF2A2118), child: Icon(Icons.emoji_events_outlined, color: kGold, size: 18)),
                title: Text(e.name, style: const TextStyle(fontWeight: FontWeight.bold, color: kText)),
                subtitle: Text([if (e.date.isNotEmpty) 'Date: ${e.date}', if (e.note.isNotEmpty) e.note].join('  |  '), style: const TextStyle(color: kMuted)),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(icon: const Icon(Icons.edit_outlined, color: kMuted), onPressed: () => _examDialog(context, existing: e)),
                  IconButton(icon: const Icon(Icons.delete_outline, color: kMuted), onPressed: () { store.exams.remove(e); store.save(); }),
                ]),
              ),
            )),
        Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
            icon: const Icon(Icons.add),
            label: const Text('Exam Add Karo'),
            onPressed: () => _examDialog(context),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  void _examDialog(BuildContext context, {Exam? existing}) {
    final name = TextEditingController(text: existing?.name ?? '');
    final date = TextEditingController(text: existing?.date ?? '');
    final note = TextEditingController(text: existing?.note ?? '');
    showDialog(
      context: context,
      builder: (_) => darkDialog(
        title: existing == null ? 'Exam Add Karo' : 'Exam Edit Karo',
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: name, style: const TextStyle(color: kText), decoration: const InputDecoration(labelText: 'Exam ka naam')),
            const SizedBox(height: 10),
            TextField(controller: date, style: const TextStyle(color: kText), decoration: const InputDecoration(labelText: 'Date (yyyy-MM-dd, optional)')),
            const SizedBox(height: 10),
            TextField(controller: note, style: const TextStyle(color: kText), decoration: const InputDecoration(labelText: 'Note (optional)')),
          ]),
        ),
        actions: [
          cancelBtn(context),
          FilledButton(
            onPressed: () {
              if (existing == null) {
                store.exams.add(Exam(id: Store.newId(), name: name.text.trim(), date: date.text.trim(), note: note.text.trim()));
              } else {
                existing.name = name.text.trim();
                existing.date = date.text.trim();
                existing.note = note.text.trim();
              }
              store.save();
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
