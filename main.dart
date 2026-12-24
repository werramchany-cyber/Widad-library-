import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

const purple = Color(0xFF8E44AD), pink = Color(0xFFF48FB1);
const subjects = {
  'مواد الجهوي': ['التربية الإسلامية', 'اللغة العربية', 'اللغة الفرنسية'],
  'المواد العلمية': ['الفيزياء والكيمياء', 'علوم المهندس', 'الرياضيات', 'علوم الحياة والأرض'],
  'مواد أخرى': ['الفلسفة', 'الاجتماعيات', 'اللغة الإنجليزية', 'التربية البدنية'],
};
late Directory dir;
Map<String, dynamic> db = {'years': [], 'items': [], 'dark': false};
final dark = ValueNotifier(false);
File get dbFile => File('${dir.path}/data.json');
File img(Map i) => File('${dir.path}/${i['file']}');
String newId() => DateTime.now().microsecondsSinceEpoch.toString();
void save() {
  final t = File('${dir.path}/data.tmp')..writeAsStringSync(jsonEncode(db), flush: true);
  t.renameSync(dbFile.path);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  dir = await getApplicationDocumentsDirectory();
  if (dbFile.existsSync()) db = jsonDecode(dbFile.readAsStringSync());
  dark.value = db['dark'] == true;
  runApp(ValueListenableBuilder(
    valueListenable: dark,
    builder: (_, d, __) => MaterialApp(
      title: 'مكتبة وداد',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: purple, secondary: pink, brightness: d ? Brightness.dark : Brightness.light),
        appBarTheme: const AppBarTheme(backgroundColor: purple, foregroundColor: Colors.white, centerTitle: true),
      ),
      home: const Home(),
    ),
  ));
}

Future<bool> confirm(BuildContext c, String q) async =>
    await showDialog<bool>(context: c, builder: (c) => AlertDialog(title: Text(q), actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('لا')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('نعم، امسح')),
        ])) ?? false;

void go(BuildContext c, Widget w) => Navigator.push(c, MaterialPageRoute(builder: (_) => w));

Widget tile(String title, IconData icon, VoidCallback tap, [VoidCallback? long]) => Card(
    child: ListTile(leading: Icon(icon, color: pink), title: Text(title), trailing: const Icon(Icons.chevron_right), onTap: tap, onLongPress: long));

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _Home();
}

class _Home extends State<Home> {
  int tab = 0;
  @override
  Widget build(BuildContext context) {
    final pages = [
      const Years(),
      const Gallery('book', 'الكتب', key: ValueKey('book'), reading: true),
      const Gallery('novel', 'الروايات', key: ValueKey('novel'), reading: true),
      const Gallery('mem', 'الذكريات', key: ValueKey('mem'), story: true),
      Scaffold(
        appBar: AppBar(title: const Text('الإعدادات')),
        body: ListView(children: [
          SwitchListTile(title: const Text('الوضع الليلي'), value: dark.value, onChanged: (v) {
            db['dark'] = dark.value = v;
            save();
          }),
          ListTile(title: const Text('عدد التصاور المحفوظة'), trailing: Text('${db['items'].length}')),
          const ListTile(subtitle: Text('كلشي محفوظ غير فهاد الهاتف. إلا مسحتي التطبيق، كيتمسحو التصاور.')),
        ]),
      ),
    ];
    const nav = {'مكتبتي': Icons.local_library, 'الكتب': Icons.menu_book, 'الروايات': Icons.auto_stories, 'الذكريات': Icons.favorite, 'الإعدادات': Icons.settings};
    return Scaffold(
      body: pages[tab],
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: [for (final e in nav.entries) NavigationDestination(icon: Icon(e.value), label: e.key)],
      ),
    );
  }
}

class Years extends StatefulWidget {
  const Years({super.key});
  @override
  State<Years> createState() => _Years();
}

class _Years extends State<Years> {
  Future<void> add() async {
    var name = '';
    final ok = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
          title: const Text('سنة جديدة'),
          content: TextField(autofocus: true, onChanged: (v) => name = v),
          actions: [FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('زيد'))],
        ));
    if (ok != true || name.trim().isEmpty) return;
    setState(() => db['years'].add({'id': newId(), 'name': name.trim()}));
    save();
  }

  Future<void> remove(Map y) async {
    if (!await confirm(context, 'تمسح "${y['name']}" وجميع التصاور ديالها؟')) return;
    final gone = db['items'].where((i) => i['sec'].startsWith('${y['id']}|')).toList();
    setState(() {
      db['years'].remove(y);
      db['items'].removeWhere(gone.contains);
    });
    save();
    for (final i in gone) {
      if (img(i).existsSync()) img(i).deleteSync();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('مكتبة وداد 🌸')),
        floatingActionButton: FloatingActionButton.extended(onPressed: add, icon: const Icon(Icons.add), label: const Text('سنة')),
        body: db['years'].isEmpty
            ? const Center(child: Text('زيدي أول سنة دراسية 💜'))
            : ListView(padding: const EdgeInsets.all(12), children: [
                for (final y in db['years'])
                  tile(y['name'], Icons.school, () => go(context, Subjects(y)), () => remove(y)),
                const Text('ضغطي مطولا على السنة باش تمسحيها', textAlign: TextAlign.center),
              ]),
      );
}

class Subjects extends StatelessWidget {
  final Map year;
  const Subjects(this.year, {super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(year['name'])),
        body: ListView(padding: const EdgeInsets.all(12), children: [
          for (final g in subjects.entries) ...[
            Padding(padding: const EdgeInsets.all(8), child: Text(g.key, style: const TextStyle(color: purple, fontWeight: FontWeight.bold, fontSize: 18))),
            for (final s in g.value) tile(s, Icons.folder, () => go(context, Gallery('${year['id']}|$s', s))),
          ]
        ]),
      );
}

