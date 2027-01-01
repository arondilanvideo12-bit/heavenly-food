import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'plan.dart';

const cloudBase = 'https://pub-d34c112ee6e74aeb92a11319d03239b7.r2.dev';

List<(String, String)> cloudVoices(String l) => l == 'ta'
    ? [('kumar', 'குரல் 1 · ஆண்'), ('valluvar', 'குரல் 2 · ஆண்'), ('pallavi', 'குரல் 3 · பெண்')]
    : [('ryan', 'Voice 1 · Male'), ('sonia', 'Voice 2 · Female')];

late SharedPreferences prefs;
final notes = FlutterLocalNotificationsPlugin();
String key(DateTime d) => 'done_${d.year}-${d.month}-${d.day}';
String readKey(DateTime d) => 'read_${d.year}-${d.month}-${d.day}';

Set<String> readChapters(DateTime d) => (prefs.getStringList(readKey(d)) ?? <String>[]).toSet();

void markRead(DateTime d, int book, int chapter) {
  final s = readChapters(d);
  if (s.add('$book.$chapter')) prefs.setStringList(readKey(d), s.toList());
}

/// 6 PM reminders for the next 30 days, skipping days already read.
Future<void> remind() async {
  await notes.cancelAll();
  final now = DateTime.now();
  for (var i = 0; i < 30; i++) {
    final at = DateTime(now.year, now.month, now.day + i, 18);
    if (at.isBefore(now) || (prefs.getBool(key(at)) ?? false)) continue;
    await notes.zonedSchedule(i, 'Heavenly Food', 'இன்றைய வேத வாசிப்பு / Today\'s Bible Reading',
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

int readDays() {
  final y = DateTime.now().year;
  return prefs.getKeys().where((k) => k.startsWith('done_$y-') && (prefs.getBool(k) ?? false)).length;
}

Widget progressCard() {
  final d = readDays(), p = (d / 365).clamp(0.0, 1.0);
  const gold = Color(0xFFFFE082);
  Widget line(String t, double size, Color c) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(t, style: TextStyle(color: c, fontWeight: FontWeight.bold, fontSize: size, height: 1.35)));
  return Container(
    margin: const EdgeInsets.symmetric(vertical: 7),
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: gold.withOpacity(0.7), width: 1.5),
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF26A69A), Color(0xFF004D40)]),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 16, offset: const Offset(0, 8))]),
    child: Row(children: [
      SizedBox(
        width: 82,
        height: 82,
        child: Stack(alignment: Alignment.center, children: [
          SizedBox(width: 82, height: 82, child: CircularProgressIndicator(value: p, strokeWidth: 9, backgroundColor: Colors.white24, color: gold)),
          Text('${(p * 100).round()}%', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20)),
        ]),
      ),
      const SizedBox(width: 16),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          line('வருடாந்த வேத', 18, Colors.white),
          line('வாசிப்பு திட்டம்', 18, Colors.white),
          const SizedBox(height: 4),
          line('Yearly Reading Plan', 19, gold),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
            decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(20)),
            child: Text('$d / 365', style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
          ),
        ]),
      ),
    ]),
  );
}

List<Map<String, dynamic>> loadNotes() =>
    [for (final s in prefs.getStringList('notes') ?? <String>[]) jsonDecode(s) as Map<String, dynamic>];

void saveNotes(List<Map<String, dynamic>> n) => prefs.setStringList('notes', [for (final m in n) jsonEncode(m)]);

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

Widget big(IconData i, String t, List<Color> cs, VoidCallback f, {String? sub}) => Padding(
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
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(t, style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w600)),
                    if (sub != null) Text(sub, style: const TextStyle(color: Colors.white70, fontSize: 14, height: 1.4)),
                  ]),
                ),
                const Icon(Icons.chevron_right, color: Colors.white70),
              ]),
            ),
          ),
        ),
      ),
    );

