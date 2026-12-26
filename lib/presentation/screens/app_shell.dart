import 'dart:async';
import 'dart:convert';
import 'dart:ui' show ImageFilter;
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/profile_photo_provider.dart';
import '../../data/models/bible_models.dart';
import '../../data/models/journey_models.dart';
import '../../data/models/living_word_models.dart';
import '../../data/repositories/bible_repository.dart';
import '../../data/repositories/bible_rewards_repository.dart';
import '../../domain/rewards/reward_models.dart';
import '../../data/services/daily_word_notification_service.dart';
import '../../data/services/daily_verse_widget_service.dart';
import '../../data/services/external_link_service.dart';
import '../../data/services/online_sam_sam_service.dart';
import '../../data/services/smart_update_service.dart';
import '../../domain/assistant/sam_sam_assistant.dart';
import '../../domain/assistant/sam_sam_companion.dart';
import '../../domain/journey/journey_catalog.dart';
import '../../domain/journey/daily_verse_study.dart';
import '../../domain/quiz/bible_quiz.dart';
import '../providers/app_providers.dart';
import '../widgets/glass_card.dart';
import '../widgets/question_countdown.dart';
import 'journey_screens.dart';
import 'focus_screen.dart';
import 'whats_new_screen.dart';
import 'verse_lens_screen.dart';
import 'verse_wallpaper_screen.dart';
import 'memory_verses_screen.dart';
import 'living_word_screen.dart';
import '../widgets/sam_sam_animated_character.dart';
import '../widgets/sam_sam_pop_out.dart';
import '../widgets/k_joyce_unlock_quiz.dart';
import '../widgets/highlight_color_choice.dart';
import 'prayer_journal_screen.dart';
import 'faith_calendar_screen.dart';
import 'biblical_map_screen.dart';
import 'academy_screen.dart';
import 'sermon_builder_screen.dart';
import 'gratitude_jar_screen.dart';
import 'privacy_policy_screen.dart';
import 'games_hub_screen.dart';
import 'player_profile_screen.dart';

bool get _isAndroidPlatform =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

const _iosNavigationBarHeight = 76.0;
const _navigationBarHeight = 86.0;
const _navigationSurfaceHeight = 72.0;
const _floatingDockExpandedHeight = 76.0;
const _navigationItemsBottomPadding = 10.0;
const _samSamFooterClearance = 10.0;
const _yannaDockOverlap = 32.0;
const _pwaFooterBottomGap = 12.0;
const _yannaUnlockDigest =
    'd8900fd4ae9ca2324a14f0dd7acfa62e11cf8cec7aeff72f1299c4f425119dd9';
const _kJoyceUnlockDigest =
    '614c12a23400c8b461ba24b513579931af431c1f62805a870328311c3a1d7de8';

bool _matchesYannaUnlockCode(String value) =>
    sha256.convert(utf8.encode(value.trim().toLowerCase())).toString() ==
    _yannaUnlockDigest;

bool _matchesKJoyceUnlockCode(String value) =>
    sha256.convert(utf8.encode(value.trim().toLowerCase())).toString() ==
    _kJoyceUnlockDigest;

String _companionDisplayName(String companion) => switch (companion) {
  'yanna' => 'Yanna',
  'kjoyce' => 'KJoyce',
  _ => 'Sam-Sam',
};

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

String _onlineFailureMessage(SamSamOnlineException error) {
  final explanation = switch (error.kind) {
    SamSamOnlineFailure.rateLimited =>
      'The online service is busy right now. Please try again shortly.',
    SamSamOnlineFailure.timeout =>
      'The online companion reply took too long. Please try again.',
    SamSamOnlineFailure.unconfigured =>
      'The online companion is not connected to its service yet.',
    SamSamOnlineFailure.offline =>
      'There is no internet connection. Please connect and try again.',
    SamSamOnlineFailure.invalidConfiguration =>
      'The online companion could not authenticate with its service. Please check the app configuration.',
    SamSamOnlineFailure.providerKeyInvalid =>
      'The OpenRouter key is missing or rejected. Check the Supabase Edge Function secrets.',
    SamSamOnlineFailure.providerCredits =>
      'OpenRouter requires account credits for this request. Check the provider account or choose an available free model.',
    SamSamOnlineFailure.modelsUnavailable =>
      'The configured free AI models are unavailable right now. Please try again later.',
    SamSamOnlineFailure.providerUnavailable =>
      'The companion could not connect to OpenRouter. Please try again when the service is available.',
    SamSamOnlineFailure.unavailable =>
      'The online service could not be reached. Please try again.',
    SamSamOnlineFailure.server =>
      'The online service returned an error. Please try again.',
  };
  return explanation;
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  static const _features =
      <
        ({
          String title,
          String subtitle,
          IconData icon,
          List<(IconData, String, String)> items,
        })
      >[
        (
          title: 'Read at your pace',
          subtitle: 'Your complete Bible library works without internet.',
          icon: Icons.auto_stories_rounded,
          items: [
            (
              Icons.menu_book_rounded,
              'Bible reader',
              'Choose a book and chapter, then adjust the font and reading layout.',
            ),
            (
              Icons.translate_rounded,
              'Bible versions',
              'Pick your preferred translation once; it stays selected until you change it.',
            ),
            (
              Icons.history_rounded,
              'Continue reading',
              'Return quickly to passages you opened recently.',
            ),
          ],
        ),
        (
          title: 'Find the Word',
          subtitle: 'Move from a thought to the right passage quickly.',
          icon: Icons.manage_search_rounded,
          items: [
            (
              Icons.search_rounded,
              'Scripture search',
              'Search words and phrases across all versions or within one book.',
            ),
            (
              Icons.bookmark_add_rounded,
              'Bookmarks',
              'Save verses you want to revisit.',
            ),
            (
              Icons.format_color_fill_rounded,
              'Highlights',
              'Color important verses and passages as you read.',
            ),
          ],
        ),
        (
          title: 'Make it personal',
          subtitle: 'Keep your study and reflections organized on your device.',
          icon: Icons.edit_note_rounded,
          items: [
            (
              Icons.note_add_rounded,
              'Personal notes',
              'Attach your own reflection to a verse and search it later.',
            ),
            (
              Icons.share_rounded,
              'Share Scripture',
              'Send a verse or selected passage to family and friends.',
            ),
            (
              Icons.lock_outline_rounded,
              'Private by design',
              'Your notes, bookmarks, and history remain stored locally.',
            ),
          ],
        ),
        (
          title: 'Meet Sam-Sam',
          subtitle:
              'A friendly Bible companion inspired by the book of Psalms.',
          icon: Icons.chat_bubble_rounded,
          items: [
            (
              Icons.question_answer_rounded,
              'Ask naturally',
              'Say hello, ask about Bible people and events, or request help for a life topic.',
            ),
            (
              Icons.travel_explore_rounded,
              'Find passages',
              'Type “John 3:16” or ask for verses about hope, prayer, love, and more.',
            ),
            (
              Icons.touch_app_rounded,
              'Open every result',
              'Tap a verse in Sam-Sam’s reply to read it in its full chapter.',
            ),
          ],
        ),
        (
          title: 'Explore and grow',
          subtitle:
              'Learn through stories, challenges, and a reading experience made for you.',
          icon: Icons.lightbulb_rounded,
          items: [
            (
              Icons.menu_book_rounded,
              'Bible Stories',
              'Explore Bible stories with their Scripture passages.',
            ),
            (
              Icons.quiz_rounded,
              'Bible Quiz',
              'Test your knowledge at easy, medium, or hard difficulty.',
            ),
            (
              Icons.tune_rounded,
              'Settings',
              'Choose theme, text size, line spacing, verse numbers, and full-screen reading.',
            ),
          ],
        ),
      ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    if (_page < _features.length) {
      await _controller.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
      return;
    }
    final settings = ref.read(settingsProvider);
    await ref
        .read(settingsProvider.notifier)
        .update(settings.copyWith(onboarded: true));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF111827), Color(0xFF24213E), Color(0xFF6B5730)],
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: _controller,
                onPageChanged: (value) => setState(() => _page = value),
                children: [
                  const _SamSamWelcomeTutorial(),
                  for (final feature in _features)
                    _FeatureTutorial(feature: feature),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i <= _features.length; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: i == _page ? 24 : 8,
                          height: 8,
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(
                            color: i == _page ? AppTheme.gold : Colors.white38,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    onPressed: _next,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(54),
                      backgroundColor: AppTheme.gold,
                      foregroundColor: AppTheme.navy,
                    ),
                    icon: Icon(
                      _page == _features.length
                          ? Icons.auto_stories_rounded
                          : Icons.arrow_forward_rounded,
                    ),
                    label: Text(
                      _page == _features.length
                          ? 'Begin reading'
                          : _page == 0
                          ? 'Show me around'
                          : 'Next',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _SamSamWelcomeTutorial extends ConsumerWidget {
  const _SamSamWelcomeTutorial();

  @override
  Widget build(BuildContext context, WidgetRef ref) => Padding(
    padding: const EdgeInsets.fromLTRB(28, 28, 28, 12),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const _SamSamAvatar(size: 132),
        const SizedBox(height: 24),
        const Text(
          'Welcome to VERALUME',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontSize: 29,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Hi, I’m Sam-Sam! My name is inspired by the Psalms. I can help you explore the Bible and talk through your questions.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Color(0xFFEFE4C7), fontSize: 18, height: 1.4),
        ),
        const SizedBox(height: 24),
        FutureBuilder<List<BibleVerse>>(
          future: ref
              .read(bibleRepositoryProvider)
              .passageByReference(
                'Psalm',
                119,
                startVerse: 105,
                versionId: ref.read(settingsProvider).defaultVersionId,
              ),
          builder: (context, snapshot) {
            final verse = snapshot.data?.firstOrNull;
            return Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .1),
                border: Border.all(color: AppTheme.gold.withValues(alpha: .65)),
                borderRadius: BorderRadius.circular(22),
              ),
              child: verse == null
                  ? const SizedBox(
                      height: 30,
                      child: Center(child: CircularProgressIndicator()),
                    )
                  : Column(
                      children: [
                        Text(
                          '“${verse.text}”',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 9),
                        Text(
                          '${verse.reference} · ${verse.versionAbbreviation}',
                          style: const TextStyle(
                            color: AppTheme.gold,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
            );
          },
        ),
      ],
    ),
  );
}

class _FeatureTutorial extends StatelessWidget {
  const _FeatureTutorial({required this.feature});
  final ({
    String title,
    String subtitle,
    IconData icon,
    List<(IconData, String, String)> items,
  })
  feature;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(28, 36, 28, 12),
    child: Column(
      children: [
        Icon(feature.icon, color: AppTheme.gold, size: 68),
        const SizedBox(height: 18),
        Text(
          feature.title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 29,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          feature.subtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Color(0xFFEFE4C7),
            fontSize: 17,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 28),
        for (final item in feature.items)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .09),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.gold.withValues(alpha: .16),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(item.$1, color: AppTheme.gold),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.$2,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.$3,
                        style: const TextStyle(
                          color: Color(0xFFD9DCE3),
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});
  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell>
    with WidgetsBindingObserver {
  int index = 0;
  int _homeRefreshToken = 0;
  final ValueNotifier<bool> _dockExpanded = ValueNotifier(false);
  final ValueNotifier<int> _dockSmokeToken = ValueNotifier(0);
  int? _transitionSourceIndex;
  Timer? _sectionTransitionTimer;
  bool _notificationPermissionRequested = false;
  final List<Widget?> _tabCache = List<Widget?>.filled(8, null);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncDailyWordReminders(ref.read(settingsProvider));
      _syncDailyVerseWidget(ref.read(settingsProvider));
    });
  }

  void _navigateToSection(int destination) {
    if (destination == index) return;
    _sectionTransitionTimer?.cancel();
    setState(() {
      _transitionSourceIndex = index;
      index = destination;
      if (destination == 0) _homeRefreshToken++;
    });
    _sectionTransitionTimer = Timer(const Duration(milliseconds: 430), () {
      if (mounted) setState(() => _transitionSourceIndex = null);
    });
  }

  void _toggleNavigationDock() {
    unawaited(HapticFeedback.selectionClick());
    if (_dockExpanded.value) _dockSmokeToken.value++;
    _dockExpanded.value = !_dockExpanded.value;
  }

  List<int> _sectionPaintOrder(int count) {
    final order = <int>[
      for (var i = 0; i < count; i++)
        if (i != index && i != _transitionSourceIndex) i,
    ];
    if (_transitionSourceIndex != null && _transitionSourceIndex != index) {
      order.add(index);
      order.add(_transitionSourceIndex!);
    } else {
      order.add(index);
    }
    return order;
  }

  Offset _sectionOffset(int screenIndex) {
    if (screenIndex == index) return Offset.zero;
    if (screenIndex == _transitionSourceIndex) {
      return Offset(index > screenIndex ? -.055 : .055, 0);
    }
    return Offset(screenIndex < index ? -.055 : .055, 0);
  }

  @override
  void dispose() {
    _sectionTransitionTimer?.cancel();
    _dockExpanded.dispose();
    _dockSmokeToken.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncDailyWordReminders(ref.read(settingsProvider));
      _syncDailyVerseWidget(ref.read(settingsProvider));
    }
  }

  Future<void> _syncDailyWordReminders(ReadingSettings settings) async {
    try {
      final service = DailyWordNotificationService.instance;
      final calendarEvents = await ref
          .read(faithCalendarRepositoryProvider)
          .events();
      if (!settings.dailyWordReminder) {
        await service.cancelDailyWords();
        await service.cancelBibleReadingReminders();
        if (calendarEvents.isEmpty) return;
      }
      var permissionGranted = await service.areNotificationsEnabled();
      if (!permissionGranted &&
          settings.dailyWordReminder &&
          !_notificationPermissionRequested) {
        _notificationPermissionRequested = true;
        permissionGranted = await service.requestPermission();
      }
      if (!permissionGranted) return;
      if (settings.dailyWordReminder) {
        await service.scheduleDailyWords(
          repository: ref.read(bibleRepositoryProvider),
          versionId: settings.defaultVersionId,
        );
        await service.scheduleBibleReadingReminders();
      }
      await service.scheduleFaithCalendarEvents(calendarEvents);
    } catch (error) {
      debugPrint('Could not refresh Daily Word reminders: $error');
    }
  }

  Future<void> _syncDailyVerseWidget(ReadingSettings settings) async {
    if (!settings.loaded) return;
    try {
      await DailyVerseWidgetService.instance.sync(
        repository: ref.read(bibleRepositoryProvider),
        versionId: settings.defaultVersionId,
        enabled: settings.dailyVerseWidgetEnabled,
      );
    } catch (error) {
      debugPrint('Could not refresh Daily Verse widget: $error');
    }
  }

  Future<void> _openJourneyPassage(PassageReference passage) async {
    final bible = ref.read(bibleRepositoryProvider);
    final versionId = ref.read(settingsProvider).defaultVersionId;
    try {
      final book = await bible.bookByOrder(versionId, passage.bookOrder);
      if (book == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'This book is unavailable in the selected Bible version.',
              ),
            ),
          );
        }
        return;
      }
      final verses = await bible.chapter(book.id, passage.chapter);
      if (verses.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'This passage is unavailable in the selected Bible version.',
              ),
            ),
          );
        }
        return;
      }
      final focus =
          passage.startVerse != null &&
              verses.any((verse) => verse.number == passage.startVerse)
          ? passage.startVerse
          : null;
      if (!mounted) return;
      await openReader(
        context,
        ref,
        book.id,
        passage.chapter,
        focusVerse: focus,
      );
      if (mounted) setState(() => _homeRefreshToken++);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('The passage could not be opened.')),
        );
      }
    }
  }

  Future<void> _openVerse(BibleVerse verse) async {
    await openReader(
      context,
      ref,
      verse.bookId,
      verse.chapter,
      focusVerse: verse.number,
    );
    if (mounted) setState(() => _homeRefreshToken++);
  }

  Future<void> _openQuietVerse(BibleVerse verse) async {
    await openReader(
      context,
      ref,
      verse.bookId,
      verse.chapter,
      focusVerse: verse.number,
      quiet: true,
    );
    if (mounted) setState(() => _homeRefreshToken++);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(
      settingsProvider.select(
        (settings) => (settings.defaultVersionId, settings.dailyWordReminder),
      ),
      (previous, next) {
        if (next.$2 && previous?.$2 == true && previous?.$1 != next.$1) {
          _syncDailyWordReminders(ref.read(settingsProvider));
        }
      },
    );
    ref.listen(
      settingsProvider.select(
        (settings) => (settings.loaded, settings.defaultVersionId),
      ),
      (previous, next) {
        if (next.$1 && (previous?.$1 != true || previous?.$2 != next.$2)) {
          _syncDailyVerseWidget(ref.read(settingsProvider));
        }
      },
    );
    const primaryTabs = [0, 1, 3, 4, 7, 5];
    final screenBuilders = <Widget Function()>[
      () => HomeScreen(
        refreshToken: _homeRefreshToken,
        onNavigate: _navigateToSection,
        openPassage: _openJourneyPassage,
        openVerse: _openVerse,
        openQuietVerse: _openQuietVerse,
      ),
      () => const BibleScreen(),
      () => JourneyScreen(
        openPassage: _openJourneyPassage,
        openBible: () => _navigateToSection(1),
      ),
      () => const SearchScreen(),
      () => BookmarksScreen(refreshToken: index),
      () => const SettingsScreen(),
      () => AcademyScreen(
        openReference: (reference) => _openJourneyPassage(
          PassageReference(
            reference.bookOrder,
            reference.chapter,
            startVerse: reference.startVerse,
            endVerse: reference.endVerse,
          ),
        ),
      ),
      () => GamesHubScreen(
        onOpenQuiz: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const BibleQuizScreen())),
      ),
    ];
    _tabCache[index] = screenBuilders[index]();
    final screens = List<Widget>.generate(
      screenBuilders.length,
      (screenIndex) => _tabCache[screenIndex] ?? const SizedBox.shrink(),
      growable: false,
    );
    final androidGlassNavigation =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    final iosNavigation = defaultTargetPlatform == TargetPlatform.iOS;
    final fullScreenNavigation = kIsWeb || iosNavigation;
    final bottomViewPadding = MediaQuery.viewPaddingOf(context).bottom;
    final navigationBottomMargin = iosNavigation || kIsWeb
        ? (bottomViewPadding < _pwaFooterBottomGap
              ? bottomViewPadding
              : _pwaFooterBottomGap)
        : 0.0;
    final navigationItemsBottomPadding = fullScreenNavigation
        ? 0.0
        : _navigationItemsBottomPadding;
    return Stack(
      children: [
        Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          extendBody: androidGlassNavigation || fullScreenNavigation,
          body: Stack(
            fit: StackFit.expand,
            children: [
              for (final screenIndex in _sectionPaintOrder(screens.length))
                Positioned.fill(
                  key: ValueKey('section-stack-$screenIndex'),
                  child: Offstage(
                    offstage:
                        screenIndex != index &&
                        screenIndex != _transitionSourceIndex,
                    child: IgnorePointer(
                      ignoring: screenIndex != index,
                      child: ExcludeSemantics(
                        excluding: screenIndex != index,
                        child: AnimatedOpacity(
                          opacity: screenIndex == index ? 1 : 0,
                          duration: const Duration(milliseconds: 260),
                          curve: Curves.easeInOutCubic,
                          child: AnimatedSlide(
                            offset: _sectionOffset(screenIndex),
                            duration: const Duration(milliseconds: 420),
                            curve: Curves.easeOutBack,
                            child: TickerMode(
                              enabled: screenIndex == index,
                              child: screens[screenIndex],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          bottomNavigationBar: fullScreenNavigation
              ? Padding(
                  padding: EdgeInsets.only(bottom: navigationBottomMargin),
                  child: ValueListenableBuilder<bool>(
                    valueListenable: _dockExpanded,
                    builder: (context, expanded, _) => _FloatingActionDock(
                      expanded: expanded,
                      selectedIndex: primaryTabs.contains(index)
                          ? primaryTabs.indexOf(index)
                          : 0,
                      onToggle: _toggleNavigationDock,
                      onSelected: (i) => _navigateToSection(primaryTabs[i]),
                    ),
                  ),
                )
              : SafeArea(
                  top: false,
                  child: ValueListenableBuilder<bool>(
                    valueListenable: _dockExpanded,
                    builder: (context, expanded, _) => _FloatingActionDock(
                      expanded: expanded,
                      selectedIndex: primaryTabs.contains(index)
                          ? primaryTabs.indexOf(index)
                          : 0,
                      onToggle: _toggleNavigationDock,
                      onSelected: (i) => _navigateToSection(primaryTabs[i]),
                    ),
                  ),
                ),
        ),
        ValueListenableBuilder<bool>(
          valueListenable: _dockExpanded,
          builder: (context, dockExpanded, _) => ValueListenableBuilder<int>(
            valueListenable: _dockSmokeToken,
            builder: (context, smokeToken, _) => _SamSamOverlay(
              index: index,
              dockExpanded: dockExpanded,
              smokeToken: smokeToken,
              fullScreenNavigation: fullScreenNavigation,
              navigationBottomMargin: navigationBottomMargin,
              navigationBarHeight: _floatingDockExpandedHeight,
            ),
          ),
        ),
      ],
    );
  }
}

class _SamSamOverlay extends ConsumerStatefulWidget {
  const _SamSamOverlay({
    required this.index,
    required this.dockExpanded,
    required this.smokeToken,
    required this.fullScreenNavigation,
    required this.navigationBottomMargin,
    required this.navigationBarHeight,
  });

  final bool dockExpanded;
  final int smokeToken;
  final int index;
  final bool fullScreenNavigation;
  final double navigationBottomMargin;
  final double navigationBarHeight;

  @override
  ConsumerState<_SamSamOverlay> createState() => _SamSamOverlayState();
}

class _SamSamOverlayState extends ConsumerState<_SamSamOverlay> {
  bool _smokeBurst = false;

  @override
  void didUpdateWidget(covariant _SamSamOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.smokeToken != oldWidget.smokeToken) {
      _smokeBurst = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(
      settingsProvider.select(
        (value) => (
          value.samSamEnabled,
          value.samSamScale,
          value.aiCompanion,
        ),
      ),
    );
    if (!settings.$1 || widget.index == 7) return const SizedBox.shrink();
    final aboveNavigation = widget.fullScreenNavigation;
    final companionBottomInset = settings.$3 == 'yanna'
        ? (aboveNavigation
              ? widget.navigationBottomMargin +
                    _navigationSurfaceHeight -
                    _yannaDockOverlap
              : widget.navigationBarHeight + _samSamFooterClearance)
        : (aboveNavigation
              ? widget.navigationBottomMargin +
                    _navigationSurfaceHeight -
                    2
              : 0.0);
    return Positioned.fill(
      child: SafeArea(
        top: true,
        bottom: !aboveNavigation,
        child: Padding(
          padding: EdgeInsets.only(bottom: companionBottomInset),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final overlayWidth = constraints.maxWidth
                  .clamp(0.0, 380.0)
                  .toDouble();
              final overlayHeight = constraints.maxHeight
                  .clamp(0.0, 680.0)
                  .toDouble();
              return Align(
                alignment: Alignment.bottomRight,
                child: SizedBox(
                  width: overlayWidth,
                  height: overlayHeight,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: IgnorePointer(
                          ignoring: !widget.dockExpanded,
                          child: AnimatedOpacity(
                            opacity: widget.dockExpanded ? 1 : 0,
                            duration: const Duration(milliseconds: 520),
                            curve: Curves.easeInOutCubic,
                            child: AnimatedSlide(
                              offset: widget.dockExpanded
                                  ? Offset.zero
                                  : const Offset(.22, .08),
                              duration: const Duration(milliseconds: 620),
                              curve: Curves.easeInOutCubic,
                              child: RepaintBoundary(
                                child: TickerMode(
                                  enabled: widget.dockExpanded,
                                  child: SamSamPopOut(
                                    initialScale: settings.$2,
                                    companionName: _companionDisplayName(
                                      settings.$3,
                                    ),
                                    characterAsset: switch (settings.$3) {
                                      'yanna' => 'assets/images/yanna.png',
                                      'kjoyce' => 'assets/images/k_joyce.png',
                                      _ => 'assets/images/sam_sam_companion.png',
                                    },
                                    onScaleChanged: (scale) => ref
                                        .read(settingsProvider.notifier)
                                        .update(
                                          ref
                                              .read(settingsProvider)
                                              .copyWith(samSamScale: scale),
                                        ),
                                    onAsk: (question) => Navigator.of(
                                      context,
                                    ).push(
                                      MaterialPageRoute(
                                        builder: (_) => SamSamScreen(
                                          initialQuestion: question,
                                          companion: settings.$3,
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
                      if (_smokeBurst)
                        Positioned(
                          right: 0,
                          bottom: 12,
                          width: 150,
                          height: 190,
                          child: IgnorePointer(
                            child: TweenAnimationBuilder<double>(
                              key: ValueKey(widget.smokeToken),
                              tween: Tween(begin: 0, end: 1),
                              duration: const Duration(milliseconds: 1050),
                              curve: Curves.easeOutCubic,
                              onEnd: () {
                                if (mounted) {
                                  setState(() => _smokeBurst = false);
                                }
                              },
                              builder: (context, progress, _) => CustomPaint(
                                painter: _SamSamSmokePainter(
                                  progress,
                                  Theme.of(context).colorScheme.onSurface,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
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

class _FloatingActionDock extends StatelessWidget {
  const _FloatingActionDock({
    required this.expanded,
    required this.selectedIndex,
    required this.onToggle,
    required this.onSelected,
  });

  final bool expanded;
  final int selectedIndex;
  final VoidCallback onToggle;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = expanded
            ? (constraints.maxWidth - 28).clamp(0.0, 560.0).toDouble()
            : 58.0;
        return SizedBox(
          height: _floatingDockExpandedHeight,
          child: Align(
            alignment: Alignment.bottomRight,
            child: Padding(
              padding: const EdgeInsets.only(right: 16),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 620),
                curve: Curves.easeInOutCubic,
                width: width,
                height: expanded ? _navigationSurfaceHeight : 58,
                child: Stack(
                  clipBehavior: Clip.hardEdge,
                  children: [
                    Positioned.fill(
                      child: ClipRect(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 460),
                          reverseDuration: const Duration(milliseconds: 400),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          transitionBuilder: (child, animation) =>
                              FadeTransition(
                                opacity: animation,
                                child: SlideTransition(
                                  position: Tween<Offset>(
                                    begin: const Offset(.16, 0),
                                    end: Offset.zero,
                                  ).animate(animation),
                                  child: child,
                                ),
                              ),
                          child: expanded
                              ? _buildExpandedDock(palette, context)
                              : const SizedBox.shrink(
                                  key: ValueKey('collapsed-dock-surface'),
                                ),
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: _dockToggle(
                        palette,
                        expanded: expanded,
                        context: context,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildExpandedDock(VeralumePalette palette, BuildContext context) {
    final radius = BorderRadius.circular(28);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      key: const ValueKey('expanded-floating-dock'),
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? .24 : .12),
            blurRadius: 25,
            spreadRadius: -8,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: Colors.white.withValues(alpha: isDark ? .035 : .10),
            blurRadius: 1,
            spreadRadius: 0,
            offset: const Offset(0, -1),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: [
            Positioned.fill(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                child: const SizedBox.expand(),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: palette.navigation.withValues(
                    alpha: isDark ? .26 : .105,
                  ),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withValues(alpha: isDark ? .13 : .28),
                      palette.surface.withValues(alpha: isDark ? .13 : .09),
                      palette.primary.withValues(alpha: isDark ? .13 : .07),
                    ],
                    stops: const [0, .48, 1],
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: isDark ? .28 : .52),
                    width: 1,
                  ),
                  borderRadius: radius,
                ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _GlassNavigationHighlightPainter(),
                ),
              ),
            ),
            Row(
              children: [
                for (var index = 0;
                    index < _RadiantNavigationBar._items.length;
                    index++)
                  Expanded(
                    child: _RadiantNavigationItem(
                      icon: _RadiantNavigationBar._items[index].$1,
                      selectedIcon: _RadiantNavigationBar._items[index].$2,
                      label: _RadiantNavigationBar._items[index].$3,
                      selected: selectedIndex == index,
                      onTap: () => onSelected(index),
                    ),
                  ),
                const SizedBox(width: 48),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _dockToggle(
    VeralumePalette palette, {
    required bool expanded,
    required BuildContext context,
  }) => Semantics(
    button: true,
    label: expanded ? 'Collapse navigation dock' : 'Open navigation dock',
    child: Tooltip(
      message: expanded ? 'Hide navigation' : 'Show navigation',
      child: Material(
        color: Colors.transparent,
        elevation: 5,
        shadowColor: palette.primary.withValues(alpha: .16),
        shape: CircleBorder(
          side: BorderSide(color: Colors.white.withValues(alpha: .52)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onToggle,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Positioned.fill(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                    child: const SizedBox.expand(),
                  ),
                ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: palette.navigation.withValues(
                        alpha: Theme.of(context).brightness == Brightness.dark
                            ? .24
                            : .12,
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.white.withValues(
                            alpha:
                                Theme.of(context).brightness == Brightness.dark
                                ? .14
                                : .29,
                          ),
                          palette.surface.withValues(alpha: .12),
                          palette.primary.withValues(alpha: .08),
                        ],
                      ),
                    ),
                  ),
                ),
                Center(
                  child: AnimatedRotation(
                    turns: expanded ? 2.125 : 0,
                    duration: const Duration(milliseconds: 720),
                    curve: Curves.easeOutCubic,
                    child: Icon(
                      Icons.add_rounded,
                      size: 30,
                      color: palette.primary,
                    ),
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

class _SamSamSmokePainter extends CustomPainter {
  const _SamSamSmokePainter(this.progress, this.inkColor);
  final double progress;
  final Color inkColor;

  @override
  void paint(Canvas canvas, Size size) {
    const puffs = <(double, double, double)>[
      (.28, .76, .18),
      (.48, .62, .23),
      (.68, .72, .19),
      (.38, .43, .17),
      (.62, .36, .20),
      (.76, .50, .16),
      (.22, .53, .15),
    ];
    for (var index = 0; index < puffs.length; index++) {
      final (x, y, radiusFactor) = puffs[index];
      final drift = progress * (index.isEven ? -18 : 16);
      final radius = size.width * radiusFactor * (.55 + progress * .75);
      final smokeColor = index % 3 == 0 ? AppTheme.gold : inkColor;
      final paint = Paint()
        ..color = smokeColor.withValues(
          alpha: .44 * (1 - progress) * (index.isOdd ? .78 : 1),
        )
        ..maskFilter = MaskFilter.blur(
          BlurStyle.normal,
          4 + progress * 7,
        );
      canvas.drawCircle(
        Offset(size.width * x + drift, size.height * y - progress * 24),
        radius,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SamSamSmokePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.inkColor != inkColor;
}

PageRoute<T> _cinematicSectionRoute<T>(Widget page) => PageRouteBuilder<T>(
  pageBuilder: (context, animation, secondaryAnimation) => page,
  transitionDuration: const Duration(milliseconds: 460),
  reverseTransitionDuration: const Duration(milliseconds: 320),
  transitionsBuilder: (context, animation, secondaryAnimation, child) {
    final spring = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutBack,
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, .045),
          end: Offset.zero,
        ).animate(spring),
        child: child,
      ),
    );
  },
);

class _RadiantNavigationBar extends StatelessWidget {
  const _RadiantNavigationBar({
    required this.selectedIndex,
    required this.onSelected,
  });
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  static const _items = [
    (Icons.home_outlined, Icons.home_rounded, 'Home'),
    (Icons.auto_stories_outlined, Icons.auto_stories_rounded, 'Bible'),
    (Icons.search_rounded, Icons.manage_search_rounded, 'Search'),
    (Icons.bookmark_outline_rounded, Icons.bookmark_rounded, 'Saved'),
    (Icons.sports_esports_outlined, Icons.sports_esports_rounded, 'Games'),
    (Icons.tune_rounded, Icons.tune_rounded, 'Settings'),
  ];

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final ios = defaultTargetPlatform == TargetPlatform.iOS;
    final edgeToEdge = ios || kIsWeb;
    final liquidGlass = ios || kIsWeb;
    final androidGlass =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    if (androidGlass && MediaQuery.viewInsetsOf(context).bottom > 0) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      height:
          edgeToEdge ? _iosNavigationBarHeight : _navigationBarHeight,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          12,
          4,
          12,
          edgeToEdge ? 0 : _navigationItemsBottomPadding,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: androidGlass
                ? _buildAndroidGlassBar(context, palette)
                : liquidGlass
                ? _buildLiquidGlassBar(palette)
                : Material(
                    color: palette.navigation.withValues(alpha: .98),
                    elevation: 8,
                    shadowColor: palette.primary.withValues(alpha: .18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(26),
                      side: BorderSide(
                        color: palette.border.withValues(alpha: .7),
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _navigationItems(),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildLiquidGlassBar(VeralumePalette palette) {
    final radius = BorderRadius.circular(28);
    return SizedBox(
      height: _navigationSurfaceHeight,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: .12),
              blurRadius: 24,
              spreadRadius: -5,
              offset: const Offset(0, 9),
            ),
            BoxShadow(
              color: palette.primary.withValues(alpha: .10),
              blurRadius: 18,
              spreadRadius: -7,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Stack(
            children: [
              Positioned.fill(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                  child: const SizedBox.expand(),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: palette.navigation.withValues(alpha: .16),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withValues(alpha: .30),
                        palette.surface.withValues(alpha: .16),
                        palette.primary.withValues(alpha: .10),
                      ],
                      stops: const [0, .52, 1],
                    ),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: .42),
                    ),
                    borderRadius: radius,
                  ),
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _GlassNavigationHighlightPainter(),
                  ),
                ),
              ),
              Material(
                color: Colors.transparent,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: _navigationItems(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAndroidGlassBar(BuildContext context, VeralumePalette palette) {
    final radius = BorderRadius.circular(28);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .19),
            blurRadius: 22,
            spreadRadius: -5,
            offset: const Offset(0, 9),
          ),
          BoxShadow(
            color: palette.primary.withValues(alpha: .09),
            blurRadius: 18,
            spreadRadius: -7,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: [
            Positioned.fill(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                child: const SizedBox.expand(),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: palette.navigation.withValues(alpha: .055),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withValues(alpha: .10),
                      Colors.white.withValues(alpha: .018),
                      palette.primary.withValues(alpha: .035),
                    ],
                    stops: const [0, .48, 1],
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: .28),
                    width: 1,
                  ),
                  borderRadius: radius,
                ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(painter: _GlassNavigationHighlightPainter()),
              ),
            ),
            _navigationItems(),
          ],
        ),
      ),
    );
  }

  Widget _navigationItems() => SizedBox(
    height: _navigationSurfaceHeight,
    child: Row(
      children: [
        for (var index = 0; index < _items.length; index++)
          Expanded(
            child: _RadiantNavigationItem(
              icon: _items[index].$1,
              selectedIcon: _items[index].$2,
              label: _items[index].$3,
              selected: selectedIndex == index,
              onTap: () => onSelected(index),
            ),
          ),
      ],
    ),
  );
}

class _GlassNavigationHighlightPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final reflection = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.center,
        colors: [Color(0x22FFFFFF), Color(0x00FFFFFF)],
      ).createShader(rect);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(1), const Radius.circular(27)),
      reflection,
    );

    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0x66FFFFFF), Color(0x08FFFFFF), Color(0x25FFFFFF)],
      ).createShader(rect);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(1.5), const Radius.circular(26.5)),
      edge,
    );
  }

  @override
  bool shouldRepaint(covariant _GlassNavigationHighlightPainter oldDelegate) =>
      false;
}

class _RadiantNavigationItem extends StatelessWidget {
  const _RadiantNavigationItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final IconData icon, selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 5),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                width: selected ? 44 : 38,
                height: 36,
                decoration: BoxDecoration(
                  gradient: selected
                      ? LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            scheme.primary.withValues(alpha: .19),
                            scheme.tertiary.withValues(alpha: .11),
                          ],
                        )
                      : null,
                  color: selected ? null : Colors.transparent,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: selected
                        ? scheme.primary.withValues(alpha: .18)
                        : Colors.transparent,
                  ),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: scheme.primary.withValues(alpha: .12),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : const [],
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 160),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  child: Icon(
                    selected ? selectedIcon : icon,
                    key: ValueKey(selected),
                    size: selected ? 23 : 21,
                    color: selected ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 160),
                style: TextStyle(
                  color: selected ? scheme.primary : scheme.onSurfaceVariant,
                  fontSize: selected ? 10.5 : 10,
                  letterSpacing: selected ? .1 : 0,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                ),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.fade,
                  softWrap: false,
                ),
              ),
              const SizedBox(height: 3),
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                width: selected ? 13 : 3,
                height: 3,
                decoration: BoxDecoration(
                  color: selected ? scheme.tertiary : Colors.transparent,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PageFrame extends StatelessWidget {
  const PageFrame({
    super.key,
    required this.title,
    required this.child,
    this.actions = const [],
    this.titleWidget,
    this.highlightTitle = false,
    this.bottomPadding = 100,
  });
  final String title;
  final Widget child;
  final List<Widget> actions;
  final Widget? titleWidget;
  final bool highlightTitle;
  final double bottomPadding;
  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: CustomScrollView(
      slivers: [
        SliverAppBar.large(
          pinned: false,
          floating: false,
          snap: false,
          title: titleWidget ??
              Text(
                title,
                style: highlightTitle
                    ? const TextStyle(
                        color: AppTheme.gold,
                        fontFamily: 'serif',
                        fontSize: 30,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 5.2,
                      )
                    : null,
              ),
          actions: actions,
          backgroundColor: Colors.transparent,
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(18, 0, 18, bottomPadding),
          sliver: SliverToBoxAdapter(child: child),
        ),
      ],
    ),
  );
}

class _HomeProfileButton extends StatefulWidget {
  const _HomeProfileButton({required this.onNavigate});

  final ValueChanged<int> onNavigate;

  @override
  State<_HomeProfileButton> createState() => _HomeProfileButtonState();
}

class _HomeProfileButtonState extends State<_HomeProfileButton> {
  String? _photoPath;

  @override
  void initState() {
    super.initState();
    _refreshPhoto();
  }

  Future<void> _refreshPhoto() async {
    final preferences = await SharedPreferences.getInstance();
    final path = preferences.getString('playerPhotoPath');
    if (!mounted) return;
    setState(() => _photoPath = path);
  }

  Future<void> _openProfile() async {
    final destination = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const PlayerProfileScreen()),
    );
    if (!mounted) return;
    await _refreshPhoto();
    if (!mounted) return;
    if (destination == 'games') widget.onNavigate(7);
    if (destination == 'academy') widget.onNavigate(6);
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 12),
    child: IconButton.filledTonal(
      tooltip: 'My profile',
      onPressed: _openProfile,
      icon: CircleAvatar(
        radius: 17,
        backgroundColor: AppTheme.gold.withValues(alpha: .16),
        backgroundImage: profilePhotoProvider(_photoPath),
        child: _photoPath == null
            ? const Icon(Icons.account_circle_rounded, size: 25)
            : null,
      ),
    ),
  );
}

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({
    super.key,
    this.refreshToken = 0,
    required this.onNavigate,
    required this.openPassage,
    required this.openVerse,
    required this.openQuietVerse,
  });
  final int refreshToken;
  final ValueChanged<int> onNavigate;
  final OpenJourneyPassage openPassage;
  final Future<void> Function(BibleVerse verse) openVerse;
  final Future<void> Function(BibleVerse verse) openQuietVerse;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  Future<List<Object?>>? _dashboardFuture;
  int? _dashboardVersion;
  DateTime? _dashboardDate;

  ValueChanged<int> get onNavigate => widget.onNavigate;
  OpenJourneyPassage get openPassage => widget.openPassage;
  Future<void> Function(BibleVerse verse) get openVerse => widget.openVerse;
  Future<void> Function(BibleVerse verse) get openQuietVerse =>
      widget.openQuietVerse;

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) {
      _dashboardFuture = null;
    }
  }

  Future<void> _openLivingWord(
    BuildContext context,
    WidgetRef ref, {
    LivingWordSession? session,
  }) async {
    final active =
        session ??
        await ref
            .read(bibleRepositoryProvider)
            .beginLivingWord(
              DateTime.now(),
              ref.read(settingsProvider).defaultVersionId,
            );
    if (!context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LivingWordScreen(
          session: active,
          openVerse: openVerse,
          askSamSam: (verse) => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => SamSamScreen(
                initialQuestion:
                    'Help me understand ${verse.reference}.\n\n${verse.text}',
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.read(bibleRepositoryProvider);
    final journey = ref.read(journeyRepositoryProvider);
    final versionId = ref.watch(
      settingsProvider.select((value) => value.defaultVersionId),
    );
    final now = DateTime.now();
    final dateKey = DateTime(now.year, now.month, now.day);
    if (_dashboardFuture == null ||
        _dashboardVersion != versionId ||
        _dashboardDate != dateKey) {
      _dashboardVersion = versionId;
      _dashboardDate = dateKey;
      _dashboardFuture = Future.wait<Object?>([
        repo.dailyWordVerse(now, versionId: versionId),
        repo.history(),
        journey.stats(),
        repo.lastLight(),
      ]);
    }
    final light = journey.dailyLight(now);
    final hour = now.hour;
    final greeting = hour < 12
        ? 'Good morning'
        : hour < 18
        ? 'Good afternoon'
        : 'Good evening';
    final heroIcon = hour >= 18
        ? Icons.nightlight_round
        : Icons.light_mode_rounded;
    return PageFrame(
      title: 'VERALUME iOS',
      titleWidget: Semantics(
        label: 'VERALUME iOS',
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'VERALUME',
                style: TextStyle(
                  color: AppTheme.gold,
                  fontFamily: 'serif',
                  fontSize: 30,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 5.2,
                ),
              ),
              const SizedBox(width: 7),
              ShaderMask(
                blendMode: BlendMode.srcIn,
                shaderCallback: (bounds) => const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF343A42),
                    Color(0xFF69717B),
                    Color(0xFF414850),
                    Color(0xFF252B32),
                  ],
                  stops: [0, .32, .68, 1],
                ).createShader(bounds),
                child: const Padding(
                  padding: EdgeInsets.only(right: 5),
                  child: Text(
                    'iOS',
                    style: TextStyle(
                      color: Colors.white,
                      fontFamily: 'serif',
                      fontSize: 20,
                      fontStyle: FontStyle.italic,
                      fontWeight: FontWeight.w800,
                      letterSpacing: .3,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      highlightTitle: true,
      actions: [_HomeProfileButton(onNavigate: onNavigate)],
      child: FutureBuilder(
        future: _dashboardFuture!,
        builder: (context, snapshot) {
          final daily = snapshot.hasData
              ? snapshot.data![0] as BibleVerse
              : null;
          final history = snapshot.hasData
              ? snapshot.data![1] as List<BibleVerse>
              : <BibleVerse>[];
          final stats = snapshot.hasData
              ? snapshot.data![2] as JourneyStats
              : null;
          final lastLight = snapshot.hasData
              ? snapshot.data![3] as LastLight?
              : null;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _HomeHero(greeting: greeting, icon: heroIcon),
              const SizedBox(height: 16),
              GlassCard(
                onTap: () => _openLivingWord(context, ref),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: AppTheme.gold.withValues(alpha: .16),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.auto_awesome_rounded,
                            size: 18,
                            color: AppTheme.gold,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'TODAY\'S WORD',
                            style: TextStyle(
                              color: AppTheme.gold,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                        Text(
                          'DAILY LIGHT',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w800,
                                letterSpacing: .7,
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      daily?.reference ?? 'Scripture',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      daily == null
                          ? 'A deeper moment with Scripture.'
                          : '“${daily.text}”',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontFamily: 'serif',
                        height: 1.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Read · Understand · Reflect · Remember · Apply · Pray',
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () => _openLivingWord(context, ref),
                      icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                      label: const Text('Begin Today\'s Word'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _HomeJourneyCard(stats: stats, onTap: () => onNavigate(2)),
              if (history.isNotEmpty) ...[
                const SizedBox(height: 16),
                _ContinueReading(
                  verse: history.first,
                  onTap: () => openVerse(history.first),
                ),
              ],
              if (lastLight != null) ...[
                const SizedBox(height: 16),
                _LastLightCard(
                  lastLight: lastLight,
                  onTap: () => openQuietVerse(lastLight.verse),
                ),
              ],
              const SizedBox(height: 28),
              const _HomeHeading(
                'Daily Devotional',
                'Verse, reflection, practical lesson, and prayer',
              ),
              const SizedBox(height: 12),
              _DailyVerseCard(
                verse: daily,
                reflection: daily == null
                    ? 'A deeper moment with Scripture.'
                    : studyForDailyVerse(daily.text).reflection,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => DailyLightScreen(openPassage: openPassage),
                  ),
                ),
              ),
              const SizedBox(height: 28),
              _HomeHeading(
                'Plan Your Time With God',
                'Build a devotional rhythm and keep faith events in one place',
              ),
              const SizedBox(height: 12),
              GlassCard(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const FaithCalendarScreen(),
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.calendar_month_rounded, color: AppTheme.gold),
                    SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Faith Calendar',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Schedule devotionals, prayer, study, and church',
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              const _HomeHeading(
                'Walk With Me',
                'A gentle journey through Scripture',
              ),
              const SizedBox(height: 12),
              _HomeWalkCard(
                journey: guidedJourneys.firstWhere((item) => item.id == 'hope'),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => GuidedJourneyScreen(
                      journey: guidedJourneys.firstWhere(
                        (item) => item.id == 'hope',
                      ),
                      openPassage: openPassage,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 28),
              const _HomeHeading(
                'Give Me a Verse',
                'A little Scripture for what you need today',
              ),
              const SizedBox(height: 12),
              GlassCard(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => GiveMeAVerseScreen(
                      openVerse: openVerse,
                      askSamSam: (verse) => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => SamSamScreen(
                            initialQuestion:
                                'Let’s talk about ${verse.reference}.\n\n${verse.text}',
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.volunteer_activism_rounded,
                      color: AppTheme.gold,
                    ),
                    SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'I need…',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 17,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text('Hope, peace, strength, wisdom, and more.'),
                        ],
                      ),
                    ),
                    Icon(Icons.arrow_forward_rounded),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              const _HomeHeading(
                'Explore',
                'Read, discover, and grow at your own pace',
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, constraints) {
                  final half = (constraints.maxWidth - 12) / 2;
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _HomeAction(
                        half,
                        'Read Bible',
                        'Books & chapters',
                        Icons.menu_book_rounded,
                        () => onNavigate(1),
                      ),
                      _HomeAction(
                        half,
                        'Search',
                        'Find Scripture',
                        Icons.search_rounded,
                        () => onNavigate(3),
                      ),
                      _HomeAction(
                        half,
                        'Saved',
                        'Bookmarks & highlights',
                        Icons.bookmark_rounded,
                        () => onNavigate(4),
                      ),
                      _HomeAction(
                        half,
                        'Notes',
                        'Personal reflections',
                        Icons.edit_note_rounded,
                        () => Navigator.of(context).push(
                          _cinematicSectionRoute(const NotesScreen()),
                        ),
                        heroTag: 'home-notes-icon',
                      ),
                      _HomeAction(
                        half,
                        'Prayer Journal',
                        'Write and revisit prayers',
                        Icons.self_improvement_rounded,
                        () => Navigator.of(context).push(
                          _cinematicSectionRoute(const PrayerJournalScreen()),
                        ),
                        heroTag: 'home-prayer-icon',
                      ),
                      _HomeAction(
                        half,
                        'Memory Verses',
                        'Practice Scripture',
                        Icons.psychology_alt_outlined,
                        () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                MemoryVersesScreen(openVerse: openVerse),
                          ),
                        ),
                      ),
                      _HomeAction(
                        half,
                        'My Living Word',
                        'Private reflections and actions',
                        Icons.wb_sunny_rounded,
                        () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => LivingWordHistoryScreen(
                              open: (session) => _openLivingWord(
                                context,
                                ref,
                                session: session,
                              ),
                            ),
                          ),
                        ),
                      ),
                      _HomeAction(
                        constraints.maxWidth,
                        'Interactive Biblical Map',
                        'Explore places from Scripture offline',
                        Icons.map_rounded,
                        () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const BiblicalMapScreen(),
                          ),
                        ),
                        featured: true,
                      ),
                      _HomeAction(
                        constraints.maxWidth,
                        'Bible Facts',
                        'Quick facts from Scripture',
                        Icons.lightbulb_outline_rounded,
                        () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const BibleFactsScreen(),
                          ),
                        ),
                        featured: true,
                      ),
                      _HomeAction(
                        constraints.maxWidth,
                        'Bible Stories',
                        '${_bibleStories.length} Scripture stories · completely offline',
                        Icons.auto_stories_rounded,
                        () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const BibleStoriesScreen(),
                          ),
                        ),
                        featured: true,
                      ),
                      _HomeAction(
                        constraints.maxWidth,
                        'Veralume Academy',
                        'Bible school courses, lessons, and saved progress',
                        Icons.school_rounded,
                        () => onNavigate(6),
                        featured: true,
                      ),
                      _HomeAction(
                        constraints.maxWidth,
                        'Sermon Builder Studio',
                        'Prepare sermons, study offline passages, and build presentations',
                        Icons.edit_note_rounded,
                        () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                SermonBuilderScreen(openPassage: openPassage),
                          ),
                        ),
                        featured: true,
                      ),
                      _HomeAction(
                        constraints.maxWidth,
                        'Gratitude Jar',
                        'Save daily thanks with Scripture and revisit monthly collections',
                        Icons.local_florist_rounded,
                        () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const GratitudeJarScreen(),
                          ),
                        ),
                        featured: true,
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 28),
              const _HomeHeading(
                'Recently read',
                'Return to your latest passages',
              ),
              const SizedBox(height: 8),
              if (!snapshot.hasData)
                const Center(child: CircularProgressIndicator())
              else if (history.isEmpty)
                GlassCard(
                  child: Row(
                    children: [
                      const Icon(Icons.history_rounded, color: AppTheme.gold),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Text('Your opened passages will appear here.'),
                      ),
                      IconButton(
                        tooltip: 'Read Bible',
                        onPressed: () => onNavigate(1),
                        icon: const Icon(Icons.arrow_forward_rounded),
                      ),
                    ],
                  ),
                )
              else
                for (final verse in history.take(4))
                  _RecentPassage(verse: verse, onTap: () => openVerse(verse)),
            ],
          );
        },
      ),
    );
  }
}

