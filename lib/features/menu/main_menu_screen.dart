import 'package:flutter/material.dart';

import '../../app/app.dart';
import '../../app/theme.dart';
import '../../application/game_session.dart';
import '../shared/icons.dart';
import '../shared/widgets.dart';

class MainMenuScreen extends StatefulWidget {
  const MainMenuScreen({super.key});

  @override
  State<MainMenuScreen> createState() => _MainMenuScreenState();
}

class _MainMenuScreenState extends State<MainMenuScreen> {
  GameSession? _session;
  bool _autoStarted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = GameScope.of(context);
    if (!identical(_session, scope.session)) {
      _session?.removeListener(_onSessionReady);
      _session = scope.session;
    }
    if (!scope.embed.autoResume || _autoStarted) return;
    // Embedded hosts and watchdog reloads skip the title: continue the save
    // or start fresh, once.
    if (scope.session.phase == SessionPhase.menu) {
      _autoStarted = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (!scope.session.continueGame()) scope.session.startNewGame();
        Navigator.of(context).pushNamed(Routes.game);
      });
    } else {
      scope.session.addListener(_onSessionReady);
    }
  }

  void _onSessionReady() {
    final scope = GameScope.of(context);
    if (_autoStarted || scope.session.phase != SessionPhase.menu) return;
    scope.session.removeListener(_onSessionReady);
    _autoStarted = true;
    if (!scope.session.continueGame()) scope.session.startNewGame();
    Navigator.of(context).pushNamed(Routes.game);
  }

  @override
  void dispose() {
    _session?.removeListener(_onSessionReady);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = GameScope.sessionOf(context);
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF23262C), Color(0xFF14161A), Color(0xFF1B1611)],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < IronBreakpoints.compact;
              final intro = _MenuIntro(compact: compact);
              final menu = ListenableBuilder(
                listenable: session,
                builder: (context, _) => _MenuBody(session: session),
              );
              return Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(
                    compact ? IronSpacing.l : IronSpacing.xxl,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: compact ? 420 : 960),
                    child: compact
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              intro,
                              const SizedBox(height: IronSpacing.xxl),
                              menu,
                            ],
                          )
                        : Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(flex: 5, child: intro),
                              const SizedBox(width: IronSpacing.xxl),
                              Expanded(flex: 4, child: menu),
                            ],
                          ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _MenuIntro extends StatelessWidget {
  const _MenuIntro({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final markSize = compact ? 144.0 : 224.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Image.asset(
          'web/icons/Icon-512.png',
          width: markSize,
          height: markSize,
          excludeFromSemantics: true,
        ),
        const SizedBox(height: IronSpacing.xl),
        Container(
          height: 4,
          width: 72,
          decoration: BoxDecoration(
            color: IronColors.accent,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(height: IronSpacing.m),
        Text(
          'IRON\nASCENT',
          style: text.headlineMedium?.copyWith(
            fontSize: compact ? 40 : 56,
            height: 0.96,
            letterSpacing: compact ? 2 : 3.2,
          ),
        ),
        const SizedBox(height: IronSpacing.s),
        Text(
          'Learn fitness by playing it.',
          style: text.bodyLarge?.copyWith(color: IronColors.textMuted),
        ),
      ],
    );
  }
}

class _MenuBody extends StatelessWidget {
  const _MenuBody({required this.session});
  final GameSession session;

  @override
  Widget build(BuildContext context) {
    switch (session.phase) {
      case SessionPhase.loading:
        return const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 220,
              child: LinearProgressIndicator(color: IronColors.accent),
            ),
            SizedBox(height: IronSpacing.m),
            Text('Preparing the gym...'),
          ],
        );
      case SessionPhase.contentError:
        return IronPanel(
          accent: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Exercise data unavailable.'),
              const SizedBox(height: IronSpacing.s),
              Text(
                session.contentError ?? '',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: IronColors.textMuted),
              ),
              const SizedBox(height: IronSpacing.m),
              FilledButton(
                onPressed: session.initialize,
                child: const Text('RETRY'),
              ),
            ],
          ),
        );
      case SessionPhase.menu:
      case SessionPhase.playing:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (session.saveCorrupt || session.saveError != null)
              Padding(
                padding: const EdgeInsets.only(bottom: IronSpacing.m),
                child: IronPanel(
                  accent: true,
                  child: Text(
                    session.saveCorrupt
                        ? 'Your previous save could not be read. New Game '
                              'will start fresh; nothing is deleted until then.'
                        : session.saveError!,
                  ),
                ),
              ),
            if (session.hasExistingSave)
              FilledButton(
                autofocus: true,
                onPressed: () {
                  if (session.continueGame()) {
                    Navigator.of(context).pushNamed(Routes.game);
                  }
                },
                child: const Text('CONTINUE'),
              ),
            if (session.hasExistingSave) const SizedBox(height: IronSpacing.m),
            session.hasExistingSave
                ? OutlinedButton(
                    onPressed: () => _confirmNewGame(context),
                    child: const Text('NEW GAME'),
                  )
                : FilledButton(
                    autofocus: true,
                    onPressed: () => _startNewGame(context),
                    child: const Text('NEW GAME'),
                  ),
            const SizedBox(height: IronSpacing.m),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: IronSpacing.s,
              runSpacing: IronSpacing.s,
              children: [
                OutlinedButton.icon(
                  onPressed: () =>
                      Navigator.of(context).pushNamed(Routes.settings),
                  icon: const ExcludeSemantics(
                    child: IronIcon(IronIconKind.settings, size: 18),
                  ),
                  label: const Text('SETTINGS'),
                ),
                OutlinedButton.icon(
                  onPressed: () =>
                      Navigator.of(context).pushNamed(Routes.assets),
                  icon: const ExcludeSemantics(
                    child: IronIcon(IronIconKind.inventory, size: 18),
                  ),
                  label: const Text('ASSET LIBRARY'),
                ),
              ],
            ),
            const SizedBox(height: IronSpacing.m),
            TextButton(
              onPressed: () => Navigator.of(context).pushNamed(Routes.support),
              child: const Text('SUPPORT / ANTI-MONETIZATION'),
            ),
            const SizedBox(height: IronSpacing.xl),
            Text(
              'First quest: build a chest day.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        );
    }
  }

  void _startNewGame(BuildContext context) {
    session.startNewGame();
    Navigator.of(context).pushNamed(Routes.game);
  }

  Future<void> _confirmNewGame(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('START A NEW GAME?'),
        content: const Text(
          'Your quest, district records, and campaign progress '
          'will be replaced.',
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('KEEP SAVE'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('NEW GAME'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) _startNewGame(context);
  }
}
