// Hifz Helper - Step 1-2 (see "Hifz Helper BUILD BRIEF.md", section 9)
// Page rendering, ayah highlight, Start/Stop, Ustaad switch, state machine.
// ASR and audio are simulated here: tap any word = "the hafiz recited this ayah".

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:just_audio/just_audio.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

const quranFont = 'IndopakNastaleeq';
const highlightColor = Color(0xFFFAC775);
const markerColor = Color(0xFF1A3FD6);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  WakelockPlus.enable();
  final raw = await rootBundle.loadString('assets/quran_pages.json');
  final pages = (jsonDecode(raw) as List).map((p) => QuranPage.fromJson(p)).toList();
  runApp(HifzApp(pages: pages));
}

const surahArabic = [
  "الفاتحة",
  "البقرة",
  "آل عمران",
  "النساء",
  "المائدة",
  "الأنعام",
  "الأعراف",
  "الأنفال",
  "التوبة",
  "يونس",
  "هود",
  "يوسف",
  "الرعد",
  "إبراهيم",
  "الحجر",
  "النحل",
  "بني إسرائيل",
  "الكهف",
  "مريم",
  "طٰهٰ",
  "الأنبياء",
  "الحج",
  "المؤمنون",
  "النور",
  "الفرقان",
  "الشعراء",
  "النمل",
  "القصص",
  "العنكبوت",
  "الروم",
  "لقمان",
  "السجدة",
  "الأحزاب",
  "سبأ",
  "فاطر",
  "يٰسٓ",
  "الصافات",
  "صٓ",
  "الزمر",
  "المؤمن",
  "حٰمٓ السجدة",
  "الشورى",
  "الزخرف",
  "الدخان",
  "الجاثية",
  "الأحقاف",
  "محمد",
  "الفتح",
  "الحجرات",
  "قٓ",
  "الذاريات",
  "الطور",
  "النجم",
  "القمر",
  "الرحمٰن",
  "الواقعة",
  "الحديد",
  "المجادلة",
  "الحشر",
  "الممتحنة",
  "الصف",
  "الجمعة",
  "المنافقون",
  "التغابن",
  "الطلاق",
  "التحريم",
  "الملك",
  "القلم",
  "الحاقة",
  "المعارج",
  "نوح",
  "الجن",
  "المزمل",
  "المدثر",
  "القيامة",
  "الدهر",
  "المرسلات",
  "النبأ",
  "النازعات",
  "عبس",
  "التكوير",
  "الانفطار",
  "المطففين",
  "الانشقاق",
  "البروج",
  "الطارق",
  "الأعلى",
  "الغاشية",
  "الفجر",
  "البلد",
  "الشمس",
  "الليل",
  "الضحى",
  "الم نشرح",
  "التين",
  "العلق",
  "القدر",
  "البينة",
  "الزلزال",
  "العاديات",
  "القارعة",
  "التكاثر",
  "العصر",
  "الهمزة",
  "الفيل",
  "قريش",
  "الماعون",
  "الكوثر",
  "الكافرون",
  "النصر",
  "اللهب",
  "الإخلاص",
  "الفلق",
  "الناس",
];

const surahNames = [
  "Al-Fatihah",
  "Al-Baqarah",
  "Aal-e-Imran",
  "An-Nisa",
  "Al-Ma'idah",
  "Al-An'am",
  "Al-A'raf",
  "Al-Anfal",
  "At-Tawbah",
  "Yunus",
  "Hud",
  "Yusuf",
  "Ar-Ra'd",
  "Ibrahim",
  "Al-Hijr",
  "An-Nahl",
  "Bani Isra'il",
  "Al-Kahf",
  "Maryam",
  "Ta-Ha",
  "Al-Anbiya",
  "Al-Hajj",
  "Al-Mu'minun",
  "An-Nur",
  "Al-Furqan",
  "Ash-Shu'ara",
  "An-Naml",
  "Al-Qasas",
  "Al-Ankabut",
  "Ar-Rum",
  "Luqman",
  "As-Sajdah",
  "Al-Ahzab",
  "Saba",
  "Fatir",
  "Ya-Sin",
  "As-Saffat",
  "Sad",
  "Az-Zumar",
  "Ghafir",
  "Fussilat",
  "Ash-Shura",
  "Az-Zukhruf",
  "Ad-Dukhan",
  "Al-Jathiyah",
  "Al-Ahqaf",
  "Muhammad",
  "Al-Fath",
  "Al-Hujurat",
  "Qaf",
  "Adh-Dhariyat",
  "At-Tur",
  "An-Najm",
  "Al-Qamar",
  "Ar-Rahman",
  "Al-Waqi'ah",
  "Al-Hadid",
  "Al-Mujadilah",
  "Al-Hashr",
  "Al-Mumtahanah",
  "As-Saff",
  "Al-Jumu'ah",
  "Al-Munafiqun",
  "At-Taghabun",
  "At-Talaq",
  "At-Tahrim",
  "Al-Mulk",
  "Al-Qalam",
  "Al-Haqqah",
  "Al-Ma'arij",
  "Nuh",
  "Al-Jinn",
  "Al-Muzzammil",
  "Al-Muddaththir",
  "Al-Qiyamah",
  "Al-Insan",
  "Al-Mursalat",
  "An-Naba",
  "An-Nazi'at",
  "Abasa",
  "At-Takwir",
  "Al-Infitar",
  "Al-Mutaffifin",
  "Al-Inshiqaq",
  "Al-Buruj",
  "At-Tariq",
  "Al-A'la",
  "Al-Ghashiyah",
  "Al-Fajr",
  "Al-Balad",
  "Ash-Shams",
  "Al-Layl",
  "Ad-Duha",
  "Ash-Sharh",
  "At-Tin",
  "Al-Alaq",
  "Al-Qadr",
  "Al-Bayyinah",
  "Az-Zalzalah",
  "Al-Adiyat",
  "Al-Qari'ah",
  "At-Takathur",
  "Al-Asr",
  "Al-Humazah",
  "Al-Fil",
  "Quraysh",
  "Al-Ma'un",
  "Al-Kawthar",
  "Al-Kafirun",
  "An-Nasr",
  "Al-Masad",
  "Al-Ikhlas",
  "Al-Falaq",
  "An-Nas",
];