class _StoryPassage {
  const _StoryPassage(
    this.bookOrder,
    this.chapter,
    this.startVerse,
    this.label,
  );
  final int bookOrder, chapter, startVerse;
  final String label;
}

class _BibleStory {
  const _BibleStory(
    this.title,
    this.subtitle,
    this.summary,
    this.icon,
    this.passages, {
    this.people = const [],
    this.lessons = const [],
    this.related = const [],
  });
  final String title, subtitle, summary;
  final IconData icon;
  final List<_StoryPassage> passages;
  final List<String> people, lessons, related;
}

const _bibleStories = <_BibleStory>[
  _BibleStory(
    'Noah and the Flood',
    'Faith, judgment, and God’s covenant',
    'When violence filled the earth, Noah trusted God and built the ark. God preserved Noah’s family and the animals through the flood, then placed the rainbow in the sky as the sign of his covenant with every living creature.',
    Icons.water_rounded,
    [
      _StoryPassage(1, 6, 9, 'Genesis 6:9–22 · The ark is commanded'),
      _StoryPassage(1, 7, 1, 'Genesis 7 · The flood comes'),
      _StoryPassage(1, 8, 1, 'Genesis 8 · The waters recede'),
      _StoryPassage(1, 9, 1, 'Genesis 9:1–17 · God’s covenant'),
    ],
  ),
  _BibleStory(
    'David and Goliath',
    'Courage rooted in trust in God',
    'The Philistine champion Goliath terrified Israel’s army, but young David faced him without armor. Trusting in the Lord rather than weapons or size, David defeated Goliath with a sling and a stone.',
    Icons.shield_rounded,
    [_StoryPassage(9, 17, 1, '1 Samuel 17 · David faces Goliath')],
  ),
  _BibleStory(
    'Daniel in the Lions’ Den',
    'Faithfulness under pressure',
    'Daniel continued praying to God even after a royal decree made it illegal. He was thrown into a den of lions, but God sent an angel to keep him safe, showing the king that the living God delivers those who trust him.',
    Icons.pets_rounded,
    [_StoryPassage(27, 6, 1, 'Daniel 6 · God rescues Daniel')],
  ),
  _BibleStory(
    'The Birth of Jesus',
    'The promised Savior is born',
    'Mary and Joseph traveled to Bethlehem, where Jesus was born and laid in a manger. Angels announced good news of great joy to nearby shepherds: the promised Savior and Lord had come.',
    Icons.nightlight_round,
    [
      _StoryPassage(40, 1, 18, 'Matthew 1:18–25 · Joseph’s obedience'),
      _StoryPassage(42, 2, 1, 'Luke 2:1–20 · Jesus is born'),
    ],
  ),
  _BibleStory(
    'Jesus Calms the Storm',
    'Peace in the middle of fear',
    'A violent storm overwhelmed the disciples’ boat while Jesus slept. When they cried out, Jesus rebuked the wind and waves, and the sea became calm. The disciples marveled that even nature obeyed him.',
    Icons.storm_rounded,
    [_StoryPassage(41, 4, 35, 'Mark 4:35–41 · The storm is stilled')],
  ),
  _BibleStory(
    'The Good Samaritan',
    'What it means to love your neighbor',
    'Jesus told of a wounded traveler ignored by respected passersby but helped generously by a Samaritan. The story teaches that mercy crosses social boundaries and that loving a neighbor is something we actively do.',
    Icons.volunteer_activism_rounded,
    [_StoryPassage(42, 10, 25, 'Luke 10:25–37 · A neighbor shows mercy')],
  ),
  _BibleStory(
    'The Prodigal Son',
    'The Father’s welcoming grace',
    'A younger son wasted his inheritance and returned home expecting to be treated as a servant. His father ran to welcome him and celebrated his return, revealing God’s joy when the lost repent and come home.',
    Icons.home_rounded,
    [_StoryPassage(42, 15, 11, 'Luke 15:11–32 · The lost son returns')],
  ),
  _BibleStory(
    'The Resurrection of Jesus',
    'The empty tomb and risen Lord',
    'On the first day of the week, Jesus’ followers found the tomb empty. Jesus rose from the dead as he had promised, appeared to his disciples, and turned their grief into hope and a mission to share the good news.',
    Icons.wb_sunny_rounded,
    [_StoryPassage(43, 20, 1, 'John 20 · Jesus rises and appears')],
  ),
  _BibleStory(
    'The Creation',
    'God creates the heavens and the earth',
    'God brought light, order, and life into being, forming the world and every living creature. Humanity was made in God’s image and entrusted with caring for creation, and God rested after completing his work.',
    Icons.public_rounded,
    [
      _StoryPassage(1, 1, 1, 'Genesis 1 · God creates the world'),
      _StoryPassage(1, 2, 1, 'Genesis 2 · Life in the garden'),
    ],
  ),
  _BibleStory(
    'Abraham Trusts God',
    'A promise, a journey, and tested faith',
    'God called Abram to leave his homeland and promised to make him a blessing to all nations. Years later, Abraham’s trust was tested on Mount Moriah, where God provided a ram in place of Isaac.',
    Icons.route_rounded,
    [
      _StoryPassage(1, 12, 1, 'Genesis 12:1–9 · Abram is called'),
      _StoryPassage(1, 22, 1, 'Genesis 22:1–19 · Abraham is tested'),
    ],
  ),
  _BibleStory(
    'Joseph Forgives His Brothers',
    'God brings good through hardship',
    'Joseph’s jealous brothers sold him into slavery, but God remained with him and raised him to authority in Egypt. During famine, Joseph revealed himself to his brothers and chose forgiveness, recognizing that God had used his suffering to save many lives.',
    Icons.handshake_rounded,
    [
      _StoryPassage(1, 37, 1, 'Genesis 37 · Joseph is sold'),
      _StoryPassage(1, 45, 1, 'Genesis 45 · Joseph reveals himself'),
    ],
  ),
  _BibleStory(
    'Moses and the Red Sea',
    'God delivers Israel from Egypt',
    'Trapped between Pharaoh’s army and the sea, the Israelites were afraid. God opened a path through the waters, led his people safely across on dry ground, and delivered them from their pursuers.',
    Icons.waves_rounded,
    [_StoryPassage(2, 14, 1, 'Exodus 14 · Israel crosses the sea')],
  ),
  _BibleStory(
    'The Walls of Jericho',
    'Obedience before an impossible city',
    'Israel followed God’s unusual instructions by marching around Jericho for seven days. When the priests sounded their trumpets and the people shouted, the walls fell and the city was opened before them.',
    Icons.location_city_rounded,
    [_StoryPassage(6, 6, 1, 'Joshua 6 · The walls fall')],
  ),
  _BibleStory(
    'Gideon’s Small Army',
    'God’s strength, not human numbers',
    'God called the hesitant Gideon to rescue Israel from Midian, then reduced his army to only three hundred men. Their surprising victory made clear that Israel had been delivered by God rather than by military strength.',
    Icons.groups_rounded,
    [
      _StoryPassage(7, 6, 11, 'Judges 6:11–40 · Gideon is called'),
      _StoryPassage(7, 7, 1, 'Judges 7 · Three hundred men'),
    ],
  ),
  _BibleStory(
    'Elijah on Mount Carmel',
    'The Lord answers by fire',
    'Elijah challenged the prophets of Baal before the people of Israel. After their altar remained silent, Elijah prayed and the Lord consumed his water-soaked sacrifice with fire, turning the people’s hearts back to God.',
    Icons.local_fire_department_rounded,
    [_StoryPassage(11, 18, 17, '1 Kings 18:17–40 · God answers Elijah')],
  ),
  _BibleStory(
    'Queen Esther’s Courage',
    'Risking everything to save her people',
    'When a plot threatened the Jewish people, Esther chose to approach the king even though doing so could cost her life. Through courage, wisdom, and fasting, she exposed the plot and helped bring deliverance to her people.',
    Icons.workspace_premium_rounded,
    [
      _StoryPassage(17, 4, 1, 'Esther 4 · Esther chooses courage'),
      _StoryPassage(17, 7, 1, 'Esther 7 · The plot is exposed'),
    ],
  ),
  _BibleStory(
    'The Fiery Furnace',
    'Faith that would not bow',
    'Shadrach, Meshach, and Abednego refused to worship the king’s golden image. They were thrown into a blazing furnace, but God preserved them, and the king saw a fourth figure walking with them in the fire.',
    Icons.whatshot_rounded,
    [_StoryPassage(27, 3, 1, 'Daniel 3 · God protects his servants')],
  ),
  _BibleStory(
    'Jonah and the Great Fish',
    'Running from God and learning mercy',
    'Jonah fled from God’s call to warn Nineveh, but a storm and a great fish turned him back. Nineveh repented when Jonah preached, and God used the prophet’s anger to teach him about compassion and mercy.',
    Icons.sailing_rounded,
    [
      _StoryPassage(32, 1, 1, 'Jonah 1 · Jonah runs away'),
      _StoryPassage(32, 2, 1, 'Jonah 2 · Jonah prays'),
      _StoryPassage(32, 3, 1, 'Jonah 3 · Nineveh repents'),
      _StoryPassage(32, 4, 1, 'Jonah 4 · God teaches mercy'),
    ],
  ),
  _BibleStory(
    'Jesus Feeds Five Thousand',
    'A small offering becomes enough',
    'A large crowd followed Jesus into a remote place. With five loaves and two fish, Jesus gave thanks and fed everyone until they were satisfied, with twelve baskets of pieces left over.',
    Icons.restaurant_rounded,
    [_StoryPassage(41, 6, 30, 'Mark 6:30–44 · Jesus feeds the crowd')],
  ),
  _BibleStory(
    'Jesus and Zacchaeus',
    'A changed life welcomes salvation',
    'Zacchaeus climbed a tree to see Jesus above the crowd. Jesus called him down and entered his home, and the tax collector responded with repentance, generosity, and a promise to repay those he had cheated.',
    Icons.park_rounded,
    [_StoryPassage(42, 19, 1, 'Luke 19:1–10 · Jesus seeks the lost')],
  ),
  _BibleStory(
    'The Day of Pentecost',
    'The Holy Spirit empowers the church',
    'As the disciples gathered in Jerusalem, the Holy Spirit came with the sound of a rushing wind and tongues like fire. They spoke in other languages, Peter proclaimed Jesus, and thousands received the message and were baptized.',
    Icons.air_rounded,
    [_StoryPassage(44, 2, 1, 'Acts 2 · The Holy Spirit is given')],
  ),
  _BibleStory(
    'Saul Meets Jesus',
    'A persecutor becomes a witness',
    'While traveling to arrest believers in Damascus, Saul was stopped by a light from heaven and encountered the risen Jesus. After Ananias prayed for him, Saul regained his sight, was baptized, and began proclaiming Jesus.',
    Icons.flash_on_rounded,
    [_StoryPassage(44, 9, 1, 'Acts 9:1–31 · Saul’s life is changed')],
  ),
  _BibleStory(
    'Ruth and Naomi',
    'Loyal love and redemption',
    'Ruth remained faithfully beside Naomi, gathered grain in Bethlehem, and found kindness in Boaz. Their story traces God’s quiet provision through loyalty and redemption.',
    Icons.spa_rounded,
    [
      _StoryPassage(8, 1, 1, 'Ruth 1 • Ruth stays with Naomi'),
      _StoryPassage(8, 4, 1, 'Ruth 4 • Boaz redeems'),
    ],
    people: ['Ruth', 'Naomi', 'Boaz'],
    lessons: ['Faithfulness matters', 'God works through ordinary kindness'],
    related: ['The Birth of Jesus'],
  ),
  _BibleStory(
    'Samson',
    'Strength and surrender',
    'God gave Samson extraordinary strength, yet his impulsive choices brought loss. In his final prayer he turned again to God.',
    Icons.fitness_center_rounded,
    [
      _StoryPassage(7, 13, 1, 'Judges 13 • Samson’s birth'),
      _StoryPassage(7, 16, 1, 'Judges 16 • Samson’s final stand'),
    ],
    people: ['Samson', 'Delilah'],
    lessons: ['Gifts need faithful character', 'God hears honest repentance'],
  ),
  _BibleStory(
    'Jesus Is Baptized',
    'The beloved Son begins his ministry',
    'Jesus came to John at the Jordan and was baptized. The Spirit descended like a dove and the Father declared his delight in his Son.',
    Icons.water_rounded,
    [_StoryPassage(40, 3, 13, 'Matthew 3:13–17 • Jesus is baptized')],
    people: ['Jesus', 'John the Baptist'],
    lessons: ['Jesus identifies with humanity', 'God delights in his Son'],
  ),
  _BibleStory(
    'Jesus Is Tempted',
    'Faithful in the wilderness',
    'After fasting forty days, Jesus resisted the tempter by trusting and speaking God’s Word.',
    Icons.landscape_rounded,
    [_StoryPassage(40, 4, 1, 'Matthew 4:1–11 • Jesus resists temptation')],
    people: ['Jesus'],
    lessons: [
      'Scripture strengthens resistance',
      'Faithfulness matters in private',
    ],
  ),
  _BibleStory(
    'Calling the Disciples',
    'Ordinary people follow Jesus',
    'Jesus called fishermen and others to leave their old lives, learn from him, and become fishers of people.',
    Icons.group_add_rounded,
    [_StoryPassage(42, 5, 1, 'Luke 5:1–11 • The first disciples')],
    people: ['Jesus', 'Peter', 'James', 'John'],
    lessons: ['Jesus calls ordinary people', 'Discipleship is active trust'],
  ),
  _BibleStory(
    'The Sermon on the Mount',
    'Life in God’s kingdom',
    'Jesus taught about blessing, prayer, love of enemies, trust, and building life upon his words.',
    Icons.record_voice_over_rounded,
    [_StoryPassage(40, 5, 1, 'Matthew 5–7 • Jesus teaches')],
    people: ['Jesus', 'The disciples', 'The crowds'],
    lessons: ['Kingdom life begins in the heart', 'Practice Jesus’ words'],
  ),
  _BibleStory(
    'Jesus Walks on Water',
    'Take courage; do not be afraid',
    'During a stormy night Jesus came to his disciples walking on the sea. Peter faltered in fear and was immediately rescued.',
    Icons.directions_walk_rounded,
    [_StoryPassage(40, 14, 22, 'Matthew 14:22–33 • Jesus walks on the sea')],
    people: ['Jesus', 'Peter', 'The disciples'],
    lessons: ['Look to Jesus in fear', 'Jesus is ready to rescue'],
  ),
  _BibleStory(
    'The Transfiguration',
    'The glory of Jesus revealed',
    'Jesus shone with glory as Moses and Elijah appeared. The Father told the disciples to listen to his beloved Son.',
    Icons.brightness_7_rounded,
    [_StoryPassage(40, 17, 1, 'Matthew 17:1–13 • Jesus is transfigured')],
    people: ['Jesus', 'Peter', 'James', 'John'],
    lessons: ['Jesus fulfills Scripture', 'Listen to Jesus'],
  ),
  _BibleStory(
    'Jesus Raises Lazarus',
    'The resurrection and the life',
    'Jesus wept with Martha and Mary, then called Lazarus out of the tomb, revealing compassion and authority over death.',
    Icons.favorite_rounded,
    [_StoryPassage(43, 11, 1, 'John 11 • Lazarus is raised')],
    people: ['Jesus', 'Lazarus', 'Martha', 'Mary'],
    lessons: [
      'Jesus meets grief with compassion',
      'Death does not have the final word',
    ],
  ),
  _BibleStory(
    'The Last Supper',
    'Remembering Jesus’ covenant',
    'Jesus washed his disciples’ feet and shared bread and the cup, teaching them to remember him and love one another.',
    Icons.dinner_dining_rounded,
    [
      _StoryPassage(42, 22, 7, 'Luke 22:7–23 • Bread and the cup'),
      _StoryPassage(43, 13, 1, 'John 13 • Jesus serves'),
    ],
    people: ['Jesus', 'The disciples'],
    lessons: ['Jesus leads through service', 'Remember his love'],
  ),
  _BibleStory(
    'The Crucifixion',
    'Love displayed at the cross',
    'Jesus was crucified at Golgotha, forgave his enemies, and entrusted himself to the Father.',
    Icons.church_rounded,
    [_StoryPassage(42, 23, 26, 'Luke 23:26–49 • Jesus is crucified')],
    people: ['Jesus', 'Mary', 'The disciples'],
    lessons: ['God’s love is costly', 'Jesus offers forgiveness'],
  ),
  _BibleStory(
    'Paul’s Missionary Journeys',
    'The good news crosses borders',
    'Led by the Spirit, Paul and his companions carried the message of Jesus through cities and cultures.',
    Icons.map_rounded,
    [
      _StoryPassage(44, 13, 1, 'Acts 13 • The journey begins'),
      _StoryPassage(44, 16, 1, 'Acts 16 • Philippi'),
      _StoryPassage(44, 19, 1, 'Acts 19 • Ephesus'),
    ],
    people: ['Paul', 'Barnabas', 'Silas', 'Timothy'],
    lessons: ['The gospel is for every people', 'Faithfulness perseveres'],
  ),
  _BibleStory(
    'Hagar in the Wilderness',
    'God sees and hears the overlooked',
    'Alone in the wilderness, Hagar encountered God, who heard her distress and promised a future for her son Ishmael. She called the Lord the God who sees her.',
    Icons.visibility_rounded,
    [
      _StoryPassage(1, 16, 7, 'Genesis 16:7-13 - God meets Hagar'),
      _StoryPassage(1, 21, 14, 'Genesis 21:14-20 - God hears Ishmael'),
    ],
    people: ['Hagar', 'Ishmael'],
    lessons: ['God sees people in distress', 'God hears the vulnerable'],
  ),
  _BibleStory(
    'Jacob and Esau Reconcile',
    'A long-awaited meeting and a choice to forgive',
    'After years apart, Jacob returned home afraid to meet Esau. Esau ran to welcome him, and the brothers wept together, turning a meeting filled with fear into a moment of reconciliation.',
    Icons.handshake_rounded,
    [_StoryPassage(1, 33, 1, 'Genesis 33:1-11 - The brothers meet again')],
    people: ['Jacob', 'Esau'],
    lessons: [
      'Reconciliation can begin with welcome',
      'Choose peace after conflict',
    ],
  ),
  _BibleStory(
    'Moses and the Burning Bush',
    'A call to lead God’s people to freedom',
    'While tending sheep, Moses saw a bush burning without being consumed. God called him by name and sent him to lead the Israelites out of slavery in Egypt.',
    Icons.local_fire_department_rounded,
    [_StoryPassage(2, 3, 1, 'Exodus 3:1-12 - God calls Moses')],
    people: ['Moses', 'The Lord'],
    lessons: [
      'God hears the cries of the oppressed',
      'God equips those he calls',
    ],
  ),
  _BibleStory(
    'Deborah and Barak',
    'Courage and leadership in a time of trouble',
    'The prophet Deborah guided Israel and called Barak to gather an army against Sisera. With Deborah beside him, Barak led the people to victory and the land had peace.',
    Icons.shield_rounded,
    [
      _StoryPassage(7, 4, 4, 'Judges 4:4-16 - Deborah and Barak'),
      _StoryPassage(7, 5, 1, 'Judges 5 - Deborah and Barak sing'),
    ],
    people: ['Deborah', 'Barak', 'Jael'],
    lessons: [
      'Use courage to serve others',
      'Leadership can strengthen a community',
    ],
  ),
  _BibleStory(
    'Hannah’s Prayer',
    'A heartfelt prayer and a promise kept',
    'Hannah prayed with deep sorrow for a child. After Samuel was born, she gave thanks to God and kept her promise to dedicate him to serve at the house of the Lord.',
    Icons.volunteer_activism_rounded,
    [
      _StoryPassage(9, 1, 9, '1 Samuel 1:9-20 - Hannah prays'),
      _StoryPassage(9, 1, 24, '1 Samuel 1:24-28 - Hannah brings Samuel'),
    ],
    people: ['Hannah', 'Samuel', 'Eli'],
    lessons: [
      'Bring honest feelings to God',
      'Remember gratitude when prayers are answered',
    ],
  ),
  _BibleStory(
    'Nehemiah Rebuilds Jerusalem’s Wall',
    'Prayer, teamwork, and perseverance',
    'When Nehemiah heard that Jerusalem’s wall lay in ruins, he prayed and asked the king for help. He organized the people to rebuild despite opposition, and the wall was completed through their shared effort.',
    Icons.construction_rounded,
    [
      _StoryPassage(16, 1, 1, 'Nehemiah 1 - Nehemiah hears the news'),
      _StoryPassage(16, 2, 11, 'Nehemiah 2:11-20 - The work begins'),
      _StoryPassage(16, 6, 15, 'Nehemiah 6:15-16 - The wall is finished'),
    ],
    people: ['Nehemiah', 'The people of Jerusalem'],
    lessons: [
      'Prayer and action work together',
      'Persevere through opposition',
    ],
  ),
  _BibleStory(
    'Mary Visits Elizabeth',
    'Two women celebrate God’s promise',
    'After learning she would give birth to Jesus, Mary visited her relative Elizabeth. Elizabeth welcomed her with joy, and Mary responded with a song praising God’s faithfulness.',
    Icons.family_restroom_rounded,
    [_StoryPassage(42, 1, 39, 'Luke 1:39-56 - Mary visits Elizabeth')],
    people: ['Mary', 'Elizabeth'],
    lessons: [
      'Share joy and encouragement',
      'Give thanks for God’s faithfulness',
    ],
  ),
  _BibleStory(
    'Mary and Martha Welcome Jesus',
    'Making room to listen and be present',
    'Martha welcomed Jesus into her home and became busy with preparations, while Mary sat and listened to him. Jesus gently reminded Martha that listening to his teaching mattered most in that moment.',
    Icons.home_rounded,
    [_StoryPassage(42, 10, 38, 'Luke 10:38-42 - Jesus visits the sisters')],
    people: ['Jesus', 'Mary', 'Martha'],
    lessons: ['Make time to listen', 'Welcome others with attention'],
  ),
  _BibleStory(
    'Jesus Heals Ten People with Leprosy',
    'Healing, faith, and gratitude',
    'Jesus met ten people with leprosy who called out for mercy. As they went to the priests they were healed, and one returned to thank Jesus and praise God.',
    Icons.healing_rounded,
    [_StoryPassage(42, 17, 11, 'Luke 17:11-19 - One returns to give thanks')],
    people: ['Jesus', 'Ten people with leprosy'],
    lessons: ['Remember to give thanks', 'Mercy reaches people on the margins'],
  ),
  _BibleStory(
    'Philip and the Ethiopian Official',
    'Scripture explained and good news shared',
    'An Ethiopian official was reading Isaiah but wanted help understanding it. Philip explained how the passage pointed to Jesus, and the official chose to be baptized.',
    Icons.menu_book_rounded,
    [_StoryPassage(44, 8, 26, 'Acts 8:26-40 - Philip explains Scripture')],
    people: ['Philip', 'The Ethiopian official'],
    lessons: [
      'Ask questions as you read Scripture',
      'Share the good news with everyone',
    ],
  ),
  _BibleStory(
    'Peter Is Freed from Prison',
    'The church prays while Peter is in danger',
    'While Peter was held in prison, the church prayed for him. An angel led him past the guards and out of the prison, and Peter went to the believers who were gathered in prayer.',
    Icons.lock_open_rounded,
    [_StoryPassage(44, 12, 1, 'Acts 12:1-17 - Peter leaves prison')],
    people: ['Peter', 'James', 'Herod', 'The believers'],
    lessons: [
      'Pray for people in danger',
      'Stay hopeful in hard circumstances',
    ],
  ),
  _BibleStory(
    'Paul and Silas Sing in Prison',
    'Praise and hope in a difficult place',
    'After being beaten and imprisoned in Philippi, Paul and Silas prayed and sang hymns. An earthquake opened the prison doors, and the jailer and his household heard the good news and were baptized.',
    Icons.music_note_rounded,
    [_StoryPassage(44, 16, 16, 'Acts 16:16-34 - The jailer believes')],
    people: ['Paul', 'Silas', 'The jailer'],
    lessons: [
      'Hold on to hope in difficulty',
      'Respond to others with compassion',
    ],
  ),
  _BibleStory(
    'Elisha and the Shunammite’s Son',
    'Hospitality, grief, and renewed hope',
    'A Shunammite woman welcomed Elisha into her home. When her son later died, she sought the prophet, and God restored the boy to life through Elisha.',
    Icons.family_restroom_rounded,
    [_StoryPassage(12, 4, 8, '2 Kings 4:8-37 - Elisha and the Shunammite')],
    people: ['Elisha', 'The Shunammite woman', 'Her son'],
    lessons: ['Show generous hospitality', 'Bring grief honestly before God'],
  ),
  _BibleStory(
    'Naaman Is Healed',
    'Humility opens the way to healing',
    'Naaman, a commander from Aram, came to Elisha seeking healing. He resisted the prophet’s simple instruction at first, but after washing in the Jordan seven times, his skin was restored.',
    Icons.healing_rounded,
    [_StoryPassage(12, 5, 1, '2 Kings 5:1-15 - Naaman is healed')],
    people: ['Naaman', 'Elisha', 'The servant girl'],
    lessons: ['Listen with humility', 'God’s care reaches beyond Israel'],
  ),
  _BibleStory(
    'The Widow’s Offering',
    'A small gift given with great devotion',
    'Jesus watched people place their offerings in the temple treasury. He pointed out a poor widow who gave two small coins, explaining to his disciples that she had given more than the others because she gave out of her poverty.',
    Icons.volunteer_activism_rounded,
    [_StoryPassage(41, 12, 41, 'Mark 12:41-44 - The widow gives two coins')],
    people: ['Jesus', 'The widow', 'The disciples'],
    lessons: ['Value the heart behind a gift', 'Give with sincere devotion'],
  ),
  _BibleStory(
    'Jesus Heals Bartimaeus',
    'A persistent cry for mercy is heard',
    'Bartimaeus called out to Jesus as he passed through Jericho. Though the crowd tried to quiet him, Jesus stopped, listened, and restored his sight.',
    Icons.remove_red_eye_rounded,
    [_StoryPassage(41, 10, 46, 'Mark 10:46-52 - Bartimaeus receives sight')],
    people: ['Jesus', 'Bartimaeus', 'The crowd'],
    lessons: [
      'Bring your need to Jesus',
      'Make room to hear people others overlook',
    ],
  ),
  _BibleStory(
    'Thomas Meets the Risen Jesus',
    'Doubt meets the risen Christ',
    'Thomas was absent when Jesus first appeared to the disciples and struggled to believe their report. Jesus later came to him, and Thomas responded by confessing Jesus as his Lord and God.',
    Icons.light_mode_rounded,
    [_StoryPassage(43, 20, 24, 'John 20:24-29 - Thomas believes')],
    people: ['Jesus', 'Thomas', 'The disciples'],
    lessons: [
      'Bring honest questions into the light',
      'The risen Jesus meets his disciples',
    ],
  ),
  _BibleStory(
    'Jacob’s Dream at Bethel',
    'God meets Jacob on the road',
    'As Jacob traveled away from home, he dreamed of a stairway reaching from earth to heaven. God repeated the promises given to Abraham and Isaac and assured Jacob that he would be with him.',
    Icons.nights_stay_rounded,
    [_StoryPassage(1, 28, 10, 'Genesis 28:10-22 - Jacob’s dream')],
    people: ['Jacob', 'God'],
    lessons: [
      'Remember God’s promises',
      'Trust God while traveling into the unknown',
    ],
  ),
  _BibleStory(
    'Israel Crosses the Jordan',
    'A new step into the promised land',
    'The priests carrying the ark stepped into the Jordan, and the waters stopped so the people could cross on dry ground. Joshua set up stones as a reminder of what God had done.',
    Icons.water_rounded,
    [
      _StoryPassage(6, 3, 14, 'Joshua 3:14-17 - The people cross'),
      _StoryPassage(6, 4, 1, 'Joshua 4:1-9 - Stones of remembrance'),
    ],
    people: ['Joshua', 'The priests', 'Israel'],
    lessons: ['Remember God’s faithfulness', 'Take the next step with courage'],
  ),
  _BibleStory(
    'Elijah and the Widow’s Oil',
    'God provides during a famine',
    'During a famine, a widow shared her last meal with Elijah. Her jar of flour and jug of oil did not run out, and God sustained her household through the difficult days.',
    Icons.water_drop_rounded,
    [
      _StoryPassage(
        11,
        17,
        8,
        '1 Kings 17:8-16 - Flour and oil do not run out',
      ),
    ],
    people: ['Elijah', 'The widow of Zarephath', 'Her son'],
    lessons: [
      'Practice generosity in hard times',
      'Trust God for daily provision',
    ],
  ),
  _BibleStory(
    'Josiah Finds the Book of the Law',
    'A rediscovered book leads to renewal',
    'During repairs to the temple, the Book of the Law was found and read to King Josiah. He humbled himself, gathered the people, and renewed their commitment to follow God.',
    Icons.menu_book_rounded,
    [_StoryPassage(12, 22, 8, '2 Kings 22:8-20 - The book is found')],
    people: ['Josiah', 'Hilkiah', 'Shaphan'],
    lessons: [
      'Listen carefully to Scripture',
      'Let what you learn shape your choices',
    ],
  ),
  _BibleStory(
    'Ezekiel’s Valley of Dry Bones',
    'A vision of hope and renewal',
    'Ezekiel saw a valley filled with dry bones. In the vision, the bones came together and received breath. God used the picture to promise hope and restoration to a people who felt lost.',
    Icons.lightbulb_outline_rounded,
    [_StoryPassage(26, 37, 1, 'Ezekiel 37:1-14 - The valley comes to life')],
    people: ['Ezekiel', 'The people of Israel'],
    lessons: [
      'Bring hopelessness honestly to God',
      'Hold on to hope in seasons of loss',
    ],
  ),
  _BibleStory(
    'A Wedding in Cana',
    'Jesus performs his first sign',
    'At a wedding in Cana, the wine ran out. Jesus told the servants to fill jars with water, which became wine. John records this as the first of Jesus’ signs, revealing his glory to his disciples.',
    Icons.wb_sunny_rounded,
    [_StoryPassage(43, 2, 1, 'John 2:1-11 - Water becomes wine')],
    people: ['Jesus', 'Mary', 'The disciples', 'The servants'],
    lessons: [
      'Bring needs to Jesus',
      'Notice how Jesus cares for ordinary moments',
    ],
  ),
  _BibleStory(
    'Nicodemus Visits Jesus',
    'A conversation about new life',
    'Nicodemus came to Jesus at night with questions. Jesus spoke with him about being born again and about God’s love for the world, inviting him to understand life through the Spirit.',
    Icons.question_answer_rounded,
    [_StoryPassage(43, 3, 1, 'John 3:1-21 - Jesus teaches Nicodemus')],
    people: ['Jesus', 'Nicodemus'],
    lessons: ['Bring sincere questions to Jesus', 'Keep seeking understanding'],
  ),
  _BibleStory(
    'Jesus Meets a Samaritan Woman',
    'Living water and a changed witness',
    'Jesus spoke with a Samaritan woman at a well and offered her living water. Their conversation led her to tell people in her town about Jesus, and many came to hear him for themselves.',
    Icons.water_drop_rounded,
    [_StoryPassage(43, 4, 4, 'John 4:4-30 - Jesus speaks at the well')],
    people: ['Jesus', 'The Samaritan woman', 'The people of Sychar'],
    lessons: [
      'Treat every person with dignity',
      'Share what you have discovered about Jesus',
    ],
  ),
  _BibleStory(
    'The Road to Emmaus',
    'Hope dawns as Scripture is opened',
    'Two disciples walked away from Jerusalem grieving after Jesus’ death. The risen Jesus joined them, explained the Scriptures, and was recognized when he broke bread with them.',
    Icons.directions_walk_rounded,
    [
      _StoryPassage(
        42,
        24,
        13,
        'Luke 24:13-35 - Jesus walks with two disciples',
      ),
    ],
    people: ['Jesus', 'Cleopas', 'Another disciple'],
    lessons: [
      'Read Scripture with hope',
      'Look for ways God meets people in grief',
    ],
  ),
  _BibleStory(
    'Lydia Welcomes the Good News',
    'An open heart opens a home',
    'Lydia, a seller of purple cloth, listened to Paul near Philippi. The Lord opened her heart to his message, and she and her household were baptized. She then welcomed Paul and his companions into her home.',
    Icons.home_rounded,
    [
      _StoryPassage(
        44,
        16,
        11,
        'Acts 16:11-15 - Lydia believes and welcomes Paul',
      ),
    ],
    people: ['Lydia', 'Paul', 'Silas'],
    lessons: ['Welcome others generously', 'Use your gifts and home to serve'],
  ),
  _BibleStory(
    'Tabitha Is Restored to Life',
    'A community remembers a life of kindness',
    'Tabitha was known for doing good and helping people in need. After she died, Peter prayed and told her to get up. Her return to life brought comfort to the community and led many to believe.',
    Icons.favorite_rounded,
    [_StoryPassage(44, 9, 36, 'Acts 9:36-42 - Peter visits Tabitha')],
    people: ['Tabitha (Dorcas)', 'Peter', 'The widows'],
    lessons: [
      'Let kindness be part of your daily life',
      'Care for people who need support',
    ],
  ),
  _BibleStory(
    'Paul Survives a Shipwreck',
    'Courage and care in a dangerous storm',
    'A violent storm battered the ship carrying Paul to Rome. Paul urged everyone to eat and assured them that lives would be spared. The ship broke apart near an island, but everyone reached shore safely.',
    Icons.storm_rounded,
    [_StoryPassage(44, 27, 13, 'Acts 27:13-44 - The ship reaches shore')],
    people: ['Paul', 'The sailors', 'The soldiers'],
    lessons: [
      'Offer calm encouragement in a crisis',
      'Look after others when everyone is under pressure',
    ],
  ),
  _BibleStory(
    'Abraham Welcomes His Visitors',
    'A promise at the tent of Mamre',
    'Abraham welcomed three visitors and offered them a meal. During the visit, he heard the promise that Sarah would have a son, though both were advanced in age.',
    Icons.dining_rounded,
    [_StoryPassage(1, 18, 1, 'Genesis 18:1-15 - Visitors bring a promise')],
    people: ['Abraham', 'Sarah', 'The visitors'],
    lessons: ['Practice generous hospitality', 'Bring honest questions to God'],
  ),
  _BibleStory(
    'Hagar and Ishmael in the Wilderness',
    'God hears a mother and her child',
    'After Hagar and Ishmael were sent away, they ran out of water in the wilderness. God heard the boy and showed Hagar a well, providing for them and promising a future for Ishmael.',
    Icons.water_drop_rounded,
    [_StoryPassage(1, 21, 14, 'Genesis 21:14-21 - God hears Ishmael')],
    people: ['Hagar', 'Ishmael'],
    lessons: ['Notice people who feel overlooked', 'Ask for help in hardship'],
  ),
  _BibleStory(
    'A Bride for Isaac',
    'A journey guided by prayer',
    'Abraham’s servant prayed for guidance while searching for a wife for Isaac. Rebekah offered water to him and his camels, and she agreed to travel to meet Isaac.',
    Icons.favorite_rounded,
    [_StoryPassage(1, 24, 10, 'Genesis 24:10-27 - Rebekah at the well')],
    people: ['Rebekah', 'Isaac', 'Abraham’s servant'],
    lessons: ['Show practical kindness', 'Seek wisdom in important choices'],
  ),
  _BibleStory(
    'Jacob Wrestles at Peniel',
    'A night that changes a name',
    'On the night before meeting Esau, Jacob wrestled with a mysterious man until daybreak. Jacob received the name Israel and called the place Peniel, saying he had seen God face to face.',
    Icons.nightlight_round,
    [_StoryPassage(1, 32, 22, 'Genesis 32:22-32 - Jacob is renamed')],
    people: ['Jacob'],
    lessons: [
      'Bring fear honestly before God',
      'Remember that change can come through struggle',
    ],
  ),
  _BibleStory(
    'Joseph Interprets Pharaoh’s Dreams',
    'Wisdom prepares a nation for famine',
    'Pharaoh’s troubling dreams left Egypt’s wise men without an answer. Joseph explained that seven years of plenty would be followed by famine, and Pharaoh appointed him to prepare the land.',
    Icons.psychology_rounded,
    [_StoryPassage(1, 41, 14, 'Genesis 41:14-40 - Joseph before Pharaoh')],
    people: ['Joseph', 'Pharaoh'],
    lessons: [
      'Use abilities to serve others',
      'Prepare thoughtfully for difficult seasons',
    ],
  ),
  _BibleStory(
    'The First Passover',
    'A meal remembered through generations',
    'Before leaving Egypt, Israel was instructed to share a Passover meal and mark their doors. The account connects the meal with the night God brought the people out of slavery.',
    Icons.restaurant_rounded,
    [_StoryPassage(2, 12, 1, 'Exodus 12:1-14 - Passover instructions')],
    people: ['Moses', 'Aaron', 'The people of Israel'],
    lessons: ['Remember deliverance', 'Pass on meaningful stories of faith'],
  ),
  _BibleStory(
    'Water from the Rock',
    'A thirsty people receive provision',
    'In the wilderness, the people complained that they had no water. God told Moses to strike the rock at Horeb, and water came out for the people to drink.',
    Icons.water_rounded,
    [_StoryPassage(2, 17, 1, 'Exodus 17:1-7 - Water at Horeb')],
    people: ['Moses', 'The people of Israel'],
    lessons: ['Bring needs honestly to God', 'Notice provision in hard places'],
  ),
  _BibleStory(
    'Balaam’s Donkey Speaks',
    'A surprising warning on the road',
    'As Balaam traveled, his donkey turned aside from an angel blocking the way. God enabled the donkey to speak, and Balaam finally saw the danger and heard the angel’s warning.',
    Icons.pets_rounded,
    [_StoryPassage(4, 22, 21, 'Numbers 22:21-35 - Balaam and his donkey')],
    people: ['Balaam', 'The donkey'],
    lessons: [
      'Listen when a warning interrupts your plans',
      'Stay open to correction',
    ],
  ),
  _BibleStory(
    'Rahab Helps the Israelite Spies',
    'Courage in a dangerous city',
    'Rahab hid two Israelite spies in Jericho and helped them escape. She asked them to protect her family when the city was taken, and they gave her a sign to identify her home.',
    Icons.shield_rounded,
    [_StoryPassage(6, 2, 1, 'Joshua 2:1-21 - Rahab hides the spies')],
    people: ['Rahab', 'The two spies'],
    lessons: [
      'Act courageously for what is right',
      'Keep promises made to others',
    ],
  ),
  _BibleStory(
    'Samuel Anoints David',
    'A shepherd is chosen as king',
    'God sent Samuel to Jesse’s house to anoint one of his sons. David was called in from tending sheep, and Samuel anointed him while his family watched.',
    Icons.oil_barrel_rounded,
    [_StoryPassage(9, 16, 1, '1 Samuel 16:1-13 - David is anointed')],
    people: ['Samuel', 'David', 'Jesse'],
    lessons: [
      'Look beyond outward appearance',
      'Be faithful in ordinary responsibilities',
    ],
  ),
  _BibleStory(
    'Jonathan and David’s Covenant',
    'A friendship marked by loyalty',
    'Jonathan and David formed a deep friendship. Jonathan gave David his robe and weapons, and later risked his own safety to protect David from Saul.',
    Icons.handshake_rounded,
    [_StoryPassage(9, 18, 1, '1 Samuel 18:1-4 - Jonathan and David')],
    people: ['Jonathan', 'David'],
    lessons: [
      'Protect a friend’s well-being',
      'Practice loyalty and generosity',
    ],
  ),
  _BibleStory(
    'The Ark Comes to Jerusalem',
    'A city celebrates together',
    'David and the people brought the ark of God to Jerusalem with music and celebration. David danced before the Lord, and the city shared in the joyful procession.',
    Icons.music_note_rounded,
    [_StoryPassage(10, 6, 12, '2 Samuel 6:12-19 - The ark enters Jerusalem')],
    people: ['David', 'The people of Israel'],
    lessons: [
      'Celebrate together with gratitude',
      'Keep worship centered on God',
    ],
  ),
  _BibleStory(
    'Solomon Dedicates the Temple',
    'A prayer for God’s presence',
    'At the temple dedication, Solomon prayed before the people and asked God to hear prayers made there. The glory of the Lord filled the house as the people gathered.',
    Icons.temple_buddhist_rounded,
    [_StoryPassage(11, 8, 22, '1 Kings 8:22-30 - Solomon’s dedication prayer')],
    people: ['Solomon', 'The people of Israel'],
    lessons: ['Pray for the needs of others', 'Dedicate important work to God'],
  ),
  _BibleStory(
    'The Queen of Sheba Visits Solomon',
    'A ruler comes to hear wisdom',
    'The queen of Sheba traveled to Jerusalem with difficult questions for Solomon. She saw his wisdom and the order of his kingdom, then praised the Lord for placing him on the throne.',
    Icons.castle_rounded,
    [_StoryPassage(11, 10, 1, '1 Kings 10:1-13 - The queen visits')],
    people: ['The queen of Sheba', 'Solomon'],
    lessons: ['Ask thoughtful questions', 'Use wisdom in service of others'],
  ),
  _BibleStory(
    'Elijah and the Widow’s Son',
    'A grieving mother receives her son',
    'A widow in Zarephath grieved when her son became ill and died. Elijah prayed, and the child revived. The woman recognized that God’s word through Elijah was true.',
    Icons.favorite_rounded,
    [_StoryPassage(11, 17, 17, '1 Kings 17:17-24 - The child is restored')],
    people: ['Elijah', 'The widow', 'Her son'],
    lessons: [
      'Stay beside people who grieve',
      'Bring sorrow honestly into prayer',
    ],
  ),
  _BibleStory(
    'The Floating Axe Head',
    'Help for a small but urgent loss',
    'While a group of prophets was building a place to live, an axe head fell into the Jordan. Elisha threw a stick into the water, and the iron floated so the man could recover it.',
    Icons.build_rounded,
    [_StoryPassage(12, 6, 1, '2 Kings 6:1-7 - The axe head floats')],
    people: ['Elisha', 'The prophets’ student'],
    lessons: [
      'Care about the practical needs of others',
      'Ask for help when something is lost',
    ],
  ),
  _BibleStory(
    'Hezekiah Prays for Jerusalem',
    'A threatening letter is brought to God',
    'When Assyria threatened Jerusalem, King Hezekiah spread the letter before the Lord and prayed. Isaiah brought a message that the city would be delivered from the Assyrian king.',
    Icons.mark_email_read_rounded,
    [_StoryPassage(12, 19, 14, '2 Kings 19:14-20 - Hezekiah’s prayer')],
    people: ['Hezekiah', 'Isaiah'],
    lessons: [
      'Bring frightening news to God in prayer',
      'Seek wise counsel in a crisis',
    ],
  ),
  _BibleStory(
    'Ezra Reads the Law',
    'A community listens and responds',
    'Ezra read the book of the Law aloud to the people gathered in Jerusalem. The teachers helped the listeners understand, and the people responded with worship and renewed commitment.',
    Icons.menu_book_rounded,
    [_StoryPassage(16, 8, 1, 'Nehemiah 8:1-12 - The law is read')],
    people: ['Ezra', 'Nehemiah', 'The gathered people'],
    lessons: [
      'Read Scripture carefully together',
      'Make its meaning understandable',
    ],
  ),
  _BibleStory(
    'Job’s Restoration',
    'A life rebuilt after deep loss',
    'After Job endured loss and painful questions, God spoke with him. Job responded humbly, and the account describes his family and prosperity being restored.',
    Icons.wb_sunny_rounded,
    [_StoryPassage(18, 42, 1, 'Job 42:1-17 - Job’s life is restored')],
    people: ['Job', 'Job’s friends'],
    lessons: [
      'Listen humbly when life is difficult',
      'Offer presence before easy answers',
    ],
  ),
  _BibleStory(
    'Jeremiah Visits the Potter',
    'A clay vessel becomes a message',
    'God sent Jeremiah to watch a potter working at the wheel. When the vessel was spoiled, the potter reshaped it, and God used the scene to speak about the people of Judah.',
    Icons.palette_rounded,
    [_StoryPassage(24, 18, 1, 'Jeremiah 18:1-11 - The potter and the clay')],
    people: ['Jeremiah', 'The potter'],
    lessons: [
      'Let correction reshape your choices',
      'Read prophetic images in their context',
    ],
  ),
  _BibleStory(
    'Daniel Explains the King’s Dream',
    'A mystery answered through prayer',
    'Nebuchadnezzar demanded that his wise men reveal and interpret a dream. Daniel and his friends prayed for mercy, and God revealed the mystery to Daniel, who gave thanks before speaking to the king.',
    Icons.auto_awesome_rounded,
    [_StoryPassage(27, 2, 1, 'Daniel 2:1-23 - The dream is revealed')],
    people: ['Daniel', 'Hananiah', 'Mishael', 'Azariah'],
    lessons: [
      'Pray with others when facing hard problems',
      'Give credit to God for wisdom',
    ],
  ),
  _BibleStory(
    'The Birth of John the Baptist',
    'A promised child brings joy',
    'An angel told Zechariah that Elizabeth would have a son who would prepare people for the Lord. Their son was named John, and Zechariah praised God when his speech returned.',
    Icons.child_friendly_rounded,
    [_StoryPassage(42, 1, 5, 'Luke 1:5-25, 57-80 - John is born')],
    people: ['Zechariah', 'Elizabeth', 'John'],
    lessons: [
      'Wait with hope',
      'Celebrate the good others bring into the world',
    ],
  ),
  _BibleStory(
    'Jesus at the Temple as a Boy',
    'A young Jesus listens and asks questions',
    'When Jesus was twelve, his family found him in the temple after the Passover festival. He was listening to the teachers and asking questions, and those who heard him were amazed.',
    Icons.school_rounded,
    [_StoryPassage(42, 2, 41, 'Luke 2:41-52 - Jesus among the teachers')],
    people: ['Jesus', 'Mary', 'Joseph'],
    lessons: ['Stay curious about Scripture', 'Make space to listen and learn'],
  ),
  _BibleStory(
    'Friends Lower a Man Through the Roof',
    'Determined friends bring someone to Jesus',
    'Four friends carried a paralyzed man to Jesus, but the crowded house blocked their way. They opened the roof and lowered him down, and Jesus forgave and healed the man.',
    Icons.roofing_rounded,
    [_StoryPassage(41, 2, 1, 'Mark 2:1-12 - The paralyzed man is healed')],
    people: ['Jesus', 'The paralyzed man', 'His friends'],
    lessons: [
      'Help people reach the care they need',
      'Faith can include persistent action',
    ],
  ),
  _BibleStory(
    'Jairus Asks Jesus to Help His Daughter',
    'Hope in a family’s moment of fear',
    'Jairus asked Jesus to come because his daughter was dying. Though news came that she had died, Jesus went to the house, took her by the hand, and told her to get up.',
    Icons.family_restroom_rounded,
    [_StoryPassage(41, 5, 21, 'Mark 5:21-43 - Jairus’s daughter')],
    people: ['Jesus', 'Jairus', 'Jairus’s daughter'],
    lessons: [
      'Stay with people through uncertainty',
      'Bring urgent needs to Jesus',
    ],
  ),
  _BibleStory(
    'A Woman Is Healed by Touching Jesus’ Garment',
    'A quiet act of faith is noticed',
    'A woman who had suffered for many years came through the crowd and touched Jesus’ garment. Jesus stopped, listened to her, and spoke words of peace and healing.',
    Icons.healing_rounded,
    [_StoryPassage(41, 5, 25, 'Mark 5:25-34 - The woman is healed')],
    people: ['Jesus', 'The woman'],
    lessons: ['Treat people with dignity', 'Make room to hear someone’s story'],
  ),
  _BibleStory(
    'Jesus Welcomes the Children',
    'Children are valued in God’s kingdom',
    'People brought children to Jesus, but the disciples tried to stop them. Jesus welcomed the children, blessed them, and taught that God’s kingdom is received with childlike trust.',
    Icons.child_care_rounded,
    [_StoryPassage(41, 10, 13, 'Mark 10:13-16 - Jesus blesses children')],
    people: ['Jesus', 'The children', 'The disciples'],
    lessons: [
      'Make room for children to belong',
      'Receive others with humility',
    ],
  ),
  _BibleStory(
    'Jesus Washes the Disciples’ Feet',
    'The teacher takes the place of a servant',
    'Before the Passover meal, Jesus washed his disciples’ feet. He told them to follow his example by serving one another with humility.',
    Icons.water_rounded,
    [_StoryPassage(43, 13, 1, 'John 13:1-17 - Jesus serves his disciples')],
    people: ['Jesus', 'The disciples'],
    lessons: ['Lead by serving', 'Show care through practical actions'],
  ),
  _BibleStory(
    'The Rich Young Ruler',
    'A question about what matters most',
    'A wealthy man asked Jesus what he should do to inherit eternal life. Jesus spoke to the man’s attachment to possessions and invited him to follow, but the man left grieving.',
    Icons.account_balance_wallet_rounded,
    [
      _StoryPassage(
        41,
        10,
        17,
        'Mark 10:17-31 - The rich man speaks with Jesus',
      ),
    ],
    people: ['Jesus', 'The rich man', 'The disciples'],
    lessons: [
      'Examine what competes for your heart',
      'Let generosity shape your priorities',
    ],
  ),
  _BibleStory(
    'Jesus Heals a Man Born Blind',
    'Sight restored and questions raised',
    'Jesus met a man who had been blind from birth and healed him. The man later told the Pharisees what had happened, while the account explores how people respond to the sign.',
    Icons.visibility_rounded,
    [_StoryPassage(43, 9, 1, 'John 9:1-41 - The man receives sight')],
    people: ['Jesus', 'The man born blind', 'The Pharisees'],
    lessons: [
      'Listen to a person’s experience',
      'Be honest about what you know',
    ],
  ),
  _BibleStory(
    'Jesus Raises the Widow’s Son at Nain',
    'Compassion meets a grieving family',
    'At the town gate of Nain, Jesus saw a widow mourning her only son. He had compassion for her, told her not to weep, and restored the young man to life.',
    Icons.volunteer_activism_rounded,
    [_StoryPassage(42, 7, 11, 'Luke 7:11-17 - The widow’s son is restored')],
    people: ['Jesus', 'The widow', 'Her son'],
    lessons: [
      'Notice those carrying grief',
      'Respond to sorrow with compassion',
    ],
  ),
  _BibleStory(
    'The Centurion’s Servant Is Healed',
    'Trust in Jesus’ authority',
    'A Roman centurion asked Jesus to heal his servant and said Jesus did not need to enter his home. Jesus praised the man’s faith and the servant was healed.',
    Icons.military_tech_rounded,
    [_StoryPassage(40, 8, 5, 'Matthew 8:5-13 - The centurion asks for help')],
    people: ['Jesus', 'The centurion', 'The servant'],
    lessons: [
      'Ask for help on behalf of others',
      'Recognize faith across social boundaries',
    ],
  ),
  _BibleStory(
    'Jesus Appears by the Sea',
    'Breakfast, restoration, and a renewed calling',
    'After the resurrection, Jesus met several disciples beside the Sea of Tiberias. He prepared breakfast and spoke with Peter, giving him a renewed responsibility to care for his followers.',
    Icons.set_meal_rounded,
    [_StoryPassage(43, 21, 1, 'John 21:1-19 - Jesus meets the disciples')],
    people: ['Jesus', 'Peter', 'The disciples'],
    lessons: [
      'Receive restoration after failure',
      'Care for people entrusted to you',
    ],
  ),
  _BibleStory(
    'Cornelius Welcomes Peter',
    'The good news reaches a Gentile household',
    'Cornelius prayed and received a message to send for Peter. Peter came and spoke about Jesus, and the Holy Spirit came upon the gathered Gentiles as well as Jewish believers.',
    Icons.diversity_3_rounded,
    [_StoryPassage(44, 10, 1, 'Acts 10:1-48 - Peter visits Cornelius')],
    people: ['Cornelius', 'Peter', 'Cornelius’s household'],
    lessons: [
      'Welcome people across cultural boundaries',
      'Follow God’s leading with humility',
    ],
  ),
  _BibleStory(
    'Priscilla and Aquila Help Apollos',
    'Learning grows through gracious guidance',
    'Apollos taught about Jesus with enthusiasm, though his understanding was incomplete. Priscilla and Aquila invited him to learn more and explained the way of God to him accurately.',
    Icons.groups_rounded,
    [_StoryPassage(44, 18, 24, 'Acts 18:24-28 - Apollos receives instruction')],
    people: ['Priscilla', 'Aquila', 'Apollos'],
    lessons: ['Correct with kindness', 'Stay willing to learn'],
  ),
  _BibleStory(
    'Onesimus and Philemon',
    'A letter asks for welcome and reconciliation',
    'Paul wrote to Philemon about Onesimus, asking him to welcome Onesimus no longer merely as a servant but as a beloved brother. The letter appeals for a relationship shaped by faith and reconciliation.',
    Icons.mail_rounded,
    [_StoryPassage(57, 1, 8, 'Philemon 1:8-21 - Paul’s appeal for Onesimus')],
    people: ['Paul', 'Philemon', 'Onesimus'],
    lessons: [
      'Seek reconciliation with dignity',
      'Let faith reshape relationships',
    ],
  ),
  _BibleStory(
    'The New Heaven and New Earth',
    'A vision of renewal and comfort',
    'John’s vision in Revelation describes a new heaven and a new earth. God dwells with his people, wipes away tears, and brings an end to death, mourning, crying, and pain.',
    Icons.public_rounded,
    [_StoryPassage(66, 21, 1, 'Revelation 21:1-7 - All things made new')],
    people: ['John', 'God’s people'],
    lessons: [
      'Hold on to hope in hardship',
      'Let the promise of renewal shape how you live',
    ],
  ),
];

