// Persistent gameplay state. Pure Dart, immutable value objects.
import 'campaign.dart';

class PlayerCondition {
  PlayerCondition({int hydration = 80, int fatigue = 10})
    : hydration = hydration.clamp(0, 100),
      fatigue = fatigue.clamp(0, 100);
  final int hydration, fatigue;

  PlayerCondition change({int hydration = 0, int fatigue = 0}) =>
      PlayerCondition(
        hydration: this.hydration + hydration,
        fatigue: this.fatigue + fatigue,
      );

  @override
  bool operator ==(Object other) =>
      other is PlayerCondition &&
      other.hydration == hydration &&
      other.fatigue == fatigue;

  @override
  int get hashCode => Object.hash(hydration, fatigue);

  @override
  String toString() => 'Condition(hydration: $hydration, fatigue: $fatigue)';
}

enum QuestState { locked, available, active, completed }

class QuestProgress {
  QuestProgress({
    required this.questId,
    this.state = QuestState.available,
    Map<String, int> objectiveProgress = const {},
    this.rewardClaimed = false,
  }) : objectiveProgress = Map.unmodifiable(objectiveProgress);
  final String questId;
  final QuestState state;
  final Map<String, int> objectiveProgress;
  final bool rewardClaimed;

  int count(String id) => objectiveProgress[id] ?? 0;
  bool get isActive => state == QuestState.active;
  bool get isCompleted => state == QuestState.completed;

  QuestProgress copyWith({
    QuestState? state,
    Map<String, int>? objectiveProgress,
    bool? rewardClaimed,
  }) => QuestProgress(
    questId: questId,
    state: state ?? this.state,
    objectiveProgress: objectiveProgress ?? this.objectiveProgress,
    rewardClaimed: rewardClaimed ?? this.rewardClaimed,
  );
}

/// Level thresholds from the Systems & Data spec (section 49).
const List<int> levelThresholds = [0, 100, 250, 450, 700];

int levelForXp(int xp) =>
    levelThresholds.where((value) => xp >= value).length.clamp(1, 5);

/// XP required for the next level, or null at the level cap.
int? xpForNextLevel(int xp) {
  final level = levelForXp(xp);
  return level >= levelThresholds.length ? null : levelThresholds[level];
}

class PlayerProfile {
  PlayerProfile({
    this.playerId = 'local_player',
    this.xp = 0,
    PlayerCondition? condition,
    Set<String> discoveredExerciseIds = const {},
    Set<String> unlockedCodexIds = const {},
    Set<String> unlockedKnowledgeIds = const {},
    Map<String, QuestProgress> questProgress = const {},
    Map<String, String> districtRecords = const {},
    CampaignProgress? campaign,
  }) : condition = condition ?? PlayerCondition(),
       discoveredExerciseIds = Set.unmodifiable(discoveredExerciseIds),
       unlockedCodexIds = Set.unmodifiable(unlockedCodexIds),
       unlockedKnowledgeIds = Set.unmodifiable(unlockedKnowledgeIds),
       questProgress = Map.unmodifiable(questProgress),
       districtRecords = Map.unmodifiable(districtRecords),
       campaign = campaign ?? CampaignProgress.empty;

  final String playerId;
  final int xp;
  int get level => levelForXp(xp);
  final PlayerCondition condition;
  final Set<String> discoveredExerciseIds,
      unlockedCodexIds,
      unlockedKnowledgeIds;
  final Map<String, QuestProgress> questProgress;
  final Map<String, String> districtRecords;
  final CampaignProgress campaign;

  bool hasDiscovered(String exerciseId) =>
      discoveredExerciseIds.contains(exerciseId);

  PlayerProfile copyWith({
    int? xp,
    PlayerCondition? condition,
    Set<String>? discoveredExerciseIds,
    Set<String>? unlockedCodexIds,
    Set<String>? unlockedKnowledgeIds,
    Map<String, QuestProgress>? questProgress,
    Map<String, String>? districtRecords,
    CampaignProgress? campaign,
  }) => PlayerProfile(
    playerId: playerId,
    xp: xp ?? this.xp,
    condition: condition ?? this.condition,
    discoveredExerciseIds: discoveredExerciseIds ?? this.discoveredExerciseIds,
    unlockedCodexIds: unlockedCodexIds ?? this.unlockedCodexIds,
    unlockedKnowledgeIds: unlockedKnowledgeIds ?? this.unlockedKnowledgeIds,
    questProgress: questProgress ?? this.questProgress,
    districtRecords: districtRecords ?? this.districtRecords,
    campaign: campaign ?? this.campaign,
  );
}

class GameSettings {
  const GameSettings({
    this.audioVolume = 1,
    this.reducedMotion = false,
    this.graphicsQuality = 'medium',
    this.controlHints = true,
    this.textScale = 1,
  });
  final double audioVolume, textScale;
  final bool reducedMotion, controlHints;
  final String graphicsQuality;

  static const graphicsOptions = ['low', 'medium', 'high'];

  GameSettings copyWith({
    double? audioVolume,
    bool? reducedMotion,
    String? graphicsQuality,
    bool? controlHints,
    double? textScale,
  }) => GameSettings(
    audioVolume: (audioVolume ?? this.audioVolume).clamp(0, 1),
    reducedMotion: reducedMotion ?? this.reducedMotion,
    graphicsQuality: graphicsQuality ?? this.graphicsQuality,
    controlHints: controlHints ?? this.controlHints,
    textScale: (textScale ?? this.textScale).clamp(1, 1.5),
  );
}

class WorkoutSelection {
  WorkoutSelection([List<String> exerciseIds = const []])
    : exerciseIds = List.unmodifiable(exerciseIds);
  final List<String> exerciseIds;
  static const maxSize = 3;

  bool contains(String id) => exerciseIds.contains(id);

  /// Adds or removes an exercise, refusing to grow past [maxSize].
  WorkoutSelection toggle(String id) {
    if (contains(id)) {
      return WorkoutSelection(exerciseIds.where((e) => e != id).toList());
    }
    if (exerciseIds.length >= maxSize) return this;
    return WorkoutSelection([...exerciseIds, id]);
  }
}

class SaveGame {
  const SaveGame({
    required this.player,
    required this.settings,
    required this.selection,
    this.activeDistrictId = 'hypertrophy_gym',
    this.schemaVersion = currentSchemaVersion,
  });

  static const currentSchemaVersion = 3;

  /// Canonical new-game state (Systems & Data section 65).
  factory SaveGame.newGame(
    String questId, {
    GameSettings settings = const GameSettings(),
    DateTime? now,
  }) => SaveGame(
    player: PlayerProfile(
      questProgress: {questId: QuestProgress(questId: questId)},
      campaign: CampaignRules.initial(
        now: now,
        visitedDistrictIds: const {'hypertrophy_gym'},
      ),
    ),
    settings: settings,
    selection: WorkoutSelection(),
  );

  final int schemaVersion;
  final PlayerProfile player;
  final GameSettings settings;
  final WorkoutSelection selection;
  final String activeDistrictId;

  SaveGame copyWith({
    PlayerProfile? player,
    GameSettings? settings,
    WorkoutSelection? selection,
    String? activeDistrictId,
  }) => SaveGame(
    schemaVersion: schemaVersion,
    player: player ?? this.player,
    settings: settings ?? this.settings,
    selection: selection ?? this.selection,
    activeDistrictId: activeDistrictId ?? this.activeDistrictId,
  );
}

abstract interface class SaveRepository {
  Future<SaveGame?> load();
  Future<void> save(SaveGame save);
  Future<void> clear();
}
