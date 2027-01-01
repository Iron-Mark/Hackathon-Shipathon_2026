import 'package:flutter/material.dart';

import '../../app/app.dart';
import '../../app/theme.dart';
import '../../application/game_session.dart';
import '../../data/content_repository.dart';
import '../../domain/content.dart';
import '../shared/icons.dart';
import '../shared/widgets.dart';

class MapPreviewScreen extends StatefulWidget {
  const MapPreviewScreen({super.key});

  @override
  State<MapPreviewScreen> createState() => _MapPreviewScreenState();
}

class _MapPreviewScreenState extends State<MapPreviewScreen> {
  Future<List<DistrictDefinition>>? _districts;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _districts ??= GameScope.sessionOf(context).availableDistricts();
  }

  @override
  Widget build(BuildContext context) {
    final session = GameScope.sessionOf(context);
    final text = Theme.of(context).textTheme;
    return IronScreen(
      title: 'Iron Map',
      subtitle: 'Seven places. One training world.',
      child: FutureBuilder<List<DistrictDefinition>>(
        future: _districts,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Map data could not be loaded: ${snapshot.error}',
                style: text.bodyMedium?.copyWith(color: IronColors.textMuted),
                textAlign: TextAlign.center,
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView.separated(
            itemCount: snapshot.data!.length,
            separatorBuilder: (_, _) => const SizedBox(height: IronSpacing.s),
            itemBuilder: (context, index) {
              final district = snapshot.data![index];
              return _DistrictTile(
                district: district,
                active: district.id == session.activeDistrict.id,
                description: _description(district.id),
                onTap: () => _enterDistrict(context, session, district),
              );
            },
          );
        },
      ),
    );
  }

  String _description(String id) => switch (id) {
    'hypertrophy_gym' => 'Build a balanced chest day.',
    'strength_yard' => 'Plan lifts and track strength progress.',
    'cardio_run' => 'Build interval sessions and pace.',
    'mobility_temple' => 'Check readiness and complete movement flows.',
    'recovery_house' => 'Review fatigue and plan recovery.',
    'macro_market' => 'Build balanced meals and learn nutrition.',
    'arena' => 'Enter local strength and endurance events.',
    _ => 'Explore this district.',
  };

  Future<void> _enterDistrict(
    BuildContext context,
    GameSession session,
    DistrictDefinition district,
  ) async {
    if (!session.isPlaying) {
      if (session.hasExistingSave) {
        session.continueGame();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Start a game before travelling.')),
        );
        return;
      }
    }
    try {
      final active = await session.travelToDistrict(district.id);
      if (!context.mounted) return;
      await Navigator.of(context).pushNamed(Routes.game, arguments: active);
    } on ContentLoadException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('District could not be opened: $error')),
      );
    } on StateError catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Travel failed: ${error.message}')),
      );
    }
  }
}

class _DistrictTile extends StatelessWidget {
  const _DistrictTile({
    required this.district,
    required this.active,
    required this.description,
    required this.onTap,
  });

  final DistrictDefinition district;
  final bool active;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: 'Enter ${district.name}. $description',
      child: IronPanel(
        accent: active,
        padding: EdgeInsets.zero,
        child: InkWell(
          borderRadius: BorderRadius.circular(IronRadius.panel),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(IronSpacing.l),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: active
                        ? IronColors.accent.withValues(alpha: 0.22)
                        : IronColors.surfaceRaised,
                    borderRadius: BorderRadius.circular(IronRadius.small),
                  ),
                  child: ExcludeSemantics(
                    child: IronIcon(
                      _districtIcon(district.id),
                      size: 24,
                      color: active
                          ? IronColors.accentBright
                          : IronColors.textMuted,
                    ),
                  ),
                ),
                const SizedBox(width: IronSpacing.l),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(district.name, style: text.titleMedium),
                      const SizedBox(height: IronSpacing.xs),
                      Text(
                        description,
                        style: text.bodySmall?.copyWith(
                          color: IronColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: IronSpacing.s),
                Text(
                  active ? 'HERE' : 'ENTER',
                  style: text.labelSmall?.copyWith(
                    color: active
                        ? IronColors.success
                        : IronColors.accentBright,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

IronIconKind _districtIcon(String id) => switch (id) {
  'hypertrophy_gym' => IronIconKind.assetEquipment,
  'strength_yard' => IronIconKind.press,
  'cardio_run' => IronIconKind.assetCardio,
  'mobility_temple' => IronIconKind.assetMobility,
  'recovery_house' => IronIconKind.recovery,
  'macro_market' => IronIconKind.assetMarket,
  'arena' => IronIconKind.assetArena,
  _ => IronIconKind.location,
};
