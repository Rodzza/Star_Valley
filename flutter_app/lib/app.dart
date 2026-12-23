import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'data/features.dart';
import 'screens/backup_screen.dart';
import 'screens/calendar_screen.dart';
import 'screens/credits_screen.dart';
import 'screens/explore_screen.dart';
import 'screens/home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/pending_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/save_progress_screen.dart';
import 'screens/saved_screen.dart';
import 'state/app_state.dart';
import 'theme/palette.dart';
import 'theme/styles.dart';
import 'ui/components.dart';
import 'ui/tab_bar.dart';
import 'ui/valley_background.dart';

class StardewNotesApp extends StatelessWidget {
  const StardewNotesApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) => AppScope(
    state: state,
    child: MaterialApp(
      title: 'Stardew Notes',
      debugShowCheckedModeBanner: false,
      theme: appTheme(),
      home: const AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle(
          statusBarColor: Color(0x00000000),
          statusBarIconBrightness: Brightness.dark,
          systemNavigationBarColor: Color(0x00000000),
          systemNavigationBarIconBrightness: Brightness.light,
        ),
        child: Scaffold(body: ValleyBackground(child: AppRouter())),
      ),
    ),
  );
}

sealed class AppPage {
  const AppPage();
}

class TabPage extends AppPage {
  const TabPage(this.tab);
  final AppTab tab;
}

class FeaturePage extends AppPage {
  const FeaturePage(this.feature);
  final Feature feature;
}

class CreditsPage extends AppPage {
  const CreditsPage();
}

/// Retrato tocado em Salvos: a tela de Moradores ainda não foi portada.
class VillagerPage extends AppPage {
  const VillagerPage(this.name);
  final String name;
}

/// Pilha de telas. Abas trocam o topo; telas abertas por cima empilham. Início zera a pilha.
List<AppPage> pushPage(List<AppPage> stack, AppPage page) {
  if (page is TabPage) {
    if (page.tab == AppTab.home) return [page];
    final top = stack.last;
    if (top is TabPage && top.tab != AppTab.home) return [...stack.take(stack.length - 1), page];
  }
  return [...stack, page];
}

/// Tempo para o segundo toque no voltar fechar o app.
const exitWindow = Duration(seconds: 2);

class AppRouter extends StatefulWidget {
  const AppRouter({super.key});

  @override
  State<AppRouter> createState() => _AppRouterState();
}

class _AppRouterState extends State<AppRouter> {
  static const _home = TabPage(AppTab.home);

  List<AppPage> _stack = const [_home];
  final _intro = GlobalKey<OnboardingScreenState>();
  Timer? _exitTimer;

  @override
  void dispose() {
    _exitTimer?.cancel();
    super.dispose();
  }

  void _go(AppPage page) => setState(() => _stack = pushPage(_stack, page));
  void _open(Feature f) => _go(FeaturePage(f));
  void _back() => setState(() => _stack = _stack.length > 1 ? _stack.sublist(0, _stack.length - 1) : const [_home]);

  /// Botão voltar do Android: volta de tela; no Início, o primeiro toque avisa e o segundo fecha.
  void _systemBack() {
    if (AppScope.of(context).introDone) {
      if (_stack.length > 1) return _back();
    } else if (_intro.currentState?.back() ?? false) {
      return;
    }
    if (_exitTimer?.isActive ?? false) {
      SystemNavigator.pop();
      return;
    }
    setState(() => _exitTimer = Timer(exitWindow, () => setState(() {})));
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final page = _stack.last;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _systemBack();
      },
      child: Stack(
        children: [
          if (state.introDone) ...[
            Positioned.fill(child: _PageScroll(key: ObjectKey(page), children: _content(state, page))),
            Positioned(
              left: 14,
              right: 14,
              bottom: 14 + MediaQuery.paddingOf(context).bottom,
              child: Center(
                heightFactor: 1,
                child: ValleyTabBar(current: page is TabPage ? page.tab : null, onGo: (t) => _go(TabPage(t))),
              ),
            ),
          ] else
            Positioned.fill(
              child: OnboardingScreen(key: _intro, onFinish: () => setState(() => _stack = const [_home])),
            ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 100 + MediaQuery.paddingOf(context).bottom,
            child: Center(child: _ExitToast(visible: _exitTimer?.isActive ?? false)),
          ),
        ],
      ),
    );
  }

  List<Widget> _content(AppState state, AppPage page) => switch (page) {
    TabPage(tab: AppTab.home) => [HomeScreen(onOpen: _open)],
    TabPage(tab: AppTab.explore) => [ExploreScreen(onOpen: _open)],
    TabPage(tab: AppTab.saved) => [SavedScreen(onOpen: _open, onVillager: (v) => _go(VillagerPage(v)))],
    TabPage(tab: AppTab.profile) => [
      ProfileScreen(
        onOpen: _open,
        onCredits: () => _go(const CreditsPage()),
        onReviewIntro: state.reviewIntro,
      ),
    ],
    CreditsPage() => [_bar(), const Panel(children: [CreditsScreen()])],
    VillagerPage(:final name) => [_bar(), PendingScreen(title: name)],
    FeaturePage(:final feature) => [
      _bar(
        FavoriteButton(
          on: state.favoriteFeatures.contains(feature),
          label: feature.title,
          onTap: () => state.toggleFeature(feature),
        ),
      ),
      switch (feature) {
        Feature.calendar => const Panel(children: [CalendarScreen()]),
        Feature.saveProgress => const Panel(children: [SaveProgressScreen()]),
        Feature.backup => const Panel(children: [BackupScreen()]),
        _ => PendingScreen(title: feature.title),
      },
    ],
  };

  Widget _bar([Widget? trailing]) => Padding(
    padding: const EdgeInsets.only(top: 4, bottom: 8),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [BackPill(onTap: _back), ?trailing],
    ),
  );
}

/// Página que rola, com as margens do app e espaço para a barra flutuante.
class _PageScroll extends StatelessWidget {
  const _PageScroll({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.paddingOf(context);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16, inset.top > 16 ? inset.top : 16, 16, 112 + inset.bottom),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 528),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
        ),
      ),
    );
  }
}

class _ExitToast extends StatelessWidget {
  const _ExitToast({required this.visible});

  final bool visible;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: AnimatedOpacity(
      opacity: visible ? 1 : 0,
      duration: const Duration(milliseconds: 200),
      child: Semantics(
        liveRegion: visible,
        child: ExcludeSemantics(
          excluding: !visible,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(color: Palette.toast, borderRadius: BorderRadius.circular(999)),
            child: Text(
              'Para sair do app, aperte mais uma vez',
              textAlign: TextAlign.center,
              style: AppText.body.copyWith(fontSize: 14.7, color: Palette.white),
            ),
          ),
        ),
      ),
    ),
  );
}
