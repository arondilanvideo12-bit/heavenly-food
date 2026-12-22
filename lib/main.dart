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
  Opt(this.voice, this.pitch, this.note);
  final Map<String, String>? voice;
  final double pitch;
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
    return Bible(lang, ta ? 'தமிழ் வேதாகமம்' : 'English Bible', (ta ? taBooks : enBooks).split(','), data);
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
    theme: ThemeData(colorSchemeSeed: const Color(0xFF8A6D1D)),
    home: const Home(),
  ));
}

void go(BuildContext c, Widget w) => Navigator.push(c, MaterialPageRoute(builder: (_) => w));
Widget page(String title, Widget body) => Scaffold(appBar: AppBar(title: Text(title)), body: body);
Widget item(IconData i, String t, VoidCallback f) =>
    Card(child: ListTile(leading: Icon(i), title: Text(t, style: const TextStyle(fontSize: 20)), onTap: f));

class Home extends StatelessWidget {
  const Home({super.key});
  @override
  Widget build(BuildContext context) {
    Future<void> open(String l) async {
      final b = await Bible.load(l);
      if (context.mounted) go(context, Menu(b));
    }
    return page('Heavenly Food', ListView(padding: const EdgeInsets.all(16), children: [
      Image.asset('assets/logo.jpeg', height: 300),
      item(Icons.menu_book, 'தமிழ் வேதாகமம்', () => open('ta')),
      item(Icons.menu_book, 'English Bible', () => open('en')),
    ]));
  }
}

class Menu extends StatelessWidget {
  const Menu(this.b, {super.key});
  final Bible b;
  String t(String ta, String en) => b.ta ? ta : en;
  @override
  Widget build(BuildContext context) => page(b.title, ListView(padding: const EdgeInsets.all(16), children: [
        item(Icons.today, t('இன்றைய வேத வாசிப்பு', 'Today\'s reading'), () => go(context, Daily(b))),
        item(Icons.headphones, t('ஆடியோ வேதாகமம்', 'Audio Bible'), () => go(context, Books(b, true))),
        item(Icons.menu_book, t('வாசிப்பு வேதாகமம்', 'Read Bible'), () => go(context, Books(b, false))),
        item(Icons.search, t('தேடல்', 'Search'), () => go(context, Search(b))),
        item(Icons.bookmark, t('சேமித்தவை', 'Saved verses'), () => go(context, Saved(b))),
      ]));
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
    final vs = <Map<String, String>>[];
    try {
      for (final m in (await tts.getVoices as List)) {
        final loc = m['locale'].toString().toLowerCase();
        if (loc.startsWith(widget.b.lang)) vs.add({'name': m['name'].toString(), 'locale': m['locale'].toString()});
      }
    } catch (_) {}
    vs.sort((a, b) => a['name']!.compareTo(b['name']!));
    final out = <Opt>[for (final v in vs.take(5)) Opt(v, 1.0, v['name']!)];
    const pitches = [0.7, 1.3, 0.85, 1.15, 0.6];
    for (var i = 0; out.length < 5; i++) {
      out.add(Opt(vs.isEmpty ? null : vs.first, pitches[i], 'pitch ${pitches[i]}'));
    }
    return out;
  }

  int get cur => prefs.getInt('voice_${widget.b.lang}') ?? 0;

  Future<void> applyVoice() async {
    if (opts.isEmpty) opts = await buildOpts();
    final o = opts[cur.clamp(0, opts.length - 1)];
    if (o.voice != null) await tts.setVoice(o.voice!);
    await tts.setPitch(o.pitch);
  }

  Future<void> pickVoice() async {
    if (opts.isEmpty) opts = await buildOpts();
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      builder: (_) => ListView(children: [
        for (var i = 0; i < opts.length; i++)
          ListTile(
            leading: Icon(i == cur ? Icons.radio_button_checked : Icons.radio_button_off),
            title: Text('${widget.b.ta ? 'குரல்' : 'Voice'} ${i + 1}'),
            subtitle: Text(opts[i].note),
            onTap: () async {
              await prefs.setInt('voice_${widget.b.lang}', i);
              if (context.mounted) Navigator.pop(context);
              stop();
              await tts.setLanguage(widget.b.ta ? 'ta-IN' : 'en-US');
              await applyVoice();
              tts.speak(verses[0]);
            },
          ),
      ]),
    );
  }

  String id(int i) => '${widget.b.lang}|${widget.book}|${widget.chapter}|$i';
  List<String> get saved => prefs.getStringList('saved') ?? [];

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
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.b.ref(widget.book, widget.chapter)), actions: [
          IconButton(icon: const Icon(Icons.record_voice_over), onPressed: pickVoice),
        ]),
        floatingActionButton: FloatingActionButton(
            onPressed: speaking < 0 ? play : stop, child: Icon(speaking < 0 ? Icons.play_arrow : Icons.pause)),
        body: ListView.builder(
          padding: const EdgeInsets.only(bottom: 90),
          itemCount: verses.length,
          itemBuilder: (_, i) {
            final marked = saved.contains(id(i));
            return ListTile(
              tileColor: speaking == i ? Colors.lightBlue.withOpacity(0.2) : marked ? Colors.amber.withOpacity(0.35) : null,
              title: Text('${i + 1}. ${verses[i]}', style: const TextStyle(fontSize: 18, height: 1.6)),
              onLongPress: () async {
                final s = saved;
                marked ? s.remove(id(i)) : s.add(id(i));
                await prefs.setStringList('saved', s);
                setState(() {});
              },
            );
          },
        ),
      );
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
      item(Icons.calendar_month, b.ta ? 'திகதியை மாற்று' : 'Change date', () async {
        final d = await showDatePicker(context: context, initialDate: date, firstDate: DateTime(2026), lastDate: DateTime(2035));
        if (d != null) setState(() => date = d);
      }),
      for (final (book, first, last) in readingsFor(date))
        for (var c = first; c <= last; c++) item(Icons.book, b.ref(book, c), () => go(context, Reader(b, book, c))),
      const SizedBox(height: 16),
      FilledButton(
        onPressed: done ? null : () async {
          await prefs.setBool(key(date), true);
          await remind();
          setState(() {});
        },
        child: Text(done ? '✓' : (b.ta ? 'வாசித்து முடித்தேன்' : 'I have read this')),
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
  Widget build(BuildContext context) => page(b.ta ? 'சேமித்தவை' : 'Saved verses', ListView(children: [
        for (final s in prefs.getStringList('saved') ?? <String>[])
          if (s.startsWith('${b.lang}|'))
            hit(context, b, int.parse(s.split('|')[1]), int.parse(s.split('|')[2]), int.parse(s.split('|')[3])),
      ]));
}
