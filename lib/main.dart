import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:archive/archive.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa_onnx;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';


const _voiceModelFolder = 'vits-piper-es_MX-ald-medium';
const _voiceArchiveAsset = 'assets/tts/model.zip';

String _synthesizeBibleText(List<String> args) {
  final modelDir = args[0];
  final text = args[1];
  final outputPath = args[2];
  sherpa_onnx.initBindings();
  final tts = sherpa_onnx.OfflineTts(
    sherpa_onnx.OfflineTtsConfig(
      model: sherpa_onnx.OfflineTtsModelConfig(
        vits: sherpa_onnx.OfflineTtsVitsModelConfig(
          model: '$modelDir/es_MX-ald-medium.onnx',
          tokens: '$modelDir/tokens.txt',
          dataDir: '$modelDir/espeak-ng-data',
          noiseScale: 0.667,
          noiseScaleW: 0.8,
          lengthScale: 1.0,
        ),
        numThreads: 2,
        debug: false,
      ),
      maxNumSentences: 1,
    ),
  );
  try {
    final audio = tts.generate(text: text, sid: 0, speed: 0.94);
    if (audio.samples.isEmpty) {
      throw StateError('La voz no generó audio para este capítulo.');
    }
    final saved = sherpa_onnx.writeWave(
      filename: outputPath,
      samples: audio.samples,
      sampleRate: audio.sampleRate,
    );
    if (!saved) throw StateError('No se pudo guardar el audio generado.');
    return outputPath;
  } finally {
    tts.free();
  }
}

void main() => runApp(const BibliaLectorApp());

const _ink = Color(0xFF101820);
const _panel = Color(0xFF192630);
const _gold = Color(0xFFD8B46A);
const _muted = Color(0xFF9BAAB4);

class BibliaLectorApp extends StatefulWidget {
  const BibliaLectorApp({super.key});

  @override
  State<BibliaLectorApp> createState() => _BibliaLectorAppState();
}

class _BibliaLectorAppState extends State<BibliaLectorApp> {
  static const _fontKey = 'accessibility_font_scale';
  static const _contrastKey = 'accessibility_high_contrast';
  static const _themeKey = 'accessibility_theme_mode';

  double _fontScale = 1.0;
  bool _highContrast = false;
  ThemeMode _themeMode = ThemeMode.dark;
  bool _settingsLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _fontScale = prefs.getDouble(_fontKey)?.clamp(1.0, 2.0) ?? 1.0;
      _highContrast = prefs.getBool(_contrastKey) ?? false;
      final mode = prefs.getString(_themeKey) ?? 'dark';
      _themeMode = mode == 'light' ? ThemeMode.light : ThemeMode.dark;
      _settingsLoaded = true;
    });
  }

  Future<void> _saveFontScale(double value) async {
    setState(() => _fontScale = value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_fontKey, value);
  }

  Future<void> _saveContrast(bool value) async {
    setState(() => _highContrast = value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_contrastKey, value);
  }

  Future<void> _saveTheme(ThemeMode value) async {
    setState(() => _themeMode = value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, value == ThemeMode.light ? 'light' : 'dark');
  }

  ThemeData _buildTheme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final background = dark ? ( _highContrast ? const Color(0xFF000000) : _ink) :
        (_highContrast ? const Color(0xFFFFFFFF) : const Color(0xFFF5F7FA));
    final surface = dark ? (_highContrast ? const Color(0xFF111111) : _panel) :
        (_highContrast ? const Color(0xFFFFFFFF) : Colors.white);
    final foreground = dark ? Colors.white : const Color(0xFF17212B);
    final muted = dark ? (_highContrast ? Colors.white : _muted) : const Color(0xFF344454);
    final accent = dark ? _gold : const Color(0xFF805500);
    final scheme = (dark ? const ColorScheme.dark() : const ColorScheme.light()).copyWith(
      primary: accent,
      secondary: accent,
      surface: surface,
      onSurface: foreground,
      onPrimary: dark ? Colors.black : Colors.white,
    );
    return ThemeData(
      brightness: brightness,
      scaffoldBackgroundColor: background,
      colorScheme: scheme,
      useMaterial3: true,
      appBarTheme: AppBarTheme(backgroundColor: background, foregroundColor: foreground, elevation: 0),
      cardColor: surface,
      dividerColor: muted.withValues(alpha: .35),
      textTheme: (dark ? ThemeData.dark().textTheme : ThemeData.light().textTheme)
          .apply(bodyColor: foreground, displayColor: foreground),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        labelStyle: TextStyle(color: muted),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      ),
      sliderTheme: SliderThemeData(activeTrackColor: accent, thumbColor: accent),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Biblia Lector',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: _buildTheme(Brightness.light),
      darkTheme: _buildTheme(Brightness.dark),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(_fontScale)),
        child: child ?? const SizedBox.shrink(),
      ),
      home: LibraryScreen(
        fontScale: _fontScale,
        highContrast: _highContrast,
        themeMode: _themeMode,
        settingsLoaded: _settingsLoaded,
        onFontScaleChanged: _saveFontScale,
        onContrastChanged: _saveContrast,
        onThemeChanged: _saveTheme,
      ),
    );
  }
}

