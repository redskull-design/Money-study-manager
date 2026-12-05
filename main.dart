import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:local_auth/local_auth.dart';

void main() {
  runApp(const StudyMoneyApp());
}

// ---------------- Theme: Midnight Blue + Cyan ----------------

class Pal {
  final Color bg;
  final Color surface;
  final Color surface2;
  final Color border;
  final Color text;
  final Color muted;
  final Color accent;
  final Color accent2;
  final Color onAccent;
  final Color green;
  final Color red;
  final bool dark;
  const Pal({
    required this.bg,
    required this.surface,
    required this.surface2,
    required this.border,
    required this.text,
    required this.muted,
    required this.accent,
    required this.accent2,
    required this.onAccent,
    required this.green,
    required this.red,
    required this.dark,
  });
}

const Pal palDark = Pal(
  bg: Color(0xFF050D1F),
  surface: Color(0xFF0C1B3A),
  surface2: Color(0xFF13294F),
  border: Color(0xFF1E3A66),
  text: Color(0xFFFFFFFF),
  muted: Color(0xFF8FA3C7),
  accent: Color(0xFF22D3EE),
  accent2: Color(0xFF3B82F6),
  onAccent: Color(0xFF03202E),
  green: Color(0xFF34D399),
  red: Color(0xFFF87171),
  dark: true,
);

const Pal palLight = Pal(
  bg: Color(0xFFF2F7FF),
  surface: Color(0xFFFFFFFF),
  surface2: Color(0xFFE3EDFB),
  border: Color(0xFFC7D9F2),
  text: Color(0xFF0A1F44),
  muted: Color(0xFF5B7194),
  accent: Color(0xFF0284C7),
  accent2: Color(0xFF2563EB),
  onAccent: Color(0xFFFFFFFF),
  green: Color(0xFF059669),
  red: Color(0xFFDC2626),
  dark: false,
);

Pal pal = palDark;

LinearGradient brandGradient() {
  return LinearGradient(
    colors: [pal.accent2, pal.accent],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

// ---------------- Gradient background (midnight blue + cyan glow) ----------------

class GradientBackground extends StatelessWidget {
  final Widget child;
  const GradientBackground({super.key, required this.child});

  Widget _glow(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = pal.dark;
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: dark
                  ? const [Color(0xFF0A2A5E), Color(0xFF04122E), Color(0xFF06204A), Color(0xFF020A1C)]
                  : const [Color(0xFFDCEBFF), Color(0xFFF2F7FF), Color(0xFFCFE4FF), Color(0xFFEAF3FF)],
              stops: const [0.0, 0.4, 0.75, 1.0],
            ),
          ),
        ),
        Positioned(top: -110, right: -70, child: _glow(280, pal.accent2.withValues(alpha: dark ? 0.40 : 0.28))),
        Positioned(bottom: -150, left: -90, child: _glow(340, pal.accent.withValues(alpha: dark ? 0.30 : 0.24))),
        Positioned(top: 300, left: -130, child: _glow(260, const Color(0xFF1D4ED8).withValues(alpha: dark ? 0.32 : 0.16))),
        Positioned(bottom: 120, right: -120, child: _glow(240, const Color(0xFF0EA5E9).withValues(alpha: dark ? 0.22 : 0.14))),
        const Positioned.fill(child: IgnorePointer(child: Opacity(opacity: 0.45, child: BubbleField(running: true)))),
        child,
      ],
    );
  }
}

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

class StudyLog {
  String id;
  String date;
  String subject;
  int seconds;
  String note;
  StudyLog({required this.id, required this.date, required this.subject, required this.seconds, this.note = ''});
  int get minutes => seconds ~/ 60;
  Map<String, dynamic> toJson() => {'id': id, 'date': date, 'subject': subject, 'seconds': seconds, 'minutes': minutes, 'note': note};
  factory StudyLog.fromJson(Map<String, dynamic> j) => StudyLog(
        id: j['id'],
        date: j['date'] ?? '',
        subject: j['subject'] ?? '',
        seconds: (j['seconds'] as num?)?.toInt() ?? (((j['minutes'] as num?)?.toInt() ?? 0) * 60),
        note: j['note'] ?? '',
      );
}

class Chapter {
  String name;
  bool done;
  Chapter({required this.name, this.done = false});
  Map<String, dynamic> toJson() => {'name': name, 'done': done};
  factory Chapter.fromJson(Map<String, dynamic> j) => Chapter(name: j['name'] ?? '', done: j['done'] ?? false);
}

class Book {
  String id;
  String name;
  List<Chapter> chapters;
  Book({required this.id, required this.name, required this.chapters});
  int get doneCount => chapters.where((c) => c.done).length;
  double get progress => chapters.isEmpty ? 0 : doneCount / chapters.length;
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'chapters': chapters.map((c) => c.toJson()).toList()};
  factory Book.fromJson(Map<String, dynamic> j) => Book(id: j['id'], name: j['name'] ?? '', chapters: ((j['chapters'] as List?) ?? []).map((e) => Chapter.fromJson(e)).toList());
}

class ExamPlan {
  String id;
  String name;
  String date;
  String note;
  List<String> bookIds;
  ExamPlan({required this.id, required this.name, this.date = '', this.note = '', required this.bookIds});
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'date': date, 'note': note, 'bookIds': bookIds};
  factory ExamPlan.fromJson(Map<String, dynamic> j) => ExamPlan(id: j['id'], name: j['name'] ?? '', date: j['date'] ?? '', note: j['note'] ?? '', bookIds: List<String>.from(j['bookIds'] ?? []));
}

class MyExam {
  String id;
  String name;
  String date;
  String note;
  List<String> bookIds;
  bool isTarget;
  MyExam({required this.id, required this.name, required this.date, this.note = '', required this.bookIds, this.isTarget = false});
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'date': date, 'note': note, 'bookIds': bookIds, 'isTarget': isTarget};
  factory MyExam.fromJson(Map<String, dynamic> j) => MyExam(id: j['id'], name: j['name'] ?? '', date: j['date'] ?? '', note: j['note'] ?? '', bookIds: List<String>.from(j['bookIds'] ?? []), isTarget: j['isTarget'] ?? false);
}

class OwnSubject {
  String id;
  String name;
  String bookName;
  List<Chapter> chapters;
  OwnSubject({required this.id, required this.name, this.bookName = '', required this.chapters});
  int get doneCount => chapters.where((c) => c.done).length;
  double get progress => chapters.isEmpty ? 0 : doneCount / chapters.length;
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'bookName': bookName, 'chapters': chapters.map((c) => c.toJson()).toList()};
  factory OwnSubject.fromJson(Map<String, dynamic> j) => OwnSubject(id: j['id'], name: j['name'] ?? '', bookName: j['bookName'] ?? '', chapters: ((j['chapters'] as List?) ?? []).map((e) => Chapter.fromJson(e)).toList());
}

class Txn {
  final bool isIncome;
  final double amount;
  final String title;
  final String subtitle;
  final String date;
  final String id;
  Txn({required this.isIncome, required this.amount, required this.title, required this.subtitle, required this.date, required this.id});
}

// ---- Preloaded syllabus data (18 exams, books with chapter lists) ----
const Map<String, List<String>> kExamBooks = {
  'BPSC CCE (Bihar Civil Services)': [
    'Modern History of India (Spectrum — Rajiv Ahir)',
    'Indian Polity (M. Laxmikanth)',
    'General Knowledge / Samanya Gyan (Lucent)',
    'NCERT Geography Class 6–12',
    'Certificate Physical and Human Geography (G.C. Leong)',
    'Bihar Samanya Gyan / Bihar Special (Crown Publication)',
    'Indian Economy (Ramesh Singh)',
    'General Science (Lucent)',
  ],
  'BSSC CGL / Inter Level (Bihar SSC)': [
    'General Knowledge / Samanya Gyan (Lucent)',
    'BSSC CGL Guide (Arihant)',
    'Quantitative Aptitude (RS Aggarwal)',
    'Bihar Samanya Gyan / Bihar Special (Crown Publication)',
    'NCERT Science Class 6–10',
  ],
  'Bihar Police Constable': [
    'General Knowledge / Samanya Gyan (Lucent)',
    'Bihar Police Constable Guide (Arihant)',
    'Bihar Samanya Gyan / Bihar Special (Crown Publication)',
  ],
  'Bihar STET / CTET (Teacher Eligibility)': [
    'CTET/STET Guide — Paper 1 & 2 (Arihant)',
    'Child Development & Pedagogy (CDP) (Arihant)',
    'NCERT Geography Class 6–12',
    'NCERT Science Class 6–10',
  ],
  'Bihar Board — Class 10 & 12 (BSEB)': [
    'NCERT Textbooks (All Subjects) for Bihar Board Class 10 & 12',
    'Bihar Board Model Papers / Previous Year Papers — BSEB Class 10 & 12 (BSEB)',
  ],
  'BPSC AEDO / BPSC TRE (Teacher Recruitment)': [
    'General Knowledge / Samanya Gyan (Lucent)',
    'Bihar Samanya Gyan / Bihar Special (Crown Publication)',
    'NCERT Geography Class 6–12',
    'NCERT Science Class 6–10',
  ],
  'UPSC Civil Services (IAS/IPS)': [
    'Modern History of India (Spectrum — Rajiv Ahir)',
    'Indian Polity (M. Laxmikanth)',
    'Indian Economy (Ramesh Singh)',
    'NCERT Geography Class 6–12',
    'Certificate Physical and Human Geography (G.C. Leong)',
    'Environment (Shankar IAS Academy)',
    'General Science (Lucent)',
  ],
  'SSC CGL / CHSL / GD Constable': [
    'General Knowledge / Samanya Gyan (Lucent)',
    'Quantitative Aptitude (RS Aggarwal)',
    'SSC CGL Guide (Arihant)',
    'SSC Previous Year Papers (Kiran Prakashan)',
    'High School English Grammar & Composition (Wren & Martin)',
  ],
  'Banking — IBPS / SBI PO & Clerk': [
    'Quantitative Aptitude (RS Aggarwal)',
    'A Modern Approach to Verbal & Non-Verbal Reasoning (RS Aggarwal)',
    'Banking Awareness (Arihant)',
    'General Knowledge / Samanya Gyan (Lucent)',
  ],
  'Railway — RRB NTPC / Group D': [
    'General Knowledge / Samanya Gyan (Lucent)',
    'RRB NTPC Guide (Arihant)',
    'Quantitative Aptitude (RS Aggarwal)',
  ],
  'NEET (Medical)': [
    'NCERT Biology Class 11–12',
    'NCERT Physics Class 11–12',
    'NCERT Chemistry Class 11–12',
    'NCERT at Your Fingertips — Biology / Physics / Chemistry (MTG)',
  ],
  'JEE Main & Advanced (IIT)': [
    'NCERT Physics Class 11–12',
    'NCERT Chemistry Class 11–12',
    'NCERT Mathematics Class 11–12',
    'Concepts of Physics — Volume 1 (H.C. Verma)',
    'Concepts of Physics — Volume 2 (H.C. Verma)',
    'Mathematics Class 11 (R.D. Sharma)',
    'Mathematics Class 12 (R.D. Sharma)',
    'Problems in General Physics (I.E. Irodov)',
  ],
  'CAT (IIM / MBA)': [
    'Quantitative Aptitude for CAT (Arun Sharma)',
    'Verbal Ability & Reading Comprehension for CAT (Arun Sharma)',
    'Logical Reasoning & Data Interpretation for CAT (Arun Sharma)',
  ],
  'NDA / CDS (Defence)': [
    'NDA/NA Guide (Arihant)',
    'Mathematics for NDA (RS Aggarwal)',
    'General Knowledge / Samanya Gyan (Lucent)',
  ],
  'CUET (Central Universities UG)': [
    'NCERT Class 12 Subject Books (CUET)',
    'CUET Guide (Arihant)',
  ],
  'UGC NET (Assistant Professor)': [
    'UGC NET Paper 1 (Trueman\'s)',
    'UGC NET Subject Guide — Paper 2 (Arihant)',
  ],
  'GATE (Engineering PG)': [
    'GATE — Standard Subject Textbooks (As per Branch)',
    'GATE Previous Year Papers (Made Easy / IES Master)',
  ],
  'CTET (Central Teacher Eligibility)': [
    'CTET/STET Guide — Paper 1 & 2 (Arihant)',
    'Child Development & Pedagogy (CDP) (Arihant)',
  ],
};