Widget langButton(IconData i, String t, List<Color> cs, VoidCallback f) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Material(
        borderRadius: BorderRadius.circular(24),
        elevation: 6,
        shadowColor: cs.last.withOpacity(0.6),
        child: Ink(
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white38),
              gradient: LinearGradient(colors: cs)),
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: f,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
              child: Row(children: [
                CircleAvatar(radius: 24, backgroundColor: Colors.white24, child: Icon(i, color: Colors.white, size: 27)),
                const SizedBox(width: 14),
                Expanded(child: Text(t, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold))),
                const Icon(Icons.arrow_forward_ios, color: Colors.white70, size: 18),
              ]),
            ),
          ),
        ),
      ),
    );

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  @override
  Widget build(BuildContext context) {
    Future<void> open(String l) async {
      final b = await Bible.load(l);
      if (!context.mounted) return;
      await Navigator.push(context, MaterialPageRoute(builder: (_) => Menu(b)));
      setState(() {});
    }
    return Scaffold(
      body: bg(SafeArea(
        child: ListView(padding: const EdgeInsets.all(20), children: [
          const SizedBox(height: 8),
          Center(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(32),
                gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFFFE082), Color(0xFFFFB300)]),
                boxShadow: [BoxShadow(color: const Color(0xFFFFD54F).withOpacity(0.35), blurRadius: 30, offset: const Offset(0, 8))],
              ),
              padding: const EdgeInsets.all(3),
              child: ClipRRect(borderRadius: BorderRadius.circular(29), child: Image.asset('assets/logo.jpeg', height: 230)),
            ),
          ),
          const SizedBox(height: 22),
          progressCard(),
          const SizedBox(height: 8),
          langButton(Icons.auto_stories, 'தமிழ் வேதாகமம்', const [Color(0xFF1E88E5), Color(0xFF0D47A1)], () => open('ta')),
          langButton(Icons.menu_book, 'English Bible (KJV)', const [Color(0xFFFFB300), Color(0xFFE65100)], () => open('en')),
        ]),
      )),
    );
  }
}

Widget tile(IconData i, String t, List<Color> cs, VoidCallback f, {IconData? i2}) => Material(
      borderRadius: BorderRadius.circular(22),
      elevation: 4,
      child: Ink(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), gradient: LinearGradient(colors: cs)),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: f,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: SizedBox(
                  width: 150,
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      for (final icon in [i, if (i2 != null) i2])
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          child: CircleAvatar(radius: 28, backgroundColor: Colors.white24, child: Icon(icon, color: Colors.white, size: 30)),
                        ),
                    ]),
                    const SizedBox(height: 12),
                    Text(t, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
                  ]),
                ),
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
  String todaySub() => readingsFor(DateTime.now())
      .map((r) => r.$2 == r.$3 ? '${b.books[r.$1]} ${r.$2}' : '${b.books[r.$1]} ${r.$2}-${r.$3}')
      .join(' · ');
  @override
  Widget build(BuildContext context) => Scaffold(
        extendBodyBehindAppBar: true,
        appBar: AppBar(
            title: Text(b.title), backgroundColor: Colors.transparent, elevation: 0,
            foregroundColor: Colors.white),
        body: bg(SafeArea(
          child: ListView(padding: const EdgeInsets.all(14), children: [
            const SizedBox(height: 50),
            big(Icons.today, t('இன்றைய வேத வாசிப்பு', "Today's Bible Reading"), const [Color(0xFFFFB300), Color(0xFFE65100)], () => go(context, Daily(b)), sub: todaySub()),
            const SizedBox(height: 7),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              children: [
                tile(Icons.menu_book, t('வேதாகமம்', 'Bible'), const [Color(0xFF1E88E5), Color(0xFF00695C)], () => go(context, Books(b)), i2: Icons.headphones),
                tile(Icons.search, t('தேடல்', 'Search'), const [Color(0xFF7E57C2), Color(0xFF4527A0)], () => go(context, Search(b))),
                tile(Icons.bookmark, t('புத்தகக் குறிப்புகள்', 'Bookmarks'), const [Color(0xFFEC407A), Color(0xFFAD1457)], () => go(context, Saved(b))),
                tile(Icons.edit_note, t('குறிப்புகள்', 'Notes'), const [Color(0xFF3F51B5), Color(0xFF1A237E)], () => go(context, Notes(b.ta))),
              ],
            ),
          ]),
        )),
      );
}

