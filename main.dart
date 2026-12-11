import 'dart:math' as math;
import 'package:flutter/material.dart';

void main() => runApp(const MyBudgetApp());

const emerald = Color(0xFF38BFA0), bg = Color(0xFF101713), panel = Color(0xFF1B2922), muted = Color(0xFF9AAEA4);
const chartColors = [emerald, Color(0xFF8B7CF6), Color(0xFFFFB86B), Color(0xFF56A8E8), Color(0xFFE879A5), Color(0xFFB7D66B), Color(0xFF58C7CF)];

class MyBudgetApp extends StatelessWidget {
  const MyBudgetApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'مصروفي',
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          scaffoldBackgroundColor: bg,
          colorScheme: ColorScheme.fromSeed(seedColor: emerald, brightness: Brightness.dark, surface: panel),
          appBarTheme: const AppBarTheme(backgroundColor: bg, centerTitle: true, elevation: 0),
          cardTheme: CardThemeData(color: panel, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Color(0xFF293B31)))),
          inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: const Color(0xFF17231D), border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none)),
        ),
        home: const BudgetApp(),
      );
}

class BudgetApp extends StatefulWidget {
  const BudgetApp({super.key});
  @override
  State<BudgetApp> createState() => _BudgetAppState();
}

class _BudgetAppState extends State<BudgetApp> {
  int page = 0;
  String currency = 'IQD';
  final currencies = const {'IQD': ['د.ع', '🇮🇶'], 'SAR': ['ر.س', '🇸🇦'], 'EGP': ['ج.م', '🇪🇬'], 'LBP': ['ل.ل', '🇱🇧']};
  final List<Map<String, dynamic>> deposits = [], plans = [], expenses = [], savings = [];
  final Map<String, double> savingGoals = {'IQD': 0, 'SAR': 0, 'EGP': 0, 'LBP': 0};
  final List<Map<String, dynamic>> challenges = [
    {'title': 'تحدي 7 أيام بدون كماليات', 'desc': 'ابتعدي عن شراء الأشياء غير الضرورية لمدة أسبوع.', 'duration': '7 أيام', 'done': 0, 'target': 7, 'joined': false},
    {'title': 'تحدي الادخار الشهري', 'desc': 'حددي مبلغاً واعملي على ادخاره خلال 30 يوماً.', 'duration': '30 يوماً', 'done': 0, 'target': 30, 'joined': false},
  ];

  String get symbol => currencies[currency]![0];
  List<Map<String, dynamic>> byCurr(List<Map<String, dynamic>> l) => l.where((e) => e['currency'] == currency).toList();
  double sumOf(List<Map<String, dynamic>> l) => byCurr(l).fold(0.0, (s, e) => s + (e['amount'] as double));
  double get balance => sumOf(deposits) - sumOf(expenses);
  double get totalSpent => sumOf(expenses);
  double get saved => sumOf(savings);
  double get savingGoal => savingGoals[currency] ?? 0;
  double get totalPlanned => sumOf(plans);
  double get remainingPlans => byCurr(plans).fold(0.0, (s, p) => s + math.max(0.0, (p['amount'] as double) - (p['spent'] as double)));