class BibleStoriesScreen extends StatelessWidget {
  const BibleStoriesScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Bible Stories')),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 32),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Theme.of(context).colorScheme.primary.withValues(alpha: .20),
                Theme.of(context).colorScheme.tertiary.withValues(alpha: .10),
                Theme.of(context).colorScheme.surfaceContainerHighest,
              ],
            ),
            border: Border.all(
              color: Theme.of(
                context,
              ).colorScheme.primary.withValues(alpha: .18),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Theme.of(
                        context,
                      ).colorScheme.primary.withValues(alpha: .14),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      Icons.auto_stories_rounded,
                      color: Theme.of(context).colorScheme.primary,
                      size: 25,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: Theme.of(
                        context,
                      ).colorScheme.surface.withValues(alpha: .74),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Text(
                      '${_bibleStories.length} STORIES',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w900,
                        letterSpacing: .7,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 17),
              Text(
                'Walk through the story.',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.4,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Meet the people, discover the lesson, and open each passage.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: AppTheme.gold.withValues(alpha: .14),
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Row(
            children: [
              Icon(Icons.offline_bolt_rounded, color: AppTheme.gold),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'All stories and Scripture passages are available offline.',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        for (var index = 0; index < _bibleStories.length; index++) ...[
          Builder(
            builder: (context) {
              final story = _bibleStories[index];
              return GlassCard(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => _BibleStoryScreen(story: story),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            AppTheme.gold.withValues(alpha: .26),
                            AppTheme.gold.withValues(alpha: .08),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(17),
                      ),
                      child: Icon(story.icon, color: AppTheme.gold, size: 26),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            story.title,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            story.subtitle,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            story.passages.first.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(
                                  color: AppTheme.gold,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.chevron_right_rounded),
                  ],
                ),
              );
            },
          ),
          if (index != _bibleStories.length - 1) const SizedBox(height: 12),
        ],
      ],
    ),
  );
}

