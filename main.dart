import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:image_picker/image_picker.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

const purple = Color(0xFF8E44AD), pink = Color(0xFFF48FB1);
const groups = {
  'regional': ['التربية الإسلامية', 'اللغة العربية', 'اللغة الفرنسية'],
  'science': ['الرياضيات', 'الفيزياء والكيمياء', 'علوم المهندس', 'علوم الحياة والأرض'],
  'other': ['الاجتماعيات', 'اللغة الإنجليزية', 'الفلسفة', 'التربية البدنية'],
};
const fr = {
  'التربية الإسلامية': 'Éducation islamique', 'اللغة العربية': 'Arabe', 'اللغة الفرنسية': 'Français',
  'الرياضيات': 'Mathématiques', 'الفيزياء والكيمياء': 'Physique-chimie', 'علوم المهندس': "Sciences de l’ingénieur",
  'علوم الحياة والأرض': 'SVT', 'الاجتماعيات': 'Histoire-géographie', 'اللغة الإنجليزية': 'Anglais',
  'الفلسفة': 'Philosophie', 'التربية البدنية': 'Éducation physique',
};
const words = {
  'regional': ['مواد الامتحان الجهوي', 'Matières du régional'], 'science': ['المواد العلمية', 'Matières scientifiques'],
  'other': ['مواد أخرى', 'Autres matières'], 'home': ['الصفحة الرئيسية', 'Accueil'], 'songs': ['الأغاني', 'Chansons'],
  'settings': ['الإعدادات', 'Paramètres'], 'title': ['العنوان', 'Titre'], 'note': ['الملاحظات', 'Notes'],
  'save': ['حفظ', 'Enregistrer'], 'saved': ['تم الحفظ بنجاح', 'Enregistré avec succès'], 'failed': ['تعذّر الحفظ', "Échec de l’enregistrement"],
  'delete': ['هل تريدين الحذف؟', 'Voulez-vous supprimer ?'], 'yes': ['نعم', 'Oui'], 'no': ['لا', 'Non'],
  'search': ['البحث بالعنوان', 'Rechercher par titre'], 'empty': ['لا يوجد شيء بعد', "Rien pour l’instant"],
  'gallery': ['صورة من المعرض', 'Image de la galerie'], 'camera': ['التقاط صورة', 'Prendre une photo'],
  'video': ['فيديو', 'Vidéo'], 'pdf': ['ملف PDF', 'Fichier PDF'], 'file': ['ملف آخر', 'Autre fichier'],
  'open': ['فتح بتطبيق آخر', 'Ouvrir avec une autre application'], 'dark': ['الوضع الليلي', 'Mode sombre'],
  'music': ['موسيقى هادئة في الخلفية', 'Musique douce en fond'], 'volume': ['مستوى الصوت', 'Volume'],
  'bg': ['تغيير الخلفية', "Changer l’arrière-plan"], 'reset': ['الخلفية الأصلية', "Arrière-plan d’origine"],
  'lang': ['اللغة', 'Langue'], 'by': ['هذا التطبيق من إعداد وداد الرمشاني 💜', 'Application réalisée par وداد الرمشاني 💜'],
};

late Directory dir;
Map<String, dynamic> db = {};
final ui = ValueNotifier(0);
final messenger = GlobalKey<ScaffoldMessengerState>();
final bgm = AudioPlayer(), songs = AudioPlayer();
String? playing;
List get items => db['items'];
String t(String k) => words[k]![db['lang'] == 'fr' ? 1 : 0];
String subjectName(String s) => db['lang'] == 'fr' ? fr[s]! : s;
File local(String name) => File('${dir.path}/$name');
String newId() => DateTime.now().microsecondsSinceEpoch.toString();
String ext(String p) => p.contains('.') ? p.split('.').last.toLowerCase() : 'bin';
String kind(String f) {
  final e = ext(f);
  if (['jpg', 'jpeg', 'png', 'webp', 'gif'].contains(e)) return 'image';
  if (['mp4', 'mov', '3gp', 'mkv', 'webm'].contains(e)) return 'video';
  if (['mp3', 'm4a', 'wav', 'ogg', 'aac', 'flac'].contains(e)) return 'audio';
  return ['pdf', 'txt'].contains(e) ? e : 'other';
}

