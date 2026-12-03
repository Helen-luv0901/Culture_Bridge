import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../domain/api_models.dart';
import '../../domain/keys.dart';
import '../core/design_system.dart';
import '../core/layout.dart';
import '../core/loading.dart';
import 'action_pages.dart';
import 'assistant_panel.dart';
import 'post_cards.dart';

/// Home, like a forum's front page: the boards, then students' posts as cards, newest or
/// popular.
class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String _category = 'all';
  String _sort = 'new';
  @override
  Widget build(BuildContext context) {
    final vm = BridgeScope.of(context);
    final filter = _category == 'all' ? null : _category;
    return FlowBody(
      gap: 18,
      children: [
        // What there is to do comes first: the procedures as a timeline, the one the
        // student is in the middle of on top.
        const _Procedures(),
        // Asking opens the assistant.
        Material(
          color: Palette.high,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: Semantics(
            button: true,
            child: FocusInk(
              key: const Key('home-ask'),
              onTap: () => openAssistantFor(context),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 7, 7, 7),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        vm.pair(
                          '有問題？直接問，中英文都行',
                          'Stuck? Ask in English or Chinese',
                        ),
                        style: const TextStyle(
                          fontSize: 15,
                          color: Palette.muted,
                        ),
                      ),
                    ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        color: Palette.moss,
                        shape: BoxShape.circle,
                      ),
                      child: SizedBox.square(
                        dimension: 42,
                        child: Center(
                          child: AppIcon(
                            'send',
                            size: 20,
                            color: Palette.onMoss,
                            strokeWidth: 2,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Semantics(
          header: true,
          headingLevel: 2,
          child: Text(
            vm.pair('大家最近在聊', 'What students are talking about'),
            style: displayStyle(22),
          ),
        ),
        Semantics(
          label: vm.pair('看板', 'Boards'),
          container: true,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final (i, key) in categoryLabels.keys.indexed)
                  if (key != 'official')
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: BoardTile(
                        key: Key('home-board-$key'),
                        tint: Palette.tint(i),
                        icon: boardIcon(key),
                        label: categoryName(vm, key),
                        selected: _category == key,
                        onTap: () => setState(() => _category = key),
                      ),
                    ),
              ],
            ),
          ),
        ),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Semantics(
              label: vm.pair('排序', 'Sort'),
              container: true,
              child: Wrap(
                spacing: 4,
                children: [
                  for (final (value, zh, en) in [
                    ('new', '最新', 'Newest'),
                    ('hot', '熱門', 'Popular'),
                  ])
                    MergeSemantics(
                      child: Semantics(
                        selected: _sort == value,
                        child: TextButton(
                          key: Key('home-sort-$value'),
                          style: TextButton.styleFrom(
                            shape: const StadiumBorder(),
                            backgroundColor: _sort == value
                                ? Palette.high
                                : Colors.transparent,
                            foregroundColor: _sort == value
                                ? Palette.ink
                                : Palette.muted,
                            textStyle: TextStyle(
                              fontFamily: appFont,
                              fontSize: 14,
                              fontWeight: _sort == value
                                  ? FontWeight.w700
                                  : FontWeight.w400,
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                          ),
                          onPressed: () => setState(() => _sort = value),
                          child: Text(vm.pair(zh, en)),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            // Wider screens write from the header's button.
            if (AppLayout.of(context) == AppLayout.phone)
              TextButton(
                key: const Key('home-share'),
                onPressed: () => startSharing(context),
                child: Text(vm.pair('發文', 'Write a post')),
              ),
          ],
        ),
        ResourceView<ExperiencePage>(
          key: ValueKey('home-$_category-$_sort'),
          resource: (vm) => vm.posts(filter, _sort),
          load: (vm) => vm.loadPosts(filter, false, _sort),
          watch: (vm, on) => vm.watchPosts(filter, _sort, on),
          retry: (vm) => vm.loadPosts(
            filter,
            vm.posts(filter, _sort).data?.nextOffset != null,
            _sort,
          ),
          builder: (context, page) => page.items.isEmpty
              ? EmptyNote(
                  title: vm.pair('這個看板還沒有貼文', 'No posts here yet'),
                  body: vm.pair(
                    '遇過相關的事嗎？寫一句話，幫下一位學生。',
                    'Been through something like this? A sentence helps the next student.',
                  ),
                  action: vm.pair('發文', 'Write a post'),
                  onAction: () => startSharing(context),
                )
              : _Feed(page: page, filter: filter, sort: _sort),
        ),
      ],
    );
  }
}

class _Feed extends StatelessWidget {
  const _Feed({required this.page, required this.filter, required this.sort});
  final ExperiencePage page;
  final String? filter;
  final String sort;
  @override
  Widget build(BuildContext context) {
    final vm = BridgeScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PostList(items: page.items),
        if (page.nextOffset != null)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: OutlinedButton(
              onPressed: vm.posts(filter, sort).loading
                  ? null
                  : () => vm.loadPosts(filter, true, sort),
              child: Text(vm.t('loadMore')),
            ),
          ),
      ],
    );
  }
}

/// The procedures on Home, as a day planner draws a day: one coloured pill per procedure,
/// joined by a line, the one in progress first and taller, a round check at the end of
/// each row.
class _Procedures extends StatelessWidget {
  const _Procedures();

