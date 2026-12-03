import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const MoneyStudyApp());
}

// ---------------- Models ----------------

class Income {
  String id;
  double amount;
  String source;
  String method; // UPI, Cash, Online, Bank Transfer
  String date; // yyyy-MM-dd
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
  Map<String, bool> caDone = {}; // date -> done
  List<String> subjects = [];
  Map<String, String> subjectBooks = {};

  static String todayStr() {
    final d = DateTime.now();
    return '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  static String newId() => DateTime.now().microsecondsSinceEpoch.toString();

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('data_v1');
    if (raw == null) {
      seed();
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
      'caDone': caDone,
      'subjects': subjects,
      'subjectBooks': subjectBooks,
    };
    await p.setString('data_v1', jsonEncode(j));
    notifyListeners();
  }

  void seed() {
    salaries = [Salary(id: 's1', amount: 21036, date: '2026-11-13')];
    incomes = [
      Income(id: 'i1', amount: 700, source: 'Ankita', method: 'UPI', date: '2026-12-02'),
      Income(id: 'i2', amount: 700, source: 'Ankita', method: 'UPI', date: '2026-12-03', note: 'IOB Account mei'),
    ];
    loans = [
      Loan(id: 'l1', name: 'Yamaha Aerox - L&T Finance', total: 55506, monthly: 5456, note: 'Last EMI 3 Oct 2027'),
      Loan(id: 'l2', name: 'Axio (purana loan)', total: 12559, note: 'Settlement amount Rs. 2,500 - settle karna hai'),
      Loan(id: 'l3', name: 'Rohit Jamui', total: 15000),
      Loan(id: 'l4', name: 'Yash', total: 40000),
    ];
    exams = [
      Exam(id: 'e1', name: '73rd BPSC CCE', note: 'Main target'),
      Exam(id: 'e2', name: 'BPSC AEDO'),
      Exam(id: 'e3', name: 'BSSC CGL 4'),
    ];
    subjects = ['Modern History', 'Ancient + Medieval History', 'Polity', 'Geography', 'Bihar Special', 'General Science', 'Economics'];
    subjectBooks = {
      'Modern History': 'Spectrum',
      'Ancient + Medieval History': 'Notes',
      'Polity': 'Laxmikanth',
      'Geography': 'NCERT + Shubham Gupta playlist',
      'Bihar Special': 'Crown Bihar Samanya Gyan',
      'General Science': 'Lucent',
      'Economics': 'BPSC focused',
    };
  }

  // Salary cycle helpers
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
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1B5E20)),
        useMaterial3: true,
      ),
      home: AnimatedBuilder(
        animation: store,
        builder: (context, _) {
          final pages = [
            TodayPage(store: store),
            MoneyPage(store: store),
            StudyPage(store: store),
            ExamsPage(store: store),
          ];
          return Scaffold(
            appBar: AppBar(title: const Text('Money and Study Manager')),
            body: pages[tab],
            bottomNavigationBar: NavigationBar(
              selectedIndex: tab,
              onDestinationSelected: (i) => setState(() => tab = i),
              destinations: const [
                NavigationDestination(icon: Icon(Icons.today), label: 'Today'),
                NavigationDestination(icon: Icon(Icons.account_balance_wallet), label: 'Money'),
                NavigationDestination(icon: Icon(Icons.menu_book), label: 'Study'),
                NavigationDestination(icon: Icon(Icons.assignment), label: 'Exams'),
              ],
            ),
          );
        },
      ),
    );
  }
}

String rs(double v) => 'Rs. ${v.toStringAsFixed(0)}';

