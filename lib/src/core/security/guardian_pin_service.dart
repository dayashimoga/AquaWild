import 'dart:convert';
import 'package:crypto/crypto.dart';

/// Security service managing salted SHA-256 Guardian PIN hashing & brute-force
/// lockout guards so sensitive profile actions remain protected offline.
class GuardianPinService {
  static const int minPinLength = 4;
  static const int maxFailedAttempts = 5;
  static const Duration lockoutDuration = Duration(seconds: 30);

  int _failedAttempts = 0;
  DateTime? _lockoutUntil;

  int get failedAttempts => _failedAttempts;
  DateTime? get lockoutUntil => _lockoutUntil;

  bool isLockedOut({DateTime? now}) {
    if (_lockoutUntil == null) return false;
    final check = now ?? DateTime.now();
    if (check.isBefore(_lockoutUntil!)) return true;
    _lockoutUntil = null;
    _failedAttempts = 0;
    return false;
  }

  /// Validates format (`4-6` numeric digits).
  static bool isValidPinFormat(String pin) {
    return RegExp(r'^[0-9]{4,6}$').hasMatch(pin.trim());
  }

  /// Generates a salted SHA-256 record (`aquawild_v1:<salt>:<digest>`).
  static String hashPin(String pin, {String? customSalt}) {
    final clean = pin.trim();
    if (!isValidPinFormat(clean)) {
      throw const FormatException('Guardian PIN must be 4 to 6 numeric digits.');
    }
    final salt = customSalt ??
        DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final digest =
        sha256.convert(utf8.encode('aquawild_pin:$salt:$clean')).toString();
    return 'aquawild_v1:$salt:$digest';
  }

  /// Constant-style comparison against stored salted SHA-256 record with retry throttle.
  bool verifyPin(String candidatePin, String storedHash, {DateTime? now}) {
    final current = now ?? DateTime.now();
    if (isLockedOut(now: current)) return false;

    final clean = candidatePin.trim();
    if (!isValidPinFormat(clean)) {
      _registerFailure(current);
      return false;
    }

    final parts = storedHash.split(':');
    if (parts.length != 3 || parts[0] != 'aquawild_v1') {
      _registerFailure(current);
      return false;
    }

    final expected = hashPin(clean, customSalt: parts[1]);
    if (expected == storedHash) {
      _failedAttempts = 0;
      _lockoutUntil = null;
      return true;
    }

    _registerFailure(current);
    return false;
  }

  void _registerFailure(DateTime now) {
    _failedAttempts++;
    if (_failedAttempts >= maxFailedAttempts) {
      _lockoutUntil = now.add(lockoutDuration);
    }
  }

  void resetLockout() {
    _failedAttempts = 0;
    _lockoutUntil = null;
  }
}