class Books extends StatelessWidget {
  const Books(this.b, {super.key});
  final Bible b;
  @override
  Widget build(BuildContext context) => page(b.title, ListView.builder(
        itemCount: b.books.length,
        itemBuilder: (_, i) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (i == 0 || i == 39)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: IntrinsicWidth(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text(
                        '✦ ${i == 0 ? (b.ta ? 'பழைய ஏற்பாடு' : 'Old Testament') : (b.ta ? 'புதிய ஏற்பாடு' : 'New Testament')} ✦',
                        style: const TextStyle(
                            fontFamily: 'serif',
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.5,
                            color: Color(0xFF7B1E3A),
                            shadows: [Shadow(color: Color(0x33000000), blurRadius: 3, offset: Offset(1, 2))])),
                    const SizedBox(height: 4),
                    Container(
                      height: 3,
                      decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(2),
                          gradient: const LinearGradient(colors: [Color(0xFFFFB300), Color(0xFF7B1E3A), Color(0x007B1E3A)])),
                    ),
                  ]),
                ),
              ),
            ),
          ExpansionTile(title: Text(b.books[i]), children: [
            Wrap(children: [
              for (var c = 1; c <= b.chapters(i); c++)
                TextButton(onPressed: () => go(context, Reader(b, i, c)), child: Text('$c')),
            ])
          ]),
        ]),
      ));
}

class Reader extends StatefulWidget {
  const Reader(this.b, this.book, this.chapter, {this.day, super.key});
  final Bible b;
  final int book, chapter;
  final DateTime? day; // plan date this chapter was opened from
  @override
  State<Reader> createState() => _ReaderState();
}

class _ReaderState extends State<Reader> {
  late int book = widget.book, chapter = widget.chapter;
  late List<String> verses = widget.b.verses(book, chapter);
  final tts = FlutterTts();
  int speaking = -1, at = 0, run = 0;
  List<Opt> opts = [];
  final player = AudioPlayer();
  bool playing = false; // audio is sounding (or loading)
  bool loaded = false; // cloud MP3 for this chapter is ready, so it can resume

  void finished() => markRead(widget.day ?? DateTime.now(), book, chapter);

  /// Next (+1) or previous (-1) chapter, crossing into the neighbouring book.
  (int, int)? neighbour(int step) {
    var bk = book, c = chapter + step;
    if (c < 1) {
      if (bk == 0) return null;
      bk--;
      c = widget.b.chapters(bk);
    } else if (c > widget.b.chapters(bk)) {
      if (bk == widget.b.books.length - 1) return null;
      bk++;
      c = 1;
    }
    return (bk, c);
  }

  /// The chapter after this one in that day's reading, if any.
  (int, int)? nextInPlan() {
    final day = widget.day;
    if (day == null) return null;
    final list = [
      for (final (bk, first, last) in readingsFor(day))
        for (var c = first; c <= last; c++) (bk, c)
    ];
    final i = list.indexOf((book, chapter));
    return i < 0 || i + 1 >= list.length ? null : list[i + 1];
  }

  Future<void> goTo((int, int) to, bool autoplay) async {
    reset();
    final me = run;
    setState(() {
      book = to.$1;
      chapter = to.$2;
      verses = widget.b.verses(book, chapter);
      at = 0;
      sel.clear();
    });
    await player.stop();
    if (autoplay && mounted && me == run) await play();
  }