class ParaInfo {
  final int number;
  final String startAyah;
  final int pageIndex;
  final String name;
  const ParaInfo(this.number, this.startAyah, this.pageIndex, this.name);
}

// Indo-Pak para starts, checked against the 16-line layout (every para starts at the top of a page).
const paras = [
  ParaInfo(1, "1:1", 0, "الٓمّٓ"),
  ParaInfo(2, "2:142", 19, "سَیَقُوْلُ السُّفَهَآءُ"),
  ParaInfo(3, "2:253", 37, "تِلْكَ الرُّسُلُ"),
  ParaInfo(4, "3:92", 55, "لَنْ تَنَالُوا"),
  ParaInfo(5, "4:24", 73, "وَّالْمُحْصَنٰتُ مِنَ"),
  ParaInfo(6, "4:148", 91, "لَا یُحِبُّ"),
  ParaInfo(7, "5:83", 109, "وَاِذَا سَمِعُوْا"),
  ParaInfo(8, "6:111", 127, "وَلَوْ اَنَّنَا"),
  ParaInfo(9, "7:88", 145, "قَالَ الْمَلَاُ"),
  ParaInfo(10, "8:41", 163, "وَاعْلَمُوْۤا اَنَّمَا"),
  ParaInfo(11, "9:94", 181, "یَعْتَذِرُوْنَ اِلَیْكُمْ"),
  ParaInfo(12, "11:6", 199, "وَمَا مِنْ"),
  ParaInfo(13, "12:53", 217, "وَمَاۤ اُبَرِّئُ"),
  ParaInfo(14, "15:2", 235, "رُبَمَا"),
  ParaInfo(15, "17:1", 253, "سُبْحٰنَ الَّذِیْۤ"),
  ParaInfo(16, "18:75", 271, "قَالَ اَلَمْ"),
  ParaInfo(17, "21:1", 289, "اِقْتَرَبَ لِلنَّاسِ"),
  ParaInfo(18, "23:1", 307, "قَدْ اَفْلَحَ"),
  ParaInfo(19, "25:21", 325, "وَقَالَ الَّذِیْنَ"),
  ParaInfo(20, "27:60", 343, "اَمَّنْ خَلَقَ"),
  ParaInfo(21, "29:45", 361, "اُتْلُ مَاۤ"),
  ParaInfo(22, "33:31", 379, "وَمَنْ یَّقْنُتْ"),
  ParaInfo(23, "36:22", 397, "وَمَا لِیَ"),
  ParaInfo(24, "39:32", 415, "فَمَنْ اَظْلَمُ"),
  ParaInfo(25, "41:47", 433, "اِلَیْهِ یُرَدُّ"),
  ParaInfo(26, "46:1", 451, "حٰمٓ"),
  ParaInfo(27, "51:31", 469, "قَالَ فَمَا"),
  ParaInfo(28, "58:1", 487, "قَدْ سَمِعَ"),
  ParaInfo(29, "67:1", 507, "تَبٰرَكَ الَّذِیْ"),
  ParaInfo(30, "78:1", 527, "عَمَّ"),
];

// ---------------- Data ----------------

class Word {
  final String text;
  final String ayah; // "surah:ayah"
  final bool marker; // ayah-end marker (drawn by the font)
  Word(this.text, this.ayah, this.marker);
}

class Line {
  final String type; // ayah | surah_name | basmallah
  final bool centered;
  final int surah;
  final List<Word> words;
  Line(this.type, this.centered, this.surah, this.words);
}

class QuranPage {
  final List<Line> lines;
  QuranPage(this.lines);

  factory QuranPage.fromJson(List<dynamic> json) => QuranPage(json.map((l) {
        final m = l as Map<String, dynamic>;
        final words = (m['w'] as List? ?? [])
            .map((w) => Word(w[0] as String, w[1] as String, w[2] == 1))
            .toList();
        return Line(m['t'] as String, m['c'] == 1, (m['s'] ?? 0) as int, words);
      }).toList());

  /// Ayah keys in reading order (an ayah that started on the previous page is included).
  List<String> get ayahs {
    final out = <String>[];
    for (final l in lines) {
      for (final w in l.words) {
        if (out.isEmpty || out.last != w.ayah) out.add(w.ayah);
      }
    }
    return out;
  }