class BibleFactsScreen extends StatelessWidget {
  const BibleFactsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Bible Facts')),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 32),
      children: [
        Container(
          padding: const EdgeInsets.all(19),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(25),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Theme.of(context).colorScheme.tertiary.withValues(alpha: .17),
                Theme.of(context).colorScheme.primary.withValues(alpha: .09),
                Theme.of(context).colorScheme.surfaceContainerHighest,
              ],
            ),
            border: Border.all(
              color: Theme.of(
                context,
              ).colorScheme.tertiary.withValues(alpha: .2),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Theme.of(
                    context,
                  ).colorScheme.tertiary.withValues(alpha: .15),
                  borderRadius: BorderRadius.circular(17),
                ),
                child: Icon(
                  Icons.lightbulb_rounded,
                  color: Theme.of(context).colorScheme.tertiary,
                  size: 27,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Discover Scripture',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${SamSamFacts.facts.length} facts · Explore each one with Sam-Sam.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        for (final (index, fact) in SamSamFacts.facts.indexed) ...[
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: Theme.of(
                          context,
                        ).colorScheme.primary.withValues(alpha: .12),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(
                        Icons.lightbulb_rounded,
                        size: 20,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'BIBLE FACT  ${(index + 1).toString().padLeft(2, '0')}',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w900,
                        letterSpacing: .7,
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      Icons.auto_stories_rounded,
                      size: 18,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  fact.message,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    height: 1.42,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(
                            context,
                          ).colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.menu_book_rounded,
                              size: 16,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                fact.reference,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.labelMedium
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.tonalIcon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              SamSamScreen(initialQuestion: fact.question),
                        ),
                      ),
                      icon: const Icon(Icons.forum_rounded, size: 18),
                      label: const Text('Explore'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
      ],
    ),
  );
}

class _BibleStoryScreen extends ConsumerWidget {
  const _BibleStoryScreen({required this.story});
  final _BibleStory story;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.read(bibleRepositoryProvider);
    final books = repo.books(ref.watch(settingsProvider).defaultVersionId);
    return Scaffold(
      appBar: AppBar(title: const Text('Bible Story')),
      body: FutureBuilder<List<BibleBook>>(
        future: books,
        builder: (context, snapshot) => ListView(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 36),
          children: [
            GlassCard(
              child: Column(
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: AppTheme.gold.withValues(alpha: .16),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Icon(story.icon, size: 36, color: AppTheme.gold),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    story.title,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontFamily: 'serif',
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    story.subtitle,
                    textAlign: TextAlign.center,
                    style: Theme.of(
                      context,
                    ).textTheme.titleSmall?.copyWith(color: AppTheme.gold),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            GlassCard(
              child: Text(
                story.summary,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  height: 1.65,
                  fontFamily: 'serif',
                ),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => SamSamScreen(
                    initialQuestion:
                        'Let’s explore the Bible story “${story.title}” together. '
                        '${story.summary} Guide me through it interactively: ask me a reflection question, explain the people and events, and connect your answers to its Scripture passages.',
                  ),
                ),
              ),
              icon: const Icon(Icons.forum_rounded),
              label: const Text('Explore with Sam-Sam'),
            ),
            if (story.people.isNotEmpty) ...[
              const SizedBox(height: 22),
              Text(
                'People involved',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final person in story.people) Chip(label: Text(person)),
                ],
              ),
            ],
            if (story.lessons.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text(
                'Key lessons',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              for (final lesson in story.lessons)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.lightbulb_outline_rounded),
                  title: Text(lesson),
                ),
            ],
            if (story.related.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Related stories',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              Text(story.related.join(' • ')),
            ],
            const SizedBox(height: 28),
            Text(
              'Read the event in Scripture',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            if (snapshot.hasError)
              const Text('The Scripture passages could not be loaded.')
            else if (!snapshot.hasData)
              const Center(child: CircularProgressIndicator())
            else
              for (final passage in story.passages)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: FilledButton.tonalIcon(
                    onPressed: () {
                      final matches = snapshot.data!.where(
                        (book) => book.order == passage.bookOrder,
                      );
                      if (matches.isNotEmpty) {
                        openReader(
                          context,
                          ref,
                          matches.first.id,
                          passage.chapter,
                          focusVerse: passage.startVerse,
                        );
                      }
                    },
                    icon: const Icon(Icons.auto_stories_rounded),
                    label: Text(passage.label),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _HomeHero extends StatelessWidget {
  const _HomeHero({required this.greeting, required this.icon});
  final String greeting;
  final IconData icon;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: AppTheme.gold.withValues(alpha: .26)),
        boxShadow: [
          BoxShadow(
            color: colors.primary.withValues(alpha: .12),
            blurRadius: 26,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(29),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppTheme.gold.withValues(alpha: .24),
                colors.primary.withValues(alpha: .13),
                colors.surfaceContainerHighest,
              ],
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                right: -24,
                top: -28,
                child: Icon(
                  icon,
                  size: 154,
                  color: AppTheme.gold.withValues(alpha: .10),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.gold.withValues(alpha: .18),
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(
                              color: AppTheme.gold.withValues(alpha: .20),
                            ),
                          ),
                          child: const Icon(
                            Icons.auto_stories_rounded,
                            color: AppTheme.gold,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          greeting.toUpperCase(),
                          style: const TextStyle(
                            color: AppTheme.gold,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.3,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Text(
                      'Let His Word\nbe your light.',
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        height: 1.08,
                        letterSpacing: -.6,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Scripture, reflection, and growth—wherever you are.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurface.withValues(alpha: .78),
                        height: 1.4,
                      ),
                    ),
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

class _HomeHeading extends StatelessWidget {
  const _HomeHeading(this.title, this.subtitle);
  final String title, subtitle;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -.35,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        subtitle,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          height: 1.35,
        ),
      ),
    ],
  );
}

class _DailyVerseCard extends StatelessWidget {
  const _DailyVerseCard({required this.verse, this.reflection, this.onTap});
  final BibleVerse? verse;
  final String? reflection;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => GlassCard(
    onTap: onTap,
    child: verse == null
        ? const SizedBox(
            height: 120,
            child: Center(child: CircularProgressIndicator()),
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppTheme.gold.withValues(alpha: .16),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.auto_awesome_rounded,
                      color: AppTheme.gold,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'DAILY LIGHT',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: AppTheme.gold,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.1,
                              ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          "Today's devotional",
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.arrow_outward_rounded,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: 15),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(15, 13, 15, 14),
                decoration: BoxDecoration(
                  color: Theme.of(
                    context,
                  ).colorScheme.primary.withValues(alpha: .055),
                  borderRadius: BorderRadius.circular(19),
                  border: Border.all(
                    color: Theme.of(
                      context,
                    ).colorScheme.outlineVariant.withValues(alpha: .35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.format_quote_rounded,
                      color: AppTheme.gold.withValues(alpha: .85),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      verse!.text,
                      maxLines: 6,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        height: 1.52,
                        fontFamily: 'serif',
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(width: 24, height: 2, color: AppTheme.gold),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${verse!.reference} · ${verse!.versionAbbreviation}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              if (reflection != null) ...[
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Divider(),
                ),
                Row(
                  children: [
                    Icon(
                      Icons.lightbulb_outline_rounded,
                      size: 18,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      'REFLECTION',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  reflection!,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(height: 1.4),
                ),
                const SizedBox(height: 12),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text('Open full devotional'),
                    SizedBox(width: 4),
                    Icon(Icons.arrow_forward_rounded, size: 18),
                  ],
                ),
              ],
            ],
          ),
  );
}

class _HomeJourneyCard extends StatelessWidget {
  const _HomeJourneyCard({required this.stats, required this.onTap});
  final JourneyStats? stats;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => GlassCard(
    padding: const EdgeInsets.all(16),
    onTap: onTap,
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppTheme.gold.withValues(alpha: .17),
            borderRadius: BorderRadius.circular(17),
          ),
          child: const Icon(Icons.route_rounded, color: AppTheme.gold),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'YOUR JOURNEY',
                style: TextStyle(
                  color: AppTheme.gold,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                stats == null
                    ? 'Loading your journey…'
                    : '${stats!.currentStreak} day streak · ${stats!.chaptersRead} chapters',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const Text('Walk through the Word, one passage at a time.'),
            ],
          ),
        ),
        const Icon(Icons.chevron_right_rounded),
      ],
    ),
  );
}

class _HomeWalkCard extends StatelessWidget {
  const _HomeWalkCard({required this.journey, required this.onTap});
  final GuidedJourney journey;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => GlassCard(
    onTap: onTap,
    child: Row(
      children: [
        const Icon(
          Icons.directions_walk_rounded,
          color: AppTheme.gold,
          size: 34,
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                journey.title,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              Text('${journey.days.length} days · ${journey.theme}'),
            ],
          ),
        ),
        const Icon(Icons.arrow_forward_rounded),
      ],
    ),
  );
}

class _ContinueReading extends StatelessWidget {
  const _ContinueReading({required this.verse, required this.onTap});
  final BibleVerse verse;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => GlassCard(
    padding: const EdgeInsets.all(16),
    onTap: onTap,
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: AppTheme.gold.withValues(alpha: .16),
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Icon(Icons.play_arrow_rounded, color: AppTheme.gold),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'CONTINUE YOUR JOURNEY',
                style: TextStyle(
                  color: AppTheme.gold,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.1,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                verse.reference,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              Text(verse.versionAbbreviation),
              const Text('Return to this passage and continue reading.'),
            ],
          ),
        ),
        const Icon(Icons.arrow_forward_ios_rounded, size: 16),
      ],
    ),
  );
}

class _LastLightCard extends StatelessWidget {
  const _LastLightCard({required this.lastLight, required this.onTap});
  final LastLight lastLight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final yesterday = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(const Duration(days: 1));
    final saved = lastLight.savedAt;
    final wasLastNight =
        saved.year == yesterday.year &&
        saved.month == yesterday.month &&
        saved.day == yesterday.day;
    return GlassCard(
      onTap: onTap,
      child: Row(
        children: [
          const Icon(Icons.nightlight_round, color: AppTheme.gold),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'LAST LIGHT',
                  style: TextStyle(
                    color: AppTheme.gold,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  lastLight.verse.reference,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 17,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  wasLastNight
                      ? 'You ended your reading here last night.'
                      : 'You ended your quiet reading here.',
                ),
              ],
            ),
          ),
          const Icon(Icons.arrow_forward_rounded),
        ],
      ),
    );
  }
}

class _HomeAction extends StatelessWidget {
  const _HomeAction(
    this.width,
    this.title,
    this.subtitle,
    this.icon,
    this.onTap, {
    this.featured = false,
    this.heroTag,
  });
  final double width;
  final String title, subtitle;
  final IconData icon;
  final VoidCallback onTap;
  final bool featured;
  final String? heroTag;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = featured ? AppTheme.gold : theme.colorScheme.primary;
    final radius = BorderRadius.circular(featured ? 22 : 20);
    return Semantics(
      button: true,
      label: '$title. $subtitle',
      child: SizedBox(
        width: width,
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: Ink(
              padding: EdgeInsets.all(featured ? 17 : 14),
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(
                  color: accent.withValues(alpha: featured ? .3 : .15),
                ),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    accent.withValues(alpha: featured ? .15 : .07),
                    theme.colorScheme.surface.withValues(alpha: .72),
                  ],
                ),
              ),
              child: featured
                  ? _featuredContent(theme, accent)
                  : _tileContent(theme, accent),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tileContent(ThemeData theme, Color accent) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: .14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: heroTag == null
                ? Icon(icon, color: accent, size: 23)
                : Hero(
                    tag: heroTag!,
                    child: Icon(icon, color: accent, size: 23),
                  ),
          ),
          const Spacer(),
          Icon(
            Icons.arrow_outward_rounded,
            size: 17,
            color: theme.colorScheme.onSurface.withValues(alpha: .45),
          ),
        ],
      ),
      const SizedBox(height: 13),
      Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 3),
      Text(
        subtitle,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          height: 1.25,
        ),
      ),
    ],
  );

  Widget _featuredContent(ThemeData theme, Color accent) => Row(
    children: [
      Container(
        width: 54,
        height: 54,
        decoration: BoxDecoration(
          color: accent.withValues(alpha: .17),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Icon(icon, color: accent, size: 29),
      ),
      const SizedBox(width: 15),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.25,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(width: 8),
      Icon(Icons.arrow_forward_rounded, color: accent),
    ],
  );
}

class _RecentPassage extends StatelessWidget {
  const _RecentPassage({required this.verse, required this.onTap});
  final BibleVerse verse;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
    leading: Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppTheme.gold.withValues(alpha: .13),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        '${verse.chapter}',
        style: const TextStyle(
          color: AppTheme.gold,
          fontWeight: FontWeight.bold,
        ),
      ),
    ),
    title: Text(
      verse.reference,
      style: const TextStyle(fontWeight: FontWeight.w600),
    ),
    subtitle: Text(verse.text, maxLines: 1, overflow: TextOverflow.ellipsis),
    trailing: const Icon(Icons.chevron_right_rounded),
    onTap: onTap,
  );
}

class LegacyHomeScreen extends ConsumerWidget {
  const LegacyHomeScreen({super.key, required this.onNavigate});
  final ValueChanged<int> onNavigate;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.read(bibleRepositoryProvider);
    return PageFrame(
      title: 'Veralume',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Let His Word be your light.',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 22),
          FutureBuilder(
            future: repo.dailyWordVerse(DateTime.now()),
            builder: (c, s) => GlassCard(
              child: s.hasData
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'VERSE OF THE DAY',
                          style: TextStyle(
                            color: AppTheme.gold,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.4,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '“${s.data!.text}”',
                          style: Theme.of(c).textTheme.titleLarge?.copyWith(
                            height: 1.45,
                            fontFamily: 'serif',
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '${s.data!.reference} · ${s.data!.versionAbbreviation}',
                        ),
                      ],
                    )
                  : const SizedBox(
                      height: 100,
                      child: Center(child: CircularProgressIndicator()),
                    ),
            ),
          ),
          const SizedBox(height: 26),
          Text('Quick actions', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _Quick('Read Bible', Icons.auto_stories, () => onNavigate(1)),
              _Quick('Search', Icons.search, () => onNavigate(2)),
              _Quick('Bookmarks', Icons.bookmark, () => onNavigate(3)),
              _Quick('Notes', Icons.edit_note, () => onNavigate(4)),
            ],
          ),
          const SizedBox(height: 26),
          Text('Recently read', style: Theme.of(context).textTheme.titleLarge),
          FutureBuilder(
            future: repo.history(),
            builder: (c, s) => Column(
              children: (s.data ?? [])
                  .take(5)
                  .map(
                    (v) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(v.reference),
                      subtitle: Text(
                        v.text,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onTap: () => openReader(
                        c,
                        ref,
                        v.bookId,
                        v.chapter,
                        focusVerse: v.number,
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _Quick extends StatelessWidget {
  const _Quick(this.label, this.icon, this.tap);
  final String label;
  final IconData icon;
  final VoidCallback tap;
  @override
  Widget build(BuildContext context) => ActionChip(
    avatar: Icon(icon),
    label: Text(label),
    onPressed: tap,
    padding: const EdgeInsets.all(10),
  );
}

class _BibleVersionSelector extends StatelessWidget {
  const _BibleVersionSelector({
    required this.selectedVersion,
    required this.onTap,
  });

  final BibleVersion selectedVersion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: theme.colorScheme.primaryContainer,
                foregroundColor: theme.colorScheme.primary,
                child: const Icon(Icons.translate_rounded),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bible version',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${selectedVersion.name} (${selectedVersion.abbreviation})',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      selectedVersion.language,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.expand_more_rounded, color: theme.colorScheme.primary),
            ],
          ),
        ),
      ),
    );
  }
}

class _BibleVersionPicker extends StatefulWidget {
  const _BibleVersionPicker({
    required this.versions,
    required this.selectedVersionId,
  });

  final List<BibleVersion> versions;
  final int selectedVersionId;

  @override
  State<_BibleVersionPicker> createState() => _BibleVersionPickerState();
}

