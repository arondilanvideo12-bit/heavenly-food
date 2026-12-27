import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'plan.dart';

late SharedPreferences prefs;
final notes = FlutterLocalNotificationsPlugin();
String key(DateTime d) => 'done_${d.year}-${d.month}-${d.day}';

/// 8 PM reminders for the next 30 days, skipping days already read.
Future<void> remind() async {
  await notes.cancelAll();
  final now = DateTime.now();
  for (var i = 0; i < 30; i++) {
    final at = DateTime(now.year, now.month, now.day + i, 20);
    if (at.isBefore(now) || (prefs.getBool(key(at)) ?? false)) continue;
    await notes.zonedSchedule(i, 'Heavenly Food', 'இன்றைய வேத வாசிப்பு / Today\'s Bible reading',
        tz.TZDateTime.from(at, tz.UTC),
        const NotificationDetails(android: AndroidNotificationDetails('daily', 'Daily reading', importance: Importance.high)),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle);
  }
}

class Opt {
  Opt(this.voice, this.note);
  final Map<String, String>? voice;
  final String note;
}

class Bible {
  Bible(this.lang, this.title, this.books, this.data);
  final String lang, title;
  final List<String> books;
  final List data;
  bool get ta => lang == 'ta';
  int chapters(int b) => (data[b]['Chapter'] as List).length;
  List<String> verses(int b, int c) => [for (final v in data[b]['Chapter'][c - 1]['Verse']) v['Verse'] as String];
  String ref(int b, int c) => '${books[b]} $c';

  static Future<Bible> load(String lang) async {
    final raw = await rootBundle.loadString('assets/$lang.json');
    final data = jsonDecode(raw.replaceFirst('\uFEFF', ''))['Book'] as List;
    final ta = lang == 'ta';
    return Bible(lang, ta ? 'தமிழ் வேதாகமம்' : 'English Bible (KJV)', (ta ? taBooks : enBooks).split(','), data);
  }
}

const taBooks = 'ஆதியாகமம்,யாத்திராகமம்,லேவியராகமம்,எண்ணாகமம்,உபாகமம்,யோசுவா,நியாயாதிபதிகள்,ரூத்,1 சாமுவேல்,2 சாமுவேல்,1 இராஜாக்கள்,2 இராஜாக்கள்,1 நாளாகமம்,2 நாளாகமம்,எஸ்றா,நெகேமியா,எஸ்தர்,யோபு,சங்கீதம்,நீதிமொழிகள்,பிரசங்கி,உன்னதப்பாட்டு,ஏசாயா,எரேமியா,புலம்பல்,எசேக்கியேல்,தானியேல்,ஓசியா,யோவேல்,ஆமோஸ்,ஒபதியா,யோனா,மீகா,நாகூம்,ஆபகூக்,செப்பனியா,ஆகாய்,சகரியா,மல்கியா,மத்தேயு,மாற்கு,லூக்கா,யோவான்,அப்போஸ்தலர்,ரோமர்,1 கொரிந்தியர்,2 கொரிந்தியர்,கலாத்தியர்,எபேசியர்,பிலிப்பியர்,கொலோசெயர்,1 தெசலோனிக்கேயர்,2 தெசலோனிக்கேயர்,1 தீமோத்தேயு,2 தீமோத்தேயு,தீத்து,பிலேமோன்,எபிரெயர்,யாக்கோபு,1 பேதுரு,2 பேதுரு,1 யோவான்,2 யோவான்,3 யோவான்,யூதா,வெளிப்படுத்தின விசேஷம்';
const enBooks = 'Genesis,Exodus,Leviticus,Numbers,Deuteronomy,Joshua,Judges,Ruth,1 Samuel,2 Samuel,1 Kings,2 Kings,1 Chronicles,2 Chronicles,Ezra,Nehemiah,Esther,Job,Psalms,Proverbs,Ecclesiastes,Song of Solomon,Isaiah,Jeremiah,Lamentations,Ezekiel,Daniel,Hosea,Joel,Amos,Obadiah,Jonah,Micah,Nahum,Habakkuk,Zephaniah,Haggai,Zechariah,Malachi,Matthew,Mark,Luke,John,Acts,Romans,1 Corinthians,2 Corinthians,Galatians,Ephesians,Philippians,Colossians,1 Thessalonians,2 Thessalonians,1 Timothy,2 Timothy,Titus,Philemon,Hebrews,James,1 Peter,2 Peter,1 John,2 John,3 John,Jude,Revelation';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  prefs = await SharedPreferences.getInstance();
  tzdata.initializeTimeZones();
  await notes.initialize(const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')));
  await notes.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();
  await remind();
  runApp(MaterialApp(
    title: 'Heavenly Food',
    theme: ThemeData(colorSchemeSeed: const Color(0xFF1565C0), scaffoldBackgroundColor: const Color(0xFFF3F9FF)),
    home: const Home(),
  ));
}