const Map<String, List<String>> kBookChapters = {
  'Modern History of India (Spectrum — Rajiv Ahir)': [
    'Sources for the History of Modern India',
    'Advent of Europeans in India',
    'India on the Eve of British Conquest',
    'Expansion and Consolidation of British Power in India',
    'People\'s Resistance Against British Before 1857',
    'The Revolt of 1857',
    'Socio-Religious Reform Movements',
    'Beginning of Modern Nationalism in India',
    'Indian National Congress: Foundation and the Moderate Phase',
    'Era of Militant Nationalism (1905-1909)',
    'First World War and Nationalist Response',
    'Emergence of Gandhi',
    'Non-Cooperation Movement and Khilafat Aandolan',
    'Emergence of Swarajists, Socialist Ideas, Revolutionary Activities and Other New Forces',
    'Simon Commission and the Nehru Report',
    'Civil Disobedience Movement and Round Table Conferences',
    'Debates on the Future Strategy after Civil Disobedience Movement',
    'Congress Rule in Provinces',
    'Nationalist Response in the Wake of World War II',
    'Quit India Movement, Demand for Pakistan and the INA',
    'Post-War National Scenario',
    'Independence and Partition',
    'Constitutional, Administrative and Judicial Developments',
    'Survey of British Policies in India',
    'Economic Impact of British Rule in India',
    'Development of Indian Press',
    'Development of Education',
    'Peasant Movements 1857-1947',
    'The Movement of the Working Class',
    'Challenges Before the New Born Nation',
    'The Evolution of Nationalist Foreign Policy',
    'Appendices — National Movement Summary, Chronology, Glossary',
  ],
  'Indian Polity (M. Laxmikanth)': [
    'Unit 1: Constitutional Framework — Historical Background',
    'Unit 1: Constitutional Framework — Making of the Constitution',
    'Unit 1: Constitutional Framework — Salient Features of the Constitution',
    'Unit 1: Constitutional Framework — Preamble of the Constitution',
    'Unit 1: Constitutional Framework — Union and its Territory',
    'Unit 1: Constitutional Framework — Citizenship',
    'Unit 1: Constitutional Framework — Fundamental Rights',
    'Unit 1: Constitutional Framework — Directive Principles of State Policy',
    'Unit 1: Constitutional Framework — Fundamental Duties',
    'Unit 1: Constitutional Framework — Amendment of the Constitution',
    'Unit 1: Constitutional Framework — Basic Structure of the Constitution',
    'Unit 2: System of Government — Parliamentary System',
    'Unit 2: System of Government — Federal System',
    'Unit 2: System of Government — Centre-State Relations',
    'Unit 2: System of Government — Inter-State Relations',
    'Unit 2: System of Government — Emergency Provisions',
    'Unit 3: Central Government — President',
    'Unit 3: Central Government — Vice-President',
    'Unit 3: Central Government — Prime Minister',
    'Unit 3: Central Government — Central Council of Ministers',
    'Unit 3: Central Government — Cabinet Committees',
    'Unit 3: Central Government — Parliament',
    'Unit 3: Central Government — Parliamentary Committees',
    'Unit 3: Central Government — Parliamentary Forums',
    'Unit 3: Central Government — Supreme Court',
    'Unit 3: Central Government — Judicial Review',
    'Unit 3: Central Government — Judicial Activism',
    'Unit 3: Central Government — Public Interest Litigation',
    'Unit 4: State Government — Governor',
    'Unit 4: State Government — Chief Minister',
    'Unit 4: State Government — State Council of Ministers',
    'Unit 4: State Government — State Legislature',
    'Unit 4: State Government — High Court',
    'Unit 4: State Government — Subordinate Courts',
    'Unit 4: State Government — Tribunals',
    'Unit 4: State Government — Consumer Commissions',
    'Unit 4: State Government — Lok Adalats and Other Courts',
    'Unit 5: Local Government — Panchayati Raj',
    'Unit 5: Local Government — Municipalities',
    'Unit 6: Union Territories and Special Areas — Union Territories',
    'Unit 6: Union Territories and Special Areas — Scheduled and Tribal Areas',
    'Unit 7: Constitutional Bodies — Election Commission',
    'Unit 7: Constitutional Bodies — Union Public Service Commission',
    'Unit 7: Constitutional Bodies — State Public Service Commission',
    'Unit 7: Constitutional Bodies — Finance Commission',
    'Unit 7: Constitutional Bodies — Goods and Services Tax Council',
    'Unit 7: Constitutional Bodies — National Commission for SCs',
    'Unit 7: Constitutional Bodies — National Commission for STs',
    'Unit 7: Constitutional Bodies — National Commission for BCs',
    'Unit 7: Constitutional Bodies — Special Officer for Linguistic Minorities',
    'Unit 7: Constitutional Bodies — Comptroller and Auditor General of India',
    'Unit 7: Constitutional Bodies — Attorney General of India',
    'Unit 7: Constitutional Bodies — Advocate General of the State',
    'Unit 8: Non-Constitutional Bodies — NITI Aayog',
    'Unit 8: Non-Constitutional Bodies — National Human Rights Commission',
    'Unit 8: Non-Constitutional Bodies — State Human Rights Commission',
    'Unit 8: Non-Constitutional Bodies — Central Information Commission',
    'Unit 8: Non-Constitutional Bodies — State Information Commission',
    'Unit 8: Non-Constitutional Bodies — Central Vigilance Commission',
    'Unit 8: Non-Constitutional Bodies — Central Bureau of Investigation',
    'Unit 8: Non-Constitutional Bodies — Lokpal and Lokayuktas',
    'Unit 8: Non-Constitutional Bodies — National Investigation Agency',
    'Unit 8: Non-Constitutional Bodies — National Disaster Management Authority',
    'Unit 8: Non-Constitutional Bodies — Bar Council of India',
    'Unit 8: Non-Constitutional Bodies — Law Commission of India',
    'Unit 8: Non-Constitutional Bodies — Delimitation Commission of India',
    'Unit 8: Non-Constitutional Bodies — North Eastern Council',
    'Unit 9: Other Constitutional Dimensions — Co-operative Societies',
    'Unit 9: Other Constitutional Dimensions — Official Language',
    'Unit 9: Other Constitutional Dimensions — Public Services',
    'Unit 9: Other Constitutional Dimensions — Rights and Liabilities of the Government',
    'Unit 9: Other Constitutional Dimensions — Authoritative Text of the Constitution in Hindi',
    'Unit 9: Other Constitutional Dimensions — Special Provisions Relating to Certain Classes',
    'Unit 9: Other Constitutional Dimensions — Special Provisions for Some States',
    'Unit 10: Political Dynamics — Political Parties',
    'Unit 10: Political Dynamics — Elections',
    'Unit 10: Political Dynamics — Electoral System',
    'Unit 10: Political Dynamics — Anti-Defection Law',
    'Unit 10: Political Dynamics — Pressure Groups',
    'Unit 10: Political Dynamics — National Integration',
    'Unit 10: Political Dynamics — Foreign Policy',
    'Unit 11: Working of the Constitution — Landmark Judgements and Their Impact',
    'Unit 11: Working of the Constitution — Important Doctrines of Constitutional Interpretation',
    'Unit 11: Working of the Constitution — Constitution of India at a Glance',
  ],
  'General Knowledge / Samanya Gyan (Lucent)': [
    'Ancient History of India — Prehistoric Period',
    'Ancient History of India — Indus Valley Civilization',
    'Ancient History of India — Vedic Period',
    'Ancient History of India — Religious Movements — Jainism and Buddhism',
    'Ancient History of India — Mahajanapadas',
    'Ancient History of India — Mauryan Empire',
    'Ancient History of India — Post-Mauryan Period',
    'Ancient History of India — Gupta Empire',
    'Ancient History of India — Post-Gupta Period',
    'Ancient History of India — Sangam Age',
    'Ancient History of India — Art and Architecture of Ancient India',
    'Medieval History of India — Early Medieval Period',
    'Medieval History of India — Delhi Sultanate',
    'Medieval History of India — Vijayanagara Empire',
    'Medieval History of India — Mughal Empire',
    'Medieval History of India — Maratha Empire',
    'Medieval History of India — Bhakti and Sufi Movements',
    'Medieval History of India — Art and Architecture of Medieval India',
    'Modern History of India — Advent of Europeans',
    'Modern History of India — British Expansion in India',
    'Modern History of India — Revolt of 1857',
    'Modern History of India — Socio-Religious Reform Movements',
    'Modern History of India — Indian National Movement',
    'Modern History of India — Gandhian Movements',
    'Modern History of India — Independence and Partition',
    'Modern History of India — Governor-Generals and Viceroys',
    'Geography of India — Location and Physical Features',
    'Geography of India — Rivers and Drainage System',
    'Geography of India — Climate of India',
    'Geography of India — Soils of India',
    'Geography of India — Natural Vegetation and Wildlife',
    'Geography of India — Agriculture in India',
    'Geography of India — Minerals and Industries',
    'Geography of India — Transport and Communication',
    'Geography of India — Population of India',
    'Geography of India — States and Union Territories',
    'Geography of the World — Solar System',
    'Geography of the World — Earth — Latitude and Longitude',
    'Geography of the World — Continents and Oceans',
    'Geography of the World — Major Rivers, Mountains and Deserts of the World',
    'Geography of the World — Climate Zones of the World',
    'Geography of the World — Countries, Capitals and Currencies',
    'Indian Polity — Making of the Constitution',
    'Indian Polity — Fundamental Rights and Duties',
    'Indian Polity — Directive Principles of State Policy',
    'Indian Polity — President, Prime Minister and Council of Ministers',
    'Indian Polity — Parliament and State Legislature',
    'Indian Polity — Judiciary — Supreme Court and High Courts',
    'Indian Polity — Centre-State Relations',
    'Indian Polity — Panchayati Raj and Local Bodies',
    'Indian Polity — Constitutional Bodies',
    'Indian Polity — Amendments to the Constitution',
    'Indian Economy — National Income',
    'Indian Economy — Five Year Plans and NITI Aayog',
    'Indian Economy — Agriculture, Industry and Services',
    'Indian Economy — Money, Banking and RBI',
    'Indian Economy — Fiscal Policy and Budget',
    'Indian Economy — Poverty and Unemployment',
    'Indian Economy — Inflation',
    'Indian Economy — Foreign Trade and Balance of Payments',
    'General Science — Physics — Units, Motion, Force, Energy',
    'General Science — Physics — Light, Sound, Heat, Electricity',
    'General Science — Chemistry — Matter, Atoms, Periodic Table',
    'General Science — Chemistry — Acids, Bases, Metals, Carbon Compounds',
    'General Science — Biology — Cell, Tissues, Human Body Systems',
    'General Science — Biology — Plant Kingdom, Animal Kingdom, Diseases',
    'Miscellaneous GK — Awards and Honours',
    'Miscellaneous GK — Sports',
    'Miscellaneous GK — Books and Authors',
    'Miscellaneous GK — Important Days',
    'Miscellaneous GK — Inventions and Discoveries',
    'Miscellaneous GK — First in India and World',
    'Miscellaneous GK — United Nations and International Organisations',
    'Miscellaneous GK — Indian Defence and Space',
  ],
  'General Science (Lucent)': [
    'Physics — Units and Measurements',
    'Physics — Motion',
    'Physics — Force and Newton\'s Laws',
    'Physics — Work, Energy and Power',
    'Physics — Gravitation',
    'Physics — Properties of Matter',
    'Physics — Sound',
    'Physics — Light — Reflection and Refraction',
    'Physics — Heat and Thermodynamics',
    'Physics — Electricity',
    'Physics — Magnetism',
    'Physics — Modern Physics — Atom, Nucleus, Semiconductors',
    'Chemistry — Matter and Its States',
    'Chemistry — Atomic Structure',
    'Chemistry — Periodic Table and Periodicity',
    'Chemistry — Chemical Bonding',
    'Chemistry — Chemical Reactions',
    'Chemistry — Acids, Bases and Salts',
    'Chemistry — Metals and Non-Metals',
    'Chemistry — Carbon and Its Compounds',
    'Chemistry — Fuels and Combustion',
    'Chemistry — Environmental Chemistry',
    'Biology — Cell — Structure and Functions',
    'Biology — Tissues',
    'Biology — Plant Kingdom',
    'Biology — Animal Kingdom',
    'Biology — Nutrition in Plants and Animals',
    'Biology — Respiration and Transportation',
    'Biology — Human Digestive System',
    'Biology — Human Respiratory System',
    'Biology — Human Circulatory System',
    'Biology — Human Nervous System',
    'Biology — Human Excretory System',
    'Biology — Reproduction',
    'Biology — Genetics and Evolution',
    'Biology — Diseases and Immunity',
    'Biology — Ecology and Environment',
  ],
  'Indian Economy (Ramesh Singh)': [
    'Introduction',
    'Economic Planning in India',
    'Planning in India',
    'Economic Reforms',
    'Inflation and Business Cycle',
    'Agriculture and Food Management',
    'Industry and Infrastructure',
    'Services Sector',
    'Indian Financial Market',
    'Banking in India',
    'Insurance in India',
    'Securities Market in India',
    'External Sector in India',
    'International Economic Organisations and India',
    'Tax Structure in India',
    'Public Finance in India',
    'Sustainability and Climate Change',
    'Human Development in India',
    'Poverty and Unemployment in India',
    'Contemporary Issues in Indian Economy',
    'Appendices — Budget, Economic Survey, Glossary',
  ],
  'Environment (Shankar IAS Academy)': [
    'Ecology',
    'Ecosystem',
    'Functions of an Ecosystem',
    'Terrestrial Ecosystems',
    'Aquatic Ecosystems',
    'Environmental Pollution',
    'Renewable Energy',
    'Environmental Acts and Policies',
    'Environmental Institutions and Measures',
    'Climate Change',
    'Ozone Depletion',
    'Acidification',
    'Biodiversity',
    'Indian Biodiversity',
    'Schedule Animals of Wildlife Protection Act 1972',
    'Protected Area Network',
    'Conservation Efforts',
    'Agriculture',
    'Land Degradation',
    'Wetlands',
    'Forests',
    'Marine and Coastal Ecosystems',
    'Disaster Management',
    'Environmental Impact Assessment',
    'Sustainable Development',
  ],
  'Certificate Physical and Human Geography (G.C. Leong)': [
    'Part 1: Physical Geography — Rocks and Minerals',
    'Part 1: Physical Geography — The Earth\'s Crust',
    'Part 1: Physical Geography — Volcanoes and Earthquakes',
    'Part 1: Physical Geography — Weathering and Mass Movement',
    'Part 1: Physical Geography — Landforms by Running Water',
    'Part 1: Physical Geography — Landforms by Glaciers',
    'Part 1: Physical Geography — Landforms by Wind',
    'Part 1: Physical Geography — Landforms by Waves and Currents',
    'Part 1: Physical Geography — Lakes',
    'Part 1: Physical Geography — The Atmosphere',
    'Part 1: Physical Geography — Temperature',
    'Part 1: Physical Geography — Pressure, Winds and Precipitation',
    'Part 1: Physical Geography — Climate',
    'Part 1: Physical Geography — Natural Vegetation and Wildlife',
    'Part 1: Physical Geography — Soils',
    'Part 2: Human Geography — Population',
    'Part 2: Human Geography — Migration',
    'Part 2: Human Geography — Settlements',
    'Part 2: Human Geography — Agriculture',
    'Part 2: Human Geography — Industries',
    'Part 2: Human Geography — Transport and Communication',
    'Part 2: Human Geography — Trade',
  ],
  'Bihar Samanya Gyan / Bihar Special (Crown Publication)': [
    'Group 1: History of Bihar — Ancient Bihar',
    'Group 1: History of Bihar — Medieval Bihar',
    'Group 1: History of Bihar — Modern Bihar and Freedom Movement',
    'Group 1: History of Bihar — Bihar After Independence',
    'Group 2: Geography of Bihar — Physical Features of Bihar',
    'Group 2: Geography of Bihar — Rivers and Drainage of Bihar',
    'Group 2: Geography of Bihar — Climate, Soil and Agriculture of Bihar',
    'Group 2: Geography of Bihar — Minerals and Industries of Bihar',
    'Group 2: Geography of Bihar — Transport in Bihar',
    'Group 3: Polity and Administration of Bihar — State Government and Legislature',
    'Group 3: Polity and Administration of Bihar — Governor, Chief Minister and Council of Ministers',
    'Group 3: Polity and Administration of Bihar — Panchayati Raj in Bihar',
    'Group 3: Polity and Administration of Bihar — Districts and Divisions of Bihar',
    'Group 4: Economy of Bihar — Agriculture and Irrigation',
    'Group 4: Economy of Bihar — Industry and Infrastructure',
    'Group 4: Economy of Bihar — Poverty, Employment and Schemes',
    'Group 4: Economy of Bihar — Budget and Finance of Bihar',
    'Group 5: Art, Culture and Literature of Bihar — Folk Culture, Festivals and Fairs',
    'Group 5: Art, Culture and Literature of Bihar — Art, Architecture and Paintings',
    'Group 5: Art, Culture and Literature of Bihar — Literature and Languages of Bihar',
    'Group 5: Art, Culture and Literature of Bihar — Famous Personalities of Bihar',
    'Group 6: Education, Health and Social Welfare — Education in Bihar',
    'Group 6: Education, Health and Social Welfare — Health Services in Bihar',
    'Group 6: Education, Health and Social Welfare — Social Welfare Schemes',
    'Group 7: Tourism and Important Places — Historical and Tourist Places',
    'Group 7: Tourism and Important Places — Religious Places',
    'Group 7: Tourism and Important Places — National Parks and Wildlife Sanctuaries',
    'Group 8: Census, Facts and Records — Census of Bihar',
    'Group 8: Census, Facts and Records — Bihar — First, Largest, Longest',
    'Group 8: Census, Facts and Records — Awards and Honours from Bihar',
    'Group 9: Current Affairs and Miscellaneous — Recent Schemes and Projects',
    'Group 9: Current Affairs and Miscellaneous — Sports in Bihar',
    'Group 9: Current Affairs and Miscellaneous — Important Dates and Events of Bihar',
  ],
  'NCERT Geography Class 6–12': [
    'Class 6 — The Earth Our Habitat — The Earth in the Solar System',
    'Class 6 — The Earth Our Habitat — Globe: Latitudes and Longitudes',
    'Class 6 — The Earth Our Habitat — Motions of the Earth',
    'Class 6 — The Earth Our Habitat — Maps',
    'Class 6 — The Earth Our Habitat — Major Domains of the Earth',
    'Class 6 — The Earth Our Habitat — Major Landforms of the Earth',
    'Class 6 — The Earth Our Habitat — Our Country – India',
    'Class 6 — The Earth Our Habitat — India: Climate, Vegetation and Wildlife',
    'Class 7 — Our Environment — Environment',
    'Class 7 — Our Environment — Inside Our Earth',
    'Class 7 — Our Environment — Our Changing Earth',
    'Class 7 — Our Environment — Air',
    'Class 7 — Our Environment — Water',
    'Class 7 — Our Environment — Human Environment Interactions – The Tropical and the Subtropical Region',
    'Class 7 — Our Environment — Life in the Deserts',
    'Class 8 — Resources and Development — Resources',
    'Class 8 — Resources and Development — Land, Soil, Water, Natural Vegetation and Wildlife Resources',
    'Class 8 — Resources and Development — Agriculture',
    'Class 8 — Resources and Development — Industries',
    'Class 8 — Resources and Development — Human Resources',
    'Class 9 — Contemporary India I — India – Size and Location',
    'Class 9 — Contemporary India I — Physical Features of India',
    'Class 9 — Contemporary India I — Drainage',
    'Class 9 — Contemporary India I — Climate',
    'Class 9 — Contemporary India I — Natural Vegetation and Wildlife',
    'Class 9 — Contemporary India I — Population',
    'Class 10 — Contemporary India II — Resources and Development',
    'Class 10 — Contemporary India II — Forest and Wildlife Resources',
    'Class 10 — Contemporary India II — Water Resources',
    'Class 10 — Contemporary India II — Agriculture',
    'Class 10 — Contemporary India II — Minerals and Energy Resources',
    'Class 10 — Contemporary India II — Manufacturing Industries',
    'Class 10 — Contemporary India II — Lifelines of National Economy',
    'Class 11 — Fundamentals of Physical Geography — Geography as a Discipline',
    'Class 11 — Fundamentals of Physical Geography — The Origin and Evolution of the Earth',
    'Class 11 — Fundamentals of Physical Geography — Interior of the Earth',
    'Class 11 — Fundamentals of Physical Geography — Distribution of Oceans and Continents',
    'Class 11 — Fundamentals of Physical Geography — Minerals and Rocks',
    'Class 11 — Fundamentals of Physical Geography — Geomorphic Processes',
    'Class 11 — Fundamentals of Physical Geography — Landforms and their Evolution',
    'Class 11 — Fundamentals of Physical Geography — Composition and Structure of Atmosphere',
    'Class 11 — Fundamentals of Physical Geography — Solar Radiation, Heat Balance and Temperature',
    'Class 11 — Fundamentals of Physical Geography — Atmospheric Circulation and Weather Systems',
    'Class 11 — Fundamentals of Physical Geography — Water in the Atmosphere',
    'Class 11 — Fundamentals of Physical Geography — World Climate and Climate Change',
    'Class 11 — Fundamentals of Physical Geography — Water (Oceans)',
    'Class 11 — Fundamentals of Physical Geography — Movements of Ocean Water',
    'Class 11 — Fundamentals of Physical Geography — Life on the Earth',
    'Class 11 — Fundamentals of Physical Geography — Biodiversity and Conservation (approx — verify)',
    'Class 11 — India: Physical Environment — India – Location',
    'Class 11 — India: Physical Environment — Structure and Physiography',
    'Class 11 — India: Physical Environment — Drainage System',
    'Class 11 — India: Physical Environment — Climate',
    'Class 11 — India: Physical Environment — Natural Vegetation',
    'Class 11 — India: Physical Environment — Soils',
    'Class 11 — India: Physical Environment — Natural Hazards and Disasters',
    'Class 12 — Fundamentals of Human Geography — Human Geography – Nature and Scope',
    'Class 12 — Fundamentals of Human Geography — The World Population – Distribution, Density and Growth',
    'Class 12 — Fundamentals of Human Geography — Population Composition',
    'Class 12 — Fundamentals of Human Geography — Human Development',
    'Class 12 — Fundamentals of Human Geography — Primary Activities',
    'Class 12 — Fundamentals of Human Geography — Secondary Activities',
    'Class 12 — Fundamentals of Human Geography — Tertiary and Quaternary Activities',
    'Class 12 — Fundamentals of Human Geography — Transport and Communication',
    'Class 12 — Fundamentals of Human Geography — International Trade',
    'Class 12 — Fundamentals of Human Geography — Human Settlements',
    'Class 12 — India: People and Economy — Population: Distribution, Density, Growth and Composition',
    'Class 12 — India: People and Economy — Human Settlements',
    'Class 12 — India: People and Economy — Land Resources and Agriculture',
    'Class 12 — India: People and Economy — Water Resources',
    'Class 12 — India: People and Economy — Mineral and Energy Resources',
    'Class 12 — India: People and Economy — Planning and Sustainable Development in Indian Context',
    'Class 12 — India: People and Economy — Transport and Communication',
    'Class 12 — India: People and Economy — International Trade',
    'Class 12 — India: People and Economy — Geographical Perspective on Selected Issues and Problems',
  ],
  'NCERT Science Class 6–10': [
    'Class 6 — Science — Components of Food',
    'Class 6 — Science — Sorting Materials into Groups',
    'Class 6 — Science — Separation of Substances',
    'Class 6 — Science — Getting to Know Plants',
    'Class 6 — Science — Body Movements',
    'Class 6 — Science — The Living Organisms and Their Surroundings',
    'Class 6 — Science — Motion and Measurement of Distances',
    'Class 6 — Science — Light, Shadows and Reflections',
    'Class 6 — Science — Electricity and Circuits',
    'Class 6 — Science — Fun with Magnets',
    'Class 6 — Science — Water',
    'Class 6 — Science — Air Around Us',
    'Class 7 — Science — Nutrition in Plants',
    'Class 7 — Science — Nutrition in Animals',
    'Class 7 — Science — Fibre to Fabric',
    'Class 7 — Science — Heat',
    'Class 7 — Science — Acids, Bases and Salts',
    'Class 7 — Science — Physical and Chemical Changes',
    'Class 7 — Science — Weather, Climate and Adaptations of Animals to Climate',
    'Class 7 — Science — Winds, Storms and Cyclones',
    'Class 7 — Science — Soil',
    'Class 7 — Science — Respiration in Organisms',
    'Class 7 — Science — Transportation in Animals and Plants',
    'Class 7 — Science — Reproduction in Plants',
    'Class 7 — Science — Motion and Time',
    'Class 7 — Science — Electric Current and its Effects',
    'Class 7 — Science — Light',
    'Class 7 — Science — Water: A Precious Resource',
    'Class 7 — Science — Forests: Our Lifeline',
    'Class 7 — Science — Wastewater Story',
    'Class 8 — Science — Crop Production and Management',
    'Class 8 — Science — Microorganisms: Friend and Foe',
    'Class 8 — Science — Coal and Petroleum',
    'Class 8 — Science — Combustion and Flame',
    'Class 8 — Science — Conservation of Plants and Animals',
    'Class 8 — Science — Reproduction in Animals',
    'Class 8 — Science — Reaching the Age of Adolescence',
    'Class 8 — Science — Force and Pressure',
    'Class 8 — Science — Friction',
    'Class 8 — Science — Sound',
    'Class 8 — Science — Chemical Effects of Electric Current',
    'Class 8 — Science — Some Natural Phenomena',
    'Class 8 — Science — Light',
    'Class 9 — Science — Matter in Our Surroundings',
    'Class 9 — Science — Is Matter Around Us Pure?',
    'Class 9 — Science — Atoms and Molecules',
    'Class 9 — Science — Structure of the Atom',
    'Class 9 — Science — The Fundamental Unit of Life',
    'Class 9 — Science — Tissues',
    'Class 9 — Science — Motion',
    'Class 9 — Science — Force and Laws of Motion',
    'Class 9 — Science — Gravitation',
    'Class 9 — Science — Work and Energy',
    'Class 9 — Science — Sound',
    'Class 9 — Science — Improvement in Food Resources',
    'Class 10 — Science — Chemical Reactions and Equations',
    'Class 10 — Science — Acids, Bases and Salts',
    'Class 10 — Science — Metals and Non-metals',
    'Class 10 — Science — Carbon and its Compounds',
    'Class 10 — Science — Life Processes',
    'Class 10 — Science — Control and Coordination',
    'Class 10 — Science — How Do Organisms Reproduce?',
    'Class 10 — Science — Heredity',
    'Class 10 — Science — Light – Reflection and Refraction',
    'Class 10 — Science — The Human Eye and the Colourful World',
    'Class 10 — Science — Electricity',
    'Class 10 — Science — Magnetic Effects of Electric Current',
    'Class 10 — Science — Our Environment',
  ],
  'NCERT Biology Class 11–12': [
    'Class 11 — Biology — The Living World',
    'Class 11 — Biology — Biological Classification',
    'Class 11 — Biology — Plant Kingdom',
    'Class 11 — Biology — Animal Kingdom',
    'Class 11 — Biology — Morphology of Flowering Plants',
    'Class 11 — Biology — Anatomy of Flowering Plants',
    'Class 11 — Biology — Structural Organisation in Animals',
    'Class 11 — Biology — Cell: The Unit of Life',
    'Class 11 — Biology — Biomolecules',
    'Class 11 — Biology — Cell Cycle and Cell Division',
    'Class 11 — Biology — Photosynthesis in Higher Plants',
    'Class 11 — Biology — Respiration in Plants',
    'Class 11 — Biology — Plant Growth and Development',
    'Class 11 — Biology — Breathing and Exchange of Gases',
    'Class 11 — Biology — Body Fluids and Circulation',
    'Class 11 — Biology — Excretory Products and their Elimination',
    'Class 11 — Biology — Locomotion and Movement',
    'Class 11 — Biology — Neural Control and Coordination',
    'Class 11 — Biology — Chemical Coordination and Integration',
    'Class 12 — Biology — Sexual Reproduction in Flowering Plants',
    'Class 12 — Biology — Human Reproduction',
    'Class 12 — Biology — Reproductive Health',
    'Class 12 — Biology — Principles of Inheritance and Variation',
    'Class 12 — Biology — Molecular Basis of Inheritance',
    'Class 12 — Biology — Evolution',
    'Class 12 — Biology — Human Health and Disease',
    'Class 12 — Biology — Microbes in Human Welfare',
    'Class 12 — Biology — Biotechnology: Principles and Processes',
    'Class 12 — Biology — Biotechnology and its Applications',
    'Class 12 — Biology — Organisms and Populations',
    'Class 12 — Biology — Ecosystem',
    'Class 12 — Biology — Biodiversity and Conservation',
  ],
  'NCERT Physics Class 11–12': [
    'Class 11 — Physics Part I — Units and Measurement',
    'Class 11 — Physics Part I — Motion in a Straight Line',
    'Class 11 — Physics Part I — Motion in a Plane',
    'Class 11 — Physics Part I — Laws of Motion',
    'Class 11 — Physics Part I — Work, Energy and Power',
    'Class 11 — Physics Part I — System of Particles and Rotational Motion',
    'Class 11 — Physics Part I — Gravitation',
    'Class 11 — Physics Part II — Mechanical Properties of Solids',
    'Class 11 — Physics Part II — Mechanical Properties of Fluids',
    'Class 11 — Physics Part II — Thermal Properties of Matter',
    'Class 11 — Physics Part II — Thermodynamics',
    'Class 11 — Physics Part II — Kinetic Theory',
    'Class 11 — Physics Part II — Oscillations',
    'Class 11 — Physics Part II — Waves',
    'Class 12 — Physics Part I — Electric Charges and Fields',
    'Class 12 — Physics Part I — Electrostatic Potential and Capacitance',
    'Class 12 — Physics Part I — Current Electricity',
    'Class 12 — Physics Part I — Moving Charges and Magnetism',
    'Class 12 — Physics Part I — Magnetism and Matter',
    'Class 12 — Physics Part I — Electromagnetic Induction',
    'Class 12 — Physics Part I — Alternating Current',
    'Class 12 — Physics Part I — Electromagnetic Waves',
    'Class 12 — Physics Part II — Ray Optics and Optical Instruments',
    'Class 12 — Physics Part II — Wave Optics',
    'Class 12 — Physics Part II — Dual Nature of Radiation and Matter',
    'Class 12 — Physics Part II — Atoms',
    'Class 12 — Physics Part II — Nuclei',
    'Class 12 — Physics Part II — Semiconductor Electronics: Materials, Devices and Simple Circuits',
  ],
  'NCERT Chemistry Class 11–12': [
    'Class 11 — Chemistry Part I — Some Basic Concepts of Chemistry',
    'Class 11 — Chemistry Part I — Structure of Atom',
    'Class 11 — Chemistry Part I — Classification of Elements and Periodicity in Properties',
    'Class 11 — Chemistry Part I — Chemical Bonding and Molecular Structure',
    'Class 11 — Chemistry Part I — Thermodynamics',
    'Class 11 — Chemistry Part I — Equilibrium',
    'Class 11 — Chemistry Part I — Redox Reactions',
    'Class 11 — Chemistry Part II — Organic Chemistry – Some Basic Principles and Techniques',
    'Class 11 — Chemistry Part II — Hydrocarbons',
    'Class 12 — Chemistry Part I — Solutions',
    'Class 12 — Chemistry Part I — Electrochemistry',
    'Class 12 — Chemistry Part I — Chemical Kinetics',
    'Class 12 — Chemistry Part I — The d- and f-Block Elements',
    'Class 12 — Chemistry Part I — Coordination Compounds',
    'Class 12 — Chemistry Part II — Haloalkanes and Haloarenes',
    'Class 12 — Chemistry Part II — Alcohols, Phenols and Ethers',
    'Class 12 — Chemistry Part II — Aldehydes, Ketones and Carboxylic Acids',
    'Class 12 — Chemistry Part II — Amines',
    'Class 12 — Chemistry Part II — Biomolecules',
  ],
  'NCERT Mathematics Class 11–12': [
    'Class 11 — Mathematics — Sets',
    'Class 11 — Mathematics — Relations and Functions',
    'Class 11 — Mathematics — Trigonometric Functions',
    'Class 11 — Mathematics — Complex Numbers and Quadratic Equations',
    'Class 11 — Mathematics — Linear Inequalities',
    'Class 11 — Mathematics — Permutations and Combinations',
    'Class 11 — Mathematics — Binomial Theorem',
    'Class 11 — Mathematics — Sequences and Series',
    'Class 11 — Mathematics — Straight Lines',
    'Class 11 — Mathematics — Conic Sections',
    'Class 11 — Mathematics — Introduction to Three Dimensional Geometry',
    'Class 11 — Mathematics — Limits and Derivatives',
    'Class 11 — Mathematics — Statistics',
    'Class 11 — Mathematics — Probability',
    'Class 12 — Mathematics Part I — Relations and Functions',
    'Class 12 — Mathematics Part I — Inverse Trigonometric Functions',
    'Class 12 — Mathematics Part I — Matrices',
    'Class 12 — Mathematics Part I — Determinants',
    'Class 12 — Mathematics Part I — Continuity and Differentiability',
    'Class 12 — Mathematics Part I — Application of Derivatives',
    'Class 12 — Mathematics Part II — Integrals',
    'Class 12 — Mathematics Part II — Application of Integrals',
    'Class 12 — Mathematics Part II — Differential Equations',
    'Class 12 — Mathematics Part II — Vector Algebra',
    'Class 12 — Mathematics Part II — Three Dimensional Geometry',
    'Class 12 — Mathematics Part II — Linear Programming',
    'Class 12 — Mathematics Part II — Probability',
  ],
  'NCERT Class 12 Subject Books (CUET)': [
    'History',
    'Political Science',
    'Geography',
    'Economics',
    'Psychology',
    'Sociology',
    'Business Studies',
    'Accountancy',
    'Physics',
    'Chemistry',
    'Biology',
    'Mathematics',
    'English',
    'Hindi',
  ],
  'NCERT Textbooks (All Subjects) for Bihar Board Class 10 & 12': [
    'Bihar Board Class 10 — Hindi',
    'Bihar Board Class 10 — English',
    'Bihar Board Class 10 — Mathematics',
    'Bihar Board Class 10 — Science',
    'Bihar Board Class 10 — Social Science',
    'Bihar Board Class 10 — Sanskrit / Urdu / Other Language (approx — verify)',
    'Bihar Board Class 12 — Hindi',
    'Bihar Board Class 12 — English',
    'Bihar Board Class 12 — Physics',
    'Bihar Board Class 12 — Chemistry',
    'Bihar Board Class 12 — Biology',
    'Bihar Board Class 12 — Mathematics',
    'Bihar Board Class 12 — History',
    'Bihar Board Class 12 — Political Science',
    'Bihar Board Class 12 — Geography',
    'Bihar Board Class 12 — Economics',
    'Bihar Board Class 12 — Psychology',
    'Bihar Board Class 12 — Sociology',
    'Bihar Board Class 12 — Business Studies',
    'Bihar Board Class 12 — Accountancy',
    'Bihar Board Class 12 — Home Science (approx — verify)',
  ],
  'Quantitative Aptitude (RS Aggarwal)': [
    'Number System',
    'H.C.F. and L.C.M. of Numbers',
    'Decimal Fractions',
    'Simplification',
    'Square Roots and Cube Roots',
    'Average',
    'Problems on Numbers',
    'Problems on Ages',
    'Surds and Indices',
    'Percentage',
    'Profit and Loss',
    'Ratio and Proportion',
    'Partnership',
    'Chain Rule',
    'Time and Work',
    'Pipes and Cisterns',
    'Time and Distance',
    'Problems on Trains',
    'Boats and Streams',
    'Alligation or Mixture',
    'Simple Interest',
    'Compound Interest',
    'Logarithms',
    'Area',
    'Volume and Surface Area',
    'Races and Games of Skill',
    'Calendar',
    'Clocks',
    'Stocks and Shares',
    'Permutations and Combinations',
    'Probability',
    'True Discount',
    'Banker\'s Discount',
    'Heights and Distances',
    'Odd Man Out and Series',
    'Data Interpretation — Tabulation',
    'Data Interpretation — Bar Graphs',
    'Data Interpretation — Pie Charts',
    'Data Interpretation — Line Graphs',
  ],
  'A Modern Approach to Verbal & Non-Verbal Reasoning (RS Aggarwal)': [
    'Part I — Verbal Reasoning — Number Series',
    'Part I — Verbal Reasoning — Alphabet Series',
    'Part I — Verbal Reasoning — Coding-Decoding',
    'Part I — Verbal Reasoning — Mathematical Operations',
    'Part I — Verbal Reasoning — Blood Relations',
    'Part I — Verbal Reasoning — Direction Sense Test',
    'Part I — Verbal Reasoning — Logical Venn Diagrams',
    'Part I — Verbal Reasoning — Puzzle Test',
    'Part I — Verbal Reasoning — Seating Arrangement',
    'Part I — Verbal Reasoning — Input-Output',
    'Part I — Verbal Reasoning — Syllogism',
    'Part I — Verbal Reasoning — Statement and Assumptions',
    'Part I — Verbal Reasoning — Statement and Arguments',
    'Part I — Verbal Reasoning — Statement and Conclusions',
    'Part I — Verbal Reasoning — Course of Action',
    'Part I — Verbal Reasoning — Cause and Effect',
    'Part I — Verbal Reasoning — Analytical Reasoning',
    'Part I — Verbal Reasoning — Data Sufficiency',
    'Part I — Verbal Reasoning — Assertion and Reason',
    'Part I — Verbal Reasoning — Figure Series / Completion of Series',
    'Part I — Verbal Reasoning — Alphabet Test',
    'Part I — Verbal Reasoning — Eligibility Test',
    'Part I — Verbal Reasoning — Number Ranking and Time Sequence Test',
    'Part I — Verbal Reasoning — Arithmetical Reasoning',
    'Part I — Verbal Reasoning — Inserting the Missing Character',
    'Part I — Verbal Reasoning — Logical Sequence of Words',
    'Part II — Non-Verbal Reasoning — Series',
    'Part II — Non-Verbal Reasoning — Analogy',
    'Part II — Non-Verbal Reasoning — Classification',
    'Part II — Non-Verbal Reasoning — Analytical Reasoning',
    'Part II — Non-Verbal Reasoning — Mirror and Water Images',
    'Part II — Non-Verbal Reasoning — Paper Folding',
    'Part II — Non-Verbal Reasoning — Paper Cutting',
    'Part II — Non-Verbal Reasoning — Completion of Incomplete Pattern',
    'Part II — Non-Verbal Reasoning — Embedded Figures',
    'Part II — Non-Verbal Reasoning — Figure Matrix',
    'Part II — Non-Verbal Reasoning — Rule Detection',
    'Part II — Non-Verbal Reasoning — Grouping of Figures',
    'Part II — Non-Verbal Reasoning — Figure Formation',
    'Part II — Non-Verbal Reasoning — Counting of Figures',
    'Part II — Non-Verbal Reasoning — Cube and Dice',
    'Part II — Non-Verbal Reasoning — Dot Situation',
  ],
  'Mathematics for NDA (RS Aggarwal)': [
    'Sets, Relations and Functions',
    'Trigonometric Functions',
    'Inverse Trigonometric Functions',
    'Properties of Triangles',
    'Heights and Distances',
    'Complex Numbers',
    'Quadratic Equations',
    'Sequence and Series',
    'Permutations and Combinations',
    'Binomial Theorem',
    'Matrices and Determinants',
    'Straight Lines',
    'Conic Sections — Circle, Parabola, Ellipse, Hyperbola',
    'Limits and Continuity',
    'Differentiation',
    'Application of Derivatives',
    'Indefinite Integration',
    'Definite Integration',
    'Differential Equations',
    'Vector Algebra',
    'Three Dimensional Geometry',
    'Statistics',
    'Probability',
  ],
  'High School English Grammar & Composition (Wren & Martin)': [
    'Part I — Grammar — The Sentence',
    'Part I — Grammar — Subject and Predicate',
    'Part I — Grammar — Parts of Speech',
    'Part I — Grammar — The Noun',
    'Part I — Grammar — The Pronoun',
    'Part I — Grammar — The Adjective',
    'Part I — Grammar — The Verb',
    'Part I — Grammar — The Adverb',
    'Part I — Grammar — The Preposition',
    'Part I — Grammar — The Conjunction',
    'Part I — Grammar — The Interjection',
    'Part I — Grammar — Articles — A, An, The',
    'Part I — Grammar — The Tense',
    'Part I — Grammar — Active and Passive Voice',
    'Part I — Grammar — Direct and Indirect Speech / Narration',
    'Part I — Grammar — The Infinitive',
    'Part I — Grammar — The Participle',
    'Part I — Grammar — The Gerund',
    'Part I — Grammar — Concord — Subject-Verb Agreement',
    'Part I — Grammar — The Phrase and the Clause',
    'Part I — Grammar — Kinds of Sentences — Simple, Compound, Complex',
    'Part I — Grammar — Transformation of Sentences',
    'Part I — Grammar — Synthesis of Sentences',
    'Part I — Grammar — Punctuation and Capital Letters',
    'Part I — Grammar — Spelling Rules',
    'Part I — Grammar — Vocabulary — Synonyms, Antonyms, Homonyms',
    'Part I — Grammar — Idioms and Phrases',
    'Part I — Grammar — One Word Substitution',
    'Part I — Grammar — Common Errors',
    'Part II — Composition — Letter Writing',
    'Part II — Composition — Paragraph Writing',
    'Part II — Composition — Essay Writing',
    'Part II — Composition — Precis Writing',
    'Part II — Composition — Comprehension / Unseen Passage',
    'Part II — Composition — Report Writing',
    'Part II — Composition — Notice Writing',
    'Part II — Composition — Dialogue Writing',
    'Part II — Composition — Story Writing',
    'Part II — Composition — Translation',
  ],
  'Quantitative Aptitude for CAT (Arun Sharma)': [
    'Number Systems and Arithmetic — Number Systems',
    'Number Systems and Arithmetic — HCF and LCM',
    'Number Systems and Arithmetic — Percentages',
    'Number Systems and Arithmetic — Profit and Loss',
    'Number Systems and Arithmetic — Simple Interest and Compound Interest',
    'Number Systems and Arithmetic — Ratio, Proportion and Variation',
    'Number Systems and Arithmetic — Averages',
    'Number Systems and Arithmetic — Mixtures and Alligations',
    'Number Systems and Arithmetic — Time and Work',
    'Number Systems and Arithmetic — Time, Speed and Distance',
    'Number Systems and Arithmetic — Races and Circular Motion',
    'Number Systems and Arithmetic — Boats and Streams',
    'Number Systems and Arithmetic — Clocks and Calendars',
    'Algebra — Equations — Linear and Quadratic',
    'Algebra — Inequalities',
    'Algebra — Progressions — AP, GP, HP',
    'Algebra — Functions and Graphs',
    'Algebra — Logarithms',
    'Algebra — Surds and Indices',
    'Algebra — Polynomials',
    'Algebra — Permutations and Combinations',
    'Algebra — Probability',
    'Algebra — Set Theory',
    'Algebra — Binomial Theorem',
    'Algebra — Sequence and Series',
    'Geometry and Mensuration — Lines, Angles and Triangles',
    'Geometry and Mensuration — Circles',
    'Geometry and Mensuration — Quadrilaterals and Polygons',
    'Geometry and Mensuration — Coordinate Geometry',
    'Geometry and Mensuration — Trigonometry',
    'Geometry and Mensuration — Heights and Distances',
    'Geometry and Mensuration — Mensuration — 2D',
    'Geometry and Mensuration — Mensuration — 3D',
    'Modern Maths and Data — Number Theory — Remainders, Factorials, Divisibility',
    'Modern Maths and Data — Data Interpretation — Tables, Graphs, Charts',
    'Modern Maths and Data — Data Sufficiency',
  ],
  'Verbal Ability & Reading Comprehension for CAT (Arun Sharma)': [
    'Reading Comprehension — Reading Comprehension — Introduction and Approach',
    'Reading Comprehension — RC Passages — Social, Economic, Scientific, Philosophical',
    'Reading Comprehension — RC Question Types — Inference, Main Idea, Tone, Detail',
    'Verbal Ability — Para Jumbles',
    'Verbal Ability — Para Completion',
    'Verbal Ability — Para Summary',
    'Verbal Ability — Odd One Out / Odd Sentence Out',
    'Verbal Ability — Sentence Completion',
    'Verbal Ability — Vocabulary — Word Usage, Synonyms, Antonyms',
    'Verbal Ability — Grammar and Sentence Correction',
    'Verbal Ability — Critical Reasoning — Assumption, Inference, Conclusion',
    'Verbal Ability — Critical Reasoning — Strengthen and Weaken',
    'Verbal Ability — Critical Reasoning — Paradox and Flaw',
    'Verbal Ability — Analogies',
    'Verbal Ability — Fill in the Blanks',
  ],
  'Logical Reasoning & Data Interpretation for CAT (Arun Sharma)': [
    'Logical Reasoning — Arrangements — Linear, Circular, Seating',
    'Logical Reasoning — Blood Relations',
    'Logical Reasoning — Direction Sense',
    'Logical Reasoning — Coding and Decoding',
    'Logical Reasoning — Series and Sequences',
    'Logical Reasoning — Puzzles',
    'Logical Reasoning — Games and Tournaments',
    'Logical Reasoning — Network and Routes',
    'Logical Reasoning — Binary Logic — Truth and Lies',
    'Logical Reasoning — Team Formation and Selection',
    'Logical Reasoning — Input-Output',
    'Logical Reasoning — Syllogism and Venn Diagrams',
    'Logical Reasoning — Data Sufficiency — Logical',
    'Data Interpretation — Tables',
    'Data Interpretation — Bar Graphs',
    'Data Interpretation — Line Graphs',
    'Data Interpretation — Pie Charts',
    'Data Interpretation — Caselets',
    'Data Interpretation — Mixed Graphs',
    'Data Interpretation — Data Sufficiency — DI',
    'Data Interpretation — Games and Tournaments — DI Sets',
    'Data Interpretation — Network DI',
  ],
  'Mathematics Class 11 (R.D. Sharma)': [
    'Sets',
    'Relations',
    'Functions',
    'Measurement of Angles',
    'Trigonometric Functions',
    'Trigonometric Equations',
    'Trigonometric Ratios of Compound Angles',
    'Trigonometric Ratios of Multiple and Submultiple Angles',
    'Sine and Cosine Formulae and Their Applications',
    'Complex Numbers',
    'Quadratic Equations',
    'Linear Inequations',
    'Permutations',
    'Combinations',
    'Binomial Theorem',
    'Sequence and Series',
    'Straight Lines',
    'Conic Sections',
    'Introduction to Three Dimensional Coordinate Geometry',
    'Limits',
    'Derivatives',
    'Statistics',
    'Probability',
    'Mathematical Reasoning',
  ],
  'Mathematics Class 12 (R.D. Sharma)': [
    'Relations',
    'Functions',
    'Binary Operations',
    'Inverse Trigonometric Functions',
    'Matrices',
    'Determinants',
    'Adjoint and Inverse of a Matrix',
    'System of Linear Equations',
    'Continuity',
    'Differentiability',
    'Differentiation',
    'Higher Order Derivatives',
    'Application of Derivatives',
    'Indefinite Integrals',
    'Definite Integrals',
    'Area of Bounded Regions',
    'Differential Equations',
    'Algebra of Vectors',
    'Product of Vectors',
    'Three Dimensional Geometry',
    'Plane',
    'Straight Line in Space',
    'Linear Programming',
    'Probability',
  ],
  'Concepts of Physics — Volume 1 (H.C. Verma)': [
    'Introduction to Physics',
    'Mathematical Tools',
    'Rest and Motion — Kinematics',
    'The Forces',
    'Newton\'s Laws of Motion',
    'Friction',
    'Circular Motion',
    'Work and Energy',
    'Centre of Mass, Linear Momentum, Collision',
    'Rotational Motion',
    'Gravitation',
    'Simple Harmonic Motion',
    'Fluid Mechanics',
    'Some Mechanical Properties of Matter',
    'Wave Motion and Waves on a String',
    'Sound Waves',
  ],
  'Concepts of Physics — Volume 2 (H.C. Verma)': [
    'Heat and Temperature',
    'Kinetic Theory of Gases',
    'Laws of Thermodynamics',
    'Specific Heat Capacities of Gases',
    'Calorimetry',
    'Heat Transfer',
    'Electric Field and Potential',
    'Gauss\'s Law',
    'Capacitors',
    'Electric Current in Conductors',
    'Thermal and Chemical Effects of Electric Current',
    'Magnetic Field',
    'Magnetic Field due to a Current',
    'Permanent Magnets',
    'Magnetic Properties of Matter',
    'Electromagnetic Induction',
    'Alternating Current',
    'Electromagnetic Waves',
    'Electric Current through Gases',
    'Photoelectric Effect and Wave-Particle Duality',
    'Bohr\'s Model and Physics of the Atom',
    'X-Rays',
    'Semiconductors and Semiconductor Devices',
    'The Nucleus',
    'Geometrical Optics',
    'Optical Instruments',
    'Dispersion and Spectra',
    'Speed of Light',
    'Photometry',
    'Wave Optics',
    'Special Theory of Relativity',
  ],
  'Problems in General Physics (I.E. Irodov)': [
    'Part 1 — Physical Fundamentals of Mechanics — Kinematics',
    'Part 1 — Physical Fundamentals of Mechanics — The Fundamental Equation of Dynamics',
    'Part 1 — Physical Fundamentals of Mechanics — Conservation Laws',
    'Part 1 — Physical Fundamentals of Mechanics — Universal Gravitation',
    'Part 1 — Physical Fundamentals of Mechanics — Dynamics of a Rigid Body',
    'Part 1 — Physical Fundamentals of Mechanics — Oscillations',
    'Part 1 — Physical Fundamentals of Mechanics — Relativistic Mechanics',
    'Part 1 — Physical Fundamentals of Mechanics — Hydrodynamics',
    'Part 2 — Thermodynamics and Molecular Physics — Equation of the Gas State',
    'Part 2 — Thermodynamics and Molecular Physics — The First Law of Thermodynamics',
    'Part 2 — Thermodynamics and Molecular Physics — Entropy',
    'Part 2 — Thermodynamics and Molecular Physics — Thermal Conductivity',
    'Part 2 — Thermodynamics and Molecular Physics — Real Gases',
    'Part 2 — Thermodynamics and Molecular Physics — Liquids and Solids',
    'Part 2 — Thermodynamics and Molecular Physics — Phase Transformations',
    'Part 3 — Electrodynamics — Constant Electric Field in Vacuum',
    'Part 3 — Electrodynamics — Conductors and Dielectrics in an Electric Field',
    'Part 3 — Electrodynamics — Capacitance and Electric Energy',
    'Part 3 — Electrodynamics — Electric Current',
    'Part 3 — Electrodynamics — Constant Magnetic Field in Vacuum',
    'Part 3 — Electrodynamics — Motion of Charged Particles in Electric and Magnetic Fields',
    'Part 3 — Electrodynamics — Electromagnetic Induction',
    'Part 3 — Electrodynamics — Electromagnetic Oscillations and Waves',
    'Part 3 — Electrodynamics — Maxwell\'s Equations',
    'Part 4 — Oscillations and Waves — Elastic Waves',
    'Part 4 — Oscillations and Waves — Sound Waves',
    'Part 4 — Oscillations and Waves — Electromagnetic Waves',
    'Part 5 — Optics — Photometry',
    'Part 5 — Optics — Geometrical Optics',
    'Part 5 — Optics — Interference of Light',
    'Part 5 — Optics — Diffraction of Light',
    'Part 5 — Optics — Polarization of Light',
    'Part 5 — Optics — Dispersion and Absorption of Light',
    'Part 6 — Atomic and Nuclear Physics — Thermal Radiation and Quantum Nature of Light',
    'Part 6 — Atomic and Nuclear Physics — Wave Properties of Particles',
    'Part 6 — Atomic and Nuclear Physics — Atoms and Molecules',
    'Part 6 — Atomic and Nuclear Physics — Radioactivity',
    'Part 6 — Atomic and Nuclear Physics — Nuclear Reactions',
    'Part 6 — Atomic and Nuclear Physics — Elementary Particles',
  ],
  'BSSC CGL Guide (Arihant)': [
    'General Knowledge — Ancient India',
    'General Knowledge — Medieval India',
    'General Knowledge — Modern India and Indian National Movement',
    'General Knowledge — World History',
    'General Knowledge — Indian Polity and Constitution',
    'General Knowledge — Indian Geography',
    'General Knowledge — World Geography',
    'General Knowledge — Indian Economy',
    'General Knowledge — General Science',
    'General Knowledge — Awards, Sports, Books and Authors',
    'Reasoning — Analogy',
    'Reasoning — Classification',
    'Reasoning — Series',
    'Reasoning — Coding-Decoding',
    'Reasoning — Blood Relations',
    'Reasoning — Direction Sense',
    'Reasoning — Order and Ranking',
    'Reasoning — Syllogism',
    'Reasoning — Statement and Conclusion',
    'Reasoning — Non-Verbal Reasoning',
    'Reasoning — Venn Diagrams',
    'Reasoning — Puzzles and Seating Arrangement',
    'Mathematics — Number System',
    'Mathematics — Percentage',
    'Mathematics — Profit and Loss',
    'Mathematics — Simple Interest and Compound Interest',
    'Mathematics — Ratio and Proportion',
    'Mathematics — Average',
    'Mathematics — Time and Work',
    'Mathematics — Time, Speed and Distance',
    'Mathematics — Algebra',
    'Mathematics — Geometry',
    'Mathematics — Mensuration',
    'Mathematics — Trigonometry',
    'Mathematics — Data Interpretation',
    'Hindi — Varnamala and Sandhi',
    'Hindi — Samas',
    'Hindi — Upsarg and Pratyay',
    'Hindi — Paryayvachi and Vilom Shabd',
    'Hindi — Muhavare and Lokoktiyan',
    'Hindi — Vakya Suddhi',
    'Hindi — Tadbhav-Tatsam',
    'Hindi — Sangya, Sarvnam, Visheshan, Kriya',
    'Hindi — Kaal, Ling, Vachan, Karak',
    'Hindi — Apathit Gadyansh',
    'English — Synonyms and Antonyms',
    'English — One Word Substitution',
    'English — Idioms and Phrases',
    'English — Spelling Correction',
    'English — Fill in the Blanks',
    'English — Sentence Improvement',
    'English — Error Detection',
    'English — Cloze Test',
    'English — Comprehension',
    'Bihar Special — History of Bihar',
    'Bihar Special — Geography of Bihar',
    'Bihar Special — Polity and Administration of Bihar',
    'Bihar Special — Economy of Bihar',
    'Bihar Special — Art, Culture and Festivals of Bihar',
    'Bihar Special — Bihar Current Affairs',
  ],
  'Bihar Police Constable Guide (Arihant)': [
    'General Knowledge — Indian History',
    'General Knowledge — Indian Geography',
    'General Knowledge — Indian Polity',
    'General Knowledge — Indian Economy',
    'General Knowledge — General Science',
    'General Knowledge — Current Affairs',
    'General Knowledge — Awards, Sports and Important Days',
    'Reasoning — Analogy',
    'Reasoning — Series',
    'Reasoning — Coding-Decoding',
    'Reasoning — Blood Relations',
    'Reasoning — Direction Sense',
    'Reasoning — Classification',
    'Reasoning — Non-Verbal Reasoning',
    'Reasoning — Venn Diagrams',
    'Reasoning — Mathematical Operations',
    'Mathematics — Number System',
    'Mathematics — Percentage',
    'Mathematics — Profit and Loss',
    'Mathematics — Simple Interest',
    'Mathematics — Ratio and Proportion',
    'Mathematics — Average',
    'Mathematics — Time and Work',
    'Mathematics — Time, Speed and Distance',
    'Mathematics — Algebra',
    'Mathematics — Geometry and Mensuration',
    'Hindi — Sandhi and Samas',
    'Hindi — Paryayvachi and Vilom',
    'Hindi — Muhavare',
    'Hindi — Vakya Suddhi',
    'Hindi — Sangya, Sarvnam, Kriya, Visheshan',
    'Hindi — Apathit Gadyansh',
    'English — Vocabulary',
    'English — Grammar Basics',
    'English — Fill in the Blanks',
    'English — Comprehension',
    'General Science — Physics',
    'General Science — Chemistry',
    'General Science — Biology',
    'Bihar Special — Bihar History',
    'Bihar Special — Bihar Geography',
    'Bihar Special — Bihar Polity and Economy',
    'Bihar Special — Bihar Art and Culture',
  ],
  'CTET/STET Guide — Paper 1 & 2 (Arihant)': [
    'Paper 1 — Child Development and Pedagogy',
    'Paper 1 — Language I (Hindi/English)',
    'Paper 1 — Language II (Hindi/English/Sanskrit)',
    'Paper 1 — Mathematics',
    'Paper 1 — Environmental Studies (EVS)',
    'Paper 2 — Child Development and Pedagogy',
    'Paper 2 — Language I (Hindi/English)',
    'Paper 2 — Language II (Hindi/English/Sanskrit)',
    'Paper 2 — Mathematics',
    'Paper 2 — Science (Physics, Chemistry, Biology)',
    'Paper 2 — Social Science (History, Geography, Civics, Economics)',
    'Child Development and Pedagogy — Child Development Concepts',
    'Child Development and Pedagogy — Learning Theories',
    'Child Development and Pedagogy — Inclusive Education',
    'Child Development and Pedagogy — Teaching-Learning Process',
    'Language I/II — Language Comprehension',
    'Language I/II — Grammar and Vocabulary',
    'Language I/II — Pedagogy of Language Development',
    'Mathematics — Number System and Arithmetic',
    'Mathematics — Algebra',
    'Mathematics — Geometry',
    'Mathematics — Mensuration',
    'Mathematics — Data Handling',
    'Mathematics — Pedagogy of Mathematics',
    'EVS — Family and Friends',
    'EVS — Food, Shelter and Water',
    'EVS — Travel and Transport',
    'EVS — Things We Make and Do',
    'EVS — Pedagogy of EVS',
    'Science — Physics Topics',
    'Science — Chemistry Topics',
    'Science — Biology Topics',
    'Science — Pedagogy of Science',
    'Social Science — History Topics',
    'Social Science — Geography Topics',
    'Social Science — Civics / Political Science Topics',
    'Social Science — Economics Topics',
    'Social Science — Pedagogy of Social Science',
  ],
  'Child Development & Pedagogy (CDP) (Arihant)': [
    'Concept of Child Development',
    'Principles of Child Development',
    'Factors Affecting Development',
    'Stages of Development — Infancy, Childhood, Adolescence',
    'Heredity and Environment',
    'Socialisation Process',
    'Piaget\'s Theory of Cognitive Development',
    'Kohlberg\'s Theory of Moral Development',
    'Vygotsky\'s Socio-Cultural Theory',
    'Child-Centred and Progressive Education',
    'Intelligence — Concept and Theories',
    'Multi-Dimensional Intelligence',
    'Language and Thought',
    'Gender as a Social Construct',
    'Individual Differences',
    'Inclusive Education',
    'Children with Special Needs',
    'Learning and Pedagogy — Concept of Learning',
    'Learning Theories — Behaviourism, Cognitivism, Constructivism',
    'Motivation and Learning',
    'Thinking and Learning',
    'Teaching-Learning Process',
    'Assessment for Learning',
    'School-Based Assessment',
    'Learning Disabilities',
  ],
  'SSC CGL Guide (Arihant)': [
    'Quantitative Aptitude — Number System',
    'Quantitative Aptitude — Percentage',
    'Quantitative Aptitude — Profit and Loss',
    'Quantitative Aptitude — Simple Interest and Compound Interest',
    'Quantitative Aptitude — Ratio and Proportion',
    'Quantitative Aptitude — Average',
    'Quantitative Aptitude — Time and Work',
    'Quantitative Aptitude — Time, Speed and Distance',
    'Quantitative Aptitude — Algebra',
    'Quantitative Aptitude — Geometry',
    'Quantitative Aptitude — Mensuration',
    'Quantitative Aptitude — Trigonometry',
    'Quantitative Aptitude — Data Interpretation',
    'Reasoning — Analogy',
    'Reasoning — Classification',
    'Reasoning — Series',
    'Reasoning — Coding-Decoding',
    'Reasoning — Blood Relations',
    'Reasoning — Direction Sense',
    'Reasoning — Syllogism',
    'Reasoning — Statement and Conclusion',
    'Reasoning — Venn Diagrams',
    'Reasoning — Non-Verbal Reasoning',
    'Reasoning — Paper Cutting and Folding',
    'Reasoning — Embedded Figures',
    'English — Synonyms and Antonyms',
    'English — One Word Substitution',
    'English — Idioms and Phrases',
    'English — Spelling Correction',
    'English — Fill in the Blanks',
    'English — Sentence Improvement',
    'English — Error Spotting',
    'English — Cloze Test',
    'English — Para Jumbles',
    'English — Active and Passive Voice',
    'English — Direct and Indirect Speech',
    'English — Comprehension',
    'General Awareness — Indian History',
    'General Awareness — Indian Polity',
    'General Awareness — Indian Geography',
    'General Awareness — Indian Economy',
    'General Awareness — General Science',
    'General Awareness — Static GK',
    'General Awareness — Current Affairs',
  ],
  'SSC Previous Year Papers (Kiran Prakashan)': [
    'SSC CGL — Previous Year Papers (Year-wise Sets)',
    'SSC CHSL — Previous Year Papers (Year-wise Sets)',
    'SSC GD Constable — Previous Year Papers (Year-wise Sets)',
    'SSC MTS — Previous Year Papers (Year-wise Sets)',
    'SSC CPO — Previous Year Papers (Year-wise Sets)',
    'SSC Stenographer — Previous Year Papers (Year-wise Sets)',
    'SSC JE — Previous Year Papers (Year-wise Sets)',
  ],
  'Banking Awareness (Arihant)': [
    'Indian Banking System — Overview',
    'History of Banking in India',
    'Reserve Bank of India (RBI)',
    'Monetary Policy of RBI',
    'Banking Regulation and Acts',
    'Commercial Banks in India',
    'Public Sector Banks',
    'Private Sector Banks',
    'Foreign Banks in India',
    'Regional Rural Banks (RRBs)',
    'Cooperative Banks',
    'NABARD',
    'SIDBI',
    'NHB and EXIM Bank',
    'Non-Banking Financial Companies (NBFCs)',
    'Payment Banks and Small Finance Banks',
    'Types of Bank Accounts',
    'Cheques and Negotiable Instruments',
    'Loans and Advances',
    'Priority Sector Lending',
    'Non-Performing Assets (NPA)',
    'Basel Norms',
    'Financial Inclusion',
    'Digital Banking and Payment Systems',
    'UPI, NEFT, RTGS, IMPS',
    'Money Market and Capital Market',
    'Inflation and Price Indices',
    'Fiscal Policy and Budget',
    'International Financial Institutions — IMF, World Bank, ADB',
    'Banking Terms and Abbreviations',
  ],
  'RRB NTPC Guide (Arihant)': [
    'Mathematics — Number System',
    'Mathematics — Percentage',
    'Mathematics — Profit and Loss',
    'Mathematics — Simple Interest and Compound Interest',
    'Mathematics — Ratio and Proportion',
    'Mathematics — Average',
    'Mathematics — Time and Work',
    'Mathematics — Time, Speed and Distance',
    'Mathematics — Algebra',
    'Mathematics — Geometry',
    'Mathematics — Mensuration',
    'Mathematics — Trigonometry',
    'Mathematics — Data Interpretation',
    'Reasoning — Analogy',
    'Reasoning — Classification',
    'Reasoning — Series',
    'Reasoning — Coding-Decoding',
    'Reasoning — Blood Relations',
    'Reasoning — Direction Sense',
    'Reasoning — Syllogism',
    'Reasoning — Statement and Conclusion',
    'Reasoning — Venn Diagrams',
    'Reasoning — Non-Verbal Reasoning',
    'General Awareness — Indian History',
    'General Awareness — Indian Polity',
    'General Awareness — Indian Geography',
    'General Awareness — Indian Economy',
    'General Awareness — Static GK',
    'General Awareness — Current Affairs',
    'General Science — Physics',
    'General Science — Chemistry',
    'General Science — Biology',
  ],
  'NCERT at Your Fingertips — Biology / Physics / Chemistry (MTG)': [
    'Biology Class 11 — The Living World',
    'Biology Class 11 — Biological Classification',
    'Biology Class 11 — Plant Kingdom',
    'Biology Class 11 — Animal Kingdom',
    'Biology Class 11 — Morphology of Flowering Plants',
    'Biology Class 11 — Anatomy of Flowering Plants',
    'Biology Class 11 — Structural Organisation in Animals',
    'Biology Class 11 — Cell: The Unit of Life',
    'Biology Class 11 — Biomolecules',
    'Biology Class 11 — Cell Cycle and Cell Division',
    'Biology Class 11 — Photosynthesis in Higher Plants',
    'Biology Class 11 — Respiration in Plants',
    'Biology Class 11 — Plant Growth and Development',
    'Biology Class 11 — Breathing and Exchange of Gases',
    'Biology Class 11 — Body Fluids and Circulation',
    'Biology Class 11 — Excretory Products and their Elimination',
    'Biology Class 11 — Locomotion and Movement',
    'Biology Class 11 — Neural Control and Coordination',
    'Biology Class 11 — Chemical Coordination and Integration',
    'Biology Class 12 — Sexual Reproduction in Flowering Plants',
    'Biology Class 12 — Human Reproduction',
    'Biology Class 12 — Reproductive Health',
    'Biology Class 12 — Principles of Inheritance and Variation',
    'Biology Class 12 — Molecular Basis of Inheritance',
    'Biology Class 12 — Evolution',
    'Biology Class 12 — Human Health and Disease',
    'Biology Class 12 — Microbes in Human Welfare',
    'Biology Class 12 — Biotechnology: Principles and Processes',
    'Biology Class 12 — Biotechnology and its Applications',
    'Biology Class 12 — Organisms and Populations',
    'Biology Class 12 — Ecosystem',
    'Biology Class 12 — Biodiversity and Conservation',
    'Physics Class 11 — Units and Measurements',
    'Physics Class 11 — Motion in a Straight Line',
    'Physics Class 11 — Motion in a Plane',
    'Physics Class 11 — Laws of Motion',
    'Physics Class 11 — Work, Energy and Power',
    'Physics Class 11 — System of Particles and Rotational Motion',
    'Physics Class 11 — Gravitation',
    'Physics Class 11 — Mechanical Properties of Solids',
    'Physics Class 11 — Mechanical Properties of Fluids',
    'Physics Class 11 — Thermal Properties of Matter',
    'Physics Class 11 — Thermodynamics',
    'Physics Class 11 — Kinetic Theory',
    'Physics Class 11 — Oscillations',
    'Physics Class 11 — Waves',
    'Physics Class 12 — Electric Charges and Fields',
    'Physics Class 12 — Electrostatic Potential and Capacitance',
    'Physics Class 12 — Current Electricity',
    'Physics Class 12 — Moving Charges and Magnetism',
    'Physics Class 12 — Magnetism and Matter',
    'Physics Class 12 — Electromagnetic Induction',
    'Physics Class 12 — Alternating Current',
    'Physics Class 12 — Electromagnetic Waves',
    'Physics Class 12 — Ray Optics and Optical Instruments',
    'Physics Class 12 — Wave Optics',
    'Physics Class 12 — Dual Nature of Radiation and Matter',
    'Physics Class 12 — Atoms',
    'Physics Class 12 — Nuclei',
    'Physics Class 12 — Semiconductor Electronics',
    'Chemistry Class 11 — Some Basic Concepts of Chemistry',
    'Chemistry Class 11 — Structure of Atom',
    'Chemistry Class 11 — Classification of Elements and Periodicity in Properties',
    'Chemistry Class 11 — Chemical Bonding and Molecular Structure',
    'Chemistry Class 11 — Thermodynamics',
    'Chemistry Class 11 — Equilibrium',
    'Chemistry Class 11 — Redox Reactions',
    'Chemistry Class 11 — Organic Chemistry — Some Basic Principles and Techniques',
    'Chemistry Class 11 — Hydrocarbons',
    'Chemistry Class 12 — Solutions',
    'Chemistry Class 12 — Electrochemistry',
    'Chemistry Class 12 — Chemical Kinetics',
    'Chemistry Class 12 — The p-Block Elements',
    'Chemistry Class 12 — The d- and f-Block Elements',
    'Chemistry Class 12 — Coordination Compounds',
    'Chemistry Class 12 — Haloalkanes and Haloarenes',
    'Chemistry Class 12 — Alcohols, Phenols and Ethers',
    'Chemistry Class 12 — Aldehydes, Ketones and Carboxylic Acids',
    'Chemistry Class 12 — Amines',
    'Chemistry Class 12 — Biomolecules',
  ],
  'NDA/NA Guide (Arihant)': [
    'Mathematics — Algebra',
    'Mathematics — Matrices and Determinants',
    'Mathematics — Trigonometry',
    'Mathematics — Analytical Geometry',
    'Mathematics — Differential Calculus',
    'Mathematics — Integral Calculus and Differential Equations',
    'Mathematics — Vector Algebra',
    'Mathematics — Statistics and Probability',
    'English — Grammar and Usage',
    'English — Vocabulary',
    'English — Comprehension',
    'English — Spotting Errors',
    'General Knowledge — Physics',
    'General Knowledge — Chemistry',
    'General Knowledge — Biology',
    'General Knowledge — History',
    'General Knowledge — Geography',
    'General Knowledge — Indian Polity',
    'General Knowledge — Current Affairs',
  ],
  'CUET Guide (Arihant)': [
    'Language — English / Hindi (Reading Comprehension, Vocabulary, Grammar)',
    'Domain — Accountancy',
    'Domain — Biology',
    'Domain — Business Studies',
    'Domain — Chemistry',
    'Domain — Economics',
    'Domain — Geography',
    'Domain — History',
    'Domain — Mathematics',
    'Domain — Physics',
    'Domain — Political Science',
    'Domain — Psychology',
    'Domain — Sociology',
    'Domain — Computer Science / Informatics Practices',
    'Domain — Legal Studies',
    'Domain — Environmental Studies',
    'General Test — General Knowledge',
    'General Test — Current Affairs',
    'General Test — General Mental Ability',
    'General Test — Numerical Ability',
    'General Test — Quantitative Reasoning',
    'General Test — Logical and Analytical Reasoning',
  ],
  'UGC NET Paper 1 (Trueman\'s)': [
    'Teaching Aptitude',
    'Research Aptitude',
    'Comprehension',
    'Communication',
    'Mathematical Reasoning and Aptitude',
    'Logical Reasoning',
    'Data Interpretation',
    'Information and Communication Technology (ICT)',
    'People, Development and Environment',
    'Higher Education System',
  ],
  'UGC NET Subject Guide — Paper 2 (Arihant)': [
    'Paper 2 — Units as per Chosen Subject Syllabus',
    'Paper 2 — Previous Year Questions (Subject-wise)',
  ],
  'GATE Previous Year Papers (Made Easy / IES Master)': [
    'GATE CS — Computer Science and Information Technology PYQ Sets',
    'GATE ME — Mechanical Engineering PYQ Sets',
    'GATE EE — Electrical Engineering PYQ Sets',
    'GATE EC — Electronics and Communication Engineering PYQ Sets',
    'GATE CE — Civil Engineering PYQ Sets',
    'GATE IN — Instrumentation Engineering PYQ Sets',
    'GATE CH — Chemical Engineering PYQ Sets',
    'GATE PI — Production and Industrial Engineering PYQ Sets',
    'GATE BT — Biotechnology PYQ Sets',
    'GATE DA — Data Science and Artificial Intelligence PYQ Sets',
  ],
  'GATE — Standard Subject Textbooks (As per Branch)': [
    'CS — Data Structures and Algorithms',
    'CS — Operating Systems',
    'CS — Database Management Systems',
    'CS — Computer Networks',
    'CS — Theory of Computation',
    'CS — Compiler Design',
    'CS — Computer Organization and Architecture',
    'CS — Discrete Mathematics',
    'ME — Engineering Mechanics',
    'ME — Strength of Materials',
    'ME — Thermodynamics',
    'ME — Fluid Mechanics',
    'ME — Heat Transfer',
    'ME — Theory of Machines',
    'ME — Machine Design',
    'ME — Manufacturing Engineering',
    'EE — Electric Circuits',
    'EE — Electrical Machines',
    'EE — Power Systems',
    'EE — Control Systems',
    'EE — Signals and Systems',
    'EE — Analog and Digital Electronics',
    'EE — Power Electronics',
    'EC — Electronic Devices',
    'EC — Analog Circuits',
    'EC — Digital Circuits',
    'EC — Signals and Systems',
    'EC — Control Systems',
    'EC — Communications',
    'EC — Electromagnetics',
    'CE — Engineering Mechanics',
    'CE — Strength of Materials',
    'CE — Structural Analysis',
    'CE — Concrete Structures',
    'CE — Steel Structures',
    'CE — Geotechnical Engineering',
    'CE — Fluid Mechanics and Hydraulics',
    'CE — Transportation Engineering',
    'CE — Environmental Engineering',
    'CE — Surveying',
  ],
  'Bihar Board Model Papers / Previous Year Papers — BSEB Class 10 & 12 (BSEB)': [
    'Class 10 — Hindi Model / Previous Year Papers',
    'Class 10 — English Model / Previous Year Papers',
    'Class 10 — Mathematics Model / Previous Year Papers',
    'Class 10 — Science Model / Previous Year Papers',
    'Class 10 — Social Science Model / Previous Year Papers',
    'Class 10 — Sanskrit Model / Previous Year Papers',
    'Class 12 Science — Physics Model / Previous Year Papers',
    'Class 12 Science — Chemistry Model / Previous Year Papers',
    'Class 12 Science — Mathematics Model / Previous Year Papers',
    'Class 12 Science — Biology Model / Previous Year Papers',
    'Class 12 Commerce — Accountancy Model / Previous Year Papers',
    'Class 12 Commerce — Business Studies Model / Previous Year Papers',
    'Class 12 Commerce — Economics Model / Previous Year Papers',
    'Class 12 Arts — History Model / Previous Year Papers',
    'Class 12 Arts — Geography Model / Previous Year Papers',
    'Class 12 Arts — Political Science Model / Previous Year Papers',
    'Class 12 Arts — Sociology Model / Previous Year Papers',
    'Class 12 Arts — Psychology Model / Previous Year Papers',
    'Class 12 — Hindi Model / Previous Year Papers',
    'Class 12 — English Model / Previous Year Papers',
  ],
};
// ---------------- Store ----------------

