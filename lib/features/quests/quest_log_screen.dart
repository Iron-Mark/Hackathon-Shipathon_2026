import 'package:flutter/material.dart';

import '../../app/app.dart';
import '../../app/theme.dart';
import '../../application/game_session.dart';
import '../../domain/campaign.dart';
import '../../domain/player.dart';
import '../shared/icons.dart';
import '../shared/widgets.dart';

class QuestLogScreen extends StatefulWidget {
  const QuestLogScreen({super.key});

  @override
  State<QuestLogScreen> createState() => _QuestLogScreenState();
}

class _QuestLogScreenState extends State<QuestLogScreen> {
  GameSession? _session;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final session = GameScope.sessionOf(context);
    if (identical(_session, session)) return;
    _session = session;
    session.refreshCampaign();
  }

  @override
  Widget build(BuildContext context) {
    final session = GameScope.sessionOf(context);
    final text = Theme.of(context).textTheme;
    final quest = session.content.quest;
    final progress = session.isPlaying
        ? session.questProgress
        : QuestProgress(questId: quest.id);
    final stateLabel = switch (progress.state) {
      QuestState.locked => 'LOCKED',
      QuestState.available => 'AVAILABLE · Talk to the Hypertrophy Coach',
      QuestState.active => 'ACTIVE',
      QuestState.completed => 'COMPLETED',
    };
    return IronScreen(
      title: 'Quest Log',
      child: ListView(
        children: [
          IronPanel(
            accent: progress.isActive,
            padding: const EdgeInsets.all(IronSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const IronIcon(
                      IronIconKind.quest,
                      size: 16,
                      color: IronColors.accentBright,
                    ),
                    const SizedBox(width: IronSpacing.s),
                    Text(
                      stateLabel,
                      style: text.labelSmall?.copyWith(
                        color: progress.isCompleted
                            ? IronColors.success
                            : IronColors.accentBright,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: IronSpacing.s),
                Text(quest.title.toUpperCase(), style: text.titleLarge),
                const SizedBox(height: IronSpacing.xs),
                Text(
                  "Don't collect exercises. Build a session.",
                  style: text.bodyMedium?.copyWith(color: IronColors.textMuted),
                ),
                const SizedBox(height: IronSpacing.xl),
                for (final o in quest.objectives)
                  _ObjectiveRow(
                    label: o.label,
                    done: progress.count(o.id) >= o.targetCount,
                    counter: o.targetCount > 1
                        ? '${progress.count(o.id)} / ${o.targetCount}'
                        : null,
                    current:
                        session.isPlaying &&
                        session.currentObjective?.id == o.id,
                  ),
                const SizedBox(height: IronSpacing.l),
                const SectionLabel('Reward'),
                const SizedBox(height: IronSpacing.xs),
                Text(
                  '+${quest.rewardXp} XP · ${session.content.knowledge.name}'
                  '${progress.rewardClaimed ? ' (claimed)' : ''}',
                ),
              ],
            ),
          ),
          const SizedBox(height: IronSpacing.l),
          _WeeklyContracts(progress: session.campaignProgress),
          const SizedBox(height: IronSpacing.l),
          _DistrictMilestones(progress: session.campaignProgress),
        ],
      ),
    );
  }
}

class _WeeklyContracts extends StatelessWidget {
  const _WeeklyContracts({required this.progress});

  final CampaignProgress progress;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final contracts = CampaignRules.contracts;
    final completed = progress.completedWeeklyContracts;
    final visibleProgress = completed.clamp(0, contracts.length).toDouble();
    final session = GameScope.sessionOf(context);
    final hasSave = session.isPlaying || session.hasExistingSave;

