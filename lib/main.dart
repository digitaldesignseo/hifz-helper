// Hifz Helper - Step 1-2 (see "Hifz Helper BUILD BRIEF.md", section 9)
// Page rendering, ayah highlight, Start/Stop, Ustaad switch, state machine.
// ASR and audio are simulated here: tap any word = "the hafiz recited this ayah".

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  bool teacherOn = true;
  String? currentAyah;
  int repeatCount = 3;
  int repeatDone = 0;
  Timer? _timer;
  String message = 'App tayyar hai';

  QuranPage get page => widget.pages[pageIndex];

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // Every state change goes through here, so teacher OFF can always stop everything.
  void _go(HState s, {String? msg}) {
    _timer?.cancel();
    setState(() {
      state = s;
      if (msg != null) message = msg;
    });
    HapticFeedback.mediumImpact();
    // TODO step 3: beep + spoken prompt (Urdu) for every change.
  }

  void onMainButton() {
    if (!teacherOn) return;
    if (state == HState.idle) {
      _go(HState.listening, msg: 'Parhna shuru karein');
    } else if (state == HState.asking || state == HState.repeating) {
      // Hafiz pressed Stop after the question: listen for a command (5-8 s).
      _go(HState.waiting, msg: 'Bolein: "Go to Next" ya "Repeat"');
    } else {
      _go(HState.idle, msg: 'Ruk gaya');
    }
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
    // Simulated Husary playback: one repeat every 2 seconds. Step 3 plays real audio.
    _timer = Timer.periodic(const Duration(seconds: 2), (t) {
      setState(() => repeatDone++);
      if (repeatDone >= repeatCount) {
        t.cancel();
        _go(HState.asking, msg: 'Agli ayat par jaoon?');
      }
    });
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
    setState(() => teacherOn = on);
    _go(HState.idle, msg: on ? 'Ustaad ne shuru kiya' : 'Ustaad ne roka');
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
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
          child: Column(children: [
            _header(),
            _statusLine(),
            if (state == HState.asking || state == HState.waiting) _commandBar(),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.black26),
                  borderRadius: BorderRadius.circular(6),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: PageView16(page: page, highlight: currentAyah, onWordTap: onAyahRecognised),
              ),
            ),
            const SizedBox(height: 10),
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
          ]),
        ),
      ),
    );
  }

  Widget _header() => Row(children: [
        IconButton(
            tooltip: 'Agla safha',
            onPressed: () => changePage(1),
            icon: const Icon(Icons.chevron_left)),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Surah ${page.firstSurah}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Text('Safha ${pageIndex + 1}', style: const TextStyle(color: Colors.black54)),
          ]),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Row(children: [
            const Text('Ustaad'),
            Switch(value: teacherOn, onChanged: setTeacher),
          ]),
          Row(children: [
            const Text('Repeat'),
            IconButton(
                onPressed: () => setState(() => repeatCount = (repeatCount - 1).clamp(1, 10)),
                icon: const Icon(Icons.remove_circle_outline)),
            Text('$repeatCount'),
            IconButton(
                onPressed: () => setState(() => repeatCount = (repeatCount + 1).clamp(1, 10)),
                icon: const Icon(Icons.add_circle_outline)),
          ]),
        ]),
        IconButton(
            tooltip: 'Pichla safha',
            onPressed: () => changePage(-1),
            icon: const Icon(Icons.chevron_right)),
      ]);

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
  const PageView16({super.key, required this.page, this.highlight, required this.onWordTap});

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
    final avail = width - minGap * (l.words.length - 1);
    final size = total > avail ? baseSize * avail / total : baseSize;

    bool hl(Word w) => highlight != null && w.ayah == highlight;
    final children = <Widget>[];
    for (var i = 0; i < l.words.length; i++) {
      final w = l.words[i];
      children.add(GestureDetector(
        onTap: () => onWordTap(w.ayah),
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