  int get firstSurah {
    for (final l in lines) {
      if (l.words.isNotEmpty) return int.parse(l.words.first.ayah.split(':').first);
      if (l.surah > 0) return l.surah;
    }
    return 1;
  }
}

// ---------------- Search index (whole Quran) ----------------

String normArabic(String t) {
  t = t.replaceAll(RegExp(r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\uE000-\uF8FF\u0640]'), '');
  const map = {'ی': 'ي', 'ى': 'ي', 'ک': 'ك', 'ہ': 'ه', 'ة': 'ه', 'ٱ': 'ا', 'أ': 'ا', 'إ': 'ا', 'آ': 'ا', 'ؤ': 'و', 'ئ': 'ي'};
  map.forEach((a, b) => t = t.replaceAll(a, b));
  return t.replaceAll(RegExp(r'[^\u0621-\u064A]'), '');
}

Set<String> trigrams(String s) => {for (var i = 0; i + 3 <= s.length; i++) s.substring(i, i + 3)};

// Search skeleton: also drop alif and hamza, because Indo-Pak spelling
// (e.g. كتٰب, صلٰوة) and normal Arabic (كتاب, صلاة) differ mostly there.
String normSearch(String t) => normArabic(t).replaceAll(RegExp('[اء]'), '');

class QuranIndex {
  final List<String> order = []; // all ayah keys in Quran order
  final Map<String, int> page = {}; // ayah -> first page index
  final Map<String, String> text = {}; // ayah -> search skeleton
  final Map<String, Set<String>> grams = {};

  QuranIndex(List<QuranPage> pages) {
    final buf = <String, StringBuffer>{};
    for (var p = 0; p < pages.length; p++) {
      for (final l in pages[p].lines) {
        for (final w in l.words) {
          if (!page.containsKey(w.ayah)) {
            page[w.ayah] = p;
            order.add(w.ayah);
            buf[w.ayah] = StringBuffer();
          }
          if (!w.marker) buf[w.ayah]!.write(normSearch(w.text));
        }
      }
    }
    buf.forEach((k, v) {
      text[k] = v.toString();
      grams[k] = trigrams(text[k]!);
    });
  }

  /// Best ayah for what the reciter said, or null if not sure.
  /// Step 1: quick filter by shared trigrams. Step 2: compare with the best
  /// same-length piece of each candidate ayah, so long ayahs get no unfair advantage.
  String? search(String heard) {
    final h = normSearch(heard);
    final hg = trigrams(h);
    if (hg.length < 4) return null;
    String? best;
    var bestScore = 0.0;
    grams.forEach((k, g) {
      if (hg.where(g.contains).length / hg.length < 0.35) return;
      final t = text[k]!;
      final win = h.length;
      var score = 0.0;
      for (var p = 0; p == 0 || p + win <= t.length; p += 3) {
        final piece = t.length <= win ? t : t.substring(p, p + win);
        final pg = trigrams(piece);
        final inter = hg.where(pg.contains).length;
        final jac = inter / (hg.length + pg.length - inter);
        if (jac > score) score = jac;
        if (t.length <= win) break;
      }
      // Small bonus when the recitation covers most of the ayah, so a phrase
      // like "الحمد لله رب العالمين" picks 1:2 rather than a longer ayah ending with it.
      final cover = h.length >= t.length ? 1.0 : h.length / t.length;
      final total = score * 0.9 + cover * 0.1;
      if (total > bestScore) {
        bestScore = total;
        best = k;
      }
    });
    return bestScore >= 0.3 ? best : null;
  }

  String? next(String key) {
    final i = order.indexOf(key);
    return (i >= 0 && i < order.length - 1) ? order[i + 1] : null;
  }
}

// ---------------- State machine ----------------

enum HState { idle, listening, repeating, asking, waiting }

const stateLabel = {
  HState.idle: 'Ruka hua',
  HState.listening: 'Listening',
  HState.repeating: 'Repeating',
  HState.asking: 'Asking',
  HState.waiting: 'Waiting for command',
};

class HifzApp extends StatelessWidget {
  final List<QuranPage> pages;
  const HifzApp({super.key, required this.pages});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Noor-e-Hifz',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: Colors.green, useMaterial3: true),
        home: HomeScreen(pages: pages),
      );
}

class HomeScreen extends StatefulWidget {
  final List<QuranPage> pages;
  const HomeScreen({super.key, required this.pages});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int pageIndex = 2; // page 3 (Al-Baqarah 2:5-17), the tested page
  HState state = HState.idle;
  bool teacherOn = false; // Ustaad stays OFF until the teacher turns it on
  String? currentAyah;
  int repeatCount = 3;
  final TransformationController zoomCtrl = TransformationController();
  double zoom = 1.0;
  int repeatDone = 0;
  Timer? _timer;
  String message = 'App tayyar hai';

  // Ustaad OFF mode: Qari playback and Search.
  late final QuranIndex index = QuranIndex(widget.pages);
  final AudioPlayer qari = AudioPlayer();
  final AudioPlayer beeper = AudioPlayer();
  final SpeechToText stt = SpeechToText();
  bool qariPlaying = false;
  bool searching = false;