class _BibleVersionPickerState extends State<_BibleVersionPicker> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final query = _query.trim().toLowerCase();
    final versions = widget.versions.where((version) {
      if (query.isEmpty) return true;
      return version.name.toLowerCase().contains(query) ||
          version.abbreviation.toLowerCase().contains(query) ||
          version.language.toLowerCase().contains(query);
    }).toList();
    final maxHeight = MediaQuery.sizeOf(context).height * .82;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    theme.colorScheme.primary.withValues(alpha: .16),
                    theme.colorScheme.tertiary.withValues(alpha: .08),
                    theme.colorScheme.surfaceContainerHighest,
                  ],
                ),
                border: Border.all(
                  color: theme.colorScheme.primary.withValues(alpha: .16),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: .14),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      Icons.menu_book_rounded,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Choose a Bible version',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -.2,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Find the translation that speaks to you.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _searchController,
              autofocus: false,
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: 'Search name or language',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
              child: Row(
                children: [
                  Icon(
                    Icons.library_books_rounded,
                    size: 17,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    '${versions.length} translations available on this device',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Flexible(
              child: versions.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'No Bible versions match “${_query.trim()}”.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      itemCount: versions.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 6),
                      itemBuilder: (context, index) {
                        final version = versions[index];
                        final isSelected =
                            version.id == widget.selectedVersionId;
                        return Material(
                          color: isSelected
                              ? theme.colorScheme.primaryContainer.withValues(
                                  alpha: .65,
                                )
                              : theme.colorScheme.surfaceContainerHighest
                                    .withValues(alpha: .55),
                          borderRadius: BorderRadius.circular(16),
                          child: ListTile(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: BorderSide(
                                color: isSelected
                                    ? theme.colorScheme.primary.withValues(
                                        alpha: .42,
                                      )
                                    : theme.colorScheme.outlineVariant
                                          .withValues(alpha: .4),
                              ),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            leading: Container(
                              width: 54,
                              height: 44,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? theme.colorScheme.primary.withValues(
                                        alpha: .13,
                                      )
                                    : theme.colorScheme.surface,
                                borderRadius: BorderRadius.circular(13),
                              ),
                              child: Text(
                                version.abbreviation,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: isSelected
                                      ? theme.colorScheme.primary
                                      : theme.colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            title: Text(
                              version.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              '${version.abbreviation} · ${version.language}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: Icon(
                              isSelected
                                  ? Icons.check_circle_rounded
                                  : Icons.circle_outlined,
                              color: isSelected
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.outline,
                            ),
                            onTap: () => Navigator.of(context).pop(version),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BibleVersionLoadState extends StatelessWidget {
  const _BibleVersionLoadState({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 12),
    child: Column(
      children: [
        Icon(
          Icons.menu_book_outlined,
          size: 34,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        const SizedBox(height: 12),
        Text(message, textAlign: TextAlign.center),
        if (onRetry != null) ...[
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Try again'),
          ),
        ],
      ],
    ),
  );
}

class BibleScreen extends ConsumerStatefulWidget {
  const BibleScreen({super.key});
  @override
  ConsumerState<BibleScreen> createState() => _BibleScreenState();
}

class _BibleScreenState extends ConsumerState<BibleScreen> {
  final _bookSearchController = TextEditingController();
  late Future<List<BibleVersion>> _versionsFuture;
  Future<List<BibleBook>>? _booksFuture;
  int? _booksVersionId;

  @override
  void initState() {
    super.initState();
    _versionsFuture = ref.read(bibleRepositoryProvider).versions();
  }

  Future<List<BibleBook>> _booksForVersion(
    BibleRepository repository,
    int versionId,
  ) {
    if (_booksVersionId != versionId || _booksFuture == null) {
      _booksVersionId = versionId;
      _booksFuture = repository.books(versionId);
    }
    return _booksFuture!;
  }

  @override
  void dispose() {
    _bookSearchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.read(bibleRepositoryProvider);
    final preferredVersionId = ref.watch(
      settingsProvider.select((settings) => settings.defaultVersionId),
    );
    return PageFrame(
      title: 'Bible',
      child: FutureBuilder(
        future: _versionsFuture,
        builder: (c, vs) {
          if (vs.hasError) {
            return _BibleVersionLoadState(
              message: 'Bible versions couldn’t be loaded.',
              onRetry: () => setState(() {
                _versionsFuture = repo.versions();
              }),
            );
          }
          if (vs.connectionState != ConnectionState.done) {
            return const SizedBox(
              height: 180,
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final versions = vs.data ?? <BibleVersion>[];
          if (versions.isEmpty) {
            return const _BibleVersionLoadState(
              message: 'No Bible versions are available.',
            );
          }
          final selectedVersion = versions.firstWhere(
            (version) => version.id == preferredVersionId,
            orElse: () => versions.first,
          );
          return Column(
            children: [
              _BibleVersionSelector(
                selectedVersion: selectedVersion,
                onTap: () => _chooseVersion(versions, selectedVersion.id),
              ),
              const SizedBox(height: 16),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _bookSearchController,
                builder: (context, value, child) => TextField(
                  controller: _bookSearchController,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search_rounded),
                    hintText: 'Search Bible books',
                    suffixIcon: value.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear book search',
                            onPressed: _bookSearchController.clear,
                            icon: const Icon(Icons.close_rounded),
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _bookSearchController,
                builder: (context, searchValue, child) => FutureBuilder(
                  future: _booksForVersion(repo, selectedVersion.id),
                  builder: (c, bs) {
                    if (bs.hasError) {
                      return _BibleVersionLoadState(
                        message:
                            'Books couldn’t be loaded for '
                            '${selectedVersion.abbreviation}.',
                        onRetry: () => setState(() {
                          _booksFuture = repo.books(selectedVersion.id);
                        }),
                      );
                    }
                    if (bs.connectionState != ConnectionState.done) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    final books = bs.data ?? <BibleBook>[];
                    if (books.isEmpty) {
                      return const _BibleVersionLoadState(
                        message: 'This Bible version has no available books.',
                      );
                    }
                    final query = searchValue.text.trim().toLowerCase();
                    final filteredBooks = query.isEmpty
                        ? books
                        : books
                              .where(
                                (book) =>
                                    book.name.toLowerCase().contains(query) ||
                                    book.abbreviation.toLowerCase().contains(
                                      query,
                                    ),
                              )
                              .toList();
                    if (filteredBooks.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 28),
                        child: Text(
                          'No Bible books match your search.',
                          textAlign: TextAlign.center,
                        ),
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final testament in ['OT', 'NT'])
                          if (filteredBooks.any(
                            (book) => book.testament == testament,
                          )) ...[
                            Padding(
                              padding: const EdgeInsets.only(
                                top: 18,
                                bottom: 8,
                              ),
                              child: Text(
                                testament == 'OT'
                                    ? 'Old Testament'
                                    : 'New Testament',
                                style: Theme.of(c).textTheme.titleLarge,
                              ),
                            ),
                            GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              gridDelegate:
                                  const SliverGridDelegateWithMaxCrossAxisExtent(
                                    maxCrossAxisExtent: 180,
                                    childAspectRatio: 2.5,
                                    crossAxisSpacing: 8,
                                    mainAxisSpacing: 8,
                                  ),
                              itemCount: filteredBooks
                                  .where((b) => b.testament == testament)
                                  .length,
                              itemBuilder: (c, i) {
                                final b = filteredBooks
                                    .where((x) => x.testament == testament)
                                    .elementAt(i);
                                final accent = testament == 'OT'
                                    ? const Color(0xFFC49A48)
                                    : const Color(0xFF7099C5);
                                return Material(
                                  color: Theme.of(c)
                                      .colorScheme
                                      .surfaceContainerHighest
                                      .withValues(alpha: .76),
                                  borderRadius: BorderRadius.circular(18),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(18),
                                    onTap: () => _chapters(c, b),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 9,
                                      ),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(18),
                                        border: Border.all(
                                          color: accent.withValues(alpha: .22),
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.menu_book_rounded,
                                            color: accent,
                                            size: 19,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              b.name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: Theme.of(c)
                                                  .textTheme
                                                  .labelLarge
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                            ),
                                          ),
                                          Icon(
                                            Icons.chevron_right_rounded,
                                            size: 18,
                                            color: Theme.of(
                                              c,
                                            ).colorScheme.onSurfaceVariant,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                      ],
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _chooseVersion(
    List<BibleVersion> versions,
    int selectedVersionId,
  ) async {
    final selected = await showModalBottomSheet<BibleVersion>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _BibleVersionPicker(
        versions: versions,
        selectedVersionId: selectedVersionId,
      ),
    );
    if (selected == null || !mounted) return;
    await ref.read(settingsProvider.notifier).setDefaultVersion(selected.id);
  }

  Future<void> _chapters(BuildContext context, BibleBook b) async {
    final count = await ref.read(bibleRepositoryProvider).chapterCount(b.id);
    if (!context.mounted) return;
    final selectedChapter = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(b.name, style: Theme.of(c).textTheme.headlineSmall),
              const SizedBox(height: 16),
              Flexible(
                child: GridView.builder(
                  shrinkWrap: true,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 5,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
                  itemCount: count,
                  itemBuilder: (c, i) => _NumberButton(
                    key: ValueKey('pick-chapter-${i + 1}'),
                    label: '${i + 1}',
                    onPressed: () => Navigator.pop(c, i + 1),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (selectedChapter != null && context.mounted) {
      await _verses(context, b, selectedChapter);
    }
  }

  Future<void> _verses(
    BuildContext context,
    BibleBook book,
    int chapter,
  ) async {
    final verses = await ref
        .read(bibleRepositoryProvider)
        .chapter(book.id, chapter);
    if (!context.mounted) return;
    final selectedVerse = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${book.name} $chapter',
                style: Theme.of(sheetContext).textTheme.headlineSmall,
              ),
              const SizedBox(height: 4),
              Text(
                'Choose a verse',
                style: Theme.of(sheetContext).textTheme.bodyLarge,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                key: const ValueKey('read-whole-chapter'),
                onPressed: () => Navigator.pop(sheetContext, 0),
                icon: const Icon(Icons.menu_book),
                label: const Text('Read whole chapter'),
              ),
              const SizedBox(height: 16),
              if (verses.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 30),
                  child: Center(
                    child: Text('No verses found in this chapter.'),
                  ),
                )
              else
                Flexible(
                  child: GridView.builder(
                    shrinkWrap: true,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 5,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                        ),
                    itemCount: verses.length,
                    itemBuilder: (gridContext, index) {
                      final verse = verses[index];
                      return _NumberButton(
                        key: ValueKey('pick-verse-${verse.number}'),
                        label: '${verse.number}',
                        onPressed: () =>
                            Navigator.pop(sheetContext, verse.number),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (selectedVerse != null && context.mounted) {
      await openReader(
        context,
        ref,
        book.id,
        chapter,
        focusVerse: selectedVerse == 0 ? null : selectedVerse,
      );
    }
  }
}

class _NumberButton extends StatelessWidget {
  const _NumberButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: Material(
      color: Theme.of(context).colorScheme.secondaryContainer,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSecondaryContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> openReader(
  BuildContext context,
  WidgetRef ref,
  int bookId,
  int chapter, {
  int? focusVerse,
  bool quiet = false,
}) => Navigator.of(context).push(
  MaterialPageRoute(
    builder: (_) => ReaderScreen(
      bookId: bookId,
      chapter: chapter,
      focusVerse: focusVerse,
      initialQuiet: quiet,
    ),
  ),
);

class ReaderScreen extends ConsumerStatefulWidget {
  const ReaderScreen({
    super.key,
    required this.bookId,
    required this.chapter,
    this.focusVerse,
    this.initialQuiet = false,
  });
  final int bookId, chapter;
  final int? focusVerse;
  final bool initialQuiet;
  @override
  ConsumerState<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends ConsumerState<ReaderScreen>
    with WidgetsBindingObserver {
  late int chapter = widget.chapter;
  late int bookId = widget.bookId;
  final Set<int> selected = {};
  bool? _lastFullScreen;
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _focusVerseKey = GlobalKey();
  String? _lastHistoryKey;
  bool _focusApplied = false;
  bool _quiet = false;
  bool _controlsVisible = true;
  bool _switchingVersion = false;
  Timer? _controlsTimer;
  Timer? _meaningfulReadTimer;
  String? _chapterDataKey;
  Future<List<Object?>>? _chapterDataFuture;
  String? _pendingReadingKey;
  DateTime? _readingStartedAt;
  int _pendingVerseCount = 0;
  int _pendingBookId = 0;
  int _pendingChapter = 0;
  double _horizontalDrag = 0;
  final PageController _pageController = PageController();
  int _pageIndex = 0;
  bool _pendingCompletion = false;
  final Set<String> _recordedMeaningfulReads = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final settings = ref.read(settingsProvider);
    _quiet = widget.initialQuiet || settings.quietReading;
    if (_quiet && settings.keepScreenAwake) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _setScreenAwake(true),
      );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _meaningfulReadTimer?.cancel();
    _controlsTimer?.cancel();
    _setScreenAwake(false);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _scrollController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  static const _quietChannel = MethodChannel('veralume/quiet_reading');
  Future<void> _setScreenAwake(bool enabled) async {
    try {
      await _quietChannel.invokeMethod<void>('setKeepScreenOn', {
        'enabled': enabled,
      });
    } catch (_) {}
  }

  void _setQuiet(bool enabled, ReadingSettings settings) {
    setState(() {
      _quiet = enabled;
      _controlsVisible = true;
    });
    if (settings.quietReading != enabled) {
      unawaited(
        ref
            .read(settingsProvider.notifier)
            .update(settings.copyWith(quietReading: enabled)),
      );
    }
    _setScreenAwake(enabled && settings.keepScreenAwake);
    if (enabled) _scheduleControlsHide(settings);
  }

  void _scheduleControlsHide(ReadingSettings settings) {
    _controlsTimer?.cancel();
    if (!_quiet || settings.quietControls == 'always') return;
    _controlsTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && selected.isEmpty) setState(() => _controlsVisible = false);
    });
  }

  void _toggleControls(ReadingSettings settings) {
    if (!_quiet || settings.quietControls == 'always') return;
    setState(() => _controlsVisible = !_controlsVisible);
    if (_controlsVisible) _scheduleControlsHide(settings);
  }

  Future<void> _scrollToFocusedVerse(int index, int verseCount) async {
    for (var attempt = 0; attempt < 3; attempt++) {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted || !_scrollController.hasClients) return;
      final position = _scrollController.position;
      final fraction = verseCount <= 1 ? 0.0 : index / (verseCount - 1);
      await _scrollController.animateTo(
        position.maxScrollExtent * fraction,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
      await WidgetsBinding.instance.endOfFrame;
      final targetContext = _focusVerseKey.currentContext;
      if (targetContext != null && targetContext.mounted) {
        await Scrollable.ensureVisible(
          targetContext,
          alignment: .12,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
        );
        return;
      }
    }
  }

  Future<void> _switchBibleVersion() async {
    if (_switchingVersion) return;
    setState(() => _switchingVersion = true);
    try {
      final repo = ref.read(bibleRepositoryProvider);
      final versions = await repo.versions();
      if (!mounted) return;
      if (versions.isEmpty) {
        _showVersionMessage('No Bible versions are available.');
        return;
      }
      final currentVersionId = ref.read(settingsProvider).defaultVersionId;
      final selectedVersion = await showModalBottomSheet<BibleVersion>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (_) => _BibleVersionPicker(
          versions: versions,
          selectedVersionId: currentVersionId,
        ),
      );
      if (selectedVersion == null || !mounted) return;
      if (selectedVersion.id == currentVersionId) return;

      final targetBookId = await repo.equivalentBook(
        bookId,
        selectedVersion.id,
      );
      if (!mounted) return;
      if (targetBookId == null) {
        _showVersionMessage(
          'This book is not available in ${selectedVersion.abbreviation}.',
        );
        return;
      }

      final chapterCount = await repo.chapterCount(targetBookId);
      if (!mounted) return;
      if (chapterCount == 0) {
        _showVersionMessage(
          'This book has no chapters in ${selectedVersion.abbreviation}.',
        );
        return;
      }
      final targetChapter = chapter.clamp(1, chapterCount);
      await ref
          .read(settingsProvider.notifier)
          .setDefaultVersion(selectedVersion.id);
      if (!mounted) return;
      setState(() {
        bookId = targetBookId;
        chapter = targetChapter;
        selected.clear();
        _resetPagePosition();
      });
    } catch (error) {
      if (mounted) {
        _showVersionMessage('Could not switch Bible version: $error');
      }
    } finally {
      if (mounted) setState(() => _switchingVersion = false);
    }
  }

  void _showVersionMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _restartMeaningfulTimer();
    } else {
      _meaningfulReadTimer?.cancel();
    }
  }

  void _scheduleMeaningfulReading(List<BibleVerse> verses) {
    if (verses.isEmpty) return;
    final key = '$bookId:$chapter';
    if (_pendingReadingKey == key || _recordedMeaningfulReads.contains(key)) {
      return;
    }
    _meaningfulReadTimer?.cancel();
    _pendingReadingKey = key;
    _readingStartedAt = DateTime.now();
    _pendingBookId = bookId;
    _pendingChapter = chapter;
    final isTargetedOpening =
        bookId == widget.bookId &&
        chapter == widget.chapter &&
        widget.focusVerse != null;
    _pendingVerseCount = isTargetedOpening ? 1 : verses.length;
    _pendingCompletion = !isTargetedOpening;
    _restartMeaningfulTimer();
  }

  void _restartMeaningfulTimer() {
    final key = _pendingReadingKey;
    if (key == null || _recordedMeaningfulReads.contains(key)) return;
    _meaningfulReadTimer?.cancel();
    _readingStartedAt = DateTime.now();
    _meaningfulReadTimer = Timer(const Duration(seconds: 20), () {
      final startedAt = _readingStartedAt;
      if (startedAt == null || !mounted) return;
      _recordedMeaningfulReads.add(key);
      unawaited(
        ref
            .read(journeyRepositoryProvider)
            .recordMeaningfulReading(
              bookId: _pendingBookId,
              chapter: _pendingChapter,
              versesRead: _pendingVerseCount,
              startedAt: startedAt,
              duration: DateTime.now().difference(startedAt),
              completed: _pendingCompletion,
            ),
      );
    });
  }

  List<List<BibleVerse>> _paginateVerses(
    List<BibleVerse> verses,
    BoxConstraints constraints,
    ReadingSettings settings,
  ) {
    if (verses.isEmpty) return const [];
    final lineHeight = settings.fontSize * settings.lineHeight;
    final usableHeight = (constraints.maxHeight - 150).clamp(260.0, 900.0);
    final charsPerLine =
        ((constraints.maxWidth - 52) / (settings.fontSize * .54))
            .clamp(17.0, 70.0);
    final targetCharacters = (usableHeight / lineHeight * charsPerLine * .72)
        .clamp(520.0, 1800.0);
    final pages = <List<BibleVerse>>[];
    var page = <BibleVerse>[];
    var used = 0.0;
    for (final verse in verses) {
      final cost = verse.text.length + 28.0;
      if (page.isNotEmpty && used + cost > targetCharacters) {
        pages.add(page);
        page = <BibleVerse>[];
        used = 0;
      }
      page.add(verse);
      used += cost;
    }
    if (page.isNotEmpty) pages.add(page);
    return pages;
  }

  void _resetPagePosition() {
    _pageIndex = 0;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _pageController.hasClients) {
        _pageController.jumpToPage(0);
      }
    });
  }

  Future<void> _turnPage(
    int direction,
    int pageCount,
    BibleRepository repository,
  ) async {
    if (pageCount <= 0) return;
    final current = _pageController.hasClients
        ? (_pageController.page?.round() ?? _pageIndex)
        : _pageIndex;
    final target = current + direction;
    if (target >= 0 && target < pageCount) {
      await _pageController.animateToPage(
        target,
        duration: Duration(
          milliseconds: ref.read(settingsProvider).pageTurnSpeed,
        ),
        curve: Curves.easeInOutCubic,
      );
      return;
    }
    if (direction > 0) {
      final chapterCount = await repository.chapterCount(bookId);
      if (chapter < chapterCount && mounted) {
        setState(() {
          chapter++;
          selected.clear();
          _resetPagePosition();
        });
      }
    } else if (chapter > 1 && mounted) {
      setState(() {
        chapter--;
        selected.clear();
        _resetPagePosition();
      });
    }
  }

  Widget _readerVerseTile(
    BibleVerse verse,
    Set<int> connectedVerses,
    Map<int, String> highlights,
    ReadingSettings settings,
    Color? readingInk,
    bool reduceMotion,
  ) {
    final highlight = highlights[verse.id];
    final hasConnections = connectedVerses.contains(verse.number);
    final content = Semantics(
      label: hasConnections
          ? 'Verse ${verse.number}, has Bible cross references'
          : 'Verse ${verse.number}',
      button: true,
      child: AnimatedContainer(
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 160),
        margin: const EdgeInsets.only(bottom: 5),
        decoration: BoxDecoration(
          color: selected.contains(verse.id)
              ? AppTheme.gold.withValues(alpha: .18)
              : highlight == null
              ? null
              : _color(highlight).withValues(alpha: .24),
          borderRadius: BorderRadius.circular(14),
        ),
        child: InkWell(
          key: ValueKey('verse-${verse.number}'),
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() {
              if (!selected.add(verse.id)) selected.remove(verse.id);
            });
          },
          onLongPress: () => _actions(context, [verse]),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Text.rich(
              TextSpan(
                children: [
                  if (settings.showVerseNumbers)
                    TextSpan(
                      text: '${verse.number}  ',
                      style: TextStyle(
                        color: hasConnections
                            ? const Color(0xFF36BFA7)
                            : AppTheme.gold,
                        fontWeight: settings.boldVerseNumbers
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  if (settings.showVerseNumbers && hasConnections)
                    const WidgetSpan(
                      alignment: PlaceholderAlignment.middle,
                      child: Padding(
                        padding: EdgeInsets.only(right: 5),
                        child: Tooltip(
                          message: 'Bible cross references available',
                          child: Icon(
                            Icons.hub_rounded,
                            size: 13,
                            color: Color(0xFF36BFA7),
                          ),
                        ),
                      ),
                    ),
                  TextSpan(text: verse.text),
                ],
              ),
              style: TextStyle(
                fontSize: settings.fontSize,
                height: settings.lineHeight,
                fontFamily: settings.serif ? 'serif' : null,
                color: readingInk,
              ),
            ),
          ),
        ),
      ),
    );
    return verse.number == widget.focusVerse
        ? KeyedSubtree(key: _focusVerseKey, child: content)
        : content;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<ReadingSettings>(settingsProvider, (previous, next) {
      if (previous?.quietReading != next.quietReading &&
          _quiet != next.quietReading) {
        setState(() {
          _quiet = next.quietReading;
          _controlsVisible = true;
        });
        _setScreenAwake(next.quietReading && next.keepScreenAwake);
        if (next.quietReading) _scheduleControlsHide(next);
      }
    });
    final repo = ref.read(bibleRepositoryProvider),
        settings = ref.watch(settingsProvider);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final chapterDataKey = '$bookId:$chapter:${settings.defaultVersionId}';
    if (_chapterDataKey != chapterDataKey || _chapterDataFuture == null) {
      _chapterDataKey = chapterDataKey;
      _chapterDataFuture = Future.wait<Object?>([
        repo.chapter(bookId, chapter),
        repo.highlightsForChapter(bookId, chapter),
        repo.book(bookId),
      ]);
    }
    if (_lastFullScreen != settings.fullScreen) {
      _lastFullScreen = settings.fullScreen;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        SystemChrome.setEnabledSystemUIMode(
          settings.fullScreen
              ? SystemUiMode.immersiveSticky
              : SystemUiMode.edgeToEdge,
        );
      });
    }
    return FutureBuilder(
      future: _chapterDataFuture,
      builder: (c, s) {
        if (s.hasError) {
          return Scaffold(
            appBar: AppBar(),
            body: Center(
              child: Text('This chapter could not be opened.\n${s.error}'),
            ),
          );
        }
        if (!s.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final verses = s.data![0] as List<BibleVerse>,
            highlights = s.data![1] as Map<int, String>;
        final readerBook = s.data![2] as BibleBook?;
        final screenSize = MediaQuery.sizeOf(context);
        final maxReadingWidth = settings.readingWidth == 'compact'
            ? 480.0
            : settings.readingWidth == 'wide'
            ? screenSize.width
            : 720.0;
        final pageSlices = _paginateVerses(
          verses,
          BoxConstraints(
            maxWidth: screenSize.width < maxReadingWidth
                ? screenSize.width
                : maxReadingWidth,
            maxHeight: screenSize.height - 220,
          ),
          settings,
        );
        final connectedVerses = <int>{};
        if (readerBook != null) {
          for (final connection in verseConnections) {
            for (final reference in [connection.source, connection.target]) {
              if (reference.bookOrder == readerBook.order &&
                  reference.chapter == chapter &&
                  reference.startVerse != null) {
                final lastVerse = reference.endVerse ?? reference.startVerse!;
                for (
                  var verseNumber = reference.startVerse!;
                  verseNumber <= lastVerse;
                  verseNumber++
                ) {
                  connectedVerses.add(verseNumber);
                }
              }
            }
          }
        }
        final historyKey = '$bookId:$chapter';
        if (verses.isNotEmpty && _lastHistoryKey != historyKey) {
          _lastHistoryKey = historyKey;
          final focusVerse = chapter == widget.chapter
              ? widget.focusVerse
              : null;
          final lastReadVerse = focusVerse == null
              ? verses.first
              : verses.firstWhere(
                  (verse) => verse.number == focusVerse,
                  orElse: () => verses.first,
                );
          unawaited(repo.addHistory(lastReadVerse.id));
        }
        _scheduleMeaningfulReading(verses);
        if (!_focusApplied && widget.focusVerse != null && verses.isNotEmpty) {
          _focusApplied = true;
          final index = verses.indexWhere(
            (verse) => verse.number == widget.focusVerse,
          );
          if (index >= 0) {
            selected.add(verses[index].id);
            if (settings.readingMode == 'pages') {
              final pageIndex = pageSlices.indexWhere(
                (page) => page.any((verse) => verse.id == verses[index].id),
              );
              if (pageIndex >= 0) {
                _pageIndex = pageIndex;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted && _pageController.hasClients) {
                    _pageController.jumpToPage(pageIndex);
                  }
                });
              }
            } else {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                unawaited(_scrollToFocusedVerse(index, verses.length));
              });
            }
          }
        }
        final readingSurface = settings.quietTone == 'system'
            ? Theme.of(context).scaffoldBackgroundColor
            : settings.quietTone == 'warm'
            ? const Color(0xFF19140F)
            : const Color(0xFF0E1420);
        final readingInk = settings.quietTone == 'system'
            ? Theme.of(context).textTheme.bodyLarge?.color
            : settings.quietTone == 'warm'
            ? const Color(0xFFF2E7D3)
            : const Color(0xFFE8E9E6);
        if (_quiet && _controlsVisible) _scheduleControlsHide(settings);
        return Scaffold(
          backgroundColor: readingSurface,
          appBar: _quiet && !_controlsVisible
              ? null
              : AppBar(
                  backgroundColor: readingSurface,
                  foregroundColor: readingInk,
                  title: Text(
                    _quiet
                        ? 'Quiet Reading'
                        : verses.isEmpty
                        ? 'Bible'
                        : '${verses.first.bookName} $chapter',
                  ),
                  actions: [
                    IconButton(
                      tooltip: 'Bible cross references',
                      onPressed: verses.isEmpty
                          ? null
                          : () {
                              final verse = selected.isEmpty
                                  ? verses.first
                                  : verses.firstWhere(
                                      (item) => selected.contains(item.id),
                                      orElse: () => verses.first,
                                    );
                              _openCrossReferences(verse);
                            },
                      icon: const Icon(Icons.account_tree_rounded),
                    ),
                    if (_quiet)
                      IconButton(
                        tooltip: 'End My Reading',
                        icon: const Icon(Icons.nightlight_round),
                        onPressed: verses.isEmpty
                            ? null
                            : () => _endMyReading(
                                selected.isEmpty
                                    ? verses.first
                                    : verses.firstWhere(
                                        (verse) => selected.contains(verse.id),
                                        orElse: () => verses.first,
                                      ),
                              ),
                      ),
                    IconButton(
                      tooltip: 'Switch Bible version',
                      onPressed: _switchingVersion ? null : _switchBibleVersion,
                      icon: _switchingVersion
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.translate_rounded),
                    ),
                    IconButton(
                      tooltip: _quiet
                          ? 'Exit Quiet Reading'
                          : 'Reading settings',
                      onPressed: _quiet
                          ? () => _setQuiet(false, settings)
                          : () => _readingSettings(context),
                      icon: Icon(_quiet ? Icons.close : Icons.text_fields),
                    ),
                  ],
                ),
          body: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () => _toggleControls(settings),
            onHorizontalDragUpdate: settings.readingMode == 'scroll'
                ? (details) => _horizontalDrag += details.delta.dx
                : null,
            onHorizontalDragEnd: settings.readingMode == 'scroll'
                ? (_) async {
              if (_horizontalDrag.abs() < 90 || selected.isNotEmpty) {
                _horizontalDrag = 0;
                return;
              }
              final moveNext = _horizontalDrag < 0;
              _horizontalDrag = 0;
              if (moveNext) {
                final count = await repo.chapterCount(bookId);
                if (chapter < count && mounted) {
                  setState(() {
                    chapter++;
                    selected.clear();
                    _resetPagePosition();
                  });
                }
              } else if (chapter > 1 && mounted) {
                setState(() {
                  chapter--;
                  selected.clear();
                  _resetPagePosition();
                });
              }
                }
                : null,
            child: settings.readingMode == 'pages'
                ? PageView.builder(
                    key: ValueKey('reader-page-mode:$bookId:$chapter'),
                    controller: _pageController,
                    itemCount: pageSlices.length,
                    onPageChanged: (value) {
                      if (value == _pageIndex) return;
                      unawaited(HapticFeedback.lightImpact());
                      setState(() => _pageIndex = value);
                    },
                    itemBuilder: (context, pageNumber) {
                      final versesOnPage = pageSlices[pageNumber];
                      return AnimatedBuilder(
                        animation: _pageController,
                        builder: (context, child) {
                          final page = _pageController.hasClients
                              ? (_pageController.page ?? _pageIndex)
                              : _pageIndex.toDouble();
                          final distance = (page - pageNumber).abs().clamp(
                            0.0,
                            1.0,
                          ).toDouble();
                          return Transform.translate(
                            offset: Offset((pageNumber - page) * 8, 0),
                            child: Transform(
                              alignment: page >= pageNumber
                                  ? Alignment.centerRight
                                  : Alignment.centerLeft,
                              transform: Matrix4.identity()
                                ..setEntry(3, 2, .001)
                                ..rotateY((pageNumber - page) * .045),
                              child: Container(
                                margin: const EdgeInsets.fromLTRB(
                                  14,
                                  12,
                                  14,
                                  16,
                                ),
                                decoration: BoxDecoration(
                                  color: readingSurface,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .outlineVariant
                                        .withValues(alpha: .5),
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: .08 + .12 * distance,
                                      ),
                                      blurRadius: 20 + 10 * distance,
                                      offset: Offset(3 + 7 * distance, 8),
                                    ),
                                    BoxShadow(
                                      color: Colors.white.withValues(
                                        alpha: .18 * (1 - distance),
                                      ),
                                      blurRadius: 8,
                                      offset: const Offset(-3, -2),
                                    ),
                                  ],
                                ),
                                child: child,
                              ),
                            ),
                          );
                        },
                        child: SelectionArea(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(22, 18, 22, 28),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${verses.firstOrNull?.bookName ?? 'Bible'} $chapter',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium
                                            ?.copyWith(
                                              color: AppTheme.gold,
                                              fontWeight: FontWeight.w800,
                                            ),
                                      ),
                                    ),
                                    Text(
                                      'PAGE ${pageNumber + 1} / ${pageSlices.length}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall
                                          ?.copyWith(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurfaceVariant,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: .8,
                                          ),
                                    ),
                                  ],
                                ),
                                const Divider(height: 24),
                                for (final verse in versesOnPage)
                                  _readerVerseTile(
                                    verse,
                                    connectedVerses,
                                    highlights,
                                    settings,
                                    readingInk,
                                    reduceMotion,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  )
                : SelectionArea(
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: maxReadingWidth),
                        child: ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.fromLTRB(22, 12, 22, 100),
                          itemCount: verses.length,
                          itemBuilder: (context, index) => _readerVerseTile(
                            verses[index],
                            connectedVerses,
                            highlights,
                            settings,
                            readingInk,
                            reduceMotion,
                          ),
                        ),
                      ),
                    ),
                  ),
          ),
          floatingActionButtonLocation:
              FloatingActionButtonLocation.centerFloat,
          floatingActionButton: selected.isEmpty
              ? null
              : FloatingActionButton.extended(
                  onPressed: () => _actions(
                    context,
                    verses
                        .where((verse) => selected.contains(verse.id))
                        .toList(),
                  ),
                  icon: const Icon(Icons.more_horiz_rounded),
                  label: Text(
                    selected.length == 1
                        ? '1 verse selected'
                        : '${selected.length} verses selected',
                  ),
                ),
          bottomNavigationBar: _quiet && !_controlsVisible
              ? null
              : SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: settings.readingMode == 'pages'
                                ? (_pageIndex > 0 || chapter > 1
                                      ? () => _turnPage(
                                          -1,
                                          pageSlices.length,
                                          repo,
                                        )
                                      : null)
                                : (chapter > 1
                                      ? () => setState(() {
                                          chapter--;
                                          selected.clear();
                                          _resetPagePosition();
                                        })
                                      : null),
                            icon: const Icon(Icons.chevron_left),
                            label: Text(
                              settings.readingMode == 'pages'
                                  ? 'Previous page'
                                  : 'Previous chapter',
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton.tonalIcon(
                            onPressed: settings.readingMode == 'pages'
                                ? () => _turnPage(1, pageSlices.length, repo)
                                : () async {
                                    final count = await repo.chapterCount(bookId);
                                    if (chapter < count && mounted) {
                                      setState(() {
                                        chapter++;
                                        selected.clear();
                                        _resetPagePosition();
                                      });
                                    }
                                  },
                            icon: const Icon(Icons.chevron_right),
                            label: Text(
                              settings.readingMode == 'pages'
                                  ? 'Next page'
                                  : 'Next chapter',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        );
      },
    );
  }

  Color _color(String hex) =>
      Color(int.parse('FF${hex.replaceAll('#', '')}', radix: 16));
  Future<void> _actions(
    BuildContext context,
    List<BibleVerse> selectedVerses,
  ) async {
    final repo = ref.read(bibleRepositoryProvider);
    final verseIds = selectedVerses.map((verse) => verse.id);
    final first = selectedVerses.first;
    final last = selectedVerses.last;
    final reference = selectedVerses.length == 1
        ? first.reference
        : '${first.bookName} ${first.chapter}:${first.number}-${last.number}';
    final selectedText = selectedVerses
        .map((verse) => '${verse.number} ${verse.text}')
        .join('\n');
    final savedToMemory = selectedVerses.length == 1
        ? await repo.isMemoryVerse(first.id)
        : false;
    if (!context.mounted) return;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(c).height * 0.82,
          ),
          child: ListTileTheme(
            data: ListTileThemeData(
              iconColor: Theme.of(c).colorScheme.primary,
              contentPadding: const EdgeInsets.symmetric(horizontal: 22),
              titleTextStyle: Theme.of(
                c,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              subtitleTextStyle: Theme.of(c).textTheme.bodySmall?.copyWith(
                color: Theme.of(c).colorScheme.onSurfaceVariant,
              ),
            ),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(0, 4, 0, 18),
              shrinkWrap: true,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
                  child: Container(
                    padding: const EdgeInsets.all(17),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Theme.of(
                            c,
                          ).colorScheme.primary.withValues(alpha: .16),
                          Theme.of(
                            c,
                          ).colorScheme.tertiary.withValues(alpha: .08),
                          Theme.of(c).colorScheme.surfaceContainerHighest,
                        ],
                      ),
                      border: Border.all(
                        color: Theme.of(
                          c,
                        ).colorScheme.primary.withValues(alpha: .18),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.auto_awesome_rounded,
                              size: 18,
                              color: Theme.of(c).colorScheme.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                reference,
                                style: Theme.of(c).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Theme.of(
                                  c,
                                ).colorScheme.primary.withValues(alpha: .11),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                '${selectedVerses.length} ${selectedVerses.length == 1 ? 'VERSE' : 'VERSES'}',
                                style: Theme.of(c).textTheme.labelSmall
                                    ?.copyWith(
                                      color: Theme.of(c).colorScheme.primary,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: .35,
                                    ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          selectedText,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(c).textTheme.bodyMedium?.copyWith(
                            fontFamily: 'serif',
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 9),
                        Text(
                          first.versionAbbreviation,
                          style: Theme.of(c).textTheme.labelSmall?.copyWith(
                            color: Theme.of(c).colorScheme.onSurfaceVariant,
                            letterSpacing: .7,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 0, 22, 6),
                  child: Text(
                    'VERSE ACTIONS',
                    style: Theme.of(c).textTheme.labelSmall?.copyWith(
                      color: Theme.of(c).colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.bookmark_add_outlined),
                  title: Text(
                    selectedVerses.length == 1
                        ? 'Toggle bookmark'
                        : 'Toggle bookmarks',
                  ),
                  onTap: () async {
                    await repo.toggleBookmarks(verseIds);
                    HapticFeedback.lightImpact();
                    if (c.mounted) Navigator.pop(c);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.menu_book_outlined),
                  title: const Text('Quick context'),
                  enabled: selectedVerses.length == 1,
                  subtitle: const Text('See the surrounding passage here'),
                  onTap: selectedVerses.length != 1
                      ? null
                      : () {
                          Navigator.pop(c);
                          _quickContext(first);
                        },
                ),
                ListTile(
                  leading: const Icon(Icons.center_focus_strong),
                  title: const Text('Verse Lens'),
                  enabled: selectedVerses.length == 1,
                  subtitle: const Text('See this verse in context'),
                  onTap: selectedVerses.length != 1
                      ? null
                      : () {
                          Navigator.pop(c);
                          _openLens(first);
                        },
                ),
                ListTile(
                  leading: const Icon(Icons.self_improvement),
                  title: const Text('Focus'),
                  enabled: selectedVerses.length == 1,
                  subtitle: const Text('Read, reflect, respond, and pray'),
                  onTap: selectedVerses.length != 1
                      ? null
                      : () {
                          Navigator.pop(c);
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => FocusVerseScreen(
                                verse: first,
                                onAskSamSam: () => _askSamSam(first),
                              ),
                            ),
                          );
                        },
                ),
                ListTile(
                  leading: const Icon(Icons.format_color_fill_rounded),
                  title: const Text('Highlight'),
                  subtitle: const Text('Choose a color for these verses'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () async {
                    Set<String> ownedRewards = const {};
                    try {
                      ownedRewards = await BibleRewardsRepository()
                          .ownedRewardIds();
                    } catch (_) {
                      // Built-in colors stay available if the store is unreadable.
                    }
                    final unlockedHighlightColors = BibleRewardCatalog
                        .highlightColors
                        .where((item) => ownedRewards.contains(item.id))
                        .toList();
                    if (!c.mounted) return;
                    final colors = await showModalBottomSheet<String>(
                      context: c,
                      showDragHandle: true,
                      builder: (pickerContext) => SafeArea(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Highlight color',
                                style: Theme.of(pickerContext)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(fontWeight: FontWeight.w900),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                unlockedHighlightColors.isEmpty
                                    ? 'Your classic colors are ready to use.'
                                    : 'Classic colors plus your unlocked rare colors.',
                                style: Theme.of(pickerContext)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: Theme.of(
                                        pickerContext,
                                      ).colorScheme.onSurfaceVariant,
                                    ),
                              ),
                              const SizedBox(height: 18),
                              Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  for (final color in const [
                                    ('Sunlit Gold', 'F6D365'),
                                    ('Sage', '8ED1B2'),
                                    ('Sky Blue', '93B8F4'),
                                    ('Lilac', 'D4A5E8'),
                                  ])
                                    HighlightColorChoice(
                                      name: color.$1,
                                      hex: color.$2,
                                      color: _color(color.$2),
                                    ),
                                  for (final color in unlockedHighlightColors)
                                    HighlightColorChoice(
                                      name: color.name,
                                      hex: color.hex,
                                      color: _color(color.hex),
                                      rare: true,
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                    if (colors == null) return;
                    await repo.setHighlights(verseIds, colors);
                    HapticFeedback.lightImpact();
                    if (c.mounted) Navigator.pop(c);
                    if (mounted) setState(() {});
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.psychology_alt_outlined),
                  title: Text(savedToMemory ? 'Memory Verse ✓' : 'Remember'),
                  enabled: selectedVerses.length == 1,
                  subtitle: Text(
                    savedToMemory
                        ? 'Open your saved verse for recall practice'
                        : 'Save this verse for private recall practice',
                  ),
                  onTap: selectedVerses.length != 1
                      ? null
                      : () async {
                          if (savedToMemory) {
                            if (c.mounted) Navigator.pop(c);
                            if (mounted) {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => MemoryVersesScreen(
                                    openVerse: (verse) => openReader(
                                      context,
                                      ref,
                                      verse.bookId,
                                      verse.chapter,
                                      focusVerse: verse.number,
                                    ),
                                  ),
                                ),
                              );
                            }
                            return;
                          }
                          await repo.saveMemoryVerse(first.id);
                          HapticFeedback.lightImpact();
                          if (c.mounted) {
                            Navigator.pop(c);
                          }
                          if (!mounted) return;
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            const SnackBar(
                              content: Text('Verse saved to Memory.'),
                            ),
                          );
                        },
                ),
                ListTile(
                  leading: const Icon(Icons.chat_bubble_outline_rounded),
                  title: const Text('Ask Sam-Sam'),
                  enabled: selectedVerses.length == 1,
                  onTap: selectedVerses.length != 1
                      ? null
                      : () {
                          Navigator.pop(c);
                          _askSamSam(first);
                        },
                ),
                ListTile(
                  leading: const Icon(Icons.format_color_reset),
                  title: const Text('Remove highlight'),
                  onTap: () async {
                    await repo.setHighlights(verseIds, null);
                    if (c.mounted) Navigator.pop(c);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.edit_note),
                  title: const Text('Add note'),
                  enabled: selectedVerses.length == 1,
                  subtitle: selectedVerses.length == 1
                      ? null
                      : const Text('Notes attach to one verse at a time'),
                  onTap: selectedVerses.length != 1
                      ? null
                      : () {
                          Navigator.pop(c);
                          _note(context, first);
                        },
                ),
                ListTile(
                  leading: const Icon(Icons.hub_rounded),
                  title: const Text('Bible cross references'),
                  enabled: selectedVerses.length == 1,
                  subtitle: selectedVerses.length == 1
                      ? const Text('Explore curated related passages')
                      : const Text('Choose one verse to explore connections'),
                  onTap: selectedVerses.length != 1
                      ? null
                      : () {
                          Navigator.pop(c);
                          _openCrossReferences(first);
                        },
                ),
                ListTile(
                  leading: const Icon(Icons.copy),
                  title: const Text('Copy'),
                  onTap: () {
                    Clipboard.setData(
                      ClipboardData(
                        text:
                            '$reference — $selectedText (${first.versionAbbreviation})',
                      ),
                    );
                    Navigator.pop(c);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.share),
                  title: const Text('Share'),
                  onTap: () {
                    final box = context.findRenderObject() as RenderBox?;
                    SharePlus.instance.share(
                      ShareParams(
                        text:
                            '$reference\n$selectedText\n${first.versionAbbreviation}',
                        sharePositionOrigin: box == null
                            ? null
                            : box.localToGlobal(Offset.zero) & box.size,
                      ),
                    );
                    Navigator.pop(c);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.image_outlined),
                  title: const Text('Save as image'),
                  subtitle: selectedVerses.length == 1
                      ? const Text(
                          'Create a Scripture graphic with a designed background',
                        )
                      : const Text('Choose one verse to make an image'),
                  enabled: selectedVerses.length == 1,
                  onTap: selectedVerses.length != 1
                      ? null
                      : () {
                          Navigator.pop(c);
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => VerseWallpaperScreen(
                                style: BibleRewardCatalog.creatorDefault,
                                initialVerse: first,
                              ),
                            ),
                          );
                        },
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (mounted) setState(selected.clear);
  }

  void _askSamSam(BibleVerse verse) => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => SamSamScreen(
        initialQuestion:
            'Let’s talk about ${verse.reference}.\n\n${verse.text}',
      ),
    ),
  );

  void _openLens(BibleVerse verse) => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => VerseLensScreen(
        verse: verse,
        openPassage: _openConnectedPassage,
        askSamSam: _askSamSam,
      ),
    ),
  );

  void _quickContext(BibleVerse verse) => showModalBottomSheet(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) => QuickContextSheet(
      verse: verse,
      onOpenLens: () {
        Navigator.pop(sheetContext);
        _openLens(verse);
      },
    ),
  );

  Future<void> _openConnectedPassage(PassageReference passage) async {
    final repo = ref.read(bibleRepositoryProvider);
    final book = await repo.bookByOrder(
      ref.read(settingsProvider).defaultVersionId,
      passage.bookOrder,
    );
    if (book == null || !mounted) return;
    final verses = await repo.chapter(book.id, passage.chapter);
    if (verses.isEmpty || !mounted) return;
    await openReader(
      context,
      ref,
      book.id,
      passage.chapter,
      focusVerse: passage.startVerse,
    );
  }

  void _openCrossReferences(BibleVerse verse) => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => VerseConnectionsScreen(
        source: verse,
        openPassage: _openConnectedPassage,
      ),
    ),
  );

  Future<void> _note(BuildContext context, BibleVerse v) async {
    final controller = TextEditingController();
    final repository = ref.read(bibleRepositoryProvider);
    var folders = <NoteFolder>[];
    var folderId = await repository.defaultNoteFolderId();
    folders = await repository.noteFolders();
    if (!context.mounted || !mounted) {
      controller.dispose();
      return;
    }
    if (!folders.any((folder) => folder.id == folderId) && folders.isNotEmpty) {
      folderId = folders.first.id;
    }
    await showDialog<void>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setDialogState) => AlertDialog(
          title: Text('Note on ${v.reference}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: controller,
                maxLines: 6,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Write your reflection…',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: folderId,
                decoration: const InputDecoration(labelText: 'Save in folder'),
                items: [
                  for (final folder in folders)
                    DropdownMenuItem(
                      value: folder.id,
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 7,
                            backgroundColor: Color(
                              int.parse('FF${folder.color}', radix: 16),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(folder.name),
                        ],
                      ),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) setDialogState(() => folderId = value);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final content = controller.text.trim();
                if (content.isNotEmpty) {
                  try {
                    await repository.saveNote(
                      v.id,
                      content,
                      folderId: folderId,
                    );
                    if (c.mounted) Navigator.pop(c);
                  } catch (error) {
                    if (c.mounted) {
                      ScaffoldMessenger.of(c).showSnackBar(
                        SnackBar(content: Text('Could not save note: $error')),
                      );
                    }
                  }
                } else {
                  Navigator.pop(c);
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
  }

  void _readingSettings(BuildContext context) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (c) => Consumer(
        builder: (c, ref, _) {
          final s = ref.watch(settingsProvider);
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Living Bible Pages',
                      style: Theme.of(c).textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(
                        value: 'scroll',
                        icon: Icon(Icons.view_agenda_outlined),
                        label: Text('Simple scroll'),
                      ),
                      ButtonSegment(
                        value: 'pages',
                        icon: Icon(Icons.auto_stories_outlined),
                        label: Text('Book pages'),
                      ),
                    ],
                    selected: {s.readingMode},
                    onSelectionChanged: (value) => ref
                        .read(settingsProvider.notifier)
                        .update(s.copyWith(readingMode: value.first)),
                  ),
                  if (s.readingMode == 'pages') ...[
                    const SizedBox(height: 8),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Turn through chapters with subtle page movement and a light haptic.',
                      ),
                    ),
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Page-turn speed - ${s.pageTurnSpeed} ms',
                        style: Theme.of(c).textTheme.bodyMedium,
                      ),
                    ),
                    Slider(
                      value: s.pageTurnSpeed.toDouble(),
                      min: 250,
                      max: 1400,
                      divisions: 23,
                      label: '${s.pageTurnSpeed} ms',
                      onChanged: (value) => ref
                          .read(settingsProvider.notifier)
                          .update(
                            s.copyWith(pageTurnSpeed: value.round()),
                          ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  SwitchListTile(
                    title: const Text('Quiet Reading'),
                    subtitle: const Text(
                      'A calm, distraction-free night reader',
                    ),
                    value: _quiet,
                    onChanged: (v) => _setQuiet(v, s),
                  ),
                  Text(
                    'Text size ${s.fontSize.round()}',
                    style: Theme.of(c).textTheme.titleMedium,
                  ),
                  Slider(
                    value: s.fontSize,
                    min: 14,
                    max: 32,
                    onChanged: (v) => ref
                        .read(settingsProvider.notifier)
                        .update(s.copyWith(fontSize: v)),
                  ),
                  SwitchListTile(
                    title: const Text('Serif reading font'),
                    value: s.serif,
                    onChanged: (v) => ref
                        .read(settingsProvider.notifier)
                        .update(s.copyWith(serif: v)),
                  ),
                  SegmentedButton<double>(
                    segments: const [
                      ButtonSegment(value: 1.35, label: Text('Compact')),
                      ButtonSegment(value: 1.65, label: Text('Normal')),
                      ButtonSegment(value: 1.95, label: Text('Relaxed')),
                    ],
                    selected: {
                      s.lineHeight < 1.5
                          ? 1.35
                          : s.lineHeight > 1.8
                          ? 1.95
                          : 1.65,
                    },
                    onSelectionChanged: (v) => ref
                        .read(settingsProvider.notifier)
                        .update(s.copyWith(lineHeight: v.first)),
                  ),
                  const SizedBox(height: 10),
                  _ReadingWidthOptions(
                    selected: s.readingWidth,
                    onSelected: (width) => ref
                        .read(settingsProvider.notifier)
                        .update(s.copyWith(readingWidth: width)),
                  ),
                  SwitchListTile(
                    title: const Text('Bold verse numbers'),
                    value: s.boldVerseNumbers,
                    onChanged: (v) => ref
                        .read(settingsProvider.notifier)
                        .update(s.copyWith(boldVerseNumbers: v)),
                  ),
                  SwitchListTile(
                    title: const Text('Verse numbers'),
                    value: s.showVerseNumbers,
                    onChanged: (v) => ref
                        .read(settingsProvider.notifier)
                        .update(s.copyWith(showVerseNumbers: v)),
                  ),
                  if (_quiet) ...[
                    const SizedBox(height: 8),
                    const Text('Reading tone'),
                    _QuietToneOptions(
                      selected: s.quietTone,
                      onSelected: (tone) => ref
                          .read(settingsProvider.notifier)
                          .update(s.copyWith(quietTone: tone)),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _endMyReading(BibleVerse verse) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'BEFORE YOU REST',
                style: TextStyle(
                  color: AppTheme.gold,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                verse.reference,
                style: Theme.of(
                  c,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                '“${verse.text}”',
                style: const TextStyle(fontFamily: 'serif', height: 1.5),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: () => Navigator.pop(c, 'reflect'),
                    child: const Text('Reflect'),
                  ),
                  OutlinedButton(
                    onPressed: () => Navigator.pop(c, 'save'),
                    child: const Text('Save Verse'),
                  ),
                  OutlinedButton(
                    onPressed: () => Navigator.pop(c, 'continue'),
                    child: const Text('Continue Reading'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(c, 'goodnight'),
                    child: const Text('Good Night'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || action == null || action == 'continue') return;
    if (action == 'reflect') {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => FocusVerseScreen(
            verse: verse,
            onAskSamSam: () => _askSamSam(verse),
          ),
        ),
      );
      return;
    }
    if (action == 'save') {
      await ref.read(bibleRepositoryProvider).toggleBookmark(verse.id);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Verse saved.')));
      }
      return;
    }
    if (ref.read(settingsProvider).rememberLastLight) {
      await ref.read(bibleRepositoryProvider).saveLastLight(verse);
    }
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('GOOD NIGHT'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Take this Word with you.'),
            const SizedBox(height: 16),
            Text(
              verse.reference,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              '“${verse.text}”',
              style: const TextStyle(fontFamily: 'serif'),
            ),
            const SizedBox(height: 16),
            const Text('Rest well.'),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () {
              Navigator.pop(c);
              Navigator.pop(context);
            },
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }
}

class _SamSamMessage {
  const _SamSamMessage(
    this.text, {
    required this.fromSamSam,
    this.verses = const [],
    this.online = false,
  });
  final String text;
  final bool fromSamSam;
  final bool online;
  final List<BibleVerse> verses;
}

class SamSamScreen extends ConsumerStatefulWidget {
  const SamSamScreen({super.key, this.initialQuestion, this.companion});
  final String? initialQuestion;
  final String? companion;

  @override
  ConsumerState<SamSamScreen> createState() => _SamSamScreenState();
}

class _SamSamScreenState extends ConsumerState<SamSamScreen> {
  String get _companion =>
      widget.companion ?? ref.read(settingsProvider).aiCompanion;
  bool get _isYanna => _companion == 'yanna';
  bool get _isKJoyce => _companion == 'kjoyce';
  String get _companionName => _companionDisplayName(_companion);
  String get _companionAsset => switch (_companion) {
    'yanna' => 'assets/images/yanna.png',
    'kjoyce' => 'assets/images/k_joyce.png',
    _ => 'assets/images/sam_sam_companion.png',
  };
  String get _welcomeMessage => _isKJoyce
      ? 'Hi, I’m KJoyce. I’m here to help you explore Scripture with care and curiosity.'
      : _isYanna
      ? 'Hi, I’m Yanna. Ask me about Scripture, share what’s on your mind, or ask for practical help. I’ll keep our conversation in context.'
      : 'Hi, I’m Sam-Sam. Ask me about Scripture, share what’s on your mind, or ask for practical help. I’ll keep our conversation in context.';

  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  late final SamSamAssistant _assistant;
  late final OnlineSamSamService _online;
  final _messages = <_SamSamMessage>[];
  bool _thinking = false;
  String _language = 'English';

  List<String> get _suggestions => [
    'Hi $_companionName!',
    'What can you do?',
    'What did I read yesterday?',
    'I feel anxious',
    'Tell me about Jesus',
    'Find verses about hope',
  ];

  @override
  void initState() {
    super.initState();
    _messages.add(_SamSamMessage(_welcomeMessage, fromSamSam: true));
    _assistant = SamSamAssistant(
      ref.read(bibleRepositoryProvider),
      journeyRepository: ref.read(journeyRepositoryProvider),
    );
    _online = OnlineSamSamService();
    if (widget.initialQuestion != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _controller.text = widget.initialQuestion!;
        _ask();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    _online.dispose();
    super.dispose();
  }

  Future<void> _ask([String? suggested]) async {
    final question = (suggested ?? _controller.text).trim();
    if (question.isEmpty || _thinking) return;
    _controller.clear();
    final history = _messages
        .where((message) => message.text != _welcomeMessage)
        .toList()
        .reversed
        .take(6)
        .toList()
        .reversed
        .map(
          (message) => {
            'role': message.fromSamSam ? 'assistant' : 'user',
            'content': message.text.length <= 1200
                ? message.text
                : message.text.substring(0, 1200),
          },
        )
        .toList();
    final offlineConversation = _messages
        .where((message) => !message.fromSamSam)
        .map((message) => message.text)
        .toList();
    setState(() {
      _messages.add(_SamSamMessage(question, fromSamSam: false));
      _thinking = true;
    });
    _scrollToEnd();
    SamSamReply? reply;
    var usedOnline = false;
    try {
      var onlineAvailable = false;
      if (_online.configured) {
        try {
          onlineAvailable = await _online.hasNetworkConnection();
        } on Object {
          onlineAvailable = false;
        }
      }
      if (onlineAvailable) {
        try {
          final versionId = ref.read(settingsProvider).defaultVersionId;
          var scriptureContext = '';
          try {
            scriptureContext = await _scriptureContext(question, versionId);
          } catch (error) {
            debugPrint(
              'Could not retrieve Scripture context for $_companionName: $error',
            );
          }
          reply = SamSamReply(
            await _online.ask(
              question: _isYanna
                  ? 'Please answer in Yanna’s warm, encouraging voice as the Veralume Bible companion. Do not say you are Sam-Sam. User question: $question'
                  : _isKJoyce
                  ? 'Please answer in KJoyce’s warm, thoughtful voice as the Veralume Bible companion. Do not say you are Sam-Sam. User question: $question'
                  : question,
              language: _language,
              conversation: history,
              scriptureContext: scriptureContext,
              companion: _companion,
            ),
          );
          usedOnline = true;
        } on SamSamOnlineException catch (error) {
          reply = await _replyOffline(question, offlineConversation);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  '${_onlineFailureMessage(error)} Using the offline Bible guide.',
                ),
              ),
            );
          }
        }
      } else {
        reply = await _replyOffline(question, offlineConversation);
      }
    } catch (error) {
      debugPrint('$_companionName could not prepare a response: $error');
      reply = const SamSamReply(
        'I couldn’t prepare a reply just now. Please try sending your message again.',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'The companion could not reach the online service or local Bible data. '
              'Please try again when the connection is available.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _messages.add(
            _SamSamMessage(
              reply?.message ??
                  'I could not prepare a reply. Please try again.',
              fromSamSam: true,
              verses: reply?.verses ?? const [],
              online: usedOnline,
            ),
          );
          _thinking = false;
        });
        _scrollToEnd();
      }
    }
  }

  Future<SamSamReply> _replyOffline(
    String question,
    List<String> offlineConversation,
  ) async {
    final reply = await _assistant.ask(
      question,
      ref.read(settingsProvider).defaultVersionId,
      language: _language,
      conversation: offlineConversation,
    );
    if (_companion == 'sam-sam') return reply;
    return SamSamReply(
      reply.message
          .replaceAll('Sam-Sam', _companionName)
          .replaceAll('SamSam', _companionName),
      verses: reply.verses,
    );
  }

  Future<String> _scriptureContext(String question, int versionId) async {
    final repository = ref.read(bibleRepositoryProvider);
    final books = await repository.books(versionId);
    final normalizedQuestion = question.toLowerCase();
    final references = <(int, int, int?)>[];
    final candidates = <(String, int)>[
      for (final book in books) (book.name, book.order),
      for (final book in books) (book.abbreviation, book.order),
    ]..sort((a, b) => b.$1.length.compareTo(a.$1.length));

    for (final (name, bookOrder) in candidates) {
      if (name.trim().isEmpty) continue;
      final escaped = name
          .trim()
          .toLowerCase()
          .split(RegExp(r'\s+'))
          .map(RegExp.escape)
          .join(r'\s+');
      final match = RegExp(
        '\\b$escaped\\s+(\\d+)(?:\\s*:\\s*(\\d+))?',
      ).firstMatch(normalizedQuestion);
      if (match == null) continue;
      references.add((
        bookOrder,
        int.parse(match.group(1)!),
        match.group(2) == null ? null : int.parse(match.group(2)!),
      ));
      break;
    }

    final found = <BibleVerse>[];
    for (final (bookOrder, chapter, verse) in references) {
      final book = books.where((item) => item.order == bookOrder).firstOrNull;
      if (book == null) continue;
      if (verse != null) {
        final passages = await repository.passageByReference(
          book.name,
          chapter,
          startVerse: verse,
          endVerse: verse,
          versionId: versionId,
        );
        found.addAll(passages);
      } else {
        final passages = await repository.chapter(book.id, chapter);
        found.addAll(passages.take(8));
      }
    }

    if (found.isEmpty) {
      final ignored = <String>{
        'about',
        'also',
        'and',
        'are',
        'bible',
        'can',
        'does',
        'explain',
        'from',
        'give',
        'help',
        'how',
        'into',
        'mean',
        'meaning',
        'please',
        'scripture',
        'tell',
        'that',
        'the',
        'this',
        'verse',
        'what',
        'when',
        'where',
        'which',
        'with',
        'would',
        'why',
        'you',
      };
      final terms = RegExp(r'[a-zA-Z]{3,}')
          .allMatches(question)
          .map((match) => match.group(0)!.toLowerCase())
          .where((term) => !ignored.contains(term))
          .toSet()
          .take(4)
          .toList();
      if (terms.isNotEmpty) {
        final results = await repository.searchAnyTerms(
          terms,
          versionId: versionId,
          limit: 24,
        );
        final ranked = results.toList()
          ..sort((a, b) {
            int score(BibleVerse verse) => terms
                .where((term) => verse.text.toLowerCase().contains(term))
                .length;
            return score(b).compareTo(score(a));
          });
        found.addAll(ranked.take(4));
      }
    }

    if (found.isEmpty) return '';
    final version = found.first.versionAbbreviation;
    final context = found
        .take(6)
        .map((verse) => '${verse.reference} ($version): ${verse.text}')
        .join('\n');
    return context.length <= 3600 ? context : context.substring(0, 3600);
  }

  Future<void> _startNewConversation() async {
    if (_messages.length == 1) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Start a new conversation?'),
        content: const Text(
          'This conversation will be cleared from this screen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('New chat'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _messages
        ..clear()
        ..add(_SamSamMessage(_welcomeMessage, fromSamSam: true));
    });
    _scrollToEnd();
  }

  void _scrollToEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Row(
        children: [
          _SamSamAvatar(
            size: 40,
            companionName: _companionName,
            asset: _companionAsset,
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_companionName),
              Text(
                _online.configured
                    ? 'Online AI when connected'
                    : 'Offline guide · online AI not configured',
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: 'New conversation',
          onPressed: _thinking ? null : _startNewConversation,
          icon: const Icon(Icons.add_comment_outlined),
        ),
        PopupMenuButton<String>(
          tooltip: 'Response language',
          initialValue: _language,
          onSelected: (value) => setState(() => _language = value),
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'English', child: Text('English')),
            PopupMenuItem(value: 'Tagalog', child: Text('Tagalog')),
            PopupMenuItem(value: 'Bisaya', child: Text('Bisaya')),
          ],
          icon: const Icon(Icons.translate_rounded),
        ),
      ],
    ),
    body: SafeArea(
      top: false,
      child: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              itemCount: _messages.length + (_thinking ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == _messages.length) {
                  return Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        _SamSamAvatar(
                          size: 40,
                          companionName: _companionName,
                          asset: _companionAsset,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '$_companionName is looking through Scripture…',
                            style: TextStyle(fontStyle: FontStyle.italic),
                          ),
                        ),
                        SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ],
                    ),
                  );
                }
                final message = _messages[index];
                return _SamSamBubble(
                  message: message,
                  companionName: _companionName,
                  asset: _companionAsset,
                );
              },
            ),
          ),
          if (_messages.length == 1 && !_thinking)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  for (final suggestion in _suggestions)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ActionChip(
                        label: Text(suggestion),
                        onPressed: () => _ask(suggestion),
                      ),
                    ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            child: TextField(
              controller: _controller,
              enabled: !_thinking,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _ask(),
              decoration: InputDecoration(
                hintText: 'Ask $_companionName about the Bible…',
                prefixIcon: const Icon(Icons.chat_bubble_outline_rounded),
                filled: true,
                fillColor: Theme.of(context).colorScheme.surfaceContainerLow,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide(
                    color: Theme.of(
                      context,
                    ).colorScheme.outlineVariant.withValues(alpha: .5),
                  ),
                ),
                suffixIcon: Padding(
                  padding: const EdgeInsets.all(5),
                  child: IconButton.filled(
                    tooltip: 'Send',
                    onPressed: _thinking ? null : _ask,
                    icon: const Icon(Icons.arrow_upward_rounded, size: 20),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _SamSamBubble extends ConsumerWidget {
  const _SamSamBubble({
    required this.message,
    required this.companionName,
    required this.asset,
  });
  final _SamSamMessage message;
  final String companionName;
  final String asset;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Row(
    mainAxisAlignment: message.fromSamSam
        ? MainAxisAlignment.start
        : MainAxisAlignment.end,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (message.fromSamSam) ...[
        _SamSamAvatar(
          size: 34,
          companionName: companionName,
          asset: asset,
        ),
        const SizedBox(width: 9),
      ],
      Flexible(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 620),
          margin: const EdgeInsets.only(bottom: 3),
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
          decoration: BoxDecoration(
            color: message.fromSamSam
                ? Theme.of(context).colorScheme.surfaceContainerHighest
                : Theme.of(context).colorScheme.primaryContainer,
            border: Border.all(
              color: Theme.of(
                context,
              ).colorScheme.outlineVariant.withValues(alpha: .42),
            ),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(19),
              topRight: const Radius.circular(19),
              bottomLeft: Radius.circular(message.fromSamSam ? 5 : 19),
              bottomRight: Radius.circular(message.fromSamSam ? 19 : 5),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                message.text,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  height: 1.42,
                  decoration: TextDecoration.none,
                ),
              ),
              if (message.fromSamSam) ...[
                const SizedBox(height: 8),
                Text(
                  message.online
                      ? 'ONLINE • OpenRouter'
                      : 'OFFLINE • Local Scripture',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
              for (final verse in message.verses) ...[
                const SizedBox(height: 10),
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => openReader(
                    context,
                    ref,
                    verse.bookId,
                    verse.chapter,
                    focusVerse: verse.number,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${verse.reference} · ${verse.versionAbbreviation}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          verse.text,
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ],
  );
}

class _SamSamAvatar extends StatelessWidget {
  const _SamSamAvatar({
    required this.size,
    this.companionName = 'Sam-Sam',
    this.asset = 'assets/images/sam_sam_companion.png',
  });
  final double size;
  final String companionName;
  final String asset;

  @override
  Widget build(BuildContext context) => SamSamAnimatedCharacter(
    height: size,
    asset: asset,
    semanticsLabel: '$companionName, Bible companion',
  );
}

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});
  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final controller = TextEditingController();
  List<BibleVerse>? results;
  bool loading = false;
  int? versionId;
  int? bookId;
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> run() async {
    setState(() => loading = true);
    try {
      results = await ref
          .read(bibleRepositoryProvider)
          .search(controller.text, versionId: versionId, bookId: bookId);
    } catch (_) {
      results = [];
    }
    if (mounted) setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) => PageFrame(
    title: 'Search Scripture',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Text(
            'Find a passage by word, phrase, or topic.',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              height: 1.35,
            ),
          ),
        ),
        FutureBuilder(
          future: ref.read(bibleRepositoryProvider).versions(),
          builder: (context, snapshot) => DropdownButtonFormField<int?>(
            initialValue: versionId,
            decoration: const InputDecoration(labelText: 'Translation'),
            items: [
              const DropdownMenuItem(value: null, child: Text('All versions')),
              for (final version in snapshot.data ?? <BibleVersion>[])
                DropdownMenuItem(
                  value: version.id,
                  child: Text('${version.name} (${version.abbreviation})'),
                ),
            ],
            onChanged: (value) => setState(() {
              versionId = value;
              bookId = null;
            }),
          ),
        ),
        if (versionId != null) ...[
          const SizedBox(height: 10),
          FutureBuilder(
            future: ref.read(bibleRepositoryProvider).books(versionId!),
            builder: (context, snapshot) => DropdownButtonFormField<int?>(
              initialValue: bookId,
              decoration: const InputDecoration(labelText: 'Book'),
              items: [
                const DropdownMenuItem(value: null, child: Text('All books')),
                for (final book in snapshot.data ?? <BibleBook>[])
                  DropdownMenuItem(value: book.id, child: Text(book.name)),
              ],
              onChanged: (value) => setState(() => bookId = value),
            ),
          ),
        ],
        const SizedBox(height: 12),
        TextField(
          controller: controller,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => run(),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            hintText: 'Love, faith, salvation…',
            suffixIcon: IconButton(
              onPressed: run,
              icon: const Icon(Icons.arrow_forward),
            ),
          ),
        ),
        if (loading || results != null) const SizedBox(height: 16),
        if (loading)
          const Padding(
            padding: EdgeInsets.all(24),
            child: CircularProgressIndicator(),
          ),
        if (results != null && !loading && results!.isEmpty)
          const Padding(
            padding: EdgeInsets.all(40),
            child: Column(
              children: [
                Icon(Icons.search_off, size: 56),
                SizedBox(height: 12),
                Text('No verses found. Try another word or phrase.'),
              ],
            ),
          ),
        if (results != null)
          for (final v in results!)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                tileColor: Theme.of(
                  context,
                ).colorScheme.surfaceContainerHighest.withValues(alpha: .55),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(
                    color: Theme.of(
                      context,
                    ).colorScheme.outlineVariant.withValues(alpha: .45),
                  ),
                ),
                title: Text('${v.reference} · ${v.versionAbbreviation}'),
                subtitle: Text(
                  v.text,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () => openReader(
                  context,
                  ref,
                  v.bookId,
                  v.chapter,
                  focusVerse: v.number,
                ),
              ),
            ),
      ],
    ),
  );
}