class BibleVerse {
  const BibleVerse(this.number, this.text);
  final int number;
  final String text;
}

class BibleChapter {
  const BibleChapter(this.number, this.verses);
  final int number;
  final List<BibleVerse> verses;
}

class BibleBook {
  const BibleBook(this.name, this.chapters);
  final String name;
  final List<BibleChapter> chapters;
}

class BibleJsonParser {
  static List<BibleBook> parse(Object? decoded) {
    // Formato plano del archivo NTV: Book, Chapter, Scripture y Verse.
    if (decoded is List && decoded.isNotEmpty && decoded.first is Map &&
        (decoded.first as Map).containsKey('Book') &&
        (decoded.first as Map).containsKey('Chapter') &&
        (decoded.first as Map).containsKey('Scripture') &&
        (decoded.first as Map).containsKey('Verse')) {
      final grouped = <int, Map<int, List<BibleVerse>>>{};
      for (final row in decoded) {
        if (row is! Map) continue;
        final b = int.tryParse(row['Book'].toString());
        final c = int.tryParse(row['Chapter'].toString());
        final v = int.tryParse(row['Verse'].toString());
        final t = _string(row['Scripture']);
        if (b == null || c == null || v == null || t == null) continue;
        grouped.putIfAbsent(b, () => <int, List<BibleVerse>>{})
            .putIfAbsent(c, () => <BibleVerse>[]).add(BibleVerse(v, t));
      }
      const names = <String>[
        'Génesis','Éxodo','Levítico','Números','Deuteronomio','Josué','Jueces','Rut',
        '1 Samuel','2 Samuel','1 Reyes','2 Reyes','1 Crónicas','2 Crónicas','Esdras',
        'Nehemías','Ester','Job','Salmos','Proverbios','Eclesiastés','Cantares','Isaías',
        'Jeremías','Lamentaciones','Ezequiel','Daniel','Oseas','Joel','Amós','Abdías',
        'Jonás','Miqueas','Nahúm','Habacuc','Sofonías','Hageo','Zacarías','Malaquías',
        'Mateo','Marcos','Lucas','Juan','Hechos','Romanos','1 Corintios','2 Corintios',
        'Gálatas','Efesios','Filipenses','Colosenses','1 Tesalonicenses','2 Tesalonicenses',
        '1 Timoteo','2 Timoteo','Tito','Filemón','Hebreos','Santiago','1 Pedro','2 Pedro',
        '1 Juan','2 Juan','3 Juan','Judas','Apocalipsis'
      ];
      final parsed = <BibleBook>[];
      for (final b in grouped.keys.toList()..sort()) {
        final entries = grouped[b]!.entries.toList()..sort((a, z) => a.key.compareTo(z.key));
        parsed.add(BibleBook(
          b >= 1 && b <= names.length ? names[b - 1] : 'Libro $b',
          entries.map((entry) {
            entry.value.sort((a, z) => a.number.compareTo(z.number));
            return BibleChapter(entry.key, entry.value);
          }).toList(),
        ));
      }
      if (parsed.isEmpty) throw const FormatException('El JSON no contiene versículos válidos.');
      return parsed;
    }

    Object? rawBooks = decoded;
    if (decoded is Map) {
      rawBooks = decoded['books'] ?? decoded['libros'] ?? decoded['Book'] ?? decoded;
    }

    final books = <BibleBook>[];
    if (rawBooks is List) {
      for (var i = 0; i < rawBooks.length; i++) {
        final item = rawBooks[i];
        if (item is Map) {
          final name = _string(item['name'] ?? item['nombre'] ?? item['book'] ?? item['libro']) ?? 'Libro ${i + 1}';
          final rawChapters = item['chapters'] ?? item['capitulos'] ?? item['chaptersList'];
          books.add(BibleBook(name, _parseChapters(rawChapters)));
        }
      }
    } else if (rawBooks is Map) {
      for (final entry in rawBooks.entries) {
        books.add(BibleBook(entry.key.toString(), _parseChapters(entry.value)));
      }
    }

    if (books.isEmpty) {
      throw const FormatException('No se encontraron libros. Comprueba la estructura del JSON.');
    }
    return books;
  }

