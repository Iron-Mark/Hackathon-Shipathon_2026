import 'dart:convert';

enum StrengthLift {
  backSquat('back_squat', 'Back squat', 60, 2.5),
  benchPress('bench_press', 'Bench press', 40, 2.5),
  deadlift('deadlift', 'Deadlift', 80, 2.5);

  const StrengthLift(
    this.id,
    this.label,
    this.startingLoadKg,
    this.incrementKg,
  );

  final String id;
  final String label;
  final double startingLoadKg;
  final double incrementKg;

  static StrengthLift fromId(String id) {
    for (final lift in values) {
      if (lift.id == id) return lift;
    }
    throw FormatException('Unknown strength lift: $id');
  }
}

class StrengthWarmupSet {
  const StrengthWarmupSet({required this.loadKg, required this.reps});

  final double loadKg;
  final int reps;
}

class StrengthSetLog {
  const StrengthSetLog({
    required this.liftId,
    required this.loadKg,
    required this.reps,
    required this.recordedAtUtc,
    required this.isPersonalRecord,
  });

  final String liftId;
  final double loadKg;
  final int reps;
  final DateTime recordedAtUtc;
  final bool isPersonalRecord;

  Map<String, Object> toJson() => {
    'liftId': liftId,
    'loadKg': loadKg,
    'reps': reps,
    'recordedAtUtc': recordedAtUtc.toUtc().toIso8601String(),
    'isPersonalRecord': isPersonalRecord,
  };

  factory StrengthSetLog.fromJson(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Invalid strength set log');
    }
    final liftId = value['liftId'];
    final load = value['loadKg'];
    final reps = value['reps'];
    final recordedAt = value['recordedAtUtc'];
    final isPersonalRecord = value['isPersonalRecord'];
    if (liftId is! String ||
        load is! num ||
        !load.isFinite ||
        load <= 0 ||
        reps is! int ||
        reps < 1 ||
        reps > StrengthYardRules.maxReps ||
        recordedAt is! String ||
        isPersonalRecord is! bool) {
      throw const FormatException('Invalid strength set log');
    }
    StrengthLift.fromId(liftId);
    return StrengthSetLog(
      liftId: liftId,
      loadKg: load.toDouble(),
      reps: reps,
      recordedAtUtc: DateTime.parse(recordedAt).toUtc(),
      isPersonalRecord: isPersonalRecord,
    );
  }
}

class StrengthYardRecord {
  StrengthYardRecord({
    required this.selectedLiftId,
    required Map<String, double> workingLoadsKg,
    required Map<String, double> personalRecordsKg,
    required List<StrengthSetLog> logs,
    this.version = currentVersion,
  }) : workingLoadsKg = Map.unmodifiable(workingLoadsKg),
       personalRecordsKg = Map.unmodifiable(personalRecordsKg),
       logs = List.unmodifiable(
         logs.length <= maxLogEntries
             ? logs
             : logs.skip(logs.length - maxLogEntries),
       );

  static const currentVersion = 1;
  static const maxLogEntries = 100;

  factory StrengthYardRecord.initial() => StrengthYardRecord(
    selectedLiftId: StrengthLift.backSquat.id,
    workingLoadsKg: {
      for (final lift in StrengthLift.values) lift.id: lift.startingLoadKg,
    },
    personalRecordsKg: const {},
    logs: const [],
  );

  final int version;
  final String selectedLiftId;
  final Map<String, double> workingLoadsKg;
  final Map<String, double> personalRecordsKg;
  final List<StrengthSetLog> logs;

  StrengthYardRecord copyWith({
    String? selectedLiftId,
    Map<String, double>? workingLoadsKg,
    Map<String, double>? personalRecordsKg,
    List<StrengthSetLog>? logs,
  }) => StrengthYardRecord(
    version: version,
    selectedLiftId: selectedLiftId ?? this.selectedLiftId,
    workingLoadsKg: workingLoadsKg ?? this.workingLoadsKg,
    personalRecordsKg: personalRecordsKg ?? this.personalRecordsKg,
    logs: logs ?? this.logs,
  );

  Map<String, Object> toJson() => {
    'version': version,
    'selectedLiftId': selectedLiftId,
    'workingLoadsKg': workingLoadsKg,
    'personalRecordsKg': personalRecordsKg,
    'logs': logs.map((log) => log.toJson()).toList(),
  };

  String encode() => jsonEncode(toJson());

  factory StrengthYardRecord.decode(String source) {
    final value = jsonDecode(source);
    if (value is! Map<String, dynamic> ||
        value['version'] != currentVersion ||
        value['selectedLiftId'] is! String ||
        value['workingLoadsKg'] is! Map<String, dynamic> ||
        value['personalRecordsKg'] is! Map<String, dynamic> ||
        value['logs'] is! List) {
      throw const FormatException('Unsupported Strength Yard record');
    }

    final selectedLiftId = value['selectedLiftId'] as String;
    StrengthLift.fromId(selectedLiftId);
    final workingLoads = _decodeLoads(value['workingLoadsKg']);
    final personalRecords = _decodeLoads(
      value['personalRecordsKg'],
      allowEmpty: true,
    );
    final rawLogs = value['logs'] as List;
    if (rawLogs.length > maxLogEntries) {
      throw const FormatException('Strength Yard log is too large');
    }

    return StrengthYardRecord(
      selectedLiftId: selectedLiftId,
      workingLoadsKg: workingLoads,
      personalRecordsKg: personalRecords,
      logs: rawLogs.map(StrengthSetLog.fromJson).toList(),
    );
  }