class BookmarksScreen extends ConsumerStatefulWidget {
  const BookmarksScreen({super.key, this.refreshToken = 0});
  final int refreshToken;
  @override
  ConsumerState<BookmarksScreen> createState() => _BookmarksScreenState();
}

class _BookmarksScreenState extends ConsumerState<BookmarksScreen> {
  final searchController = TextEditingController();
  bool showHighlights = false;

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageFrame(
    title: 'Saved Scripture',
    child: Column(
      children: [
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(
              value: false,
              icon: Icon(Icons.bookmark),
              label: Text('Bookmarks'),
            ),
            ButtonSegment(
              value: true,
              icon: Icon(Icons.highlight),
              label: Text('Highlights'),
            ),
          ],
          selected: {showHighlights},
          onSelectionChanged: (value) =>
              setState(() => showHighlights = value.first),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: searchController,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search_rounded),
            hintText: 'Search saved verses and sermon notes',
            suffixIcon: searchController.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear search',
                    onPressed: () {
                      searchController.clear();
                      setState(() {});
                    },
                    icon: const Icon(Icons.close_rounded),
                  ),
          ),
        ),
        const SizedBox(height: 16),
        if (showHighlights) _highlightList(context) else _bookmarkList(context),
      ],
    ),
  );

  Widget _bookmarkList(BuildContext context) => FutureBuilder(
    future: ref
        .read(bibleRepositoryProvider)
        .bookmarks(query: searchController.text),
    builder: (c, s) {
      final items = s.data ?? <SavedVerse>[];
      if (s.connectionState != ConnectionState.done) {
        return const Center(child: CircularProgressIndicator());
      }
      if (items.isEmpty) {
        return const _Empty(
          icon: Icons.bookmark_outline,
          title: 'No bookmarks found',
          message: 'Select a verse while reading to save it here.',
        );
      }
      return Column(
        children: [
          for (final saved in items)
            Dismissible(
              key: ValueKey('bookmark-${saved.id}'),
              direction: DismissDirection.endToStart,
              background: _deleteBackground(c),
              onDismissed: (_) => ref
                  .read(bibleRepositoryProvider)
                  .removeBookmark(saved.verse.id),
              child: _verseTile(
                c,
                saved.verse,
                sermonTitle: saved.sermonTitle,
                sermonNote: saved.sermonNote,
                onManage: () =>
                    _manageSermonDetails(c, saved, isHighlight: false),
                onRemove: () async {
                  await ref
                      .read(bibleRepositoryProvider)
                      .removeBookmark(saved.verse.id);
                  if (mounted) setState(() {});
                },
              ),
            ),
        ],
      );
    },
  );

  Widget _highlightList(BuildContext context) => FutureBuilder(
    future: ref
        .read(bibleRepositoryProvider)
        .highlights(query: searchController.text),
    builder: (c, s) {
      final items = s.data ?? <SavedVerse>[];
      if (s.connectionState != ConnectionState.done) {
        return const Center(child: CircularProgressIndicator());
      }
      if (items.isEmpty) {
        final hasSearch = searchController.text.trim().isNotEmpty;
        return _Empty(
          icon: Icons.highlight,
          title: hasSearch ? 'No matching highlights' : 'No highlights yet',
          message: hasSearch
              ? 'Try another search or clear it to see all your highlights.'
              : 'Select verses in the reader and choose a highlight color.',
        );
      }
      return Column(
        children: [
          for (final saved in items)
            Dismissible(
              key: ValueKey('highlight-${saved.id}'),
              direction: DismissDirection.endToStart,
              background: _deleteBackground(c),
              onDismissed: (_) => ref
                  .read(bibleRepositoryProvider)
                  .setHighlight(saved.verse.id, null),
              child: Container(
                decoration: BoxDecoration(
                  border: Border(
                    left: BorderSide(
                      width: 5,
                      color: Color(int.parse('FF${saved.color}', radix: 16)),
                    ),
                  ),
                ),
                child: _verseTile(
                  c,
                  saved.verse,
                  sermonTitle: saved.sermonTitle,
                  sermonNote: saved.sermonNote,
                  onManage: () =>
                      _manageSermonDetails(c, saved, isHighlight: true),
                  onRemove: () async {
                    await ref
                        .read(bibleRepositoryProvider)
                        .setHighlight(saved.verse.id, null);
                    if (mounted) setState(() {});
                  },
                ),
              ),
            ),
        ],
      );
    },
  );

  Widget _deleteBackground(BuildContext context) => Container(
    alignment: Alignment.centerRight,
    padding: const EdgeInsets.all(20),
    color: Theme.of(context).colorScheme.errorContainer,
    child: const Icon(Icons.delete),
  );

  Future<void> _manageSermonDetails(
    BuildContext context,
    SavedVerse saved, {
    required bool isHighlight,
  }) async {
    final titleController = TextEditingController(
      text: saved.sermonTitle ?? '',
    );
    final noteController = TextEditingController(text: saved.sermonNote ?? '');
    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text('Sermon details · ${saved.verse.reference}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Sermon title or topic',
                    hintText: 'e.g. Hope in difficult times',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteController,
                  textCapitalization: TextCapitalization.sentences,
                  minLines: 3,
                  maxLines: 6,
                  decoration: const InputDecoration(
                    labelText: 'Preparation note',
                    hintText: 'Add a reminder for your sermon…',
                    alignLabelWithHint: true,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                await ref
                    .read(bibleRepositoryProvider)
                    .updateSermonDetails(
                      verseId: saved.verse.id,
                      isHighlight: isHighlight,
                      title: titleController.text,
                      note: noteController.text,
                    );
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      );
    } finally {
      titleController.dispose();
      noteController.dispose();
    }
    if (mounted) setState(() {});
  }

  Widget _verseTile(
    BuildContext context,
    BibleVerse verse, {
    String? sermonTitle,
    String? sermonNote,
    required VoidCallback onManage,
    required VoidCallback onRemove,
  }) {
    final hasSermonDetails =
        (sermonTitle?.isNotEmpty ?? false) || (sermonNote?.isNotEmpty ?? false);
    return ListTile(
      tileColor: Theme.of(
        context,
      ).colorScheme.surfaceContainerHighest.withValues(alpha: .55),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: Theme.of(
            context,
          ).colorScheme.outlineVariant.withValues(alpha: .45),
        ),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      title: Text('${verse.reference} · ${verse.versionAbbreviation}'),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(verse.text, maxLines: 3, overflow: TextOverflow.ellipsis),
          if (hasSermonDetails) ...[
            const SizedBox(height: 8),
            if (sermonTitle?.isNotEmpty ?? false)
              Text(
                sermonTitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            if (sermonNote?.isNotEmpty ?? false)
              Text(
                sermonNote!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ],
        ],
      ),
      onTap: () => openReader(
        context,
        ref,
        verse.bookId,
        verse.chapter,
        focusVerse: verse.number,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Manage sermon details',
            onPressed: onManage,
            icon: const Icon(Icons.edit_note_rounded),
          ),
          IconButton(
            tooltip: 'Remove from saved verses',
            onPressed: onRemove,
            icon: const Icon(Icons.delete_outline_rounded),
            color: Theme.of(context).colorScheme.error,
          ),
        ],
      ),
    );
  }
}

