import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show AssetManifest, rootBundle;
import 'package:path/path.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import 'models.dart';

// ============================================================
// OfflineQBDB — SQLite storage (original schema, unchanged)
// ============================================================

class OfflineQBDB {
  static final OfflineQBDB instance = OfflineQBDB._internal();
  OfflineQBDB._internal();

  static Database? _db;

  Future<Database> get db async {
    _db ??= await _initDB();
    return _db!;
  }

  Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    return openDatabase(
      join(dbPath, 'offline_qb.db'),
      version: 2,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE offline_questions (
            local_id INTEGER PRIMARY KEY AUTOINCREMENT,
            id INTEGER NOT NULL,
            institute TEXT NOT NULL,
            subject TEXT NOT NULL,
            paper TEXT NOT NULL,
            chapter TEXT NOT NULL,
            topic TEXT NOT NULL,
            suggestion TEXT,
            question TEXT NOT NULL,
            explanation TEXT,
            ai_explain TEXT,
            repeated TEXT,
            session TEXT NOT NULL,
            shift TEXT,
            options_json TEXT NOT NULL,
            created_at TEXT
          )
        ''');
        await db.execute('''
          CREATE INDEX idx_qb_filter ON offline_questions
          (institute, subject, paper, chapter, topic, session)
        ''');
        await db.execute('''
          CREATE INDEX idx_offline_questions_shift
          ON offline_questions (shift)
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
              'ALTER TABLE offline_questions ADD COLUMN shift TEXT');
          await db.execute(
              'CREATE INDEX IF NOT EXISTS idx_offline_questions_shift '
              'ON offline_questions(shift)');
        }
      },
    );
  }

  Future<bool> isInstituteDownloaded(String institute) async {
    final database = await db;
    final count = Sqflite.firstIntValue(
      await database.rawQuery(
        'SELECT COUNT(*) FROM offline_questions WHERE institute = ?',
        [institute],
      ),
    );
    return (count ?? 0) > 0;
  }

  Future<bool> hasAnyData() async {
    final database = await db;
    final count = Sqflite.firstIntValue(
      await database.rawQuery('SELECT COUNT(*) FROM offline_questions'),
    );
    return (count ?? 0) > 0;
  }

  /// All institute names present in DB, sorted alphabetically.
  Future<List<String>> getDistinctInstitutes() async {
    final database = await db;
    final rows = await database.rawQuery(
      'SELECT DISTINCT institute FROM offline_questions '
      'ORDER BY institute ASC',
    );
    return rows.map((r) => r['institute'] as String).toList();
  }

  Future<int> getQuestionCount(String institute) async {
    final database = await db;
    final count = Sqflite.firstIntValue(
      await database.rawQuery(
        'SELECT COUNT(*) FROM offline_questions WHERE institute = ?',
        [institute],
      ),
    );
    return count ?? 0;
  }

  Future<void> saveInstituteQuestions(
      String institute, List<Map<String, dynamic>> questions) async {
    final database = await db;
    final batch = database.batch();
    batch.delete('offline_questions',
        where: 'institute = ?', whereArgs: [institute]);
    for (final q in questions) {
      batch.insert('offline_questions', q);
    }
    await batch.commit(noResult: true);
  }

  Future<List<QbQuestion>> queryQuestions({
    required String institute,
    Map<String, String>? filters,
    String? ordering,
  }) async {
    final database = await db;
    String sql = 'SELECT * FROM offline_questions WHERE institute = ?';
    final List<dynamic> args = [institute];

    if (filters != null) {
      if (filters['subject']?.isNotEmpty == true) {
        sql += ' AND subject = ?';
        args.add(filters['subject']);
      }
      if (filters['paper']?.isNotEmpty == true) {
        sql += ' AND paper = ?';
        args.add(filters['paper']);
      }
      if (filters['chapter']?.isNotEmpty == true) {
        sql += ' AND chapter = ?';
        args.add(filters['chapter']);
      }
      if (filters['topic']?.isNotEmpty == true) {
        sql += ' AND topic = ?';
        args.add(filters['topic']);
      }
      if (filters['session']?.isNotEmpty == true) {
        sql += ' AND session = ?';
        args.add(filters['session']);
      }
      if (filters['shift']?.isNotEmpty == true) {
        sql += ' AND shift = ?';
        args.add(filters['shift']);
      }
    }

    switch (ordering) {
      case 'chapter':
        sql += ' ORDER BY chapter ASC, id ASC';
        break;
      case 'topic':
        sql += ' ORDER BY topic ASC, id ASC';
        break;
      case 'subject':
        sql += ' ORDER BY subject ASC, id ASC';
        break;
      default:
        sql += ' ORDER BY id ASC';
    }

    final List<Map<String, dynamic>> maps = await database.rawQuery(sql, args);
    final List<QbQuestion> questions = [];

    for (final map in maps) {
      final optionsJson = map['options_json'] as String? ?? '[]';
      final dynamic decoded = json.decode(optionsJson);
      final List<dynamic> optList = decoded is List ? decoded : [];

      final options = optList.map((o) {
        final om = Map<String, dynamic>.from(o as Map);
        return QbOption(
          id: (om['id'] as num?)?.toInt() ?? 0,
          questionId: (map['id'] as num).toInt(),
          optionsText: om['options_text'] as String? ?? '',
          isCorrect: om['is_correct'] as bool? ?? false,
        );
      }).toList();

      questions.add(QbQuestion(
        id: (map['id'] as num).toInt(),
        institute: map['institute'] as String? ?? '',
        subject: map['subject'] as String? ?? '',
        paper: map['paper'] as String? ?? '',
        chapter: map['chapter'] as String? ?? '',
        topic: map['topic'] as String? ?? '',
        suggestion: map['suggestion'] as String?,
        question: map['question'] as String? ?? '',
        explanation: map['explanation'] as String?,
        aiExplain: map['ai_explain'] as String?,
        repeated: map['repeated'] as String?,
        session: map['session'] as String? ?? '',
        shift: map['shift'] as String?,
        options: options,
      ));
    }

    return questions;
  }

  Future<void> deleteInstitute(String institute) async {
    final database = await db;
    await database.delete('offline_questions',
        where: 'institute = ?', whereArgs: [institute]);
  }

  Future<List<String>> getDistinctShifts(
      String institute, String session) async {
    final database = await db;
    final rows = await database.rawQuery(
      "SELECT DISTINCT shift FROM offline_questions "
      "WHERE institute = ? AND session = ? "
      "AND shift IS NOT NULL AND shift != '' "
      "ORDER BY shift",
      [institute, session],
    );
    return rows.map((r) => r['shift'] as String).toList();
  }
}

