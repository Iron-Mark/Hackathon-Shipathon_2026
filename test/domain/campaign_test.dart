import 'package:flutter_test/flutter_test.dart';
import 'package:iron_ascent/domain/campaign.dart';

void main() {
  final monday = DateTime(2026, 12, 28);

  test('weekly contracts grant XP once and award the three-contract bonus', () {
    var progress = CampaignRules.initial(
      now: monday,
      visitedDistrictIds: const {'hypertrophy_gym'},
    );

    final strength = CampaignRules.recordActivity(
      progress,
      CampaignActivity.strengthSet,
      now: monday.add(const Duration(days: 1)),
    );
    progress = strength.progress;
    expect(strength.xpGranted, CampaignContract.xpReward);

    final cardio = CampaignRules.recordActivity(
      progress,
      CampaignActivity.cardioRun,
      now: monday.add(const Duration(days: 2)),
    );
    progress = cardio.progress;
    expect(cardio.xpGranted, CampaignContract.xpReward);

    final mobility = CampaignRules.recordActivity(
      progress,
      CampaignActivity.mobilityChallenge,
      now: monday.add(const Duration(days: 3)),
    );
    progress = mobility.progress;
    expect(
      mobility.xpGranted,
      CampaignContract.xpReward + CampaignProgress.weeklyBonusXp,
    );
    expect(progress.completedWeeklyContracts, 3);
    expect(progress.weeklyBonusClaimed, isTrue);

    final repeated = CampaignRules.recordActivity(
      progress,
      CampaignActivity.strengthSet,
      now: monday.add(const Duration(days: 4)),
    );
    expect(repeated.xpGranted, 0);
    expect(repeated.progress.completedWeeklyContracts, 3);
  });

  test('a new week resets contracts but keeps visit milestones', () {
    var progress = CampaignRules.initial(
      now: monday,
      visitedDistrictIds: const {'hypertrophy_gym'},
    );
    progress = CampaignRules.recordActivity(
      progress,
      CampaignActivity.strengthSet,
      now: monday,
    ).progress;
    progress = CampaignRules.visitDistrict(
      progress,
      'strength_yard',
      now: monday,
    ).progress;

    final nextWeek = progress.forWeek(DateTime(2027, 1, 4));

    expect(nextWeek.weekStart, '2027-01-04');
    expect(nextWeek.completedWeeklyContractIds, isEmpty);
    expect(nextWeek.weeklyBonusClaimed, isFalse);
    expect(nextWeek.visitedDistrictIds, {'hypertrophy_gym', 'strength_yard'});
    expect(nextWeek.claimedMilestoneIds, {'visit_two_districts'});
  });

  test('unique district visits grant each lifetime milestone once', () {
    var progress = CampaignRules.initial(
      now: monday,
      visitedDistrictIds: const {'hypertrophy_gym'},
    );
    var update = CampaignRules.visitDistrict(
      progress,
      'strength_yard',
      now: monday,
    );
    progress = update.progress;
    expect(update.xpGranted, 15);
    expect(update.completedMilestoneIds, ['visit_two_districts']);

    update = CampaignRules.visitDistrict(
      progress,
      'strength_yard',
      now: monday,
    );
    expect(update.xpGranted, 0);

    for (final district in ['cardio_run', 'mobility_temple']) {
      update = CampaignRules.visitDistrict(progress, district, now: monday);
      progress = update.progress;
    }
    expect(update.xpGranted, 30);
    expect(update.completedMilestoneIds, ['visit_four_districts']);

    for (final district in ['recovery_house', 'macro_market', 'arena']) {
      update = CampaignRules.visitDistrict(progress, district, now: monday);
      progress = update.progress;
    }
    expect(update.xpGranted, 50);
    expect(update.completedMilestoneIds, ['visit_all_districts']);
    expect(progress.visitedDistrictIds, CampaignRules.districtIds);
  });

  test('versioned progress round-trips and rejects unknown contract IDs', () {
    final progress = CampaignRules.recordActivity(
      CampaignRules.initial(
        now: monday,
        visitedDistrictIds: const {'hypertrophy_gym'},
      ),
      CampaignActivity.arenaResult,
      now: monday,
    ).progress;

    expect(
      CampaignProgress.fromJson(progress.toJson()).toJson(),
      progress.toJson(),
    );
    expect(
      () => CampaignProgress.fromJson({
        ...progress.toJson(),
        'completedWeeklyContractIds': ['unknown'],
      }),
      throwsFormatException,
    );
  });

  test('saved visits require every reached milestone to be claimed', () {
    final progress = CampaignRules.initial(
      now: monday,
      visitedDistrictIds: const {'hypertrophy_gym'},
    );

    expect(
      () => CampaignProgress.fromJson({
        ...progress.toJson(),
        'visitedDistrictIds': ['hypertrophy_gym', 'strength_yard'],
      }),
      throwsFormatException,
    );
  });
}