class NotesScreen extends ConsumerStatefulWidget {
  const NotesScreen({super.key, this.refreshToken = 0});
  final int refreshToken;
  @override
  ConsumerState<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends ConsumerState<NotesScreen> {
  final searchController = TextEditingController();
  int? selectedFolderId;

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: PageFrame(
      title: 'Notes',
      titleWidget: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Hero(
            tag: 'home-notes-icon',
            child: Icon(Icons.edit_note_rounded),
          ),
          const SizedBox(width: 10),
          Text('Notes', style: Theme.of(context).textTheme.titleLarge),
        ],
      ),
      bottomPadding: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search_rounded),
              hintText: 'Search your notes',
              suffixIcon: searchController.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      onPressed: () {
                        searchController.clear();
                        setState(() {});
                      },
                      icon: const Icon(Icons.close_rounded),
                    ),
            ),
          ),
          const SizedBox(height: 14),
          _folderControls(),
          const SizedBox(height: 16),
          _notesList(),
        ],
      ),
    ),
  );

  Widget _folderControls() => FutureBuilder<List<NoteFolder>>(
    future: ref.read(bibleRepositoryProvider).noteFolders(),
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Text('Folders couldn’t load: ${snapshot.error}');
      }
      if (!snapshot.hasData) {
        return const LinearProgressIndicator();
      }
      final folders = snapshot.data!;
      if (selectedFolderId != null &&
          !folders.any((folder) => folder.id == selectedFolderId)) {
        selectedFolderId = null;
      }
      final matchingFolders = folders.where(
        (folder) => folder.id == selectedFolderId,
      );
      final selectedFolder = matchingFolders.isEmpty
          ? null
          : matchingFolders.first;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Folders',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (selectedFolder != null)
                IconButton(
                  tooltip: 'Rename folder or change its color',
                  onPressed: () => _editFolder(folder: selectedFolder),
                  icon: const Icon(Icons.edit_outlined),
                ),
              if (selectedFolder != null &&
                  folders.isNotEmpty &&
                  selectedFolder.id != folders.first.id)
                IconButton(
                  tooltip: 'Delete folder',
                  onPressed: () => _deleteFolder(selectedFolder),
                  style: IconButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.error,
                  ),
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
              IconButton(
                tooltip: 'Create folder',
                onPressed: () => _editFolder(),
                icon: const Icon(Icons.create_new_folder_outlined),
              ),
            ],
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('All notes'),
                  selected: selectedFolderId == null,
                  onSelected: (_) => setState(() => selectedFolderId = null),
                ),
                for (final folder in folders) ...[
                  const SizedBox(width: 8),
                  ChoiceChip(
                    avatar: CircleAvatar(
                      radius: 7,
                      backgroundColor: _folderColor(folder.color),
                    ),
                    label: Text(folder.name),
                    selected: selectedFolderId == folder.id,
                    onSelected: (_) =>
                        setState(() => selectedFolderId = folder.id),
                  ),
                ],
              ],
            ),
          ),
        ],
      );
    },
  );

  Color _folderColor(String? hex) =>
      Color(int.parse('FF${hex ?? '6C8CE5'}', radix: 16));

  Future<void> _deleteFolder(NoteFolder folder) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Delete ${folder.name}?'),
        content: const Text('Notes in this folder will be moved to General.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete folder'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ref.read(bibleRepositoryProvider).deleteNoteFolder(folder.id);
      if (mounted) {
        setState(() => selectedFolderId = null);
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not delete this folder: $error')),
        );
      }
    }
  }

  Future<void> _editFolder({NoteFolder? folder}) async {
    final controller = TextEditingController(text: folder?.name ?? '');
    var selectedColor = folder?.color ?? '6C8CE5';
    const colors = [
      '6C8CE5',
      'E57373',
      '66BB6A',
      'FFA726',
      'AB7AE0',
      '26A69A',
      'EC6EAD',
      '78909C',
    ];
    final result = await showDialog<(String, String)>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(folder == null ? 'Create folder' : 'Edit folder'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: controller,
                autofocus: true,
                maxLength: 32,
                decoration: const InputDecoration(labelText: 'Folder name'),
              ),
              const SizedBox(height: 12),
              const Text('Folder color'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final color in colors)
                    Semantics(
                      label: 'Choose folder color $color',
                      selected: selectedColor == color,
                      child: InkWell(
                        onTap: () =>
                            setDialogState(() => selectedColor = color),
                        customBorder: const CircleBorder(),
                        child: CircleAvatar(
                          radius: 18,
                          backgroundColor: _folderColor(color),
                          child: selectedColor == color
                              ? const Icon(
                                  Icons.check_rounded,
                                  color: Colors.white,
                                  size: 19,
                                )
                              : null,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final name = controller.text.trim();
                if (name.isNotEmpty) {
                  Navigator.pop(dialogContext, (name, selectedColor));
                }
              },
              child: Text(folder == null ? 'Create' : 'Save'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (result == null || !mounted) return;
    try {
      final repository = ref.read(bibleRepositoryProvider);
      if (folder == null) {
        final id = await repository.createNoteFolder(
          name: result.$1,
          color: result.$2,
        );
        if (mounted) setState(() => selectedFolderId = id);
      } else {
        await repository.updateNoteFolder(
          folder.id,
          name: result.$1,
          color: result.$2,
        );
        if (mounted) setState(() {});
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save this folder: $error')),
        );
      }
    }
  }

  Widget _notesList() => FutureBuilder(
    future: ref
        .read(bibleRepositoryProvider)
        .notes(query: searchController.text, folderId: selectedFolderId),
    builder: (c, s) {
      if (s.connectionState != ConnectionState.done) {
        return const SizedBox(
          height: 140,
          child: Center(child: CircularProgressIndicator()),
        );
      }
      if (s.hasError) {
        return _NotesEmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Notes couldn’t load',
          message: 'Please try again.',
          action: TextButton.icon(
            onPressed: () => setState(() {}),
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Retry'),
          ),
        );
      }
      final items = s.data ?? [];
      if (items.isEmpty) {
        final hasSearch = searchController.text.trim().isNotEmpty;
        return _NotesEmptyState(
          icon: hasSearch ? Icons.search_off_rounded : Icons.edit_note_rounded,
          title: hasSearch
              ? 'No matching notes'
              : selectedFolderId == null
              ? 'No notes yet'
              : 'This folder is empty',
          message: hasSearch
              ? 'Try a different word or clear your search.'
              : selectedFolderId == null
              ? 'Save a reflection from any verse and it will appear here.'
              : 'Move a note here by editing it, or save a reflection from a verse.',
          action: hasSearch
              ? TextButton(
                  onPressed: () {
                    searchController.clear();
                    setState(() {});
                  },
                  child: const Text('Clear search'),
                )
              : null,
        );
      }
      return Column(
        children: [
          for (final n in items) ...[
            GlassCard(
              padding: const EdgeInsets.all(16),
              onTap: () => openReader(
                c,
                ref,
                n.verse.bookId,
                n.verse.chapter,
                focusVerse: n.verse.number,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Theme.of(
                            c,
                          ).colorScheme.primaryContainer.withValues(alpha: .7),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Icon(
                          Icons.menu_book_rounded,
                          color: Theme.of(c).colorScheme.primary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          n.verse.reference,
                          style: Theme.of(c).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: Theme.of(c).colorScheme.primary,
                          ),
                        ),
                      ),
                      if (n.folderName != null) ...[
                        Container(
                          constraints: const BoxConstraints(maxWidth: 105),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: _folderColor(
                              n.folderColor,
                            ).withValues(alpha: .16),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            n.folderName!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: _folderColor(n.folderColor),
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                      ],
                      IconButton.filledTonal(
                        tooltip: 'Edit note',
                        visualDensity: VisualDensity.compact,
                        onPressed: () => _editNote(c, n),
                        icon: const Icon(Icons.edit_outlined, size: 19),
                      ),
                      const SizedBox(width: 4),
                      IconButton.filledTonal(
                        tooltip: 'Delete note',
                        visualDensity: VisualDensity.compact,
                        style: IconButton.styleFrom(
                          foregroundColor: Theme.of(c).colorScheme.error,
                          backgroundColor: Theme.of(
                            c,
                          ).colorScheme.errorContainer,
                        ),
                        onPressed: () async {
                          await ref
                              .read(bibleRepositoryProvider)
                              .deleteNote(n.id);
                          if (mounted) setState(() {});
                        },
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 19,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Theme.of(
                        c,
                      ).colorScheme.surface.withValues(alpha: .72),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      n.content ?? '',
                      style: Theme.of(c).textTheme.bodyLarge?.copyWith(
                        height: 1.5,
                        color: Theme.of(c).colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
        ],
      );
    },
  );

  Future<void> _editNote(BuildContext context, SavedVerse note) async {
    final controller = TextEditingController(text: note.content);
    final repository = ref.read(bibleRepositoryProvider);
    final folders = await repository.noteFolders();
    if (!context.mounted || !mounted) {
      controller.dispose();
      return;
    }
    var folderId = note.folderId ?? await repository.defaultNoteFolderId();
    if (!context.mounted || !mounted) {
      controller.dispose();
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text('Edit ${note.verse.reference}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: controller,
                autofocus: true,
                maxLines: 7,
                decoration: const InputDecoration(
                  hintText: 'Write your reflection…',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: folderId,
                decoration: const InputDecoration(labelText: 'Folder'),
                items: [
                  for (final folder in folders)
                    DropdownMenuItem(
                      value: folder.id,
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 7,
                            backgroundColor: _folderColor(folder.color),
                          ),
                          const SizedBox(width: 8),
                          Text(folder.name),
                        ],
                      ),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) setDialogState(() => folderId = value);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final content = controller.text.trim();
                if (content.isNotEmpty) {
                  await repository.saveNote(
                    note.verse.id,
                    content,
                    id: note.id,
                    folderId: folderId,
                  );
                }
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (mounted) setState(() {});
  }
}

class _NotesEmptyState extends StatelessWidget {
  const _NotesEmptyState({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GlassCard(
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: [
            Icon(icon, size: 34, color: theme.colorScheme.primary),
            const SizedBox(height: 12),
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
            if (action != null) ...[const SizedBox(height: 8), action!],
          ],
        ),
      ),
    );
  }
}

class BibleQuizScreen extends ConsumerStatefulWidget {
  const BibleQuizScreen({super.key});

  @override
  ConsumerState<BibleQuizScreen> createState() => _BibleQuizScreenState();
}

class _BibleQuizScreenState extends ConsumerState<BibleQuizScreen> {
  QuizDifficulty? difficulty;
  List<BibleQuizQuestion> questions = const [];
  int current = 0;
  int score = 0;
  String? selected;
  bool loading = false;
  String? error;
  String _sessionId = '';
  int _coinsEarned = 0;
  String? _rewardError;

  Future<void> _start(QuizDifficulty value) async {
    setState(() {
      difficulty = value;
      loading = true;
      error = null;
      current = 0;
      score = 0;
      selected = null;
      _sessionId = 'quiz-${DateTime.now().microsecondsSinceEpoch}';
      _coinsEarned = 0;
      _rewardError = null;
    });
    try {
      final versionId = ref.read(settingsProvider).defaultVersionId;
      final verses = await ref
          .read(bibleRepositoryProvider)
          .randomVerses(versionId);
      final generated = BibleQuizFactory().create(verses, value);
      if (!mounted) return;
      setState(() {
        questions = generated;
        loading = false;
        if (generated.isEmpty) {
          error = 'Not enough Scripture data was available for this quiz.';
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        loading = false;
        error = 'The offline quiz could not be prepared. Please try again.';
      });
    }
  }

  void _answer(String value) {
    if (selected != null) return;
    setState(() {
      selected = value;
      if (value == questions[current].answer) score++;
    });
  }

  void _timeOut() {
    if (!mounted || selected != null) return;
    setState(() => selected = '');
  }

  Future<void> _next() async {
    if (current + 1 == questions.length) {
      try {
        final result = await BibleRewardsRepository().completeGame(
          BibleGameCompletion(
            sessionId: _sessionId,
            gameType: BibleGameType.bibleQuiz,
            difficulty: difficulty!.name,
            correctAnswers: score,
            totalQuestions: questions.length,
          ),
        );
        if (!mounted) return;
        setState(() {
          current = questions.length;
          _coinsEarned = result.totalCoins;
          _rewardError = null;
        });
      } catch (_) {
        if (!mounted) return;
        setState(
          () => _rewardError =
              'Reward could not be saved. Tap “Retry saving reward” to try again.',
        );
      }
    } else {
      setState(() {
        current++;
        selected = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: PageFrame(
      title: 'Bible Quiz',
      actions: [
        if (difficulty != null)
          IconButton(
            tooltip: 'Choose difficulty',
            onPressed: () => setState(() {
              difficulty = null;
              questions = const [];
              selected = null;
            }),
            icon: const Icon(Icons.tune),
          ),
      ],
      child: _content(context),
    ),
  );

  Widget _content(BuildContext context) {
    if (difficulty == null) return _difficultyPicker(context);
    if (loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 100),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (error != null) {
      return _Empty(
        icon: Icons.error_outline,
        title: 'Quiz unavailable',
        message: error!,
      );
    }
    if (current >= questions.length) return _results(context);
    final question = questions[current];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            _QuizStatChip(
              icon: Icons.help_outline_rounded,
              label: 'Question ${current + 1} of ${questions.length}',
            ),
            const Spacer(),
            _QuizStatChip(
              icon: Icons.stars_rounded,
              label: '$score points',
              accent: true,
            ),
          ],
        ),
        if (selected == null) ...[
          const SizedBox(height: 10),
          QuestionCountdown(
            key: ValueKey('bible-quiz-$current'),
            seconds: 10,
            onExpired: _timeOut,
          ),
        ],
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            minHeight: 8,
            value: (current + 1) / questions.length,
          ),
        ),
        const SizedBox(height: 24),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                question.prompt,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              Text(
                '“${question.passage}”',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  height: 1.55,
                  fontFamily: 'serif',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        for (final option in question.options)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _QuizOption(
              text: option,
              selected: selected == option,
              correct: selected == null ? null : option == question.answer,
              onTap: () => _answer(option),
            ),
          ),
        if (selected != null) ...[
          const SizedBox(height: 6),
          GlassCard(
            child: Row(
              children: [
                Icon(
                  selected == question.answer
                      ? Icons.check_circle_rounded
                      : Icons.menu_book_rounded,
                  color: selected == question.answer
                      ? Colors.green
                      : Theme.of(context).colorScheme.error,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        selected == question.answer
                            ? 'That’s right!'
                            : 'The answer is ${question.answer}.',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 3),
                      Text(question.reference),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (_rewardError != null) ...[
            Text(
              _rewardError!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          FilledButton(
            key: const ValueKey('quiz-next'),
            onPressed: _next,
            child: Text(
              _rewardError != null
                  ? 'Retry saving reward'
                  : current + 1 == questions.length
                  ? 'See results'
                  : 'Next question',
            ),
          ),
        ],
      ],
    );
  }

  Widget _difficultyPicker(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      GlassCard(
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppTheme.gold.withValues(alpha: .18),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                color: AppTheme.gold,
                size: 30,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Choose your challenge',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Build your Scripture knowledge at your own pace. Every round works offline.',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      _DifficultyCard(
        title: 'Easy',
        subtitle: 'Identify the Bible book from a verse.',
        icon: Icons.light_mode_outlined,
        onTap: () => _start(QuizDifficulty.easy),
      ),
      _DifficultyCard(
        title: 'Medium',
        subtitle: 'Choose the exact chapter and verse reference.',
        icon: Icons.auto_awesome_outlined,
        onTap: () => _start(QuizDifficulty.medium),
      ),
      _DifficultyCard(
        title: 'Hard',
        subtitle: 'Complete a missing word from Scripture.',
        icon: Icons.local_fire_department_outlined,
        onTap: () => _start(QuizDifficulty.hard),
      ),
    ],
  );

  Widget _results(BuildContext context) {
    final percentage = questions.isEmpty
        ? 0
        : (score * 100 ~/ questions.length);
    return GlassCard(
      child: Column(
        children: [
          const Icon(
            Icons.emoji_events_outlined,
            size: 72,
            color: AppTheme.gold,
          ),
          const SizedBox(height: 16),
          Text(
            'Quiz complete',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            '$score / ${questions.length}',
            style: Theme.of(context).textTheme.displaySmall,
          ),
          Text('$percentage% correct'),
          const SizedBox(height: 8),
          Text(
            'You earned $_coinsEarned BC',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppTheme.gold,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () => _start(difficulty!),
            icon: const Icon(Icons.shuffle),
            label: const Text('Play another random quiz'),
          ),
          TextButton(
            onPressed: () => setState(() {
              difficulty = null;
              questions = const [];
            }),
            child: const Text('Change difficulty'),
          ),
        ],
      ),
    );
  }
}

class _DifficultyCard extends StatelessWidget {
  const _DifficultyCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String title, subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = switch (title) {
      'Easy' => const Color(0xFF4D9B78),
      'Medium' => const Color(0xFFC28A35),
      _ => const Color(0xFFB65362),
    };
    final level = switch (title) {
      'Easy' => 'LEVEL 01',
      'Medium' => 'LEVEL 02',
      _ => 'LEVEL 03',
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: Ink(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: accent.withValues(alpha: .24)),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  accent.withValues(alpha: .12),
                  theme.colorScheme.surfaceContainerHighest.withValues(
                    alpha: .68,
                  ),
                ],
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: .14),
                    borderRadius: BorderRadius.circular(17),
                  ),
                  child: Icon(icon, size: 27, color: accent),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        level,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: accent,
                          fontWeight: FontWeight.w900,
                          letterSpacing: .9,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.arrow_forward_rounded, color: accent, size: 21),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuizStatChip extends StatelessWidget {
  const _QuizStatChip({
    required this.icon,
    required this.label,
    this.accent = false,
  });

  final IconData icon;
  final String label;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final color = accent
        ? AppTheme.gold
        : Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 17, color: color),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _QuizOption extends StatelessWidget {
  const _QuizOption({
    required this.text,
    required this.selected,
    required this.correct,
    required this.onTap,
  });

  final String text;
  final bool selected;
  final bool? correct;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = correct == true
        ? Colors.green
        : selected && correct == false
        ? Theme.of(context).colorScheme.error
        : null;
    return Semantics(
      button: true,
      selected: selected,
      label: text,
      child: OutlinedButton(
        onPressed: correct == null ? onTap : null,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          alignment: Alignment.centerLeft,
          foregroundColor: color,
          side: color == null ? null : BorderSide(color: color, width: 2),
        ),
        child: Text(text),
      ),
    );
  }
}

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider),
        notifier = ref.read(settingsProvider.notifier);

    Future<void> openAboutLink(String value) async {
      try {
        await ExternalLinkService.instance.open(value);
      } catch (error) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not open link: $error')));
      }
    }

    Future<void> selectSamSam() => notifier.update(
      s.copyWith(aiCompanion: 'sam-sam'),
    );

    Future<void> editCompanionSize() async {
      final controller = TextEditingController(
        text: (s.samSamScale * 100).round().toString(),
      );
      final percent = await showDialog<int>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Set companion size'),
          content: TextField(
            controller: controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              labelText: 'Size',
              suffixText: '%',
              helperText: 'Choose a value from 25% to 135%',
            ),
            onSubmitted: (_) => Navigator.of(dialogContext).pop(
              int.tryParse(controller.text) ?? -1,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(
                int.tryParse(controller.text) ?? -1,
              ),
              child: const Text('Apply'),
            ),
          ],
        ),
      );
      controller.dispose();
      if (!context.mounted || percent == null) return;
      if (percent < 25 || percent > 135) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(content: Text('Enter a size from 25% to 135%.')),
          );
        return;
      }
      await notifier.update(s.copyWith(samSamScale: percent / 100));
    }

    Future<void> unlockOrSelectYanna() async {
      if (s.yannaUnlocked) {
        await notifier.update(
          s.copyWith(aiCompanion: 'yanna', samSamEnabled: true),
        );
        return;
      }
      final codeController = TextEditingController();
      final enteredCode = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Unlock Yanna'),
          content: TextField(
            controller: codeController,
            autofocus: true,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.done,
            onSubmitted: (value) => Navigator.of(dialogContext).pop(value),
            decoration: const InputDecoration(
              labelText: 'Access code',
              prefixIcon: Icon(Icons.lock_outline_rounded),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(
                dialogContext,
              ).pop(codeController.text),
              child: const Text('Unlock'),
            ),
          ],
        ),
      );
      codeController.dispose();
      if (!context.mounted || enteredCode == null) return;
      if (!_matchesYannaUnlockCode(enteredCode)) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(content: Text('That access code was not recognized.')),
          );
        return;
      }
      await notifier.update(
        s.copyWith(
          yannaUnlocked: true,
          aiCompanion: 'yanna',
          samSamEnabled: true,
        ),
      );
    }

    Future<void> unlockOrSelectKJoyce() async {
      if (s.kJoyceUnlocked) {
        await notifier.update(
          s.copyWith(aiCompanion: 'kjoyce', samSamEnabled: true),
        );
        return;
      }

      final codeController = TextEditingController();
      final enteredCode = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Unlock KJoyce'),
          content: TextField(
            controller: codeController,
            autofocus: true,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.done,
            onSubmitted: (value) => Navigator.of(dialogContext).pop(value),
            decoration: const InputDecoration(
              labelText: 'Access code',
              prefixIcon: Icon(Icons.lock_outline_rounded),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(
                dialogContext,
              ).pop(codeController.text),
              child: const Text('Continue'),
            ),
          ],
        ),
      );
      codeController.dispose();
      if (!context.mounted || enteredCode == null) return;
      if (!_matchesKJoyceUnlockCode(enteredCode)) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(content: Text('That access code was not recognized.')),
          );
        return;
      }

      final passed = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const KJoyceUnlockQuiz(),
      );
      if (!context.mounted) return;
      if (passed == true) {
        await notifier.update(
          s.copyWith(
            kJoyceUnlocked: true,
            aiCompanion: 'kjoyce',
            samSamEnabled: true,
          ),
        );
      } else if (passed == false) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('KJoyce stays locked. Enter the code to try a new quiz.'),
            ),
          );
      }
    }

    return PageFrame(
      title: 'Settings',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Section(
            'Appearance',
            icon: Icons.palette_rounded,
            color: AppTheme.gold,
          ),
          _ThemeSelector(
            selected: s.theme,
            onSelected: (theme) => notifier.update(s.copyWith(theme: theme)),
          ),
          _Section(
            'Opening Animation',
            icon: Icons.auto_awesome_rounded,
            color: const Color(0xFFD9B86C),
          ),
          SwitchListTile(
            secondary: const _SettingsGlyph(
              icon: Icons.auto_awesome_rounded,
              color: AppTheme.gold,
            ),
            title: const Text('Veralume wordmark reveal'),
            subtitle: const Text('Reveal the animated name at launch'),
            value: s.openingAnimationEnabled,
            onChanged: (enabled) =>
                notifier.update(s.copyWith(openingAnimationEnabled: enabled)),
          ),
          ListTile(
            leading: const _SettingsGlyph(
              icon: Icons.event_repeat_rounded,
              color: Color(0xFF5A92C8),
            ),
            title: const Text('When to play'),
            subtitle: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'first', label: Text('First launch')),
                ButtonSegment(value: 'every', label: Text('Every launch')),
              ],
              selected: {s.openingAnimationMode == 'every' ? 'every' : 'first'},
              onSelectionChanged: (value) => notifier.update(
                s.copyWith(openingAnimationMode: value.first),
              ),
            ),
          ),
          const ListTile(
            leading: _SettingsGlyph(
              icon: Icons.touch_app_rounded,
              color: Color(0xFF4D9B91),
            ),
            title: Text('Skip anytime'),
            subtitle: Text('Tap the opening screen to continue immediately.'),
          ),
          _Section(
            'Reading',
            icon: Icons.menu_book_rounded,
            color: const Color(0xFF5A92C8),
          ),
          ListTile(
            leading: const _SettingsGlyph(
              icon: Icons.format_size_rounded,
              color: Color(0xFF5A92C8),
            ),
            title: Text('Font size · ${s.fontSize.round()}'),
            subtitle: Slider(
              value: s.fontSize,
              min: 14,
              max: 32,
              onChanged: (v) => notifier.update(s.copyWith(fontSize: v)),
            ),
          ),
          ListTile(
            leading: const _SettingsGlyph(
              icon: Icons.format_line_spacing_rounded,
              color: Color(0xFF4D9B91),
            ),
            title: Text('Line spacing · ${s.lineHeight.toStringAsFixed(1)}'),
            subtitle: Slider(
              value: s.lineHeight,
              min: 1.2,
              max: 2.1,
              onChanged: (v) => notifier.update(s.copyWith(lineHeight: v)),
            ),
          ),
          SwitchListTile(
            secondary: const _SettingsGlyph(
              icon: Icons.text_fields_rounded,
              color: Color(0xFF8E7AC9),
            ),
            title: const Text('Serif reading font'),
            value: s.serif,
            onChanged: (v) => notifier.update(s.copyWith(serif: v)),
          ),
          SwitchListTile(
            secondary: const _SettingsGlyph(
              icon: Icons.format_list_numbered_rounded,
              color: Color(0xFFD9B86C),
            ),
            title: const Text('Show verse numbers'),
            value: s.showVerseNumbers,
            onChanged: (v) => notifier.update(s.copyWith(showVerseNumbers: v)),
          ),
          SwitchListTile(
            secondary: const _SettingsGlyph(
              icon: Icons.format_bold_rounded,
              color: Color(0xFF5A92C8),
            ),
            title: const Text('Bold verse numbers'),
            value: s.boldVerseNumbers,
            onChanged: (v) => notifier.update(s.copyWith(boldVerseNumbers: v)),
          ),
          ListTile(
            leading: const _SettingsGlyph(
              icon: Icons.width_normal_rounded,
              color: Color(0xFF4D9B91),
            ),
            title: const Text('Reading width'),
            subtitle: _ReadingWidthOptions(
              selected: s.readingWidth,
              onSelected: (width) =>
                  notifier.update(s.copyWith(readingWidth: width)),
            ),
          ),
          SwitchListTile(
            secondary: const _SettingsGlyph(
              icon: Icons.fullscreen_rounded,
              color: Color(0xFF8E7AC9),
            ),
            title: const Text('Full-screen reading'),
            subtitle: const Text('Hide system bars while reading Scripture'),
            value: s.fullScreen,
            onChanged: (v) => notifier.update(s.copyWith(fullScreen: v)),
          ),
          _Section(
            'Quiet Reading',
            icon: Icons.nights_stay_rounded,
            color: const Color(0xFF8E7AC9),
          ),
          SwitchListTile(
            secondary: const _SettingsGlyph(
              icon: Icons.nights_stay_rounded,
              color: Color(0xFF8E7AC9),
            ),
            title: const Text('Quiet Reading'),
            subtitle: const Text('Use a peaceful, minimal reader at night'),
            value: s.quietReading,
            onChanged: (v) => notifier.update(s.copyWith(quietReading: v)),
          ),
          ListTile(
            leading: const _SettingsGlyph(
              icon: Icons.tonality_rounded,
              color: Color(0xFF5A92C8),
            ),
            title: const Text('Reading tone'),
            subtitle: _QuietToneOptions(
              selected: s.quietTone,
              onSelected: (tone) =>
                  notifier.update(s.copyWith(quietTone: tone)),
            ),
          ),
          ListTile(
            leading: const _SettingsGlyph(
              icon: Icons.tune_rounded,
              color: Color(0xFF4D9B91),
            ),
            title: const Text('Show controls'),
            subtitle: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'tap', label: Text('Tap to show')),
                ButtonSegment(value: 'always', label: Text('Always')),
              ],
              selected: {s.quietControls},
              onSelectionChanged: (v) =>
                  notifier.update(s.copyWith(quietControls: v.first)),
            ),
          ),
          SwitchListTile(
            secondary: const _SettingsGlyph(
              icon: Icons.screen_lock_portrait_rounded,
              color: Color(0xFFD9B86C),
            ),
            title: const Text('Keep screen awake'),
            subtitle: const Text('Only while Quiet Reading is open'),
            value: s.keepScreenAwake,
            onChanged: (v) => notifier.update(s.copyWith(keepScreenAwake: v)),
          ),
          SwitchListTile(
            secondary: const _SettingsGlyph(
              icon: Icons.bookmark_added_rounded,
              color: Color(0xFF5A92C8),
            ),
            title: const Text('Remember Last Light'),
            subtitle: const Text('Save where you end a quiet reading session'),
            value: s.rememberLastLight,
            onChanged: (v) => notifier.update(s.copyWith(rememberLastLight: v)),
          ),
          _Section(
            'AI Companion',
            icon: Icons.smart_toy_rounded,
            color: const Color(0xFF4D9B91),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                color: Theme.of(context).colorScheme.surfaceContainerHighest
                    .withValues(alpha: .42),
                border: Border.all(
                  color: Theme.of(context).colorScheme.outlineVariant
                      .withValues(alpha: .48),
                ),
              ),
              child: PopupMenuButton<String>(
                tooltip: 'Choose an AI companion',
                padding: EdgeInsets.zero,
                offset: const Offset(0, 8),
                elevation: 16,
                menuPadding: const EdgeInsets.all(8),
                color: Theme.of(context).colorScheme.surface.withValues(
                  alpha: Theme.of(context).brightness == Brightness.dark
                      ? .97
                      : .94,
                ),
                surfaceTintColor: Colors.transparent,
                shadowColor: Colors.black.withValues(alpha: .20),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                  side: BorderSide(
                    color: Theme.of(context).colorScheme.outlineVariant
                        .withValues(alpha: .55),
                  ),
                ),
                onSelected: (value) {
                  if (value == 'yanna') {
                    unawaited(unlockOrSelectYanna());
                  } else if (value == 'sam-sam') {
                    unawaited(selectSamSam());
                  } else if (value == 'kjoyce') {
                    unawaited(unlockOrSelectKJoyce());
                  }
                },
                itemBuilder: (context) => [
                  _companionMenuItem(
                    value: 'sam-sam',
                    name: 'Sam-Sam',
                    asset: 'assets/images/sam_sam_companion.png',
                    selected: s.aiCompanion == 'sam-sam',
                  ),
                  _companionMenuItem(
                    value: 'yanna',
                    name: s.yannaUnlocked ? 'Yanna' : 'Yanna · Locked',
                    asset: 'assets/images/yanna.png',
                    selected: s.aiCompanion == 'yanna',
                    locked: !s.yannaUnlocked,
                  ),
                  _companionMenuItem(
                    value: 'kjoyce',
                    name: s.kJoyceUnlocked ? 'KJoyce' : 'KJoyce · Locked',
                    asset: 'assets/images/k_joyce.png',
                    selected: s.aiCompanion == 'kjoyce',
                    locked: !s.kJoyceUnlocked,
                  ),
                ],
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  child: Row(
                    children: [
                      _CompanionPortrait(
                        asset: s.aiCompanion == 'yanna'
                            ? 'assets/images/yanna.png'
                            : s.aiCompanion == 'kjoyce'
                            ? 'assets/images/k_joyce.png'
                            : 'assets/images/sam_sam_companion.png',
                        size: 52,
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Choose your companion',
                              style: Theme.of(context).textTheme.labelMedium
                                  ?.copyWith(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                                  ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              _companionDisplayName(s.aiCompanion),
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.unfold_more_rounded,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SwitchListTile(
            secondary: const _SettingsGlyph(
              icon: Icons.smart_toy_rounded,
              color: Color(0xFF4D9B91),
            ),
            title: Text(
              'Show ${_companionDisplayName(s.aiCompanion)} companion',
            ),
            subtitle: const Text('Show the companion when Veralume opens'),
            value: s.samSamEnabled,
            onChanged: (enabled) =>
                notifier.update(s.copyWith(samSamEnabled: enabled)),
          ),
          ListTile(
            leading: const _SettingsGlyph(
              icon: Icons.face_rounded,
              color: Color(0xFFE18A62),
            ),
            title: const Text('Companion size'),
            trailing: TextButton.icon(
              onPressed: editCompanionSize,
              icon: const Icon(Icons.edit_rounded, size: 16),
              label: Text('${(s.samSamScale * 100).round()}%'),
            ),
            subtitle: Slider(
              value: s.samSamScale,
              min: .25,
              max: 1.35,
              label: '${(s.samSamScale * 100).round()}%',
              onChanged: (scale) =>
                  notifier.update(s.copyWith(samSamScale: scale)),
            ),
          ),
          if (DailyVerseWidgetService.instance.isSupported) ...[
            _Section(
              'Daily Verse Widget',
              icon: Icons.widgets_rounded,
              color: const Color(0xFF5A92C8),
            ),
            SwitchListTile(
              secondary: const _SettingsGlyph(
                icon: Icons.menu_book_rounded,
                color: Color(0xFF5A92C8),
              ),
              title: const Text('Enable Daily Devotional widget'),
              subtitle: const Text(
                'Show today’s Daily Light verse on your Android widgets. Works offline.',
              ),
              value: s.dailyVerseWidgetEnabled,
              onChanged: (enabled) async {
                final updated = s.copyWith(dailyVerseWidgetEnabled: enabled);
                await notifier.update(updated);
                try {
                  await DailyVerseWidgetService.instance.sync(
                    repository: ref.read(bibleRepositoryProvider),
                    versionId: s.defaultVersionId,
                    enabled: enabled,
                    force: enabled,
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          enabled
                              ? 'Daily Verse widget is ready. Add it from your phone’s widget picker.'
                              : 'Daily Verse widget paused.',
                        ),
                      ),
                    );
                  }
                } catch (error) {
                  await notifier.update(
                    updated.copyWith(dailyVerseWidgetEnabled: false),
                  );
                  try {
                    await DailyVerseWidgetService.instance.sync(
                      repository: ref.read(bibleRepositoryProvider),
                      versionId: s.defaultVersionId,
                      enabled: false,
                    );
                  } catch (_) {}
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Could not prepare the widget: $error'),
                      ),
                    );
                  }
                }
              },
            ),
            ListTile(
              leading: const _SettingsGlyph(
                icon: Icons.add_to_home_screen_rounded,
                color: Color(0xFF4D9B91),
              ),
              title: const Text('Add widget to a screen'),
              subtitle: const Text(
                'Home screen is supported. Lock screen placement depends on your phone.',
              ),
              trailing: const Icon(Icons.info_outline_rounded),
              onTap: () => showDialog<void>(
                context: context,
                builder: (dialogContext) => AlertDialog(
                  title: const Text('Add the Daily Verse widget'),
                  content: const Text(
                    '1. Turn on Enable Daily Devotional widget.\n\n'
                    '2. Touch and hold an empty area of your Home screen.\n\n'
                    '3. Choose Widgets, find Veralume, then drag Daily Devotional Verse onto the screen.\n\n'
                    'For a lock screen, open your phone’s lock screen customization and add Veralume if your device offers lock screen widgets. This option varies by Android version and phone maker.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: const Text('Got it'),
                    ),
                  ],
                ),
              ),
            ),
          ],
          _Section(
            'Reminders',
            icon: Icons.notifications_active_rounded,
            color: const Color(0xFFE18A62),
          ),
          if (kIsWeb)
            const ListTile(
              leading: _SettingsGlyph(
                icon: Icons.notifications_off_rounded,
                color: Color(0xFFE18A62),
              ),
              title: Text('Phone reminders'),
              subtitle: Text(
                'Scheduled reminders are available in the Android and iOS apps. Browser background reminders are not enabled for this web version.',
              ),
            ),
          if (!kIsWeb)
            SwitchListTile(
              isThreeLine: true,
              secondary: const _SettingsGlyph(
                icon: Icons.notifications_active_rounded,
                color: Color(0xFFE18A62),
              ),
              title: const Text('Bible reading reminders'),
              subtitle: const Text(
                '12 AM, 3 AM, 6 AM, 9 AM, 12 PM, 3 PM, 6 PM and 9 PM. Today’s Word at 8 AM.',
              ),
              value: s.dailyWordReminder,
              onChanged: (enabled) async {
                if (!enabled) {
                  try {
                    await DailyWordNotificationService.instance
                        .cancelDailyWords();
                    await DailyWordNotificationService.instance
                        .cancelBibleReadingReminders();
                    await notifier.update(s.copyWith(dailyWordReminder: false));
                  } catch (error) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Could not turn off reminders: $error'),
                        ),
                      );
                    }
                  }
                  return;
                }
                try {
                  final granted = await DailyWordNotificationService.instance
                      .requestPermission();
                  if (!granted) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: const Text(
                            'Allow Veralume notifications in system settings, then turn this reminder on again.',
                          ),
                          action: SnackBarAction(
                            label: 'Open settings',
                            onPressed: () async {
                              try {
                                await DailyWordNotificationService.instance
                                    .openNotificationSettings();
                              } catch (error) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Could not open notification settings: $error',
                                      ),
                                    ),
                                  );
                                }
                              }
                            },
                          ),
                        ),
                      );
                    }
                    return;
                  }
                  await notifier.update(s.copyWith(dailyWordReminder: true));
                  await DailyWordNotificationService.instance
                      .scheduleDailyWords(
                        repository: ref.read(bibleRepositoryProvider),
                        versionId: s.defaultVersionId,
                      );
                  await DailyWordNotificationService.instance
                      .scheduleBibleReadingReminders();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Bible reminders are set for 12 AM, 3 AM, 6 AM, 9 AM, 12 PM, 3 PM, 6 PM and 9 PM. Today’s Word also arrives at 8 AM.',
                        ),
                      ),
                    );
                  }
                } catch (error) {
                  await notifier.update(s.copyWith(dailyWordReminder: false));
                  try {
                    await DailyWordNotificationService.instance
                        .cancelDailyWords();
                    await DailyWordNotificationService.instance
                        .cancelBibleReadingReminders();
                  } catch (cancelError) {
                    debugPrint(
                      'Could not cancel failed reminders: $cancelError',
                    );
                  }
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Could not enable reminder: $error'),
                      ),
                    );
                  }
                }
              },
            ),
          if (!kIsWeb)
            ListTile(
              leading: const _SettingsGlyph(
                icon: Icons.settings_rounded,
                color: Color(0xFF5A92C8),
              ),
              title: const Text('Notification permissions'),
              subtitle: const Text('Manage Veralume alerts in phone settings'),
              trailing: const Icon(Icons.open_in_new_rounded),
              onTap: () async {
                try {
                  await DailyWordNotificationService.instance
                      .openNotificationSettings();
                } catch (error) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Could not open notification settings: $error',
                        ),
                      ),
                    );
                  }
                }
              },
            ),
          if (!kIsWeb)
            ListTile(
              leading: const _SettingsGlyph(
                icon: Icons.battery_saver_rounded,
                color: Color(0xFF4D9B78),
              ),
              title: const Text('Improve reminder delivery'),
              subtitle: const Text(
                'Allow background activity on phones with strict battery saving',
              ),
              trailing: const Icon(Icons.info_outline_rounded),
              onTap: () => showDialog<void>(
                context: context,
                builder: (dialogContext) => AlertDialog(
                  title: const Text('Allow reminders in the background'),
                  content: const Text(
                    'First allow Veralume notifications in phone settings. '
                    'For more reliable reminders, set Veralume battery use to '
                    'Unrestricted or Allow background activity. On Infinix/XOS, '
                    'also enable Veralume under Auto-start management in Settings '
                    'or Phone Master. Menu names vary by phone. Then reopen '
                    'Veralume so it can refresh your reminders.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: const Text('Got it'),
                    ),
                    FilledButton.tonal(
                      onPressed: () async {
                        Navigator.pop(dialogContext);
                        await DailyWordNotificationService.instance
                            .openNotificationSettings();
                      },
                      child: const Text('Notification settings'),
                    ),
                  ],
                ),
              ),
            ),
          const _Section('Bible'),
          FutureBuilder(
            future: ref.read(bibleRepositoryProvider).versions(),
            builder: (context, snapshot) {
              final versions = snapshot.data ?? const <BibleVersion>[];
              final selectedVersionIndex = versions.indexWhere(
                (version) => version.id == s.defaultVersionId,
              );
              final selectedVersion = selectedVersionIndex < 0
                  ? null
                  : versions[selectedVersionIndex];
              return GlassCard(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
                child: _SettingsDataAction(
                  icon: Icons.translate_rounded,
                  color: Theme.of(context).colorScheme.primary,
                  title: 'Default Bible version',
                  subtitle: snapshot.hasError
                      ? 'Could not load Bible versions'
                      : snapshot.connectionState != ConnectionState.done
                      ? 'Loading available translations…'
                      : selectedVersion == null
                      ? 'Choose the translation you want to read'
                      : '${selectedVersion.name} (${selectedVersion.abbreviation}) · ${selectedVersion.language}',
                  onTap:
                      snapshot.connectionState != ConnectionState.done ||
                          versions.isEmpty
                      ? () {}
                      : () async {
                          final chosen =
                              await showModalBottomSheet<BibleVersion>(
                                context: context,
                                isScrollControlled: true,
                                useSafeArea: true,
                                showDragHandle: true,
                                builder: (_) => _BibleVersionPicker(
                                  versions: versions,
                                  selectedVersionId: s.defaultVersionId,
                                ),
                              );
                          if (chosen != null) {
                            await notifier.setDefaultVersion(chosen.id);
                          }
                        },
                ),
              );
            },
          ),
          const _Section('Data'),
          GlassCard(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
            child: Column(
              children: [
                _SettingsDataAction(
                  icon: Icons.school_rounded,
                  color: AppTheme.gold,
                  title: 'Memory Verses',
                  subtitle: 'Practice and review saved Scripture',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => MemoryVersesScreen(
                        openVerse: (verse) => openReader(
                          context,
                          ref,
                          verse.bookId,
                          verse.chapter,
                          focusVerse: verse.number,
                        ),
                      ),
                    ),
                  ),
                ),
                const Divider(height: 1, indent: 66),
                _SettingsDataAction(
                  icon: Icons.edit_note_rounded,
                  color: Theme.of(context).colorScheme.primary,
                  title: 'My Reflections',
                  subtitle: 'Personal notes attached to Scripture',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const FocusHistoryScreen(prayers: false),
                    ),
                  ),
                ),
                const Divider(height: 1, indent: 66),
                _SettingsDataAction(
                  icon: Icons.favorite_rounded,
                  color: Theme.of(context).colorScheme.secondary,
                  title: 'My Prayers',
                  subtitle: 'Revisit your saved prayers',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const FocusHistoryScreen(prayers: true),
                    ),
                  ),
                ),
                const Divider(height: 1, indent: 66),
                _SettingsDataAction(
                  icon: Icons.auto_stories_rounded,
                  color: Theme.of(context).colorScheme.tertiary,
                  title: 'Prayer Journal',
                  subtitle: 'Write and revisit prayers on this device',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const PrayerJournalScreen(),
                    ),
                  ),
                ),
                const Divider(height: 1, indent: 66),
                _SettingsDataAction(
                  icon: Icons.delete_sweep_rounded,
                  color: Theme.of(context).colorScheme.error,
                  title: 'Clear reading history',
                  subtitle: 'Remove recently opened passages only',
                  onTap: () => showDialog(
                    context: context,
                    builder: (c) => AlertDialog(
                      title: const Text('Clear history?'),
                      content: const Text(
                        'Bookmarks, highlights, and notes will remain.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(c),
                          child: const Text('Cancel'),
                        ),
                        FilledButton(
                          onPressed: () {
                            ref.read(bibleRepositoryProvider).clearHistory();
                            Navigator.pop(c);
                          },
                          child: const Text('Clear'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const _Section('About'),
          GlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Column(
              children: [
                _SettingsAboutItem(
                  icon: Icons.new_releases_rounded,
                  color: AppTheme.gold,
                  title: 'What’s New',
                  subtitle: 'VERALUME 1.5.8 — NEW DAWN',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const WhatsNewScreen()),
                  ),
                ),
                const Divider(height: 1, indent: 66),
                _SettingsAboutItem(
                  icon: Icons.system_update_alt_rounded,
                  color: const Color(0xFF4D9B91),
                  title: 'Updates & downloads',
                  subtitle: 'Check for verified Veralume releases',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const SmartUpdateScreen(),
                    ),
                  ),
                ),
                const Divider(height: 1, indent: 66),
                _SettingsAboutItem(
                  icon: Icons.privacy_tip_rounded,
                  color: Theme.of(context).colorScheme.tertiary,
                  title: 'Privacy Policy',
                  subtitle: 'How Veralume handles information and privacy',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const PrivacyPolicyScreen(),
                    ),
                  ),
                ),
                const Divider(height: 1, indent: 66),
                _SettingsAboutItem(
                  icon: Icons.mail_outline_rounded,
                  color: const Color(0xFF4D9B91),
                  title: 'Email Veralume',
                  subtitle: 'gultia98@gmail.com',
                  onTap: () => openAboutLink('mailto:gultia98@gmail.com'),
                ),
                const Divider(height: 1, indent: 66),
                _SettingsAboutItem(
                  icon: Icons.language_rounded,
                  color: const Color(0xFF5A92C8),
                  title: 'Official website',
                  subtitle: 'veralumeweb.vercel.app',
                  onTap: () => openAboutLink('https://veralumeweb.vercel.app'),
                ),
                const Divider(height: 1, indent: 66),
                _SettingsAboutItem(
                  icon: Icons.groups_rounded,
                  color: const Color(0xFF5867A8),
                  title: 'Facebook page',
                  subtitle: 'facebook.com/veralume.2026',
                  onTap: () =>
                      openAboutLink('https://facebook.com/veralume.2026'),
                ),
                const Divider(height: 1, indent: 66),
                _SettingsAboutItem(
                  icon: Icons.auto_awesome_rounded,
                  color: Theme.of(context).colorScheme.primary,
                  title: 'Veralume',
                  subtitle:
                      'Truth · Light · Scripture\n'
                      'Version 1.5.8 — New Dawn\n'
                      'ArkByte Technologies',
                ),
                const Divider(height: 1, indent: 66),
                _SettingsAboutItem(
                  icon: Icons.diversity_3_rounded,
                  color: Theme.of(context).colorScheme.secondary,
                  title: 'Developers',
                  subtitle:
                      'EARL GULTIA\n'
                      'KRISTELLE JOYCE QUIJANO\n'
                      'MILES GULTIA\n'
                      'ARVEY OCIONES',
                  maxLines: 4,
                ),
                const Divider(height: 1, indent: 66),
                _SettingsAboutItem(
                  icon: Icons.offline_bolt_rounded,
                  color: Theme.of(context).colorScheme.tertiary,
                  title: 'Offline by design',
                  subtitle:
                      'Bible reading, search, and personal data remain on this device.',
                ),
                const Divider(height: 1, indent: 66),
                _SettingsAboutItem(
                  icon: Icons.menu_book_rounded,
                  color: Theme.of(context).colorScheme.primary,
                  title: 'Bundled translations',
                  subtitle:
                      'ASV, KJV, Tagalog Ang Biblia, Open Ang Salita ng Diyos, Open Ang Pulong sa Dios, Balaan nga Bibliya, MBB-CEB, and CebBugna. See README for licensing notes.',
                  maxLines: 4,
                ),
              ],
            ),
          ),
          const _Section('Support Veralume'),
          Card(
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => showDialog<void>(
                context: context,
                builder: (_) => const _DonationQrDialog(),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(
                        width: 100,
                        height: 100,
                        child: Image.asset(
                          'assets/images/donation-qr.png',
                          fit: BoxFit.contain,
                          cacheWidth: 300,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Support Veralume',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          SizedBox(height: 5),
                          Text(
                            'Send any amount via GCash. Tap to enlarge the QR code.',
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SmartUpdateScreen extends StatefulWidget {
  const SmartUpdateScreen({super.key});
  @override
  State<SmartUpdateScreen> createState() => _SmartUpdateScreenState();
}

class _SmartUpdateScreenState extends State<SmartUpdateScreen> {
  SharedPreferences? _prefs;
  SmartUpdateService? _service;
  bool _checking = false, _downloading = false;
  double _progress = 0;
  int _downloadedBytes = 0;
  String? _status;
  UpdateManifest? _available;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) async {
      if (!mounted) return;
      await p.reload();
      if (!mounted) return;
      setState(() {
        _prefs = p;
        _service = SmartUpdateService(p);
      });
      if (_isAndroidPlatform &&
          (p.getBool(SmartUpdateService.notificationKey) ?? true)) {
        const MethodChannel(
          'veralume/smart_updates',
        ).invokeMethod<void>('requestNotificationPermission');
      }
      if (p.getBool(SmartUpdateService.autoKey) ??
          SmartUpdateService.configured) {
        _service?.setAutomaticChecks(true);
      }
      if (_isAndroidPlatform && SmartUpdateService.configured) _check();
    });
  }

  Future<void> _check() async {
    final service = _service;
    final prefs = _prefs;
    if (service == null || prefs == null) return;
    setState(() {
      _checking = true;
      _status = null;
      _available = null;
    });
    try {
      final update = await service.check(
        wifiOnly: prefs.getBool(SmartUpdateService.wifiKey) ?? false,
      );
      if (!mounted) return;
      setState(() {
        _available = update;
        _status = update == null
            ? 'You’re using the latest available version.'
            : null;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _status = e.toString().replaceFirst('Bad state: ', ''));
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _downloadAndInstall() async {
    final service = _service;
    final update = _available;
    if (service == null || update == null) return;
    setState(() {
      _downloading = true;
      _progress = 0;
      _downloadedBytes = 0;
    });
    try {
      final apk = await service.download(
        update,
        wifiOnly: _prefs?.getBool(SmartUpdateService.wifiKey) ?? false,
        onProgress: (p) {
          if (mounted) {
            setState(() {
              _progress = p;
              _downloadedBytes = (p * update.fileSize).round();
            });
          }
        },
      );
      if (mounted && !await service.install(apk)) {
        setState(
          () => _status =
              'Allow Veralume to install apps in Android settings, then return and tap install again.',
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _status = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  @override
  void dispose() {
    _service?.cancelDownload();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prefs = _prefs;
    return Scaffold(
      appBar: AppBar(title: const Text('Updates & downloads')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Veralume Smart Updates',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  !_isAndroidPlatform
                      ? (kIsWeb
                            ? 'Web updates are delivered automatically when you open Veralume online.'
                            : 'iOS app updates continue through the App Store or TestFlight.')
                      : SmartUpdateService.configured
                      ? 'Updates are checked securely when you choose to check.'
                      : 'This build has no signed update manifest configured. The Bible and offline features continue to work.',
                ),
                const SizedBox(height: 10),
                FutureBuilder<int>(
                  future: const MethodChannel('veralume/smart_updates')
                      .invokeMethod<int>('installedVersionCode')
                      .then((value) => value ?? 0),
                  builder: (context, snapshot) => Text(
                    'Installed build: ${snapshot.data ?? '…'}',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed:
                      !_isAndroidPlatform ||
                          !SmartUpdateService.configured ||
                          _checking ||
                          _downloading
                      ? null
                      : _check,
                  icon: _checking
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.refresh_rounded),
                  label: Text(_checking ? 'Checking…' : 'Check now'),
                ),
                if (_status != null) ...[
                  const SizedBox(height: 12),
                  Text(_status!),
                ],
                if (_available case final update?) ...[
                  const SizedBox(height: 16),
                  Text(
                    '${update.title} · ${update.versionName}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  if (update.releaseDate.isNotEmpty) Text(update.releaseDate),
                  const SizedBox(height: 8),
                  Text(update.message),
                  ...update.notes.map(
                    (note) => ListTile(
                      dense: true,
                      leading: const Icon(Icons.check_circle_outline),
                      title: Text(note),
                    ),
                  ),
                  if (update.mandatory || update.minimumVersionCode > 0)
                    FutureBuilder<int>(
                      future: const MethodChannel('veralume/smart_updates')
                          .invokeMethod<int>('installedVersionCode')
                          .then((value) => value ?? 0),
                      builder: (context, snapshot) =>
                          snapshot.hasData &&
                              (update.mandatory ||
                                  snapshot.data! < update.minimumVersionCode)
                          ? Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Text(
                                'This release is required to stay supported. Please update when you can. Your offline Bible remains available.',
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  if (_downloading) ...[
                    LinearProgressIndicator(value: _progress),
                    Text(
                      '${_downloadedBytes ~/ 1024} KB of ${update.fileSize ~/ 1024} KB',
                    ),
                  ],
                  FilledButton.icon(
                    onPressed: _downloading
                        ? () => _service?.cancelDownload()
                        : _downloadAndInstall,
                    icon: Icon(
                      _downloading
                          ? Icons.close_rounded
                          : Icons.download_rounded,
                    ),
                    label: Text(
                      _downloading
                          ? 'Cancel download'
                          : 'Download verified update',
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (prefs == null)
            const Center(child: CircularProgressIndicator())
          else ...[
            SwitchListTile(
              title: const Text('Automatic update checks'),
              subtitle: const Text(
                'Checks are optional and never block app startup.',
              ),
              value:
                  prefs.getBool(SmartUpdateService.autoKey) ??
                  SmartUpdateService.configured,
              onChanged: _isAndroidPlatform && SmartUpdateService.configured
                  ? (v) async {
                      await _service?.setAutomaticChecks(v);
                      if (mounted) setState(() {});
                    }
                  : null,
            ),
            SwitchListTile(
              title: const Text('Wi-Fi only'),
              subtitle: const Text(
                'Off allows update checks and downloads over Wi-Fi or mobile data.',
              ),
              value: prefs.getBool(SmartUpdateService.wifiKey) ?? false,
              onChanged: (v) async {
                await prefs.setBool(SmartUpdateService.wifiKey, v);
                await _service?.setAutomaticChecks(
                  prefs.getBool(SmartUpdateService.autoKey) ??
                      SmartUpdateService.configured,
                );
                if (mounted) setState(() {});
              },
            ),
            ListTile(
              title: const Text('Check frequency'),
              trailing: DropdownButton<int>(
                value:
                    [24, 48, 72, 168].contains(
                      prefs.getInt(SmartUpdateService.frequencyKey) ?? 24,
                    )
                    ? prefs.getInt(SmartUpdateService.frequencyKey) ?? 24
                    : 24,
                items: const [24, 48, 72, 168]
                    .map(
                      (hours) => DropdownMenuItem(
                        value: hours,
                        child: Text(
                          hours == 24
                              ? 'Daily'
                              : hours == 168
                              ? 'Weekly'
                              : 'Every $hours hours',
                        ),
                      ),
                    )
                    .toList(),
                onChanged: _isAndroidPlatform && SmartUpdateService.configured
                    ? (hours) async {
                        if (hours == null) return;
                        await prefs.setInt(
                          SmartUpdateService.frequencyKey,
                          hours,
                        );
                        await _service?.setAutomaticChecks(
                          prefs.getBool(SmartUpdateService.autoKey) ?? true,
                        );
                        if (mounted) setState(() {});
                      }
                    : null,
              ),
            ),
            SwitchListTile(
              title: const Text('Notify when updates are available'),
              value: prefs.getBool(SmartUpdateService.notificationKey) ?? true,
              onChanged: (v) async {
                await prefs.setBool(SmartUpdateService.notificationKey, v);
                if (v && _isAndroidPlatform) {
                  const MethodChannel(
                    'veralume/smart_updates',
                  ).invokeMethod<void>('requestNotificationPermission');
                }
                if (mounted) setState(() {});
              },
            ),
            if (prefs.getString('smart_update_last_check') case final checked?)
              ListTile(
                leading: const Icon(Icons.history_rounded),
                title: const Text('Last checked'),
                subtitle: Text(checked),
              ),
            if (prefs.getInt('smart_update_notified_version')
                case final notified?)
              ListTile(
                title: const Text('Last notified version'),
                subtitle: Text('$notified'),
              ),
            if (prefs.getInt('smart_update_downloaded_version')
                case final downloaded?)
              ListTile(
                title: const Text('Last downloaded version'),
                subtitle: Text('$downloaded'),
              ),
          ],
          const SizedBox(height: 8),
          const Text(
            'An update is downloaded only after you tap the download button. Android verifies the app package and signing certificate before showing its installer.',
            style: TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _SettingsAboutItem extends StatelessWidget {
  const _SettingsAboutItem({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.maxLines = 3,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: onTap != null,
      label: '$title. $subtitle',
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: .13),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Icon(icon, color: color, size: 23),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        maxLines: maxLines,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ),
                ),
                if (onTap != null) ...[
                  const SizedBox(width: 10),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 15,
                    color: color.withValues(alpha: .78),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReadingWidthOptions extends StatelessWidget {
  const _ReadingWidthOptions({
    required this.selected,
    required this.onSelected,
  });

  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    const options = [
      ('compact', 'Compact'),
      ('normal', 'Normal'),
      ('wide', 'Wide'),
    ];
    return Wrap(
      spacing: 6,
      runSpacing: 2,
      children: [
        for (final option in options)
          ChoiceChip(
            label: Text(option.$2),
            selected: selected == option.$1,
            onSelected: (_) => onSelected(option.$1),
            visualDensity: VisualDensity.compact,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            labelPadding: const EdgeInsets.symmetric(horizontal: 3),
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            labelStyle: Theme.of(context).textTheme.labelMedium,
          ),
      ],
    );
  }
}

class _QuietToneOptions extends StatelessWidget {
  const _QuietToneOptions({required this.selected, required this.onSelected});

  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    const options = [
      ('cool', 'Cool Dark'),
      ('warm', 'Warm Dark'),
      ('system', 'System'),
    ];
    return Wrap(
      spacing: 6,
      runSpacing: 2,
      children: [
        for (final option in options)
          ChoiceChip(
            label: Text(option.$2),
            selected: selected == option.$1,
            onSelected: (_) => onSelected(option.$1),
            visualDensity: VisualDensity.compact,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            labelPadding: const EdgeInsets.symmetric(horizontal: 3),
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            labelStyle: Theme.of(context).textTheme.labelMedium,
          ),
      ],
    );
  }
}

PopupMenuItem<String> _companionMenuItem({
  required String value,
  required String name,
  required String asset,
  required bool selected,
  bool locked = false,
}) => PopupMenuItem<String>(
  value: value,
  child: Builder(
    builder: (context) {
      final scheme = Theme.of(context).colorScheme;
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: selected ? scheme.primary.withValues(alpha: .10) : null,
          border: Border.all(
            color: selected
                ? scheme.primary.withValues(alpha: .24)
                : Colors.transparent,
          ),
        ),
        child: Row(
          children: [
            _CompanionPortrait(asset: asset, size: 46),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value == 'sam-sam'
                        ? 'Your Bible companion'
                        : value == 'kjoyce'
                        ? locked
                              ? 'Unlock with a timed Bible challenge'
                              : 'Your Bible companion'
                        : locked
                        ? 'Unlock to choose Yanna'
                        : 'Your AI companion',
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (locked)
              Icon(Icons.lock_rounded, size: 19, color: scheme.onSurfaceVariant)
            else if (selected)
              Icon(Icons.check_circle_rounded, color: AppTheme.gold, size: 20),
          ],
        ),
      );
    },
  ),
);

class _CompanionPortrait extends StatelessWidget {
  const _CompanionPortrait({required this.asset, required this.size});

  final String asset;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.primary.withValues(alpha: .10),
      borderRadius: BorderRadius.circular(size * .32),
      border: Border.all(
        color: Theme.of(context).colorScheme.primary.withValues(alpha: .15),
      ),
    ),
    clipBehavior: Clip.antiAlias,
    child: Padding(
      padding: EdgeInsets.all(size * .04),
      child: Image.asset(asset, fit: BoxFit.contain),
    ),
  );
}

class _SettingsGlyph extends StatelessWidget {
  const _SettingsGlyph({
    required this.icon,
    required this.color,
    this.size = 42,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: color.withValues(alpha: .13),
      borderRadius: BorderRadius.circular(size * .34),
    ),
    child: Icon(icon, color: color, size: size * .52),
  );
}

class _SettingsDataAction extends StatelessWidget {
  const _SettingsDataAction({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: '$title. $subtitle',
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: .13),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Icon(icon, color: color, size: 23),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 15,
                  color: color.withValues(alpha: .78),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DonationQrDialog extends StatelessWidget {
  const _DonationQrDialog();

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return Dialog.fullscreen(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Support Veralume'),
          leading: IconButton(
            tooltip: 'Close',
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close_rounded),
          ),
        ),
        body: Center(
          child: InteractiveViewer(
            minScale: 1,
            maxScale: 4,
            child: Image.asset(
              'assets/images/donation-qr.png',
              width: size.width,
              height: size.height * .82,
              fit: BoxFit.contain,
              cacheWidth: 900,
            ),
          ),
        ),
      ),
    );
  }
}

class _ThemeSelector extends StatelessWidget {
  const _ThemeSelector({required this.selected, required this.onSelected});
  final VeralumeTheme selected;
  final ValueChanged<VeralumeTheme> onSelected;

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.palettes[selected]!;
    return ListTile(
      leading: _SettingsGlyph(
        icon: Icons.palette_rounded,
        color: palette.primary,
      ),
      title: const Text('Color theme'),
      subtitle: Text(selected.label),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final color in [
            palette.primary,
            palette.secondary,
            palette.accent,
          ])
            Container(
              width: 18,
              height: 18,
              margin: const EdgeInsets.only(left: 4),
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          const SizedBox(width: 6),
          const Icon(Icons.expand_more_rounded),
        ],
      ),
      onTap: () => showModalBottomSheet<void>(
        context: context,
        useSafeArea: true,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (sheetContext) => _ThemePickerSheet(
          selected: selected,
          onSelected: (theme) {
            onSelected(theme);
            Navigator.pop(sheetContext);
          },
        ),
      ),
    );
  }
}

class _ThemePickerSheet extends ConsumerStatefulWidget {
  const _ThemePickerSheet({required this.selected, required this.onSelected});

  final VeralumeTheme selected;
  final ValueChanged<VeralumeTheme> onSelected;

  @override
  ConsumerState<_ThemePickerSheet> createState() => _ThemePickerSheetState();
}

class _ThemePickerSheetState extends ConsumerState<_ThemePickerSheet> {
  late Future<Set<String>> _owned;

  @override
  void initState() {
    super.initState();
    _owned = BibleRewardsRepository().ownedRewardIds();
  }

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * .72,
    ),
    child: ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
          child: Text(
            'Choose a color theme',
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        FutureBuilder<Set<String>>(
          future: _owned,
          builder: (context, state) {
            final owned = state.data ?? const <String>{};
            final purchasable = BibleRewardCatalog.themes
                .where((item) => owned.contains(item.id))
                .map((item) => item.theme)
                .toSet();
            final available = VeralumeTheme.values.where(
              (theme) =>
                  !BibleRewardCatalog.themes.any(
                    (item) => item.theme == theme,
                  ) ||
                  purchasable.contains(theme),
            );
            return Column(
              children: [
                for (final theme in available)
                  Builder(
                    builder: (context) {
                      final palette = AppTheme.palettes[theme]!;
                      final active = theme == widget.selected;
                      return Semantics(
                        selected: active,
                        button: true,
                        label: '${theme.label} theme',
                        child: ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          tileColor: active
                              ? palette.primary.withValues(alpha: .10)
                              : null,
                          leading: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (final color in [
                                palette.primary,
                                palette.secondary,
                                palette.accent,
                              ])
                                Container(
                                  width: 20,
                                  height: 20,
                                  margin: const EdgeInsets.only(right: 5),
                                  decoration: BoxDecoration(
                                    color: color,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                            ],
                          ),
                          title: Text(theme.label),
                          subtitle: theme == VeralumeTheme.paperWhite
                              ? const Text('Soft ivory with a fine paper grain')
                              : null,
                          trailing: active
                              ? Icon(
                                  Icons.check_circle_rounded,
                                  color: palette.primary,
                                )
                              : null,
                          onTap: () => widget.onSelected(theme),
                        ),
                      );
                    },
                  ),
              ],
            );
          },
        ),
      ],
    ),
  );
}

class RadiantFooter extends StatelessWidget {
  const RadiantFooter({super.key});
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      container: true,
      label:
          'Veralume. Your Word. Your Light. Everywhere. Version 1.5.8 New Dawn.',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  p.surface.withValues(alpha: .52),
                  p.primary.withValues(alpha: .12),
                  p.footer.withValues(alpha: .34),
                ],
              ),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: Colors.white.withValues(alpha: .32)),
              boxShadow: [
                BoxShadow(
                  color: p.primary.withValues(alpha: .12),
                  blurRadius: 28,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Stack(
              children: [
                Positioned(
                  right: -34,
                  top: -50,
                  child: ExcludeSemantics(
                    child: Container(
                      width: 130,
                      height: 130,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: p.accent.withValues(alpha: .08),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 72,
                  bottom: -70,
                  child: ExcludeSemantics(
                    child: Container(
                      width: 150,
                      height: 110,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: p.primary.withValues(alpha: .18),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final compact =
                          constraints.maxWidth < 560 ||
                          MediaQuery.textScalerOf(context).scale(16) > 21;
                      final brand = _FooterBrand(
                        accent: p.accent,
                        compact: compact,
                      );
                      final details = Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: compact
                            ? WrapAlignment.start
                            : WrapAlignment.end,
                        children: const [
                          _FooterPill(
                            icon: Icons.offline_bolt_rounded,
                            label: 'Offline-first',
                          ),
                          _FooterPill(label: 'Version 1.5.7'),
                        ],
                      );
                      if (compact) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            brand,
                            const SizedBox(height: 18),
                            details,
                          ],
                        );
                      }
                      return Row(
                        children: [
                          Expanded(child: brand),
                          const SizedBox(width: 20),
                          Flexible(child: details),
                        ],
                      );
                    },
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

class _FooterBrand extends StatelessWidget {
  const _FooterBrand({required this.accent, required this.compact});
  final Color accent;
  final bool compact;

  Widget get _logo => Container(
    width: 52,
    height: 52,
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .1),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: Colors.white.withValues(alpha: .12)),
    ),
    child: Icon(Icons.auto_stories_rounded, color: accent, size: 28),
  );

  Widget get _name => Text(
    'VERALUME',
    style: TextStyle(
      color: accent,
      fontSize: 17,
      fontWeight: FontWeight.w900,
      letterSpacing: 2.8,
    ),
  );

  Widget get _tagline => Text(
    'Your Word. Your Light. Everywhere.',
    style: TextStyle(color: Colors.white.withValues(alpha: .88), height: 1.3),
  );

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _logo,
              const SizedBox(width: 14),
              Expanded(child: _name),
            ],
          ),
          const SizedBox(height: 10),
          _tagline,
        ],
      );
    }

    return Row(
      children: [
        _logo,
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [_name, const SizedBox(height: 3), _tagline],
          ),
        ),
      ],
    );
  }
}

