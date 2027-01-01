import 'dart:convert';

enum CampaignActivity {
  strengthSet,
  cardioRun,
  mobilityChallenge,
  recoveryCheckIn,
  macroMarket,
  arenaResult,
}

class CampaignContract {
  const CampaignContract({
    required this.id,
    required this.districtId,
    required this.title,
    required this.action,
    required this.activity,
  });

  final String id;
  final String districtId;
  final String title;
  final String action;
  final CampaignActivity activity;

  static const xpReward = 10;
}

class CampaignMilestone {
  const CampaignMilestone({
    required this.id,
    required this.districtCount,
    required this.title,
    required this.xpReward,
  });

  final String id;
  final int districtCount;
  final String title;
  final int xpReward;
}

class CampaignProgress {
  CampaignProgress({
    required this.weekStart,
    Iterable<String> completedWeeklyContractIds = const [],
    Iterable<String> visitedDistrictIds = const [],
    Iterable<String> claimedMilestoneIds = const [],
    this.weeklyBonusClaimed = false,
  }) : completedWeeklyContractIds = Set.unmodifiable(
         completedWeeklyContractIds,
       ),
       visitedDistrictIds = Set.unmodifiable(visitedDistrictIds),
       claimedMilestoneIds = Set.unmodifiable(claimedMilestoneIds);

  static const version = 1;
  static const weeklyBonusXp = 30;
  static final empty = CampaignProgress(weekStart: '1970-01-05');

  final String weekStart;
  final Set<String> completedWeeklyContractIds;
  final Set<String> visitedDistrictIds;
  final Set<String> claimedMilestoneIds;
  final bool weeklyBonusClaimed;

  int get completedWeeklyContracts => completedWeeklyContractIds.length;

  CampaignProgress copyWith({
    String? weekStart,
    Iterable<String>? completedWeeklyContractIds,
    Iterable<String>? visitedDistrictIds,
    Iterable<String>? claimedMilestoneIds,
    bool? weeklyBonusClaimed,
  }) => CampaignProgress(
    weekStart: weekStart ?? this.weekStart,
    completedWeeklyContractIds:
        completedWeeklyContractIds ?? this.completedWeeklyContractIds,
    visitedDistrictIds: visitedDistrictIds ?? this.visitedDistrictIds,
    claimedMilestoneIds: claimedMilestoneIds ?? this.claimedMilestoneIds,
    weeklyBonusClaimed: weeklyBonusClaimed ?? this.weeklyBonusClaimed,
  );

  CampaignProgress forWeek(DateTime now) {
    final nextWeekStart = CampaignRules.weekStartFor(now);
    if (weekStart == nextWeekStart) return this;
    return copyWith(
      weekStart: nextWeekStart,
      completedWeeklyContractIds: const [],
      weeklyBonusClaimed: false,
    );
  }

  Map<String, Object> toJson() => {
    'version': version,
    'weekStart': weekStart,
    'completedWeeklyContractIds': completedWeeklyContractIds.toList()..sort(),
    'visitedDistrictIds': visitedDistrictIds.toList()..sort(),
    'claimedMilestoneIds': claimedMilestoneIds.toList()..sort(),
    'weeklyBonusClaimed': weeklyBonusClaimed,
  };

  String encode() => jsonEncode(toJson());

  factory CampaignProgress.fromJson(Object? value) {
    if (value is! Map<String, dynamic> ||
        value['version'] != version ||
        value['weekStart'] is! String ||
        !CampaignRules.isWeekStart(value['weekStart'] as String) ||
        value['weeklyBonusClaimed'] is! bool) {
      throw const FormatException('Unsupported campaign progress');
    }

    final completed = _readIds(
      value['completedWeeklyContractIds'],
      CampaignRules.contractIds,
    );
    final visited = _readIds(
      value['visitedDistrictIds'],
      CampaignRules.districtIds,
    );
    final milestones = _readIds(
      value['claimedMilestoneIds'],
      CampaignRules.milestoneIds,
    );
    final weeklyBonusClaimed = value['weeklyBonusClaimed'] as bool;
    if ((completed.length >= 3) != weeklyBonusClaimed ||
        CampaignRules.milestones.any(
          (milestone) =>
              (visited.length >= milestone.districtCount) !=
              milestones.contains(milestone.id),
        )) {
      throw const FormatException('Invalid campaign progress');
    }

    return CampaignProgress(
      weekStart: value['weekStart'] as String,
      completedWeeklyContractIds: completed,
      visitedDistrictIds: visited,
      claimedMilestoneIds: milestones,
      weeklyBonusClaimed: weeklyBonusClaimed,
    );
  }
}

class CampaignUpdate {
  const CampaignUpdate({
    required this.progress,
    this.xpGranted = 0,
    this.completedMilestoneIds = const [],
  });

  final CampaignProgress progress;
  final int xpGranted;
  final List<String> completedMilestoneIds;
}

abstract final class CampaignRules {
  static const districtIds = {
    'hypertrophy_gym',
    'strength_yard',
    'cardio_run',
    'mobility_temple',
    'recovery_house',
    'macro_market',
    'arena',
  };

