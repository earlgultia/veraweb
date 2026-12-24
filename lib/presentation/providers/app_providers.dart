import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/repositories/bible_repository.dart';
import '../../data/repositories/journey_repository.dart';
import '../../data/repositories/faith_calendar_repository.dart';
import '../../data/repositories/academy_repository.dart';
import '../../data/repositories/sermon_builder_repository.dart';
import '../../core/theme/app_theme.dart';

final bibleRepositoryProvider = Provider((ref) => BibleRepository());
final journeyRepositoryProvider = Provider((ref) => JourneyRepository());
final faithCalendarRepositoryProvider = Provider(
  (ref) => FaithCalendarRepository(),
);
final academyRepositoryProvider = Provider((ref) => AcademyRepository());
final sermonBuilderRepositoryProvider = Provider(
  (ref) => SermonBuilderRepository(),
);

class ReadingSettings {
  const ReadingSettings({
    this.theme = VeralumeTheme.royalPurple,
    this.fontSize = 20,
    this.lineHeight = 1.7,
    this.serif = true,
    this.showVerseNumbers = true,
    this.readingWidth = 'normal',
    this.readingMode = 'scroll',
    this.pageTurnSpeed = 650,
    this.boldVerseNumbers = true,
    this.onboarded = false,
    this.fullScreen = false,
    this.quietReading = false,
    this.quietTone = 'system',
    this.quietControls = 'tap',
    this.keepScreenAwake = false,
    this.rememberLastLight = true,
    this.dailyWordReminder = true,
    this.dailyVerseWidgetEnabled = false,
    this.samSamEnabled = true,
    this.samSamScale = .4,
    this.samSamPositionX = 1,
    this.samSamPositionY = 1,
    this.aiCompanion = 'sam-sam',
    this.yannaUnlocked = false,
    this.defaultVersionId = 1,
    this.openingAnimationEnabled = true,
    this.openingAnimationMode = 'every',
    this.openingAnimationSeen = false,
    this.loaded = false,
  });
  final VeralumeTheme theme;
  final double fontSize, lineHeight;
  final int pageTurnSpeed;
  final bool serif,
      showVerseNumbers,
      boldVerseNumbers,
      onboarded,
      fullScreen,
      quietReading,
      keepScreenAwake,
      rememberLastLight,
      dailyWordReminder,
      dailyVerseWidgetEnabled,
      samSamEnabled,
      loaded;
  final bool openingAnimationEnabled, openingAnimationSeen;
  final String openingAnimationMode;
  final double samSamScale;
  final double samSamPositionX, samSamPositionY;
  final String aiCompanion;
  final bool yannaUnlocked;
  final String readingWidth, readingMode, quietTone, quietControls;
  final int defaultVersionId;
  ReadingSettings copyWith({
    VeralumeTheme? theme,
    double? fontSize,
    double? lineHeight,
    bool? serif,
    bool? showVerseNumbers,
    bool? boldVerseNumbers,
    String? readingWidth,
    String? readingMode,
    int? pageTurnSpeed,
    bool? onboarded,
    bool? fullScreen,
    bool? quietReading,
    String? quietTone,
    String? quietControls,
    bool? keepScreenAwake,
    bool? rememberLastLight,
    bool? dailyWordReminder,
    bool? dailyVerseWidgetEnabled,
    bool? samSamEnabled,
    double? samSamScale,
    double? samSamPositionX,
    double? samSamPositionY,
    String? aiCompanion,
    bool? yannaUnlocked,
    int? defaultVersionId,
    bool? loaded,
    bool? openingAnimationEnabled,
    String? openingAnimationMode,
    bool? openingAnimationSeen,
  }) => ReadingSettings(
    theme: theme ?? this.theme,
    fontSize: fontSize ?? this.fontSize,
    lineHeight: lineHeight ?? this.lineHeight,
    serif: serif ?? this.serif,
    showVerseNumbers: showVerseNumbers ?? this.showVerseNumbers,
    boldVerseNumbers: boldVerseNumbers ?? this.boldVerseNumbers,
    readingWidth: readingWidth ?? this.readingWidth,
    readingMode: readingMode ?? this.readingMode,
    pageTurnSpeed: pageTurnSpeed ?? this.pageTurnSpeed,
    onboarded: onboarded ?? this.onboarded,
    fullScreen: fullScreen ?? this.fullScreen,
    quietReading: quietReading ?? this.quietReading,
    quietTone: quietTone ?? this.quietTone,
    quietControls: quietControls ?? this.quietControls,
    keepScreenAwake: keepScreenAwake ?? this.keepScreenAwake,
    rememberLastLight: rememberLastLight ?? this.rememberLastLight,
    dailyWordReminder: dailyWordReminder ?? this.dailyWordReminder,
    dailyVerseWidgetEnabled:
        dailyVerseWidgetEnabled ?? this.dailyVerseWidgetEnabled,
    samSamEnabled: samSamEnabled ?? this.samSamEnabled,
    samSamScale: samSamScale ?? this.samSamScale,
    samSamPositionX: samSamPositionX ?? this.samSamPositionX,
    samSamPositionY: samSamPositionY ?? this.samSamPositionY,
    aiCompanion: aiCompanion ?? this.aiCompanion,
    yannaUnlocked: yannaUnlocked ?? this.yannaUnlocked,
    defaultVersionId: defaultVersionId ?? this.defaultVersionId,
    loaded: loaded ?? this.loaded,
    openingAnimationEnabled:
        openingAnimationEnabled ?? this.openingAnimationEnabled,
    openingAnimationMode: openingAnimationMode ?? this.openingAnimationMode,
    openingAnimationSeen: openingAnimationSeen ?? this.openingAnimationSeen,
  );
}