class Store extends ChangeNotifier {
  List<Income> incomes = [];
  List<Expense> expenses = [];
  List<Loan> loans = [];
  List<Salary> salaries = [];
  List<Todo> todos = [];
  List<Playlist> playlists = [];
  List<StudyLog> studyLogs = [];
  List<Book> books = [];
  List<ExamPlan> exams = [];
  List<MyExam> myExams = [];
  List<OwnSubject> ownSubjects = [];
  Map<String, double> budgets = {};
  double savingsTarget = 0;
  double savingsSaved = 0;
  bool fingerprintOn = true;
  bool notificationsOn = false;
  bool dataSyncOn = false;
  bool budgetReminderOn = false;
  bool studyReminderOn = false;
  bool seededExams = false;
  String themeModeStr = 'system';

  static const String dataKey = 'data_v4';

  ThemeMode get themeMode {
    if (themeModeStr == 'dark') return ThemeMode.dark;
    if (themeModeStr == 'light') return ThemeMode.light;
    return ThemeMode.system;
  }

  static String todayStr() {
    final d = DateTime.now();
    return '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  static String newId() => DateTime.now().microsecondsSinceEpoch.toString();

  void seedExamsAndBooks() {
    books = [];
    final nameToId = <String, String>{};
    int i = 0;
    for (final entry in kBookChapters.entries) {
      final id = 'book_$i';
      i++;
      nameToId[entry.key] = id;
      books.add(Book(id: id, name: entry.key, chapters: entry.value.map((c) => Chapter(name: c)).toList()));
    }
    exams = [];
    int j = 0;
    for (final entry in kExamBooks.entries) {
      final ids = <String>[];
      for (final bn in entry.value) {
        final id = nameToId[bn];
        if (id != null) ids.add(id);
      }
      exams.add(ExamPlan(id: 'exam_$j', name: entry.key, bookIds: ids));
      j++;
    }
    seededExams = true;
  }

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(dataKey);
    if (raw == null) {
      seedExamsAndBooks();
      await save();
      return;
    }
    final j = jsonDecode(raw) as Map<String, dynamic>;
    incomes = ((j['incomes'] as List?) ?? []).map((e) => Income.fromJson(e)).toList();
    expenses = ((j['expenses'] as List?) ?? []).map((e) => Expense.fromJson(e)).toList();
    loans = ((j['loans'] as List?) ?? []).map((e) => Loan.fromJson(e)).toList();
    salaries = ((j['salaries'] as List?) ?? []).map((e) => Salary.fromJson(e)).toList();
    todos = ((j['todos'] as List?) ?? []).map((e) => Todo.fromJson(e)).toList();
    playlists = ((j['playlists'] as List?) ?? []).map((e) => Playlist.fromJson(e)).toList();
    studyLogs = ((j['studyLogs'] as List?) ?? []).map((e) => StudyLog.fromJson(e)).toList();
    books = ((j['books'] as List?) ?? []).map((e) => Book.fromJson(e)).toList();
    exams = ((j['exams'] as List?) ?? []).map((e) => ExamPlan.fromJson(e)).toList();
    myExams = ((j['myExams'] as List?) ?? []).map((e) => MyExam.fromJson(e)).toList();
    ownSubjects = ((j['ownSubjects'] as List?) ?? []).map((e) => OwnSubject.fromJson(e)).toList();
    budgets = Map<String, dynamic>.from(j['budgets'] ?? {}).map((k, v) => MapEntry(k, (v as num).toDouble()));
    savingsTarget = (j['savingsTarget'] as num?)?.toDouble() ?? 0;
    savingsSaved = (j['savingsSaved'] as num?)?.toDouble() ?? 0;
    fingerprintOn = j['fingerprintOn'] ?? true;
    notificationsOn = j['notificationsOn'] ?? false;
    dataSyncOn = j['dataSyncOn'] ?? false;
    budgetReminderOn = j['budgetReminderOn'] ?? false;
    studyReminderOn = j['studyReminderOn'] ?? false;
    seededExams = j['seededExams'] ?? false;
    themeModeStr = j['themeModeStr'] ?? 'system';
    if (!seededExams && books.isEmpty && exams.isEmpty) {
      seedExamsAndBooks();
    }
    notifyListeners();
  }

