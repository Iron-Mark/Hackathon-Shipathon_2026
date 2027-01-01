// Flutter product shell: dependency scope, routing, theme, text scaling.
import 'package:flutter/material.dart';

import '../application/game_session.dart';
import '../domain/content.dart';
import '../features/assets/asset_catalog_screen.dart';
import '../features/codex/codex_screen.dart';
import '../features/districts/arena_screen.dart';
import '../features/districts/cardio_run_screen.dart';
import '../features/districts/macro_market_screen.dart';
import '../features/districts/mobility_temple_screen.dart';
import '../features/districts/recovery_house_screen.dart';
import '../features/districts/strength_yard_screen.dart';
import '../features/game/game_screen.dart';
import '../features/map/map_preview_screen.dart';
import '../features/menu/main_menu_screen.dart';
import '../features/monetization/support_screen.dart';
import '../features/quests/quest_log_screen.dart';
import '../features/session/session_builder_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/training/training_screen.dart';
import '../infrastructure/audio.dart';
import '../infrastructure/gpu_watchdog.dart';
import '../infrastructure/host_bridge.dart';
import '../infrastructure/monetization.dart';
import 'theme.dart';

class Routes {
  static const menu = '/';
  static const game = '/game';
  static const codex = '/codex';
  static const assets = '/assets';
  static const quests = '/quests';
  static const session = '/session';
  static const training = '/training';
  static const map = '/map';
  static const arena = '/arena';
  static const settings = '/settings';
  static const support = '/support';
  static const strengthYard = '/district/strength-yard';
  static const cardioRun = '/district/cardio-run';
  static const mobilityTemple = '/district/mobility-temple';
  static const recoveryHouse = '/district/recovery-house';
  static const macroMarket = '/district/macro-market';
}

/// Provides the application services to the widget tree.
class GameScope extends InheritedWidget {
  const GameScope({
    super.key,
    required this.session,
    required this.monetization,
    required this.audio,
    required this.embed,
    required this.bridge,
    required this.watchdog,
    required super.child,
  });

  final GameSession session;
  final MonetizationService monetization;
  final AudioService audio;
  final EmbedConfig embed;
  final HostBridge bridge;
  final GpuWatchdog watchdog;

  static GameScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<GameScope>()!;

  static GameSession sessionOf(BuildContext context) => of(context).session;

  @override
  bool updateShouldNotify(GameScope old) =>
      old.session != session || old.monetization != monetization;
}

class IronAscentApp extends StatelessWidget {
  IronAscentApp({
    super.key,
    required this.session,
    required this.monetization,
    required this.audio,
    this.embed = const EmbedConfig(),
    HostBridge? bridge,
    GpuWatchdog? watchdog,
  }) : bridge = bridge ?? _NoBridge(),
       watchdog = watchdog ?? createGpuWatchdog();
  final GameSession session;
  final MonetizationService monetization;
  final AudioService audio;
  final EmbedConfig embed;
  final HostBridge bridge;
  final GpuWatchdog watchdog;

  @override
  Widget build(BuildContext context) {
    return GameScope(
      session: session,
      monetization: monetization,
      audio: audio,
      embed: embed,
      bridge: bridge,
      watchdog: watchdog,
      child: ListenableBuilder(
        listenable: session,
        builder: (context, _) => MaterialApp(
          title: 'IRON ASCENT',
          debugShowCheckedModeBanner: false,
          theme: buildIronTheme(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(session.settings.textScale),
            ),
            child: child!,
          ),
          initialRoute: Routes.menu,
          routes: {
            Routes.menu: (_) => const MainMenuScreen(),
            Routes.codex: (_) => const CodexScreen(),
            Routes.assets: (_) => const AssetCatalogScreen(),
            Routes.quests: (_) => const QuestLogScreen(),
            Routes.session: (_) => const SessionBuilderScreen(),
            Routes.map: (_) => const MapPreviewScreen(),
            Routes.arena: (_) => const ArenaScreen(),
            Routes.settings: (_) => const SettingsScreen(),
            Routes.support: (_) => const SupportScreen(),
            Routes.strengthYard: (_) => const StrengthYardScreen(),
            Routes.cardioRun: (_) => const CardioRunScreen(),
            Routes.mobilityTemple: (_) => const MobilityTempleScreen(),
            Routes.recoveryHouse: (_) => const RecoveryHouseScreen(),
            Routes.macroMarket: (_) => const MacroMarketScreen(),
          },
          onGenerateRoute: (settings) {
            if (settings.name == Routes.game) {
              final district = settings.arguments;
              if (district != null && district is! DistrictDefinition) {
                return null;
              }
              return MaterialPageRoute(
                builder: (_) => GameScreen(
                  district: district is DistrictDefinition ? district : null,
                ),
                settings: settings,
              );
            }
            if (settings.name == Routes.training) {
              final exerciseId = settings.arguments as String;
              return MaterialPageRoute(
                builder: (_) => TrainingScreen(exerciseId: exerciseId),
                settings: settings,
              );
            }
            return null;
          },
        ),
      ),
    );
  }
}

class _NoBridge extends HostBridge {
  @override
  void post(String type, [Map<String, Object?> data = const {}]) {}
}