const hlColors = [0xFFF8BBD0, 0xFFFFAB91, 0xFF90CAF9, 0xFFFFE082, 0xFFA5D6A7, 0xFFCE93D8, 0xFFD7CCC8];

Map<String, int> loadHl() {
  final m = <String, int>{};
  for (final s in prefs.getStringList('saved') ?? <String>[]) {
    final p = s.split('|');
    m[p.take(4).join('|')] = p.length > 4 ? int.parse(p[4]) : 0xFFFFE082;
  }
  return m;
}

Future<void> saveHl(Map<String, int> m) =>
    prefs.setStringList('saved', [for (final e in m.entries) '${e.key}|${e.value}']);

void go(BuildContext c, Widget w) => Navigator.push(c, MaterialPageRoute(builder: (_) => w));
Widget page(String title, Widget body) => Scaffold(appBar: AppBar(title: Text(title)), body: body);
Widget item(IconData i, String t, VoidCallback f) =>
    Card(child: ListTile(leading: Icon(i), title: Text(t, style: const TextStyle(fontSize: 20)), onTap: f));

Widget bg(Widget child) => Container(
      decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF0B1F4B), Color(0xFF1A4FB5)])),
      child: child,
    );

Widget big(IconData i, String t, List<Color> cs, VoidCallback f) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Material(
        borderRadius: BorderRadius.circular(20),
        elevation: 4,
        shadowColor: cs.last.withOpacity(0.5),
        child: Ink(
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), gradient: LinearGradient(colors: cs)),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: f,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              child: Row(children: [
                Icon(i, color: Colors.white, size: 30),
                const SizedBox(width: 16),
                Expanded(child: Text(t, style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w600))),
                const Icon(Icons.chevron_right, color: Colors.white70),
              ]),
            ),
          ),
        ),
      ),
    );

class Home extends StatelessWidget {
  const Home({super.key});
  @override
  Widget build(BuildContext context) {
    Future<void> open(String l) async {
      final b = await Bible.load(l);
      if (context.mounted) go(context, Menu(b));
    }
    return Scaffold(
      body: bg(SafeArea(
        child: ListView(padding: const EdgeInsets.all(20), children: [
          const SizedBox(height: 8),
          Center(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                boxShadow: [BoxShadow(color: Colors.blue.withOpacity(0.35), blurRadius: 24, offset: const Offset(0, 10))],
              ),
              child: ClipRRect(borderRadius: BorderRadius.circular(28), child: Image.asset('assets/logo.jpeg', height: 300)),
            ),
          ),
          const SizedBox(height: 30),
          big(Icons.auto_stories, 'தமிழ் வேதாகமம்', const [Color(0xFF1E88E5), Color(0xFF0D47A1)], () => open('ta')),
          big(Icons.menu_book, 'English Bible (KJV)', const [Color(0xFFFFB300), Color(0xFFE65100)], () => open('en')),
        ]),
      )),
    );
  }
}

Widget tile(IconData i, String t, List<Color> cs, VoidCallback f) => Expanded(
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Material(
          borderRadius: BorderRadius.circular(22),
          elevation: 4,
          child: Ink(
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), gradient: LinearGradient(colors: cs)),
            child: InkWell(
              borderRadius: BorderRadius.circular(22),
              onTap: f,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 10),
                child: Column(children: [
                  CircleAvatar(radius: 28, backgroundColor: Colors.white24, child: Icon(i, color: Colors.white, size: 30)),
                  const SizedBox(height: 12),
                  Text(t, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w700)),
                ]),
              ),
            ),
          ),
        ),
      ),
    );

