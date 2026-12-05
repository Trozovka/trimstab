import 'dart:convert';
import 'dart:io';

import 'package:core/core.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'ui/theme/tokens.dart';

/// The look. System = Day when the device is light, Dusk when it is dark.
enum ThemeChoice { system, day, dusk, night }

/// Keeps the ship files on the device (one JSON file per ship) and the
/// currently selected ship. Free version: one ship; Pro: unlimited.
class ShipStore extends ChangeNotifier {
  final List<Ship> ships = [];
  int current = -1;

  /// null = not chosen yet: Day on phones, Dusk on Windows.
  ThemeChoice? themeChoice;
  late Directory _dir;
  File? _settings;

  /// App-side notes per ship name: when each tool was last run and the last
  /// survey's condition. Kept in settings.json, never in the ship file.
  final Map<String, Map<String, dynamic>> activity = {};

  /// Small app preferences (walking order, port/stbd limit...). settings.json.
  final Map<String, dynamic> prefs = {};
  Directory? _base;

  Ship? get ship =>
      current >= 0 && current < ships.length ? ships[current] : null;

  Future<void> load() async {
    final base = await getApplicationSupportDirectory();
    _base = base;
    _dir = Directory('${base.path}${Platform.pathSeparator}ships');
    await _dir.create(recursive: true);
    _settings = File('${base.path}${Platform.pathSeparator}settings.json');
    try {
      final m =
          jsonDecode(await _settings!.readAsString()) as Map<String, dynamic>;
      themeChoice = ThemeChoice.values.asNameMap()[m['theme']];
      final pr = m['prefs'];
      if (pr is Map<String, dynamic>) prefs.addAll(pr);
      final a = m['activity'];
      if (a is Map<String, dynamic>) {
        activity.addAll(
          a.map((k, v) => MapEntry(k, Map<String, dynamic>.from(v as Map))),
        );
      }
    } catch (_) {
      // no settings yet, or a damaged file: defaults
    }
    final files =
        _dir
            .listSync()
            .whereType<File>()
            .where((f) => f.path.endsWith('.json'))
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path));
    for (final f in files) {
      try {
        ships.add(Ship.fromFileText(await f.readAsString()));
      } catch (_) {
        // a damaged file is skipped, never crashes the app
      }
    }
    if (ships.isNotEmpty) {
      final i = ships.indexWhere((s) => s.name == prefs['currentShip']);
      current = i >= 0 ? i : 0;
    }
    notifyListeners();
  }

  /// The filled example ship that comes with TrimStab (demo figures).
  static const sampleName = 'SAMPLE BULK CARRIER';
  bool get hasSample => ships.any((s) => s.name == sampleName);

  /// The user's own ships (the sample does not count for the free limit).
  int get ownShips => ships.where((s) => s.name != sampleName).length;

  /// One click on a saved ship makes it the working ship.
  Future<void> select(int i) async {
    if (i < 0 || i >= ships.length || i == current) return;
    current = i;
    notifyListeners();
    await setPref('currentShip', ships[i].name);
  }

  /// Adds the sample ship (or goes to it when it is already there).
  Future<void> addSample({String? text}) async {
    final i = ships.indexWhere((s) => s.name == sampleName);
    if (i >= 0) return select(i);
    final ship = Ship.fromFileText(text ?? await rootBundle.loadString('assets/sample/sample_ship.json'));
    await save(ship);
  }

  /// Removes a ship and its file. Survey records stay in the records folder.
  Future<void> remove(Ship s) async {
    final i = ships.indexOf(s);
    if (i < 0) return;
    final f = File(_fileName(s));
    if (await f.exists()) await f.delete();
    ships.removeAt(i);
    activity.remove(s.name);
    current = ships.isEmpty ? -1 : (current >= ships.length ? ships.length - 1 : (i < current ? current - 1 : current));
    notifyListeners();
    await setPref('currentShip', ship?.name);
  }

  String _fileName(Ship s) =>
      '${_dir.path}${Platform.pathSeparator}${s.name.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_')}.json';

  Future<void> save(Ship s, {Ship? replacing}) async {
    if (replacing != null) {
      final i = ships.indexOf(replacing);
      if (i >= 0) {
        if (replacing.name != s.name) {
          final a = activity.remove(replacing.name);
          if (a != null) activity[s.name] = a;
          final old = File(_fileName(replacing));
          if (await old.exists()) await old.delete();
        }
        ships[i] = s;
        current = i;
      }
    } else {
      ships.add(s);
      current = ships.length - 1;
    }
    await File(_fileName(s)).writeAsString(s.toFileText());
    prefs['currentShip'] = s.name;
    await _writeSettings();
    notifyListeners();
  }

  Future<void> setTheme(ThemeChoice choice) async {
    themeChoice = choice;
    notifyListeners();
    await _writeSettings();
  }

  Future<void> _writeSettings() async {
    try {
      await _settings?.writeAsString(
        jsonEncode({
          'theme': themeChoice?.name,
          'activity': activity,
          'prefs': prefs,
        }),
      );
    } catch (_) {
      // settings are a convenience; never crash over them
    }
  }

  Future<void> setPref(String key, Object? value) async {
    prefs[key] = value;
    notifyListeners();
    await _writeSettings();
  }

  String _safe(String n) => n.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_');

  File? _surveyDraftFile() {
    final b = _base, s = ship;
    if (b == null || s == null) return null;
    return File(
      '${b.path}${Platform.pathSeparator}survey_in_progress_${_safe(s.name)}.json',
    );
  }

  /// Survey entries in progress (autosaved after every field). Never in the ship file.
  Future<Map<String, dynamic>?> loadSurveyDraft() async {
    try {
      final f = _surveyDraftFile();
      if (f == null || !await f.exists()) return null;
      return jsonDecode(await f.readAsString()) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveSurveyDraft(Map<String, dynamic> data) async {
    try {
      final f = _surveyDraftFile();
      if (f == null) return;
      final tmp = File(
        '${f.path}.tmp',
      ); // write then rename: a crash never leaves half a file
      await tmp.writeAsString(jsonEncode(data), flush: true);
      await tmp.rename(f.path);
    } catch (_) {}
  }

  /// Constant from the last initial draft survey (for Stability).
  double? get lastConstant => (activity[ship?.name]?['constant'] as num?)?.toDouble();

  /// Last drafts at the perpendiculars from a draft survey (for Trimming).
  ({double fwd, double aft, double density, DateTime? at})? get lastPerpDrafts {
    final m = activity[ship?.name];
    final f = (m?['fwdPerp'] as num?)?.toDouble(), a = (m?['aftPerp'] as num?)?.toDouble();
    if (f == null || a == null) return null;
    return (fwd: f, aft: a, density: (m?['density'] as num?)?.toDouble() ?? 1.025, at: lastRun(Tool.draftSurvey));
  }

  File? _toolDraftFile(String tool) {
    final b = _base, s = ship;
    if (b == null || s == null) return null;
    return File('${b.path}${Platform.pathSeparator}${tool}_in_progress_${_safe(s.name)}.json');
  }

  /// Entries of any tool, autosaved (never in the ship file).
  Future<Map<String, dynamic>?> loadToolDraft(String tool) async {
    try {
      final f = _toolDraftFile(tool);
      if (f == null || !await f.exists()) return null;
      return jsonDecode(await f.readAsString()) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveToolDraft(String tool, Map<String, dynamic> data) async {
    try {
      final f = _toolDraftFile(tool);
      if (f == null) return;
      final tmp = File('${f.path}.tmp');
      await tmp.writeAsString(jsonEncode(data), flush: true);
      await tmp.rename(f.path);
    } catch (_) {}
  }

  /// A finished survey kept as a record (inputs + results), one file each.
  Future<String?> saveSurveyRecord(Map<String, dynamic> record) async {
    final b = _base, s = ship;
    if (b == null || s == null) return null;
    final dir = Directory('${b.path}${Platform.pathSeparator}surveys');
    await dir.create(recursive: true);
    final stamp = DateTime.now().toIso8601String().replaceAll(
      RegExp(r'[:.]'),
      '-',
    );
    final f = File(
      '${dir.path}${Platform.pathSeparator}${_safe(s.name)}_$stamp.json',
    );
    await f.writeAsString(const JsonEncoder.withIndent('  ').convert(record));
    return f.path;
  }

  DateTime? lastRun(Tool tool) {
    final v = activity[ship?.name]?['run_${tool.name}'];
    return v is String ? DateTime.tryParse(v) : null;
  }

  /// Plain-words condition from the last draft survey, e.g.
  /// "Displacement 28,546.8 mt, quarter mean 5.95956 m".
  String? get lastCondition => activity[ship?.name]?['condition'] as String?;

  Future<void> recordRun(Tool tool, {String? condition, DateTime? at, Map<String, Object?>? extra}) async {
    final s = ship;
    if (s == null) return;
    final m = activity.putIfAbsent(s.name, () => {});
    m['run_${tool.name}'] = (at ?? DateTime.now()).toIso8601String();
    if (condition != null) m['condition'] = condition;
    if (extra != null) m.addAll(extra);
    notifyListeners();
    await _writeSettings();
  }

  /// Palette for a given device brightness (used when the choice is System).
  LbPalette paletteFor(Brightness device, LbPalette fallback) =>
      switch (themeChoice) {
        null => fallback,
        ThemeChoice.day => LbPalette.day,
        ThemeChoice.dusk => LbPalette.dusk,
        ThemeChoice.night => LbPalette.night,
        ThemeChoice.system =>
          device == Brightness.dark ? LbPalette.dusk : LbPalette.day,
      };
}
