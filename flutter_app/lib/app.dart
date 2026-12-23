import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'data/features.dart';
import 'data/notes.dart';
import 'screens/account_screen.dart';
import 'screens/animals_screen.dart';
import 'screens/assistant_screen.dart';
import 'screens/buildings_screen.dart';
import 'screens/backup_screen.dart';
import 'screens/calendar_screen.dart';
import 'screens/credits_screen.dart';
import 'screens/crop_planner_screen.dart';
import 'screens/explore_screen.dart';
import 'screens/gift_finder_screen.dart';
import 'screens/home_screen.dart';
import 'screens/item_screen.dart';
import 'screens/note_editor_screen.dart';
import 'screens/notes_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/pending_screen.dart';
import 'screens/pets_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/recipes_screen.dart';
import 'screens/save_progress_screen.dart';
import 'screens/saved_screen.dart';
import 'screens/skills_screen.dart';
import 'screens/villager_screen.dart';
import 'screens/villagers_screen.dart';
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
      home: AnnotatedRegion<SystemUiOverlayStyle>(
        value: systemBars(darkBackground: false),
        child: const Scaffold(body: ValleyBackground(child: AppRouter())),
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

class AccountPage extends AppPage {
  const AccountPage();
}

class VillagerPage extends AppPage {
  const VillagerPage(this.name);
  final String name;
}

/// Quem gosta de um item (nome em inglês, como na wiki).
class ItemPage extends AppPage {
  const ItemPage(this.name);
  final String name;
}

class NotePage extends AppPage {
  const NotePage(this.note);
  final Note note;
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

class _AppRouterState extends State<AppRouter> with WidgetsBindingObserver {
  static const _home = TabPage(AppTab.home);

  List<AppPage> _stack = const [_home];
  final _intro = GlobalKey<OnboardingScreenState>();
  Timer? _exitTimer;

  /// Com o teclado aberto, a barra de abas sai da frente do texto.
  bool _keyboard = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncAssistant());
  }

  /// Ao abrir o app ou voltar do jogo, traz o dia do botão flutuante.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _syncAssistant();
  }

  void _syncAssistant() {
    if (mounted) AppScope.of(context).syncAssistant();
  }

  @override
  void didChangeMetrics() {
    final open = View.of(context).viewInsets.bottom > 0;
    if (open != _keyboard) setState(() => _keyboard = open);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _exitTimer?.cancel();
    super.dispose();
  }

  void _go(AppPage page) => setState(() => _stack = pushPage(_stack, page));
  void _introFinished({required bool openAssistant}) =>
      setState(() => _stack = [_home, if (openAssistant) const FeaturePage(Feature.floatingQuests)]);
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
            // As telas de baixo ficam guardadas: ao voltar, a rolagem, a busca e os filtros continuam iguais.
            for (final (i, p) in _stack.indexed)
              Positioned.fill(
                key: ValueKey((i, p)),
                child: Offstage(
                  offstage: i != _stack.length - 1,
                  child: TickerMode(
                    enabled: i == _stack.length - 1,
                    child: ExcludeFocus(excluding: i != _stack.length - 1, child: _page(state, p)),
                  ),
                ),
              ),
            if (!_keyboard)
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
              child: OnboardingScreen(key: _intro, onFinish: _introFinished),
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

  void _openVillager(String name) => _go(VillagerPage(name));
  void _openItem(String name) => _go(ItemPage(name));

  Widget _page(AppState state, AppPage page) {
    final villager = page is VillagerPage ? state.data.villager(page.name) : null;
    if (villager == null) return _PageScroll(children: _content(state, page));
    return SingleChildScrollView(
      child: VillagerScreen(villager: villager, onBack: _back, onVillager: _openVillager, onItem: _openItem),
    );
  }

  List<Widget> _content(AppState state, AppPage page) => switch (page) {
    TabPage(tab: AppTab.home) => [HomeScreen(onOpen: _open)],
    TabPage(tab: AppTab.explore) => [ExploreScreen(onOpen: _open)],
    TabPage(tab: AppTab.saved) => [SavedScreen(onOpen: _open, onVillager: _openVillager)],
    TabPage(tab: AppTab.profile) => [
      ProfileScreen(
        onOpen: _open,
        onAccount: () => _go(const AccountPage()),
        onCredits: () => _go(const CreditsPage()),
        onReviewIntro: state.reviewIntro,
      ),
    ],
    CreditsPage() => [_bar(), const Panel(children: [CreditsScreen()])],
    AccountPage() => [_bar(), const Panel(children: [AccountScreen()])],
    // Só chega aqui um nome salvo que não existe nos dados.
    VillagerPage(:final name) => [_bar(), PendingScreen(title: name)],
    ItemPage(:final name) => [_bar(), Panel(children: [ItemScreen(name: name, onVillager: _openVillager)])],
    NotePage(:final note) => [
      _bar(text: 'Salvar e voltar'),
      Panel(children: [NoteEditorScreen(note: note, onClose: _back)]),
    ],
    FeaturePage(:final feature) => [
      _bar(
        trailing: FavoriteButton(
          on: state.favoriteFeatures.contains(feature),
          label: feature.title,
          onTap: () => state.toggleFeature(feature),
        ),
      ),
      Panel(children: [_feature(feature)]),
    ],
  };

  Widget _feature(Feature feature) => switch (feature) {
    Feature.calendar => const CalendarScreen(),
    Feature.villagers => VillagersScreen(onVillager: _openVillager),
    Feature.giftFinder => const GiftFinderScreen(),
    Feature.cropPlanner => const CropPlannerScreen(),
    Feature.recipes => const RecipesScreen(),
    Feature.skills => const SkillsScreen(),
    Feature.animals => const AnimalsScreen(),
    Feature.pets => const PetsScreen(),
    Feature.buildings => const BuildingsScreen(),
    Feature.notes => NotesScreen(onNote: (n) => _go(NotePage(n))),
    Feature.saveProgress => const SaveProgressScreen(),
    Feature.backup => BackupScreen(onAccount: () => _go(const AccountPage())),
    Feature.floatingQuests => const AssistantScreen(),
  };

  Widget _bar({Widget? trailing, String text = 'Voltar'}) => Padding(
    padding: const EdgeInsets.only(top: 4, bottom: 8),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [BackPill(onTap: _back, text: text), ?trailing],
    ),
  );
}

/// Página que rola, com as margens do app e espaço para a barra flutuante.
class _PageScroll extends StatelessWidget {
  const _PageScroll({required this.children});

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