class SettingsController extends StateNotifier<ReadingSettings> {
  SettingsController() : super(const ReadingSettings()) {
    _load();
  }
  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    const reminderMigrationKey = 'dailyWordReminderEnabledByDefaultV2';
    final hasAppliedReminderMigration =
        p.getBool(reminderMigrationKey) ?? false;
    final dailyWordReminder = hasAppliedReminderMigration
        ? (p.getBool('dailyWordReminder') ?? true)
        : true;
    if (!hasAppliedReminderMigration) {
      await p.setBool('dailyWordReminder', dailyWordReminder);
      await p.setBool(reminderMigrationKey, true);
    }
    const openingModeMigrationKey = 'openingAnimationEveryLaunchDefaultV2';
    final hasAppliedOpeningModeMigration =
        p.getBool(openingModeMigrationKey) ?? false;
    final savedOpeningMode = p.getString('openingAnimationMode');
    final openingAnimationMode = hasAppliedOpeningModeMigration
        ? (savedOpeningMode ?? 'every')
        : 'every';
    if (!hasAppliedOpeningModeMigration) {
      await p.setString('openingAnimationMode', openingAnimationMode);
      await p.setBool(openingModeMigrationKey, true);
    }
    const readingToneMigrationKey = 'quietReadingSystemToneDefaultV1';
    final savedQuietTone = p.getString('quietTone');
    final hasAppliedReadingToneMigration =
        p.getBool(readingToneMigrationKey) ?? false;
    // Cool Dark was the previous default, so move that default to System once
    // while retaining an existing Warm Dark selection.
    final quietTone = !hasAppliedReadingToneMigration &&
            (savedQuietTone == null || savedQuietTone == 'cool')
        ? 'system'
        : savedQuietTone ?? 'system';
    if (!hasAppliedReadingToneMigration) {
      await p.setString('quietTone', quietTone);
      await p.setBool(readingToneMigrationKey, true);
    }
    final yannaUnlocked = p.getBool('yannaUnlocked') ?? false;
    final storedCompanion = p.getString('aiCompanion');
    state = ReadingSettings(
      theme:
          VeralumeTheme.values[(p.getInt('radiantTheme') ??
                  ((p.getInt('theme') == ThemeMode.dark.index)
                      ? VeralumeTheme.midnight.index
                      : VeralumeTheme.royalPurple.index))
              .clamp(0, VeralumeTheme.values.length - 1)],
      fontSize: p.getDouble('fontSize') ?? 20,
      lineHeight: p.getDouble('lineHeight') ?? 1.7,
      serif: p.getBool('serif') ?? true,
      showVerseNumbers: p.getBool('verseNumbers') ?? true,
      boldVerseNumbers: p.getBool('boldVerseNumbers') ?? true,
      readingWidth: p.getString('readingWidth') ?? 'normal',
      readingMode: p.getString('readingMode') == 'pages' ? 'pages' : 'scroll',
      pageTurnSpeed: (p.getInt('pageTurnSpeed') ?? 650).clamp(250, 1400),
      onboarded: p.getBool('onboarded') ?? false,
      fullScreen: p.getBool('fullScreen') ?? false,
      quietReading: p.getBool('quietReading') ?? false,
      quietTone: quietTone,
      quietControls: p.getString('quietControls') ?? 'tap',
      keepScreenAwake: p.getBool('keepScreenAwake') ?? false,
      rememberLastLight: p.getBool('rememberLastLight') ?? true,
      dailyWordReminder: dailyWordReminder,
      dailyVerseWidgetEnabled: p.getBool('dailyVerseWidgetEnabled') ?? false,
      samSamEnabled: p.getBool('samSamEnabled') ?? true,
      samSamScale: (p.getDouble('samSamScale') ?? .4).clamp(.25, 1.35),
      samSamPositionX: (p.getDouble('samSamPositionX') ?? 1)
          .clamp(0, 1)
          .toDouble(),
      samSamPositionY: (p.getDouble('samSamPositionY') ?? 1)
          .clamp(0, 1)
          .toDouble(),
      aiCompanion: storedCompanion == 'yanna' && yannaUnlocked
          ? 'yanna'
          : 'sam-sam',
      yannaUnlocked: yannaUnlocked,
      defaultVersionId: p.getInt('defaultVersionId') ?? 1,
      openingAnimationEnabled: p.getBool('openingAnimationEnabled') ?? true,
      openingAnimationMode: openingAnimationMode,
      openingAnimationSeen: p.getBool('openingAnimationSeen') ?? false,
      loaded: true,
    );
  }

  Future<void> update(ReadingSettings value) async {
    state = value;
    final p = await SharedPreferences.getInstance();
    await Future.wait([
      p.setInt('radiantTheme', value.theme.index),
      p.setDouble('fontSize', value.fontSize),
      p.setDouble('lineHeight', value.lineHeight),
      p.setBool('serif', value.serif),
      p.setBool('verseNumbers', value.showVerseNumbers),
      p.setBool('boldVerseNumbers', value.boldVerseNumbers),
      p.setString('readingWidth', value.readingWidth),
      p.setString('readingMode', value.readingMode),
      p.setInt('pageTurnSpeed', value.pageTurnSpeed),
      p.setBool('onboarded', value.onboarded),
      p.setBool('fullScreen', value.fullScreen),
      p.setBool('quietReading', value.quietReading),
      p.setString('quietTone', value.quietTone),
      p.setString('quietControls', value.quietControls),
      p.setBool('keepScreenAwake', value.keepScreenAwake),
      p.setBool('rememberLastLight', value.rememberLastLight),
      p.setBool('dailyWordReminder', value.dailyWordReminder),
      p.setBool('dailyVerseWidgetEnabled', value.dailyVerseWidgetEnabled),
      p.setBool('samSamEnabled', value.samSamEnabled),
      p.setDouble('samSamScale', value.samSamScale),
      p.setDouble('samSamPositionX', value.samSamPositionX),
      p.setDouble('samSamPositionY', value.samSamPositionY),
      p.setString('aiCompanion', value.aiCompanion),
      p.setBool('yannaUnlocked', value.yannaUnlocked),
      p.setInt('defaultVersionId', value.defaultVersionId),
      p.setBool('openingAnimationEnabled', value.openingAnimationEnabled),
      p.setString('openingAnimationMode', value.openingAnimationMode),
      p.setBool('openingAnimationSeen', value.openingAnimationSeen),
    ]);
  }

  Future<void> setDefaultVersion(int versionId) =>
      update(state.copyWith(defaultVersionId: versionId));
}

final settingsProvider =
    StateNotifierProvider<SettingsController, ReadingSettings>(
      (ref) => SettingsController(),
    );
