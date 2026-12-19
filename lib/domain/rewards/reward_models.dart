import 'package:flutter/material.dart' show Color;

import '../../core/theme/app_theme.dart';

enum BibleGameType {
  bibleQuiz,
  whoAmI,
  bookScramble,
  verseCipher,
  chronicleMaster,
}

enum RewardTransactionType {
  gameReward,
  perfectBonus,
  achievementReward,
  dailyReward,
  streakReward,
  purchase,
  refund,
}

extension RewardTransactionTypeLabel on RewardTransactionType {
  String get label => switch (this) {
    RewardTransactionType.gameReward => 'Game reward',
    RewardTransactionType.perfectBonus => 'Perfect quiz bonus',
    RewardTransactionType.achievementReward => 'Achievement reward',
    RewardTransactionType.dailyReward => 'Daily challenge reward',
    RewardTransactionType.streakReward => 'Game streak reward',
    RewardTransactionType.purchase => 'Reward purchase',
    RewardTransactionType.refund => 'Refund',
  };
}

abstract final class BibleCoinRewards {
  static const quiz = 10;
  static const perfectQuizBonus = 15;
  static const trivia = 10;
  static const hardQuiz = 30;
  static const expertVerseCipher = 35;
  static const expertChronicle = 45;
  static const dailyChallenge = 25;
  static const sevenDayStreak = 100;

  static int forGame(BibleGameType type, String difficulty) => switch (type) {
    BibleGameType.bibleQuiz => difficulty == 'hard' ? hardQuiz : quiz,
    BibleGameType.whoAmI || BibleGameType.bookScramble => trivia,
    BibleGameType.verseCipher => expertVerseCipher,
    BibleGameType.chronicleMaster => expertChronicle,
  };
}

class BibleGameCompletion {
  const BibleGameCompletion({
    required this.sessionId,
    required this.gameType,
    required this.difficulty,
    required this.correctAnswers,
    required this.totalQuestions,
  });

  final String sessionId;
  final BibleGameType gameType;
  final String difficulty;
  final int correctAnswers;
  final int totalQuestions;
}

class BibleCoinWallet {
  const BibleCoinWallet({
    this.balance = 0,
    this.lifetimeEarned = 0,
    this.totalSpent = 0,
    this.completedGames = 0,
    this.completedQuizzes = 0,
    this.dailyChallenges = 0,
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.lastChallengeDate,
  });

  final int balance;
  final int lifetimeEarned;
  final int totalSpent;
  final int completedGames;
  final int completedQuizzes;
  final int dailyChallenges;
  final int currentStreak;
  final int longestStreak;
  final String? lastChallengeDate;

  factory BibleCoinWallet.fromRow(Map<String, Object?> row) => BibleCoinWallet(
    balance: row['balance'] as int? ?? 0,
    lifetimeEarned: row['lifetime_earned'] as int? ?? 0,
    totalSpent: row['total_spent'] as int? ?? 0,
    completedGames: row['completed_games'] as int? ?? 0,
    completedQuizzes: row['completed_quizzes'] as int? ?? 0,
    dailyChallenges: row['daily_challenges'] as int? ?? 0,
    currentStreak: row['current_streak'] as int? ?? 0,
    longestStreak: row['longest_streak'] as int? ?? 0,
    lastChallengeDate: row['last_challenge_date'] as String?,
  );
}

class BibleCoinTransaction {
  const BibleCoinTransaction({
    required this.id,
    required this.type,
    required this.amount,
    required this.description,
    required this.createdAt,
    required this.balanceAfter,
    this.referenceId,
  });

  final String id;
  final RewardTransactionType type;
  final int amount;
  final String description;
  final String? referenceId;
  final String createdAt;
  final int balanceAfter;

  factory BibleCoinTransaction.fromRow(Map<String, Object?> row) =>
      BibleCoinTransaction(
        id: row['id'] as String,
        type: RewardTransactionType.values.firstWhere(
          (type) => type.name == row['type'],
          orElse: () => RewardTransactionType.gameReward,
        ),
        amount: row['amount'] as int,
        description: row['description'] as String,
        referenceId: row['reference_id'] as String?,
        createdAt: row['created_at'] as String,
        balanceAfter: row['balance_after'] as int,
      );
}

class BibleRewardItem {
  const BibleRewardItem({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.theme,
    this.featured = false,
  });

  final String id;
  final String name;
  final String description;
  final int price;
  final VeralumeTheme theme;
  final bool featured;
}