  static Map<String, double> _decodeLoads(
    Object? value, {
    bool allowEmpty = false,
  }) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Invalid Strength Yard load data');
    }
    final loads = <String, double>{};
    for (final lift in StrengthLift.values) {
      final load = value[lift.id];
      if (load == null && allowEmpty) continue;
      if (load is! num || !load.isFinite || load < lift.incrementKg) {
        throw const FormatException('Invalid Strength Yard load data');
      }
      loads[lift.id] = load.toDouble();
    }
    return loads;
  }
}

class StrengthSetResult {
  const StrengthSetResult({
    required this.record,
    required this.isPersonalRecord,
    required this.nextWorkingLoadKg,
  });

  final StrengthYardRecord record;
  final bool isPersonalRecord;
  final double nextWorkingLoadKg;
}

abstract final class StrengthYardRules {
  static const targetReps = 5;
  static const maxReps = 15;

  static double workingLoad(StrengthYardRecord record, StrengthLift lift) =>
      record.workingLoadsKg[lift.id] ?? lift.startingLoadKg;

  static double adjustWorkingLoad(
    StrengthYardRecord record,
    StrengthLift lift,
    int increments,
  ) {
    final next = (workingLoad(record, lift) + increments * lift.incrementKg)
        .clamp(lift.incrementKg, 1000.0)
        .toDouble();
    return next;
  }

  static StrengthYardRecord withWorkingLoad(
    StrengthYardRecord record,
    StrengthLift lift,
    double loadKg,
  ) {
    if (!loadKg.isFinite || loadKg < lift.incrementKg || loadKg > 1000) {
      throw ArgumentError.value(loadKg, 'loadKg', 'Invalid working load');
    }
    return record.copyWith(
      workingLoadsKg: {...record.workingLoadsKg, lift.id: loadKg},
    );
  }

  static List<StrengthWarmupSet> warmupRamp(
    double workingLoadKg,
    double incrementKg,
  ) {
    if (!workingLoadKg.isFinite ||
        !incrementKg.isFinite ||
        workingLoadKg <= incrementKg ||
        incrementKg <= 0) {
      return const [];
    }
    const percentages = [0.4, 0.6, 0.8];
    const reps = [5, 3, 2];
    final sets = <StrengthWarmupSet>[];
    var previousLoad = 0.0;
    for (var index = 0; index < percentages.length; index++) {
      final maximumWarmupLoad = workingLoadKg - incrementKg;
      final minimumNextLoad = previousLoad + incrementKg;
      if (minimumNextLoad > maximumWarmupLoad) break;
      final rounded =
          (workingLoadKg * percentages[index] / incrementKg).round() *
          incrementKg;
      final load = rounded.clamp(minimumNextLoad, maximumWarmupLoad).toDouble();
      if (load > previousLoad && load < workingLoadKg) {
        sets.add(StrengthWarmupSet(loadKg: load, reps: reps[index]));
        previousLoad = load;
      }
    }
    return List.unmodifiable(sets);
  }

  static StrengthSetResult logWorkingSet(
    StrengthYardRecord record, {
    required StrengthLift lift,
    required int reps,
    required DateTime recordedAt,
  }) {
    if (reps < 1 || reps > maxReps) {
      throw ArgumentError.value(
        reps,
        'reps',
        'Reps must be from 1 to $maxReps',
      );
    }
    final load = workingLoad(record, lift);
    final previousRecord = record.personalRecordsKg[lift.id];
    final isPersonalRecord = previousRecord == null || load > previousRecord;
    final nextLoad = switch (reps) {
      >= targetReps => load + lift.incrementKg,
      <= 2 => (load - lift.incrementKg).clamp(lift.incrementKg, 1000.0),
      _ => load,
    }.toDouble();
    final nextRecord = record.copyWith(
      workingLoadsKg: {...record.workingLoadsKg, lift.id: nextLoad},
      personalRecordsKg: {
        ...record.personalRecordsKg,
        if (isPersonalRecord) lift.id: load,
      },
      logs: [
        ...record.logs,
        StrengthSetLog(
          liftId: lift.id,
          loadKg: load,
          reps: reps,
          recordedAtUtc: recordedAt.toUtc(),
          isPersonalRecord: isPersonalRecord,
        ),
      ],
    );
    return StrengthSetResult(
      record: nextRecord,
      isPersonalRecord: isPersonalRecord,
      nextWorkingLoadKg: nextLoad,
    );
  }
}