class Gallery extends StatefulWidget {
  final String sec, title;
  final bool reading, story;
  const Gallery(this.sec, this.title, {super.key, this.reading = false, this.story = false});
  @override
  State<Gallery> createState() => _Gallery();
}

class _Gallery extends State<Gallery> {
  String q = '';
  Future<void> add() async {
    final src = await showModalBottomSheet<ImageSource>(context: context, builder: (c) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
          tile('من المعرض', Icons.photo, () => Navigator.pop(c, ImageSource.gallery)),
          tile('صوري بالكاميرا', Icons.camera_alt, () => Navigator.pop(c, ImageSource.camera)),
        ])));
    if (src == null) return;
    final x = await ImagePicker().pickImage(source: src, imageQuality: 85, maxWidth: 2400);
    if (x == null || !mounted) return;
    final item = {'id': newId(), 'sec': widget.sec, 'file': '${newId()}.jpg', 'title': '', 'date': DateTime.now().toIso8601String().substring(0, 10), 'note': '', 'done': false};
    await File(x.path).copy(img(item).path);
    db['items'].add(item);
    save();
    if (mounted) await edit(item);
  }

  Future<void> edit(Map i) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => Edit(i, widget.reading, widget.story)));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final list = db['items'].where((i) => i['sec'] == widget.sec && i['title'].toLowerCase().contains(q.toLowerCase())).toList().reversed.toList();
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      floatingActionButton: FloatingActionButton(onPressed: add, child: const Icon(Icons.add_a_photo)),
      body: Column(children: [
        Padding(padding: const EdgeInsets.all(8), child: TextField(decoration: const InputDecoration(hintText: 'قلبي بالعنوان', prefixIcon: Icon(Icons.search), border: OutlineInputBorder()), onChanged: (v) => setState(() => q = v))),
        Expanded(child: GridView.count(crossAxisCount: 2, childAspectRatio: .75, padding: const EdgeInsets.fromLTRB(8, 0, 8, 80), children: [
          for (final i in list)
            Card(clipBehavior: Clip.antiAlias, child: InkWell(
              onTap: () async {
                await Navigator.push(context, MaterialPageRoute(builder: (_) => Viewer(i, widget.reading, widget.story)));
                if (mounted) setState(() {});
              },
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Expanded(child: Image.file(img(i), fit: BoxFit.cover, cacheWidth: 500)),
                Padding(padding: const EdgeInsets.all(6), child: Text('${i['title']}\n${widget.reading ? (i['done'] ? 'قريتو ✅' : 'كنقرا فيه 📖') : i['date']}', maxLines: 2, overflow: TextOverflow.ellipsis)),
              ]),
            )),
        ])),
      ]),
    );
  }
}

class Edit extends StatefulWidget {
  final Map item;
  final bool reading, story;
  const Edit(this.item, this.reading, this.story, {super.key});
  @override
  State<Edit> createState() => _Edit();
}

class _Edit extends State<Edit> {
  Map get i => widget.item;
  late String title = i['title'], note = i['note'], date = i['date'];
  late bool done = i['done'];
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('المعلومات')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          TextFormField(initialValue: title, decoration: const InputDecoration(labelText: 'العنوان'), onChanged: (v) => title = v),
          if (!widget.reading)
            ListTile(leading: const Icon(Icons.calendar_today), title: Text(date), onTap: () async {
              final d = await showDatePicker(context: context, initialDate: DateTime.parse(date), firstDate: DateTime(2000), lastDate: DateTime(2100));
              if (d != null) setState(() => date = d.toIso8601String().substring(0, 10));
            }),
          if (widget.reading) SwitchListTile(title: const Text('قريتو؟'), subtitle: Text(done ? 'قريتو' : 'مازال كنقرا فيه'), value: done, onChanged: (v) => setState(() => done = v)),
          if (widget.reading || widget.story)
            TextFormField(initialValue: note, maxLines: 5, decoration: InputDecoration(labelText: widget.story ? 'شنو وقع فهاد النهار؟' : 'ملاحظاتي'), onChanged: (v) => note = v),
          const SizedBox(height: 16),
          FilledButton(onPressed: () {
            i.addAll({'title': title.trim(), 'note': note, 'date': date, 'done': done});
            save();
            Navigator.pop(context);
          }, child: const Text('حفظ 💜')),
        ]),
      );
}

class Viewer extends StatefulWidget {
  final Map item;
  final bool reading, story;
  const Viewer(this.item, this.reading, this.story, {super.key});
  @override
  State<Viewer> createState() => _Viewer();
}

class _Viewer extends State<Viewer> {
  Map get i => widget.item;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(i['title']), actions: [
          IconButton(icon: const Icon(Icons.edit), onPressed: () async {
            await Navigator.push(context, MaterialPageRoute(builder: (_) => Edit(i, widget.reading, widget.story)));
            if (mounted) setState(() {});
          }),
          IconButton(icon: const Icon(Icons.delete), onPressed: () async {
            if (!await confirm(context, 'تمسح هاد التصويرة؟') || !context.mounted) return;
            db['items'].remove(i);
            save();
            if (img(i).existsSync()) img(i).deleteSync();
            Navigator.pop(context);
          }),
        ]),
        body: Column(children: [
          Expanded(child: InteractiveViewer(maxScale: 6, child: Center(child: Image.file(img(i))))),
          if (i['note'] != '') ConstrainedBox(constraints: const BoxConstraints(maxHeight: 150), child: SingleChildScrollView(padding: const EdgeInsets.all(12), child: Text(i['note']))),
        ]),
      );
}