/// Unlocked highlight colors are stored as reward IDs and remain available
/// offline on every device where the local Bible database is kept.
class BibleHighlightReward {
  const BibleHighlightReward({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.hex,
    required this.rarity,
  });

  final String id, name, description, hex, rarity;
  final int price;
}

/// A locally rendered verse wallpaper style. No wallpaper art is downloaded.
class BibleWallpaperStyle {
  const BibleWallpaperStyle({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.colors,
    required this.accent,
    required this.rarity,
  });

  final String id, name, description, rarity;
  final int price;
  final List<Color> colors;
  final Color accent;
}

abstract final class BibleRewardCatalog {
  static const creatorDefault = BibleWallpaperStyle(
    id: 'wallpaper.creator_starter',
    name: 'Veralume Original',
    description: 'The signature Veralume night-sky design',
    price: 0,
    colors: [Color(0xFF121629), Color(0xFF3E345F), Color(0xFF18263D)],
    accent: Color(0xFFE7C774),
    rarity: 'SIGNATURE',
  );

  static const themes = <BibleRewardItem>[
    BibleRewardItem(
      id: 'theme.golden_scripture',
      name: 'Golden Scripture',
      description:
          'Warm parchment, antique gold, and the glow of a well-loved Bible.',
      price: 300,
      theme: VeralumeTheme.goldenScripture,
      featured: true,
    ),
    BibleRewardItem(
      id: 'theme.olive_garden',
      name: 'Olive Garden',
      description: 'Quiet olive greens and stone-inspired reading surfaces.',
      price: 250,
      theme: VeralumeTheme.oliveGarden,
    ),
    BibleRewardItem(
      id: 'theme.ancient_parchment',
      name: 'Ancient Parchment',
      description: 'Soft parchment tones with ink-dark, easy-to-read text.',
      price: 350,
      theme: VeralumeTheme.ancientParchment,
    ),
    BibleRewardItem(
      id: 'theme.emerald_wisdom',
      name: 'Emerald Wisdom',
      description: 'Deep emerald accents balanced with a calm, light canvas.',
      price: 400,
      theme: VeralumeTheme.emeraldWisdom,
    ),
  ];

  static const highlightColors = <BibleHighlightReward>[
    BibleHighlightReward(
      id: 'highlight.aurora_opal',
      name: 'Aurora Opal',
      description: 'Glowing sea-glass teal',
      price: 260,
      hex: '57D6C5',
      rarity: 'RARE',
    ),
    BibleHighlightReward(
      id: 'highlight.celestial_blue',
      name: 'Celestial Blue',
      description: 'A vivid midnight-sky blue',
      price: 280,
      hex: '6B9DFF',
      rarity: 'RARE',
    ),
    BibleHighlightReward(
      id: 'highlight.amethyst_flame',
      name: 'Amethyst Flame',
      description: 'Bright violet with a soft glow',
      price: 320,
      hex: 'B67CFF',
      rarity: 'EPIC',
    ),
    BibleHighlightReward(
      id: 'highlight.rose_nebula',
      name: 'Rose Nebula',
      description: 'A luminous rose-pink accent',
      price: 300,
      hex: 'F078A9',
      rarity: 'RARE',
    ),
    BibleHighlightReward(
      id: 'highlight.solar_flare',
      name: 'Solar Flare',
      description: 'Warm coral touched by sunlight',
      price: 340,
      hex: 'FF9564',
      rarity: 'EPIC',
    ),
    BibleHighlightReward(
      id: 'highlight.dragon_glass',
      name: 'Dragon Glass',
      description: 'Deep jade with a cool edge',
      price: 360,
      hex: '3DC9A4',
      rarity: 'EPIC',
    ),
    BibleHighlightReward(
      id: 'highlight.starlight_silver',
      name: 'Starlight Silver',
      description: 'A moonlit silver-blue shimmer',
      price: 380,
      hex: 'AABADB',
      rarity: 'EPIC',
    ),
    BibleHighlightReward(
      id: 'highlight.lunar_gold',
      name: 'Lunar Gold',
      description: 'Antique gold for treasured verses',
      price: 400,
      hex: 'D6B84F',
      rarity: 'LEGENDARY',
    ),
    BibleHighlightReward(
      id: 'highlight.cosmic_orchid',
      name: 'Cosmic Orchid',
      description: 'An electric orchid-purple hue',
      price: 420,
      hex: 'D96DDB',
      rarity: 'LEGENDARY',
    ),
    BibleHighlightReward(
      id: 'highlight.sapphire_crown',
      name: 'Sapphire Crown',
      description: 'A rich royal sapphire blue',
      price: 450,
      hex: '3977D5',
      rarity: 'LEGENDARY',
    ),
  ];