  Map<String, dynamic> _dataMap() {
    return {
      'incomes': incomes.map((e) => e.toJson()).toList(),
      'expenses': expenses.map((e) => e.toJson()).toList(),
      'loans': loans.map((e) => e.toJson()).toList(),
      'salaries': salaries.map((e) => e.toJson()).toList(),
      'todos': todos.map((e) => e.toJson()).toList(),
      'playlists': playlists.map((e) => e.toJson()).toList(),
      'studyLogs': studyLogs.map((e) => e.toJson()).toList(),
      'books': books.map((e) => e.toJson()).toList(),
      'exams': exams.map((e) => e.toJson()).toList(),
      'myExams': myExams.map((e) => e.toJson()).toList(),
      'ownSubjects': ownSubjects.map((e) => e.toJson()).toList(),
      'budgets': budgets,
      'savingsTarget': savingsTarget,
      'savingsSaved': savingsSaved,
      'fingerprintOn': fingerprintOn,
      'notificationsOn': notificationsOn,
      'dataSyncOn': dataSyncOn,
      'budgetReminderOn': budgetReminderOn,
      'studyReminderOn': studyReminderOn,
      'seededExams': seededExams,
      'themeModeStr': themeModeStr,
    };
  }

  String exportJson() => const JsonEncoder.withIndent('  ').convert(_dataMap());

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(dataKey, jsonEncode(_dataMap()));
    notifyListeners();
  }

  // ---- Money: salary cycle ----
  Salary? get currentSalary {
    if (salaries.isEmpty) return null;
    final sorted = [...salaries]..sort((a, b) => b.date.compareTo(a.date));
    return sorted.first;
  }

  String get cycleStart {
    final s = currentSalary;
    if (s != null) return s.date;
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-01';
  }

  double get cycleIncome => incomes.where((i) => i.date.compareTo(cycleStart) >= 0).fold(0.0, (s, i) => s + i.amount);
  double get cycleExpense => expenses.where((e) => e.date.compareTo(cycleStart) >= 0).fold(0.0, (s, e) => s + e.amount);
  double get cycleBalance => (currentSalary?.amount ?? 0) + cycleIncome - cycleExpense;
  double get totalLoanRemaining => loans.fold(0.0, (s, l) => s + l.remaining);
  double get monthlyEmi => loans.fold(0.0, (s, l) => s + l.monthly);

  DateTime get nextSalaryDate {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final cs = currentSalary;
    if (cs != null) {
      final sd = DateTime.tryParse(cs.date);
      if (sd != null && sd.year == now.year && sd.month == now.month) {
        return DateTime(now.year, now.month + 1, 20);
      }
    }
    if (today.day < 20) return DateTime(now.year, now.month, 20);
    if (today.day <= 25) return today;
    return DateTime(now.year, now.month + 1, 20);
  }

  int get daysToSalary {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return nextSalaryDate.difference(today).inDays;
  }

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

  // ---- Study ----
  Book? bookById(String id) {
    for (final b in books) {
      if (b.id == id) return b;
    }
    return null;
  }

  double _progressOf(List<String> bookIds) {
    int total = 0;
    int done = 0;
    for (final id in bookIds) {
      final b = bookById(id);
      if (b != null) {
        total += b.chapters.length;
        done += b.doneCount;
      }
    }
    if (total == 0) return 0;
    return done / total;
  }

  int _totalOf(List<String> bookIds) {
    int total = 0;
    for (final id in bookIds) {
      final b = bookById(id);
      if (b != null) total += b.chapters.length;
    }
    return total;
  }

  int _doneOf(List<String> bookIds) {
    int done = 0;
    for (final id in bookIds) {
      final b = bookById(id);
      if (b != null) done += b.doneCount;
    }
    return done;
  }

  double examProgress(ExamPlan exam) => _progressOf(exam.bookIds);
  int examTotalChapters(ExamPlan exam) => _totalOf(exam.bookIds);
  int examDoneChapters(ExamPlan exam) => _doneOf(exam.bookIds);
  double myExamProgress(MyExam exam) => _progressOf(exam.bookIds);
  int myExamTotalChapters(MyExam exam) => _totalOf(exam.bookIds);
  int myExamDoneChapters(MyExam exam) => _doneOf(exam.bookIds);

  MyExam? get targetMyExam {
    for (final e in myExams) {
      if (e.isTarget) return e;
    }
    if (myExams.isEmpty) return null;
    final upcoming = myExams.where((e) => daysLeft(e.date) >= 0).toList()..sort((a, b) => a.date.compareTo(b.date));
    return upcoming.isEmpty ? myExams.first : upcoming.first;
  }

  List<String> matchSyllabusBookIds(String examName) {
    final q = examName.trim().toLowerCase();
    if (q.isEmpty) return [];
    for (final e in exams) {
      final n = e.name.toLowerCase();
      if (n.contains(q) || q.contains(n)) return List<String>.from(e.bookIds);
    }
    final words = q.split(RegExp(r'[^a-z0-9]+')).where((w) => w.length >= 3).toList();
    for (final e in exams) {
      final n = e.name.toLowerCase();
      for (final w in words) {
        if (n.contains(w)) return List<String>.from(e.bookIds);
      }
    }
    return [];
  }

  List<String> get subjectOptions {
    final set = <String>{};
    for (final b in books) {
      set.add(b.name);
    }
    for (final s in ownSubjects) {
      set.add(s.name);
    }
    final list = set.toList()..sort();
    return list;
  }

  int studySecondsOn(String date) => studyLogs.where((l) => l.date == date).fold(0, (s, l) => s + l.seconds);

  Map<String, int> studySecondsBySubjectOn(String date) {
    final map = <String, int>{};
    for (final l in studyLogs.where((l) => l.date == date)) {
      map[l.subject] = (map[l.subject] ?? 0) + l.seconds;
    }
    return map;
  }

  Map<String, int> get studySecondsBySubjectAll {
    final map = <String, int>{};
    for (final l in studyLogs) {
      map[l.subject] = (map[l.subject] ?? 0) + l.seconds;
    }
    return map;
  }
}

// ---------------- Helpers ----------------

String fmtMoney(double v) {
  final neg = v < 0;
  final n = v.abs().round().toString();
  String out;
  if (n.length <= 3) {
    out = n;
  } else {
    final last3 = n.substring(n.length - 3);
    var rest = n.substring(0, n.length - 3);
    final parts = <String>[];
    while (rest.length > 2) {
      parts.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) parts.insert(0, rest);
    out = parts.join(',') + ',' + last3;
  }
  return (neg ? '-' : '') + '₹' + out;
}

String fmtDate(String iso) {
  final d = DateTime.tryParse(iso);
  if (d == null) return iso;
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${d.day} ${months[d.month - 1]} ${d.year}';
}

String dateToStr(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

int daysLeft(String iso) {
  final d = DateTime.tryParse(iso);
  if (d == null) return 0;
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final target = DateTime(d.year, d.month, d.day);
  return target.difference(today).inDays;
}

String fmtHMS(int totalSeconds) {
  final s = totalSeconds < 0 ? 0 : totalSeconds;
  final h = s ~/ 3600;
  final m = (s % 3600) ~/ 60;
  final sec = s % 60;
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(h)}:${two(m)}:${two(sec)}';
}

String fmtDurationShort(int totalSeconds) {
  final s = totalSeconds < 0 ? 0 : totalSeconds;
  final h = s ~/ 3600;
  final m = (s % 3600) ~/ 60;
  final sec = s % 60;
  if (h > 0) return '${h}h ${m}m ${sec}s';
  if (m > 0) return '${m}m ${sec}s';
  return '${sec}s';
}

IconData categoryIcon(String cat) {
  final c = cat.toLowerCase();
  if (c.contains('food') || c.contains('grocery') || c.contains('eat') || c.contains('restaurant')) return Icons.shopping_cart_outlined;
  if (c.contains('coffee') || c.contains('tea')) return Icons.coffee_outlined;
  if (c.contains('transport') || c.contains('travel') || c.contains('fuel') || c.contains('petrol') || c.contains('cab') || c.contains('uber')) return Icons.directions_car_outlined;
  if (c.contains('bill') || c.contains('electric') || c.contains('recharge') || c.contains('mobile')) return Icons.bolt_outlined;
  if (c.contains('shop') || c.contains('cloth')) return Icons.shopping_bag_outlined;
  if (c.contains('health') || c.contains('medic')) return Icons.medical_services_outlined;
  if (c.contains('rent') || c.contains('home')) return Icons.home_outlined;
  if (c.contains('study') || c.contains('book') || c.contains('course')) return Icons.menu_book_outlined;
  if (c.contains('emi') || c.contains('loan')) return Icons.credit_card_outlined;
  if (c.contains('salary')) return Icons.work_outline;
  return Icons.receipt_long_outlined;
}

String? youtubeVideoId(String url) {
  var u = url.trim();
  if (!u.startsWith('http')) u = 'https://' + u;
  final uri = Uri.tryParse(u);
  if (uri == null) return null;
  final v = uri.queryParameters['v'];
  if (v != null && v.isNotEmpty) return v;
  if (uri.host.contains('youtu.be') && uri.pathSegments.isNotEmpty) return uri.pathSegments.first;
  final idx = uri.pathSegments.indexOf('shorts');
  if (idx >= 0 && idx + 1 < uri.pathSegments.length) return uri.pathSegments[idx + 1];
  final eidx = uri.pathSegments.indexOf('embed');
  if (eidx >= 0 && eidx + 1 < uri.pathSegments.length) return uri.pathSegments[eidx + 1];
  final lidx = uri.pathSegments.indexOf('live');
  if (lidx >= 0 && lidx + 1 < uri.pathSegments.length) return uri.pathSegments[lidx + 1];
  return null;
}

Future<void> openLink(String url) async {
  var u = url.trim();
  if (u.isEmpty) return;
  if (!u.startsWith('http://') && !u.startsWith('https://')) u = 'https://' + u;
  final uri = Uri.parse(u);
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}