  final FlutterTts tts = FlutterTts();
  int qariRep = 0; // repeats done for the current ayah in Qari mode
  bool hafizPlaying = false; // Husary repeating the recognised ayah (Ustaad ON mode)

  @override
  void initState() {
    super.initState();
    qari.processingStateStream.listen((st) {
      if (st != ProcessingState.completed || currentAyah == null) return;
      if (hafizPlaying) {
        setState(() => repeatDone++);
        if (repeatDone < repeatCount) {
          _replay();
        } else {
          hafizPlaying = false;
          _go(HState.asking, msg: 'Agli ayat par jaoon?');
          beep('beep_found');
          speak('Agli ayat par jaoon?');
        }
      } else if (qariPlaying) {
        qariRep++;
        if (qariRep < repeatCount) {
          _gapThen(_replay); // short pause after every repeat to hear "Stop"
        } else {
          final n = index.next(currentAyah!);
          if (n == null) {
            stopQari();
          } else {
            qariRep = 0;
            _gapThen(() => playAyah(n));
          }
        }
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _welcome());
  }

  Future<void> _replay() async {
    await qari.seek(Duration.zero);
    await qari.play();
  }

  Future<void> speak(String text, {String lang = 'ur-PK'}) async {
    try {
      await tts.setLanguage(lang);
      await tts.awaitSpeakCompletion(true);
      await tts.speak(text);
    } catch (_) {}
  }

  // App open: Bismillah (Husary 1:1), then "App tayyar hai".
  Future<void> _welcome() async {
    try {
      await qari.setUrl('https://everyayah.com/data/Husary_128kbps/001001.mp3');
      await qari.play();
      await qari.processingStateStream.firstWhere((s) => s == ProcessingState.completed);
    } catch (_) {}
    final a = (currentAyah ?? page.ayahs.first).split(':');
    await speak('سورة ${surahArabic[int.parse(a[0]) - 1]}', lang: 'ar');
    await speak('Ayat number ${a[1]}. Safha ${pageIndex + 1}. App tayyar hai');
    _idleListen();
  }

  // Exit: always "Sadaqa Allahul Azeem" before closing.
  Future<void> exitApp() async {
    qariPlaying = false;
    hafizPlaying = false;
    await qari.stop();
    await stt.stop();
    await speak('صَدَقَ اللّٰهُ الْعَظِيْم', lang: 'ar');
    SystemNavigator.pop();
  }

  bool _sttInit = false;
  Future<bool> _sttReady() async {
    if (!_sttInit) _sttInit = await stt.initialize(onStatus: _onSttStatus);
    return _sttInit;
  }

  bool get _idleSelf => mounted && !teacherOn && !qariPlaying && !searching;

  void _onSttStatus(String st) {
    if ((st == 'done' || st == 'notListening') && _idleSelf) {
      Future.delayed(const Duration(milliseconds: 700), _idleListen);
    }
  }

  // Ustaad OFF and nothing playing: wait for the hafiz to say "Start".
  Future<void> _idleListen() async {
    if (!_idleSelf || stt.isListening || !await _sttReady()) return;
    await stt.listen(
      listenFor: const Duration(seconds: 15),
      pauseFor: const Duration(seconds: 5),
      onResult: (r) {
        final t = r.recognizedWords.toLowerCase();
        if (_idleSelf && ['start', 'shuru', 'سٹارٹ', 'اسٹارٹ', 'شروع'].any(t.contains)) {
          stt.stop();
          startQari();
        }
      },
    );
  }

  int _playGen = 0; // changes on every Start/Stop, so old pending steps are dropped

  // After each recitation: about 5 seconds to say "Stop"; otherwise go on.
  // A short beep tells the hafiz the mic is open; what was heard is shown on screen.
  static const _stopWords = ['stop', 'top', 'ruko', 'rukho', 'سٹاپ', 'اسٹاپ', 'اسٹوپ', 'روکو', 'رکو', 'ستوب'];
  static const _nextWords = ['next', 'agli', 'agla', 'aage', 'اگلی', 'اگلا', 'آگے', 'اگلے'];
  static const _prevWords = ['previous', 'pichli', 'peechay', 'پچھلی', 'پچھلا', 'پیچھے'];

  Future<void> _gapThen(Future<void> Function() next) async {
    final gen = _playGen;
    String? cmd; // stop | next | prev
    if (await _sttReady()) {
      await stt.stop();
      await Future.delayed(const Duration(milliseconds: 300));
      await beep('beep_start');
      setState(() => message = 'Sun raha hai... "Stop" ya "Agli ayat" bolein');
      await stt.listen(
        listenFor: const Duration(seconds: 5),
        pauseFor: const Duration(seconds: 4),
        onResult: (r) {
          final t = r.recognizedWords.toLowerCase();
          if (t.isNotEmpty && mounted) setState(() => message = 'Suna: $t');
          if (cmd != null) return;
          if (_stopWords.any(t.contains)) {
            cmd = 'stop';
            if (gen == _playGen && qariPlaying) stopQari();
          } else if (_nextWords.any(t.contains)) {
            cmd = 'next';
          } else if (_prevWords.any(t.contains)) {
            cmd = 'prev';
          }
        },
      );
    }
    await Future.delayed(const Duration(milliseconds: 5300));
    if (gen != _playGen || !qariPlaying || cmd == 'stop') return;
    await stt.stop();
    if (cmd == 'next' || cmd == 'prev') {
      final i = index.order.indexOf(currentAyah!);
      final j = cmd == 'next' ? i + 1 : i - 1;
      if (j >= 0 && j < index.order.length) {
        qariRep = 0;
        await playAyah(index.order[j]);
        return;
      }
    }
    await next();
  }

  // ---- Search by surah name: "سورة يس" / "سورة البقرة ٢٥٥" ----
  static const _surahAlias = {
    36: ['ياسين', 'يسين'], 20: ['طاها', 'طه'], 38: ['صاد'], 50: ['قاف'], 17: ['الاسراء'],
    40: ['غافر'], 41: ['فصلت'], 76: ['الانسان'], 94: ['الشرح', 'الانشراح'], 111: ['المسد'],
  };

  Set<String> _bigrams(String x) => {for (var i = 0; i + 2 <= x.length; i++) x.substring(i, i + 2)};

  String? _surahCommand(String heard) {
    if (!heard.contains('سور') && !heard.contains('sura')) return null;
    final numMatch = RegExp(r'[0-9٠-٩]+').firstMatch(heard);
    int? ayah;
    if (numMatch != null) {
      final d = numMatch.group(0)!.split('').map((c) {
        final i = '٠١٢٣٤٥٦٧٨٩'.indexOf(c);
        return i >= 0 ? '$i' : c;
      }).join();
      ayah = int.tryParse(d);
    }
    final words = heard.replaceAll(RegExp(r'[0-9٠-٩]+'), ' ').split(RegExp(r'\s+'));
    final rest = normSearch(words.where((w) => !w.contains('سور')).join());
    if (rest.isEmpty) return null;
    final hb = _bigrams(rest);
    var best = -1;
    var bestScore = 0.0;
    for (var i = 0; i < 114; i++) {
      for (final name in [surahArabic[i], ...?_surahAlias[i + 1]]) {
        final nb = _bigrams(normSearch(name));
        if (nb.isEmpty) continue;
        final inter = hb.where(nb.contains).length;
        final dice = 2 * inter / (hb.length + nb.length);
        if (dice > bestScore) {
          bestScore = dice;
          best = i + 1;
        }
      }
    }
    if (best < 0 || bestScore < 0.5) return null;
    final key = '$best:${ayah ?? 1}';
    return index.page.containsKey(key) ? key : '$best:1';
  }

  Future<void> beep(String name) async {
    try {
      await beeper.setAsset('assets/$name.wav');
      await beeper.play();
    } catch (_) {}
    HapticFeedback.vibrate();
    if (name != 'beep_start') {
      await Future.delayed(const Duration(milliseconds: 250));
      HapticFeedback.vibrate();
    }
  }

  Future<void> playAyah(String key) async {
    final parts = key.split(':');
    final url = 'https://everyayah.com/data/Husary_128kbps/'
        '${parts[0].padLeft(3, '0')}${parts[1].padLeft(3, '0')}.mp3';
    setState(() {
      currentAyah = key;
      pageIndex = index.page[key]!;
      message = 'Qari: ayat $key';
    });
    WakelockPlus.enable(); // keep the screen on while the Quran plays
    try {
      await qari.setUrl(url);
      await qari.play();
    } catch (e) {
      setState(() {
        qariPlaying = false;
        message = 'Audio nahi chali. Internet check karein.';
      });
    }
  }

  void startQari() {
    final onPage = page.ayahs;
    final start = (currentAyah != null && onPage.contains(currentAyah)) ? currentAyah! : onPage.first;
    _playGen++;
    setState(() {
      qariPlaying = true;
      qariRep = 0;
    });
    beep('beep_start');
    playAyah(start);
  }

  void stopQari() {
    _playGen++;
    qari.stop();
    stt.stop();
    beep('beep_fail');
    setState(() {
      qariPlaying = false;
      message = 'Qari ruk gaye';
    });
    Future.delayed(const Duration(milliseconds: 800), _idleListen);
  }

  Future<void> toggleSearch() async {
    if (searching) {
      await stt.stop();
      setState(() => searching = false);
      _idleListen();
      return;
    }
    if (qariPlaying) stopQari();
    setState(() => searching = true);
    await stt.stop();
    await speak('Search', lang: 'en-US');
    final ok = await _sttReady();
    if (!ok) {
      setState(() {
        searching = false;
        message = 'Mic ki ijazat dein';
      });
      return;
    }
    await beep('beep_start');
    setState(() {
      searching = true;
      message = 'Ayat parhein, app dhoond rahi hai...';
    });
    await stt.listen(
      localeId: 'ar_SA',
      listenFor: const Duration(seconds: 20),
      pauseFor: const Duration(seconds: 3),
      onResult: (r) {
        if (r.finalResult) onHeard(r.recognizedWords);
      },
    );
  }

  void onHeard(String text) {
    final byName = _surahCommand(text);
    final key = byName ?? index.search(text);
    setState(() => searching = false);
    Future.delayed(const Duration(seconds: 2), _idleListen);
    if (key == null) {
      beep('beep_fail');
      setState(() => message = 'Ayat nahi mili, dobara parhein');
      return;
    }
    beep('beep_found');
    setState(() {
      currentAyah = key;
      pageIndex = index.page[key]!;
      message = 'Mil gayi: ayat $key';
    });
    final p = key.split(':');
    speak('سورة ${surahArabic[int.parse(p[0]) - 1]}', lang: 'ar')
        .then((_) => speak('Ayat number ${p[1]}'));
  }

  QuranPage get page => widget.pages[pageIndex];

  // First page of each surah (index 0 = surah 1), worked out from the data.
  late final List<int> surahStartPage = () {
    final out = List<int>.filled(115, -1);
    for (var p = 0; p < widget.pages.length; p++) {
      for (final l in widget.pages[p].lines) {
        for (final w in l.words) {
          final parts = w.ayah.split(':');
          if (parts[1] == '1') {
            final s = int.parse(parts[0]);
            if (out[s] < 0) out[s] = p;
          }
        }
      }
    }
    return out;
  }();

  void goToPage(int index) {
    setState(() {
      pageIndex = index.clamp(0, widget.pages.length - 1);
      currentAyah = null;
    });
    _go(HState.idle, msg: 'Safha ${pageIndex + 1}');
  }

  Future<void> pickSurah() async {
    final s = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SizedBox(
        height: MediaQuery.of(ctx).size.height * 0.75,
        child: ListView.builder(
          itemCount: 114,
          itemBuilder: (_, i) => ListTile(
            leading: CircleAvatar(child: Text('${i + 1}')),
            title: Text(surahNames[i]),
            trailing: Text('Safha ${surahStartPage[i + 1] + 1}'),
            onTap: () => Navigator.pop(ctx, i + 1),
          ),
        ),
      ),
    );
    if (s != null) goToPage(surahStartPage[s]);
  }

  int get paraNumber {
    var n = 1;
    for (final p in paras) {
      if (p.pageIndex <= pageIndex) n = p.number;
    }
    return n;
  }

  Future<void> pickPara() async {
    final i = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SizedBox(
        height: MediaQuery.of(ctx).size.height * 0.75,
        child: ListView.builder(
          itemCount: paras.length,
          itemBuilder: (_, i) => ListTile(
            leading: CircleAvatar(child: Text('${paras[i].number}')),
            title: Text(paras[i].name,
                textDirection: TextDirection.rtl,
                style: const TextStyle(fontFamily: quranFont, fontSize: 24)),
            trailing: Text('Safha ${paras[i].pageIndex + 1}'),
            onTap: () => Navigator.pop(ctx, i),
          ),
        ),
      ),
    );
    if (i != null) goToPage(paras[i].pageIndex);
  }