  static const wallpapers = <BibleWallpaperStyle>[
    BibleWallpaperStyle(
      id: 'wallpaper.celestial_dawn',
      name: 'Celestial Dawn',
      description: 'A sunrise over a quiet, starry sky',
      price: 180,
      colors: [Color(0xFF101A3C), Color(0xFF704FA1), Color(0xFFE69A74)],
      accent: Color(0xFFFFD58C),
      rarity: 'RARE',
    ),
    BibleWallpaperStyle(
      id: 'wallpaper.royal_scroll',
      name: 'Royal Scroll',
      description: 'Royal purple, gold foil, and Scripture',
      price: 220,
      colors: [Color(0xFF170F31), Color(0xFF492C75), Color(0xFF201535)],
      accent: Color(0xFFE9C56D),
      rarity: 'EPIC',
    ),
    BibleWallpaperStyle(
      id: 'wallpaper.ancient_gold',
      name: 'Ancient Gold',
      description: 'A warm parchment glow with antique gold',
      price: 220,
      colors: [Color(0xFF2B211A), Color(0xFF795936), Color(0xFF33241B)],
      accent: Color(0xFFFFD987),
      rarity: 'EPIC',
    ),
    BibleWallpaperStyle(
      id: 'wallpaper.aurora_psalm',
      name: 'Aurora Psalm',
      description: 'Northern lights above a deep navy horizon',
      price: 250,
      colors: [Color(0xFF061D2D), Color(0xFF0D6A69), Color(0xFF171A44)],
      accent: Color(0xFF8BF1D7),
      rarity: 'EPIC',
    ),
    BibleWallpaperStyle(
      id: 'wallpaper.olive_garden',
      name: 'Olive Garden',
      description: 'Peaceful forest green and soft ivory',
      price: 200,
      colors: [Color(0xFF11251E), Color(0xFF476849), Color(0xFF182E28)],
      accent: Color(0xFFE1D5A5),
      rarity: 'RARE',
    ),
    BibleWallpaperStyle(
      id: 'wallpaper.crimson_promise',
      name: 'Crimson Promise',
      description: 'A bold crimson sky trimmed in rose-gold',
      price: 280,
      colors: [Color(0xFF2B1222), Color(0xFF8A3049), Color(0xFF30172B)],
      accent: Color(0xFFFFC0A1),
      rarity: 'LEGENDARY',
    ),
  ];

  static bool containsProduct(String id) =>
      themes.any((item) => item.id == id) ||
      highlightColors.any((item) => item.id == id) ||
      wallpapers.any((item) => item.id == id);

  static String productName(String id) =>
      themes.where((item) => item.id == id).firstOrNull?.name ??
      highlightColors.where((item) => item.id == id).firstOrNull?.name ??
      wallpapers.where((item) => item.id == id).firstOrNull?.name ??
      id;

  static int productPrice(String id) =>
      themes.where((item) => item.id == id).firstOrNull?.price ??
      highlightColors.where((item) => item.id == id).firstOrNull?.price ??
      wallpapers.where((item) => item.id == id).firstOrNull?.price ??
      0;
}

class BibleAchievementDefinition {
  const BibleAchievementDefinition({
    required this.id,
    required this.title,
    required this.description,
    required this.target,
    required this.reward,
  });

  final String id;
  final String title;
  final String description;
  final int target;
  final int reward;
}

abstract final class BibleAchievementCatalog {
  static const achievements = <BibleAchievementDefinition>[
    BibleAchievementDefinition(
      id: 'first_steps',
      title: 'First Steps',
      description: 'Complete your first Bible Game.',
      target: 1,
      reward: 20,
    ),
    BibleAchievementDefinition(
      id: 'perfect_score',
      title: 'Perfect Score',
      description: 'Complete a Bible Quiz with every answer correct.',
      target: 1,
      reward: 30,
    ),
    BibleAchievementDefinition(
      id: 'bible_explorer',
      title: 'Bible Explorer',
      description: 'Complete 10 Bible Games.',
      target: 10,
      reward: 50,
    ),
    BibleAchievementDefinition(
      id: 'wisdom_seeker',
      title: 'Wisdom Seeker',
      description: 'Complete 25 Bible Games.',
      target: 25,
      reward: 100,
    ),
    BibleAchievementDefinition(
      id: 'scripture_master',
      title: 'Scripture Master',
      description: 'Complete 50 Bible Games.',
      target: 50,
      reward: 200,
    ),
    BibleAchievementDefinition(
      id: 'bible_scholar',
      title: 'Bible Scholar',
      description: 'Complete 100 Bible Games.',
      target: 100,
      reward: 300,
    ),
    BibleAchievementDefinition(
      id: 'quiz_champion',
      title: 'Quiz Champion',
      description: 'Complete 10 Bible Quizzes.',
      target: 10,
      reward: 75,
    ),
    BibleAchievementDefinition(
      id: 'daily_challenger',
      title: 'Daily Challenger',
      description: 'Complete a daily challenge on 7 different days.',
      target: 7,
      reward: 100,
    ),
    BibleAchievementDefinition(
      id: 'streak_champion',
      title: 'Streak Champion',
      description: 'Complete daily challenges 7 days in a row.',
      target: 7,
      reward: 100,
    ),
    BibleAchievementDefinition(
      id: 'faithful_reader',
      title: 'Faithful Reader',
      description: 'Read Scripture on 7 different days.',
      target: 7,
      reward: 50,
    ),
  ];
}

