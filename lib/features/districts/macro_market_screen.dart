import 'package:flutter/material.dart';

import '../../app/app.dart';
import '../../app/theme.dart';
import '../../application/game_session.dart';
import '../../domain/campaign.dart';
import '../../domain/districts/macro_market_rules.dart';
import '../shared/icons.dart';
import '../shared/widgets.dart';

class MacroMarketScreen extends StatefulWidget {
  const MacroMarketScreen({super.key});

  @override
  State<MacroMarketScreen> createState() => _MacroMarketScreenState();
}

class _MacroMarketScreenState extends State<MacroMarketScreen> {
  MacroMarketProgress _progress = MacroMarketProgress();
  GameSession? _session;
  bool _loaded = false;
  bool _saveUnavailable = false;
  bool _lastChangeSaved = false;
  String? _recordIssue;
  String? _feedback;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final session = GameScope.sessionOf(context);
    if (!identical(_session, session)) {
      _session?.removeListener(_onSessionChanged);
      _session = session;
      session.addListener(_onSessionChanged);
    }
    _loadRecord(session);
  }

  void _onSessionChanged() {
    final session = _session;
    if (!mounted || _loaded || session == null) return;
    setState(() => _loadRecord(session));
  }

  void _loadRecord(GameSession session) {
    if (_loaded || session.phase == SessionPhase.loading) return;
    _loaded = true;
    final raw = session.readDistrictRecord(macroMarketRecordId);
    if (raw == null) return;
    try {
      _progress = MacroMarketProgress.fromJson(raw);
    } on FormatException {
      _recordIssue = 'Saved Macro Market data could not be read.';
    }
  }

  @override
  void dispose() {
    _session?.removeListener(_onSessionChanged);
    super.dispose();
  }

  bool _canSave() {
    final session = GameScope.sessionOf(context);
    return session.isPlaying || session.hasExistingSave;
  }

  void _updateProgress(MacroMarketProgress next, {String? feedback}) {
    if (_recordIssue != null) {
      setState(() {
        _progress = next;
        _lastChangeSaved = false;
        _feedback = 'This visit is not saved. The unreadable record is kept.';
      });
      return;
    }

    final session = GameScope.sessionOf(context);
    var canSave = _canSave();
    var saveUnavailable = false;
    if (canSave) {
      try {
        session.saveDistrictRecord(
          macroMarketRecordId,
          next.toJson(),
          campaignActivity: next.isVisitComplete
              ? CampaignActivity.macroMarket
              : null,
        );
      } on StateError {
        canSave = false;
        saveUnavailable = true;
      }
    }
    setState(() {
      _progress = next;
      _lastChangeSaved = canSave;
      _saveUnavailable = saveUnavailable;
      _recordIssue = null;
      _feedback = feedback;
    });
  }

  void _saveCurrentProgress() =>
      _updateProgress(_progress, feedback: 'Market progress saved.');

  @override
  Widget build(BuildContext context) {
    final session = GameScope.sessionOf(context);
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) {
        final canSave = _canSave();
        final completedStops = [
          _progress.mealBuilderComplete,
          _progress.hydrationChoiceId != null,
          _progress.groceryChallengeComplete,
        ].where((complete) => complete).length;
        return IronScreen(
          title: 'Macro Market',
          subtitle: 'Build a meal, compare estimates, and shop a small basket.',
          child: ListView(
            children: [
              _SaveStatus(
                canSave: canSave,
                saveUnavailable: _saveUnavailable,
                lastChangeSaved: _lastChangeSaved,
                recordIssue: _recordIssue,
                onSave: canSave && _recordIssue == null
                    ? _saveCurrentProgress
                    : null,
              ),
              const SizedBox(height: IronSpacing.l),
              IronPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const IronIcon(
                          IronIconKind.quest,
                          color: IronColors.accentBright,
                        ),
                        const SizedBox(width: IronSpacing.s),
                        Expanded(
                          child: Text(
                            'MARKET WALK',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        Text(
                          '$completedStops / 3',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ],
                    ),
                    const SizedBox(height: IronSpacing.s),
                    LinearProgressIndicator(
                      value: completedStops / 3,
                      minHeight: 5,
                      backgroundColor: IronColors.surfaceRaised,
                      color: IronColors.accentBright,
                    ),
                    const SizedBox(height: IronSpacing.s),
                    Text(
                      'Explore a meal mix, choose a drink, then finish the '
                      'grocery basket challenge.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: IronSpacing.l),
              _buildMealBuilder(context),
              const SizedBox(height: IronSpacing.l),
              _buildHydrationChoice(context),
              const SizedBox(height: IronSpacing.l),
              _buildGroceryChallenge(context),
              const SizedBox(height: IronSpacing.l),
              if (_feedback != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: IronSpacing.l),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      _feedback!,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: IronColors.success,
                      ),
                    ),
                  ),
                ),
              Text(
                'Macro values are rough examples for the listed serving sizes. '
                'Food combinations and drink choices can vary by taste, '
                'access, and context; these estimates are not personal targets '
                'or medical advice.',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: IronColors.textMuted),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMealBuilder(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return IronPanel(
      accent: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('BUILD A MEAL MIX', style: text.titleMedium),
          const SizedBox(height: IronSpacing.xs),
          Text(
            'Try a protein food, an energy food, and produce. This is one '
            'flexible example, not a required formula.',
            style: text.bodyMedium,
          ),
          const SizedBox(height: IronSpacing.l),
          for (final group in MacroFoodGroup.values) ...[
            if (group != MacroFoodGroup.values.first)
              const Divider(height: IronSpacing.xl),
            _FoodGroupPicker(
              group: group,
              selectedFoodId: _progress.mealFoodIds[group],
              onSelected: (foodId) =>
                  _updateProgress(_progress.withMealFood(foodId)),
            ),
          ],
          const Divider(height: IronSpacing.xl),
          FilledButton(
            onPressed:
                !_progress.mealIsBalanced || _progress.mealBuilderComplete
                ? null
                : () => _updateProgress(
                    _progress.completeMealBuilder(),
                    feedback:
                        'Meal mix assembled. The estimate is ready below.',
                  ),
            child: Text(
              _progress.mealBuilderComplete
                  ? 'MEAL MIX ASSEMBLED'
                  : 'ASSEMBLE THIS MEAL',
            ),
          ),
          const Divider(height: IronSpacing.xl),
          SectionLabel(
            _progress.hydrationChoiceId == null
                ? 'APPROXIMATE MEAL MACROS'
                : 'APPROXIMATE MEAL + DRINK MACROS',
          ),
          const SizedBox(height: IronSpacing.m),
          _MacroBreakdown(estimate: _progress.macroEstimate),
          const SizedBox(height: IronSpacing.s),
          Text(
            'Approximate grams per listed serving; portions and preparation '
            'can change the estimate.',
            style: text.bodySmall?.copyWith(color: IronColors.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _buildHydrationChoice(BuildContext context) {
    final selected = _progress.hydrationChoiceId;
    final drink = selected == null
        ? null
        : macroMarketDrinks.firstWhere((item) => item.id == selected);
    final text = Theme.of(context).textTheme;
    return IronPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const IronIcon(
                IronIconKind.hydration,
                color: IronColors.hydration,
              ),
              const SizedBox(width: IronSpacing.s),
              Text('CHOOSE A DRINK', style: text.titleMedium),
            ],
          ),
          const SizedBox(height: IronSpacing.xs),
          Text(
            'Pick an option for this market stop. Different choices can fit '
            'different preferences and situations.',
            style: text.bodyMedium,
          ),
          const SizedBox(height: IronSpacing.m),
          Wrap(
            spacing: IronSpacing.s,
            runSpacing: IronSpacing.s,
            children: [
              for (final option in macroMarketDrinks)
                ChoiceChip(
                  label: Text(option.name),
                  selected: selected == option.id,
                  onSelected: (_) => _updateProgress(
                    _progress.withHydrationChoice(option.id),
                    feedback: '${option.name} selected.',
                  ),
                ),
            ],
          ),
          if (drink != null) ...[
            const SizedBox(height: IronSpacing.m),
            Text(
              '${drink.serving} · ${drink.note}',
              style: text.bodySmall?.copyWith(color: IronColors.textMuted),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildGroceryChallenge(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final selected = _progress.groceryBasketIds.toSet();
    const optionIds = {
      'beans',
      'plain_yogurt',
      'rice',
      'oats',
      'tomato',
      'spinach',
      'banana',
      'nuts',
    };
    final options = macroMarketFoods
        .where((food) => optionIds.contains(food.id))
        .toList();
    return IronPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const IronIcon(
                IronIconKind.interaction,
                color: IronColors.accentBright,
              ),
              const SizedBox(width: IronSpacing.s),
              Expanded(
                child: Text(
                  'GROCERY BASKET CHALLENGE',
                  style: text.titleMedium,
                ),
              ),
              Text(
                '${_progress.groceryBasketIds.length} / 3',
                style: text.titleMedium,
              ),
            ],
          ),
          const SizedBox(height: IronSpacing.xs),
          Text(
            'Pick three different foods across three food groups, including '
            'a fruit or vegetable. There is more than one way to make a varied '
            'basket.',
            style: text.bodyMedium,
          ),
          const SizedBox(height: IronSpacing.m),
          Wrap(
            spacing: IronSpacing.s,
            runSpacing: IronSpacing.s,
            children: [
              for (final food in options)
                FilterChip(
                  label: Text(food.name),
                  selected: selected.contains(food.id),
                  onSelected: _progress.groceryChallengeComplete
                      ? null
                      : (isSelected) {
                          if (!isSelected &&
                              _progress.groceryBasketIds.length == 3) {
                            return;
                          }
                          _updateProgress(_progress.toggleGroceryFood(food.id));
                        },
                ),
            ],
          ),
          const SizedBox(height: IronSpacing.m),
          if (_progress.groceryChallengeComplete)
            Semantics(
              liveRegion: true,
              child: Text(
                'Basket challenge complete. Your choices are saved in the '
                'Macro Market record when a game save is available.',
                style: TextStyle(color: IronColors.success),
              ),
            )
          else if (!_progress.groceryBasketIsReady)
            Text(
              'Choose three items from different groups, including produce.',
              style: text.bodySmall?.copyWith(color: IronColors.textMuted),
            ),
          const SizedBox(height: IronSpacing.s),
          FilledButton.icon(
            onPressed:
                !_progress.groceryBasketIsReady ||
                    _progress.groceryChallengeComplete
                ? null
                : () => _updateProgress(
                    _progress.completeGroceryChallenge(),
                    feedback: 'Basket challenge complete.',
                  ),
            icon: const ExcludeSemantics(child: IronIcon(IronIconKind.basket)),
            label: Text(
              _progress.groceryChallengeComplete
                  ? 'BASKET CHALLENGE COMPLETE'
                  : 'FINISH THE BASKET',
            ),
          ),
        ],
      ),
    );
  }
}

class _SaveStatus extends StatelessWidget {
  const _SaveStatus({
    required this.canSave,
    required this.saveUnavailable,
    required this.lastChangeSaved,
    required this.recordIssue,
    required this.onSave,
  });

  final bool canSave;
  final bool saveUnavailable;
  final bool lastChangeSaved;
  final String? recordIssue;
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final message = saveUnavailable && !canSave
        ? 'The game save is no longer available. Start or continue a game '
              'before saving Macro Market progress.'
        : !canSave
        ? 'No active or existing game save. You can play this market visit, '
              'but its progress will stay on this screen until a game is '
              'started or continued.'
        : recordIssue != null
        ? '$recordIssue This visit will not overwrite it.'
        : lastChangeSaved
        ? 'Macro Market progress saved to your game.'
        : 'Your game is ready to save Macro Market progress.';
    return Semantics(
      liveRegion: true,
      child: IronPanel(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: IronIcon(
                canSave ? IronIconKind.save : IronIconKind.info,
                color: canSave ? IronColors.success : IronColors.fatigue,
              ),
            ),
            const SizedBox(width: IronSpacing.m),
            Expanded(child: Text(message, style: text.bodyMedium)),
            if (canSave && !lastChangeSaved)
              Padding(
                padding: const EdgeInsets.only(left: IronSpacing.s),
                child: OutlinedButton(
                  onPressed: onSave,
                  child: const Text('SAVE'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FoodGroupPicker extends StatelessWidget {
  const _FoodGroupPicker({
    required this.group,
    required this.selectedFoodId,
    required this.onSelected,
  });

  final MacroFoodGroup group;
  final String? selectedFoodId;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final foods = macroMarketFoods.where((food) => food.group == group);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(_groupLabel(group)),
        const SizedBox(height: IronSpacing.s),
        Wrap(
          spacing: IronSpacing.s,
          runSpacing: IronSpacing.s,
          children: [
            for (final food in foods)
              ChoiceChip(
                label: Text(food.name),
                selected: selectedFoodId == food.id,
                onSelected: (_) => onSelected(food.id),
                tooltip:
                    '${food.serving}: about ${food.proteinGrams}g protein, '
                    '${food.carbohydrateGrams}g carbohydrates, '
                    '${food.fatGrams}g fat',
              ),
          ],
        ),
      ],
    );
  }
}

class _MacroBreakdown extends StatelessWidget {
  const _MacroBreakdown({required this.estimate});

  final MacroEstimate estimate;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: _MacroValue(
          label: 'PROTEIN',
          grams: estimate.proteinGrams,
          color: IronColors.press,
        ),
      ),
      Expanded(
        child: _MacroValue(
          label: 'CARBS',
          grams: estimate.carbohydrateGrams,
          color: IronColors.accentBright,
        ),
      ),
      Expanded(
        child: _MacroValue(
          label: 'FAT',
          grams: estimate.fatGrams,
          color: IronColors.isolation,
        ),
      ),
    ],
  );
}

class _MacroValue extends StatelessWidget {
  const _MacroValue({
    required this.label,
    required this.grams,
    required this.color,
  });

  final String label;
  final int grams;
  final Color color;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$label, approximately $grams grams',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionLabel(label, color: color),
        const SizedBox(height: IronSpacing.xs),
        Text(
          '$grams g',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    ),
  );
}

String _groupLabel(MacroFoodGroup group) => switch (group) {
  MacroFoodGroup.protein => 'PROTEIN FOODS',
  MacroFoodGroup.energy => 'ENERGY FOODS',
  MacroFoodGroup.produce => 'FRUIT & VEGETABLES',
  MacroFoodGroup.fats => 'FATS & OTHER ADD-INS · OPTIONAL',
};