  /// Audio reached the end: carry on with the day's next chapter.
  void ended() {
    finished();
    final next = nextInPlan();
    if (next != null) {
      goTo(next, true);
    } else {
      reset();
      setState(() => at = 0);
    }
  }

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
    if (widget.b.ta && out.length > 1) {
      const keep = ['ta-in-language', 'ta-in-x-tad-local'];
      var chosen = [for (final o in out) if (keep.contains(o.note.toLowerCase())) o];
      if (chosen.isEmpty) chosen = [out[0], if (out.length > 3) out[3]];
      return chosen;
    }
    return out.isEmpty ? [Opt(null, 'Default')] : out;
  }

  int get cur => prefs.getInt('voice_${widget.b.lang}') ?? 0;
  int get cloudPick => prefs.getInt('cloud_${widget.b.lang}') ?? 0; // -1 = phone voice
  double get rate => prefs.getDouble('rate_${widget.b.lang}') ?? 0.5;

  Future<void> applyVoice() async {
    if (opts.isEmpty) opts = await buildOpts();
    final o = opts[cur.clamp(0, opts.length - 1)];
    if (o.voice != null) await tts.setVoice(o.voice!);
    await tts.setSpeechRate(prefs.getDouble('rate_${widget.b.lang}') ?? 0.5);
    await tts.setPitch(prefs.getDouble('pitch_${widget.b.lang}') ?? 1.0);
  }

  Future<void> pickVoice() async {
    if (opts.isEmpty) opts = await buildOpts();
    if (!mounted) return;
    final l = widget.b.lang, ta = widget.b.ta;
    const blue = Color(0xFF1565C0);

    Widget heading(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 14, 4, 6),
        child: Text(t, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: blue)));

    Widget option(bool on, IconData icon, String title, String sub, Future<void> Function() pick) => Card(
          elevation: 0,
          margin: const EdgeInsets.symmetric(vertical: 4),
          color: on ? const Color(0xFFE3F2FD) : Colors.white,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: on ? blue : Colors.black12, width: on ? 2 : 1)),
          child: ListTile(
            leading: CircleAvatar(
                backgroundColor: on ? blue : const Color(0xFFE3F2FD),
                child: Icon(icon, color: on ? Colors.white : blue)),
            title: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
            subtitle: Text(sub),
            trailing: on ? const Icon(Icons.check_circle, color: blue) : null,
            onTap: pick,
          ),
        );

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => StatefulBuilder(
        builder: (ctx, set) {
          // Saves the choice and reads with the new voice.
          Future<void> choose(int cloud, [int? voice]) async {
            await prefs.setInt('cloud_$l', cloud);
            if (voice != null) await prefs.setInt('voice_$l', voice);
            if (!mounted) return;
            set(() {});
            reset();
            play();
          }

          final phone = cur.clamp(0, opts.length - 1);
          return SafeArea(
            child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 0, 16, 20), children: [
              Text(ta ? 'குரலைத் தெரிவு செய்க' : 'Choose a voice',
                  textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              heading(ta ? 'இணையக் குரல்கள்' : 'Online voices'),
              for (var i = 0; i < cloudVoices(l).length; i++)
                option(cloudPick == i, Icons.cloud_outlined, cloudVoices(l)[i].$2, ta ? 'இணையம் தேவை' : 'Needs internet', () => choose(i)),
              heading(ta ? 'போன் குரல்கள்' : 'Phone voices'),
              for (var i = 0; i < opts.length; i++)
                option(cloudPick == -1 && phone == i, Icons.phone_android, '${ta ? 'குரல்' : 'Voice'} ${i + 1}',
                    ta ? 'போனில் உள்ள குரல்' : 'Built into the phone', () => choose(-1, i)),
              heading(ta ? 'வேகம் (மெதுவாக = மென்மை)' : 'Speed (slower = softer)'),
              Slider(
                  value: rate, min: 0.2, max: 0.8,
                  onChanged: (v) { prefs.setDouble('rate_$l', v); set(() {}); },
                  onChangeEnd: (v) {
                    player.setSpeed(v / 0.5);
                    if (playing && cloudPick == -1) { pause(); play(); }
                  }),
              if (cloudPick == -1) ...[
                heading(ta ? 'குரல் தொனி (குறைவு = ஆண், கூடுதல் = பெண்)' : 'Pitch (low = male, high = female)'),
                Slider(
                    value: prefs.getDouble('pitch_$l') ?? 1.0, min: 0.6, max: 1.5,
                    onChanged: (v) { prefs.setDouble('pitch_$l', v); set(() {}); },
                    onChangeEnd: (_) { if (playing) { pause(); play(); } }),
              ],
            ]),
          );
        },
      ),
    );
  }

  String id(int i) => '${widget.b.lang}|${book}|${chapter}|$i';
  final sel = <int>{};

  Future<void> paint(int? color) async {
    final m = loadHl();
    for (final i in sel) {
      color == null ? m.remove(id(i)) : m[id(i)] = color;
    }
    await saveHl(m);
    setState(sel.clear);
  }

  void addNote() {
    final t = (sel.toList()..sort()).map((i) => '${i + 1}. ${verses[i]}').join('\n');
    final ref = widget.b.ref(book, chapter);
    setState(sel.clear);
    Navigator.push(context, MaterialPageRoute(builder: (_) => NoteEdit(widget.b.ta, title: ref, body: t)));
  }

  void copy() {
    final t = (sel.toList()..sort()).map((i) => '${i + 1}. ${verses[i]}').join('\n');
    Clipboard.setData(ClipboardData(text: '${widget.b.ref(book, chapter)}\n$t'));
    setState(sel.clear);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(widget.b.ta ? 'நகலெடுக்கப்பட்டது' : 'Copied')));
  }

  @override
  void initState() {
    super.initState();
    player.playerStateStream.listen((s) {
      if (s.processingState == ProcessingState.completed && loaded && mounted) {
        ended();
      }
    });
  }

  /// Where verse [v] starts, as a share of the chapter's text length.
  /// The MP3 has no verse timings, so this is an estimate.
  double startOf(int v) {
    var before = 0, total = 0;
    for (var i = 0; i < verses.length; i++) {
      if (i < v) before += verses[i].length;
      total += verses[i].length;
    }
    return total == 0 ? 0 : before / total;
  }

  /// Plays the cloud MP3. Resumes where it was paused, or jumps to verse [from].
  Future<bool> playCloud(int ci, int me, int? from) async {
    final vs = cloudVoices(widget.b.lang);
    final v = vs[ci.clamp(0, vs.length - 1)].$1;
    final url = '$cloudBase/$v/${(book + 1).toString().padLeft(2, '0')}_${chapter.toString().padLeft(3, '0')}.mp3';
    try {
      if (!loaded) {
        await player.setUrl(url);
        if (!mounted) return true;
        loaded = true;
      }
      if (me != run) return true; // paused or another verse tapped meanwhile
      final length = player.duration;
      if (from != null && length != null) await player.seek(length * startOf(from));
      if (me != run || !mounted) return true;
      player.setSpeed(rate / 0.5);
      player.play();
      return true;
    } catch (_) {
      if (me != run || !mounted) return true;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(widget.b.ta ? 'இணையம் இல்லை, போன் குரலில் வாசிக்கிறது' : 'No internet, using phone voice')));
      return false;
    }
  }

  /// [from] is a tapped verse; null means carry on from where we stopped.
  Future<void> play([int? from]) async {
    final me = ++run;
    setState(() {
      playing = true;
      speaking = -1;
      if (from != null) at = from;
    });
    await tts.stop();
    if (me != run || !mounted) return;
    final ci = prefs.getInt('cloud_${widget.b.lang}') ?? 0;
    if (ci >= 0 && await playCloud(ci, me, from)) return;
    if (me != run || !mounted) return;
    await player.stop();
    loaded = false;
    final lang = widget.b.ta ? 'ta-IN' : 'en-US';
    await tts.awaitSpeakCompletion(true);
    if (await tts.isLanguageAvailable(lang) != true) {
      if (mounted) {
        setState(() => playing = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Install the $lang voice in phone Text-to-speech settings')));
      }
      return;
    }
    await tts.setLanguage(lang);
    await applyVoice();
    for (var i = at; i < verses.length; i++) {
      if (me != run || !mounted) return;
      setState(() => speaking = at = i);
      await tts.speak(verses[i]);
    }
    if (me == run && mounted) ended();
  }

  /// Stops the sound but remembers the place.
  void pause() {
    run++;
    tts.stop();
    player.pause();
    setState(() => playing = false);
  }

  /// Stops and forgets the loaded MP3 (voice changed or chapter finished).
  void reset() {
    run++;
    tts.stop();
    player.stop();
    loaded = false;
    setState(() {
      playing = false;
      speaking = -1;
    });
  }

  @override
  void dispose() {
    run++;
    tts.stop();
    player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hl = loadHl();
    final ta = widget.b.ta;
    final prev = neighbour(-1), next = neighbour(1);
    return Scaffold(
      appBar: AppBar(titleSpacing: 0, title: Row(children: [
        IconButton(
            tooltip: ta ? 'முந்தைய அதிகாரம்' : 'Previous chapter',
            icon: const Icon(Icons.arrow_left, size: 36),
            onPressed: prev == null ? null : () => goTo(prev, playing)),
        Expanded(
          child: FittedBox(fit: BoxFit.scaleDown, child: Text(widget.b.ref(book, chapter))),
        ),
        IconButton(
            tooltip: ta ? 'அடுத்த அதிகாரம்' : 'Next chapter',
            icon: const Icon(Icons.arrow_right, size: 36),
            onPressed: next == null ? null : () => goTo(next, playing)),
      ]), actions: [
        IconButton(icon: const Icon(Icons.record_voice_over), onPressed: pickVoice),
      ]),
      floatingActionButton: sel.isNotEmpty
          ? null
          : FloatingActionButton(
              onPressed: playing ? pause : () => play(),
              child: Icon(playing ? Icons.pause : Icons.play_arrow)),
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
                      IconButton(onPressed: addNote, icon: const Icon(Icons.edit_note)),
                      IconButton(onPressed: copy, icon: const Icon(Icons.copy)),
                      IconButton(onPressed: () => paint(null), icon: const Icon(Icons.format_color_reset)),
                      IconButton(onPressed: () => setState(sel.clear), icon: const Icon(Icons.close)),
                    ]),
                  ]),
                ),
              ),
            ),
      body: NotificationListener<Notification>(
        onNotification: (n) {
          final m = n is ScrollNotification ? n.metrics : (n is ScrollMetricsNotification ? n.metrics : null);
          if (m != null && m.axis == Axis.vertical && m.extentAfter < 100) finished();
          return false;
        },
        child: ListView.builder(
        key: ValueKey('$book.$chapter'), // new chapter starts at the top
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
              // Tap: read aloud from here. Long press: select (highlight, copy, note).
              onTap: () {
                if (sel.isEmpty) {
                  play(i);
                } else {
                  setState(() => on ? sel.remove(i) : sel.add(i));
                }
              },
              onLongPress: () => setState(() => on ? sel.remove(i) : sel.add(i)),
            ),
          );
        },
      )),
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
    final read = readChapters(date);
    final today = [
      for (final (book, first, last) in readingsFor(date))
        for (var c = first; c <= last; c++) (book, c)
    ];
    final count = today.where((r) => read.contains('${r.$1}.${r.$2}')).length;
    final all = count == today.length;
    const dark = Color(0xFF0D47A1), light = Color(0xFF90CAF9);
    return page('${date.day}/${date.month}/${date.year}', ListView(padding: const EdgeInsets.all(16), children: [
      item(Icons.calendar_month, b.ta ? 'திகதியை மாற்றுக' : 'Change date', () async {
        final d = await showDatePicker(context: context, initialDate: date, firstDate: DateTime(2026), lastDate: DateTime(2035));
        if (d != null) setState(() => date = d);
      }),
      for (final (book, c) in today)
        item(done || read.contains('$book.$c') ? Icons.check_circle : Icons.book, b.ref(book, c), () async {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => Reader(b, book, c, day: date)));
          if (mounted) setState(() {});
        }),
      const SizedBox(height: 16),
      if (!done)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text('$count / ${today.length} ${b.ta ? 'அதிகாரங்கள் முடிந்தன' : 'chapters completed'}', textAlign: TextAlign.center),
        ),
      FilledButton(
        style: FilledButton.styleFrom(
            padding: const EdgeInsets.all(18),
            backgroundColor: dark,
            foregroundColor: Colors.white,
            disabledBackgroundColor: done ? dark : light,
            disabledForegroundColor: Colors.white),
        onPressed: done || !all ? null : () async {
          await prefs.setBool(key(date), true);
          await remind();
          setState(() {});
        },
        child: Text(done ? '✓' : (b.ta ? 'வாசித்து முடித்த பின்பு இங்கே அழுத்தவும்' : 'Tap here after reading'), textAlign: TextAlign.center),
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
  Widget build(BuildContext context) => page(b.ta ? 'புத்தகக் குறிப்புகள்' : 'Bookmarks', ListView(children: [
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

class Notes extends StatefulWidget {
  const Notes(this.ta, {super.key});
  final bool ta;
  @override
  State<Notes> createState() => _NotesState();
}

class _NotesState extends State<Notes> {
  Future<void> edit([int? i]) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => NoteEdit(widget.ta, index: i)));
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final ta = widget.ta, notes = loadNotes();
    return Scaffold(
      appBar: AppBar(title: Text(ta ? 'குறிப்புகள்' : 'Notes')),
      floatingActionButton: FloatingActionButton.extended(
          onPressed: () => edit(), icon: const Icon(Icons.add), label: Text(ta ? 'புதிய குறிப்பு' : 'New note')),
      body: notes.isEmpty
          ? Center(child: Text(ta ? 'குறிப்புகள் இல்லை' : 'No notes yet', style: const TextStyle(fontSize: 18)))
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 90),
              itemCount: notes.length,
              itemBuilder: (_, i) {
                final n = notes[i];
                return Card(
                  child: ListTile(
                    title: Text(n['t'] == '' ? (ta ? '(தலைப்பு இல்லை)' : '(No title)') : n['t'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                    subtitle: Text(n['b'], maxLines: 3, overflow: TextOverflow.ellipsis),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (c) => AlertDialog(
                            title: Text(ta ? 'குறிப்பை நீக்கவா?' : 'Delete this note?'),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(c, false), child: Text(ta ? 'வேண்டாம்' : 'Cancel')),
                              TextButton(onPressed: () => Navigator.pop(c, true), child: Text(ta ? 'நீக்கு' : 'Delete')),
                            ],
                          ),
                        );
                        if (ok == true) {
                          final all = loadNotes()..removeAt(i);
                          saveNotes(all);
                          setState(() {});
                        }
                      },
                    ),
                    onTap: () => edit(i),
                  ),
                );
              },
            ),
    );
  }
}