bool save() {
  try {
    final tmp = local('data.tmp')..writeAsStringSync(jsonEncode(db), flush: true);
    tmp.renameSync(local('data.json').path);
    return true;
  } catch (_) {
    return false;
  }
}

void toast(String k) => messenger.currentState?.showSnackBar(SnackBar(content: Text(t(k))));
void refresh() => ui.value++;

// calm loop generated on the phone: no internet, no asset
Uint8List calmWav() {
  const rate = 22050, sec = 4;
  const chords = [[261.6, 329.6, 392.0], [220.0, 261.6, 329.6], [174.6, 220.0, 261.6], [196.0, 246.9, 293.7]];
  final n = rate * sec * chords.length, b = ByteData(44 + n * 2);
  void tag(int o, String s) {
    for (var i = 0; i < 4; i++) {
      b.setUint8(o + i, s.codeUnitAt(i));
    }
  }
  tag(0, 'RIFF'); b.setUint32(4, 36 + n * 2, Endian.little); tag(8, 'WAVE'); tag(12, 'fmt ');
  b.setUint32(16, 16, Endian.little); b.setUint16(20, 1, Endian.little); b.setUint16(22, 1, Endian.little);
  b.setUint32(24, rate, Endian.little); b.setUint32(28, rate * 2, Endian.little);
  b.setUint16(32, 2, Endian.little); b.setUint16(34, 16, Endian.little); tag(36, 'data'); b.setUint32(40, n * 2, Endian.little);
  for (var i = 0; i < n; i++) {
    final x = (i % (rate * sec)) / (rate * sec);
    var v = 0.0;
    for (final f in chords[i ~/ (rate * sec)]) {
      v += sin(2 * pi * f * i / rate);
    }
    b.setInt16(44 + i * 2, (v * sin(pi * x) * 5000).round(), Endian.little);
  }
  return b.buffer.asUint8List();
}

Future<void> music() async {
  if (db['music'] != true) return bgm.stop();
  final f = local('calm.wav');
  if (!f.existsSync()) f.writeAsBytesSync(calmWav());
  await bgm.setReleaseMode(ReleaseMode.loop);
  await bgm.play(DeviceFileSource(f.path), volume: (db['volume'] as num).toDouble());
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  dir = await getApplicationDocumentsDirectory();
  if (local('data.json').existsSync()) db = jsonDecode(local('data.json').readAsStringSync());
  // old data is kept as it is; only missing keys are added
  db.putIfAbsent('items', () => []);
  db.putIfAbsent('volume', () => 0.4);
  songs.onPlayerComplete.listen((_) {
    playing = null;
    refresh();
    music();
  });
  runApp(ValueListenableBuilder(
    valueListenable: ui,
    builder: (_, __, ___) {
      final base = ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: purple, secondary: pink, brightness: db['dark'] == true ? Brightness.dark : Brightness.light));
      const bold = TextStyle(fontWeight: FontWeight.w700);
      final x = base.textTheme;
      return MaterialApp(
        title: 'My Organizer',
        debugShowCheckedModeBanner: false,
        scaffoldMessengerKey: messenger,
        locale: Locale(db['lang'] ?? 'ar'),
        supportedLocales: const [Locale('ar'), Locale('fr')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: base.copyWith(
          textTheme: x.copyWith(bodyLarge: x.bodyLarge!.merge(bold), bodyMedium: x.bodyMedium!.merge(bold), titleMedium: x.titleMedium!.merge(bold), labelLarge: x.labelLarge!.merge(bold), labelMedium: x.labelMedium!.merge(bold)),
          appBarTheme: const AppBarTheme(backgroundColor: purple, foregroundColor: Colors.white, centerTitle: true),
        ),
        home: Home(),
      );
    },
  ));
  music();
}

Widget page(BuildContext c, String title, Widget body, {Widget? fab}) {
  final color = Theme.of(c).colorScheme.surface;
  final bg = db['bg'];
  return Container(
    decoration: BoxDecoration(color: color, image: bg == null ? null : DecorationImage(image: FileImage(local(bg)), fit: BoxFit.cover, colorFilter: ColorFilter.mode(color.withAlpha(170), BlendMode.srcOver))),
    child: Scaffold(backgroundColor: Colors.transparent, appBar: AppBar(title: FittedBox(child: Text(title))), body: body, floatingActionButton: fab),
  );
}