class Menu extends StatelessWidget {
  const Menu(this.b, {super.key});
  final Bible b;
  String t(String ta, String en) => b.ta ? ta : en;
  @override
  Widget build(BuildContext context) => Scaffold(
        extendBodyBehindAppBar: true,
        appBar: AppBar(
            title: Text(b.title), backgroundColor: Colors.transparent, elevation: 0,
            foregroundColor: Colors.white),
        body: bg(SafeArea(
          child: ListView(padding: const EdgeInsets.all(14), children: [
            const SizedBox(height: 50),
            big(Icons.today, t('இன்றைய வேத வாசிப்பு', "Today's reading"), const [Color(0xFFFFB300), Color(0xFFE65100)], () => go(context, Daily(b))),
            Row(children: [
              tile(Icons.headphones, t('ஆடியோ வேதாகமம்', 'Audio Bible'), const [Color(0xFF1E88E5), Color(0xFF0D47A1)], () => go(context, Books(b, true))),
              tile(Icons.menu_book, t('வேதாகமம்', 'Bible'), const [Color(0xFF26A69A), Color(0xFF00695C)], () => go(context, Books(b, false))),
            ]),
            Row(children: [
              tile(Icons.search, t('தேடல்', 'Search'), const [Color(0xFF7E57C2), Color(0xFF4527A0)], () => go(context, Search(b))),
              tile(Icons.bookmark, t('புத்தகக்குறிப்பு', 'Bookmarks'), const [Color(0xFFEC407A), Color(0xFFAD1457)], () => go(context, Saved(b))),
            ]),
          ]),
        )),
      );
}

class Books extends StatelessWidget {
  const Books(this.b, this.audio, {super.key});
  final Bible b;
  final bool audio;
  @override
  Widget build(BuildContext context) => page(b.title, ListView.builder(
        itemCount: b.books.length,
        itemBuilder: (_, i) => ExpansionTile(title: Text(b.books[i]), children: [
          Wrap(children: [
            for (var c = 1; c <= b.chapters(i); c++)
              TextButton(onPressed: () => go(context, Reader(b, i, c, audio: audio)), child: Text('$c')),
          ])
        ]),
      ));
}

class Reader extends StatefulWidget {
  const Reader(this.b, this.book, this.chapter, {this.audio = false, super.key});
  final Bible b;
  final int book, chapter;
  final bool audio;
  @override
  State<Reader> createState() => _ReaderState();
}

class _ReaderState extends State<Reader> {
  final tts = FlutterTts();
  late final verses = widget.b.verses(widget.book, widget.chapter);
  int speaking = -1, at = 0, run = 0;
  List<Opt> opts = [];

  Future<List<Opt>> buildOpts() async {
    final out = <Opt>[];
    try {
      for (final m in (await tts.getVoices as List)) {
        final loc = m['locale'].toString().toLowerCase();
        if (loc.startsWith(widget.b.lang)) {
          out.add(Opt({'name': m['name'].toString(), 'locale': m['locale'].toString()}, m['name'].toString()));
        }
      }
    } catch (_) {}
    out.sort((x, y) => x.note.compareTo(y.note));
    return out.isEmpty ? [Opt(null, 'Default')] : out;
  }

  int get cur => prefs.getInt('voice_${widget.b.lang}') ?? 0;

  Future<void> applyVoice() async {
    if (opts.isEmpty) opts = await buildOpts();
    final o = opts[cur.clamp(0, opts.length - 1)];
    if (o.voice != null) await tts.setVoice(o.voice!);
    await tts.setSpeechRate(prefs.getDouble('rate_${widget.b.lang}') ?? 0.5);
    await tts.setPitch(prefs.getDouble('pitch_${widget.b.lang}') ?? 1.0);
  }

  Future<void> sample() async {
    stop();
    await tts.setLanguage(widget.b.ta ? 'ta-IN' : 'en-US');
    await applyVoice();
    tts.speak(verses[0]);
  }