  Future<void> pickPage() async {
    final ctrl = TextEditingController();
    final n = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Safha number (1-548)'),
        content: TextField(controller: ctrl, keyboardType: TextInputType.number, autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, int.tryParse(ctrl.text)), child: const Text('Kholo')),
        ],
      ),
    );
    if (n != null && n >= 1 && n <= widget.pages.length) goToPage(n - 1);
  }

  @override
  void dispose() {
    _timer?.cancel();
    qari.dispose();
    beeper.dispose();
    super.dispose();
  }

  // Every state change goes through here, so teacher OFF can always stop everything.
  void _go(HState s, {String? msg}) {
    _timer?.cancel();
    if (s == HState.idle && hafizPlaying) {
      hafizPlaying = false;
      qari.stop();
    }
    setState(() {
      state = s;
      if (msg != null) message = msg;
    });
    beep(s == HState.idle ? 'beep_fail' : 'beep_start'); // every change: beep + vibration
    // TODO step 3: spoken prompt (Urdu) for every change.
  }

  void onMainButton() {
    if (!teacherOn) return;
    if (state == HState.idle) {
      _go(HState.listening, msg: 'Parhna shuru karein');
    } else if (state == HState.asking || state == HState.repeating) {
      if (hafizPlaying) {
        hafizPlaying = false;
        qari.stop();
      }
      // Hafiz pressed Stop after the question: listen for a command (5-8 s).
      _go(HState.waiting, msg: 'Bolein: "Go to Next" ya "Repeat"');
    } else {
      _go(HState.idle, msg: 'Ruk gaya');
    }
  }

  // Finger on an ayah: Ustaad ON = simulated recognition; Ustaad OFF = qari plays from that ayah.
  void onWordLongPress(String ayah) {
    if (teacherOn) setTeacher(false);
    HapticFeedback.heavyImpact();
    onWordTap(ayah);
  }

  void onWordTap(String ayah) {
    if (teacherOn) {
      onAyahRecognised(ayah);
      return;
    }
    stt.stop();
    qari.stop();
    _playGen++;
    setState(() {
      qariPlaying = true;
      qariRep = 0;
    });
    beep('beep_start');
    playAyah(ayah);
  }

  // Simulated ASR: in step 4 this is called by the server's answer.
  void onAyahRecognised(String ayah) {
    if (!teacherOn || state != HState.listening) return;
    setState(() {
      currentAyah = ayah;
      repeatDone = 0;
    });
    _startRepeating();
  }

  void _startRepeating() {
    _go(HState.repeating, msg: 'Ayat $currentAyah dohrai ja rahi hai');
    hafizPlaying = true;
    setState(() => repeatDone = 0);
    final key = currentAyah!;
    playAyah(key);
  }

  // Simulated voice commands (step 3 uses on-device keyword recognition).
  void onCommand(String cmd) {
    if (!teacherOn) return;
    if (cmd == 'next') {
      _nextAyah();
    } else {
      setState(() => repeatDone = 0);
      _startRepeating();
    }
  }

  void _nextAyah() {
    final list = page.ayahs;
    final i = currentAyah == null ? -1 : list.indexOf(currentAyah!);
    if (i >= 0 && i < list.length - 1) {
      setState(() => currentAyah = list[i + 1]);
    } else if (pageIndex < widget.pages.length - 1) {
      // Page finished: open the next page automatically.
      setState(() {
        pageIndex++;
        final next = page.ayahs;
        currentAyah = next.isEmpty ? null : (next.first == currentAyah && next.length > 1 ? next[1] : next.first);
      });
    }
    _go(HState.listening, msg: 'Ayat $currentAyah parhein');
  }

  void setTeacher(bool on) {
    if (qariPlaying) stopQari();
    stt.stop();
    setState(() {
      teacherOn = on;
      searching = false;
    });
    _go(HState.idle, msg: on ? 'Ustaad ne shuru kiya' : 'Ustaad ne roka');
    speak(on ? 'Ustaad ne shuru kiya' : 'Ustaad ne roka');
    if (!on) Future.delayed(const Duration(seconds: 2), _idleListen);
  }

  void changePage(int delta) {
    final n = (pageIndex + delta).clamp(0, widget.pages.length - 1);
    setState(() {
      pageIndex = n;
      currentAyah = null;
    });
    _go(HState.idle, msg: 'Safha ${n + 1}');
  }

  @override
  Widget build(BuildContext context) {
    final running = state != HState.idle;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) exitApp();
      },
      child: Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
          child: Column(children: [
            _header(),
            _statusLine(),
            if (state == HState.asking || state == HState.waiting) _commandBar(),
            _paraBar(),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.black26),
                  borderRadius: BorderRadius.circular(6),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: InteractiveViewer(
                  transformationController: zoomCtrl,
                  minScale: 1,
                  maxScale: 3,
                  onInteractionEnd: (_) => setState(() => zoom = zoomCtrl.value.getMaxScaleOnAxis()),
                  child: PageView16(page: page, highlight: currentAyah, onWordTap: onWordTap, onWordLongPress: onWordLongPress),
                ),
              ),
            ),
            const SizedBox(height: 10),
            if (teacherOn)
              Semantics(
              button: true,
              label: running ? 'Stop' : 'Start',
              child: SizedBox(
                width: double.infinity,
                height: 76,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: running ? const Color(0xFFC62828) : const Color(0xFF2E7D32),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: teacherOn ? onMainButton : null,
                  child: Text(running ? 'Stop' : 'Start',
                      style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                ),
              ),
            ),
            if (!teacherOn) _selfButtons(),
          ]),
        ),
      ),
    ),
    );
  }

  Widget _bigButton(String label, Color color, VoidCallback onTap) => Expanded(
        child: Semantics(
          button: true,
          label: label,
          child: SizedBox(
            height: 76,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: color,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: onTap,
              child: Text(label, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            ),
          ),
        ),
      );

  // Ustaad OFF: left = Qari recites from this page, right = Search by reciting.
  Widget _selfButtons() => Row(children: [
        _bigButton(qariPlaying ? 'Qari Stop' : 'Qari Start',
            qariPlaying ? const Color(0xFFC62828) : const Color(0xFF2E7D32),
            qariPlaying ? stopQari : startQari),
        const SizedBox(width: 10),
        _bigButton(searching ? 'Sun raha...' : 'Search',
            searching ? const Color(0xFFC62828) : const Color(0xFF1565C0), toggleSearch),
      ]);

  Widget _header() => Column(children: [
        Row(children: [
          IconButton(
              tooltip: 'Agla safha', onPressed: () => changePage(1), icon: const Icon(Icons.chevron_left)),
          Expanded(
            child: InkWell(
              onTap: pickSurah,
              child: Row(children: [
                const Icon(Icons.arrow_drop_down),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text('${page.firstSurah}. ${surahArabic[page.firstSurah - 1]}',
                        textDirection: TextDirection.rtl,
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                  ),
                ),
              ]),
            ),
          ),
          const Text('Ustaad'),
          Switch(value: teacherOn, onChanged: setTeacher),
          IconButton(
              tooltip: 'Band karo',
              onPressed: exitApp,
              icon: const Icon(Icons.power_settings_new, color: Color(0xFFC62828))),
          IconButton(
              tooltip: 'Pichla safha', onPressed: () => changePage(-1), icon: const Icon(Icons.chevron_right)),
        ]),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          const Text('Repeat'),
          IconButton(
              onPressed: () => setState(() => repeatCount = (repeatCount - 1).clamp(1, 10)),
              icon: const Icon(Icons.remove_circle_outline)),
          Text('$repeatCount', style: const TextStyle(fontSize: 18)),
          IconButton(
              onPressed: () => setState(() => repeatCount = (repeatCount + 1).clamp(1, 10)),
              icon: const Icon(Icons.add_circle_outline)),
        ]),
      ]);

  // Para (Arabic name) and Safha, just above the page.
  Widget _paraBar() => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(children: [
          InkWell(
            onTap: pickPage,
            child: Text('Safha ${pageIndex + 1} \u25BE', style: const TextStyle(fontSize: 15, color: Colors.black54)),
          ),
          const Icon(Icons.zoom_out, size: 20),
          Expanded(
            child: Slider(
              value: zoom,
              min: 1,
              max: 3,
              onChanged: (v) {
                setState(() => zoom = v);
                zoomCtrl.value = Matrix4.identity()..scale(v, v, 1.0);
              },
            ),
          ),
          const Icon(Icons.zoom_in, size: 20),
          InkWell(
            onTap: pickPara,
            child: Row(children: [
              const Icon(Icons.arrow_drop_down),
              Text(paras[paraNumber - 1].name,
                  textDirection: TextDirection.rtl,
                  style: const TextStyle(fontFamily: quranFont, fontSize: 20)),
              Text('  پارہ $paraNumber',
                  textDirection: TextDirection.rtl, style: const TextStyle(fontSize: 16)),
            ]),
          ),
        ]),
      );

  Widget _statusLine() => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Expanded(
            child: Text(
              currentAyah == null
                  ? message
                  : 'Ayah $currentAyah · Repeat ${repeatDone.clamp(0, repeatCount)} of $repeatCount · $message',
              style: const TextStyle(fontSize: 14),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
                color: const Color(0xFFE3F2FD), borderRadius: BorderRadius.circular(10)),
            child: Text(stateLabel[state]!, style: const TextStyle(color: Color(0xFF0D47A1))),
          ),
        ]),
      );

  // Stand-in for the spoken commands until step 3.
  Widget _commandBar() => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(children: [
          Expanded(
              child: OutlinedButton(
                  onPressed: () => onCommand('repeat'), child: const Text('"Repeat"'))),
          const SizedBox(width: 8),
          Expanded(
              child: FilledButton.tonal(
                  onPressed: () => onCommand('next'), child: const Text('"Go to Next"'))),
        ]),
      );
}