Future<bool> confirm(BuildContext c) async =>
    await showDialog<bool>(context: c, builder: (c) => AlertDialog(title: Text(t('delete')), actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t('no'))),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(t('yes'))),
        ])) ?? false;

Future<void> go(BuildContext c, Widget w) => Navigator.push(c, MaterialPageRoute(builder: (_) => w));

Future<void> remove(Map i) async {
  if (playing == i['id']) {
    await songs.stop();
    playing = null;
    music();
  }
  items.remove(i);
  save();
  if (local(i['file']).existsSync()) local(i['file']).deleteSync();
}

// copies the chosen file into the app, then saves its record
Future<Map?> store(String sec, String path, String name) async {
  try {
    final id = newId();
    final item = <String, dynamic>{'id': id, 'sec': sec, 'file': '$id.${ext(path)}', 'title': name, 'note': '', 'date': DateTime.now().toIso8601String().substring(0, 10), 'done': false};
    await File(path).copy(local(item['file']).path);
    items.add(item);
    if (!save()) throw Exception();
    return item;
  } catch (_) {
    toast('failed');
    return null;
  }
}

class Home extends StatefulWidget {
  Home({super.key});
  @override
  State<Home> createState() => _Home();
}

class _Home extends State<Home> {
  int tab = 0;
  late final AppLifecycleListener life;
  @override
  void initState() {
    super.initState();
    life = AppLifecycleListener(onHide: () => bgm.pause(), onShow: () {
      if (playing == null) music();
    });
  }

  @override
  void dispose() {
    life.dispose();
    super.dispose();
  }

  Widget book(String s, Color color) => Center(child: GestureDetector(
        onTap: () => go(context, Lessons(s)),
        child: Container(
          width: 210, height: 150, margin: const EdgeInsets.all(8), padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(14), boxShadow: const [BoxShadow(blurRadius: 6, color: Colors.black26)], border: const BorderDirectional(start: BorderSide(color: Colors.white70, width: 14))),
          child: Column(children: [
            Text(subjectName(s), textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
            const Spacer(),
            const Icon(Icons.menu_book, color: Colors.white, size: 44),
          ]),
        ),
      ));

  Widget settings() => page(context, t('settings'), ListView(padding: const EdgeInsets.all(12), children: [
        SwitchListTile(title: Text(t('music')), value: db['music'] == true, onChanged: (v) {
          db['music'] = v;
          save();
          if (playing == null) music();
          refresh();
        }),
        ListTile(title: Text(t('volume')), subtitle: Slider(value: (db['volume'] as num).toDouble(), onChanged: (v) {
          db['volume'] = v;
          bgm.setVolume(v);
          refresh();
        }, onChangeEnd: (_) => save())),
        ListTile(leading: const Icon(Icons.wallpaper), title: Text(t('bg')), onTap: () async {
          final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600);
          if (x == null) return;
          final name = 'bg_${newId()}.jpg';
          await File(x.path).copy(local(name).path);
          setBg(name);
        }),
        ListTile(leading: const Icon(Icons.restore), title: Text(t('reset')), onTap: () => setBg(null)),
        ListTile(title: Text(t('lang')), trailing: SegmentedButton<String>(
          segments: const [ButtonSegment(value: 'ar', label: Text('العربية')), ButtonSegment(value: 'fr', label: Text('Français'))],
          selected: {db['lang'] ?? 'ar'},
          onSelectionChanged: (v) {
            db['lang'] = v.first;
            save();
            refresh();
          },
        )),
        SwitchListTile(title: Text(t('dark')), value: db['dark'] == true, onChanged: (v) {
          db['dark'] = v;
          save();
          refresh();
        }),
        const SizedBox(height: 30),
        Text(t('by'), textAlign: TextAlign.center),
      ]));

  void setBg(String? name) {
    final old = db['bg'];
    db['bg'] = name;
    if (save()) toast('saved');
    if (old != null && local(old).existsSync()) local(old).deleteSync();
    refresh();
  }

  @override
  Widget build(BuildContext context) {
    final colors = {'regional': pink, 'science': purple, 'other': const Color(0xFF7E57C2)};
    final home = page(context, 'My Organizer - وداد الرمشاني', ListView(padding: const EdgeInsets.all(12), children: [
      for (final g in groups.entries) ...[
        Padding(padding: const EdgeInsets.all(8), child: Text(t(g.key), textAlign: TextAlign.center, style: const TextStyle(fontSize: 21, color: purple, fontWeight: FontWeight.w800))),
        for (final s in g.value) book(s, colors[g.key]!),
      ]
    ]));
    return Scaffold(
      body: [() => home, () => Songs(), settings][tab](),
      bottomNavigationBar: NavigationBar(selectedIndex: tab, onDestinationSelected: (i) => setState(() => tab = i), destinations: [
        NavigationDestination(icon: const Icon(Icons.home), label: t('home')),
        NavigationDestination(icon: const Icon(Icons.music_note), label: t('songs')),
        NavigationDestination(icon: const Icon(Icons.settings), label: t('settings')),
      ]),
    );
  }
}