Future<bool> confirmDelete(BuildContext context, String what) async {
  final res = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: pal.surface,
      title: Text('Delete?', style: TextStyle(color: pal.text)),
      content: Text('Delete $what? This cannot be undone.', style: TextStyle(color: pal.muted)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Cancel', style: TextStyle(color: pal.muted))),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: pal.red, foregroundColor: Colors.white),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  return res == true;
}

Future<String?> pickDateStr(BuildContext context, String initial) async {
  final init = DateTime.tryParse(initial) ?? DateTime.now();
  final picked = await showDatePicker(
    context: context,
    initialDate: init,
    firstDate: DateTime(2020),
    lastDate: DateTime(2035),
    builder: (ctx, child) => Theme(
      data: (pal.dark ? ThemeData.dark() : ThemeData.light()).copyWith(colorScheme: pal.dark ? ColorScheme.dark(primary: pal.accent, surface: pal.surface, onSurface: pal.text) : ColorScheme.light(primary: pal.accent, surface: pal.surface, onSurface: pal.text)),
      child: child!,
    ),
  );
  if (picked == null) return null;
  return dateToStr(picked);
}

Widget sectionTitle(String text) {
  return Padding(
    padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
    child: Text(text, style: TextStyle(color: pal.text, fontSize: 16, fontWeight: FontWeight.bold)),
  );
}

Widget progressBar(double value, {double height = 8}) {
  final v = value.clamp(0.0, 1.0);
  return ClipRRect(
    borderRadius: BorderRadius.circular(99),
    child: LinearProgressIndicator(value: v, minHeight: height, backgroundColor: pal.surface2, color: pal.accent),
  );
}

Widget ringProgress(double value, String center, {double size = 84}) {
  final v = value.clamp(0.0, 1.0);
  return SizedBox(
    width: size,
    height: size,
    child: Stack(
      alignment: Alignment.center,
      children: [
        SizedBox(
          width: size,
          height: size,
          child: CircularProgressIndicator(value: v, strokeWidth: 6, backgroundColor: pal.surface2, color: pal.accent),
        ),
        Text(center, style: TextStyle(color: pal.text, fontSize: size * 0.22, fontWeight: FontWeight.bold)),
      ],
    ),
  );
}

Widget editDeleteButtons(BuildContext context, VoidCallback onEdit, VoidCallback onDelete) {
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      IconButton(icon: Icon(Icons.edit_outlined, size: 18, color: pal.muted), onPressed: onEdit, visualDensity: VisualDensity.compact),
      IconButton(icon: Icon(Icons.delete_outline, size: 18, color: pal.muted), onPressed: onDelete, visualDensity: VisualDensity.compact),
    ],
  );
}

// ---------------- App logo (book + rupee) ----------------

class AppLogo extends StatelessWidget {
  final double size;
  const AppLogo({super.key, this.size = 36});
  @override
  Widget build(BuildContext context) {
    final r = size * 0.28;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(r),
        boxShadow: [BoxShadow(color: pal.accent.withValues(alpha: 0.35), blurRadius: size * 0.25, offset: Offset(0, size * 0.06))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(r),
        child: Image.asset(
          'assets/icon.png',
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => Container(
            width: size,
            height: size,
            decoration: BoxDecoration(gradient: brandGradient()),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(Icons.menu_book, color: Colors.white, size: size * 0.58),
                Positioned(
                  right: size * 0.08,
                  bottom: size * 0.08,
                  child: Container(
                    width: size * 0.34,
                    height: size * 0.34,
                    decoration: BoxDecoration(color: pal.dark ? const Color(0xFF0C1B3A) : Colors.white, shape: BoxShape.circle),
                    alignment: Alignment.center,
                    child: Text('₹', style: TextStyle(color: pal.accent, fontSize: size * 0.22, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------- Live countdown ----------------

class CountdownParts {
  final int months;
  final int days;
  final int hours;
  final int mins;
  final int secs;
  final bool passed;
  final bool today;
  const CountdownParts({required this.months, required this.days, required this.hours, required this.mins, required this.secs, required this.passed, required this.today});
}

CountdownParts countdownTo(String iso) {
  final d = DateTime.tryParse(iso);
  if (d == null) return const CountdownParts(months: 0, days: 0, hours: 0, mins: 0, secs: 0, passed: true, today: false);
  final target = DateTime(d.year, d.month, d.day);
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  if (target.isBefore(today)) return const CountdownParts(months: 0, days: 0, hours: 0, mins: 0, secs: 0, passed: true, today: false);
  if (target == today) return const CountdownParts(months: 0, days: 0, hours: 0, mins: 0, secs: 0, passed: false, today: true);
  var months = (target.year - now.year) * 12 + (target.month - now.month);
  var anchor = DateTime(now.year, now.month + months, now.day, now.hour, now.minute, now.second);
  if (anchor.isAfter(target)) {
    months--;
    anchor = DateTime(now.year, now.month + months, now.day, now.hour, now.minute, now.second);
  }
  final rem = target.difference(anchor);
  return CountdownParts(months: months, days: rem.inDays, hours: rem.inHours % 24, mins: rem.inMinutes % 60, secs: rem.inSeconds % 60, passed: false, today: false);
}

class LiveCountdown extends StatefulWidget {
  final String dateStr;
  final bool big;
  const LiveCountdown({super.key, required this.dateStr, this.big = false});
  @override
  State<LiveCountdown> createState() => _LiveCountdownState();
}

class _LiveCountdownState extends State<LiveCountdown> {
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _two(int v) => v.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    final c = countdownTo(widget.dateStr);
    if (c.passed) {
      return Text('Exam date passed', style: TextStyle(color: pal.muted, fontSize: widget.big ? 15 : 12, fontWeight: FontWeight.w600));
    }
    if (c.today) {
      return Text('Exam is today. All the best!', style: TextStyle(color: pal.accent, fontSize: widget.big ? 16 : 13, fontWeight: FontWeight.bold));
    }
    final main = c.months > 0 ? '${c.months} Months ${c.days} Days' : '${c.days} Days';
    final clock = '${_two(c.hours)}:${_two(c.mins)}:${_two(c.secs)}';
    if (widget.big) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(main, style: TextStyle(color: pal.text, fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text('$clock left', style: TextStyle(color: pal.accent, fontSize: 15, fontWeight: FontWeight.w600)),
        ],
      );
    }
    return Text('$main • $clock left', style: TextStyle(color: pal.accent, fontSize: 12, fontWeight: FontWeight.w600));
  }
}

// ---------------- Bubbles animation ----------------

class _BubbleSpec {
  final double x;
  final double r;
  final double speed;
  final double phase;
  final double alpha;
  const _BubbleSpec(this.x, this.r, this.speed, this.phase, this.alpha);
}

const List<_BubbleSpec> _bubbleSpecs = [
  _BubbleSpec(0.08, 12, 0.55, 0.10, 0.34),
  _BubbleSpec(0.18, 7, 0.80, 0.55, 0.44),
  _BubbleSpec(0.27, 16, 0.45, 0.30, 0.26),
  _BubbleSpec(0.36, 8, 0.90, 0.75, 0.46),
  _BubbleSpec(0.45, 13, 0.60, 0.05, 0.32),
  _BubbleSpec(0.54, 6, 1.00, 0.40, 0.48),
  _BubbleSpec(0.62, 15, 0.50, 0.85, 0.28),
  _BubbleSpec(0.71, 9, 0.75, 0.20, 0.40),
  _BubbleSpec(0.79, 7, 0.95, 0.65, 0.46),
  _BubbleSpec(0.87, 14, 0.58, 0.45, 0.30),
  _BubbleSpec(0.93, 8, 0.85, 0.90, 0.42),
  _BubbleSpec(0.13, 6, 1.05, 0.35, 0.50),
  _BubbleSpec(0.50, 10, 0.68, 0.60, 0.36),
  _BubbleSpec(0.68, 6, 1.10, 0.15, 0.52),
];

class BubblePainter extends CustomPainter {
  final double t;
  final Color color;
  BubblePainter({required this.t, required this.color});
  @override
  void paint(Canvas canvas, Size size) {
    for (final b in _bubbleSpecs) {
      final frac = (t * b.speed + b.phase) % 1.0;
      final y = size.height * (1.0 - frac) + b.r;
      final x = size.width * b.x + math.sin((frac * 6.28) + b.phase * 10) * 6;
      final fade = frac < 0.15 ? frac / 0.15 : (frac > 0.85 ? (1 - frac) / 0.15 : 1.0);
      final center = Offset(x, y);
      // Soft glow behind the bubble
      final glow = Paint()
        ..color = color.withValues(alpha: (b.alpha * 0.35 * fade).clamp(0.0, 1.0))
        ..style = PaintingStyle.fill;
      canvas.drawCircle(center, b.r * 1.9, glow);
      // Bubble body
      final paint = Paint()
        ..color = color.withValues(alpha: (b.alpha * fade).clamp(0.0, 1.0))
        ..style = PaintingStyle.fill;
      canvas.drawCircle(center, b.r, paint);
      // Bubble rim
      final stroke = Paint()
        ..color = color.withValues(alpha: (b.alpha * 1.6 * fade).clamp(0.0, 1.0))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2;
      canvas.drawCircle(center, b.r, stroke);
      // Small white highlight so the bubble reads clearly
      final highlight = Paint()
        ..color = Colors.white.withValues(alpha: (b.alpha * 0.9 * fade).clamp(0.0, 1.0))
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(x - b.r * 0.35, y - b.r * 0.35), b.r * 0.28, highlight);
    }
  }

  @override
  bool shouldRepaint(BubblePainter old) => old.t != t || old.color != color;
}

class BubbleField extends StatefulWidget {
  final bool running;
  const BubbleField({super.key, required this.running});
  @override
  State<BubbleField> createState() => _BubbleFieldState();
}

class _BubbleFieldState extends State<BubbleField> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 8));
    if (widget.running) _ctrl.repeat();
  }

  @override
  void didUpdateWidget(BubbleField old) {
    super.didUpdateWidget(old);
    if (widget.running && !_ctrl.isAnimating) {
      _ctrl.repeat();
    } else if (!widget.running && _ctrl.isAnimating) {
      _ctrl.stop();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) => CustomPaint(painter: BubblePainter(t: _ctrl.value, color: pal.accent), size: Size.infinite),
    );
  }
}

// ---------------- App ----------------

class StudyMoneyApp extends StatefulWidget {
  const StudyMoneyApp({super.key});
  @override
  State<StudyMoneyApp> createState() => _StudyMoneyAppState();
}

class _StudyMoneyAppState extends State<StudyMoneyApp> with WidgetsBindingObserver {
  final Store store = Store();
  final GlobalKey<NavigatorState> _navKey = GlobalKey<NavigatorState>();
  int tab = 0;
  bool unlocked = false;
  bool splashDone = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    store.load();
    Future.delayed(const Duration(milliseconds: 1600), () {
      if (mounted) setState(() => splashDone = true);
      _authenticate();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() {
    if (mounted) setState(() {});
  }

  Future<void> _authenticate() async {
    if (!store.fingerprintOn) {
      if (mounted) setState(() => unlocked = true);
      return;
    }
    final auth = LocalAuthentication();
    try {
      final canCheck = await auth.canCheckBiometrics;
      final supported = await auth.isDeviceSupported();
      if (!canCheck && !supported) {
        if (mounted) setState(() => unlocked = true);
        return;
      }
      final ok = await auth.authenticate(
        localizedReason: 'Use fingerprint, face or PIN to open the app',
        options: AuthenticationOptions(biometricOnly: false, stickyAuth: true),
      );
      if (ok && mounted) setState(() => unlocked = true);
    } catch (_) {
      if (mounted) setState(() => unlocked = true);
    }
  }

  void _lockNow() {
    if (!store.fingerprintOn) return;
    setState(() => unlocked = false);
    _authenticate();
  }

  ThemeData _themeFor(Pal p) {
    final scheme = p.dark
        ? ColorScheme.dark(primary: p.accent, secondary: p.accent2, surface: p.surface, onSurface: p.text, onPrimary: p.onAccent, error: p.red)
        : ColorScheme.light(primary: p.accent, secondary: p.accent2, surface: p.surface, onSurface: p.text, onPrimary: p.onAccent, error: p.red);
    final base = p.dark ? ThemeData.dark() : ThemeData.light();
    return base.copyWith(
      scaffoldBackgroundColor: Colors.transparent,
      colorScheme: scheme,
      appBarTheme: AppBarTheme(backgroundColor: Colors.transparent, foregroundColor: p.text, elevation: 0, scrolledUnderElevation: 0, centerTitle: false),
      cardTheme: CardThemeData(
        color: p.surface.withValues(alpha: p.dark ? 0.58 : 0.78),
        elevation: 0,
        shadowColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24), side: BorderSide(color: p.border.withValues(alpha: 0.55))),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surface2.withValues(alpha: 0.85),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: p.border.withValues(alpha: 0.45))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: p.accent, width: 1.6)),
        labelStyle: TextStyle(color: p.muted),
        hintStyle: TextStyle(color: p.muted.withValues(alpha: 0.8)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.accent,
          foregroundColor: p.onAccent,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: p.accent,
          foregroundColor: p.onAccent,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.accent,
          side: BorderSide(color: p.accent.withValues(alpha: 0.7)),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: p.accent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26), side: BorderSide(color: p.border.withValues(alpha: 0.5))),
        titleTextStyle: TextStyle(color: p.text, fontSize: 18, fontWeight: FontWeight.bold),
        contentTextStyle: TextStyle(color: p.text, fontSize: 14),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        elevation: 0,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.dark ? const Color(0xFF12305E) : const Color(0xFF0A2A5E),
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),
        actionTextColor: p.accent,
        elevation: 6,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: p.accent.withValues(alpha: 0.45))),
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.surface2,
        selectedColor: p.accent.withValues(alpha: 0.3),
        labelStyle: TextStyle(color: p.text, fontSize: 13),
        side: BorderSide(color: p.border.withValues(alpha: 0.5)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: p.muted,
        textColor: p.text,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: p.accent,
        foregroundColor: p.onAccent,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: p.accent,
        linearTrackColor: p.surface2,
        circularTrackColor: p.surface2,
        linearMinHeight: 8,
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? p.accent : p.surface2),
        checkColor: WidgetStateProperty.all(p.onAccent),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        side: BorderSide(color: p.border),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? p.accent : p.muted),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? Colors.white : p.muted),
        trackColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? p.accent : p.surface2),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: p.surface,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: p.border.withValues(alpha: 0.5))),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: p.surface,
        headerBackgroundColor: p.accent2,
        headerForegroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        todayForegroundColor: WidgetStateProperty.all(p.accent),
        dayForegroundColor: WidgetStateProperty.all(p.text),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: p.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        dialBackgroundColor: p.surface2,
        hourMinuteTextColor: p.text,
        dayPeriodTextColor: p.text,
      ),
      dividerColor: p.border.withValues(alpha: 0.6),
    );
  }

  Widget _drawerItem(BuildContext context, IconData icon, String label, int index) {
    final selected = tab == index;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      child: Container(
        decoration: BoxDecoration(
          gradient: selected ? brandGradient() : null,
          color: selected ? null : Colors.transparent,
          borderRadius: BorderRadius.circular(99),
          boxShadow: selected ? [BoxShadow(color: pal.accent2.withValues(alpha: 0.5), blurRadius: 16, offset: const Offset(0, 4))] : null,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(99),
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            leading: Icon(icon, color: selected ? Colors.white : pal.muted),
            title: Text(label, style: TextStyle(color: selected ? Colors.white : pal.text, fontWeight: selected ? FontWeight.bold : FontWeight.normal)),
            onTap: () {
              setState(() => tab = index);
              Navigator.pop(context);
            },
          ),
        ),
      ),
    );
  }

  Widget _bottomBar() {
    final items = <(IconData, String)>[
      (Icons.calendar_month_outlined, 'Today'),
      (Icons.school_outlined, 'Exams'),
      (Icons.menu_book_outlined, 'Study'),
      (Icons.bar_chart_outlined, 'Study Log'),
      (Icons.account_balance_wallet_outlined, 'Money'),
      (Icons.receipt_long_outlined, 'Transactions'),
    ];
    return ClipRect(
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          decoration: BoxDecoration(color: pal.surface.withValues(alpha: 0.72), border: Border(top: BorderSide(color: pal.border.withValues(alpha: 0.6)))),
          child: SafeArea(
            top: false,
            child: Row(
              children: [
                for (int i = 0; i < items.length; i++)
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => tab = i),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 4),
                              decoration: BoxDecoration(
                                gradient: tab == i ? brandGradient() : null,
                                color: tab == i ? null : Colors.transparent,
                                borderRadius: BorderRadius.circular(99),
                                boxShadow: tab == i ? [BoxShadow(color: pal.accent2.withValues(alpha: 0.45), blurRadius: 10, offset: const Offset(0, 3))] : null,
                              ),
                              child: Icon(items[i].$1, size: 22, color: tab == i ? Colors.white : pal.muted),
                            ),
                            const SizedBox(height: 2),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(items[i].$2, maxLines: 1, style: TextStyle(color: tab == i ? pal.accent : pal.muted, fontSize: 10, fontWeight: tab == i ? FontWeight.bold : FontWeight.normal)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openSettings() {
    _navKey.currentState?.push(MaterialPageRoute(builder: (_) => SettingsPage(store: store)));
  }

  void _openTimer() {
    _navKey.currentState?.push(MaterialPageRoute(builder: (_) => StudyTimerPage(store: store)));
  }

  void _showAbout() {
    final ctx = _navKey.currentContext;
    if (ctx == null) return;
    showAboutDialog(
      context: ctx,
      applicationName: 'Study and Money Manager',
      applicationVersion: '1.2.2',
      applicationIcon: const AppLogo(size: 48),
      children: const [Text('Salary-cycle money tracking and exam study management in one app.')],
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final mode = store.themeMode;
        final platformDark = WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark;
        final useDark = mode == ThemeMode.dark || (mode == ThemeMode.system && platformDark);
        pal = useDark ? palDark : palLight;
        return MaterialApp(
          navigatorKey: _navKey,
          title: 'Study and Money Manager',
          debugShowCheckedModeBanner: false,
          theme: _themeFor(palLight),
          darkTheme: _themeFor(palDark),
          themeMode: mode,
          builder: (context, child) => GradientBackground(child: child ?? const SizedBox.shrink()),
          home: !splashDone
              ? const SplashScreen()
              : !unlocked
                  ? LockScreen(onUnlock: _authenticate)
                  : Builder(
                      builder: (innerContext) {
                        final pages = [
                          TodayPage(store: store, onOpenTimer: _openTimer),
                          ExamsPage(store: store),
                          StudyPage(store: store, onOpenTimer: _openTimer),
                          StudyLogPage(store: store),
                          MoneyPage(store: store),
                          TransactionsPage(store: store),
                        ];
                        return Scaffold(
                          appBar: AppBar(
                            title: Text('Study and Money Manager', style: TextStyle(fontWeight: FontWeight.bold, fontStyle: FontStyle.italic, fontSize: 17, color: pal.text)),
                            actions: [
                              const Padding(padding: EdgeInsets.only(right: 2), child: AppLogo(size: 34)),
                              PopupMenuButton<String>(
                                icon: Icon(Icons.more_vert, color: pal.text),
                                onSelected: (v) {
                                  if (v == 'settings') _openSettings();
                                  if (v == 'timer') _openTimer();
                                  if (v == 'lock') _lockNow();
                                  if (v == 'about') _showAbout();
                                },
                                itemBuilder: (ctx) => [
                                  PopupMenuItem<String>(
                                    enabled: false,
                                    child: Row(
                                      children: [
                                        const AppLogo(size: 36),
                                        const SizedBox(width: 10),
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text('Study and Money', style: TextStyle(color: pal.text, fontWeight: FontWeight.bold, fontSize: 14)),
                                            Text('Manager', style: TextStyle(color: pal.muted, fontSize: 12)),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  const PopupMenuDivider(),
                                  PopupMenuItem<String>(value: 'timer', child: Row(children: [Icon(Icons.timer_outlined, color: pal.accent, size: 20), const SizedBox(width: 10), Text('Study Timer', style: TextStyle(color: pal.text))])),
                                  PopupMenuItem<String>(value: 'settings', child: Row(children: [Icon(Icons.settings_outlined, color: pal.accent, size: 20), const SizedBox(width: 10), Text('Settings', style: TextStyle(color: pal.text))])),
                                  PopupMenuItem<String>(value: 'lock', child: Row(children: [Icon(Icons.lock_outline, color: pal.accent, size: 20), const SizedBox(width: 10), Text('Lock App Now', style: TextStyle(color: pal.text))])),
                                  PopupMenuItem<String>(value: 'about', child: Row(children: [Icon(Icons.info_outline, color: pal.accent, size: 20), const SizedBox(width: 10), Text('About', style: TextStyle(color: pal.text))])),
                                ],
                              ),
                            ],
                          ),
                          drawer: Drawer(
                            backgroundColor: Colors.transparent,
                            child: ClipRect(
                              child: BackdropFilter(
                                filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                                child: Container(
                                  color: pal.surface.withValues(alpha: 0.78),
                                  child: SafeArea(
                                    child: ListView(
                                      children: [
                                        Padding(
                                          padding: const EdgeInsets.all(20),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              const AppLogo(size: 64),
                                              const SizedBox(height: 12),
                                              Text('Study and Money Manager', style: TextStyle(color: pal.text, fontSize: 19, fontWeight: FontWeight.bold)),
                                              Text('Study smart. Spend wise.', style: TextStyle(color: pal.muted, fontSize: 13)),
                                            ],
                                          ),
                                        ),
                                        Divider(color: pal.border),
                                        _drawerItem(innerContext, Icons.today_outlined, 'Today', 0),
                                        _drawerItem(innerContext, Icons.school_outlined, 'My Exams', 1),
                                        _drawerItem(innerContext, Icons.menu_book_outlined, 'Study', 2),
                                        _drawerItem(innerContext, Icons.bar_chart_outlined, 'Study Log', 3),
                                        _drawerItem(innerContext, Icons.account_balance_wallet_outlined, 'Money', 4),
                                        _drawerItem(innerContext, Icons.receipt_long_outlined, 'Transactions', 5),
                                        Divider(color: pal.border),
                                        ListTile(
                                          leading: Icon(Icons.timer_outlined, color: pal.muted),
                                          title: Text('Study Timer', style: TextStyle(color: pal.text)),
                                          onTap: () {
                                            Navigator.pop(innerContext);
                                            WidgetsBinding.instance.addPostFrameCallback((_) => _openTimer());
                                          },
                                        ),
                                        ListTile(
                                          leading: Icon(Icons.settings_outlined, color: pal.muted),
                                          title: Text('Settings', style: TextStyle(color: pal.text)),
                                          onTap: () {
                                            Navigator.pop(innerContext);
                                            WidgetsBinding.instance.addPostFrameCallback((_) => _openSettings());
                                          },
                                        ),
                                        ListTile(
                                          leading: Icon(Icons.palette_outlined, color: pal.muted),
                                          title: Text('Appearance', style: TextStyle(color: pal.text)),
                                          onTap: () {
                                            Navigator.pop(innerContext);
                                            WidgetsBinding.instance.addPostFrameCallback((_) => _openSettings());
                                          },
                                        ),
                                        Divider(color: pal.border),
                                        SwitchListTile(
                                          title: Text('Fingerprint / PIN Lock', style: TextStyle(color: pal.text)),
                                          subtitle: Text('Ask fingerprint, face or PIN when app opens', style: TextStyle(color: pal.muted, fontSize: 12)),
                                          value: store.fingerprintOn,
                                          onChanged: (v) {
                                            store.fingerprintOn = v;
                                            store.save();
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          body: pages[tab],
                          bottomNavigationBar: _bottomBar(),
                        );
                      },
                    ),
        );
      },
    );
  }
}

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [pal.bg, pal.surface2], begin: Alignment.topCenter, end: Alignment.bottomCenter),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const AppLogo(size: 110),
              const SizedBox(height: 24),
              Text('Study and Money', style: TextStyle(color: pal.text, fontSize: 28, fontWeight: FontWeight.bold, fontStyle: FontStyle.italic)),
              Text('Manager', style: TextStyle(color: pal.accent, fontSize: 18, fontWeight: FontWeight.w600)),
              const SizedBox(height: 30),
              CircularProgressIndicator(color: pal.accent),
            ],
          ),
        ),
      ),
    );
  }
}

class LockScreen extends StatelessWidget {
  final VoidCallback onUnlock;
  const LockScreen({super.key, required this.onUnlock});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const AppLogo(size: 72),
            const SizedBox(height: 20),
            Icon(Icons.fingerprint, color: pal.accent, size: 48),
            const SizedBox(height: 16),
            Text('App Locked', style: TextStyle(color: pal.text, fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text('Use fingerprint, face or PIN to open', style: TextStyle(color: pal.muted)),
            const SizedBox(height: 28),
            FilledButton(onPressed: onUnlock, child: const Text('Unlock')),
          ],
        ),
      ),
    );
  }
}

// ---------------- Settings ----------------

class SettingsPage extends StatelessWidget {
  final Store store;
  const SettingsPage({super.key, required this.store});