  Future<void> pickVoice() async {
    if (opts.isEmpty) opts = await buildOpts();
    if (!mounted) return;
    final l = widget.b.lang;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => StatefulBuilder(
        builder: (ctx, set) => ListView(children: [
          ListTile(
            title: Text(widget.b.ta ? 'வேகம் (மெதுவாக = மென்மை)' : 'Speed (slower = softer)'),
            subtitle: Slider(
                value: prefs.getDouble('rate_$l') ?? 0.5, min: 0.2, max: 0.8,
                onChanged: (v) { prefs.setDouble('rate_$l', v); set(() {}); },
                onChangeEnd: (_) => sample()),
          ),
          ListTile(
            title: Text(widget.b.ta ? 'குரல் தொனி (குறைவு = ஆண், கூடுதல் = பெண்)' : 'Pitch (low = male, high = female)'),
            subtitle: Slider(
                value: prefs.getDouble('pitch_$l') ?? 1.0, min: 0.6, max: 1.5,
                onChanged: (v) { prefs.setDouble('pitch_$l', v); set(() {}); },
                onChangeEnd: (_) => sample()),
          ),
          for (var i = 0; i < opts.length; i++)
            ListTile(
              leading: Icon(i == cur ? Icons.radio_button_checked : Icons.radio_button_off),
              title: Text('${widget.b.ta ? 'குரல்' : 'Voice'} ${i + 1}'),
              subtitle: Text(opts[i].note),
              onTap: () async {
                await prefs.setInt('voice_$l', i);
                set(() {});
                sample();
              },
            ),
        ]),
      ),
    );
  }

  String id(int i) => '${widget.b.lang}|${widget.book}|${widget.chapter}|$i';
  final sel = <int>{};

  Future<void> paint(int? color) async {
    final m = loadHl();
    for (final i in sel) {
      color == null ? m.remove(id(i)) : m[id(i)] = color;
    }
    await saveHl(m);
    setState(sel.clear);
  }

  void copy() {
    final t = (sel.toList()..sort()).map((i) => '${i + 1}. ${verses[i]}').join('\n');
    Clipboard.setData(ClipboardData(text: '${widget.b.ref(widget.book, widget.chapter)}\n$t'));
    setState(sel.clear);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(widget.b.ta ? 'நகலெடுக்கப்பட்டது' : 'Copied')));
  }

  @override
  void initState() {
    super.initState();
    if (widget.audio) play();
  }

  Future<void> play() async {
    final me = ++run;
    final lang = widget.b.ta ? 'ta-IN' : 'en-US';
    await tts.awaitSpeakCompletion(true);
    if (await tts.isLanguageAvailable(lang) != true) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Install the $lang voice in phone Text-to-speech settings')));
      return;
    }
    await tts.setLanguage(lang);
    await applyVoice();
    for (var i = at; i < verses.length; i++) {
      if (me != run || !mounted) return;
      setState(() => speaking = at = i);
      await tts.speak(verses[i]);
    }
    if (me == run && mounted) setState(() { speaking = -1; at = 0; });
  }

  void stop() {
    run++;
    tts.stop();
    setState(() => speaking = -1);
  }

  @override
  void dispose() {
    run++;
    tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hl = loadHl();
    final ta = widget.b.ta;
    return Scaffold(
      appBar: AppBar(title: Text(widget.b.ref(widget.book, widget.chapter)), actions: [
        IconButton(icon: const Icon(Icons.record_voice_over), onPressed: pickVoice),
      ]),
      floatingActionButton: sel.isNotEmpty
          ? null
          : FloatingActionButton(onPressed: speaking < 0 ? play : stop, child: Icon(speaking < 0 ? Icons.play_arrow : Icons.pause)),
      bottomNavigationBar: sel.isEmpty
          ? null
          : Material(
              elevation: 12,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text('${sel.length} ${ta ? 'வசனங்கள் தேர்ந்தெடுக்கப்பட்டுள்ளன' : 'verses selected'}'),
                    const SizedBox(height: 10),
                    Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                      for (final c in hlColors)
                        GestureDetector(onTap: () => paint(c), child: CircleAvatar(radius: 17, backgroundColor: Color(c))),
                    ]),
                    Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                      IconButton(onPressed: copy, icon: const Icon(Icons.copy)),
                      IconButton(onPressed: () => paint(null), icon: const Icon(Icons.format_color_reset)),
                      IconButton(onPressed: () => setState(sel.clear), icon: const Icon(Icons.close)),
                    ]),
                  ]),
                ),
              ),
            ),
      body: ListView.builder(
        padding: const EdgeInsets.only(bottom: 90, top: 6),
        itemCount: verses.length,
        itemBuilder: (_, i) {
          final c = hl[id(i)];
          final on = sel.contains(i);
          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: speaking == i ? Colors.lightBlue.withOpacity(0.25) : (c != null ? Color(c) : Colors.white),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: on ? const Color(0xFF1565C0) : Colors.black12, width: on ? 2.5 : 1),
            ),
            child: ListTile(
              title: Text('${i + 1}. ${verses[i]}', style: const TextStyle(fontSize: 18, height: 1.6)),
              onTap: () => setState(() => on ? sel.remove(i) : sel.add(i)),
            ),
          );
        },
      ),
    );
  }
}