  static List<BibleChapter> _parseChapters(Object? raw) {
    final chapters = <BibleChapter>[];
    if (raw is List) {
      for (var i = 0; i < raw.length; i++) {
        final item = raw[i];
        final verses = _parseVerses(item is Map
            ? (item['verses'] ?? item['versiculos'] ?? item['versesList'] ?? item['text'])
            : item);
        if (verses.isNotEmpty) chapters.add(BibleChapter(i + 1, verses));
      }
    } else if (raw is Map) {
      final entries = raw.entries.toList()
        ..sort((a, b) => (int.tryParse(a.key.toString()) ?? 0)
            .compareTo(int.tryParse(b.key.toString()) ?? 0));
      for (final entry in entries) {
        final number = int.tryParse(entry.key.toString()) ?? chapters.length + 1;
        final value = entry.value;
        final verses = _parseVerses(value is Map
            ? (value['verses'] ?? value['versiculos'] ?? value['text'])
            : value);
        if (verses.isNotEmpty) chapters.add(BibleChapter(number, verses));
      }
    }
    return chapters;
  }

  static List<BibleVerse> _parseVerses(Object? raw) {
    final verses = <BibleVerse>[];
    if (raw is List) {
      for (var i = 0; i < raw.length; i++) {
        final item = raw[i];
        final text = item is Map
            ? _string(item['text'] ?? item['texto'] ?? item['verse'] ?? item['versiculo'])
            : _string(item);
        if (text != null && text.isNotEmpty) {
          final number = item is Map
              ? int.tryParse((item['number'] ?? item['numero'] ?? item['verse']).toString()) ?? i + 1
              : i + 1;
          verses.add(BibleVerse(number, text));
        }
      }
    } else if (raw is Map) {
      for (final entry in raw.entries) {
        final text = _string(entry.value);
        if (text != null && text.isNotEmpty) {
          verses.add(BibleVerse(int.tryParse(entry.key.toString()) ?? verses.length + 1, text));
        }
      }
    } else if (raw is String && raw.trim().isNotEmpty) {
      verses.add(BibleVerse(1, raw.trim()));
    }
    return verses;
  }