  Widget _modeCard(String value, String label, IconData icon, List<Color> previewColors, Color iconColor) {
    final selected = store.themeModeStr == value;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () {
          store.themeModeStr = value;
          store.save();
        },
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            gradient: selected ? LinearGradient(colors: [pal.accent2.withValues(alpha: 0.35), pal.accent.withValues(alpha: 0.22)], begin: Alignment.topLeft, end: Alignment.bottomRight) : null,
            color: selected ? null : pal.surface2.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: selected ? pal.accent : pal.border, width: selected ? 2 : 1),
            boxShadow: selected ? [BoxShadow(color: pal.accent.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 4))] : null,
          ),
          child: Column(
            children: [
              Container(
                height: 54,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: previewColors, begin: Alignment.topLeft, end: Alignment.bottomRight),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(child: Icon(icon, color: iconColor, size: 24)),
              ),
              const SizedBox(height: 8),
              Text(label, textAlign: TextAlign.center, style: TextStyle(color: pal.text, fontSize: 12, fontWeight: selected ? FontWeight.bold : FontWeight.normal)),
              const SizedBox(height: 4),
              Icon(selected ? Icons.check_circle : Icons.circle_outlined, color: selected ? pal.accent : pal.muted, size: 18),
            ],
          ),
        ),
      ),
    );
  }

  void _showExportData(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: pal.surface,
        title: Text('Export Data', style: TextStyle(color: pal.text)),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: SelectableText(store.exportJson(), style: TextStyle(color: pal.muted, fontSize: 11)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: store.exportJson()));
              ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Data copied to clipboard.')));
            },
            child: const Text('Copy'),
          ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  void _showHelpSupport(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: pal.surface,
        title: Text('Help & Support', style: TextStyle(color: pal.text)),
        content: SingleChildScrollView(
          child: Text(
            'Study and Money Manager works fully offline. All your data stays only on your device and is never uploaded anywhere.\n\n'
            'If something is not working, close the app fully and open it again. Your saved data will still be there.\n\n'
            'Use Export Data in Settings to keep a copy of all your data as text.',
            style: TextStyle(color: pal.muted, fontSize: 13, height: 1.5),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  void _showPrivacyPolicy(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: pal.surface,
        title: Text('Account & Privacy', style: TextStyle(color: pal.text)),
        content: SingleChildScrollView(
          child: Text(
            'Study and Money Manager stores all your data (money entries, study logs, exams and settings) only on your own device. The app does not collect, upload or share your personal data with any server or third party.\n\n'
            'No account or sign-in is required. Uninstalling the app removes all locally stored data.\n\n'
            'If you enable Fingerprint / PIN Lock, authentication is handled by your device itself; the app never sees or stores your fingerprint or PIN.',
            style: TextStyle(color: pal.muted, fontSize: 13, height: 1.5),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  void _showAbout(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: pal.surface,
        title: Text('About This App', style: TextStyle(color: pal.text)),
        content: Text(
          'Study and Money Manager helps students track salary-cycle money and exam preparation in one place: expenses, loans, syllabus topics, study timer, study log and exam countdowns.\n\nVersion 1.2.2',
          style: TextStyle(color: pal.muted, fontSize: 13, height: 1.5),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(title: Text('Settings', style: TextStyle(color: pal.text, fontSize: 17))),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const AppLogo(size: 52),
                      const SizedBox(width: 14),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Study and Money Manager', style: TextStyle(color: pal.text, fontSize: 17, fontWeight: FontWeight.bold)),
                          Text('Version 1.2.2', style: TextStyle(color: pal.muted, fontSize: 12)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              sectionTitle('Appearance'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      _modeCard('system', 'System Default', Icons.phone_android_outlined, const [Color(0xFF0A2A5E), Color(0xFFF2F7FF)], Colors.white),
                      const SizedBox(width: 10),
                      _modeCard('dark', 'Dark Mode', Icons.dark_mode_outlined, const [Color(0xFF0A2A5E), Color(0xFF22D3EE)], Colors.white),
                      const SizedBox(width: 10),
                      _modeCard('light', 'Light Mode', Icons.light_mode_outlined, const [Color(0xFFDCEBFF), Color(0xFF7DD3FC)], const Color(0xFF0284C7)),
                    ],
                  ),
                ),
              ),
              sectionTitle('Security'),
              Card(
                child: SwitchListTile(
                  title: Text('Fingerprint / PIN Lock', style: TextStyle(color: pal.text)),
                  subtitle: Text('Ask fingerprint, face or PIN when app opens', style: TextStyle(color: pal.muted, fontSize: 12)),
                  value: store.fingerprintOn,
                  onChanged: (v) {
                    store.fingerprintOn = v;
                    store.save();
                  },
                ),
              ),
              sectionTitle('General'),
              Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      title: Text('Notifications', style: TextStyle(color: pal.text)),
                      subtitle: Text('Alerts for study timer and exam countdown', style: TextStyle(color: pal.muted, fontSize: 12)),
                      value: store.notificationsOn,
                      onChanged: (v) {
                        store.notificationsOn = v;
                        store.save();
                      },
                    ),
                    Divider(color: pal.border, height: 1),
                    SwitchListTile(
                      title: Text('Data Sync', style: TextStyle(color: pal.text)),
                      subtitle: Text('Backup so your data returns on reinstall', style: TextStyle(color: pal.muted, fontSize: 12)),
                      value: store.dataSyncOn,
                      onChanged: (v) {
                        store.dataSyncOn = v;
                        store.save();
                      },
                    ),
                    Divider(color: pal.border, height: 1),
                    SwitchListTile(
                      title: Text('Budget Reminder', style: TextStyle(color: pal.text)),
                      subtitle: Text('Remind when spending crosses your budget', style: TextStyle(color: pal.muted, fontSize: 12)),
                      value: store.budgetReminderOn,
                      onChanged: (v) {
                        store.budgetReminderOn = v;
                        store.save();
                      },
                    ),
                    Divider(color: pal.border, height: 1),
                    SwitchListTile(
                      title: Text('Study Reminder', style: TextStyle(color: pal.text)),
                      subtitle: Text('Daily reminder to start your study session', style: TextStyle(color: pal.muted, fontSize: 12)),
                      value: store.studyReminderOn,
                      onChanged: (v) {
                        store.studyReminderOn = v;
                        store.save();
                      },
                    ),
                  ],
                ),
              ),
              sectionTitle('Account'),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(Icons.privacy_tip_outlined, color: pal.muted),
                      title: Text('Account & Privacy', style: TextStyle(color: pal.text)),
                      trailing: Icon(Icons.chevron_right, color: pal.muted),
                      onTap: () => _showPrivacyPolicy(context),
                    ),
                    Divider(color: pal.border, height: 1),
                    ListTile(
                      leading: Icon(Icons.download_outlined, color: pal.muted),
                      title: Text('Export Data', style: TextStyle(color: pal.text)),
                      subtitle: Text('Copy all your data as text', style: TextStyle(color: pal.muted, fontSize: 12)),
                      trailing: Icon(Icons.chevron_right, color: pal.muted),
                      onTap: () => _showExportData(context),
                    ),
                    Divider(color: pal.border, height: 1),
                    ListTile(
                      leading: Icon(Icons.help_outline, color: pal.muted),
                      title: Text('Help & Support', style: TextStyle(color: pal.text)),
                      trailing: Icon(Icons.chevron_right, color: pal.muted),
                      onTap: () => _showHelpSupport(context),
                    ),
                    Divider(color: pal.border, height: 1),
                    ListTile(
                      leading: Icon(Icons.info_outline, color: pal.muted),
                      title: Text('About', style: TextStyle(color: pal.text)),
                      subtitle: Text('Version 1.2.2', style: TextStyle(color: pal.muted, fontSize: 12)),
                      trailing: Icon(Icons.chevron_right, color: pal.muted),
                      onTap: () => _showAbout(context),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ---------------- Things To Do Today ----------------

class TodayPage extends StatelessWidget {
  final Store store;
  final VoidCallback onOpenTimer;
  const TodayPage({super.key, required this.store, required this.onOpenTimer});

  Future<void> _taskDialog(BuildContext context, [Todo? existing]) async {
    final textCtrl = TextEditingController(text: existing?.text ?? '');
    String date = existing?.date ?? Store.todayStr();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: pal.surface,
          title: Text(existing == null ? 'Add Task' : 'Edit Task', style: TextStyle(color: pal.text)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: textCtrl, style: TextStyle(color: pal.text), decoration: const InputDecoration(labelText: 'Task')),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Date: ${fmtDate(date)}', style: TextStyle(color: pal.text)),
                trailing: Icon(Icons.calendar_month_outlined, color: pal.muted),
                onTap: () async {
                  final d = await pickDateStr(ctx, date);
                  if (d != null) setLocal(() => date = d);
                },
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Cancel', style: TextStyle(color: pal.muted))),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
          ],
        ),
      ),
    );
    if (ok == true && textCtrl.text.trim().isNotEmpty) {
      if (existing == null) {
        store.todos.add(Todo(id: Store.newId(), text: textCtrl.text.trim(), date: date));
      } else {
        existing.text = textCtrl.text.trim();
        existing.date = date;
      }
      store.save();
    }
  }

  Widget _taskCard(BuildContext context, Todo t) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Row(
          children: [
            Checkbox(
              value: t.done,
              shape: const CircleBorder(),
              onChanged: (v) {
                t.done = v ?? false;
                store.save();
              },
            ),
            Expanded(
              child: Text(
                t.text,
                style: TextStyle(color: t.done ? pal.muted : pal.text, fontSize: 15, decoration: t.done ? TextDecoration.lineThrough : null),
              ),
            ),
            if (t.date != Store.todayStr()) Text(fmtDate(t.date), style: TextStyle(color: pal.muted, fontSize: 11)),
            editDeleteButtons(context, () => _taskDialog(context, t), () async {
              if (await confirmDelete(context, 'this task')) {
                store.todos.removeWhere((x) => x.id == t.id);
                store.save();
              }
            }),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final today = Store.todayStr();
    final todayTasks = store.todos.where((t) => t.date == today || (!t.done && t.date.compareTo(today) < 0)).toList();
    final upcoming = store.todos.where((t) => t.date.compareTo(today) > 0).toList()..sort((a, b) => a.date.compareTo(b.date));
    final doneCount = todayTasks.where((t) => t.done).length;
    final frac = todayTasks.isEmpty ? 0.0 : doneCount / todayTasks.length;
    final todaySeconds = store.studySecondsOn(today);
    final target = store.targetMyExam;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
      children: [
        Text('Things To Do Today', style: TextStyle(color: pal.text, fontSize: 30, fontWeight: FontWeight.bold)),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      ringProgress(frac, '$doneCount/${todayTasks.length}', size: 76),
                      const SizedBox(height: 6),
                      Text('tasks done', style: TextStyle(color: pal.muted, fontSize: 12)),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      Icon(Icons.schedule_outlined, color: pal.accent, size: 30),
                      const SizedBox(height: 8),
                      Text(fmtHMS(todaySeconds), style: TextStyle(color: pal.text, fontSize: 20, fontWeight: FontWeight.bold)),
                      Text('study today', style: TextStyle(color: pal.muted, fontSize: 12)),
                      const SizedBox(height: 8),
                      FilledButton.icon(onPressed: onOpenTimer, icon: const Icon(Icons.timer_outlined, size: 16), label: const Text('Timer')),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        if (target != null) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Icon(Icons.flag_outlined, color: pal.accent, size: 28),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(target.name, style: TextStyle(color: pal.text, fontSize: 15, fontWeight: FontWeight.bold)),
                        LiveCountdown(dateStr: target.date),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 14),
        if (todayTasks.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 24), child: Center(child: Text('No tasks for today. Add one below.', style: TextStyle(color: pal.muted)))),
        for (final t in todayTasks) _taskCard(context, t),
        const SizedBox(height: 10),
        Center(
          child: FilledButton.icon(onPressed: () => _taskDialog(context), icon: const Icon(Icons.add), label: const Text('Add Task')),
        ),
        if (upcoming.isNotEmpty) ...[
          sectionTitle('Upcoming'),
          for (final t in upcoming) _taskCard(context, t),
        ],
      ],
    );
  }
}

// ---------------- Exams ----------------

class ExamsPage extends StatelessWidget {
  final Store store;
  const ExamsPage({super.key, required this.store});

  bool _isInMyExams(ExamPlan exam) {
    final n = exam.name.trim().toLowerCase();
    return store.myExams.any((e) => e.name.trim().toLowerCase() == n);
  }

  Future<bool> _addToMyExams(BuildContext context, ExamPlan exam) async {
    if (_isInMyExams(exam)) return true;
    var date = exam.date;
    if (date.isEmpty) {
      final picked = await pickDateStr(context, Store.todayStr());
      if (picked == null) return false;
      date = picked;
    }
    store.myExams.add(MyExam(id: Store.newId(), name: exam.name, date: date, note: exam.note, bookIds: List<String>.from(exam.bookIds)));
    store.save();
    return true;
  }

  void _removeFromMyExams(ExamPlan exam) {
    final n = exam.name.trim().toLowerCase();
    store.myExams.removeWhere((e) => e.name.trim().toLowerCase() == n);
    store.save();
  }

  Future<void> _examLongPressMenu(BuildContext context, ExamPlan exam) async {
    final inMine = _isInMyExams(exam);
    final p = store.examProgress(exam);
    final pct = (p * 100).round();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: pal.surface,
        title: Text(exam.name, style: TextStyle(color: pal.text)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Syllabus progress: $pct% (${store.examDoneChapters(exam)}/${store.examTotalChapters(exam)} chapters)', style: TextStyle(color: pal.muted, fontSize: 13)),
            const SizedBox(height: 14),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(inMine ? Icons.remove_circle_outline : Icons.add_circle_outline, color: pal.accent),
              title: Text(inMine ? 'Remove from My Exams' : 'Add to My Exams', style: TextStyle(color: pal.text)),
              onTap: () async {
                Navigator.pop(ctx);
                if (inMine) {
                  _removeFromMyExams(exam);
                } else {
                  final ok = await _addToMyExams(context, exam);
                  if (ok && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${exam.name} added to My Exams')));
                  }
                }
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.menu_book_outlined, color: pal.accent),
              title: Text('Open Syllabus', style: TextStyle(color: pal.text)),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(context, MaterialPageRoute(builder: (_) => ExamDetailPage(store: store, exam: exam)));
              },
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Close', style: TextStyle(color: pal.muted))),
        ],
      ),
    );
  }

  Future<void> _pickMyExamsDialog(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: pal.surface,
          title: Text('Add My Exam', style: TextStyle(color: pal.text)),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Tick the exams you are preparing for. They will stay in your My Exams folder.', style: TextStyle(color: pal.muted, fontSize: 13)),
                const SizedBox(height: 8),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: store.exams.length,
                    itemBuilder: (c, i) {
                      final exam = store.exams[i];
                      final checked = _isInMyExams(exam);
                      final pct = (store.examProgress(exam) * 100).round();
                      return CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        activeColor: pal.accent,
                        value: checked,
                        title: Text(exam.name, style: TextStyle(color: pal.text, fontSize: 14)),
                        subtitle: Text('$pct% syllabus done', style: TextStyle(color: pal.muted, fontSize: 12)),
                        onChanged: (v) async {
                          if (v == true) {
                            await _addToMyExams(ctx, exam);
                          } else {
                            _removeFromMyExams(exam);
                          }
                          setLocal(() {});
                        },
                      );
                    },
                  ),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.edit_outlined, color: pal.accent),
                  title: Text('Add custom exam (not in list)', style: TextStyle(color: pal.text, fontSize: 14)),
                  onTap: () {
                    Navigator.pop(ctx);
                    _myExamDialog(context);
                  },
                ),
              ],
            ),
          ),
          actions: [
            FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Done')),
          ],
        ),
      ),
    );
  }

  Widget _myExamsProgressChart() {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('My Exams Progress', style: TextStyle(color: pal.text, fontSize: 15, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            for (final e in store.myExams) ...[
              Row(
                children: [
                  Expanded(child: Text(e.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: pal.text, fontSize: 13))),
                  Text('${(store.myExamProgress(e) * 100).round()}%', style: TextStyle(color: pal.text, fontSize: 13, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 4),
              progressBar(store.myExamProgress(e), height: 8),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _myExamDialog(BuildContext context, [MyExam? existing]) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final noteCtrl = TextEditingController(text: existing?.note ?? '');
    String date = existing?.date ?? '';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: pal.surface,
          title: Text(existing == null ? 'Add My Exam' : 'Edit My Exam', style: TextStyle(color: pal.text)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameCtrl, style: TextStyle(color: pal.text), decoration: const InputDecoration(labelText: 'Exam name')),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(date.isEmpty ? 'Select exam date' : 'Exam date: ${fmtDate(date)}', style: TextStyle(color: pal.text)),
                  trailing: Icon(Icons.calendar_month_outlined, color: pal.muted),
                  onTap: () async {
                    final d = await pickDateStr(ctx, date.isEmpty ? Store.todayStr() : date);
                    if (d != null) setLocal(() => date = d);
                  },
                ),
                const SizedBox(height: 4),
                TextField(controller: noteCtrl, style: TextStyle(color: pal.text), decoration: const InputDecoration(labelText: 'Note (optional)')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Cancel', style: TextStyle(color: pal.muted))),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
          ],
        ),
      ),
    );
    if (ok == true && nameCtrl.text.trim().isNotEmpty && date.isNotEmpty) {
      if (existing == null) {
        final matched = store.matchSyllabusBookIds(nameCtrl.text.trim());
        store.myExams.add(MyExam(id: Store.newId(), name: nameCtrl.text.trim(), date: date, note: noteCtrl.text.trim(), bookIds: matched));
      } else {
        existing.name = nameCtrl.text.trim();
        existing.date = date;
        existing.note = noteCtrl.text.trim();
      }
      store.save();
    }
  }

  Future<void> _examDialog(BuildContext context, [ExamPlan? existing]) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final noteCtrl = TextEditingController(text: existing?.note ?? '');
    String date = existing?.date ?? '';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: pal.surface,
          title: Text(existing == null ? 'Add Exam' : 'Edit Exam', style: TextStyle(color: pal.text)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameCtrl, style: TextStyle(color: pal.text), decoration: const InputDecoration(labelText: 'Exam name')),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(date.isEmpty ? 'Exam date (optional)' : 'Exam date: ${fmtDate(date)}', style: TextStyle(color: pal.text)),
                  trailing: Icon(Icons.calendar_month_outlined, color: pal.muted),
                  onTap: () async {
                    final d = await pickDateStr(ctx, date.isEmpty ? Store.todayStr() : date);
                    if (d != null) setLocal(() => date = d);
                  },
                ),
                if (date.isNotEmpty)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(onPressed: () => setLocal(() => date = ''), child: Text('Clear date', style: TextStyle(color: pal.muted))),
                  ),
                const SizedBox(height: 4),
                TextField(controller: noteCtrl, style: TextStyle(color: pal.text), decoration: const InputDecoration(labelText: 'Note')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Cancel', style: TextStyle(color: pal.muted))),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
          ],
        ),
      ),
    );
    if (ok == true && nameCtrl.text.trim().isNotEmpty) {
      if (existing == null) {
        store.exams.add(ExamPlan(id: Store.newId(), name: nameCtrl.text.trim(), date: date, note: noteCtrl.text.trim(), bookIds: []));
      } else {
        existing.name = nameCtrl.text.trim();
        existing.date = date;
        existing.note = noteCtrl.text.trim();
      }
      store.save();
    }
  }

  Widget _myExamCard(BuildContext context, MyExam exam) {
    final p = store.myExamProgress(exam);
    final pct = (p * 100).round();
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MyExamDetailPage(store: store, exam: exam))),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(exam.name, style: TextStyle(color: pal.text, fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                  IconButton(
                    icon: Icon(exam.isTarget ? Icons.star : Icons.star_border, color: exam.isTarget ? pal.accent : pal.muted, size: 22),
                    tooltip: 'Set as target',
                    onPressed: () {
                      for (final e in store.myExams) {
                        e.isTarget = e.id == exam.id;
                      }
                      store.save();
                    },
                  ),
                  editDeleteButtons(context, () => _myExamDialog(context, exam), () async {
                    if (await confirmDelete(context, 'this exam')) {
                      store.myExams.removeWhere((x) => x.id == exam.id);
                      store.save();
                    }
                  }),
                ],
              ),
              Text('Exam date: ${fmtDate(exam.date)}', style: TextStyle(color: pal.muted, fontSize: 12)),
              const SizedBox(height: 6),
              LiveCountdown(dateStr: exam.date),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: progressBar(p, height: 7)),
                  const SizedBox(width: 10),
                  Text('$pct%', style: TextStyle(color: pal.text, fontSize: 13, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 4),
              Text('${store.myExamDoneChapters(exam)}/${store.myExamTotalChapters(exam)} chapters done', style: TextStyle(color: pal.muted, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
        children: [
          Text('Exams', style: TextStyle(color: pal.text, fontSize: 30, fontWeight: FontWeight.bold)),
          Text('Track exams and progress', style: TextStyle(color: pal.muted)),
          sectionTitle('My Exams'),
          if (store.myExams.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Center(child: Text('Add your target exam with its date. The live countdown will run here.', style: TextStyle(color: pal.muted)))),
          for (final e in store.myExams) _myExamCard(context, e),
          if (store.myExams.isNotEmpty) _myExamsProgressChart(),
          Center(
            child: FilledButton.icon(onPressed: () => _pickMyExamsDialog(context), icon: const Icon(Icons.add), label: const Text('Add My Exam')),
          ),
          sectionTitle('All Important Exams (Syllabus)'),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: store.exams.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 0.95),
            itemBuilder: (ctx, i) {
              final exam = store.exams[i];
              final p = store.examProgress(exam);
              final pct = (p * 100).round();
              final inMine = _isInMyExams(exam);
              return Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => Navigator.push(ctx, MaterialPageRoute(builder: (_) => ExamDetailPage(store: store, exam: exam))),
                  onLongPress: () => _examLongPressMenu(ctx, exam),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ringProgress(p, '$pct%', size: 76),
                        const SizedBox(height: 10),
                        Text(exam.name, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: pal.text, fontSize: 13, fontWeight: FontWeight.w600)),
                        if (exam.date.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(daysLeft(exam.date) >= 0 ? '${daysLeft(exam.date)} days left' : 'Date passed', style: TextStyle(color: pal.muted, fontSize: 11)),
                        ],
                        if (inMine) ...[
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.check_circle, color: pal.accent, size: 13),
                              const SizedBox(width: 4),
                              Text('In My Exams', style: TextStyle(color: pal.accent, fontSize: 11, fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 14),
          Center(
            child: FilledButton.icon(onPressed: () => _examDialog(context), icon: const Icon(Icons.add), label: const Text('Add Exam')),
          ),
        ],
      ),
    );
  }
}

class MyExamDetailPage extends StatelessWidget {
  final Store store;
  final MyExam exam;
  const MyExamDetailPage({super.key, required this.store, required this.exam});

  Future<void> _addBookDialog(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: pal.surface,
        title: Text('Add Book', style: TextStyle(color: pal.text)),
        content: TextField(controller: nameCtrl, style: TextStyle(color: pal.text), decoration: const InputDecoration(labelText: 'Book name')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Cancel', style: TextStyle(color: pal.muted))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok == true && nameCtrl.text.trim().isNotEmpty) {
      final book = Book(id: Store.newId(), name: nameCtrl.text.trim(), chapters: []);
      store.books.add(book);
      exam.bookIds.add(book.id);
      store.save();
    }
  }

  Future<void> _pickSyllabusBook(BuildContext context) async {
    final available = store.books.where((b) => !exam.bookIds.contains(b.id)).toList();
    final picked = await showDialog<Book>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: pal.surface,
        title: Text('Add Syllabus Book', style: TextStyle(color: pal.text)),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: available.length,
            itemBuilder: (c, i) => ListTile(
              title: Text(available[i].name, style: TextStyle(color: pal.text, fontSize: 14)),
              subtitle: Text('${available[i].chapters.length} chapters', style: TextStyle(color: pal.muted, fontSize: 12)),
              onTap: () => Navigator.pop(ctx, available[i]),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Cancel', style: TextStyle(color: pal.muted))),
        ],
      ),
    );
    if (picked != null) {
      exam.bookIds.add(picked.id);
      store.save();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final total = store.myExamTotalChapters(exam);
        final done = store.myExamDoneChapters(exam);
        final p = store.myExamProgress(exam);
        return Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(title: Text(exam.name, style: TextStyle(color: pal.text, fontSize: 17))),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
            children: [
              Card(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    gradient: LinearGradient(colors: [pal.accent2.withValues(alpha: 0.25), pal.accent.withValues(alpha: 0.12)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                  ),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Countdown to ${fmtDate(exam.date)}', style: TextStyle(color: pal.muted, fontSize: 13)),
                      const SizedBox(height: 6),
                      LiveCountdown(dateStr: exam.date, big: true),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          ringProgress(p, '${(p * 100).round()}%', size: 64),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('$done / $total chapters done', style: TextStyle(color: pal.text, fontSize: 15, fontWeight: FontWeight.bold)),
                                const SizedBox(height: 6),
                                progressBar(p),
                                if (exam.note.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(exam.note, style: TextStyle(color: pal.muted, fontSize: 13)),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              sectionTitle('Books & Topics'),
              if (exam.bookIds.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 16), child: Center(child: Text('No books yet. Add a syllabus book or your own book below.', style: TextStyle(color: pal.muted)))),
              for (final bid in exam.bookIds)
                if (store.bookById(bid) != null) _bookRow(context, store.bookById(bid)!),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: FilledButton.icon(onPressed: () => _pickSyllabusBook(context), icon: const Icon(Icons.library_books_outlined, size: 18), label: const Text('Syllabus Book'))),
                  const SizedBox(width: 12),
                  Expanded(child: FilledButton.icon(onPressed: () => _addBookDialog(context), icon: const Icon(Icons.add), label: const Text('Own Book'))),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _bookRow(BuildContext context, Book book) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => BookChaptersPage(store: store, book: book))),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: pal.surface2, borderRadius: BorderRadius.circular(12)),
                child: Icon(Icons.menu_book_outlined, color: pal.accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(book.name, style: TextStyle(color: pal.text, fontSize: 15, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text('${book.doneCount}/${book.chapters.length} chapters — ${(book.progress * 100).round()}%', style: TextStyle(color: pal.muted, fontSize: 12)),
                    const SizedBox(height: 6),
                    progressBar(book.progress, height: 6),
                  ],
                ),
              ),
              editDeleteButtons(context, () => _renameBook(context, book), () async {
                if (await confirmDelete(context, 'this book from the exam')) {
                  exam.bookIds.remove(book.id);
                  store.save();
                }
              }),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _renameBook(BuildContext context, Book book) async {
    final ctrl = TextEditingController(text: book.name);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: pal.surface,
        title: Text('Edit Book', style: TextStyle(color: pal.text)),
        content: TextField(controller: ctrl, style: TextStyle(color: pal.text), decoration: const InputDecoration(labelText: 'Book name')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Cancel', style: TextStyle(color: pal.muted))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok == true && ctrl.text.trim().isNotEmpty) {
      book.name = ctrl.text.trim();
      store.save();
    }
  }
}