class Daily extends StatefulWidget {
  const Daily(this.b, {super.key});
  final Bible b;
  @override
  State<Daily> createState() => _DailyState();
}

class _DailyState extends State<Daily> {
  DateTime date = DateTime.now();
  @override
  Widget build(BuildContext context) {
    final b = widget.b;
    final done = prefs.getBool(key(date)) ?? false;
    return page('${date.day}/${date.month}/${date.year}', ListView(padding: const EdgeInsets.all(16), children: [
      item(Icons.calendar_month, b.ta ? 'திகதியை மாற்றுக' : 'Change date', () async {
        final d = await showDatePicker(context: context, initialDate: date, firstDate: DateTime(2026), lastDate: DateTime(2035));
        if (d != null) setState(() => date = d);
      }),
      for (final (book, first, last) in readingsFor(date))
        for (var c = first; c <= last; c++) item(Icons.book, b.ref(book, c), () => go(context, Reader(b, book, c))),
      const SizedBox(height: 16),
      FilledButton(
        style: FilledButton.styleFrom(padding: const EdgeInsets.all(18), backgroundColor: const Color(0xFF0D47A1)),
        onPressed: done ? null : () async {
          await prefs.setBool(key(date), true);
          await remind();
          setState(() {});
        },
        child: Text(done ? '✓' : (b.ta ? 'வாசித்து முடித்த பின்பு இங்கே அழுத்தவும்' : 'Tap here after reading')),
      ),
    ]));
  }
}

Widget hit(BuildContext context, Bible b, int book, int c, int v) => ListTile(
      title: Text('${b.ref(book, c)}:${v + 1}'),
      subtitle: Text(b.verses(book, c)[v]),
      onTap: () => go(context, Reader(b, book, c)),
    );

class Search extends StatefulWidget {
  const Search(this.b, {super.key});
  final Bible b;
  @override
  State<Search> createState() => _SearchState();
}

class _SearchState extends State<Search> {
  List<(int, int, int)> found = [];
  void search(String q) {
    final b = widget.b, out = <(int, int, int)>[];
    final word = q.trim().toLowerCase();
    if (word.length > 1) {
      for (var i = 0; i < 66 && out.length < 200; i++) {
        for (var c = 1; c <= b.chapters(i); c++) {
          final vs = b.verses(i, c);
          for (var v = 0; v < vs.length; v++) {
            if (vs[v].toLowerCase().contains(word)) out.add((i, c, v));
          }
        }
      }
    }
    setState(() => found = out);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: TextField(autofocus: true, onSubmitted: search,
            decoration: InputDecoration(hintText: widget.b.ta ? 'தேடல்' : 'Search'))),
        body: ListView.builder(
            itemCount: found.length,
            itemBuilder: (_, i) => hit(context, widget.b, found[i].$1, found[i].$2, found[i].$3)),
      );
}

class Saved extends StatelessWidget {
  const Saved(this.b, {super.key});
  final Bible b;
  @override
  Widget build(BuildContext context) => page(b.ta ? 'புத்தகக்குறிப்பு' : 'Bookmarks', ListView(children: [
        for (final e in loadHl().entries)
          if (e.key.startsWith('${b.lang}|'))
            Builder(builder: (_) {
              final p = e.key.split('|');
              final bk = int.parse(p[1]), ch = int.parse(p[2]), v = int.parse(p[3]);
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: Color(e.value), borderRadius: BorderRadius.circular(14)),
                child: ListTile(
                  title: Text('${b.ref(bk, ch)}:${v + 1}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(b.verses(bk, ch)[v], style: const TextStyle(fontSize: 17, color: Colors.black87)),
                  onTap: () => go(context, Reader(b, bk, ch)),
                ),
              );
            }),
      ]));
}