// ============================================================
// QbSeeder — Multi-file asset seeding
// ------------------------------------------------------------
// Scans `assets/questionbank/*.json.gz`.
// Institute name = filename without `.json.gz`
// (e.g. RU.json.gz → institute "RU").
//
// Per-file fingerprint (length + FNV-1a hash) detects content
// changes. Only changed or missing institutes are re-seeded.
//
// Optional `assets/questionbank/books.json` provides display
// metadata (pretty names, categories, priority).
// ============================================================

class QbSeeder {
  static const _fingerprintsKey = 'qb_seed_fingerprints';
  static const _booksMetadataKey = 'qb_books_metadata';
  static const _assetFolder = 'assets/questionbank/';
  static const _booksMetadataAsset = 'assets/questionbank/books.json';

  static Future<void> seedIfNeeded() async {
    try {
      // 1. Discover *.json.gz files from AssetManifest
      List<String> files;
      try {
        final manifest =
            await AssetManifest.loadFromAssetBundle(rootBundle);
        files = manifest
            .listAssets()
            .where((p) =>
                p.startsWith(_assetFolder) && p.endsWith('.json.gz'))
            .toList()
          ..sort();
      } catch (e) {
        debugPrint('QbSeeder: AssetManifest load failed → $e');
        return;
      }

      // 2. Load optional books.json metadata
      await _loadBooksMetadata(files.isNotEmpty);

      if (files.isEmpty) {
        debugPrint('QbSeeder: no *.json.gz files in $_assetFolder '
            '— nothing to seed.');
        return;
      }

      debugPrint('QbSeeder: found ${files.length} file(s): '
          '${files.map((f) => f.split('/').last).join(', ')}');

      // 3. Seed each file
      final prefs = await SharedPreferences.getInstance();
      final storedFingerprints = _loadFingerprints(prefs);
      final updatedFingerprints =
          Map<String, String>.from(storedFingerprints);
      bool anySeeded = false;

      for (final path in files) {
        final institute = _instituteFromPath(path);
        if (institute.isEmpty) continue;

        try {
          final byteData = await rootBundle.load(path);
          final compressed = byteData.buffer.asUint8List(
            byteData.offsetInBytes,
            byteData.lengthInBytes,
          );

          // Compute fingerprint in isolate (fast)
          final fingerprint =
              await compute(_fingerprintSync, compressed);

          final stored = storedFingerprints[institute];
          final hasData = await OfflineQBDB.instance
              .isInstituteDownloaded(institute);

          if (hasData && stored == fingerprint) {
            debugPrint('QbSeeder: $institute — up to date, skip');
            continue;
          }

          debugPrint(
              'QbSeeder: $institute — seeding '
              '(hasData=$hasData, fingerprintChanged=${stored != fingerprint})');

          // Parse in isolate
          final questions = await compute(_processFileSync, {
            'bytes': compressed,
            'institute': institute,
          });

          await OfflineQBDB.instance
              .saveInstituteQuestions(institute, questions);

          updatedFingerprints[institute] = fingerprint;
          anySeeded = true;
          debugPrint(
              'QbSeeder: $institute — seeded ${questions.length} questions');
        } catch (e, st) {
          debugPrint('QbSeeder: $institute failed → $e\n$st');
          // Continue with remaining files
        }
      }

      if (anySeeded) {
        await _saveFingerprints(prefs, updatedFingerprints);
      }

      debugPrint('QbSeeder: done.');
    } catch (e, st) {
      debugPrint('QbSeeder failed → $e\n$st');
    }
  }