class BibleAchievementProgress {
  const BibleAchievementProgress({
    required this.definition,
    this.progress = 0,
    this.unlockedAt,
  });

  final BibleAchievementDefinition definition;
  final int progress;
  final String? unlockedAt;

  bool get isUnlocked => unlockedAt != null;
}

class BiblePlayerLevel {
  const BiblePlayerLevel({
    required this.level,
    required this.title,
    required this.threshold,
    required this.nextThreshold,
    required this.progress,
  });

  final int level;
  final String title;
  final int threshold;
  final int? nextThreshold;
  final double progress;

  static const levels = <(int, String)>[
    (0, 'Bible Beginner'),
    (100, 'Scripture Learner'),
    (300, 'Word Explorer'),
    (600, 'Wisdom Seeker'),
    (1000, 'Bible Enthusiast'),
    (2000, 'Scripture Master'),
    (5000, 'Bible Scholar'),
  ];

  factory BiblePlayerLevel.fromLifetimeEarnings(int earnings) {
    var index = 0;
    for (var i = 1; i < levels.length; i++) {
      if (earnings >= levels[i].$1) index = i;
    }
    final threshold = levels[index].$1;
    final next = index + 1 < levels.length ? levels[index + 1].$1 : null;
    final progress = next == null
        ? 1.0
        : ((earnings - threshold) / (next - threshold)).clamp(0.0, 1.0);
    return BiblePlayerLevel(
      level: index + 1,
      title: levels[index].$2,
      threshold: threshold,
      nextThreshold: next,
      progress: progress,
    );
  }
}

class BibleGameRewardResult {
  const BibleGameRewardResult({
    required this.gameCoins,
    required this.perfectBonus,
    required this.dailyBonus,
    required this.streakBonus,
    required this.achievementBonus,
    required this.unlockedAchievements,
    required this.wallet,
    required this.previousLevel,
    required this.level,
    required this.duplicate,
  });

  final int gameCoins;
  final int perfectBonus;
  final int dailyBonus;
  final int streakBonus;
  final int achievementBonus;
  final List<String> unlockedAchievements;
  final BibleCoinWallet wallet;
  final BiblePlayerLevel previousLevel;
  final BiblePlayerLevel level;
  final bool duplicate;

  int get totalCoins =>
      gameCoins + perfectBonus + dailyBonus + streakBonus + achievementBonus;
}

class BibleRewardsSnapshot {
  const BibleRewardsSnapshot({
    required this.wallet,
    required this.level,
    required this.achievements,
    required this.ownedRewardIds,
    required this.transactions,
    required this.todayChallengeCompleted,
    required this.dailyChallengeAvailable,
  });

  final BibleCoinWallet wallet;
  final BiblePlayerLevel level;
  final List<BibleAchievementProgress> achievements;
  final Set<String> ownedRewardIds;
  final List<BibleCoinTransaction> transactions;
  final bool todayChallengeCompleted;
  final bool dailyChallengeAvailable;
}

class RewardPurchaseResult {
  const RewardPurchaseResult({
    required this.wallet,
    required this.alreadyOwned,
  });

  final BibleCoinWallet wallet;
  final bool alreadyOwned;
}

class InsufficientBibleCoinsException implements Exception {
  const InsufficientBibleCoinsException();
  @override
  String toString() => 'Not enough Bible Coins. Play Bible Games to earn more!';
}

class UnownedBibleRewardException implements Exception {
  const UnownedBibleRewardException();
  @override
  String toString() => 'Unlock this reward before equipping it.';
}