// ---------------- 16-line page renderer ----------------

class PageView16 extends StatelessWidget {
  final QuranPage page;
  final String? highlight;
  final void Function(String ayah) onWordTap;
  final void Function(String ayah) onWordLongPress;
  const PageView16(
      {super.key, required this.page, this.highlight, required this.onWordTap, required this.onWordLongPress});

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        final lineH = c.maxHeight / 16;
        final baseSize = (lineH * 0.55).clamp(10.0, 40.0);
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              for (final l in page.lines)
                SizedBox(height: lineH, child: _line(l, c.maxWidth, baseSize)),
            ],
          ),
        );
      });

  Widget _line(Line l, double width, double baseSize) {
    if (l.type == 'surah_name') {
      return Container(
        alignment: Alignment.center,
        margin: const EdgeInsets.symmetric(vertical: 2),
        decoration: BoxDecoration(border: Border.all(color: Colors.black54)),
        child: Text('سُوْرَةُ ${l.surah}',
            style: TextStyle(fontFamily: quranFont, fontSize: baseSize * 0.9)),
      );
    }
    if (l.type == 'basmallah') {
      return Center(
        child: Text('بِسْمِ اللّٰهِ الرَّحْمٰنِ الرَّحِیْمِ',
            style: TextStyle(fontFamily: quranFont, fontSize: baseSize)),
      );
    }

    // Shrink this line's font if its words do not fit the width.
    const minGap = 4.0;
    double total = 0;
    for (final w in l.words) {
      final tp = TextPainter(
        text: TextSpan(text: w.text, style: TextStyle(fontFamily: quranFont, fontSize: baseSize)),
        textDirection: TextDirection.rtl,
      )..layout();
      total += tp.width;
    }
    final avail = (width - minGap * (l.words.length - 1)) * 0.96; // room for waqf signs
    final size = total > avail ? baseSize * avail / total : baseSize;

    bool hl(Word w) => highlight != null && w.ayah == highlight;
    final children = <Widget>[];
    for (var i = 0; i < l.words.length; i++) {
      final w = l.words[i];
      children.add(GestureDetector(
        onTap: () => onWordTap(w.ayah),
        onLongPress: () => onWordLongPress(w.ayah),
        child: Container(
          color: hl(w) ? highlightColor : null,
          alignment: Alignment.center,
          child: Text(w.text,
              style: TextStyle(
                  fontFamily: quranFont,
                  fontSize: size,
                  color: w.marker ? markerColor : Colors.black,
                  height: 1.6)),
        ),
      ));
      if (i < l.words.length - 1) {
        final joined = hl(w) && hl(l.words[i + 1]);
        final gap = Container(color: joined ? highlightColor : null);
        children.add(l.centered ? SizedBox(width: minGap * 2, child: gap) : Expanded(child: gap));
      }
    }
    return Row(
      mainAxisAlignment: l.centered ? MainAxisAlignment.center : MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }
}
