import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/assistant_panel.dart';
import '../features/explore_page.dart';
import '../../domain/keys.dart';
import '../features/post_cards.dart' show boardTint, categoryName, startSharing;
import 'design_system.dart';
import 'layout.dart';
import 'motion.dart';

/// The frame around every screen. Phone: header and bottom tabs. Tablet portrait: a 76px
/// icon sidebar. Tablet landscape and web: a 232px sidebar and search in the header.
/// The centre column is at most 880px wide; there is no right rail. Four destinations;
/// the assistant is the chat bubble and writing a post is a button, not tabs.
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.child, required this.uri});
  final Widget child;
  final Uri uri;

  static const tabs = ['/', '/faqs', '/explore', '/profile'];
  static const icons = ['home', 'guide', 'boards', 'me'];
  // A feed reads best around 760px; the side menu holds the rest.
  static const maxContentWidth = 760.0;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  /// Posts and questions keep the tab they were opened from highlighted.
  int _lastTab = 0;

  int? get _tabOfPath {
    final path = widget.uri.path;
    if (path == '/') return 0;
    // One question keeps the tab it was opened from (a post's related questions, Saved,
    // Explore search), like a post does; opened directly, it belongs to Q&A (initState).
    if (path == '/faqs') return 1;
    if (path.startsWith('/explore')) return 2;
    if (path.startsWith('/profile')) return 3;
    return null;
  }

  int get _index => _tabOfPath ?? _lastTab;

  bool get _onShare => widget.uri.path == '/share';

  bool get _isTabRoot =>
      AppShell.tabs.contains(widget.uri.path) || widget.uri.path == '/share';

  @override
  void initState() {
    super.initState();
    // A question or procedure opened directly (a link) belongs to the 問答 tab.
    final path = widget.uri.path;
    _lastTab =
        _tabOfPath ??
        (path.startsWith('/faqs/') || path.startsWith('/actions/') ? 1 : 0);
  }

  @override
  void didUpdateWidget(AppShell old) {
    super.didUpdateWidget(old);
    _lastTab = _tabOfPath ?? _lastTab;
  }

  String _title(BuildContext context, AppLayout layout) {
    final vm = BridgeScope.of(context);
    final path = widget.uri.path;
    final phone = layout == AppLayout.phone;
    if (path == '/') return phone ? 'Culture Bridge' : '';
    // On wider screens the brand and sidebar are already there, so the tabs
    // need no page name beside the brand; phones keep it.
    if (path == '/faqs') return phone ? vm.pair('問答', 'Q&A') : '';
    if (path == '/explore') return phone ? vm.pair('看板', 'Boards') : '';
    if (path == '/share') return phone ? vm.pair('分享', 'Share') : '';
    if (path == '/profile') return phone ? vm.pair('我的', 'Me') : '';
    if (path == '/assistant') return phone ? vm.pair('助理', 'Assistant') : '';
    if (path == '/profile/settings') return vm.pair('設定', 'Settings');
    if (path.startsWith('/experiences')) {
      return vm.pair('學生分享', 'Student post');
    }
    if (path.startsWith('/faqs/')) return vm.pair('官方問答', 'Official Q&A');
    if (path.startsWith('/actions/')) return vm.pair('辦理證件', 'Procedure');
    if (path == '/signin') return vm.t('signIn');
    if (path == '/welcome') return vm.t('profileNames');
    if (path.startsWith('/admin')) return vm.pair('審查與管理', 'Review & admin');
    return '';
  }

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
      return;
    }
    final path = widget.uri.path;
    if (path.startsWith('/profile/')) {
      context.go('/profile');
      return;
    }
    context.go(AppShell.tabs[_index]);
  }

  /// Android's back button or gesture when no page is stacked to go back to: a tab goes
  /// Home and any other page does what the header's back arrow does. Home closes the app.
  void _systemBack(BuildContext context) {
    final path = widget.uri.path;
    if (path == '/') return;
    if (_isTabRoot) {
      context.go('/');
      return;
    }
    _back(context);
  }

  void _goTab(BuildContext context, int i) => context.go(AppShell.tabs[i]);

  void _showNotice(BuildContext context) {
    final vm = BridgeScope.of(context);
    final notice = vm.notice;
    if (notice == null) return;
    // Show one-off messages (published, saved, errors) once, then clear them.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (vm.notice != notice) return;
      vm.notice = null;
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(notice)));
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = BridgeScope.of(context);
    _showNotice(context);
    final layout = AppLayout.of(context);
    final phone = layout == AppLayout.phone;
    // The assistant tab is the chat itself: no bubble or window over it, and a
    // window left open closes (its conversation carries on in the page).
    final onAssistantPage = widget.uri.path == '/assistant';
    if (onAssistantPage && vm.assistantOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (vm.assistantOpen) vm.closeAssistant();
      });
    }
    // The route navigator; each page brings its own scrolling frame (PageFrame).
    final content = Semantics(
      role: SemanticsRole.main,
      container: true,
      child: widget.child,
    );
    final navLabel = vm.pair('主選單', 'Main menu');
    final header = _Header(
      layout: layout,
      title: _title(context, layout),
      showBack: !_isTabRoot,
      onBack: () => _back(context),
      uri: widget.uri,
    );
    final scaffold = Scaffold(
      backgroundColor: Palette.paper,
      body: Stack(
        children: [
          Positioned.fill(
            child: Column(
              children: [
                header,
                Expanded(
                  child: phone
                      ? content
                      // A phone on its side (tablet layout) keeps the menu and the page
                      // clear of the notch and the rounded corners.
                      : SafeArea(
                          top: false,
                          bottom: false,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Semantics(
                                role: SemanticsRole.navigation,
                                container: true,
                                label: navLabel,
                                child: _Sidebar(
                                  compact: layout == AppLayout.tablet,
                                  index: _index,
                                  onTap: (i) => _goTab(context, i),
                                  uri: widget.uri,
                                ),
                              ),
                              Expanded(child: content),
                            ],
                          ),
                        ),
                ),
              ],
            ),
          ),
          // Phone: the panel covers the page, so the bubble hides. Elsewhere it toggles.
          // Phones also leave it off posts, questions and the share form, where it sat
          // over Send and the answer; the tabs still have it.
          if (!onAssistantPage &&
              !(phone && (vm.assistantOpen || !_isTabRoot || _onShare)))
            Positioned(
              right: phone ? 16 : 28,
              bottom: phone ? 16 : 28,
              child: const AssistantBubble(),
            ),
        ],
      ),
      bottomNavigationBar: phone
          ? Semantics(
              role: SemanticsRole.navigation,
              container: true,
              label: navLabel,
              child: _BottomTabs(
                index: _index,
                onTap: (i) => _goTab(context, i),
              ),
            )
          : null,
    );
    // The assistant sits above everything, the phone's tab bar included; back closes it.
    // With nothing stacked to go back to, back leaves the app only from Home.
    return PopScope(
      canPop: !vm.assistantOpen && widget.uri.path == '/',
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (vm.assistantOpen) return vm.closeAssistant();
        _systemBack(context);
      },
      child: Stack(
        children: [
          Positioned.fill(child: scaffold),
          // It slides (phone) or grows (wider screens) in, and out before it goes.
          if (!onAssistantPage)
            Positioned.fill(
              child: AnimatedPresence(
                visible: vm.assistantOpen,
                enter: phone ? Motion.sheetIn : Motion.windowIn,
                exit: phone ? Motion.sheetOut : Motion.windowOut,
                builder: (context, animation) => Stack(
                  children: [
                    AssistantOverlay(
                      uri: widget.uri,
                      onNavigate: (path) => context.push(path),
                      animation: animation,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Tabs whose page starts with its own PageTitle.
const _ownTitle = {'/faqs', '/share'};

/// The tab's name, for the h1 when the header shows none.
String _pageName(BuildContext context, Uri uri) {
  final vm = BridgeScope.of(context);
  return switch (uri.path) {
    '/explore' => vm.pair('看板', 'Boards'),
    '/profile' => vm.pair('我的', 'Me'),
    _ => vm.pair('Culture Bridge 首頁', 'Culture Bridge home'),
  };
}

class _Header extends StatelessWidget {
  const _Header({
    required this.layout,
    required this.title,
    required this.showBack,
    required this.onBack,
    required this.uri,
  });
  final AppLayout layout;
  final String title;
  final bool showBack;
  final VoidCallback onBack;
  final Uri uri;

  @override
  Widget build(BuildContext context) {
    final vm = BridgeScope.of(context);
    final phone = layout == AppLayout.phone;
    final onExplore = uri.path == '/explore';
    // The page's name is its h1, unless the page has its own title (PageTitle) or is
    // a post or question (those titles are the h1).
    final nameIsH1 = !showBack && !_ownTitle.contains(uri.path);
    return Material(
      color: Palette.header,
      child: SafeArea(
        bottom: false,
        child: Container(
          height: phone ? 56 : 64,
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Palette.edge)),
          ),
          padding: EdgeInsets.only(
            left: phone ? (showBack ? 4 : 16) : 24,
            right: phone ? 16 : 32,
          ),
          child: Row(
            children: [
              if (!phone) ...[
                // The brand lines up with the 232px sidebar on web.
                ConstrainedBox(
                  constraints: BoxConstraints(
                    minWidth: layout == AppLayout.web ? 184 : 0,
                    maxWidth: layout == AppLayout.web ? 184 : 200,
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    widthFactor: 1,
                    child: InkWell(
                      key: const Key('brand'),
                      onTap: () => context.go('/'),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const _BrandMark(),
                            const SizedBox(width: 10),
                            Flexible(
                              child: Text(
                                'Culture Bridge',
                                maxLines: 1,
                                softWrap: false,
                                overflow: TextOverflow.ellipsis,
                                style: displayStyle(19),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
              ],
              if (showBack)
                IconButton(
                  key: const Key('back'),
                  tooltip: vm.pair('返回', 'Back'),
                  onPressed: onBack,
                  icon: const AppIcon('back'),
                ),
              // Wide screens show no page name; screen readers still get one h1.
              if (!phone && title.isEmpty && nameIsH1)
                Semantics(
                  header: true,
                  headingLevel: 1,
                  label: _pageName(context, uri),
                  child: const SizedBox(width: 1, height: 1),
                ),
              if (phone || title.isNotEmpty)
                Expanded(
                  child: Semantics(
                    header: nameIsH1,
                    headingLevel: nameIsH1 ? 1 : null,
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: displayStyle(18),
                    ),
                  ),
                ),
              if (!phone)
                Expanded(
                  flex: title.isEmpty ? 1 : 0,
                  child: Align(
                    // Centred like a forum's search bar when the page has no title.
                    alignment: title.isEmpty
                        ? Alignment.center
                        : AlignmentDirectional.centerEnd,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: title.isEmpty ? 520 : 300,
                      ),
                      child: SearchField(
                        key: const Key('header-search'),
                        compact: true,
                        initial: onExplore
                            ? uri.queryParameters['q'] ?? ''
                            : '',
                        category: onExplore
                            ? uri.queryParameters['cat'] ?? 'all'
                            : 'all',
                      ),
                    ),
                  ),
                ),
              if (!phone) ...[
                const SizedBox(width: 16),
                OutlinedButton.icon(
                  key: const Key('nav-share'),
                  onPressed: () => startSharing(context),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(44, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  icon: const AppIcon('add', size: 18, strokeWidth: 2.2),
                  label: Text(vm.pair('發文', 'Write a post')),
                ),
              ],
              if (phone && !onExplore)
                IconButton(
                  key: const Key('header-search-button'),
                  tooltip: vm.pair('搜尋', 'Search'),
                  onPressed: () => context.go('/explore'),
                  icon: const AppIcon('search', size: 21),
                ),
              SizedBox(width: phone ? 0 : 12),
              const _LanguageToggle(),
            ],
          ),
        ),
      ),
    );
  }
}

/// The team's official logo mark (the purple people and bridge), beside the name.
class _BrandMark extends StatelessWidget {
  const _BrandMark();
  @override
  Widget build(BuildContext context) => const ExcludeSemantics(
    child: Image(
      image: AssetImage('assets/images/logo-mark.png'),
      width: 30,
      height: 30,
      fit: BoxFit.contain,
    ),
  );
}

/// Switches between Chinese and English from any page; it shows the other language.
class _LanguageToggle extends StatelessWidget {
  const _LanguageToggle();
  @override
  Widget build(BuildContext context) {
    final vm = BridgeScope.of(context);
    return TextButton(
      key: const Key('header-language'),
      onPressed: () => vm.setEnglish(!vm.english),
      style: TextButton.styleFrom(
        minimumSize: const Size(44, 44),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        foregroundColor: Palette.ink,
      ),
      child: Text(
        vm.english ? '中文' : 'EN',
        semanticsLabel: vm.english ? '切換成中文' : 'Switch to English',
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// One page on the gray ground: it scrolls on its own, centred and at most 880px wide.
class PageFrame extends StatelessWidget {
  const PageFrame({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final padding = switch (AppLayout.of(context)) {
      // Room at the bottom so the chat bubble never covers the last item.
      AppLayout.phone => const EdgeInsets.fromLTRB(16, 14, 16, 88),
      AppLayout.tablet => const EdgeInsets.fromLTRB(28, 24, 28, 96),
      AppLayout.web => const EdgeInsets.fromLTRB(32, 28, 32, 96),
    };
    Widget page(Widget content) => SingleChildScrollView(
      padding: padding,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppShell.maxContentWidth),
          child: content,
        ),
      ),
    );
    return NotebookBackground(child: page(child));
  }
}

List<String> _navLabels(BuildContext context) {
  final vm = BridgeScope.of(context);
  return [
    vm.pair('首頁', 'Home'),
    vm.pair('問答', 'Q&A'),
    vm.pair('看板', 'Boards'),
    vm.pair('我的', 'Me'),
  ];
}

// The sidebar's sliding selection is adapted from:
// From Uiverse.io by Yaya12085 - https://uiverse.io/Yaya12085/orange-eagle-19
// MIT License, Copyright (c) Yaya12085 (Yaya Mohamed)
//
// As there: one coloured block sits behind the options and slides (.15s ease) to the
// chosen one, whose label turns white. Here the options run down the sidebar, so the
// block moves vertically, and it is measured from the chosen row instead of a fixed third.
class _Sidebar extends StatefulWidget {
  const _Sidebar({
    required this.compact,
    required this.index,
    required this.onTap,
    required this.uri,
  });

  /// Tablet portrait: icons with small labels in a 76px rail.
  final bool compact;
  final int index;
  final ValueChanged<int> onTap;
  final Uri uri;
  @override
  State<_Sidebar> createState() => _SidebarState();
}

class _SidebarState extends State<_Sidebar> {
  final _stack = GlobalKey();
  final _rows = <String, GlobalKey>{};
  Rect? _chosen;

  GlobalKey _row(String id) => _rows.putIfAbsent(id, GlobalKey.new);

  /// Where the chosen row sits inside the list, read after layout.
  void _measure(String? id) {
    final box = id == null
        ? null
        : _rows[id]?.currentContext?.findRenderObject() as RenderBox?;
    final stack = _stack.currentContext?.findRenderObject() as RenderBox?;
    final rect = box == null || stack == null || !box.hasSize
        ? null
        : box.localToGlobal(Offset.zero, ancestor: stack) & box.size;
    if (rect != _chosen && mounted) setState(() => _chosen = rect);
  }

  @override
  Widget build(BuildContext context) {
    final vm = BridgeScope.of(context);
    final labels = _navLabels(context);
    final compact = widget.compact;
    final uri = widget.uri;
    final board = uri.path == '/explore' ? uri.queryParameters['cat'] : null;
    final chosenId = board != null ? 'board-$board' : 'nav-${widget.index}';
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure(chosenId));
    final chosen = _chosen;
    return Container(
      key: const Key('desktop-navigation'),
      width: compact ? 76 : 232,
      decoration: const BoxDecoration(
        color: Palette.header,
        border: Border(right: BorderSide(color: Palette.edge)),
      ),
      // Short landscape screens with large text scroll the menu instead of clipping it.
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          vertical: compact ? 16 : 20,
          horizontal: compact ? 10 : 12,
        ),
        child: Stack(
          key: _stack,
          children: [
            if (chosen != null)
              AnimatedPositioned(
                key: const Key('side-selection'),
                duration: const Duration(milliseconds: 150),
                curve: Curves.ease,
                left: chosen.left,
                top: chosen.top,
                width: chosen.width,
                height: chosen.height,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    color: Palette.moss,
                    borderRadius: BorderRadius.all(Radius.circular(10)),
                  ),
                ),
              ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (int i = 0; i < AppShell.tabs.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: KeyedSubtree(
                      key: _row('nav-$i'),
                      child: _SidebarItem(
                        key: Key('nav-$i'),
                        icon: AppShell.icons[i],
                        label: labels[i],
                        selected: widget.index == i && board == null,
                        compact: compact,
                        onTap: () => widget.onTap(i),
                      ),
                    ),
                  ),
                if (!compact) ...[
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    child: Divider(height: 1),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
                    child: Semantics(
                      header: true,
                      child: Text(
                        vm.pair('所有看板', 'All boards'),
                        style: labelStyle,
                      ),
                    ),
                  ),
                  for (final key in categoryLabels.keys)
                    if (key != 'all' && key != 'official')
                      KeyedSubtree(
                        key: _row('board-$key'),
                        child: _BoardItem(
                          key: Key('side-board-$key'),
                          icon: boardIcon(key),
                          tint: boardTint(key),
                          label: categoryName(vm, key),
                          selected: board == key,
                          onTap: () => context.go('/explore?cat=$key'),
                        ),
                      ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  const _SidebarItem({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.compact,
    required this.onTap,
  });
  final String icon;
  final String label;
  final bool selected;
  final bool compact;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    // The page you are on is a purple row with white on it; the rest stay quiet.
    final color = selected ? Palette.onMoss : Palette.muted;
    final weight = selected ? FontWeight.w700 : FontWeight.w400;
    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: FocusInk(
          customBorder: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          ringRadius: const BorderRadius.all(Radius.circular(10)),
          onTap: onTap,
          inkColor: Palette.moss,
          child: ExcludeSemantics(
            child: compact
                ? ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 56,
                      maxWidth: 56,
                      minHeight: 56,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AppIcon(icon, color: color),
                        Text(
                          label,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11,
                            height: 1.3,
                            color: color,
                            fontWeight: weight,
                          ),
                        ),
                      ],
                    ),
                  )
                : ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 44),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      child: Row(
                        children: [
                          AppIcon(
                            icon,
                            size: 20,
                            color: color,
                            strokeWidth: selected ? 2.2 : 1.7,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              label,
                              style: TextStyle(
                                fontSize: 15,
                                color: selected ? Palette.onMoss : Palette.ink,
                                fontWeight: weight,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

/// A board in the side menu; it opens Explore on that board.
class _BoardItem extends StatelessWidget {
  const _BoardItem({
    super.key,
    required this.icon,
    required this.tint,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String icon;
  final Color tint;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: true,
    label: label,
    child: Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: FocusInk(
        customBorder: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        ringRadius: const BorderRadius.all(Radius.circular(10)),
        onTap: onTap,
        inkColor: Palette.moss,
        child: ExcludeSemantics(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  AppIcon(
                    icon,
                    size: 19,
                    color: selected ? Palette.onMoss : tint,
                    strokeWidth: 2,
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 14,
                        color: selected ? Palette.onMoss : Palette.ink,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// The box a tab's icon sits in; the sliding highlight lines up with it.
class AppIconSlot extends StatelessWidget {
  const AppIconSlot({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
    child: child,
  );
}

/// The write button is round.
const _shareArch = BorderRadius.all(Radius.circular(Radii.pill));

class _BottomTabs extends StatefulWidget {
  const _BottomTabs({required this.index, required this.onTap});

  /// Low like other phone apps' tab bars; each tab is still well over 44px to tap.
  static const height = 56.0;
  final int index;
  final ValueChanged<int> onTap;
  @override
  State<_BottomTabs> createState() => _BottomTabsState();
}

class _BottomTabsState extends State<_BottomTabs>
    with SingleTickerProviderStateMixin {
  final _bar = GlobalKey();
  final _slots = List.generate(4, (_) => GlobalKey());

  /// Straight over on one side of 發文; across it, off one edge and in at the other.
  static const _slide = Duration(milliseconds: 280);
  static const _wrap = Duration(milliseconds: 400);
  late final _motion = AnimationController(vsync: this, duration: _slide);

  /// The highlight moves from [_from] to [_to] (the current tab's icon, in the bar).
  Rect? _from;
  Rect? _to;
  int? _toIndex;

  /// Which way it leaves when it wraps: -1 out the left edge, 1 out the right.
  int _wrapOut = 0;
  double _barWidth = 0;

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  /// Tabs 0 and 1 sit left of 發文, 2 and 3 right of it.
  static bool _leftOfShare(int i) => i < 2;

  /// Where the highlight is drawn now.
  Rect? get _shown {
    final from = _from, to = _to;
    if (to == null) return null;
    if (from == null || _motion.isCompleted || _motion.isDismissed) return to;
    final t = _motion.value;
    if (_wrapOut == 0) return Rect.lerp(from, to, Motion.easeOut.transform(t));
    // First half: speed up out of one edge; second half: come in at the other and settle.
    if (t < 0.5) {
      final out = _wrapOut < 0 ? -from.width : _barWidth;
      final p = Curves.easeIn.transform(t / 0.5);
      return from.translate((out - from.left) * p, 0);
    }
    final enter = _wrapOut < 0 ? _barWidth : -to.width;
    final p = Motion.easeOut.transform((t - 0.5) / 0.5);
    return Rect.fromLTWH(
      enter + (to.left - enter) * p,
      to.top,
      to.width,
      to.height,
    );
  }

  /// Measure the current tab's icon after layout (large text moves it), and move the
  /// highlight there if it changed.
  void _measure() {
    if (!mounted) return;
    final bar = _bar.currentContext?.findRenderObject() as RenderBox?;
    final slot =
        _slots[widget.index].currentContext?.findRenderObject() as RenderBox?;
    if (bar == null || slot == null || !bar.hasSize || !slot.hasSize) return;
    final rect = slot.localToGlobal(Offset.zero, ancestor: bar) & slot.size;
    if (rect == _to) return;
    final previous = _toIndex;
    final moved = previous != null && previous != widget.index;
    setState(() {
      _barWidth = bar.size.width;
      if (!moved || _to == null || Motion.reduced(context)) {
        // First paint, a resize or larger text, or less motion: just be there.
        _from = null;
        _to = rect;
        _toIndex = widget.index;
        _motion.value = 1;
        return;
      }
      _from = _shown;
      _to = rect;
      _toIndex = widget.index;
      _wrapOut = _leftOfShare(previous) == _leftOfShare(widget.index)
          ? 0
          : _leftOfShare(previous)
          ? -1
          : 1;
      _motion.duration = _wrapOut == 0 ? _slide : _wrap;
      _motion.forward(from: 0);
    });
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
    final index = widget.index;
    final onTap = widget.onTap;
    const height = _BottomTabs.height;
    final vm = BridgeScope.of(context);
    final labels = _navLabels(context);
    Widget tab(int i) {
      final on = index == i;
      return Expanded(
        child: Semantics(
          selected: on,
          button: true,
          label: labels[i],
          child: InkWell(
            key: Key('nav-$i'),
            onTap: () => onTap(i),
            child: ExcludeSemantics(
              // Grows with large text instead of clipping the label.
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: height),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // The current tab's icon sits on a pill (drawn once, below, so it
                    // can slide from tab to tab), not only darker.
                    AppIconSlot(
                      key: _slots[i],
                      child: AppIcon(
                        AppShell.icons[i],
                        size: 22,
                        color: on ? Palette.moss : Palette.muted,
                        strokeWidth: on ? 2.3 : 1.7,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      labels[i],
                      style: TextStyle(
                        fontSize: 11,
                        height: 1.2,
                        color: on ? Palette.ink : Palette.muted,
                        // Regular for both: at 11px the bold strokes rasterise so thin
                        // on Linux that the label measures as low contrast. The pill
                        // and the darker ink mark the current tab.
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Material(
      key: const Key('mobile-navigation'),
      color: Palette.paper,
      child: SafeArea(
        top: false,
        child: Container(
          margin: const EdgeInsets.fromLTRB(14, 4, 14, 8),
          clipBehavior: Clip.antiAlias,
          decoration: const BoxDecoration(
            color: Palette.nav,
            borderRadius: BorderRadius.all(Radius.circular(30)),
            boxShadow: [
              BoxShadow(
                color: Color(0x1F111114),
                blurRadius: 24,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Stack(
            key: _bar,
            children: [
              if (_to != null)
                AnimatedBuilder(
                  animation: _motion,
                  builder: (context, child) =>
                      Positioned.fromRect(rect: _shown!, child: child!),
                  // The current tab's icon sits on a pale pill (it slides from tab to tab):
                  // drawn inside the icon's own box, so it is always centred on it.
                  child: const IgnorePointer(
                    child: DecoratedBox(
                      key: Key('nav-indicator'),
                      decoration: BoxDecoration(
                        color: Palette.paleMoss,
                        borderRadius: BorderRadius.all(
                          Radius.circular(Radii.pill),
                        ),
                      ),
                    ),
                  ),
                ),
              Row(
                children: [
                  tab(0),
                  tab(1),
                  // Writing a post sits in the middle, like a forum app's ＋.
                  Expanded(
                    child: SizedBox(
                      height: height,
                      child: Center(
                        child: Semantics(
                          button: true,
                          label: vm.pair('發文', 'Write a post'),
                          child: RaisedEdge(
                            raised: true,
                            radius: _shareArch,
                            child: Material(
                              color: Palette.moss,
                              shape: RoundedRectangleBorder(
                                borderRadius: _shareArch,
                              ),
                              child: InkWell(
                                key: const Key('nav-share'),
                                borderRadius: _shareArch,
                                onTap: () => startSharing(context),
                                child: const ExcludeSemantics(
                                  child: SizedBox(
                                    width: 46,
                                    height: 46,
                                    child: Center(
                                      child: AppIcon(
                                        'add',
                                        size: 22,
                                        color: Palette.onMoss,
                                        strokeWidth: 2.4,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  tab(2),
                  tab(3),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