Widget sectionTitle(String t) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Text(t, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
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
        Card(
          margin: const EdgeInsets.all(16),
          color: Theme.of(context).colorScheme.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Is salary cycle me bacha hua', style: TextStyle(fontSize: 14)),
                Text(rs(store.cycleBalance), style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text('Salary ${rs(store.currentSalary?.amount ?? 0)} (${store.cycleStart}) + Extra ${rs(store.cycleIncome)} - Kharcha ${rs(store.cycleExpense)}'),
                Text('EMI due: ${rs(store.monthlyEmi)}  |  Total loan baki: ${rs(store.totalLoanRemaining)}'),
              ],
            ),
          ),
        ),
        Card(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          child: CheckboxListTile(
            title: const Text('Aaj ka Current Affairs'),
            subtitle: Text('Sonam Ma\'am (Adda247) + SKC Sir (Eduteria)  |  Streak: ${store.caStreak} din'),
            value: store.caDone[today] ?? false,
            onChanged: (v) {
              store.caDone[today] = v ?? false;
              store.save();
            },
          ),
        ),
        sectionTitle('Aaj ke To-Do'),
        ...pendingOld.map((t) => _todoTile(context, t, old: true)),
        ...todaysTodos.map((t) => _todoTile(context, t)),
        Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
            icon: const Icon(Icons.add),
            label: const Text('To-Do Add Karo'),
            onPressed: () => _addTodo(context),
          ),
        ),
        sectionTitle('Study Progress'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text('Topics: ${store.topicsDone} / ${store.topics.length} done'),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _todoTile(BuildContext context, Todo t, {bool old = false}) {
    return CheckboxListTile(
      title: Text(t.text, style: TextStyle(decoration: t.done ? TextDecoration.lineThrough : null)),
      subtitle: old ? Text('Purana pending (${t.date})') : null,
      value: t.done,
      onChanged: (v) {
        t.done = v ?? false;
        store.save();
      },
      secondary: IconButton(
        icon: const Icon(Icons.delete_outline),
        onPressed: () {
          store.todos.remove(t);
          store.save();
        },
      ),
    );
  }

  void _addTodo(BuildContext context) {
    final c = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('To-Do Add Karo'),
        content: TextField(controller: c, decoration: const InputDecoration(labelText: 'Kaam likho'), autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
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

class MoneyPage extends StatelessWidget {
  final Store store;
  const MoneyPage({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final cycleIncomes = store.incomes.where((i) => i.date.compareTo(store.cycleStart) >= 0).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final cycleExpenses = store.expenses.where((e) => e.date.compareTo(store.cycleStart) >= 0).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return ListView(
      children: [
        Card(
          margin: const EdgeInsets.all(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Salary Cycle (shuru: ${store.cycleStart})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 8),
                Text('Salary: ${rs(store.currentSalary?.amount ?? 0)}'),
                Text('Extra Income: ${rs(store.cycleIncome)}'),
                Text('Kharcha: ${rs(store.cycleExpense)}'),
                Text('Bacha Hua: ${rs(store.cycleBalance)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                FilledButton.icon(
                  icon: const Icon(Icons.payments),
                  label: const Text('Salary Aaya - Record Karo'),
                  onPressed: () => _salaryDialog(context),
                ),
              ],
            ),
          ),
        ),
        sectionTitle('Paisa Aaya (Income)'),
        ...cycleIncomes.map((i) => ListTile(
              leading: const Icon(Icons.arrow_downward, color: Colors.green),
              title: Text('${rs(i.amount)} - ${i.source}'),
              subtitle: Text('${i.method} | ${i.date}${i.note.isEmpty ? '' : ' | ${i.note}'}'),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => _incomeDialog(context, existing: i)),
                IconButton(icon: const Icon(Icons.delete_outline), onPressed: () { store.incomes.remove(i); store.save(); }),
              ]),
            )),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: OutlinedButton.icon(icon: const Icon(Icons.add), label: const Text('Income Add Karo'), onPressed: () => _incomeDialog(context)),
        ),
        sectionTitle('Paisa Gaya (Kharcha)'),
        ...cycleExpenses.map((e) => ListTile(
              leading: const Icon(Icons.arrow_upward, color: Colors.red),
              title: Text('${rs(e.amount)} - ${e.category}'),
              subtitle: Text('${e.date}${e.note.isEmpty ? '' : ' | ${e.note}'}'),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => _expenseDialog(context, existing: e)),
                IconButton(icon: const Icon(Icons.delete_outline), onPressed: () { store.expenses.remove(e); store.save(); }),
              ]),
            )),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: OutlinedButton.icon(icon: const Icon(Icons.add), label: const Text('Kharcha Add Karo'), onPressed: () => _expenseDialog(context)),
        ),
        sectionTitle('Loans (Total baki: ${rs(store.totalLoanRemaining)})'),
        ...store.loans.map((l) => Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(child: Text(l.name, style: const TextStyle(fontWeight: FontWeight.bold))),
                      IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => _loanDialog(context, existing: l)),
                      IconButton(icon: const Icon(Icons.delete_outline), onPressed: () { store.loans.remove(l); store.save(); }),
                    ]),
                    Text('Total: ${rs(l.total)} | Paid: ${rs(l.paid)} | Baki: ${rs(l.remaining)}'),
                    if (l.monthly > 0) Text('Monthly EMI: ${rs(l.monthly)}'),
                    if (l.note.isNotEmpty) Text(l.note),
                    const SizedBox(height: 6),
                    LinearProgressIndicator(value: l.total == 0 ? 0 : l.paid / l.total),
                  ],
                ),
              ),
            )),
        Padding(
          padding: const EdgeInsets.all(16),
          child: OutlinedButton.icon(icon: const Icon(Icons.add), label: const Text('Loan Add Karo'), onPressed: () => _loanDialog(context)),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  void _salaryDialog(BuildContext context) {
    final amt = TextEditingController(text: '21036');
    final date = TextEditingController(text: Store.todayStr());
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Salary Record Karo'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: amt, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Amount')),
          TextField(controller: date, decoration: const InputDecoration(labelText: 'Date (yyyy-MM-dd)')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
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

  void _incomeDialog(BuildContext context, {Income? existing}) {
    final amt = TextEditingController(text: existing?.amount.toStringAsFixed(0) ?? '');
    final src = TextEditingController(text: existing?.source ?? '');
    final date = TextEditingController(text: existing?.date ?? Store.todayStr());
    final note = TextEditingController(text: existing?.note ?? '');
    String method = existing?.method ?? 'UPI';
    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setS) => AlertDialog(
          title: Text(existing == null ? 'Income Add Karo' : 'Income Edit Karo'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: amt, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Amount')),
              TextField(controller: src, decoration: const InputDecoration(labelText: 'Kisne diya (source)')),
              DropdownButtonFormField<String>(
                value: method,
                items: ['UPI', 'Cash', 'Online', 'Bank Transfer'].map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                onChanged: (v) => setS(() => method = v ?? 'UPI'),
                decoration: const InputDecoration(labelText: 'Kaise aaya'),
              ),
              TextField(controller: date, decoration: const InputDecoration(labelText: 'Date (yyyy-MM-dd)')),
              TextField(controller: note, decoration: const InputDecoration(labelText: 'Note (optional)')),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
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
      builder: (_) => AlertDialog(
        title: Text(existing == null ? 'Kharcha Add Karo' : 'Kharcha Edit Karo'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: amt, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Amount')),
            TextField(controller: cat, decoration: const InputDecoration(labelText: 'Kis cheez par (category)')),
            TextField(controller: date, decoration: const InputDecoration(labelText: 'Date (yyyy-MM-dd)')),
            TextField(controller: note, decoration: const InputDecoration(labelText: 'Note (optional)')),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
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
      builder: (_) => AlertDialog(
        title: Text(existing == null ? 'Loan Add Karo' : 'Loan Edit Karo'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: name, decoration: const InputDecoration(labelText: 'Loan ka naam')),
            TextField(controller: total, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Total amount')),
            TextField(controller: monthly, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Monthly EMI (0 agar nahi)')),
            TextField(controller: paid, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Kitna paid ho gaya')),
            TextField(controller: note, decoration: const InputDecoration(labelText: 'Note (optional)')),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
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
        Card(
          margin: const EdgeInsets.all(16),
          child: CheckboxListTile(
            title: const Text('Aaj ka Current Affairs'),
            subtitle: Text('Sonam Ma\'am + SKC Sir  |  Streak: ${store.caStreak} din'),
            value: store.caDone[today] ?? false,
            onChanged: (v) {
              store.caDone[today] = v ?? false;
              store.save();
            },
          ),
        ),
        sectionTitle('Subjects (${store.topicsDone}/${store.topics.length} topics done)'),
        ...store.subjects.map((sub) {
          final subTopics = store.topics.where((t) => t.subject == sub).toList();
          final done = subTopics.where((t) => t.done).length;
          return ExpansionTile(
            title: Text(sub),
            subtitle: Text('${store.subjectBooks[sub] ?? ''}  |  $done/${subTopics.length}'),
            children: [
              ...subTopics.map((t) => CheckboxListTile(
                    title: Text(t.name, style: TextStyle(decoration: t.done ? TextDecoration.lineThrough : null)),
                    value: t.done,
                    onChanged: (v) {
                      t.done = v ?? false;
                      store.save();
                    },
                    secondary: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () {
                        store.topics.remove(t);
                        store.save();
                      },
                    ),
                  )),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.add),
                  label: Text('$sub me Topic Add Karo'),
                  onPressed: () => _addTopic(context, sub),
                ),
              ),
            ],
          );
        }),
        sectionTitle('Aaj ka Study Log (Total: $todayMinutes min)'),
        ...todayLogs.map((l) => ListTile(
              leading: const Icon(Icons.timer_outlined),
              title: Text('${l.subject} - ${l.minutes} min'),
              subtitle: l.note.isEmpty ? null : Text(l.note),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () {
                  store.studyLogs.remove(l);
                  store.save();
                },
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

  void _addTopic(BuildContext context, String subject) {
    final c = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('$subject - Topic Add Karo'),
        content: TextField(controller: c, decoration: const InputDecoration(labelText: 'Topic ka naam'), autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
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
        builder: (context, setS) => AlertDialog(
          title: const Text('Study Log Add Karo'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            DropdownButtonFormField<String>(
              value: subject,
              items: store.subjects.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
              onChanged: (v) => setS(() => subject = v ?? subject),
              decoration: const InputDecoration(labelText: 'Subject'),
            ),
            TextField(controller: mins, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Minutes')),
            TextField(controller: note, decoration: const InputDecoration(labelText: 'Note (optional)')),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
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
        ...store.exams.map((e) => Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: ListTile(
                leading: const Icon(Icons.assignment_outlined),
                title: Text(e.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text([if (e.date.isNotEmpty) 'Date: ${e.date}', if (e.note.isNotEmpty) e.note].join('  |  ')),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => _examDialog(context, existing: e)),
                  IconButton(icon: const Icon(Icons.delete_outline), onPressed: () { store.exams.remove(e); store.save(); }),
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
      builder: (_) => AlertDialog(
        title: Text(existing == null ? 'Exam Add Karo' : 'Exam Edit Karo'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: name, decoration: const InputDecoration(labelText: 'Exam ka naam')),
            TextField(controller: date, decoration: const InputDecoration(labelText: 'Date (yyyy-MM-dd, optional)')),
            TextField(controller: note, decoration: const InputDecoration(labelText: 'Note (optional)')),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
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