  static String? _string(Object? value) {
    if (value == null) return null;
    final result = value.toString().trim();
    return result.isEmpty ? null : result;
  }
}

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({
    super.key,
    required this.fontScale,
    required this.highContrast,
    required this.themeMode,
    required this.settingsLoaded,
    required this.onFontScaleChanged,
    required this.onContrastChanged,
    required this.onThemeChanged,
  });

  final double fontScale;
  final bool highContrast;
  final ThemeMode themeMode;
  final bool settingsLoaded;
  final ValueChanged<double> onFontScaleChanged;
  final ValueChanged<bool> onContrastChanged;
  final ValueChanged<ThemeMode> onThemeChanged;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  List<BibleBook> _books = const [];
  BibleBook? _selectedBook;
  BibleChapter? _selectedChapter;
  String? _sourceName;
  bool _loading = false;
  final AudioPlayer _voicePlayer = AudioPlayer();
  bool _voiceBusy = false;
  bool _voicePlaying = false;
  String? _installedVoiceModel;
  double get _fontScale => widget.fontScale;
  bool get _highContrast => widget.highContrast;
  Color get _panelColor => Theme.of(context).colorScheme.surface;
  Color get _accentColor => Theme.of(context).colorScheme.primary;
  Color get _mutedColor => Theme.of(context).textTheme.bodySmall?.color ?? _muted;

  Future<void> _importBible() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['json'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;

    setState(() => _loading = true);
    try {
      final file = result.files.single;
      final bytes = file.bytes ?? (file.path != null ? await File(file.path!).readAsBytes() : null);
      if (bytes == null) throw const FormatException('No se pudo leer el archivo.');
      final decoded = jsonDecode(utf8.decode(bytes));
      final books = BibleJsonParser.parse(decoded);
      if (!mounted) return;
      setState(() {
        _books = books;
        _selectedBook = books.first;
        _selectedChapter = null;
        _sourceName = file.name;
      });
      _message('Biblia importada: ${books.length} libros.');
    } catch (error) {
      _message('No se pudo importar el JSON: $error');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }


  Future<String> _ensureVoiceModel() async {
    if (_installedVoiceModel != null &&
        await File('$_installedVoiceModel/es_MX-ald-medium.onnx').exists()) {
      return _installedVoiceModel!;
    }
    final support = await getApplicationSupportDirectory();
    final modelDir = Directory('${support.path}/$_voiceModelFolder');
    final modelFile = File('${modelDir.path}/es_MX-ald-medium.onnx');
    final tokensFile = File('${modelDir.path}/tokens.txt');
    final espeakDir = Directory('${modelDir.path}/espeak-ng-data');
    if (!await modelFile.exists() || !await tokensFile.exists() || !await espeakDir.exists()) {
      _message('Preparando la voz neuronal por primera vez…');
      final bytes = (await rootBundle.load(_voiceArchiveAsset)).buffer.asUint8List();
      final archive = ZipDecoder().decodeBytes(bytes);
      for (final item in archive.files) {
        if (!item.isFile) continue;
        final segments = item.name.split('/');
        if (segments.any((part) => part == '..')) {
          throw const FormatException('El paquete de voz contiene una ruta no válida.');
        }
        final output = File('${support.path}/${item.name}');
        await output.parent.create(recursive: true);
        final content = item.content;
        if (content is! List<int>) {
          throw const FormatException('No se pudo extraer un archivo del modelo de voz.');
        }
        await output.writeAsBytes(content, flush: true);
      }
    }
    if (!await modelFile.exists() || !await tokensFile.exists() || !await espeakDir.exists()) {
      throw StateError('El modelo de voz está incompleto. Reinstala la aplicación.');
    }
    _installedVoiceModel = modelDir.path;
    return modelDir.path;
  }

  Future<void> _readChapter(BibleBook book, BibleChapter chapter) async {
    if (_voiceBusy) return;
    if (_voicePlaying) {
      await _stopReading();
      return;
    }
    final text = chapter.verses.map((verse) => verse.text.trim()).where((v) => v.isNotEmpty).join(' ');
    if (text.isEmpty) {
      _message('Este capítulo no contiene texto para leer.');
      return;
    }
    setState(() {
      _voiceBusy = true;
      _voicePlaying = false;
    });
    try {
      final modelDir = await _ensureVoiceModel();
      final temp = await getTemporaryDirectory();
      final safeBook = book.name.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
      final outputPath = '${temp.path}/biblia_${safeBook}_${chapter.number}.wav';
      await Isolate.run(() => _synthesizeBibleText([modelDir, text, outputPath]));
      await _voicePlayer.setFilePath(outputPath);
      if (!mounted) return;
      setState(() {
        _voiceBusy = false;
        _voicePlaying = true;
      });
      await _voicePlayer.play();
      if (mounted) setState(() => _voicePlaying = false);
    } catch (error) {
      if (mounted) {
        setState(() {
          _voiceBusy = false;
          _voicePlaying = false;
        });
        _message('No se pudo iniciar la lectura: $error');
      }
    }
  }

  Future<void> _stopReading() async {
    await _voicePlayer.stop();
    if (mounted) setState(() => _voicePlaying = false);
  }

  Future<void> _showAccessibility() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Accesibilidad visual'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Tamaño del texto', style: TextStyle(fontWeight: FontWeight.w700)),
              Slider(
                value: _fontScale, min: 1, max: 2, divisions: 4,
                label: '${(_fontScale * 100).round()}%',
                onChanged: (value) {
                  setDialogState(() {});
                  widget.onFontScaleChanged(value);
                },
              ),
              Text('Vista previa del texto', style: const TextStyle(fontSize: 16)),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Contraste reforzado'),
                value: _highContrast,
                onChanged: (value) {
                  setDialogState(() {});
                  widget.onContrastChanged(value);
                },
              ),
              const SizedBox(height: 14),
              const Text('Apariencia', style: TextStyle(fontWeight: FontWeight.w700)),
              RadioListTile<ThemeMode>(
                contentPadding: EdgeInsets.zero,
                title: const Text('Modo claro'),
                value: ThemeMode.light,
                groupValue: widget.themeMode,
                onChanged: (value) {
                  if (value != null) widget.onThemeChanged(value);
                  setDialogState(() {});
                },
              ),
              RadioListTile<ThemeMode>(
                contentPadding: EdgeInsets.zero,
                title: const Text('Modo oscuro'),
                value: ThemeMode.dark,
                groupValue: widget.themeMode,
                onChanged: (value) {
                  if (value != null) widget.onThemeChanged(value);
                  setDialogState(() {});
                },
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cerrar')),
          ],
        ),
      ),
    );
  }

  void _message(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    _voicePlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.auto_stories_rounded, color: _accentColor),
            SizedBox(width: 10),
            Text('Biblia Lector', style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: .2)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Importar Biblia JSON',
            onPressed: _loading ? null : _importBible,
            icon: const Icon(Icons.file_upload_outlined),
          ),
          IconButton(
            tooltip: 'Accesibilidad visual',
            onPressed: _showAccessibility,
            icon: const Icon(Icons.visibility_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: !widget.settingsLoaded
            ? const Center(child: CircularProgressIndicator())
            : (_books.isEmpty ? _welcome() : _library()),
      ),
      bottomNavigationBar: const SafeArea(
        child: Padding(
          padding: EdgeInsets.only(bottom: 8, top: 4),
          child: Text('Hecha por Noriel Morales', textAlign: TextAlign.center,
            style: TextStyle(color: _mutedColor, fontSize: 11)),
        ),
      ),
    );
  }

  Widget _welcome() => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 112,
                height: 112,
                decoration: BoxDecoration(
                  color: _panelColor,
                  borderRadius: BorderRadius.circular(34),
                  border: Border.all(color: _accentColor.withValues(alpha: .35)),
                ),
                child: Icon(Icons.menu_book_rounded, size: 58, color: _accentColor),
              ),
              const SizedBox(height: 28),
              const Text('La Palabra, en voz alta',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              const Text(
                'Importa tu Biblia NTV en formato JSON y escucha sus capítulos con una voz masculina neuronal en español, incluso sin Internet.',
                textAlign: TextAlign.center,
                style: TextStyle(color: _mutedColor, height: 1.6, fontSize: 15),
              ),
              const SizedBox(height: 28),
              FilledButton.icon(
                onPressed: _loading ? null : _importBible,
                icon: _loading
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.add_rounded),
                label: Text(_loading ? 'Importando…' : 'Importar Biblia JSON'),
                style: FilledButton.styleFrom(
                  backgroundColor: _accentColor,
                  foregroundColor: Theme.of(context).colorScheme.onPrimary,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                ),
              ),
              const SizedBox(height: 16),
              const Text('Tus archivos permanecen en el dispositivo.',
                  style: TextStyle(color: _mutedColor, fontSize: 12)),
              const SizedBox(height: 24),
              Text('Hecha por Noriel Morales',
                  style: TextStyle(color: _accentColor, fontSize: 13, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      );

  Widget _library() {
    final book = _selectedBook!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [_panelColor, _panelColor.withValues(alpha: .85)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: _accentColor.withValues(alpha: .22)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('TU BIBLIA', style: TextStyle(color: _accentColor, letterSpacing: 2, fontSize: 13, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text(_sourceName ?? 'Biblia importada', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text('${_books.length} libros disponibles', style: TextStyle(color: _mutedColor)),
                const SizedBox(height: 16),
                DropdownButtonFormField<BibleBook>(
                  value: book,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Libro'),
                  items: _books.map((b) => DropdownMenuItem(value: b, child: Text(b.name))).toList(),
                  onChanged: (value) => setState(() {
                    _selectedBook = value;
                    _selectedChapter = null;
                  }),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: Text(_selectedChapter == null ? 'Capítulos' : '${book.name} · Capítulo ${_selectedChapter!.number}',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: _selectedChapter == null
              ? GridView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4, crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: 1.15,
                  ),
                  itemCount: book.chapters.length,
                  itemBuilder: (context, index) {
                    final chapter = book.chapters[index];
                    return Material(
                      color: _panelColor,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => setState(() => _selectedChapter = chapter),
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text('${chapter.number}', style: TextStyle(fontSize: 22, color: _accentColor, fontWeight: FontWeight.bold)),
                              Text('${chapter.verses.length} vers.', style: TextStyle(fontSize: 12, color: _mutedColor)),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                )
              : _verses(book, _selectedChapter!),
        ),
      ],
    );
  }

  Widget _verses(BibleBook book, BibleChapter chapter) => Column(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => setState(() => _selectedChapter = null),
              icon: const Icon(Icons.arrow_back),
              label: const Text('Volver a capítulos'),
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(22, 0, 22, 20),
              itemCount: chapter.verses.length,
              separatorBuilder: (_, __) => Divider(color: _highContrast ? Theme.of(context).colorScheme.onSurface.withValues(alpha: .65) : Theme.of(context).dividerColor, height: 24),
              itemBuilder: (context, index) {
                final verse = chapter.verses[index];
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: _accentColor.withValues(alpha: .18), shape: BoxShape.circle),
                      child: Text('${verse.number}', style: TextStyle(color: _accentColor, fontWeight: FontWeight.bold, fontSize: 14)),
                    ),
                    const SizedBox(width: 14),
                    Expanded(child: Text(verse.text, style: TextStyle(fontSize: 18, height: 1.75, color: _highContrast ? Theme.of(context).colorScheme.onSurface : null))),
                  ],
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            decoration: BoxDecoration(color: _panelColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(22))),
            child: Row(
              children: [
                Icon(Icons.graphic_eq_rounded, color: _accentColor, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Voz masculina neuronal', style: TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 3),
                      Text(_voiceBusy ? 'Preparando lectura…' : 'Español latinoamericano · Sin Internet', style: TextStyle(color: _mutedColor, fontSize: 11)),
                    ],
                  ),
                ),
                if (_voicePlaying)
                  IconButton.filledTonal(
                    tooltip: 'Detener lectura',
                    onPressed: _stopReading,
                    icon: const Icon(Icons.stop_rounded),
                  ),
                IconButton.filled(
                  tooltip: 'Leer capítulo completo',
                  onPressed: _voiceBusy ? null : () => _readChapter(book, chapter),
                  icon: _voiceBusy
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : Icon(_voicePlaying ? Icons.stop_rounded : Icons.play_arrow_rounded),
                  style: IconButton.styleFrom(backgroundColor: _accentColor, foregroundColor: Theme.of(context).colorScheme.onPrimary),
                ),
              ],
            ),
          ),
        ],
      );
}
