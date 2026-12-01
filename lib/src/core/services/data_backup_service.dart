import 'dart:convert';
import 'package:crypto/crypto.dart';
import '../security/security_sanitization_service.dart';
import '../../domain/models/beverage_type.dart';
import '../../domain/models/hydration_entry.dart';

/// Clean privacy-first data backup and export engine.
/// Generates lossless JSON archives and RFC 4180 CSV spreadsheets
/// with cryptographic SHA-256 tamper-detection checksums.
class DataBackupService {
  const DataBackupService._();

  static const String _csvChecksumPrefix = '# SHA-256: ';

  /// Computes deterministic SHA-256 digest over canonical backup content fields.
  static String computeCanonicalJsonChecksum(Map<String, dynamic> payload) {
    final canonical = <String, dynamic>{
      'app': payload['app'],
      'version': payload['version'],
      'profile': payload['profile'],
      'streaks': payload['streaks'],
      'unlocked_badge_ids': payload['unlocked_badge_ids'],
      'entries': payload['entries'],
    };
    final bytes = utf8.encode(jsonEncode(canonical));
    return sha256.convert(bytes).toString();
  }

  /// Exports full hydration, streak, XP, and achievement telemetry to JSON with SHA-256 checksum.
  static String exportToJson({
    required List<HydrationEntry> entries,
    required double dailyGoalMl,
    required int userXp,
    required String activeAnimalId,
    required String activeBiomeId,
    required int streakDays,
    required int longestStreakDays,
    required int streakFreezes,
    required List<String> unlockedBadgeIds,
  }) {
    final Map<String, dynamic> payload = {
      'app': 'AquaWild',
      'version': '1.2.0',
      'exported_at': DateTime.now().toUtc().toIso8601String(),
      'profile': {
        'daily_goal_ml': dailyGoalMl,
        'user_xp': userXp,
        'active_animal_id': activeAnimalId,
        'active_biome_id': activeBiomeId,
      },
      'streaks': {
        'current_streak_days': streakDays,
        'longest_streak_days': longestStreakDays,
        'streak_freezes': streakFreezes,
      },
      'unlocked_badge_ids': unlockedBadgeIds,
      'entries': entries.map((e) {
        return {
          'id': e.id,
          'timestamp': e.timestamp.toIso8601String(),
          'beverage_id': e.beverage.id,
          'beverage_name': e.beverage.name,
          'volume_ml': e.volumeMl,
          'net_hydration_ml': e.volumeMl * e.beverage.hydrationIndex,
          'caffeine_mg': e.beverage.caffeineMgPer100ml * (e.volumeMl / 100),
          'electrolytes_mg':
              e.beverage.electrolytesMgPer100ml * (e.volumeMl / 100),
        };
      }).toList(),
    };

    payload['checksum_algorithm'] = 'SHA-256';
    payload['sha256_checksum'] = computeCanonicalJsonChecksum(payload);

    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Exports hydration log history to spreadsheet-compatible RFC 4180 CSV with trailing SHA-256 integrity tag.
  static String exportToCsv(List<HydrationEntry> entries) {
    final StringBuffer body = StringBuffer();
    // CSV Header row
    body.writeln(
      'Entry ID,Timestamp (ISO),Date,Time,Beverage ID,Beverage Name,Volume (ml),Hydration Index,Net Hydration (ml),Caffeine (mg),Electrolytes (mg)',
    );

    for (final e in entries) {
      final dateStr =
          '${e.timestamp.year.toString().padLeft(4, '0')}-${e.timestamp.month.toString().padLeft(2, '0')}-${e.timestamp.day.toString().padLeft(2, '0')}';
      final timeStr =
          '${e.timestamp.hour.toString().padLeft(2, '0')}:${e.timestamp.minute.toString().padLeft(2, '0')}';
      final netMl = (e.volumeMl * e.beverage.hydrationIndex).toStringAsFixed(1);
      final caffeine = (e.beverage.caffeineMgPer100ml * (e.volumeMl / 100))
          .toStringAsFixed(1);
      final electrolytes =
          (e.beverage.electrolytesMgPer100ml * (e.volumeMl / 100))
              .toStringAsFixed(1);

      // Quote string fields that may contain spaces or commas
      body.writeln(
        '"${e.id}","${e.timestamp.toIso8601String()}","$dateStr","$timeStr","${e.beverage.id}","${e.beverage.name}",${e.volumeMl},${e.beverage.hydrationIndex},$netMl,$caffeine,$electrolytes',
      );
    }

    final bodyStr = body.toString();
    final digest = sha256.convert(utf8.encode(bodyStr)).toString();
    return '$bodyStr$_csvChecksumPrefix$digest\n';
  }

  /// Verifies the trailing SHA-256 integrity comment on an AquaWild CSV export.
  static bool verifyCsvChecksum(String csvContent) {
    final normalized = csvContent.replaceAll('\r\n', '\n');
    final idx = normalized.lastIndexOf(_csvChecksumPrefix);
    if (idx < 0) return false;

    final bodyPortion = normalized.substring(0, idx);
    final trailingLine = normalized
        .substring(idx + _csvChecksumPrefix.length)
        .split('\n')
        .first
        .trim();
    if (trailingLine.isEmpty) return false;

    final expected = sha256.convert(utf8.encode(bodyPortion)).toString();
    return expected == trailingLine;
  }

  /// Parses and validates a JSON backup snapshot with OWASP MASVS payload & SHA-256 checksum verification.
  static Map<String, dynamic>? validateAndParseBackup(String rawJson) {
    try {
      if (!SecuritySanitizationService.validateBackupPayload(rawJson)) {
        return null;
      }
      final decoded = jsonDecode(rawJson);
      if (decoded is! Map<String, dynamic>) return null;

      // Verify cryptographic SHA-256 checksum whenever present (rejects tampered archives).
      final declaredChecksum = decoded['sha256_checksum'];
      if (declaredChecksum != null) {
        if (declaredChecksum is! String ||
            computeCanonicalJsonChecksum(decoded) != declaredChecksum) {
          return null;
        }
      }

      return decoded;
    } catch (_) {
      return null;
    }
  }

  /// Reconstructs a list of `HydrationEntry` instances from validated backup payload
  static List<HydrationEntry> parseEntriesFromBackup(
    Map<String, dynamic> backupData,
  ) {
    final rawEntries = backupData['entries'] as List<dynamic>? ?? [];
    final List<HydrationEntry> result = [];

    for (final item in rawEntries) {
      if (item is Map<String, dynamic>) {
        final id = SecuritySanitizationService.sanitizeText(
          item['id']?.toString(),
          maxLength: 64,
          fallback: DateTime.now().millisecondsSinceEpoch.toString(),
        );
        final timestampStr = item['timestamp']?.toString();
        final timestamp = timestampStr != null
            ? DateTime.tryParse(timestampStr) ?? DateTime.now()
            : DateTime.now();
        final bevId = SecuritySanitizationService.sanitizeText(
          item['beverage_id']?.toString(),
          maxLength: 64,
          fallback: 'pure_water',
        );
        final volume = SecuritySanitizationService.sanitizeVolume(
          item['volume_ml'],
          min: 1.0,
          max: 10000.0,
          fallback: 250.0,
        );
        final beverage = BeverageType.findById(bevId);

        result.add(
          HydrationEntry.create(
            id: id,
            beverage: beverage,
            volumeMl: volume,
            timestamp: timestamp,
          ),
        );
      }
    }

    return result;
  }
}
