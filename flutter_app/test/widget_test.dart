import 'dart:convert';
import 'dart:typed_data';

import 'package:culture_bridge/app.dart';
import 'package:culture_bridge/domain/api_models.dart';
import 'package:culture_bridge/ui/core/design_system.dart';
import 'package:culture_bridge/ui/features/assistant_panel.dart';
import 'package:culture_bridge/ui/features/me_page.dart';
import 'package:culture_bridge/ui/features/post_cards.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<TestApp> mount(
    WidgetTester tester,
    String route,
    Size size, {
    bool signedIn = true,
    Future<void> Function(TestApp app)? before,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final app = TestApp(signedIn: signedIn);
    await before?.call(app);
    await tester.pumpWidget(
      CultureBridgeApp(viewModel: app.vm, initialLocation: route),
    );
    await tester.pumpAndSettle();
    addTearDown(app.vm.dispose);
    return app;
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// Opens the filter menu [menu] and chooses [option].
  Future<void> pick(WidgetTester tester, String menu, String option) async {
    await tap(tester, find.byKey(Key(menu)));
    await tap(tester, find.byKey(Key('$menu-$option')));
  }

  Finder inDialog(String text) =>
      find.descendant(of: find.byType(AlertDialog), matching: find.text(text));

  for (final width in [320.0, 375.0, 820.0, 1180.0, 1440.0]) {
    for (final route in [
      '/',
      '/explore',
      '/explore?cat=official',
      '/explore?cat=food',
      '/explore?q=居留',
      '/share',
      '/profile',
      '/profile?tab=saved',
      '/profile/settings',
      '/signin',
      '/guide/welcome',
      '/official',
      '/experiences/first-rental',
      '/faqs',
      '/faqs/nisa-1070',
      '/faqs/nisa-900',
      '/assistant',
    ]) {
      testWidgets('$route renders without overflow at $width', (tester) async {
        await mount(
          tester,
          route,
          Size(width, 900),
          before: (app) async => app.vm.toggleSavedFaq('nisa-1070'),
        );
        expect(tester.takeException(), isNull);
        expect(
          find.byKey(
            Key(width < 768 ? 'mobile-navigation' : 'desktop-navigation'),
          ),
          findsOneWidget,
        );
      });
    }
  }

  testWidgets('Sidebar is icon-only on tablet portrait and full on web', (
    tester,
  ) async {
    await mount(tester, '/', const Size(820, 1180));
    expect(
      tester.getSize(find.byKey(const Key('desktop-navigation'))).width,
      76,
    );
    expect(find.byKey(const Key('header-search')), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await mount(tester, '/', const Size(1280, 800));
    expect(
      tester.getSize(find.byKey(const Key('desktop-navigation'))).width,
      232,
    );
  });

  testWidgets('Home: posts as a forum list, no procedure checklist', (
    tester,
  ) async {
    await mount(tester, '/', const Size(1280, 2400));
    expect(find.byKey(const Key('post-first-rental')), findsOneWidget);
    expect(find.text('來台第一個月要辦的事'), findsNothing);
    // Official questions are not in the feed.
    expect(find.byKey(const Key('faq-row-nisa-1070')), findsNothing);
    expect(find.byType(OfficialSeal), findsNothing);
    expect(find.byIcon(Icons.verified), findsNothing);
  });

  testWidgets('Home sorts posts by newest or popular', (tester) async {
    final app = await mount(tester, '/', const Size(375, 1600));
    await tap(tester, find.byKey(const Key('home-sort-hot')));
    expect(app.vm.posts(null, 'hot').data, isNotNull);
    expect(find.byKey(const Key('post-first-rental')), findsOneWidget);
  });

  testWidgets('The Q&A tab filters by category and identity, and searches', (
    tester,
  ) async {
    await mount(tester, '/faqs', const Size(375, 1600));
    expect(find.byKey(const Key('faqs-intro')), findsOneWidget);
    expect(find.text('共 3 則'), findsOneWidget);
    for (final id in ['nisa-1070', 'nisa-1001', 'nisa-900']) {
      expect(find.byKey(Key('faq-row-$id')), findsOneWidget);
    }
    // One menu per filter, not a row of chips; the menu shows each category's count.
    expect(find.text('分類：全部'), findsOneWidget);
    expect(find.text('適用身分：所有身分'), findsOneWidget);
    expect(find.byKey(const Key('faq-cat-work')), findsNothing);
    await tap(tester, find.byKey(const Key('faq-cat')));
    expect(find.text('工作'), findsOneWidget);

    await tap(tester, find.byKey(const Key('faq-cat-work')));
    expect(find.text('分類：工作'), findsOneWidget);
    expect(find.text('共 1 則'), findsOneWidget);
    expect(find.byKey(const Key('faq-row-nisa-1001')), findsOneWidget);
    expect(find.byKey(const Key('faq-row-nisa-1070')), findsNothing);

    await pick(tester, 'faq-cat', 'all');
    await pick(tester, 'faq-who', 'mainland');
    expect(find.byKey(const Key('faq-row-nisa-900')), findsOneWidget);
    expect(find.byKey(const Key('faq-row-nisa-1001')), findsNothing);

    await pick(tester, 'faq-who', 'all');
    await tester.enterText(find.byKey(const Key('faq-search')), '延期');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('faq-row-nisa-1070')), findsOneWidget);
    expect(find.byKey(const Key('faq-row-nisa-900')), findsNothing);

    await tester.enterText(find.byKey(const Key('faq-search')), '沒有這個字');
    await tester.pumpAndSettle();
    expect(find.text('沒有符合的問題'), findsOneWidget);
  });

  testWidgets('School admin questions are never listed', (tester) async {
    await mount(tester, '/faqs', const Size(375, 1600));
    expect(find.text('共 3 則'), findsOneWidget);
    expect(find.text('分類：全部'), findsOneWidget);
    await tap(tester, find.byKey(const Key('faq-cat')));
    expect(find.text('簽證與居留'), findsOneWidget);
    await tester.tapAt(Offset.zero); // close the menu
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('faq-row-nisa-800')), findsNothing);
    // Questions with a review carry a label in the list.
    expect(find.byKey(const Key('faq-review-tag-nisa-1001')), findsOneWidget);
    expect(find.text('可能已過時'), findsOneWidget);

    // Not even by searching for it.
    await tester.enterText(find.byKey(const Key('faq-search')), '學校');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('faq-row-nisa-800')), findsNothing);
    expect(find.text('沒有符合的問題'), findsOneWidget);
  });

  testWidgets('A school question opened by link is not shown', (tester) async {
    await mount(tester, '/faqs/nisa-800', const Size(375, 1600));
    expect(find.byKey(const Key('faq-not-shown')), findsOneWidget);
    expect(find.byKey(const Key('faq-answer')), findsNothing);
  });

  testWidgets('An outdated answer warns and links to the newer one', (
    tester,
  ) async {
    final app = await mount(tester, '/faqs/nisa-1001', const Size(375, 1600));
    expect(find.byKey(const Key('faq-review')), findsOneWidget);
    expect(find.text('已有較新的回覆'), findsOneWidget);
    expect(find.text('規定已改，請看較新的回覆。'), findsOneWidget);
    // The notice comes before the answer.
    expect(
      tester.getTopLeft(find.byKey(const Key('faq-review'))).dy,
      lessThan(tester.getTopLeft(find.byKey(const Key('faq-answer'))).dy),
    );
    await tap(tester, find.byKey(const Key('faq-newer')));
    expect(app.vm.isRead('faq:nisa-1070'), isTrue);
    expect(find.text('居留證到期前多久可以申請延期？'), findsOneWidget);
    expect(find.byKey(const Key('faq-review')), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await mount(
      tester,
      '/faqs/nisa-1001',
      const Size(375, 1600),
      before: (app) async => app.vm.setEnglish(true),
    );
    expect(find.text('A newer answer exists'), findsOneWidget);
    expect(find.text('See the newer answer'), findsOneWidget);
  });

  testWidgets('A question opened from a post keeps the tab it came from', (
    tester,
  ) async {
    await mount(tester, '/explore', const Size(375, 2400));
    int tab() =>
        (tester.widget(
              find.byWidgetPredicate(
                (w) => w.runtimeType.toString() == '_BottomTabs',
              ),
            ) as dynamic).index
            as int;
    expect(tab(), 2);
    final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
    router.go('/experiences/professor-see');
    await tester.pumpAndSettle();
    router.go('/faqs/nisa-1070');
    await tester.pumpAndSettle();
    expect(tab(), 2);

    // Opened directly, a question belongs to Q&A.
    await tester.pumpWidget(const SizedBox());
    await mount(tester, '/faqs/nisa-1070', const Size(375, 2400));
    expect(tab(), 1);
  });

  testWidgets(
    'Saved questions that are gone neither count nor leave a blank tab',
    (tester) async {
      await mount(
        tester,
        '/profile?tab=saved',
        const Size(375, 2400),
        signedIn: false,
        before: (app) async {
          app.vm.toggleSavedFaq('nisa-retired'); // no longer in the catalog
          app.vm.toggleSavedFaq('nisa-800'); // school administration
        },
      );
      expect(find.text('還沒有收藏'), findsOneWidget);
      expect(find.byKey(const Key('faq-row-nisa-800')), findsNothing);
    },
  );

  testWidgets('Categories follow the identity filter', (tester) async {
    await mount(tester, '/faqs', const Size(375, 1600));
    await pick(tester, 'faq-who', 'mainland');
    expect(find.text('共 1 則'), findsOneWidget);
    // A category with no question for this identity is not offered.
    await tap(tester, find.byKey(const Key('faq-cat')));
    expect(find.byKey(const Key('faq-cat-work')), findsNothing);
  });

  testWidgets('A post lists related official questions, or none', (
    tester,
  ) async {
    await mount(tester, '/experiences/professor-see', const Size(375, 2400));
    expect(find.byKey(const Key('post-related-faqs')), findsOneWidget);
    expect(find.text('相關官方問答'), findsOneWidget);
    await tap(tester, find.byKey(const Key('faq-row-nisa-1070')));
    expect(find.byKey(const Key('faq-answer')), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await mount(tester, '/experiences/first-rental', const Size(375, 2400));
    expect(find.text('學生分享'), findsWidgets);
    expect(find.byKey(const Key('post-related-faqs')), findsNothing);
  });

  testWidgets('A question shows its answer, source, related posts and saves', (
    tester,
  ) async {
    final app = await mount(tester, '/faqs', const Size(375, 2400));
    await tap(tester, find.byKey(const Key('faq-row-nisa-1070')));
    expect(app.vm.isRead('faq:nisa-1070'), isTrue);
    expect(find.text('居留證到期前多久可以申請延期？'), findsOneWidget);
    // The answer keeps its line breaks.
    expect(
      tester.widget<Text>(find.byKey(const Key('faq-answer'))).data,
      contains('\n'),
    );
    expect(find.textContaining('內政部移民署'), findsWidgets);
    expect(
      find.textContaining('115 年境外生輔導人員研習', findRichText: true),
      findsOneWidget,
    );
    expect(find.byKey(const Key('faq-original')), findsOneWidget);
    // Student posts on the same subject, labelled as personal experience.
    expect(find.byKey(const Key('faq-related-posts')), findsOneWidget);
    expect(find.byKey(const Key('post-professor-see')), findsOneWidget);
    expect(find.textContaining('個人經驗'), findsOneWidget);

    await tap(tester, find.byKey(const Key('save-faq')));
    expect(app.vm.faqSaved('nisa-1070'), isTrue);
    expect(app.preferences.savedFaqs, {'nisa-1070'});
    await tester.pumpWidget(const SizedBox());
    await mount(tester, '/faqs/nisa-1001', const Size(375, 1600));
    // No related posts: no section.
    expect(find.byKey(const Key('faq-related-posts')), findsNothing);
  });

  testWidgets('English shows no question that has only a Chinese answer', (
    tester,
  ) async {
    final app = await mount(tester, '/faqs', const Size(375, 1600));
    expect(find.byKey(const Key('faq-row-nisa-900')), findsOneWidget);
    app.vm.setEnglish(true);
    await tester.pumpAndSettle();
    // nisa-900 has no official English: listed in Chinese mode only.
    expect(find.byKey(const Key('faq-row-nisa-900')), findsNothing);
    expect(find.byKey(const Key('faq-row-nisa-1070')), findsOneWidget);

    // Opened by link in English: no Chinese text, an offer to switch instead.
    await tester.pumpWidget(const SizedBox());
    final linked = await mount(tester, '/faqs/nisa-900', const Size(375, 1600));
    linked.vm.setEnglish(true);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('faq-chinese-only')), findsOneWidget);
    expect(find.byKey(const Key('faq-answer')), findsNothing);
    await tap(tester, find.text('切換成中文'));
    expect(linked.vm.english, isFalse);
    expect(find.byKey(const Key('faq-answer')), findsOneWidget);
  });

  testWidgets('Saved questions are listed under Me › Saved', (tester) async {
    await mount(
      tester,
      '/profile?tab=saved',
      const Size(375, 1600),
      before: (app) async => app.vm.toggleSavedFaq('nisa-1001'),
    );
    expect(find.byKey(const Key('faq-row-nisa-1001')), findsOneWidget);
  });

  testWidgets('Old guide links open the official Q&A', (tester) async {
    for (final route in [
      '/official',
      '/guide/welcome',
      '/guides',
      '/actions',
      '/explore?cat=official',
    ]) {
      await mount(tester, route, const Size(375, 812));
      expect(find.byKey(const Key('faqs-intro')), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('The Q&A tab switches between the official Q&A and procedures', (
    tester,
  ) async {
    final app = await mount(tester, '/faqs', const Size(375, 2400));
    // Page one: the official Q&A, without the procedures.
    expect(find.byKey(const Key('qa-switch')), findsOneWidget);
    expect(find.byKey(const Key('faqs-intro')), findsOneWidget);
    expect(find.byKey(const Key('procedures-section')), findsNothing);
    expect(find.byKey(const Key('faq-search')), findsOneWidget);
    expect(find.byKey(const Key('faq-cat')), findsOneWidget);
    expect(find.byKey(const Key('faq-who')), findsOneWidget);
    expect(find.byKey(const Key('faq-row-nisa-1070')), findsOneWidget);
    expect(
      tester.getTopLeft(find.byKey(const Key('qa-switch-faqs'))).dx,
      lessThan(
        tester.getTopLeft(find.byKey(const Key('qa-switch-procedures'))).dx,
      ),
    );

    // Page two: every procedure, as cards like the questions.
    await tap(tester, find.byKey(const Key('qa-switch-procedures')));
    expect(find.byKey(const Key('procedures-section')), findsOneWidget);
    expect(find.byKey(const Key('faqs-intro')), findsNothing);
    expect(find.byKey(const Key('procedure-row-work-permit')), findsOneWidget);
    expect(find.byKey(const Key('procedure-row-transport')), findsOneWidget);
    expect(find.byKey(const Key('procedures-more')), findsNothing);
    expect(find.textContaining('辦理證件 ·'), findsWidgets);

    // Titles follow the language, and the switch goes back.
    app.vm.setEnglish(true);
    await tester.pumpAndSettle();
    expect(find.text('Step-by-step procedures'), findsOneWidget);
    await tap(tester, find.byKey(const Key('qa-switch-faqs')));
    expect(find.byKey(const Key('faqs-intro')), findsOneWidget);
  });

  testWidgets('A procedure opens with its steps and keeps the Q&A tab', (
    tester,
  ) async {
    await mount(tester, '/faqs?view=procedures', const Size(375, 2400));
    await tap(tester, find.byKey(const Key('procedure-row-arc')));
    expect(find.byKey(const Key('guide-key-facts')), findsOneWidget);
    expect(find.text('步驟'.toUpperCase()), findsOneWidget);
    expect(find.text('先線上預約。'), findsOneWidget);
    expect(find.byKey(const Key('start-action')), findsOneWidget);
    expect(find.textContaining('資料來源（'), findsOneWidget);
    expect(find.text('辦理證件'), findsWidgets); // the header names it
    bool selected(int i) =>
        tester
            .widget<Semantics>(
              find
                  .ancestor(
                    of: find.byKey(Key('nav-$i')),
                    matching: find.byType(Semantics),
                  )
                  .first,
            )
            .properties
            .selected ??
        false;
    expect(selected(1), isTrue);
    expect(selected(0), isFalse);
  });

  testWidgets('Guide steps show English notes in English', (tester) async {
    final app = await mount(tester, '/actions/arc', const Size(1280, 1600));
    expect(find.text('先線上預約。'), findsOneWidget);
    app.vm.setEnglish(true);
    await tester.pumpAndSettle();
    expect(find.text('Book online first.'), findsOneWidget);
    expect(find.text('先線上預約。'), findsNothing);
    // Sources are folded under one line; open, they show English names.
    expect(find.textContaining('Sources ('), findsOneWidget);
    await tap(tester, find.byKey(const Key('guide-sources')));
    expect(find.textContaining('Example Agency'), findsWidgets);
  });

  testWidgets('A procedure lists its related official questions', (
    tester,
  ) async {
    await mount(tester, '/actions/arc', const Size(375, 2400));
    final related = find.byKey(const Key('procedure-related-faqs'));
    expect(related, findsOneWidget);
    expect(find.text('相關官方問答'.toUpperCase()), findsOneWidget);
    expect(
      find.descendant(
        of: related,
        matching: find.byKey(const Key('faq-row-nisa-1070')),
      ),
      findsOneWidget,
    );
    // A school-administration question is never shown.
    expect(find.byKey(const Key('faq-row-nisa-800')), findsNothing);
    await tap(tester, find.byKey(const Key('faq-row-nisa-1070')));
    expect(find.byKey(const Key('faq-answer')), findsOneWidget);
  });

  testWidgets('A procedure without related questions shows no such section', (
    tester,
  ) async {
    await mount(tester, '/actions/bank', const Size(375, 2400));
    expect(find.byKey(const Key('guide-key-facts')), findsOneWidget);
    expect(find.byKey(const Key('procedure-related-faqs')), findsNothing);
  });

  testWidgets('Procedure: documents checklist', (tester) async {
    await mount(tester, '/actions/arc', const Size(375, 2400));
    expect(find.text('已備妥 0 / 2'), findsOneWidget);
    await tap(tester, find.byKey(const Key('document-1')));
    expect(find.text('已備妥 1 / 2'), findsOneWidget);
  });

  testWidgets('我要辦理: in progress on Home, tick every step, finish, stamp', (
    tester,
  ) async {
    await mount(tester, '/actions/arc', const Size(375, 3000));
    // Read only until it is started: no tick boxes, nothing to finish.
    expect(find.byKey(const Key('finish-action')), findsNothing);
    await tap(tester, find.byKey(const Key('start-action')));
    expect(find.byKey(const Key('start-action')), findsNothing);
    // Finish is there but grey until every step is ticked.
    bool canFinish() => tester
        .widget<FilledButton>(find.byKey(const Key('finish-action')))
        .enabled;
    expect(canFinish(), isFalse);

    // It leads Home while it is being done.
    final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
    router.go('/');
    await tester.pumpAndSettle();
    expect(find.textContaining('目前辦理中', findRichText: true), findsOneWidget);
    await tap(tester, find.byKey(const Key('home-in-progress-arc')));
    expect(canFinish(), isFalse);

    // Finish can be pressed only when every step is ticked.
    var steps = 0;
    while (find.byKey(Key('step-$steps')).evaluate().isNotEmpty) {
      expect(canFinish(), isFalse);
      await tap(tester, find.byKey(Key('step-$steps')));
      steps++;
    }
    expect(steps, greaterThan(0));
    await tap(tester, find.byKey(const Key('finish-action')));
    expect(find.byKey(const Key('procedure-stamped')), findsOneWidget);
    expect(find.text('已辦理'), findsOneWidget);

    // Done: it is no longer on Home.
    router.go('/');
    await tester.pumpAndSettle();
    expect(find.textContaining('目前辦理中', findRichText: true), findsNothing);
  });

  testWidgets(
    'A procedure starts on its own page; old progress links open it',
    (tester) async {
      await mount(tester, '/actions/arc', const Size(375, 2400));
      expect(find.text('先線上預約。'), findsOneWidget);
      // 我要辦理 is back, but it keeps the student on this page: the steps get tick boxes.
      expect(find.byKey(const Key('start-action')), findsOneWidget);
      expect(find.text('辦理證件 · 從官方公告整理'), findsOneWidget);
      // An old link to the removed progress page opens the procedure itself.
      GoRouter.of(tester.element(find.byType(Scaffold).first))
          .go('/actions/arc/progress');
      await tester.pumpAndSettle();
      expect(find.text('先線上預約。'), findsOneWidget);
    },
  );

  testWidgets('A whole card opens its post, not just the title', (
    tester,
  ) async {
    await mount(tester, '/', const Size(1280, 2400));
    final post = find.byKey(const Key('post-first-rental'));
    await tester.tapAt(tester.getTopRight(post) + const Offset(-200, 70));
    await tester.pumpAndSettle();
    expect(find.text('學生分享'), findsWidgets);
  });

  testWidgets('Opened questions are dimmed and marked read', (tester) async {
    final app = await mount(tester, '/faqs', const Size(1280, 2400));
    await tap(tester, find.text('在學期間可以打工嗎？').first);
    expect(app.vm.isRead('faq:nisa-1001'), isTrue);
    await tap(tester, find.byKey(const Key('back')));
    expect(find.textContaining('已看過'), findsOneWidget);
  });

  testWidgets('Boards open on a card per board, not on every post', (
    tester,
  ) async {
    await mount(tester, '/explore', const Size(375, 1600));
    for (final key in postCategories) {
      expect(find.byKey(Key('board-card-$key')), findsOneWidget);
    }
    // Official Q&A lives on its own tab, not on a board card.
    expect(find.byKey(const Key('board-card-official')), findsNothing);
    expect(find.byType(StudentPostCard), findsNothing);
    expect(find.byKey(const Key('sort-new')), findsNothing);
    expect(find.text('#夜市'), findsNothing); // no popular tags under the boards

    await tap(tester, find.byKey(const Key('board-card-life')));
    final router = GoRouter.of(
      tester.element(find.byType(StudentPostCard).first),
    );
    expect(router.state.uri.toString(), '/explore?cat=life');
    final shown = tester.widgetList<StudentPostCard>(
      find.byType(StudentPostCard),
    );
    expect(shown, isNotEmpty);
    expect(shown.every((card) => card.item.categoryKey == 'life'), isTrue);
    expect(find.byKey(const Key('sort-new')), findsOneWidget);
    expect(find.byKey(const Key('board-card-culture')), findsNothing);

    await tap(tester, find.byKey(const Key('board-back')));
    expect(find.byKey(const Key('board-card-life')), findsOneWidget);
    expect(find.byType(StudentPostCard), findsNothing);
  });

  testWidgets('Searching from the boards narrows by category', (tester) async {
    await mount(tester, '/explore', const Size(375, 1600));
    await tester.enterText(find.byKey(const Key('explore-search')), 'ARC');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('官方問答'.toUpperCase()), findsOneWidget);
    expect(find.byKey(const Key('faq-row-nisa-1070')), findsOneWidget);
    expect(find.byKey(const Key('ask-assistant')), findsOneWidget);
    expect(find.byKey(const Key('board-card-food')), findsNothing);

    await tap(tester, find.byKey(const Key('cat-food')));
    expect(find.textContaining('找不到'), findsOneWidget);
  });

  testWidgets('A board sorts its posts by newest or popular', (tester) async {
    await mount(tester, '/explore?cat=culture', const Size(1280, 3000));
    List<ExperienceItem> shown() => [
      for (final card in tester.widgetList<StudentPostCard>(
        find.byType(StudentPostCard),
      ))
        card.item,
    ];
    final newest = shown();
    expect(newest.length, greaterThan(1));
    for (var i = 1; i < newest.length; i++) {
      expect(
        newest[i - 1].publishedAt.isBefore(newest[i].publishedAt),
        isFalse,
      );
    }

    await tap(tester, find.byKey(const Key('sort-hot')));
    int heat(ExperienceItem e) => e.experiencedTooCount + 2 * e.commentCount;
    final popular = shown();
    expect(popular.length, newest.length);
    for (var i = 1; i < popular.length; i++) {
      expect(heat(popular[i - 1]), greaterThanOrEqualTo(heat(popular[i])));
    }
    // The order sticks when going back to the boards and into another one.
    await tap(tester, find.byKey(const Key('board-back')));
    await tap(tester, find.byKey(const Key('board-card-life')));
    final life = shown();
    expect(life, isNotEmpty);
    for (var i = 1; i < life.length; i++) {
      expect(heat(life[i - 1]), greaterThanOrEqualTo(heat(life[i])));
    }
  });

  for (final (route, name) in [('/explore', '看板'), ('/profile', '我的')]) {
    testWidgets('$route shows its name in the header on phones only', (
      tester,
    ) async {
      await mount(tester, route, const Size(1280, 900));
      expect(find.text(name), findsOneWidget); // the sidebar
      await tester.pumpWidget(const SizedBox());
      await mount(tester, route, const Size(375, 812));
      expect(find.text(name), findsNWidgets(2)); // header and bottom tab
    });
  }

  testWidgets('Selected chips have readable white labels', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: bridgeTheme(),
        home: Scaffold(
          body: Row(
            children: [
              ChoiceChip(
                label: const Text('流程'),
                selected: true,
                onSelected: (_) {},
              ),
              ChoiceChip(
                label: const Text('檢舉'),
                selected: false,
                onSelected: (_) {},
              ),
            ],
          ),
        ),
      ),
    );
    Color colorOf(String text) => tester
        .renderObject<RenderParagraph>(find.text(text))
        .text
        .style!
        .color!;
    expect(colorOf('流程'), Palette.onMoss);
    expect(colorOf('檢舉'), Palette.ink);
    // The label keeps the app's size (the theme style replaces Material's) and the
    // platform's sans: no decorative family.
    final style = tester
        .renderObject<RenderParagraph>(find.text('檢舉'))
        .text
        .style!;
    expect(style.fontFamily, 'NotoSansTC');
    expect(style.fontSize, 14);
  });

  testWidgets('Pages are plain: no decorative stickers in the margins', (
    tester,
  ) async {
    await mount(tester, '/faqs', const Size(1920, 1200));
    expect(find.byType(Sticker), findsNothing);
  });

  testWidgets('New posts appear on Home without a reload', (tester) async {
    final app = await mount(tester, '/', const Size(1280, 2400));
    expect(find.text('剛發的新貼文'), findsNothing);
    // Someone else publishes while this page is open.
    await app.repository.publishPost(
      title: '剛發的新貼文',
      voice: '測試即時更新。',
      category: 'life',
      tags: const [],
      sourceLocale: 'zh-Hant',
    );
    await app.vm.refreshNewPosts();
    await tester.pumpAndSettle();
    expect(find.text('剛發的新貼文'), findsOneWidget);
    // It goes to the top of the feed, under the pinned official card.
    final fresh = tester.getTopLeft(find.text('剛發的新貼文')).dy;
    final older = tester
        .getTopLeft(find.byKey(const Key('post-first-rental')))
        .dy;
    expect(fresh, lessThan(older));
  });

  testWidgets('Tapping a tag searches for it', (tester) async {
    await mount(tester, '/experiences/first-rental', const Size(1280, 1400));
    await tap(tester, find.text('#居留證'));
    expect(find.text('學生分享'.toUpperCase()), findsOneWidget);
    expect(find.byKey(const Key('post-first-rental')), findsOneWidget);
  });

  testWidgets('Guests are sent to sign in, then back', (tester) async {
    final app = await mount(
      tester,
      '/experiences/first-rental',
      const Size(1280, 1600),
      signedIn: false,
    );
    await tap(tester, find.byKey(const Key('me-too')));
    expect(find.byKey(const Key('dev-name')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('dev-name')), 'mei');
    await tap(tester, find.byKey(const Key('dev-sign-in')));
    expect(app.vm.signedIn, isTrue);
    // First sign-in without names: asked once, can skip.
    expect(find.text('歡迎！要怎麼稱呼你？'), findsOneWidget);
    await tap(tester, find.byKey(const Key('names-later')));
    expect(find.byKey(const Key('me-too')), findsOneWidget);
  });

  testWidgets('Share: required fields, AI tags, publish as written', (
    tester,
  ) async {
    final app = await mount(tester, '/share', const Size(1280, 2000));
    await tap(tester, find.byKey(const Key('publish')));
    expect(find.text('先寫一個標題'), findsOneWidget);
    expect(find.text('先寫內文再發布'), findsOneWidget);
    expect(find.text('選一個分類，大家才找得到'), findsOneWidget);
    expect(app.repository.lastPublish, isNull);

    await tester.enterText(find.byKey(const Key('share-title')), '居留證要先預約');
    await tester.enterText(
      find.byKey(const Key('share-voice')),
      '我以為可以直接去服務站，結果要先線上預約。',
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('＋ #居留證'), findsOneWidget);
    await tap(tester, find.text('＋ #居留證'));
    expect(find.text('✓ #居留證'), findsOneWidget);
    await tap(tester, find.byKey(const Key('share-cat-life')));
    expect(find.text('發布後會長這樣'.toUpperCase()), findsOneWidget);

    await tap(tester, find.byKey(const Key('publish')));
    expect(app.repository.lastPublish, containsPair('title', '居留證要先預約'));
    expect(
      app.repository.lastPublish,
      containsPair('voice', '我以為可以直接去服務站，結果要先線上預約。'),
    );
    expect(app.repository.lastPublish!['tags'], ['#居留證']);
    // Opens the new post: the author's words, not an AI rewrite.
    expect(find.text('居留證要先預約'), findsOneWidget);
    // Only the author's words: no sentence the app adds under the post.
    expect(find.textContaining('未經 AI 改寫'), findsNothing);
    expect(app.vm.draft.isEmpty, isTrue);
  });

  testWidgets('Names set after sign-in sign a published post', (tester) async {
    final app = await mount(
      tester,
      '/share',
      const Size(1280, 2000),
      signedIn: false,
    );
    // Guests are asked to sign in before they can write anything.
    expect(find.byKey(const Key('share-title')), findsNothing);
    await tap(tester, find.text('登入'));
    await tester.enterText(find.byKey(const Key('dev-name')), 'mei');
    await tap(tester, find.byKey(const Key('dev-sign-in')));
    await tester.enterText(find.byKey(const Key('nickname')), '  小  美 ');
    await tap(tester, find.byKey(const Key('save-names')));
    expect(app.repository.nickname, '小 美');
    // Back on Share, now signed in.
    await tester.enterText(find.byKey(const Key('share-title')), '夜市');
    await tester.enterText(find.byKey(const Key('share-voice')), '第一次去夜市。');
    await tap(tester, find.byKey(const Key('share-cat-food')));
    await tap(tester, find.byKey(const Key('post-as-real_name')));
    expect(find.textContaining('先到「我的 › 設定」填寫'), findsOneWidget);
    await tap(tester, find.byKey(const Key('post-as-nickname')));
    await tap(tester, find.byKey(const Key('publish')));
    expect(app.repository.lastPublish!['author_display'], 'nickname');
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('Signed posts show the name, others stay anonymous', (
    tester,
  ) async {
    await mount(
      tester,
      '/experiences/professor-see',
      const Size(1280, 1400),
      before: (app) async => app.repository.signAs('professor-see', '小美'),
    );
    expect(find.textContaining('小美 · '), findsOneWidget);
    expect(find.textContaining('匿名 · '), findsNothing);
  });

  testWidgets('Post: me too, comments with replies and likes', (tester) async {
    final app = await mount(
      tester,
      '/experiences/professor-see',
      const Size(1280, 1800),
    );
    await tap(tester, find.byKey(const Key('me-too')));
    expect(find.text('我也遇過 1'), findsOneWidget);

    await tap(tester, find.byKey(const Key('send-comment')));
    expect(find.text('先寫點什麼再送出'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('comment-box')), '我也是這樣');
    await tap(tester, find.byKey(const Key('send-comment')));
    expect(find.text('我也是這樣'), findsOneWidget);
    await tap(tester, find.text('有同感'));
    expect(find.text('有同感 1'), findsOneWidget);
    await tap(tester, find.text('回覆'));
    expect(find.textContaining('回覆 匿名學生'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('comment-box')), '謝謝');
    await tap(tester, find.byKey(const Key('send-comment')));
    final comments = app.repository.postComments['professor-see']!;
    expect(comments.last.replyToId, comments.first.id);
  });

  testWidgets('Mobile tabs, My page and the language setting', (tester) async {
    await mount(tester, '/', const Size(375, 812));
    // Four destinations; the assistant is the bubble and writing is a button.
    for (final (i, label) in ['首頁', '問答', '看板', '我的'].indexed) {
      expect(
        find.descendant(
          of: find.byKey(Key('nav-$i')),
          matching: find.text(label),
        ),
        findsOneWidget,
      );
    }
    expect(find.byKey(const Key('nav-4')), findsNothing);
    await tap(tester, find.byKey(const Key('nav-1')));
    expect(find.byKey(const Key('faqs-intro')), findsOneWidget);
    await tap(tester, find.byKey(const Key('nav-3')));
    expect(find.text('我的分享'), findsOneWidget);
    expect(find.text('收藏'), findsOneWidget);
    await tap(tester, find.byKey(const Key('open-settings')));
    await tap(tester, find.byKey(const Key('locale-en')));
    expect(find.text('Settings'), findsOneWidget);
  });

  for (final size in [const Size(375, 812), const Size(1280, 900)]) {
    testWidgets('Header switches language at ${size.width}', (tester) async {
      final app = await mount(tester, '/', size);
      expect(find.byKey(const Key('header-language')), findsOneWidget);
      await tap(tester, find.byKey(const Key('header-language')));
      expect(app.vm.english, isTrue);
      expect(find.text('中文'), findsOneWidget);
      await tap(tester, find.byKey(const Key('header-language')));
      expect(app.vm.english, isFalse);
      expect(find.text('EN'), findsOneWidget);
    });
  }

  testWidgets('An unpublished draft on My page continues in Share', (
    tester,
  ) async {
    final app = await mount(
      tester,
      '/profile',
      const Size(375, 1400),
      before: (app) async =>
          app.repository.mine['old-draft'] = const MyExperience(
            id: 'old-draft',
            status: 'draft',
            topicId: 'life_adaptation',
            identityType: 'other',
            originalVoice: '去郵局開戶要帶居留證。',
            latestSummary: null,
            impact: Impact(0, 0, 0, 0),
            title: '郵局開戶',
            category: 'life',
          ),
    );
    expect(find.textContaining('草稿，點標題繼續編輯'), findsOneWidget);
    await tap(tester, find.text('郵局開戶'));
    expect(find.widgetWithText(TextField, '郵局開戶'), findsOneWidget);
    expect(find.widgetWithText(TextField, '去郵局開戶要帶居留證。'), findsOneWidget);

    await tap(tester, find.byKey(const Key('publish')));
    expect(app.repository.lastPublish, containsPair('title', '郵局開戶'));
    // The unpublished copy is gone once it is published.
    expect(app.repository.mine.containsKey('old-draft'), isFalse);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('A draft on My page can be deleted', (tester) async {
    final app = await mount(
      tester,
      '/profile',
      const Size(375, 1400),
      before: (app) async =>
          app.repository.mine['old-draft'] = const MyExperience(
            id: 'old-draft',
            status: 'draft',
            topicId: 'life_adaptation',
            identityType: 'other',
            originalVoice: '文華路的餐廳很好吃。',
            latestSummary: null,
            impact: Impact(0, 0, 0, 0),
            title: '文華路餐廳',
            category: 'food',
          ),
    );
    await tap(tester, find.byKey(const Key('delete-draft-old-draft')));
    expect(find.text('刪除這篇草稿？'), findsOneWidget);
    await tap(tester, find.byKey(const Key('confirm-delete-draft')));
    expect(app.repository.mine.containsKey('old-draft'), isFalse);
    expect(find.text('文華路餐廳'), findsNothing);
  });

  testWidgets('Save a post and find it under My › Saved', (tester) async {
    final app = await mount(
      tester,
      '/experiences/professor-see',
      const Size(1280, 1400),
    );
    await tap(tester, find.byKey(const Key('save-post')));
    expect(app.repository.saved, ['professor-see']);
    expect(find.text('已收藏，在「我的 › 收藏」找得到'), findsOneWidget);
    expect(find.text('已收藏'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await mount(
      tester,
      '/profile?tab=saved',
      const Size(1280, 1600),
      before: (other) => other.repository.setSaved('professor-see', true),
    );
    expect(find.byKey(const Key('post-professor-see')), findsOneWidget);
    await tap(tester, find.byTooltip(RegExp('取消收藏')));
    expect(find.byKey(const Key('post-professor-see')), findsNothing);
    expect(find.text('還沒有收藏'), findsOneWidget);
  });

  testWidgets('Guests are asked to sign in before saving', (tester) async {
    await mount(
      tester,
      '/experiences/professor-see',
      const Size(1280, 1400),
      signedIn: false,
    );
    await tap(tester, find.byKey(const Key('save-post')));
    expect(find.byKey(const Key('dev-name')), findsOneWidget);
  });

  testWidgets('Report and block from a post', (tester) async {
    final app = await mount(
      tester,
      '/experiences/professor-see',
      const Size(1280, 1400),
    );
    await tap(tester, find.byKey(const Key('moderation-menu')));
    await tap(tester, find.text('檢舉').last);
    await tap(tester, find.text('騷擾或霸凌'));
    await tap(tester, inDialog('送出'));
    expect(app.repository.reports, ['professor-see:harassment']);

    await tap(tester, find.byKey(const Key('moderation-menu')));
    await tap(tester, find.text('封鎖這位作者'));
    await tap(tester, inDialog('確認'));
    expect(app.repository.blocked, {'professor-see'});
  });

  testWidgets('Small landscape and 200 percent text remain readable', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await mount(tester, '/profile', const Size(812, 375));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Assistant: greeting, suggestions, official answers and links', (
    tester,
  ) async {
    final app = await mount(tester, '/faqs/nisa-1001', const Size(1280, 900));
    Map<String, String>? screen;
    app.repository.assistantReply = (message) => const AssistantReply(
      conversationId: 'c1',
      text: '依據官方問答（內政部移民署回覆）。',
      cards: [
        AssistantCard(
          type: 'faq',
          id: 'nisa-1070',
          title: '居留證到期前多久可以申請延期？',
          excerpt: '居留期限屆滿前 30 日內申請。',
          category: '簽證與居留',
          agency: '內政部移民署',
          postedOn: '2026-08-03',
        ),
      ],
      screenActions: [ScreenAction('open_faq', 'nisa-1070', null)],
      fallback: false,
    );
    app.repository.onAsk = (s) => screen = s;
    await tap(tester, find.byKey(const Key('assistant-button')));
    expect(find.textContaining('我是 Culture Bridge 助理'), findsOneWidget);
    expect(find.text('居留證要準備什麼？'), findsOneWidget);
    expect(find.textContaining('1990'), findsOneWidget);
    expect(find.text('1990 外國人生活諮詢熱線（免付費，24 小時）'), findsOneWidget);
    expect(find.byKey(const Key('assistant-nisa')), findsOneWidget);
    expect(find.textContaining('教育部外籍生資訊'), findsOneWidget);
    expect(find.textContaining('國際事務處'), findsNothing);
    // Web: a floating window; the bubble stays to close it.
    expect(find.byKey(const Key('assistant-button')), findsOneWidget);

    await tap(tester, find.text('居留證要準備什麼？'));
    expect(app.repository.assistantMessages, ['居留證要準備什麼？']);
    // The question being read goes along with the message.
    expect(screen?['faq_id'], 'nisa-1001');
    // The official answer shows as a card with who answered and when.
    final card = find.byKey(const Key('assistant-post-nisa-1070'));
    expect(card, findsOneWidget);
    expect(
      find.descendant(of: card, matching: find.text('居留證到期前多久可以申請延期？')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: card,
        matching: find.text('官方問答 · 內政部移民署 · 2026-08-03'),
      ),
      findsOneWidget,
    );
    expect(find.text('看這則官方問答 →'), findsOneWidget);
    await tap(tester, card);
    expect(find.byKey(const Key('faq-answer')), findsOneWidget);
    expect(find.text('居留證到期前多久可以申請延期？'), findsWidgets);
  });

  testWidgets('Guests are asked to sign in before using the assistant', (
    tester,
  ) async {
    final app = await mount(tester, '/', const Size(375, 812), signedIn: false);
    // Guests see the panel: the greeting and suggestions, and sign-in instead of the input.
    await tap(tester, find.byKey(const Key('assistant-button')));
    expect(app.vm.assistantOpen, isTrue);
    expect(find.text('居留證要準備什麼？'), findsOneWidget);
    expect(find.byKey(const Key('assistant-input')), findsNothing);
    expect(find.byKey(const Key('assistant-sign-in')), findsOneWidget);

    // A suggestion searches the official Q&A and posts instead of asking.
    await tap(tester, find.text('居留證要準備什麼？'));
    expect(app.vm.assistantOpen, isFalse);
    expect(find.byKey(const Key('ask-assistant')), findsOneWidget);
    expect(app.repository.assistantMessages, isEmpty);

    await tap(tester, find.byKey(const Key('assistant-button')));
    await tap(
      tester,
      find.descendant(
        of: find.byKey(const Key('assistant-sign-in')),
        matching: find.byType(FilledButton),
      ),
    );
    // The panel closes, so the sign-in page is not hidden under it.
    expect(app.vm.assistantOpen, isFalse);
    expect(find.byKey(const Key('assistant-sign-in')), findsNothing);
    expect(find.byKey(const Key('dev-name')), findsOneWidget);
    expect(app.repository.assistantMessages, isEmpty);
  });

  testWidgets('Guests are asked to sign in before sharing', (tester) async {
    await mount(tester, '/', const Size(375, 812), signedIn: false);
    await tap(tester, find.byKey(const Key('home-share')));
    expect(find.text('請先登入'), findsOneWidget);
    expect(find.text('分享經驗需要登入帳號，請先登入後再分享。'), findsOneWidget);
    await tap(tester, find.text('取消'));
    expect(find.byKey(const Key('share-title')), findsNothing);

    await tap(tester, find.byKey(const Key('home-share')));
    await tap(tester, find.byKey(const Key('sign-in-prompt-go')));
    expect(find.byKey(const Key('dev-name')), findsOneWidget);
  });

  testWidgets('A guest opening the share page directly sees sign in first', (
    tester,
  ) async {
    await mount(tester, '/share', const Size(375, 812), signedIn: false);
    expect(find.byKey(const Key('share-sign-in')), findsOneWidget);
    expect(find.byKey(const Key('share-title')), findsNothing);
  });

  testWidgets('Change and remove the profile photo in Settings', (
    tester,
  ) async {
    final app = await mount(tester, '/profile/settings', const Size(375, 1200));
    pickAvatarPhoto = () async => Uint8List.fromList([1, 2, 3]);
    addTearDown(() => pickAvatarPhoto = () async => null);
    expect(find.byKey(const Key('remove-avatar')), findsNothing);

    await tap(tester, find.byKey(const Key('change-avatar')));
    expect(app.repository.uploadedPhotos, [
      base64Encode([1, 2, 3]),
    ]);
    expect(app.vm.profile?.avatarUrl, '/api/avatars/photo-1');
    expect(find.text('大頭貼已更新'), findsOneWidget);

    await tap(tester, find.byKey(const Key('remove-avatar')));
    expect(app.vm.profile?.avatarUrl, isNull);
    expect(find.byKey(const Key('remove-avatar')), findsNothing);
  });

  for (final (layout, size) in [
    ('phone', const Size(375, 812)),
    ('tablet', const Size(1180, 820)),
  ]) {
    testWidgets(
      'Assistant answers show the closest posts, which open ($layout)',
      (tester) async {
        final app = await mount(tester, '/', size);
        app.repository.assistantReply = (message) => const AssistantReply(
          conversationId: 'c1',
          text: '租屋前先看清楚合約。',
          cards: [
            AssistantCard(
              type: 'experience',
              id: 'first-rental',
              title: '第一次在台中租房子',
              reminder: '',
              excerpt: '看房時記得問電費怎麼算……',
              category: 'housing',
            ),
          ],
          screenActions: [],
          fallback: false,
        );
        await tap(tester, find.byKey(const Key('assistant-button')));
        await tester.enterText(find.byType(TextField).last, '租房子要注意什麼？');
        await tester.testTextInput.receiveAction(TextInputAction.send);
        await tester.pumpAndSettle();
        expect(find.text('同學的經驗分享'), findsOneWidget);
        expect(find.text('第一次在台中租房子'), findsOneWidget);

        await tap(tester, find.byKey(const Key('assistant-post-first-rental')));
        // Opening a post closes the chat on every screen, so the post isn't covered.
        expect(app.vm.assistantOpen, isFalse);
        expect(
          find.byKey(const Key('save-post')),
          findsOneWidget,
        ); // on the post's page
      },
    );
  }

  testWidgets('A procedure card from the assistant opens the procedure', (
    tester,
  ) async {
    final app = await mount(tester, '/', const Size(375, 812));
    app.repository.assistantReply = (message) => const AssistantReply(
      conversationId: 'c1',
      text: '可以照著辦理證件的步驟做。',
      cards: [AssistantCard(type: 'procedure', id: 'arc', title: '首次申請居留證')],
      screenActions: [],
      fallback: false,
    );
    await tap(tester, find.byKey(const Key('assistant-button')));
    await tester.enterText(find.byType(TextField).last, '居留證怎麼辦？');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pumpAndSettle();
    expect(find.text('辦理證件'), findsWidgets);
    await tap(tester, find.byKey(const Key('assistant-post-arc')));
    expect(app.vm.assistantOpen, isFalse);
    expect(find.text('先線上預約。'), findsOneWidget); // the procedure's steps
  });

  testWidgets('Assistant on a phone covers the page and hides the bubble', (
    tester,
  ) async {
    final app = await mount(tester, '/', const Size(375, 812));
    await tap(tester, find.byKey(const Key('assistant-button')));
    expect(app.vm.assistantOpen, isTrue);
    expect(find.byKey(const Key('assistant-button')), findsNothing);
    await tap(tester, find.byKey(const Key('assistant-close')));
    expect(find.byKey(const Key('assistant-button')), findsOneWidget);
  });

  testWidgets('The assistant tab opens the chat as a whole page', (
    tester,
  ) async {
    final app = await mount(tester, '/', const Size(375, 812));
    app.repository.assistantReply = (message) => const AssistantReply(
      conversationId: 'c1',
      text: '租屋前先看清楚合約。',
      cards: [
        AssistantCard(
          type: 'experience',
          id: 'first-rental',
          title: '第一次在台中租房子',
          reminder: '',
          excerpt: '看房時記得問電費怎麼算……',
          category: 'housing',
        ),
      ],
      screenActions: [],
      fallback: false,
    );
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go('/assistant');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('assistant-page')), findsOneWidget);
    expect(find.text('居留證要準備什麼？'), findsOneWidget);
    // The page is the chat: no bubble, no close button, nothing over it.
    expect(find.byKey(const Key('assistant-button')), findsNothing);
    expect(find.byKey(const Key('assistant-close')), findsNothing);
    expect(app.vm.assistantOpen, isFalse);

    await tap(tester, find.text('租屋要注意什麼？'));
    expect(app.repository.assistantMessages, ['租屋要注意什麼？']);
    await tap(tester, find.byKey(const Key('assistant-post-first-rental')));
    expect(find.byKey(const Key('save-post')), findsOneWidget);

    // Back on the tab, the conversation is still there.
    await tap(tester, find.byKey(const Key('back')));
    expect(find.byKey(const Key('assistant-page')), findsOneWidget);
    expect(find.text('租屋前先看清楚合約。'), findsOneWidget);
  });

  testWidgets('The bubble chat continues on the assistant page', (
    tester,
  ) async {
    final app = await mount(tester, '/', const Size(1280, 900));
    await tap(tester, find.byKey(const Key('assistant-button')));
    await tap(tester, find.text('怎麼加入健保？'));
    expect(app.repository.assistantMessages, ['怎麼加入健保？']);

    GoRouter.of(tester.element(find.byType(Scaffold).first)).go('/assistant');
    await tester.pumpAndSettle();
    // The floating window closes; the same conversation fills the page.
    expect(app.vm.assistantOpen, isFalse);
    expect(find.byKey(const Key('assistant-button')), findsNothing);
    expect(find.byKey(const Key('assistant-page')), findsOneWidget);
    expect(find.text('怎麼加入健保？'), findsOneWidget);

    await tap(tester, find.byKey(const Key('nav-0')));
    expect(find.byKey(const Key('assistant-button')), findsOneWidget);
    expect(app.vm.assistantOpen, isFalse);
  });

  testWidgets('A guest opening the assistant page directly sees sign in', (
    tester,
  ) async {
    final app = await mount(
      tester,
      '/assistant',
      const Size(375, 812),
      signedIn: false,
    );
    expect(find.byKey(const Key('assistant-sign-in')), findsOneWidget);
    expect(find.byKey(const Key('assistant-input')), findsNothing);
    expect(app.repository.assistantMessages, isEmpty);
  });

  test('Only whitelisted screen actions become routes', () {
    expect(
      screenActionPath(const ScreenAction('open_faq', 'nisa-1070', null)),
      '/faqs/nisa-1070',
    );
    expect(
      screenActionPath(const ScreenAction('open_action', 'arc', null)),
      '/actions/arc',
    );
    // Procedures are not tracked: an older reply's progress link is dropped.
    expect(
      screenActionPath(const ScreenAction('open_progress', 'arc', null)),
      isNull,
    );
    expect(
      screenActionPath(
        const ScreenAction('open_explore', null, 'life_adaptation'),
      ),
      '/explore?cat=life',
    );
    expect(
      screenActionPath(const ScreenAction('open_explore', null, 'food')),
      '/explore?cat=food',
    );
    expect(
      screenActionPath(const ScreenAction('open_admin', 'x', null)),
      isNull,
    );
    expect(
      screenActionPath(const ScreenAction('open_faq', null, null)),
      isNull,
    );
    expect(
      screenActionPath(const ScreenAction('open_faq', '../admin', null)),
      '/faqs/..%2Fadmin',
    );
  });

  testWidgets('Admin console is staff-only', (tester) async {
    await mount(tester, '/admin', const Size(1280, 900));
    expect(find.text('只有審查者與管理者可以使用。'), findsOneWidget);
  });
}