  static const contracts = [
    CampaignContract(
      id: 'strength_yard',
      districtId: 'strength_yard',
      title: 'Log a working set',
      action: 'Strength Yard',
      activity: CampaignActivity.strengthSet,
    ),
    CampaignContract(
      id: 'cardio_run',
      districtId: 'cardio_run',
      title: 'Finish an interval session',
      action: 'Cardio Run',
      activity: CampaignActivity.cardioRun,
    ),
    CampaignContract(
      id: 'mobility_temple',
      districtId: 'mobility_temple',
      title: 'Complete a movement flow',
      action: 'Mobility Temple',
      activity: CampaignActivity.mobilityChallenge,
    ),
    CampaignContract(
      id: 'recovery_house',
      districtId: 'recovery_house',
      title: 'Save a recovery check-in',
      action: 'Recovery House',
      activity: CampaignActivity.recoveryCheckIn,
    ),
    CampaignContract(
      id: 'macro_market',
      districtId: 'macro_market',
      title: 'Complete the market walk',
      action: 'Macro Market',
      activity: CampaignActivity.macroMarket,
    ),
    CampaignContract(
      id: 'arena',
      districtId: 'arena',
      title: 'Record a local result',
      action: 'Arena',
      activity: CampaignActivity.arenaResult,
    ),
  ];

  static const milestones = [
    CampaignMilestone(
      id: 'visit_two_districts',
      districtCount: 2,
      title: 'Open a second district',
      xpReward: 15,
    ),
    CampaignMilestone(
      id: 'visit_four_districts',
      districtCount: 4,
      title: 'Visit four districts',
      xpReward: 30,
    ),
    CampaignMilestone(
      id: 'visit_all_districts',
      districtCount: 7,
      title: 'Visit every district',
      xpReward: 50,
    ),
  ];

  static const _weeklyContractCount = 3;
  static Set<String> get contractIds =>
      contracts.map((contract) => contract.id).toSet();
  static Set<String> get milestoneIds =>
      milestones.map((milestone) => milestone.id).toSet();

  static CampaignProgress initial({
    DateTime? now,
    Iterable<String> visitedDistrictIds = const [],
  }) {
    final visited = visitedDistrictIds.toSet();
    return CampaignProgress(
      weekStart: weekStartFor(now ?? DateTime.now()),
      visitedDistrictIds: visited,
      claimedMilestoneIds: {
        for (final milestone in milestones)
          if (visited.length >= milestone.districtCount) milestone.id,
      },
    );
  }

  static String weekStartFor(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    final monday = day.subtract(Duration(days: day.weekday - DateTime.monday));
    return _dateKey(monday);
  }

  static bool isWeekStart(String value) {
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) return false;
    final date = DateTime.tryParse(value);
    return date != null &&
        date.weekday == DateTime.monday &&
        _dateKey(date) == value;
  }

  static CampaignUpdate recordActivity(
    CampaignProgress progress,
    CampaignActivity activity, {
    DateTime? now,
  }) {
    final current = progress.forWeek(now ?? DateTime.now());
    final contract = contracts.singleWhere(
      (candidate) => candidate.activity == activity,
    );
    if (current.completedWeeklyContractIds.contains(contract.id)) {
      return CampaignUpdate(progress: current);
    }

    final completed = {...current.completedWeeklyContractIds, contract.id};
    var xpGranted = CampaignContract.xpReward;
    final bonusClaimed =
        current.weeklyBonusClaimed || completed.length >= _weeklyContractCount;
    if (bonusClaimed && !current.weeklyBonusClaimed) {
      xpGranted += CampaignProgress.weeklyBonusXp;
    }
    return CampaignUpdate(
      progress: current.copyWith(
        completedWeeklyContractIds: completed,
        weeklyBonusClaimed: bonusClaimed,
      ),
      xpGranted: xpGranted,
    );
  }

  static CampaignUpdate visitDistrict(
    CampaignProgress progress,
    String districtId, {
    DateTime? now,
  }) {
    if (!districtIds.contains(districtId)) {
      throw ArgumentError.value(
        districtId,
        'districtId',
        'Unknown campaign district',
      );
    }
    final current = progress.forWeek(now ?? DateTime.now());
    if (current.visitedDistrictIds.contains(districtId)) {
      return CampaignUpdate(progress: current);
    }
    final visited = {...current.visitedDistrictIds, districtId};
    final claimed = {...current.claimedMilestoneIds};
    final completed = <String>[];
    var xpGranted = 0;
    for (final milestone in milestones) {
      if (visited.length >= milestone.districtCount &&
          claimed.add(milestone.id)) {
        completed.add(milestone.id);
        xpGranted += milestone.xpReward;
      }
    }
    return CampaignUpdate(
      progress: current.copyWith(
        visitedDistrictIds: visited,
        claimedMilestoneIds: claimed,
      ),
      xpGranted: xpGranted,
      completedMilestoneIds: completed,
    );
  }

  static String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}

Set<String> _readIds(Object? value, Set<String> allowed) {
  if (value is! List) {
    throw const FormatException('Invalid campaign progress IDs');
  }
  final result = <String>{};
  for (final id in value) {
    if (id is! String || !allowed.contains(id) || !result.add(id)) {
      throw const FormatException('Invalid campaign progress IDs');
    }
  }
  return result;
}