class Lessons extends StatefulWidget {
  final String subject;
  const Lessons(this.subject, {super.key});
  @override
  State<Lessons> createState() => _Lessons();
}

class _Lessons extends State<Lessons> {
  String q = '';
  Future<void> add() async {
    final k = await showModalBottomSheet<String>(context: context, builder: (c) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
          for (final k in ['gallery', 'camera', 'video', 'pdf', 'file']) ListTile(title: Text(t(k)), onTap: () => Navigator.pop(c, k)),
        ])));
    if (k == null) return;
    String? path;
    if (k == 'gallery' || k == 'camera') {
      path = (await ImagePicker().pickImage(source: k == 'camera' ? ImageSource.camera : ImageSource.gallery, imageQuality: 85, maxWidth: 2400))?.path;
    } else {
      final f = await FilePicker.pickFile(type: k == 'video' ? FileType.video : k == 'pdf' ? FileType.custom : FileType.any, allowedExtensions: k == 'pdf' ? ['pdf'] : null);
      path = f?.path;
    }
    if (path == null) return;
    final item = await store('all|${widget.subject}', path, '');
    if (item == null || !mounted) return;
    await go(context, Edit(item));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    // also shows lessons saved by the old version (inside years)
    final list = items.where((i) => i['sec'].endsWith('|${widget.subject}') && i['title'].toLowerCase().contains(q.toLowerCase())).toList()
      ..sort((a, b) => a['title'].compareTo(b['title']) as int);
    const icons = {'image': Icons.image, 'video': Icons.movie, 'pdf': Icons.picture_as_pdf, 'audio': Icons.audiotrack};
    return page(context, subjectName(widget.subject), Column(children: [
      Padding(padding: const EdgeInsets.all(8), child: TextField(decoration: InputDecoration(labelText: t('search'), prefixIcon: const Icon(Icons.search), border: const OutlineInputBorder()), onChanged: (v) => setState(() => q = v))),
      Expanded(child: list.isEmpty ? Center(child: Text(t('empty'))) : ListView(padding: const EdgeInsets.only(bottom: 80), children: [
        for (final i in list)
          Card(child: ListTile(
            leading: kind(i['file']) == 'image' ? Image.file(local(i['file']), width: 56, height: 56, fit: BoxFit.cover, cacheWidth: 150) : Icon(icons[kind(i['file'])] ?? Icons.insert_drive_file, color: purple, size: 36),
            title: Text(i['title'].isEmpty ? i['date'] : i['title']),
            subtitle: Text(i['note'], maxLines: 1, overflow: TextOverflow.ellipsis),
            onTap: () async {
              await go(context, Viewer(i));
              if (mounted) setState(() {});
            },
          )),
      ])),
    ]), fab: FloatingActionButton(onPressed: add, child: const Icon(Icons.add)));
  }
}

class Edit extends StatefulWidget {
  final Map item;
  const Edit(this.item, {super.key});
  @override
  State<Edit> createState() => _Edit();
}