  /// Rows shown on Home; the rest are one tap away.
  static const _shown = 5;
  @override
  Widget build(BuildContext context) {
    final vm = BridgeScope.of(context);
    return ResourceView<List<ActionSummary>>(
      resource: (vm) => vm.actions,
      load: (vm) => vm.loadActions(),
      builder: (context, actions) {
        if (actions.isEmpty) return const SizedBox.shrink();
        // Colours and icons stay with the procedure, whatever order the rows are in.
        final place = {for (final (i, a) in actions.indexed) a.id: i};
        int rank(ActionSummary a) => vm.procedureProgress(a.id) != null
            ? 0
            : vm.procedureStamped(a.id) != null
            ? 2
            : 1;
        final rows = [...actions]
          ..sort((a, b) {
            final byState = rank(a).compareTo(rank(b));
            return byState != 0
                ? byState
                : place[a.id]!.compareTo(place[b.id]!);
          });
        final shown = rows.take(_shown).toList();
        final done = actions
            .where((a) => vm.procedureStamped(a.id) != null)
            .length;
        return Column(
          key: const Key('home-procedures'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              headingLevel: 2,
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: vm.pair('要辦的手續 ', 'Things to get done ')),
                    TextSpan(
                      text: '$done/${actions.length}',
                      style: const TextStyle(color: Palette.moss),
                    ),
                  ],
                ),
                style: displayStyle(28),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              vm.pair(
                '從官方公告整理，一步一步照著做。',
                'Step by step, put together from official notices.',
              ),
              style: mutedStyle.copyWith(fontSize: 14),
            ),
            const SizedBox(height: 14),
            Sheet(
              padding: const EdgeInsets.fromLTRB(16, 14, 12, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, a) in shown.indexed)
                    _ProcedureStop(
                      action: a,
                      color: Palette.tint(place[a.id]!),
                      first: i == 0,
                      last: i == shown.length - 1,
                    ),
                  if (rows.length > shown.length)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton(
                        key: const Key('home-procedures-all'),
                        onPressed: () => context.go('/faqs'),
                        child: Text(
                          vm.pair(
                            '看全部 ${rows.length} 項',
                            'See all ${rows.length}',
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// The icon for a procedure, from the words in its name.
String procedureIcon(ActionSummary action) {
  final name = '${action.title.zh} ${action.title.en} ${action.slug}'
      .toLowerCase();
  for (final (icon, words) in const [
    ('heart', ['健保', '保險', 'health', 'insurance']),
    ('work', ['工作', '打工', 'work']),
    ('bank', ['銀行', '開戶', '帳戶', 'bank', 'account']),
    ('phone', ['手機', '門號', 'sim', 'phone']),
    ('study', ['報到', '註冊', '學生證', 'enrol', 'registration']),
    ('card', ['居留', '簽證', '證', 'arc', 'permit', 'visa']),
  ]) {
    if (words.any(name.contains)) return icon;
  }
  return 'guide';
}

/// One procedure on the timeline. The whole row opens it.
class _ProcedureStop extends StatelessWidget {
  const _ProcedureStop({
    required this.action,
    required this.color,
    required this.first,
    required this.last,
  });
  final ActionSummary action;
  final Color color;
  final bool first;
  final bool last;
  @override
  Widget build(BuildContext context) {
    final vm = BridgeScope.of(context);
    final progress = vm.procedureProgress(action.id);
    final stamped = vm.procedureStamped(action.id) != null;
    final doing = progress != null;
    final pill = doing ? 76.0 : 46.0;
    final title = action.title.of(vm.english);
    return Semantics(
      button: true,
      label: [
        title,
        if (doing) vm.pair('目前辦理中', 'In progress'),
        if (stamped) vm.pair('已辦理', 'Done'),
      ].join(', '),
      child: FocusInk(
        key: Key(
          doing
              ? 'home-in-progress-${action.id}'
              : 'home-procedure-${action.id}',
        ),
        onTap: () => openProcedure(context, action.id),
        ringRadius: const BorderRadius.all(Radius.circular(Radii.card)),
        child: ExcludeSemantics(
          child: Stack(
            children: [
              // The line that joins the pills: from the row above to the row below.
              if (!(first && last))
                Positioned(
                  left: 21.5,
                  width: 3,
                  top: first ? 30 : 0,
                  bottom: last ? null : 0,
                  height: last ? 30 : null,
                  child: const ColoredBox(color: Palette.oat),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: stamped ? Palette.muted : color,
                        borderRadius: BorderRadius.circular(Radii.pill),
                      ),
                      child: SizedBox(
                        width: 46,
                        height: pill,
                        child: Center(
                          child: AppIcon(
                            procedureIcon(action),
                            size: 23,
                            color: Palette.onMoss,
                            strokeWidth: 1.9,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (doing)
                            Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: vm.pair('目前辦理中', 'In progress'),
                                    style: TextStyle(
                                      color: color,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  TextSpan(
                                    text: vm.pair(
                                      '・已完成 ${progress.done.length} / ${progress.total} 個步驟',
                                      ' · ${progress.done.length} of ${progress.total} steps',
                                    ),
                                  ),
                                ],
                              ),
                              style: mutedStyle,
                            )
                          else
                            Text(
                              stamped
                                  ? vm.pair('已辦理', 'Done')
                                  : vm.pair('官方整理', 'From official notices'),
                              style: mutedStyle,
                            ),
                          const SizedBox(height: 1),
                          Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 17,
                              height: 1.4,
                              fontWeight: FontWeight.w700,
                              color: stamped ? Palette.muted : Palette.ink,
                              decoration: stamped
                                  ? TextDecoration.lineThrough
                                  : TextDecoration.none,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    CheckDot(on: stamped),
                    const SizedBox(width: 4),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