class ExamDetailPage extends StatelessWidget {
  final Store store;
  final ExamPlan exam;
  const ExamDetailPage({super.key, required this.store, required this.exam});

  Future<void> _addBookDialog(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: pal.surface,
        title: Text('Add Book', style: TextStyle(color: pal.text)),
        content: TextField(controller: nameCtrl, style: TextStyle(color: pal.text), decoration: const InputDecoration(labelText: 'Book name')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Cancel', style: TextStyle(color: pal.muted))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok == true && nameCtrl.text.trim().isNotEmpty) {
      final book = Book(id: Store.newId(), name: nameCtrl.text.trim(), chapters: []);
      store.books.add(book);
      exam.bookIds.add(book.id);
      store.save();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final total = store.examTotalChapters(exam);
        final done = store.examDoneChapters(exam);
        final p = store.examProgress(exam);
        return Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(title: Text(exam.name, style: TextStyle(color: pal.text, fontSize: 17))),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      ringProgress(p, '${(p * 100).round()}%', size: 76),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('$done / $total chapters done', style: TextStyle(color: pal.text, fontSize: 16, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 6),
                            progressBar(p),
                            if (exam.date.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text('Exam: ${fmtDate(exam.date)}', style: TextStyle(color: pal.muted, fontSize: 13)),
                              LiveCountdown(dateStr: exam.date),
                            ],
                            if (exam.note.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(exam.note, style: TextStyle(color: pal.muted, fontSize: 13)),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              sectionTitle('Books'),
              if (exam.bookIds.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 16), child: Center(child: Text('No books yet. Add one below.', style: TextStyle(color: pal.muted)))),
              for (final bid in exam.bookIds)
                if (store.bookById(bid) != null) _bookRow(context, store.bookById(bid)!),
              const SizedBox(height: 12),
              Center(
                child: FilledButton.icon(onPressed: () => _addBookDialog(context), icon: const Icon(Icons.add), label: const Text('Add Book')),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _bookRow(BuildContext context, Book book) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => BookChaptersPage(store: store, book: book))),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: pal.surface2, borderRadius: BorderRadius.circular(12)),
                child: Icon(Icons.menu_book_outlined, color: pal.accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(book.name, style: TextStyle(color: pal.text, fontSize: 15, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text('${book.doneCount}/${book.chapters.length} chapters — ${(book.progress * 100).round()}%', style: TextStyle(color: pal.muted, fontSize: 12)),
                    const SizedBox(height: 6),
                    progressBar(book.progress, height: 6),
                  ],
                ),
              ),
              editDeleteButtons(context, () => _renameBook(context, book), () async {
                if (await confirmDelete(context, 'this book from the exam')) {
                  exam.bookIds.remove(book.id);
                  store.save();
                }
              }),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _renameBook(BuildContext context, Book book) async {
    final ctrl = TextEditingController(text: book.name);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: pal.surface,
        title: Text('Edit Book', style: TextStyle(color: pal.text)),
        content: TextField(controller: ctrl, style: TextStyle(color: pal.text), decoration: const InputDecoration(labelText: 'Book name')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Cancel', style: TextStyle(color: pal.muted))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok == true && ctrl.text.trim().isNotEmpty) {
      book.name = ctrl.text.trim();
      store.save();
    }
  }
}

class BookChaptersPage extends StatelessWidget {
  final Store store;
  final Book book;
  const BookChaptersPage({super.key, required this.store, required this.book});

  Future<void> _chapterDialog(BuildContext context, [int? index]) async {
    final ctrl = TextEditingController(text: index == null ? '' : book.chapters[index].name);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: pal.surface,
        title: Text(index == null ? 'Add Chapter' : 'Edit Chapter', style: TextStyle(color: pal.text)),
        content: TextField(controller: ctrl, style: TextStyle(color: pal.text), decoration: const InputDecoration(labelText: 'Chapter name')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Cancel', style: TextStyle(color: pal.muted))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok == true && ctrl.text.trim().isNotEmpty) {
      if (index == null) {
        book.chapters.add(Chapter(name: ctrl.text.trim()));
      } else {
        book.chapters[index].name = ctrl.text.trim();
      }
      store.save();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(title: Text(book.name, style: TextStyle(color: pal.text, fontSize: 16))),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${book.doneCount} / ${book.chapters.length} chapters done — ${(book.progress * 100).round()}%', style: TextStyle(color: pal.text, fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      progressBar(book.progress),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (book.chapters.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 16), child: Center(child: Text('No chapters yet. Add one below.', style: TextStyle(color: pal.muted)))),
              for (int i = 0; i < book.chapters.length; i++) _chapterRow(context, i),
              const SizedBox(height: 12),
              Center(
                child: FilledButton.icon(onPressed: () => _chapterDialog(context), icon: const Icon(Icons.add), label: const Text('Add Chapter')),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _chapterRow(BuildContext context, int i) {
    final ch = book.chapters[i];
    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Row(
          children: [
            Checkbox(
              value: ch.done,
              shape: const CircleBorder(),
              onChanged: (v) {
                ch.done = v ?? false;
                store.save();
              },
            ),
            Expanded(
              child: Text(
                '${i + 1}. ${ch.name}',
                style: TextStyle(color: ch.done ? pal.muted : pal.text, fontSize: 14, decoration: ch.done ? TextDecoration.lineThrough : null),
              ),
            ),
            editDeleteButtons(context, () => _chapterDialog(context, i), () async {
              if (await confirmDelete(context, 'this chapter')) {
                book.chapters.removeAt(i);
                store.save();
              }
            }),
          ],
        ),
      ),
    );
  }
}

// ---------------- Study (Playlists + Own Subjects) ----------------

class StudyPage extends StatelessWidget {
  final Store store;
  final VoidCallback onOpenTimer;
  const StudyPage({super.key, required this.store, required this.onOpenTimer});

  Future<void> _playlistDialog(BuildContext context, [Playlist? existing]) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final urlCtrl = TextEditingController(text: existing?.url ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: pal.surface,
        title: Text(existing == null ? 'Add Playlist from YouTube' : 'Edit Playlist', style: TextStyle(color: pal.text)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, style: TextStyle(color: pal.text), decoration: const InputDecoration(labelText: 'Playlist name')),
              const SizedBox(height: 12),
              TextField(controller: urlCtrl, style: TextStyle(color: pal.text), decoration: const InputDecoration(labelText: 'YouTube link')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Cancel', style: TextStyle(color: pal.muted))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok == true && nameCtrl.text.trim().isNotEmpty && urlCtrl.text.trim().isNotEmpty) {
      if (existing == null) {
        store.playlists.add(Playlist(id: Store.newId(), name: nameCtrl.text.trim(), url: urlCtrl.text.trim()));
      } else {
        existing.name = nameCtrl.text.trim();
        existing.url = urlCtrl.text.trim();
      }
      store.save();
    }
  }

  Future<void> _subjectDialog(BuildContext context, [OwnSubject? existing]) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final bookCtrl = TextEditingController(text: existing?.bookName ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: pal.surface,
        title: Text(existing == null ? 'Add Subject' : 'Edit Subject', style: TextStyle(color: pal.text)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, style: TextStyle(color: pal.text), decoration: const InputDecoration(labelText: 'Subject name')),
              const SizedBox(height: 12),
              TextField(controller: bookCtrl, style: TextStyle(color: pal.text), decoration: const InputDecoration(labelText: 'Book / source')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Cancel', style: TextStyle(color: pal.muted))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok == true && nameCtrl.text.trim().isNotEmpty) {
      if (existing == null) {
        store.ownSubjects.add(OwnSubject(id: Store.newId(), name: nameCtrl.text.trim(), bookName: bookCtrl.text.trim(), chapters: []));
      } else {
        existing.name = nameCtrl.text.trim();
        existing.bookName = bookCtrl.text.trim();
      }
      store.save();
    }
  }

  Widget _thumb(Playlist p) {
    final vid = youtubeVideoId(p.url);
    if (vid != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.network(
          'https://img.youtube.com/vi/$vid/hqdefault.jpg',
          width: 96,
          height: 66,
          fit: BoxFit.cover,
          errorBuilder: (ctx, err, st) => _aiThumb(p),
        ),
      );
    }
    return _aiThumb(p);
  }

  Widget _aiThumb(Playlist p) {
    final prompt = Uri.encodeComponent(
      '${p.name} educational study illustration, colorful, clean, no text',
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.network(
        'https://image.pollinations.ai/prompt/$prompt?width=192&height=132&nologo=true',
        width: 96,
        height: 66,
        fit: BoxFit.cover,
        loadingBuilder: (ctx, child, progress) =>
            progress == null ? child : _letterTile(p),
        errorBuilder: (ctx, err, st) => _letterTile(p),
      ),
    );
  }

  IconData _subjectIcon(String name) {
    final n = name.toLowerCase();
    if (n.contains('current') || n.contains('affair') || n.contains('news') || n.contains('ca ')) return Icons.newspaper_outlined;
    if (n.contains('histor')) return Icons.menu_book_outlined;
    if (n.contains('geograph') || n.contains('map')) return Icons.public_outlined;
    if (n.contains('polit') || n.contains('constitut') || n.contains('laxmikanth')) return Icons.account_balance_outlined;
    if (n.contains('science') || n.contains('physic') || n.contains('chem') || n.contains('biolog')) return Icons.science_outlined;
    if (n.contains('math') || n.contains('reason') || n.contains('quant')) return Icons.calculate_outlined;
    if (n.contains('english') || n.contains('vocab') || n.contains('grammar')) return Icons.translate_outlined;
    if (n.contains('econom')) return Icons.trending_up_outlined;
    if (n.contains('bihar')) return Icons.location_city_outlined;
    if (n.contains('gk') || n.contains('general')) return Icons.lightbulb_outline;
    return Icons.playlist_play_outlined;
  }

  Widget _letterTile(Playlist p) {
    return Container(
      width: 96,
      height: 66,
      decoration: BoxDecoration(gradient: brandGradient(), borderRadius: BorderRadius.circular(12)),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(_subjectIcon(p.name), color: Colors.white, size: 34),
          const Positioned(
            right: 6,
            bottom: 6,
            child: Icon(Icons.play_circle_fill, color: Colors.white, size: 18),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final weekSeconds = _last7DaysSeconds();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
      children: [
        Text('Study', style: TextStyle(color: pal.text, fontSize: 30, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(width: 48, height: 48, decoration: BoxDecoration(color: pal.surface2, borderRadius: BorderRadius.circular(12)), child: Icon(Icons.schedule_outlined, color: pal.accent)),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Study Time', style: TextStyle(color: pal.muted, fontSize: 13)),
                      Text(fmtDurationShort(weekSeconds), style: TextStyle(color: pal.text, fontSize: 24, fontWeight: FontWeight.bold)),
                      Text('Last 7 days', style: TextStyle(color: pal.muted, fontSize: 12)),
                    ],
                  ),
                ),
                FilledButton.icon(onPressed: onOpenTimer, icon: const Icon(Icons.timer_outlined, size: 18), label: const Text('Timer')),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(child: FilledButton.icon(onPressed: () => _playlistDialog(context), icon: const Icon(Icons.add), label: const Text('Add Playlist'))),
            const SizedBox(width: 12),
            Expanded(child: FilledButton.icon(onPressed: () => _subjectDialog(context), icon: const Icon(Icons.add), label: const Text('Add Subject'))),
          ],
        ),
        sectionTitle('Playlists'),
        if (store.playlists.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 14), child: Center(child: Text('No playlists yet. Paste a YouTube link to add one.', style: TextStyle(color: pal.muted)))),
        for (final p in store.playlists)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => openLink(p.url),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 10, 4, 10),
                child: Row(
                  children: [
                    _thumb(p),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.name, style: TextStyle(color: pal.text, fontSize: 16, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 4),
                          Text('Tap to open in YouTube', style: TextStyle(color: pal.muted, fontSize: 12)),
                        ],
                      ),
                    ),
                    editDeleteButtons(context, () => _playlistDialog(context, p), () async {
                      if (await confirmDelete(context, 'this playlist')) {
                        store.playlists.removeWhere((x) => x.id == p.id);
                        store.save();
                      }
                    }),
                  ],
                ),
              ),
            ),
          ),
        sectionTitle('My Subjects'),
        if (store.ownSubjects.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 14), child: Center(child: Text('No extra subjects yet.', style: TextStyle(color: pal.muted)))),
        for (final s in store.ownSubjects)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SubjectChaptersPage(store: store, subject: s))),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.name, style: TextStyle(color: pal.text, fontSize: 15, fontWeight: FontWeight.w600)),
                          if (s.bookName.isNotEmpty) Text(s.bookName, style: TextStyle(color: pal.muted, fontSize: 12)),
                          const SizedBox(height: 4),
                          Text('${s.doneCount}/${s.chapters.length} chapters — ${(s.progress * 100).round()}%', style: TextStyle(color: pal.muted, fontSize: 12)),
                          const SizedBox(height: 6),
                          progressBar(s.progress, height: 6),
                        ],
                      ),
                    ),
                    editDeleteButtons(context, () => _subjectDialog(context, s), () async {
                      if (await confirmDelete(context, 'this subject')) {
                        store.ownSubjects.removeWhere((x) => x.id == s.id);
                        store.save();
                      }
                    }),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  int _last7DaysSeconds() {
    final now = DateTime.now();
    int total = 0;
    for (int i = 0; i < 7; i++) {
      total += store.studySecondsOn(dateToStr(now.subtract(Duration(days: i))));
    }
    return total;
  }
}

class SubjectChaptersPage extends StatelessWidget {
  final Store store;
  final OwnSubject subject;
  const SubjectChaptersPage({super.key, required this.store, required this.subject});

  Future<void> _chapterDialog(BuildContext context, [int? index]) async {
    final ctrl = TextEditingController(text: index == null ? '' : subject.chapters[index].name);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: pal.surface,
        title: Text(index == null ? 'Add Chapter' : 'Edit Chapter', style: TextStyle(color: pal.text)),
        content: TextField(controller: ctrl, style: TextStyle(color: pal.text), decoration: const InputDecoration(labelText: 'Chapter name')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Cancel', style: TextStyle(color: pal.muted))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok == true && ctrl.text.trim().isNotEmpty) {
      if (index == null) {
        subject.chapters.add(Chapter(name: ctrl.text.trim()));
      } else {
        subject.chapters[index].name = ctrl.text.trim();
      }
      store.save();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(title: Text(subject.name, style: TextStyle(color: pal.text, fontSize: 16))),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${subject.doneCount} / ${subject.chapters.length} chapters done — ${(subject.progress * 100).round()}%', style: TextStyle(color: pal.text, fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      progressBar(subject.progress),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (subject.chapters.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 16), child: Center(child: Text('No chapters yet. Add one below.', style: TextStyle(color: pal.muted)))),
              for (int i = 0; i < subject.chapters.length; i++) _row(context, i),
              const SizedBox(height: 12),
              Center(
                child: FilledButton.icon(onPressed: () => _chapterDialog(context), icon: const Icon(Icons.add), label: const Text('Add Chapter')),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _row(BuildContext context, int i) {
    final ch = subject.chapters[i];
    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Row(
          children: [
            Checkbox(
              value: ch.done,
              shape: const CircleBorder(),
              onChanged: (v) {
                ch.done = v ?? false;
                store.save();
              },
            ),
            Expanded(
              child: Text(
                '${i + 1}. ${ch.name}',
                style: TextStyle(color: ch.done ? pal.muted : pal.text, fontSize: 14, decoration: ch.done ? TextDecoration.lineThrough : null),
              ),
            ),
            editDeleteButtons(context, () => _chapterDialog(context, i), () async {
              if (await confirmDelete(context, 'this chapter')) {
                subject.chapters.removeAt(i);
                store.save();
              }
            }),
          ],
        ),
      ),
    );
  }
}

// ---------------- Study Timer ----------------

class StudyTimerPage extends StatefulWidget {
  final Store store;
  const StudyTimerPage({super.key, required this.store});
  @override
  State<StudyTimerPage> createState() => _StudyTimerPageState();
}

class _StudyTimerPageState extends State<StudyTimerPage> {
  Timer? _ticker;
  int elapsedSec = 0;
  bool running = false;
  String subject = '';
  bool custom = false;
  final customCtrl = TextEditingController();

  Store get store => widget.store;

  @override
  void initState() {
    super.initState();
    final options = store.subjectOptions;
    subject = options.isNotEmpty ? options.first : '';
    custom = options.isEmpty;
  }

  @override
  void dispose() {
    _ticker?.cancel();
    customCtrl.dispose();
    super.dispose();
  }

  void _start() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => elapsedSec++);
    });
    setState(() => running = true);
  }

  void _pause() {
    _ticker?.cancel();
    setState(() => running = false);
  }

  void _reset() {
    _ticker?.cancel();
    setState(() {
      running = false;
      elapsedSec = 0;
    });
  }

  Future<void> _saveSession() async {
    if (elapsedSec <= 0) return;
    final subj = custom ? customCtrl.text.trim() : subject;
    if (subj.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Select a subject first.')));
      return;
    }
    store.studyLogs.add(StudyLog(id: Store.newId(), date: Store.todayStr(), subject: subj, seconds: elapsedSec));
    await store.save();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Saved ${fmtDurationShort(elapsedSec)} for $subj in Study Log.')));
    _reset();
  }

  @override
  Widget build(BuildContext context) {
    final options = store.subjectOptions;
    final ringValue = (elapsedSec % 60) / 60;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text('Study Timer', style: TextStyle(color: pal.text, fontSize: 17))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          DropdownButtonFormField<String>(
            value: custom ? '__custom__' : (options.contains(subject) ? subject : '__custom__'),
            dropdownColor: pal.surface2,
            style: TextStyle(color: pal.text),
            decoration: const InputDecoration(labelText: 'Subject'),
            items: [
              for (final o in options) DropdownMenuItem(value: o, child: Text(o, overflow: TextOverflow.ellipsis)),
              const DropdownMenuItem(value: '__custom__', child: Text('Custom subject...')),
            ],
            onChanged: (v) {
              if (v == '__custom__') {
                setState(() => custom = true);
              } else {
                setState(() {
                  custom = false;
                  subject = v ?? '';
                });
              }
            },
          ),
          if (custom) ...[
            const SizedBox(height: 12),
            TextField(controller: customCtrl, style: TextStyle(color: pal.text), decoration: const InputDecoration(labelText: 'Subject name')),
          ],
          const SizedBox(height: 16),
          Card(
            clipBehavior: Clip.antiAlias,
            child: SizedBox(
              height: 340,
              child: Stack(
                children: [
                  Positioned.fill(child: BackdropFilter(filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12), child: const SizedBox.expand())),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [pal.accent2.withValues(alpha: 0.22), pal.accent.withValues(alpha: 0.08), Colors.transparent],
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(child: BubbleField(running: running)),
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 220,
                          height: 220,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              SizedBox(
                                width: 220,
                                height: 220,
                                child: CircularProgressIndicator(value: ringValue, strokeWidth: 10, backgroundColor: pal.surface2, color: pal.accent),
                              ),
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(fmtHMS(elapsedSec), style: TextStyle(color: pal.text, fontSize: 38, fontWeight: FontWeight.bold)),
                                  Text(running ? 'Studying...' : 'Paused', style: TextStyle(color: pal.muted, fontSize: 13)),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text('Today total: ${fmtDurationShort(store.studySecondsOn(Store.todayStr()))}', style: TextStyle(color: pal.muted, fontSize: 13)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: running ? _pause : _start,
                  icon: Icon(running ? Icons.pause : Icons.play_arrow),
                  label: Text(running ? 'Pause' : 'Start'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: pal.surface2, foregroundColor: pal.text),
                  onPressed: _reset,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Reset'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: elapsedSec > 0 ? _saveSession : null,
            icon: const Icon(Icons.save_outlined),
            label: const Text('Save to Study Log'),
          ),
        ],
      ),
    );
  }
}

// ---------------- Study Log ----------------

class StudyLogPage extends StatelessWidget {
  final Store store;
  const StudyLogPage({super.key, required this.store});