class _Edit extends State<Edit> {
  late final title = TextEditingController(text: widget.item['title']);
  late final note = TextEditingController(text: widget.item['note']);
  @override
  void dispose() {
    title.dispose();
    note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => page(context, t('title'), ListView(padding: const EdgeInsets.all(16), children: [
        TextField(controller: title, decoration: InputDecoration(labelText: t('title'))),
        TextField(controller: note, maxLines: 6, decoration: InputDecoration(labelText: t('note'))),
        const SizedBox(height: 16),
        FilledButton(onPressed: () {
          widget.item['title'] = title.text.trim();
          widget.item['note'] = note.text;
          final ok = save();
          toast(ok ? 'saved' : 'failed');
          if (ok) Navigator.pop(context);
        }, child: Text(t('save'))),
      ]));
}

class Viewer extends StatefulWidget {
  final Map item;
  const Viewer(this.item, {super.key});
  @override
  State<Viewer> createState() => _Viewer();
}

class _Viewer extends State<Viewer> {
  VideoPlayerController? video;
  File get file => local(widget.item['file']);
  String get type => kind(widget.item['file']);
  @override
  void initState() {
    super.initState();
    if (type == 'video' || type == 'audio') {
      bgm.pause();
      songs.pause();
      playing = null;
      video = VideoPlayerController.file(file);
      video!.initialize().then((_) {
        if (mounted) setState(() {});
      }).catchError((_) {});
      video!.addListener(() {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    video?.dispose();
    if (video != null) music();
    super.dispose();
  }

  Widget content() {
    if (type == 'image') return InteractiveViewer(maxScale: 6, child: Center(child: Image.file(file)));
    if (type == 'pdf') return PDFView(filePath: file.path);
    if (type == 'txt') return SingleChildScrollView(padding: const EdgeInsets.all(16), child: Text(utf8.decode(file.readAsBytesSync(), allowMalformed: true)));
    final v = video;
    if (v != null) {
      return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        if (type == 'video' && v.value.isInitialized) Flexible(child: AspectRatio(aspectRatio: v.value.aspectRatio, child: VideoPlayer(v))),
        VideoProgressIndicator(v, allowScrubbing: true),
        IconButton(iconSize: 56, icon: Icon(v.value.isPlaying ? Icons.pause_circle : Icons.play_circle), onPressed: () => v.value.isPlaying ? v.pause() : v.play()),
      ]);
    }
    return Center(child: FilledButton(onPressed: () => OpenFilex.open(file.path), child: Text(t('open'))));
  }

  @override
  Widget build(BuildContext context) => page(context, widget.item['title'], Column(children: [
        Expanded(child: content()),
        if (widget.item['note'] != '') ConstrainedBox(constraints: const BoxConstraints(maxHeight: 130), child: SingleChildScrollView(padding: const EdgeInsets.all(10), child: Text(widget.item['note']))),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          IconButton(icon: const Icon(Icons.edit), onPressed: () async {
            await go(context, Edit(widget.item));
            if (mounted) setState(() {});
          }),
          IconButton(icon: const Icon(Icons.delete), onPressed: () async {
            if (!await confirm(context)) return;
            video?.pause();
            await remove(widget.item);
            if (context.mounted) Navigator.pop(context);
          }),
        ]),
      ]));
}

class Songs extends StatefulWidget {
  Songs({super.key});
  @override
  State<Songs> createState() => _Songs();
}

class _Songs extends State<Songs> {
  Future<void> toggle(Map s) async {
    if (playing == s['id']) {
      playing = null;
      await songs.pause();
      music();
    } else {
      playing = s['id'];
      await bgm.pause();
      await songs.play(DeviceFileSource(local(s['file']).path));
    }
    refresh();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final list = items.where((i) => i['sec'] == 'song').toList();
    return page(context, t('songs'), list.isEmpty ? Center(child: Text(t('empty'))) : ListView(padding: const EdgeInsets.only(bottom: 80), children: [
      for (final s in list)
        Card(child: ListTile(
          leading: Icon(playing == s['id'] ? Icons.pause_circle : Icons.play_circle, color: purple, size: 40),
          title: Text(s['title']),
          subtitle: Text(s['note'], maxLines: 1),
          onTap: () => toggle(s),
          trailing: PopupMenuButton<String>(
            onSelected: (v) async {
              if (v == 'edit') {
                await go(context, Edit(s));
              } else if (await confirm(context)) {
                await remove(s);
              }
              if (mounted) setState(() {});
            },
            itemBuilder: (_) => const [PopupMenuItem(value: 'edit', child: Icon(Icons.edit)), PopupMenuItem(value: 'del', child: Icon(Icons.delete))],
          ),
        )),
    ]), fab: FloatingActionButton(child: const Icon(Icons.library_music), onPressed: () async {
      final f = await FilePicker.pickFile(type: FileType.audio);
      final path = f?.path;
      if (path == null) return;
      await store('song', path, f!.name);
      if (mounted) setState(() {});
    }));
  }
}
