import 'dart:convert';

const recoveryHouseRecordId = 'recovery_house';
const recoveryHouseRecordVersion = 1;

enum RecoveryTrainingSuggestion { maintainPlan, considerDeload }

class RecoveryCheckIn {
  RecoveryCheckIn({
    required DateTime date,
    required this.sleepHours,
    required this.stress,
    required this.fatigue,
    required this.breathingComplete,
    required this.hydrationComplete,
  }) : date = DateTime(date.year, date.month, date.day) {
    if (sleepHours < 0 || sleepHours > 24) {
      throw RangeError.range(sleepHours, 0, 24, 'sleepHours');
    }
    if (stress < 1 || stress > 5) {
      throw RangeError.range(stress, 1, 5, 'stress');
    }
    if (fatigue < 1 || fatigue > 5) {
      throw RangeError.range(fatigue, 1, 5, 'fatigue');
    }
  }

  final DateTime date;
  final int sleepHours;
  final int stress;
  final int fatigue;
  final bool breathingComplete;
  final bool hydrationComplete;

  String get dayKey => _dayKey(date);

  RecoveryTrainingSuggestion get trainingSuggestion {
    if (fatigue >= 4 || (stress >= 4 && sleepHours <= 6)) {
      return RecoveryTrainingSuggestion.considerDeload;
    }
    return RecoveryTrainingSuggestion.maintainPlan;
  }

  Map<String, Object> toJson() => {
    'date': dayKey,
    'sleepHours': sleepHours,
    'stress': stress,
    'fatigue': fatigue,
    'breathingComplete': breathingComplete,
    'hydrationComplete': hydrationComplete,
  };
}

class RecoveryHouseProgress {
  RecoveryHouseProgress({Iterable<RecoveryCheckIn> checkIns = const []})
    : checkIns = _boundedCheckIns(checkIns);

  static const maxCheckIns = 365;
  final List<RecoveryCheckIn> checkIns;

  RecoveryCheckIn? checkInFor(DateTime date) {
    final key = _dayKey(date);
    for (final checkIn in checkIns.reversed) {
      if (checkIn.dayKey == key) return checkIn;
    }
    return null;
  }

  RecoveryHouseProgress withCheckIn(RecoveryCheckIn checkIn) =>
      RecoveryHouseProgress(
        checkIns: [
          ...checkIns.where((entry) => entry.dayKey != checkIn.dayKey),
          checkIn,
        ],
      );

  int currentStreak(DateTime today) {
    if (checkIns.isEmpty) return 0;
    final recordedDays = checkIns.map((entry) => entry.dayKey).toSet();
    var cursor = DateTime.utc(today.year, today.month, today.day);
    if (!recordedDays.contains(_dayKey(cursor))) {
      cursor = cursor.subtract(const Duration(days: 1));
    }
    var streak = 0;
    while (recordedDays.contains(_dayKey(cursor))) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  String toJson() => jsonEncode({
    'version': recoveryHouseRecordVersion,
    'checkIns': checkIns.map((entry) => entry.toJson()).toList(),
  });

  factory RecoveryHouseProgress.fromJson(String json) {
    final decoded = jsonDecode(json);
    if (decoded is! Map<String, dynamic> ||
        decoded['version'] != recoveryHouseRecordVersion ||
        decoded['checkIns'] is! List) {
      throw const FormatException('Unsupported recovery house record');
    }

    final checkIns = <RecoveryCheckIn>[];
    for (final raw in decoded['checkIns'] as List) {
      if (raw is! Map<String, dynamic>) {
        throw const FormatException('Invalid recovery check-in');
      }
      final date = _parseDay(_requiredString(raw['date'], 'date'));
      final sleepHours = _requiredInt(raw['sleepHours'], 'sleepHours');
      final stress = _requiredInt(raw['stress'], 'stress');
      final fatigue = _requiredInt(raw['fatigue'], 'fatigue');
      final breathing = _requiredBool(raw['breathingComplete']);
      final hydration = _requiredBool(raw['hydrationComplete']);
      if (sleepHours < 0 ||
          sleepHours > 24 ||
          stress < 1 ||
          stress > 5 ||
          fatigue < 1 ||
          fatigue > 5) {
        throw const FormatException('Invalid recovery check-in values');
      }
      checkIns.add(
        RecoveryCheckIn(
          date: date,
          sleepHours: sleepHours,
          stress: stress,
          fatigue: fatigue,
          breathingComplete: breathing,
          hydrationComplete: hydration,
        ),
      );
    }
    if (checkIns.length > maxCheckIns) {
      throw const FormatException('Recovery check-in history is too large');
    }
    return RecoveryHouseProgress(checkIns: checkIns);
  }
}

List<RecoveryCheckIn> _boundedCheckIns(Iterable<RecoveryCheckIn> entries) {
  final sorted = entries.toList()..sort((a, b) => a.date.compareTo(b.date));
  final start = (sorted.length - RecoveryHouseProgress.maxCheckIns)
      .clamp(0, sorted.length)
      .toInt();
  return List.unmodifiable(sorted.skip(start));
}

String _dayKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

DateTime _parseDay(String value) {
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) {
    throw const FormatException('Invalid recovery check-in date');
  }
  final date = DateTime.tryParse(value);
  if (date == null || _dayKey(date) != value) {
    throw const FormatException('Invalid recovery check-in date');
  }
  return date;
}

String _requiredString(Object? value, String field) {
  if (value is String) return value;
  throw FormatException('Invalid recovery check-in field: $field');
}

int _requiredInt(Object? value, String field) {
  if (value is int) return value;
  throw FormatException('Invalid recovery check-in field: $field');
}

bool _requiredBool(Object? value) {
  if (value is bool) return value;
  throw const FormatException('Invalid recovery check-in habit');
}