  Future<void> _logDialog(BuildContext context, [StudyLog? existing]) async {
    final options = store.subjectOptions;
    String subject = existing?.subject ?? (options.isNotEmpty ? options.first : '');
    bool custom = existing != null && !options.contains(existing.subject);
    final customCtrl = TextEditingController(text: custom ? existing.subject : '');
    final exSec = existing?.seconds ?? 0;
    final hourCtrl = TextEditingController(text: existing == null ? '' : (exSec ~/ 3600).toString());
    final minCtrl = TextEditingController(text: existing == null ? '' : ((exSec % 3600) ~/ 60).toString());
    final secCtrl = TextEditingController(text: existing == null ? '' : (exSec % 60).toString());
    final noteCtrl = TextEditingController(text: existing?.note ?? '');
    String date = existing?.date ?? Store.todayStr();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: pal.surface,
          title: Text(existing == null ? 'Add Study Log' : 'Edit Study Log', style: TextStyle(color: pal.text)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: custom ? '__custom__' : (options.contains(subject) ? subject : (options.isNotEmpty ? options.first : '__custom__')),
                  dropdownColor: pal.surface2,
                  style: TextStyle(color: pal.text),
                  decoration: const InputDecoration(labelText: 'Subject'),
                  items: [
                    for (final o in options) DropdownMenuItem(value: o, child: Text(o, overflow: TextOverflow.ellipsis)),
                    const DropdownMenuItem(value: '__custom__', child: Text('Custom subject...')),
                  ],
                  onChanged: (v) {
                    if (v == '__custom__') {
                      setLocal(() => custom = true);
                    } else {
                      setLocal(() {
                        custom = false;
                        subject = v ?? '';
                      });
                    }
                  },
                ),
                if (custom) ...[
                  const SizedBox(height: 12),
                  TextField(controller: customCtrl, style: TextStyle(color: pal.text), decoration: const InputDecoration(labelText: 'Subject name')),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: TextField(controller: hourCtrl, keyboardType: TextInputType.number, style: TextStyle(color: pal.text), decoration: const InputDecoration(labelText: 'Hours'))),
                    const SizedBox(width: 8),
                    Expanded(child: TextField(controller: minCtrl, keyboardType: TextInputType.number, style: TextStyle(color: pal.text), decoration: const InputDecoration(labelText: 'Minutes'))),
                    const SizedBox(width: 8),
                    Expanded(child: TextField(controller: secCtrl, keyboardType: TextInputType.number, style: TextStyle(color: pal.text), decoration: const InputDecoration(labelText: 'Seconds'))),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(controller: noteCtrl, style: TextStyle(color: pal.text), decoration: const InputDecoration(labelText: 'Note (optional)')),
                const SizedBox(height: 8),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Date: ${fmtDate(date)}', style: TextStyle(color: pal.text)),
                  trailing: Icon(Icons.calendar_month_outlined, color: pal.muted),
                  onTap: () async {
                    final d = await pickDateStr(ctx, date);
                    if (d != null) setLocal(() => date = d);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Cancel', style: TextStyle(color: pal.muted))),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
          ],
        ),
      ),
    );
    if (ok == true) {
      final subj = custom ? customCtrl.text.trim() : subject;
      final secs = (int.tryParse(hourCtrl.text.trim()) ?? 0) * 3600 + (int.tryParse(minCtrl.text.trim()) ?? 0) * 60 + (int.tryParse(secCtrl.text.trim()) ?? 0);
      if (subj.isEmpty || secs <= 0) return;
      if (existing == null) {
        store.studyLogs.add(StudyLog(id: Store.newId(), date: date, subject: subj, seconds: secs, note: noteCtrl.text.trim()));
      } else {
        existing.subject = subj;
        existing.seconds = secs;
        existing.note = noteCtrl.text.trim();
        existing.date = date;
      }
      store.save();
    }
  }

  Widget _subjectBars(Map<String, int> data) {
    if (data.isEmpty) return Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Text('No study logged yet.', style: TextStyle(color: pal.muted)));
    final entries = data.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final maxV = entries.first.value;
    return Column(
      children: [
        for (final e in entries)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              children: [
                SizedBox(width: 110, child: Text(e.key, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: pal.text, fontSize: 13))),
                Expanded(child: progressBar(maxV == 0 ? 0 : e.value / maxV, height: 12)),
                const SizedBox(width: 10),
                Text(fmtDurationShort(e.value), style: TextStyle(color: pal.muted, fontSize: 13)),
              ],
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final today = Store.todayStr();
    final todaySec = store.studySecondsOn(today);
    final todayBySubject = store.studySecondsBySubjectOn(today);
    final allBySubject = store.studySecondsBySubjectAll;
    final history = [...store.studyLogs]..sort((a, b) => b.date.compareTo(a.date));
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
      children: [
        Text('Study Log', style: TextStyle(color: pal.text, fontSize: 30, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text(fmtHMS(todaySec), style: TextStyle(color: pal.accent, fontSize: 52, fontWeight: FontWeight.bold)),
        Text('studied today', style: TextStyle(color: pal.muted, fontSize: 16)),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.schedule_outlined, color: pal.muted, size: 18),
                    const SizedBox(width: 8),
                    Text("Today's Study • ${todayBySubject.length} Subjects", style: TextStyle(color: pal.text, fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 8),
                _subjectBars(todayBySubject),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('All Time by Subject', style: TextStyle(color: pal.text, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                _subjectBars(allBySubject),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Center(
          child: FilledButton.icon(onPressed: () => _logDialog(context), icon: const Icon(Icons.add), label: const Text('Add Study Log')),
        ),
        sectionTitle('Recent Entries'),
        if (history.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 14), child: Center(child: Text('No entries yet.', style: TextStyle(color: pal.muted)))),
        for (final l in history.take(50))
          Card(
            margin: const EdgeInsets.only(bottom: 6),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
              child: Row(
                children: [
                  Container(width: 40, height: 40, decoration: BoxDecoration(color: pal.surface2, borderRadius: BorderRadius.circular(12)), child: Icon(Icons.menu_book_outlined, color: pal.accent, size: 20)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l.subject, style: TextStyle(color: pal.text, fontSize: 15, fontWeight: FontWeight.w600)),
                        Text('${fmtDurationShort(l.seconds)} • ${fmtDate(l.date)}${l.note.isEmpty ? '' : ' • ${l.note}'}', style: TextStyle(color: pal.muted, fontSize: 12)),
                      ],
                    ),
                  ),
                  editDeleteButtons(context, () => _logDialog(context, l), () async {
                    if (await confirmDelete(context, 'this study log')) {
                      store.studyLogs.removeWhere((x) => x.id == l.id);
                      store.save();
                    }
                  }),
                ],
              ),
            ),
          ),
      ],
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

  Future<void> _salaryDialog([Salary? existing]) async {
    final amtCtrl = TextEditingController(text: existing == null ? '' : existing.amount.toStringAsFixed(0));
    String date = existing?.date ?? Store.todayStr();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: pal.surface,
          title: Text(existing == null ? 'Salary received — record it' : 'Edit Salary', style: TextStyle(color: pal.text)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: amtCtrl, keyboardType: TextInputType.number, style: TextStyle(color: pal.text), decoration: const InputDecoration(labelText: 'Salary amount')),
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Date: ${fmtDate(date)}', style: TextStyle(color: pal.text)),
                trailing: Icon(Icons.calendar_month_outlined, color: pal.muted),
                onTap: () async {
                  final d = await pickDateStr(ctx, date);
                  if (d != null) setLocal(() => date = d);
                },
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Cancel', style: TextStyle(color: pal.muted))),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
          ],
        ),
      ),
    );
    if (ok == true) {
      final amt = double.tryParse(amtCtrl.text.trim()) ?? 0;
      if (amt <= 0) return;
      if (existing == null) {
        store.salaries.add(Salary(id: Store.newId(), amount: amt, date: date));
      } else {
        existing.amount = amt;
        existing.date = date;
      }
      store.save();
    }
  }

  Future<void> _incomeDialog([Income? existing]) async {
    final amtCtrl = TextEditingController(text: existing == null ? '' : existing.amount.toStringAsFixed(0));
    final srcCtrl = TextEditingController(text: existing?.source ?? '');
    final noteCtrl = TextEditingController(text: existing?.note ?? '');
    String method = existing?.method ?? 'UPI';
    String date = existing?.date ?? Store.todayStr();
    const methods = ['UPI', 'Cash', 'Bank Transfer', 'Card', 'Other'];
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: pal.surface,
          title: Text(existing == null ? 'Add Income' : 'Edit Income', style: TextStyle(color: pal.text)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: amtCtrl, keyboardType: TextInputType.number, style: TextStyle(color: pal.text), decoration: const InputDecoration(labelText: 'Amount')),
                const SizedBox(height: 12),
                TextField(controller: srcCtrl, style: TextStyle(color: pal.text), decoration: const InputDecoration(labelText: 'Source')),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: methods.contains(method) ? method : 'UPI',
                  dropdownColor: pal.surface2,
                  style: TextStyle(color: pal.text),
                  decoration: const InputDecoration(labelText: 'Method'),
                  items: [for (final m in methods) DropdownMenuItem(value: m, child: Text(m))],
                  onChanged: (v) => setLocal(() => method = v ?? 'UPI'),
                ),
                const SizedBox(height: 12),
                TextField(controller: noteCtrl, style: TextStyle(color: pal.text), decoration: const InputDecoration(labelText: 'Note (optional)')),
                const SizedBox(height: 8),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Date: ${fmtDate(date)}', style: TextStyle(color: pal.text)),
                  trailing: Icon(Icons.calendar_month_outlined, color: pal.muted),
                  onTap: () async {
                    final d = await pickDateStr(ctx, date);
                    if (d != null) setLocal(() => date = d);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Cancel', style: TextStyle(color: pal.muted))),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
          ],
        ),
      ),
    );
    if (ok == true) {
      final amt = double.tryParse(amtCtrl.text.trim()) ?? 0;
      if (amt <= 0 || srcCtrl.text.trim().isEmpty) return;
      if (existing == null) {
        store.incomes.add(Income(id: Store.newId(), amount: amt, source: srcCtrl.text.trim(), method: method, date: date, note: noteCtrl.text.trim()));
      } else {
        existing.amount = amt;
        existing.source = srcCtrl.text.trim();
        existing.method = method;
        existing.date = date;
        existing.note = noteCtrl.text.trim();
      }
      store.save();
    }
  }

  Future<void> _expenseDialog([Expense? existing]) async {
    final amtCtrl = TextEditingController(text: existing == null ? '' : existing.amount.toStringAsFixed(0));
    final catCtrl = TextEditingController(text: existing?.category ?? '');
    final noteCtrl = TextEditingController(text: existing?.note ?? '');
    String date = existing?.date ?? Store.todayStr();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: pal.surface,
          title: Text(existing == null ? 'Add Expense' : 'Edit Expense', style: TextStyle(color: pal.text)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: amtCtrl, keyboardType: TextInputType.number, style: TextStyle(color: pal.text), decoration: const InputDecoration(labelText: 'Amount')),
                const SizedBox(height: 12),
                TextField(controller: catCtrl, style: TextStyle(color: pal.text), decoration: const InputDecoration(labelText: 'Category')),
                const SizedBox(height: 12),
                TextField(controller: noteCtrl, style: TextStyle(color: pal.text), decoration: const InputDecoration(labelText: 'Note (optional)')),
                const SizedBox(height: 8),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Date: ${fmtDate(date)}', style: TextStyle(color: pal.text)),
                  trailing: Icon(Icons.calendar_month_outlined, color: pal.muted),
                  onTap: () async {
                    final d = await pickDateStr(ctx, date);
                    if (d != null) setLocal(() => date = d);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Cancel', style: TextStyle(color: pal.muted))),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
          ],
        ),
      ),
    );
    if (ok == true) {
      final amt = double.tryParse(amtCtrl.text.trim()) ?? 0;
      if (amt <= 0 || catCtrl.text.trim().isEmpty) return;
      if (existing == null) {
        store.expenses.add(Expense(id: Store.newId(), amount: amt, category: catCtrl.text.trim(), date: date, note: noteCtrl.text.trim()));
      } else {
        existing.amount = amt;
        existing.category = catCtrl.text.trim();
        existing.date = date;
        existing.note = noteCtrl.text.trim();
      }
      store.save();
    }
  }

  Future<void> _loanDialog([Loan? existing]) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final totalCtrl = TextEditingController(text: existing == null ? '' : existing.total.toStringAsFixed(0));
    final monthlyCtrl = TextEditingController(text: existing == null ? '' : existing.monthly.toStringAsFixed(0));
    final paidCtrl = TextEditingController(text: existing == null ? '' : existing.paid.toStringAsFixed(0));
    final noteCtrl = TextEditingController(text: existing?.note ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: pal.surface,
        title: Text(existing == null ? 'Add Loan' : 'Edit Loan', style: TextStyle(color: pal.text)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, style: TextStyle(color: pal.text), decoration: const InputDecoration(labelText: 'Loan name')),
              const SizedBox(height: 12),
              TextField(controller: totalCtrl, keyboardType: TextInputType.number, style: TextStyle(color: pal.text), decoration: const InputDecoration(labelText: 'Total amount')),
              const SizedBox(height: 12),
              TextField(controller: monthlyCtrl, keyboardType: TextInputType.number, style: TextStyle(color: pal.text), decoration: const InputDecoration(labelText: 'Monthly EMI (optional)')),
              const SizedBox(height: 12),
              TextField(controller: paidCtrl, keyboardType: TextInputType.number, style: TextStyle(color: pal.text), decoration: const InputDecoration(labelText: 'Paid so far')),
              const SizedBox(height: 12),
              TextField(controller: noteCtrl, style: TextStyle(color: pal.text), decoration: const InputDecoration(labelText: 'Note (optional)')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Cancel', style: TextStyle(color: pal.muted))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok == true && nameCtrl.text.trim().isNotEmpty) {
      final total = double.tryParse(totalCtrl.text.trim()) ?? 0;
      if (total <= 0) return;
      if (existing == null) {
        store.loans.add(Loan(id: Store.newId(), name: nameCtrl.text.trim(), total: total, monthly: double.tryParse(monthlyCtrl.text.trim()) ?? 0, paid: double.tryParse(paidCtrl.text.trim()) ?? 0, note: noteCtrl.text.trim()));
      } else {
        existing.name = nameCtrl.text.trim();
        existing.total = total;
        existing.monthly = double.tryParse(monthlyCtrl.text.trim()) ?? 0;
        existing.paid = double.tryParse(paidCtrl.text.trim()) ?? 0;
        existing.note = noteCtrl.text.trim();
      }
      store.save();
    }
  }

  Future<void> _budgetDialog(String category) async {
    final ctrl = TextEditingController(text: store.budgets[category]?.toStringAsFixed(0) ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: pal.surface,
        title: Text('Budget — $category', style: TextStyle(color: pal.text)),
        content: TextField(controller: ctrl, keyboardType: TextInputType.number, style: TextStyle(color: pal.text), decoration: const InputDecoration(labelText: 'Monthly limit (0 = no limit)')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Cancel', style: TextStyle(color: pal.muted))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok == true) {
      final v = double.tryParse(ctrl.text.trim()) ?? 0;
      if (v <= 0) {
        store.budgets.remove(category);
      } else {
        store.budgets[category] = v;
      }
      store.save();
    }
  }

  Future<void> _savingsDialog() async {
    final targetCtrl = TextEditingController(text: store.savingsTarget == 0 ? '' : store.savingsTarget.toStringAsFixed(0));
    final savedCtrl = TextEditingController(text: store.savingsSaved == 0 ? '' : store.savingsSaved.toStringAsFixed(0));
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: pal.surface,
        title: Text('Savings Goal', style: TextStyle(color: pal.text)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: targetCtrl, keyboardType: TextInputType.number, style: TextStyle(color: pal.text), decoration: const InputDecoration(labelText: 'Goal amount')),
            const SizedBox(height: 12),
            TextField(controller: savedCtrl, keyboardType: TextInputType.number, style: TextStyle(color: pal.text), decoration: const InputDecoration(labelText: 'Saved so far')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Cancel', style: TextStyle(color: pal.muted))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok == true) {
      store.savingsTarget = double.tryParse(targetCtrl.text.trim()) ?? 0;
      store.savingsSaved = double.tryParse(savedCtrl.text.trim()) ?? 0;
      store.save();
    }
  }

  Widget _txnRow({required IconData icon, required String title, required String subtitle, required String amountText, required Color amountColor, required VoidCallback onEdit, required VoidCallback onDelete}) {
    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
        child: Row(
          children: [
            Container(width: 40, height: 40, decoration: BoxDecoration(color: pal.surface2, borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: pal.accent, size: 20)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(color: pal.text, fontSize: 15, fontWeight: FontWeight.w600)),
                  Text(subtitle, style: TextStyle(color: pal.muted, fontSize: 12)),
                ],
              ),
            ),
            Text(amountText, style: TextStyle(color: amountColor, fontSize: 15, fontWeight: FontWeight.bold)),
            editDeleteButtons(context, onEdit, onDelete),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final salary = store.currentSalary;
    final balance = store.cycleBalance;
    final totalIn = (salary?.amount ?? 0) + store.cycleIncome;
    final remainFrac = totalIn <= 0 ? 0.0 : balance / totalIn;
    final days = store.daysToSalary;
    final q = query.trim().toLowerCase();
    bool match(String s) => q.isEmpty || s.toLowerCase().contains(q);
    final cycleIncomes = store.incomes.where((i) => i.date.compareTo(store.cycleStart) >= 0 && match('${i.source} ${i.method} ${i.note}')).toList()..sort((a, b) => b.date.compareTo(a.date));
    final cycleExpenses = store.expenses.where((e) => e.date.compareTo(store.cycleStart) >= 0 && match('${e.category} ${e.note}')).toList()..sort((a, b) => b.date.compareTo(a.date));
    final catSpend = store.categorySpend;
    final catEntries = catSpend.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final maxCat = catEntries.isEmpty ? 0.0 : catEntries.first.value;
    final emiLoans = store.loans.where((l) => l.monthly > 0 && l.remaining > 0).toList();
    final savingsFrac = store.savingsTarget <= 0 ? 0.0 : store.savingsSaved / store.savingsTarget;
    final reportMax = [store.cycleIncome, store.cycleExpense].fold(0.0, (a, b) => a > b ? a : b);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
      children: [
        Text('Money', style: TextStyle(color: pal.text, fontSize: 30, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [pal.accent2.withValues(alpha: 0.30), pal.accent.withValues(alpha: 0.12)], begin: Alignment.topLeft, end: Alignment.bottomRight),
            ),
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: pal.surface2, borderRadius: BorderRadius.circular(99)),
                  child: Text('Balance Left', style: TextStyle(color: pal.muted, fontSize: 12)),
                ),
                const SizedBox(height: 8),
                Text(fmtMoney(balance), style: TextStyle(color: pal.text, fontSize: 38, fontWeight: FontWeight.bold)),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(child: _miniStat('Salary', fmtMoney(salary?.amount ?? 0))),
                    Expanded(child: _miniStat('Spent', fmtMoney(store.cycleExpense))),
                    Expanded(child: _miniStat('Next salary', days <= 0 ? 'Window open' : 'in $days days')),
                  ],
                ),
                const SizedBox(height: 14),
                progressBar(remainFrac, height: 10),
                const SizedBox(height: 6),
                Text('Cycle from ${fmtDate(store.cycleStart)} • Daily average ${fmtMoney(store.dailyAverage)}', style: TextStyle(color: pal.muted, fontSize: 12)),
                const SizedBox(height: 12),
                FilledButton.icon(onPressed: () => _salaryDialog(), icon: const Icon(Icons.work_outline), label: const Text('Salary received — record it')),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: pal.surface2, foregroundColor: pal.text),
                onPressed: () => _incomeDialog(),
                icon: Icon(Icons.add_circle_outline, color: pal.green),
                label: const Text('Add Income'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: pal.surface2, foregroundColor: pal.text),
                onPressed: () => _expenseDialog(),
                icon: Icon(Icons.remove_circle_outline, color: pal.red),
                label: const Text('Add Expense'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          style: TextStyle(color: pal.text),
          decoration: InputDecoration(labelText: 'Search', prefixIcon: Icon(Icons.search, color: pal.muted)),
          onChanged: (v) => setState(() => query = v),
        ),
        if (emiLoans.isNotEmpty) ...[
          sectionTitle('EMI Reminder'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final l in emiLoans)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Icon(Icons.credit_card_outlined, color: pal.accent, size: 20),
                          const SizedBox(width: 10),
                          Expanded(child: Text(l.name, style: TextStyle(color: pal.text))),
                          Text('${fmtMoney(l.monthly)}/month', style: TextStyle(color: pal.muted)),
                        ],
                      ),
                    ),
                  Divider(color: pal.border),
                  Text('Total EMI: ${fmtMoney(store.monthlyEmi)}/month', style: TextStyle(color: pal.text, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ),
        ],
        sectionTitle('Income vs Expense (This Cycle)'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _reportRow('Income', store.cycleIncome, reportMax, pal.green),
                const SizedBox(height: 10),
                _reportRow('Expense', store.cycleExpense, reportMax, pal.red),
                const SizedBox(height: 10),
                _reportRow('Salary', salary?.amount ?? 0, reportMax, pal.accent),
              ],
            ),
          ),
        ),
        sectionTitle('Expense by Category'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: catEntries.isEmpty
                ? Text('No expenses in this cycle yet.', style: TextStyle(color: pal.muted))
                : Column(
                    children: [
                      for (final e in catEntries)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(categoryIcon(e.key), color: pal.accent, size: 18),
                                  const SizedBox(width: 8),
                                  Expanded(child: Text(e.key, style: TextStyle(color: pal.text, fontSize: 14))),
                                  Text(fmtMoney(e.value), style: TextStyle(color: pal.muted, fontSize: 13)),
                                  IconButton(icon: Icon(Icons.tune_outlined, size: 18, color: pal.muted), visualDensity: VisualDensity.compact, onPressed: () => _budgetDialog(e.key)),
                                ],
                              ),
                              progressBar(maxCat == 0 ? 0 : e.value / maxCat, height: 8),
                              if (store.budgets[e.key] != null) ...[
                                const SizedBox(height: 4),
                                Text(
                                  e.value > store.budgets[e.key]! ? 'Budget exceeded: ${fmtMoney(e.value)} of ${fmtMoney(store.budgets[e.key]!)}' : 'Budget: ${fmtMoney(e.value)} of ${fmtMoney(store.budgets[e.key]!)}',
                                  style: TextStyle(color: e.value > store.budgets[e.key]! ? pal.red : pal.muted, fontSize: 12, fontWeight: e.value > store.budgets[e.key]! ? FontWeight.bold : FontWeight.normal),
                                ),
                              ],
                            ],
                          ),
                        ),
                    ],
                  ),
          ),
        ),
        sectionTitle('Savings Goal'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(store.savingsTarget <= 0 ? 'No goal set yet' : '${fmtMoney(store.savingsSaved)} of ${fmtMoney(store.savingsTarget)}', style: TextStyle(color: pal.text, fontSize: 16, fontWeight: FontWeight.bold))),
                    Text('${(savingsFrac.clamp(0.0, 1.0) * 100).round()}%', style: TextStyle(color: pal.muted)),
                  ],
                ),
                const SizedBox(height: 10),
                progressBar(savingsFrac, height: 10),
                const SizedBox(height: 12),
                OutlinedButton(onPressed: _savingsDialog, child: Text('Set Goal', style: TextStyle(color: pal.accent))),
              ],
            ),
          ),
        ),
        sectionTitle('Income (This Cycle)'),
        if (cycleIncomes.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Center(child: Text('No income entries.', style: TextStyle(color: pal.muted)))),
        for (final i in cycleIncomes)
          _txnRow(
            icon: categoryIcon(i.source),
            title: i.source,
            subtitle: '${fmtDate(i.date)} • ${i.method}${i.note.isEmpty ? '' : ' • ${i.note}'}',
            amountText: '+${fmtMoney(i.amount)}',
            amountColor: pal.green,
            onEdit: () => _incomeDialog(i),
            onDelete: () async {
              if (await confirmDelete(context, 'this income')) {
                store.incomes.removeWhere((x) => x.id == i.id);
                store.save();
              }
            },
          ),
        sectionTitle('Expenses (This Cycle)'),
        if (cycleExpenses.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Center(child: Text('No expense entries.', style: TextStyle(color: pal.muted)))),
        for (final e in cycleExpenses)
          _txnRow(
            icon: categoryIcon(e.category),
            title: e.category,
            subtitle: '${fmtDate(e.date)}${e.note.isEmpty ? '' : ' • ${e.note}'}',
            amountText: '-${fmtMoney(e.amount)}',
            amountColor: pal.red,
            onEdit: () => _expenseDialog(e),
            onDelete: () async {
              if (await confirmDelete(context, 'this expense')) {
                store.expenses.removeWhere((x) => x.id == e.id);
                store.save();
              }
            },
          ),
        sectionTitle('Loans'),
        if (store.loans.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Center(child: Text('No loans added.', style: TextStyle(color: pal.muted)))),
        for (final l in store.loans)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l.name, style: TextStyle(color: pal.text, fontSize: 15, fontWeight: FontWeight.w600)),
                        Text('Remaining ${fmtMoney(l.remaining)} of ${fmtMoney(l.total)}${l.monthly > 0 ? ' • EMI ${fmtMoney(l.monthly)}/month' : ''}', style: TextStyle(color: pal.muted, fontSize: 12)),
                        if (l.note.isNotEmpty) Text(l.note, style: TextStyle(color: pal.muted, fontSize: 12)),
                        const SizedBox(height: 6),
                        progressBar(l.total <= 0 ? 0 : l.paid / l.total, height: 6),
                      ],
                    ),
                  ),
                  editDeleteButtons(context, () => _loanDialog(l), () async {
                    if (await confirmDelete(context, 'this loan')) {
                      store.loans.removeWhere((x) => x.id == l.id);
                      store.save();
                    }
                  }),
                ],
              ),
            ),
          ),
        const SizedBox(height: 8),
        Center(child: FilledButton.icon(onPressed: () => _loanDialog(), icon: const Icon(Icons.add), label: const Text('Add Loan'))),
        sectionTitle('Salary History'),
        if (store.salaries.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Center(child: Text('No salary recorded yet.', style: TextStyle(color: pal.muted)))),
        for (final s in ([...store.salaries]..sort((a, b) => b.date.compareTo(a.date))))
          _txnRow(
            icon: Icons.work_outline,
            title: 'Salary',
            subtitle: fmtDate(s.date),
            amountText: fmtMoney(s.amount),
            amountColor: pal.accent,
            onEdit: () => _salaryDialog(s),
            onDelete: () async {
              if (await confirmDelete(context, 'this salary entry')) {
                store.salaries.removeWhere((x) => x.id == s.id);
                store.save();
              }
            },
          ),
      ],
    );
  }

  Widget _miniStat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: pal.muted, fontSize: 12)),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(color: pal.text, fontSize: 16, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _reportRow(String label, double value, double maxV, Color color) {
    return Row(
      children: [
        SizedBox(width: 70, child: Text(label, style: TextStyle(color: pal.text, fontSize: 13))),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(value: maxV <= 0 ? 0 : value / maxV, minHeight: 12, backgroundColor: pal.surface2, color: color),
          ),
        ),
        const SizedBox(width: 10),
        Text(fmtMoney(value), style: TextStyle(color: pal.muted, fontSize: 13)),
      ],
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
  int filter = 0; // 0 all, 1 income, 2 expense
  Store get store => widget.store;

  @override
  Widget build(BuildContext context) {
    final all = store.allTransactions;
    final totalIn = all.where((t) => t.isIncome).fold(0.0, (s, t) => s + t.amount);
    final totalOut = all.where((t) => !t.isIncome).fold(0.0, (s, t) => s + t.amount);
    final net = totalIn - totalOut;
    final shown = all.where((t) => filter == 0 || (filter == 1 && t.isIncome) || (filter == 2 && !t.isIncome)).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
      children: [
        Text('Transactions', style: TextStyle(color: pal.text, fontSize: 30, fontWeight: FontWeight.bold)),
        const SizedBox(height: 14),
        Row(
          children: [
            _chip('All', 0),
            const SizedBox(width: 8),
            _chip('Income', 1),
            const SizedBox(width: 8),
            _chip('Expense', 2),
          ],
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Expanded(child: _stat('Total In', fmtMoney(totalIn))),
                Expanded(child: _stat('Total Out', fmtMoney(totalOut))),
                Expanded(child: _stat('Net', fmtMoney(net))),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text('Recent • ${shown.length} transactions', style: TextStyle(color: pal.muted)),
        const SizedBox(height: 10),
        if (shown.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 20), child: Center(child: Text('No transactions yet.', style: TextStyle(color: pal.muted)))),
        for (final t in shown)
          Card(
            margin: const EdgeInsets.only(bottom: 6),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(color: t.isIncome ? pal.green.withValues(alpha: 0.18) : pal.red.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(12)),
                    child: Icon(categoryIcon(t.title), color: t.isIncome ? pal.green : pal.red, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t.title, style: TextStyle(color: pal.text, fontSize: 15, fontWeight: FontWeight.w600)),
                        Text('${fmtDate(t.date)} • ${t.isIncome ? 'Income' : 'Expense'}${t.subtitle.isEmpty ? '' : ' • ${t.subtitle}'}', style: TextStyle(color: pal.muted, fontSize: 12)),
                      ],
                    ),
                  ),
                  Text('${t.isIncome ? '+' : '-'}${fmtMoney(t.amount)}', style: TextStyle(color: t.isIncome ? pal.green : pal.red, fontSize: 15, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _chip(String label, int value) {
    final selected = filter == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: pal.accent,
      backgroundColor: pal.surface2,
      labelStyle: TextStyle(color: selected ? pal.onAccent : pal.muted),
      side: BorderSide.none,
      onSelected: (_) => setState(() => filter = value),
    );
  }

  Widget _stat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: pal.muted, fontSize: 12)),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(color: pal.text, fontSize: 18, fontWeight: FontWeight.bold)),
      ],
    );
  }
}