  String money(double n) => '${n.toStringAsFixed(0)} $symbol';
  String fDate(DateTime d) => '${d.day}/${d.month}/${d.year}';
  void toast(String t) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t), behavior: SnackBarBehavior.floating));

  Future<T?> dlg<T>(String title, String label, {String? init, bool num = false}) async {
    final c = TextEditingController(text: init ?? '');
    final res = await showDialog<T>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: c,
          autofocus: true,
          keyboardType: num ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
          decoration: InputDecoration(labelText: num ? '$label ($symbol)' : label),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(
            onPressed: () {
              final t = c.text.trim();
              if (num) {
                final n = double.tryParse(t);
                if (n != null && n > 0) Navigator.pop(ctx, n as T);
              } else if (t.isNotEmpty) {
                Navigator.pop(ctx, t as T);
              }
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    Future.delayed(const Duration(milliseconds: 300), c.dispose);
    return res;
  }

  void updPlan(String cat, double delta) {
    if (cat == 'بدون تصنيف') return;
    final found = byCurr(plans).where((x) => x['name'] == cat).toList();
    if (found.isNotEmpty) {
      found.first['spent'] = math.max(0.0, (found.first['spent'] as double) + delta);
    }
  }

  Future<void> addDeposit() async {
    final n = await dlg<double>('إضافة رصيد', 'المبلغ', num: true);
    if (n == null) return;
    setState(() => deposits.insert(0, {'amount': n, 'currency': currency, 'date': DateTime.now()}));
    toast(n <= 1000 && currency == 'IQD' ? 'شدعوة هالكد غني؟🙂' : 'تمت إضافة الرصيد');
  }

  Future<void> planAct([Map<String, dynamic>? p]) async {
    final name = await dlg<String>(p == null ? 'غرض جديد' : 'تعديل اسم الغرض', 'اسم الغرض', init: p?['name'] as String?);
    if (name == null) return;
    final n = await dlg<double>(p == null ? 'المبلغ المخصص' : 'تعديل المبلغ المخصص', 'المبلغ', init: p?['amount']?.toString(), num: true);
    if (n == null) return;
    setState(() {
      if (p == null) {
        plans.add({'name': name, 'amount': n, 'spent': 0.0, 'currency': currency});
      } else {
        p['name'] = name;
        p['amount'] = n;
      }
    });
    if (p == null) toast('تمت إضافة الغرض إلى خطتك');
  }

  Future<void> addExpense() async {
    final name = await dlg<String>('مصروف جديد', 'اسم المصروف');
    if (name == null) return;
    final n = await dlg<double>('قيمة المصروف', 'المبلغ', num: true);
    if (n == null) return;
    if (n > balance) return toast('الرصيد غير كافٍ');

    final currPlans = byCurr(plans);
    String? sel = currPlans.isNotEmpty ? currPlans.first['name'] as String : null;
    final choice = await showDialog<String?>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تصنيف المصروف'),
        content: DropdownButtonFormField<String?>(
          value: sel,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'الغرض'),
          items: [
            const DropdownMenuItem<String?>(value: null, child: Text('بدون تصنيف')),
            ...currPlans.map((p) => DropdownMenuItem<String?>(value: p['name'] as String, child: Text(p['name'] as String))),
          ],
          onChanged: (v) => sel = v,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, sel ?? ''), child: const Text('متابعة')),
        ],
      ),
    );
    if (choice == null) return;
    final cat = choice.isEmpty ? 'بدون تصنيف' : choice;
    setState(() {
      expenses.insert(0, {'name': name, 'amount': n, 'category': cat, 'currency': currency, 'date': DateTime.now()});
      updPlan(cat, n);
    });
    toast('تم تسجيل المصروف');
  }

  Future<void> editExpense(Map<String, dynamic> e) async {
    final name = await dlg<String>('تعديل المصروف', 'اسم المصروف', init: e['name'] as String);
    if (name == null) return;
    final n = await dlg<double>('تعديل قيمة المصروف', 'المبلغ', init: e['amount'].toString(), num: true);
    if (n == null) return;
    if (n - (e['amount'] as double) > balance) return toast('الرصيد غير كافٍ لهذا التعديل');
    setState(() {
      updPlan(e['category'] as String, n - (e['amount'] as double));
      e['name'] = name;
      e['amount'] = n;
    });
  }

  Future<void> assistant() async {
    final c = TextEditingController();
    String ans = 'أهلاً بك! اسأليني عن رصيدك أو مصروفاتك أو الادخار.';
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, ref) => AlertDialog(
          title: const Row(children: [Icon(Icons.auto_awesome, color: emerald), SizedBox(width: 8), Text('المساعد المالي')]),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: double.infinity, padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)), child: Text(ans)),
                const SizedBox(height: 12),
                TextField(controller: c, decoration: const InputDecoration(hintText: 'مثلاً: حلل مصروفاتي')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إغلاق')),
            FilledButton(
              onPressed: () => ref(() {
                final q = c.text.trim();
                if (q.contains('مصروف') || q.contains('صرف')) {
                  final t = catTotals().entries.toList()..sort((a, b) => b.value.compareTo(a.value));
                  ans = t.isEmpty ? 'ما عندج مصروفات مسجلة حالياً.' : 'أكثر تصنيف صرفتِ عليه: ${t.first.key}\nالمبلغ: ${money(t.first.value)}\nإجمالي الصرف: ${money(totalSpent)}';
                } else if (q.contains('ادخار') || q.contains('وفر')) {
                  ans = 'مدخراتك الحالية: ${money(saved)}\nنصيحتي: خصصي مبلغاً ثابتاً للادخار قبل المصروفات الثانوية.';
                } else {
                  ans = 'رصيدك الحالي: ${money(balance)}\nإجمالي المصروفات: ${money(totalSpent)}\nمدخراتك: ${money(saved)}\nالمتبقي من الخطط: ${money(remainingPlans)}\nابدئي بالضروريات ثم الادخار والطوارئ.';
                }
                c.clear();
              }),
              child: const Text('إرسال'),
            ),
          ],
        ),
      ),
    );
    Future.delayed(const Duration(milliseconds: 300), c.dispose);
  }

  Map<String, double> catTotals() {
    final m = <String, double>{};
    for (final e in byCurr(expenses)) {

final k = e['category'] as String;
m[k] = (m[k] ?? 0) + (e['amount'] as double);
}
return m;
}
Widget hdr(String t, IconData i) => Padding(
padding: const EdgeInsets.only(bottom: 14),
child: Row(children: [Icon(i, color: emerald), const SizedBox(width: 9), Text(t, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold))]),
);
Widget row(String t, String v) => Padding(
padding: const EdgeInsets.symmetric(vertical: 6),
child: Row(children: [Expanded(child: Text(t, style: const TextStyle(color: muted))), Text(v, style: const TextStyle(fontWeight: FontWeight.bold))]),
);
Widget btn(String l, IconData i, VoidCallback f) => SizedBox(
width: double.infinity,
child: FilledButton.icon(
onPressed: f,
icon: Icon(i),
label: Text(l),
style: FilledButton.styleFrom(backgroundColor: emerald, foregroundColor: const Color(0xFF06251D), padding: const EdgeInsets.symmetric(vertical: 14)),
),
);
Widget bar(double v, [double h = 8]) => LinearProgressIndicator(value: v.clamp(0.0, 1.0), minHeight: h, borderRadius: BorderRadius.circular(20), backgroundColor: Colors.white12, color: emerald);
Widget empty(String t) => Padding(padding: const EdgeInsets.all(22), child: Center(child: Text(t, style: const TextStyle(color: muted))));
Widget menu(VoidCallback ed, VoidCallback del, [Widget? child]) => PopupMenuButton(
onSelected: (v) => v == 'e' ? ed() : del(),
itemBuilder: (_) => const [PopupMenuItem(value: 'e', child: Text('تعديل')), PopupMenuItem(value: 'd', child: Text('حذف'))],
child: child,
);
Widget stat(String t, String v, IconData i, Color c) => Expanded(
child: Card(
child: Padding(
padding: const EdgeInsets.all(14),
child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
Icon(i, color: c),
const SizedBox(height: 9),
Text(t, style: const TextStyle(color: muted, fontSize: 12)),
const SizedBox(height: 5),
FittedBox(fit: BoxFit.scaleDown, child: Text(v, style: const TextStyle(fontWeight: FontWeight.bold))),
]),
),
),
);
Widget qTile(String t, String s, IconData i, VoidCallback f) => Card(
child: ListTile(
leading: CircleAvatar(backgroundColor: const Color(0xFF244638), child: Icon(i, color: emerald)),
title: Text(t, style: const TextStyle(fontWeight: FontWeight.w600)),
subtitle: Text(s, style: const TextStyle(color: muted)),
trailing: const Icon(Icons.chevron_right),
onTap: f,
),
);
Widget recCard(Map<String, dynamic> x, List<Map<String, dynamic>> list, IconData i, String sub, String edTitle) => Card(
child: ListTile(
leading: Icon(i, color: emerald),
title: Text(money(x['amount'] as double)),
subtitle: Text(sub),
trailing: menu(() async {
final n = await dlg(edTitle, 'المبلغ', init: x['amount'].toString(), num: true);
if (n != null) setState(() => x['amount'] = n);
}, () {
setState(() => list.remove(x));
toast('تم حذف العملية');
}),
),
);
Widget homePage() => ListView(
padding: const EdgeInsets.all(16),
children: [
Container(
padding: const EdgeInsets.all(22),
decoration: BoxDecoration(
gradient: const LinearGradient(colors: [Color(0xFF176B52), Color(0xFF203B30)], begin: Alignment.topLeft, end: Alignment.bottomRight),
borderRadius: BorderRadius.circular(24),
boxShadow: const [BoxShadow(color: Color(0x3316C79A), blurRadius: 20)],
),
child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
const Text('إجمالي رصيدك', style: TextStyle(color: Colors.white70)),
const SizedBox(height: 8),
Text(money(balance), style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: Colors.white)),
const SizedBox(height: 18),
OutlinedButton.icon(onPressed: addDeposit, icon: const Icon(Icons.add), label: const Text('إضافة رصيد'), style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white54))),
]),
),
const SizedBox(height: 14),
Row(children: [stat('المصروفات', money(totalSpent), Icons.shopping_bag_outlined, Colors.orangeAccent), const SizedBox(width: 10), stat('المخطط', money(totalPlanned), Icons.event_note, Colors.lightBlueAccent)]),
Row(children: [stat('متبقي الخطط', money(remainingPlans), Icons.account_balance_wallet_outlined, Colors.amber), const SizedBox(width: 10), stat('المدخرات', money(saved), Icons.savings_outlined, emerald)]),
const SizedBox(height: 12),
hdr('الوصول السريع', Icons.bolt),
qTile('خطتي المالية', 'رتبي أغراضك ومبالغك', Icons.assignment_outlined, () => setState(() => page = 1)),
qTile('المصروفات والتحليل', 'شاهدي أين تذهب أموالك', Icons.pie_chart_outline, () => setState(() => page = 2)),
qTile('تحديات التوفير', 'وفري بطريقة ممتعة', Icons.emoji_events_outlined, () => setState(() => page = 3)),
qTile('المساعد المالي', 'معلومات ونصائح عن ميزانيتك', Icons.auto_awesome, assistant),
],
);
Widget plansPage() {
final list = byCurr(plans);
return ListView(
padding: const EdgeInsets.all(16),
children: [
hdr('خطتي المالية', Icons.assignment_outlined),
Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(children: [row('الرصيد الحالي', money(balance)), row('إجمالي المبالغ المخططة', money(totalPlanned)), row('المتبقي من الأغراض', money(remainingPlans)), const SizedBox(height: 8), bar(totalPlanned == 0 ? 0 : totalSpent / totalPlanned)]))),
const SizedBox(height: 12),
btn('إضافة غرض للخطة', Icons.add, () => planAct()),
const SizedBox(height: 10),
if (list.isEmpty) empty('ما ضفتي أغراض لخطتك بعد'),
...list.map((p) {
final a = p['amount'] as double, s = p['spent'] as double;
return Card(
child: Padding(
padding: const EdgeInsets.all(15),
child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
Row(children: [
Expanded(child: Text(p['name'] as String, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
IconButton(onPressed: () => planAct(p), icon: const Icon(Icons.edit_outlined, color: emerald)),
IconButton(onPressed: () => setState(() => plans.remove(p)), icon: const Icon(Icons.delete_outline, color: Colors.redAccent)),
]),
row('المبلغ المخصص', money(a)),
row('المصروف', money(s)),
row('المتبقي', money(math.max(0, a - s))),
const SizedBox(height: 7),
bar(a == 0 ? 0 : s / a, 7),
]),
),
);
}),
],
);
}
Widget expensePage() {
final totals = catTotals(), list = byCurr(expenses);
return ListView(
padding: const EdgeInsets.all(16),
children: [
hdr('تحليل المصروفات', Icons.pie_chart_outline),
Card(
child: Padding(
padding: const EdgeInsets.all(16),
child: Column(children: [
row('إجمالي المصروفات', money(totalSpent)),
if (totals.isEmpty)
empty('سجلي مصروفاتك حتى يظهر الرسم البياني.')
else ...[
SizedBox(
height: 210,
child: CustomPaint(
painter: PieChartPainter(totals.values.toList()),
child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [const Text('إجمالي الصرف', style: TextStyle(color: muted, fontSize: 12)), Text(money(totalSpent), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17))])),
),
),
const SizedBox(height: 10),
...totals.entries.toList().asMap().entries.map((entry) {
final i = entry.key, e = entry.value, pct = totalSpent == 0 ? 0 : e.value / totalSpent * 100;
return Padding(
padding: const EdgeInsets.symmetric(vertical: 5),
child: Row(children: [
Container(width: 11, height: 11, decoration: BoxDecoration(color: chartColors[i % chartColors.length], shape: BoxShape.circle)),
const SizedBox(width: 8),
Expanded(child: Text(e.key)),
Text('${pct.toStringAsFixed(1)}%', style: const TextStyle(color: emerald, fontWeight: FontWeight.bold)),
const SizedBox(width: 10),
Text(money(e.value)),
]),
);
}),
],
]),
),
),
const SizedBox(height: 12),
btn('تسجيل مصروف جديد', Icons.add, addExpense),
const SizedBox(height: 12),
hdr('سجل العمليات', Icons.receipt_long),
if (list.isEmpty) empty('لا توجد مصروفات مسجلة'),
...list.map((e) => Card(
child: ListTile(
leading: const CircleAvatar(backgroundColor: Color(0xFF49352C), child: Icon(Icons.shopping_bag_outlined, color: Colors.orangeAccent)),
title: Text(e['name'] as String),
subtitle: Text('${e['category']} • ${fDate(e['date'] as DateTime)}'),
trailing: menu(
() => editExpense(e),
() {
setState(() {
updPlan(e['category'] as String, -(e['amount'] as double));
expenses.remove(e);
});
toast('تم حذف المصروف وإرجاع قيمته إلى الرصيد');
},
Column(mainAxisAlignment: MainAxisAlignment.center, children: [Text(money(e['amount'] as double), style: const TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold)), const Icon(Icons.more_horiz, color: muted)]),
),
),
)),
],
);
}
Widget challengesPage() => ListView(
padding: const EdgeInsets.all(16),
children: [
hdr('تحديات التوفير', Icons.emoji_events_outlined),
const Text('اختاري تحدياً وابدئي خطوة صغيرة نحو إدارة أفضل لأموالك.', style: TextStyle(color: muted, height: 1.5)),
const SizedBox(height: 14),
...challenges.map((c) => Card(
child: Padding(
padding: const EdgeInsets.all(16),
child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
Row(children: [const CircleAvatar(backgroundColor: Color(0xFF244638), child: Icon(Icons.flag_outlined, color: emerald)), const SizedBox(width: 10), Expanded(child: Text(c['title'] as String, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)))]),
const SizedBox(height: 10),
Text(c['desc'] as String, style: const TextStyle(color: muted, height: 1.5)),
const SizedBox(height: 12),
row('المدة', c['duration'] as String),
if (c['joined'] == true) ...[
row('الأيام المنجزة', '${c['done']} من ${c['target']}'),
bar((c['done'] as int) / (c['target'] as int), 7),
const SizedBox(height: 10),
Row(children: [
Expanded(child: OutlinedButton(onPressed: () => setState(() => c['done'] = math.max(0, (c['done'] as int) - 1)), child: const Text('تراجع يوم'))),
const SizedBox(width: 8),
Expanded(
child: FilledButton(
onPressed: (c['done'] as int) >= (c['target'] as int)
? null
: () {
setState(() => c['done'] = (c['done'] as int) + 1);
if (c['done'] == c['target']) toast('أحسنتِ! أكملتِ التحدي 🎉');
},
child: const Text('أنجزت يوماً'),
),
),
]),
] else
SizedBox(width: double.infinity, child: FilledButton(onPressed: () => setState(() => c['joined'] = true), child: const Text('ابدئي التحدي'))),
]),
),
)),
Card(
child: Padding(
padding: const EdgeInsets.all(16),
child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
const Text('تحدي خاص بكِ', style: TextStyle(fontWeight: FontWeight.bold)),
const SizedBox(height: 6),
const Text('تقدرين تضيفين هدف ادخار شهري من صفحة التجميع.', style: TextStyle(color: muted)),
const SizedBox(height: 10),
FilledButton.tonalIcon(onPressed: () => setState(() => page = 4), icon: const Icon(Icons.savings_outlined), label: const Text('الانتقال إلى التجميع')),
]),
),
),
],
);
Widget savingPage() {
final savList = byCurr(savings);
return ListView(
padding: const EdgeInsets.all(16),
children: [
hdr('تجميع المبالغ', Icons.savings_outlined),
Container(
padding: const EdgeInsets.all(22),
decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF176B52), Color(0xFF203B30)]), borderRadius: BorderRadius.circular(22)),
child: Column(children: [const Icon(Icons.savings_outlined, size: 42, color: Colors.white), const SizedBox(height: 10), const Text('إجمالي مدخراتك', style: TextStyle(color: Colors.white70)), Text(money(saved), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold))]),
),
const SizedBox(height: 12),
Card(
child: Padding(
padding: const EdgeInsets.all(16),
child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
row('هدف الادخار', savingGoal > 0 ? money(savingGoal) : 'لم يُحدد بعد'),
row('المبلغ المتبقي', money(math.max(0, savingGoal - saved))),
const SizedBox(height: 8),
bar(savingGoal <= 0 ? 0 : saved / savingGoal),
const SizedBox(height: 10),
SizedBox(
width: double.infinity,
child: OutlinedButton.icon(
onPressed: () async {
final n = await dlg('تحديد هدف الادخار الشهري', 'المبلغ المطلوب', init: savingGoal > 0 ? savingGoal.toString() : null, num: true);
if (n == null) return;
setState(() => savingGoals[currency] = n);
toast('تم حفظ هدف الادخار');
},
icon: const Icon(Icons.flag_outlined),
label: const Text('تحديد / تعديل هدف الادخار'),
),
),
]),
),
),
const SizedBox(height: 12),
btn('إضافة مبلغ للادخار', Icons.add, () async {
final n = await dlg('إضافة مبلغ للادخار', 'المبلغ', num: true);
if (n == null) return;
setState(() => savings.insert(0, {'amount': n, 'currency': currency, 'date': DateTime.now()}));
toast('تمت إضافة المبلغ إلى مدخراتك');
}),
const SizedBox(height: 12),
hdr('سجل الادخار', Icons.history),
if (savList.isEmpty) empty('لم تضيفي مبالغ للادخار بعد'),
...savList.map((s) => recCard(s, savings, Icons.savings, fDate(s['date'] as DateTime), 'تعديل مبلغ الادخار')),
const SizedBox(height: 14),
hdr('إيداعات الرصيد', Icons.account_balance_wallet_outlined),
...byCurr(deposits).map((d) => recCard(d, deposits, Icons.add_circle_outline, 'إيداع رصيد', 'تعديل الإيداع')),
],
);
}
@override
Widget build(BuildContext context) => Scaffold(
appBar: AppBar(
title: const Text('مصروفي', style: TextStyle(fontWeight: FontWeight.bold)),
actions: [
DropdownButtonHideUnderline(
child: DropdownButton(
value: currency,
items: currencies.entries.map((e) => DropdownMenuItem(value: e.key, child: Text('${e.value[1]} ${e.key}', style: const TextStyle(fontSize: 13)))).toList(),
onChanged: (v) => v != null ? setState(() => currency = v) : null,
),
),
const SizedBox(width: 10),
],
),
body: IndexedStack(index: page, children: [homePage(), plansPage(), expensePage(), challengesPage(), savingPage()]),
floatingActionButton: FloatingActionButton(backgroundColor: emerald, foregroundColor: const Color(0xFF06251D), onPressed: assistant, child: const Icon(Icons.auto_awesome)),
bottomNavigationBar: NavigationBar(
backgroundColor: const Color(0xFF17231D),
indicatorColor: const Color(0xFF285443),
selectedIndex: page,
onDestinationSelected: (i) => setState(() => page = i),
destinations: const [
NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'الرئيسية'),
NavigationDestination(icon: Icon(Icons.assignment_outlined), selectedIcon: Icon(Icons.assignment), label: 'الخطة'),
NavigationDestination(icon: Icon(Icons.pie_chart_outline), selectedIcon: Icon(Icons.pie_chart), label: 'المصروفات'),
NavigationDestination(icon: Icon(Icons.emoji_events_outlined), selectedIcon: Icon(Icons.emoji_events), label: 'التحديات'),
NavigationDestination(icon: Icon(Icons.savings_outlined), selectedIcon: Icon(Icons.savings), label: 'التجميع'),
],
),
);
}
class PieChartPainter extends CustomPainter {
final List values;
PieChartPainter(this.values);
@override
void paint(Canvas canvas, Size size) {
final total = values.fold(0.0, (a, b) => a + b);
if (total <= 0) return;
final center = Offset(size.width / 2, size.height / 2), radius = math.min(size.width, size.height) * 0.43;
var start = -math.pi / 2;
for (var i = 0; i < values.length; i++) {
final sweep = values[i] / total * math.pi * 2;
canvas.drawArc(
Rect.fromCircle(center: center, radius: radius),
start,
sweep,
false,
Paint()..color = chartColors[i % chartColors.length]..style = PaintingStyle.stroke..strokeWidth = 30,
);
start += sweep;
}
}
@override
bool shouldRepaint(covariant PieChartPainter old) => old.values != values;
}