class NoteEdit extends StatefulWidget {
  const NoteEdit(this.ta, {this.index, this.title = '', this.body = '', super.key});
  final bool ta;
  final int? index;
  final String title, body;
  @override
  State<NoteEdit> createState() => _NoteEditState();
}

class _NoteEditState extends State<NoteEdit> {
  late final t = TextEditingController(text: widget.title), b = TextEditingController(text: widget.body);

  @override
  void initState() {
    super.initState();
    if (widget.index != null) {
      final n = loadNotes()[widget.index!];
      t.text = n['t'];
      b.text = n['b'];
    }
  }

  @override
  void dispose() {
    final m = {'t': t.text.trim(), 'b': b.text.trim(), 'd': DateTime.now().toIso8601String()};
    if (m['t'] != '' || m['b'] != '') {
      final n = loadNotes();
      widget.index == null ? n.insert(0, m) : n[widget.index!] = m;
      saveNotes(n);
    }
    t.dispose();
    b.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ta = widget.ta;
    return Scaffold(
      appBar: AppBar(title: Text(ta ? 'குறிப்பு' : 'Note'), actions: [
        IconButton(icon: const Icon(Icons.check), onPressed: () => Navigator.pop(context)),
      ]),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          TextField(
            controller: t,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            decoration: InputDecoration(hintText: ta ? 'தலைப்பு' : 'Title', border: InputBorder.none),
          ),
          const Divider(),
          Expanded(
            child: TextField(
              controller: b,
              maxLines: null,
              expands: true,
              textAlignVertical: TextAlignVertical.top,
              style: const TextStyle(fontSize: 18, height: 1.5),
              decoration: InputDecoration(hintText: ta ? 'இங்கே எழுதவும்...' : 'Write here...', border: InputBorder.none),
            ),
          ),
        ]),
      ),
    );
  }
}