class _FooterPill extends StatelessWidget {
  const _FooterPill({required this.label, this.icon});
  final String label;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .09),
      borderRadius: BorderRadius.circular(99),
      border: Border.all(color: Colors.white.withValues(alpha: .1)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, color: Colors.white.withValues(alpha: .75), size: 15),
          const SizedBox(width: 5),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 2,
            softWrap: true,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: .78),
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
}

class _Section extends StatelessWidget {
  const _Section(this.text, {this.icon, this.color});
  final String text;
  final IconData? icon;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final accent = color ?? AppTheme.gold;
    return Padding(
      padding: const EdgeInsets.only(top: 28, bottom: 8),
      child: icon == null
          ? Text(
              text.toUpperCase(),
              style: TextStyle(
                color: accent,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.4,
              ),
            )
          : Row(
              children: [
                _SettingsGlyph(icon: icon!, color: accent, size: 36),
                const SizedBox(width: 11),
                Text(
                  text,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.w800,
                    letterSpacing: .3,
                  ),
                ),
              ],
            ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({
    required this.icon,
    required this.title,
    required this.message,
  });
  final IconData icon;
  final String title, message;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 70),
    child: Column(
      children: [
        Icon(icon, size: 64, color: AppTheme.gold),
        const SizedBox(height: 16),
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(message, textAlign: TextAlign.center),
      ],
    ),
  );
}