  /// 'assets/questionbank/RU.json.gz' → 'RU'
  static String _instituteFromPath(String path) {
    final name = path.split('/').last;
    if (!name.endsWith('.json.gz')) return '';
    return name.substring(0, name.length - '.json.gz'.length).trim();
  }

  static Map<String, String> _loadFingerprints(SharedPreferences prefs) {
    final raw = prefs.getString(_fingerprintsKey);
    if (raw == null) return {};
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return map.map((k, v) => MapEntry(k, v.toString()));
    } catch (_) {
      return {};
    }
  }

  static Future<void> _saveFingerprints(
      SharedPreferences prefs, Map<String, String> fps) async {
    await prefs.setString(_fingerprintsKey, jsonEncode(fps));
  }

  static Future<void> _loadBooksMetadata(bool manifestAvailable) async {
    if (!manifestAvailable) return;
    try {
      final manifest =
          await AssetManifest.loadFromAssetBundle(rootBundle);
      final prefs = await SharedPreferences.getInstance();

      if (!manifest.listAssets().contains(_booksMetadataAsset)) {
        // File not in bundle — clear stale metadata
        await prefs.remove(_booksMetadataKey);
        return;
      }

      final jsonStr =
          await rootBundle.loadString(_booksMetadataAsset);
      await prefs.setString(_booksMetadataKey, jsonStr);
    } catch (_) {
      // Optional file — safe to ignore
    }
  }

  /// Returns { 'RU': { qb_name, description, category, image_url, priority } }
  static Future<Map<String, Map<String, dynamic>>>
      getBooksMetadata() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_booksMetadataKey);
      if (raw == null) return {};
      final dynamic decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      final result = <String, Map<String, dynamic>>{};
      decoded.forEach((key, value) {
        if (key is String && value is Map) {
          result[key] = Map<String, dynamic>.from(value);
        }
      });
      return result;
    } catch (_) {
      return {};
    }
  }
}

// ============================================================
// Isolate worker functions (top-level — no closures)
// ============================================================

/// FNV-1a 32-bit hash over compressed bytes.
/// Returns "{byteLength}_{hexHash}" — stable for identical input.
String _fingerprintSync(List<int> bytes) {
  int hash = 0x811c9dc5;
  for (final b in bytes) {
    hash ^= b & 0xff;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  return '${bytes.length}_${hash.toRadixString(16)}';
}

/// Decompress + parse + normalize one .json.gz file.
///
/// Input: { 'bytes': List<int>, 'institute': String }
///
/// - Overrides `institute` with filename-derived value.
/// - Converts `options` list → `options_json` string.
/// - Fills missing NOT NULL columns with '' defaults.
/// - Drops rows without an `id`.
List<Map<String, dynamic>> _processFileSync(Map<String, dynamic> payload) {
  final dynamic rawBytes = payload['bytes'];
  if (rawBytes is! List<int>) {
    throw ArgumentError(
        'payload["bytes"] must be List<int>, got ${rawBytes.runtimeType}');
  }
  final List<int> bytes = rawBytes;
  final institute = payload['institute'] as String;

  final decompressed = gzip.decode(bytes);
  final jsonStr = utf8.decode(decompressed);
  final dynamic decoded = json.decode(jsonStr);

  if (decoded is! List) {
    throw const FormatException(
        'json.gz root must be a JSON array');
  }

  final out = <Map<String, dynamic>>[];
  int skipped = 0;

  for (final item in decoded) {
    if (item is! Map) {
      skipped++;
      continue;
    }
    final map = Map<String, dynamic>.from(item);

    if (map['id'] == null) {
      skipped++;
      continue;
    }

    // Filename is the source of truth for institute
    map['institute'] = institute;

    // options → options_json
    final options = map['options'];
    map['options_json'] =
        options is List ? jsonEncode(options) : '[]';
    map.remove('options');

    // Defensive defaults for NOT NULL columns
    map['subject'] = (map['subject'] as String?) ?? '';
    map['paper'] = (map['paper'] as String?) ?? '';
    map['chapter'] = (map['chapter'] as String?) ?? '';
    map['topic'] = (map['topic'] as String?) ?? '';
    map['question'] = (map['question'] as String?) ?? '';
    map['session'] = (map['session'] as String?) ?? '';

    out.add(map);
  }

  if (skipped > 0) {
    // Debug — skipped rows are counted but seeding continues
    // ignore: avoid_print
    print('QbSeeder[$institute]: skipped $skipped malformed row(s)');
  }

  return out;
}