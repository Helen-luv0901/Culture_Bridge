import 'package:flutter/material.dart';

import '../../domain/api_models.dart';
import '../../domain/keys.dart';
import '../../domain/models.dart';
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
      gap: 22,
      children: [
        // What the student is in the middle of comes first.
        for (final entry in vm.proceduresInProgress)
          _InProgress(id: entry.key, progress: entry.value),
        // Asking is the first thing on the page: it opens the assistant.
        Material(
          color: Palette.high,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radii.card),
            side: const BorderSide(color: Palette.oat),
          ),
          clipBehavior: Clip.antiAlias,
          child: Semantics(
            button: true,
            child: FocusInk(
              key: const Key('home-ask'),
              onTap: () => openAssistantFor(context),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 7, 7, 7),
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
                        borderRadius: BorderRadius.all(
                          Radius.circular(Radii.control),
                        ),
                      ),
                      child: SizedBox.square(
                        dimension: 40,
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
          label: vm.pair('看板', 'Boards'),
          container: true,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final key in categoryLabels.keys)
                  if (key != 'official')
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: BoardTile(
                        key: Key('home-board-$key'),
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

/// A procedure the student is doing, at the top of Home: its name and how far along it is.
/// Tapping it opens the procedure.
class _InProgress extends StatelessWidget {
  const _InProgress({required this.id, required this.progress});
  final String id;
  final ProcedureProgress progress;
  @override
  Widget build(BuildContext context) {
    final vm = BridgeScope.of(context);
    final done = progress.done.length, total = progress.total;
    return NoteCard(
      key: Key('home-in-progress-$id'),
      borderColor: Palette.moss,
      onTap: () => openProcedure(context, id),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: Palette.paleMoss,
                    borderRadius: BorderRadius.circular(Radii.pill),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    child: Text(
                      vm.pair('目前辦理中', 'In progress'),
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        fontWeight: FontWeight.w700,
                        color: Palette.mossDeep,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(progress.title(vm.english), style: displayStyle(17)),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(Radii.pill),
                  child: LinearProgressIndicator(
                    value: total == 0 ? 1 : done / total,
                    minHeight: 8,
                    backgroundColor: Palette.paleMoss,
                    color: Palette.moss,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  vm.pair(
                    '已完成 $done / $total 個步驟',
                    '$done of $total steps done',
                  ),
                  style: mutedStyle,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const AppIcon('chevron', size: 18, color: Palette.control),
        ],
      ),
    );
  }
}