    return IronPanel(
      accent: completed >= 3,
      padding: const EdgeInsets.all(IronSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionLabel('Weekly district contracts'),
          const SizedBox(height: IronSpacing.xs),
          Text(
            '$completed of ${contracts.length} complete',
            style: text.titleLarge,
          ),
          const SizedBox(height: IronSpacing.s),
          Semantics(
            label:
                '$completed of ${contracts.length} weekly district contracts complete',
            child: LinearProgressIndicator(
              value: visibleProgress / contracts.length,
              minHeight: 6,
              backgroundColor: IronColors.surfaceRaised,
              color: IronColors.accentBright,
            ),
          ),
          const SizedBox(height: IronSpacing.s),
          Text(
            'Finish any three for ${CampaignProgress.weeklyBonusXp} bonus XP. '
            'Each contract pays ${CampaignContract.xpReward} XP. '
            'The board resets Monday.',
            style: text.bodySmall?.copyWith(color: IronColors.textMuted),
          ),
          if (!hasSave) ...[
            const SizedBox(height: IronSpacing.m),
            Text(
              'Start or continue a game to save contract progress.',
              style: text.bodySmall?.copyWith(color: IronColors.fatigue),
            ),
          ],
          const SizedBox(height: IronSpacing.m),
          for (var index = 0; index < contracts.length; index++) ...[
            if (index > 0) const Divider(height: IronSpacing.l),
            _ContractRow(
              contract: contracts[index],
              complete: progress.completedWeeklyContractIds.contains(
                contracts[index].id,
              ),
            ),
          ],
          if (progress.weeklyBonusClaimed) ...[
            const Divider(height: IronSpacing.l),
            Semantics(
              liveRegion: true,
              child: Text(
                'Weekly bonus earned: ${CampaignProgress.weeklyBonusXp} XP.',
                style: text.bodyMedium?.copyWith(color: IronColors.success),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ContractRow extends StatelessWidget {
  const _ContractRow({required this.contract, required this.complete});

  final CampaignContract contract;
  final bool complete;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      label:
          '${complete ? 'Complete' : 'Open'}: ${contract.title} in '
          '${contract.action}. ${complete ? 'Reward earned.' : '${CampaignContract.xpReward} XP reward.'}',
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: complete
                ? const IronIcon(
                    IronIconKind.check,
                    size: 18,
                    color: IronColors.success,
                  )
                : const ExcludeSemantics(
                    child: IronIcon(
                      IronIconKind.circle,
                      size: 16,
                      color: IronColors.textMuted,
                    ),
                  ),
          ),
          const SizedBox(width: IronSpacing.s),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(contract.title, style: text.bodyMedium),
                Text(
                  contract.action,
                  style: text.bodySmall?.copyWith(color: IronColors.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: IronSpacing.s),
          Text(
            complete ? 'DONE' : '+${CampaignContract.xpReward} XP',
            style: text.labelSmall?.copyWith(
              color: complete ? IronColors.success : IronColors.accentBright,
            ),
          ),
        ],
      ),
    );
  }
}

class _DistrictMilestones extends StatelessWidget {
  const _DistrictMilestones({required this.progress});

  final CampaignProgress progress;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final visited = progress.visitedDistrictIds.length;
    final total = CampaignRules.districtIds.length;
    return IronPanel(
      padding: const EdgeInsets.all(IronSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionLabel('District milestones'),
          const SizedBox(height: IronSpacing.xs),
          Text('$visited of $total districts visited', style: text.titleLarge),
          const SizedBox(height: IronSpacing.s),
          Semantics(
            label: '$visited of $total districts visited',
            child: LinearProgressIndicator(
              value: (visited / total).clamp(0, 1).toDouble(),
              minHeight: 6,
              backgroundColor: IronColors.surfaceRaised,
              color: IronColors.recovery,
            ),
          ),
          const SizedBox(height: IronSpacing.m),
          for (var index = 0; index < CampaignRules.milestones.length; index++)
            _MilestoneRow(
              milestone: CampaignRules.milestones[index],
              earned: progress.claimedMilestoneIds.contains(
                CampaignRules.milestones[index].id,
              ),
              isLast: index == CampaignRules.milestones.length - 1,
            ),
        ],
      ),
    );
  }
}

class _MilestoneRow extends StatelessWidget {
  const _MilestoneRow({
    required this.milestone,
    required this.earned,
    required this.isLast,
  });

  final CampaignMilestone milestone;
  final bool earned;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      label:
          '${earned ? 'Earned' : 'Milestone'}: ${milestone.title}. '
          '${earned ? '${milestone.xpReward} XP earned.' : '${milestone.districtCount} districts, ${milestone.xpReward} XP.'}',
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        decoration: BoxDecoration(
          border: isLast
              ? null
              : const Border(bottom: BorderSide(color: IronColors.border)),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 28,
              child: earned
                  ? const IronIcon(
                      IronIconKind.check,
                      size: 18,
                      color: IronColors.success,
                    )
                  : const ExcludeSemantics(
                      child: IronIcon(
                        IronIconKind.circle,
                        size: 16,
                        color: IronColors.textMuted,
                      ),
                    ),
            ),
            const SizedBox(width: IronSpacing.s),
            Expanded(child: Text(milestone.title, style: text.bodyMedium)),
            Text(
              earned
                  ? 'EARNED'
                  : '${milestone.districtCount} · +${milestone.xpReward} XP',
              style: text.labelSmall?.copyWith(
                color: earned ? IronColors.success : IronColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ObjectiveRow extends StatelessWidget {
  const _ObjectiveRow({
    required this.label,
    required this.done,
    required this.current,
    this.counter,
  });
  final String label;
  final bool done, current;
  final String? counter;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final color = done
        ? IronColors.success
        : current
        ? IronColors.text
        : IronColors.textMuted;
    return Semantics(
      label: '${done ? 'Completed' : 'Open'}: $label ${counter ?? ''}',
      child: Padding(
        padding: const EdgeInsets.only(bottom: IronSpacing.m),
        child: Row(
          children: [
            SizedBox(
              width: 24,
              child: done
                  ? const IronIcon(
                      IronIconKind.check,
                      size: 18,
                      color: IronColors.success,
                    )
                  : ExcludeSemantics(
                      child: IronIcon(
                        current ? IronIconKind.radio : IronIconKind.circle,
                        size: 16,
                        color: color,
                      ),
                    ),
            ),
            const SizedBox(width: IronSpacing.m),
            Expanded(
              child: Text(
                label,
                style: text.bodyLarge?.copyWith(
                  color: color,
                  decoration: done ? TextDecoration.lineThrough : null,
                  decorationColor: IronColors.success,
                ),
              ),
            ),
            if (counter != null) Text(counter!, style: text.labelLarge),
          ],
        ),
      ),
    );
  }
}
