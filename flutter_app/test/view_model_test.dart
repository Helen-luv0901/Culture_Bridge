import 'dart:async';

import 'package:culture_bridge/data/preferences_repository.dart';
import 'package:culture_bridge/domain/api_models.dart';
import 'package:culture_bridge/domain/keys.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Publishing needs a title, text and category, then posts as written',
    () async {
      final app = TestApp();
      addTearDown(app.vm.dispose);
      final (missing, nothing) = await app.vm.publishDraft();
      expect(missing, isNotNull);
      expect(nothing, isNull);
      expect(app.repository.lastPublish, isNull);

      app.vm.updateDraft(title: '  公車要舉手  ', voice: '  第一次等了好久。 ');
      app.vm.updateDraft(category: 'transit');
      app.vm.addCustomTag('公車');
      final (error, item) = await app.vm.publishDraft();
      expect(error, isNull);
      expect(item!.title, '公車要舉手');
      expect(app.repository.lastPublish, containsPair('voice', '第一次等了好久。'));
      expect(app.repository.lastPublish, containsPair('category', 'transit'));
      expect(app.repository.lastPublish!['tags'], ['#公車']);
      expect(app.vm.draft.isEmpty, isTrue);
      expect(app.preferences.draft.title, '');
    },
  );

  test('Custom tags are cleaned, capped and not repeated', () {
    final app = TestApp();
    addTearDown(app.vm.dispose);
    expect(app.vm.addCustomTag('  ##夜 市 '), isNull);
    expect(app.vm.addCustomTag('#夜市'), isNull);
    expect(app.vm.draft.customTags, ['#夜市']);
    expect(app.vm.addCustomTag('   '), isNotNull);
    expect(app.vm.addCustomTag('一二三四五六七八九十十一十二'), isNotNull);
    for (var i = 0; i < 10; i++) {
      app.vm.addCustomTag('tag$i');
    }
    expect(app.vm.draftTags, hasLength(8));
  });

  test('AI tag suggestions follow the text and can be ticked', () async {
    final app = TestApp();
    addTearDown(app.vm.dispose);
    await pumpEventQueue(); // let the test sign-in finish first
    app.vm.updateDraft(voice: '去服務站才知道居留證要先線上預約');
    await app.vm.refreshTagSuggestions();
    expect(app.vm.tagSuggestions, containsAll(['#居留證', '#線上預約']));
    app.vm.toggleChosenTag('#居留證');
    expect(app.vm.draftTags, ['#居留證']);
    app.vm.toggleChosenTag('#居留證');
    expect(app.vm.draftTags, isEmpty);
  });

  test('Tag suggestions failing leaves the draft usable', () async {
    final app = TestApp();
    addTearDown(app.vm.dispose);
    app.repository.aiDown = true;
    app.vm.updateDraft(title: '居留證', voice: '要先線上預約才能去');
    await app.vm.refreshTagSuggestions();
    expect(app.vm.tagSuggestions, isEmpty);
    expect(app.vm.suggestingTags, isFalse);
    expect(app.vm.draft.voice, '要先線上預約才能去');
  });

  test('Categories filter posts and translation follows the reader', () async {
    final app = TestApp();
    addTearDown(app.vm.dispose);
    await pumpEventQueue(); // let the test sign-in finish first
    await app.vm.loadPosts('life');
    final item = app.vm.posts('life').data!.items.single;
    expect(item.id, 'first-rental');
    expect(app.vm.translated(item), isFalse);
    app.vm.setEnglish(true);
    expect(app.vm.translated(item), isTrue);
    expect(item.voice(true), contains('rental'));
    await app.vm.toggleTranslation(item);
    expect(app.vm.translated(item), isFalse);
  });

  test('Official questions load, parse and match searches', () async {
    final app = TestApp();
    addTearDown(app.vm.dispose);
    await app.vm.loadFaqs();
    final catalog = app.vm.faqs.data!;
    expect(catalog.items.first.id, 'nisa-1070');
    expect(catalog.category('work')!.name.of(true), 'Work');
    expect(catalog.items.first.matches('renew ARC'), isTrue);
    expect(catalog.items.first.matches('延期'), isTrue);
    expect(catalog.items.first.matches('打工'), isFalse);
    await app.vm.loadFaq('nisa-404');
    expect(app.vm.faq('nisa-404').error!.code, 'faq_not_found');
    await app.vm.loadFaqPosts('nisa-1070');
    expect(app.vm.faqPosts('nisa-1070').data!.single.id, 'professor-see');
  });

  test('FAQ JSON from the API parses, English falling back to Chinese', () {
    final faq = FaqDetail.fromJson({
      'id': 'nisa-1',
      'category_id': 'visa-arc',
      'identities': ['foreign'],
      'question': {'zh': '問題', 'en': ''},
      'excerpt': {'zh': '摘要', 'en': 'Summary'},
      'posted_on': null,
      'has_english': false,
      'category': {'zh': '簽證', 'en': 'Visas'},
      'answer': {'zh': '第一行\n第二行', 'en': ''},
      'source': {'zh': '', 'en': ''},
      'agency': {'zh': '內政部移民署', 'en': 'National Immigration Agency'},
      'publisher': {'zh': '教育部', 'en': 'Ministry of Education'},
      'url': 'https://www.nisa.moe.gov.tw/faq.new/view/sn/1/menu_sn/13',
    });
    expect(faq.summary.question.of(true), '問題');
    expect(faq.answer.of(true), '第一行\n第二行');
    expect(faq.summary.hasEnglish, isFalse);
    expect(faq.summary.postedOn, isNull);
    // Older responses without audience or review still parse.
    expect(faq.summary.audience, 'student');
    expect(faq.summary.review, isNull);
    final reviewed = FaqSummary.fromJson({
      'id': 'nisa-2',
      'category_id': 'work',
      'question': {'zh': '問', 'en': 'Q'},
      'excerpt': {'zh': '', 'en': ''},
      'audience': 'school',
      'review': {
        'kind': 'superseded',
        'note': {'zh': '已更新', 'en': 'Updated'},
        'superseded_by': 'nisa-3',
      },
    });
    expect(reviewed.forSchool, isTrue);
    expect(reviewed.review!.kind, 'superseded');
    expect(reviewed.review!.note.of(true), 'Updated');
    expect(reviewed.review!.supersededBy, 'nisa-3');
    final reply = AssistantReply.fromJson({
      'conversation_id': 'c1',
      'text': 'ok',
      'cards': [
        {'type': 'action', 'action_id': 'arc', 'title': '首次申請居留證'},
        {
          'type': 'faq',
          'faq_id': 'nisa-1',
          'question': '問題',
          'category': '簽證',
          'answering_agency': '內政部移民署',
          'posted_on': '2026-08-03',
          'excerpt': '摘要',
          'url': 'https://example.test',
        },
        {'type': 'something_new'},
      ],
      'screen_actions': [
        {'type': 'open_faq', 'target_id': 'nisa-1'},
      ],
      'pending_operations': [],
      'fallback': false,
    });
    // Procedure cards and questions; kinds this build doesn't know are left out.
    expect([for (final c in reply.cards) c.type], ['procedure', 'faq']);
    expect(reply.cards.first.id, 'arc');
    expect(reply.cards.first.title, '首次申請居留證');
    expect(reply.cards.last.agency, '內政部移民署');
  });

  test('Reactions update every cached copy', () async {
    final app = TestApp();
    addTearDown(app.vm.dispose);
    await pumpEventQueue(); // let the test sign-in finish first
    await app.vm.loadPosts();
    await app.vm.loadSearch('教授');
    await app.vm.loadExperience('professor-see');
    final item = app.vm.experience('professor-see').data!.item;
    await app.vm.toggleReaction(item, 'experienced_too');
    final listed = app.vm.posts().data!.items.firstWhere(
      (e) => e.id == item.id,
    );
    expect(listed.experiencedTooCount, item.experiencedTooCount + 1);
    expect(
      app.vm.search('教授').data!.experiences.single.experiencedTooCount,
      item.experiencedTooCount + 1,
    );
    expect(
      app.vm.reacted(
        app.vm.experience('professor-see').data!.item,
        'experienced_too',
      ),
      isTrue,
    );
  });

  test('Comments: add, reply, like and delete with replies', () async {
    final app = TestApp();
    addTearDown(app.vm.dispose);
    await pumpEventQueue(); // let the test sign-in finish first
    await app.vm.loadExperience('professor-see');
    expect(await app.vm.addComment('professor-see', '   '), isNotNull);
    expect(await app.vm.addComment('professor-see', '我也是'), isNull);
    final first = app.vm.comments('professor-see').data!.single;
    await app.vm.addComment('professor-see', '謝謝', replyToId: first.id);
    expect(app.vm.comments('professor-see').data, hasLength(2));
    expect(app.vm.experience('professor-see').data!.item.commentCount, 2);

    await app.vm.toggleCommentLike('professor-see', first);
    final liked = app.vm.comments('professor-see').data!.first;
    expect(liked.liked, isTrue);
    expect(liked.likeCount, 1);

    await app.vm.deleteComment('professor-see', liked);
    expect(app.vm.comments('professor-see').data, isEmpty);
    expect(app.vm.experience('professor-see').data!.item.commentCount, 0);
  });

  test('Read posts and saved questions are remembered on the device', () {
    final app = TestApp();
    addTearDown(app.vm.dispose);
    expect(app.vm.isRead('first-rental'), isFalse);
    app.vm.markRead('first-rental');
    expect(app.vm.isRead('first-rental'), isTrue);
    expect(app.preferences.readIds, {'first-rental'});

    app.vm.toggleSavedFaq('nisa-1070');
    expect(app.vm.faqSaved('nisa-1070'), isTrue);
    expect(app.preferences.savedFaqs, {'nisa-1070'});
    app.vm.toggleSavedFaq('nisa-1070');
    expect(app.vm.faqSaved('nisa-1070'), isFalse);
  });

  test('Signing out clears personal data', () async {
    final app = TestApp();
    addTearDown(app.vm.dispose);
    await app.vm.loadProfile();
    await app.vm.loadSaved();
    expect(app.vm.saved.data, isNotNull);
    await app.vm.signOut();
    expect(app.vm.saved.data, isNull);
    expect(app.vm.profile, isNull);
  });

  test('Documents checklist counts what is ready', () {
    final app = TestApp();
    addTearDown(app.vm.dispose);
    app.vm.toggleDocument('arc', 0);
    app.vm.toggleDocument('arc', 1);
    app.vm.toggleDocument('arc', 0);
    expect(app.vm.documentsReady('arc'), 1);
    expect(app.vm.documentReady('arc', 1), isTrue);
  });

  test('A procedure loads its related official questions', () async {
    final app = TestApp();
    addTearDown(app.vm.dispose);
    await app.vm.loadActionFaqs('arc');
    expect(app.vm.actionFaqs('arc').data!.map((f) => f.id), [
      'nisa-1070',
      'nisa-800',
    ]);
    await app.vm.loadActionFaqs('bank');
    expect(app.vm.actionFaqs('bank').data, isEmpty);
  });

  test('Key mapping round-trips', () {
    expect(apiTopic(topicKey('life_adaptation')), 'life_adaptation');
    expect(apiIdentity(identityKey('other')), 'other');
    expect(statusKey('needs_review'), 'needsReview');
    expect(categoryLabels.keys, [
      'all',
      'official',
      'life',
      'food',
      'housing',
      'transit',
      'study',
      'culture',
      'difference',
    ]);
  });

  test(
    'A response the app cannot read shows an error, not a spinner',
    () async {
      final app = TestApp();
      addTearDown(app.vm.dispose);
      final reported = <Object>[];
      final previous = FlutterError.onError;
      FlutterError.onError = (details) => reported.add(details.exception);
      addTearDown(() => FlutterError.onError = previous);
      app.repository.popularTagsError = const FormatException('not a list');

      await app.vm.loadPopularTags();
      expect(app.vm.popularTags.loading, isFalse);
      expect(app.vm.popularTags.error?.code, 'bad_response');
      expect(reported, hasLength(1));

      app.repository.popularTagsError = null;
      await app.vm.loadPopularTags(); // the retry button works
      expect(app.vm.popularTags.data, isNotEmpty);
    },
  );

  test('My posts arriving after sign-out are not shown', () async {
    final app = TestApp();
    addTearDown(app.vm.dispose);
    await pumpEventQueue();
    app.vm.updateDraft(title: '標題', voice: '內容', category: 'life');
    await app.vm.publishDraft();
    final hold = Completer<void>();
    app.repository.holdMine = hold;

    final loading = app.vm.loadMine();
    await pumpEventQueue();
    await app.vm.signOut();
    await pumpEventQueue();
    hold.complete();
    await loading;
    expect(app.vm.mine.data, isNull);
  });

  test('A stamped procedure is remembered on the device', () async {
    SharedPreferences.setMockInitialValues({});
    final store = LocalPreferencesRepository(
      await SharedPreferences.getInstance(),
    );
    final when = DateTime(2026, 12, 3, 9, 30);
    await store.saveStampedProcedures({'arc': when, 'with|bar': when});
    expect(store.stampedProcedures, {'arc': when, 'with|bar': when});
    await store.saveStampedProcedures({});
    expect(store.stampedProcedures, isEmpty);
  });
}
