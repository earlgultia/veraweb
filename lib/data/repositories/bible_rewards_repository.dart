import 'package:sqflite/sqflite.dart';

import '../../domain/rewards/reward_models.dart';
import '../database/app_database.dart';

/// Local-only, transaction-backed Bible Coins wallet and rewards catalog.
class BibleRewardsRepository {
  BibleRewardsRepository({Future<Database> Function()? database})
    : _database = database ?? (() => AppDatabase.instance.database);

  final Future<Database> Function() _database;

  static const dailyLoginRewards = <int>[10, 50, 100, 150, 200, 250, 300];

  String _localDayKey([DateTime? value]) {
    final date = value ?? DateTime.now();
    return '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  Future<({int day, int amount, bool claimedToday})>
  dailyLoginRewardState() async {
    final db = await _database();
    final today = _localDayKey();
    final rows = await db.query('reward_login_state', where: 'id=1');
    if (rows.isEmpty)
      return (day: 1, amount: dailyLoginRewards.first, claimedToday: false);
    final row = rows.first;
    final lastClaim = row['last_claim_date'] as String?;
    final savedDay = (row['next_day'] as int? ?? 1).clamp(1, 7);
    if (lastClaim == today) {
      final claimedDay = savedDay == 1 ? 7 : savedDay - 1;
      return (
        day: claimedDay,
        amount: dailyLoginRewards[claimedDay - 1],
        claimedToday: true,
      );
    }
    if (lastClaim != null) {
      final previous = DateTime.tryParse(lastClaim);
      final current = DateTime.tryParse(today);
      if (previous != null &&
          current != null &&
          current.difference(previous).inDays > 1) {
        return (day: 1, amount: dailyLoginRewards.first, claimedToday: false);
      }
    }
    return (
      day: savedDay,
      amount: dailyLoginRewards[savedDay - 1],
      claimedToday: false,
    );
  }

  Future<bool> claimDailyLoginReward() async {
    final db = await _database();
    final today = _localDayKey();
    return db.transaction((txn) async {
      final rows = await txn.query('reward_login_state', where: 'id=1');
      final row = rows.isEmpty ? null : rows.first;
      if (row?['last_claim_date'] == today) return false;
      var day = (row?['next_day'] as int? ?? 1).clamp(1, 7);
      final lastClaim = row?['last_claim_date'] as String?;
      if (lastClaim != null) {
        final previous = DateTime.tryParse(lastClaim);
        final current = DateTime.tryParse(today);
        if (previous != null &&
            current != null &&
            current.difference(previous).inDays > 1)
          day = 1;
      }
      final amount = dailyLoginRewards[day - 1];
      await txn.rawUpdate(
        'UPDATE reward_wallet SET balance=balance+?, lifetime_earned=lifetime_earned+? WHERE id=1',
        [amount, amount],
      );
      final balance =
          (await txn.query('reward_wallet', where: 'id=1')).first['balance']
              as int;
      await txn.insert('reward_transactions', {
        'id': 'login_reward:$today',
        'type': 'dailyReward',
        'amount': amount,
        'description': 'Daily login reward · Day $day',
        'reference_id': 'login_day_$day',
        'created_at': DateTime.now().toIso8601String(),
        'balance_after': balance,
      });
      final nextDay = day == 7 ? 1 : day + 1;
      await txn.insert('reward_login_state', {
        'id': 1,
        'next_day': nextDay,
        'last_claim_date': today,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      return true;
    });
  }

  Future<BibleCoinWallet> wallet() async {
    final db = await _database();
    final row = (await db.query('reward_wallet', where: 'id=1')).first;
    return BibleCoinWallet.fromRow(row);
  }

  Future<List<BibleCoinTransaction>> transactions({int limit = 30}) async {
    final rows = await (await _database()).query(
      'reward_transactions',
      orderBy: 'created_at DESC',
      limit: limit,
    );
    return rows.map(BibleCoinTransaction.fromRow).toList();
  }

  Future<Set<String>> ownedRewardIds() async {
    final rows = await (await _database()).query('reward_owned_items');
    return rows.map((row) => row['reward_id'] as String).toSet();
  }

  Future<BibleGameRewardResult> completeGame(
    BibleGameCompletion completion,
  ) async {
    if (completion.sessionId.trim().isEmpty ||
        completion.totalQuestions <= 0 ||
        completion.correctAnswers < 0 ||
        completion.correctAnswers > completion.totalQuestions ||
        !const {'easy', 'medium', 'hard'}.contains(completion.difficulty)) {
      throw ArgumentError('Invalid or incomplete game results.');
    }
    final db = await _database();
    return db.transaction((txn) async {
      final oldRow = (await txn.query('reward_wallet', where: 'id=1')).first;
      final oldWallet = BibleCoinWallet.fromRow(oldRow);
      final oldLevel = BiblePlayerLevel.fromLifetimeEarnings(
        oldWallet.lifetimeEarned,
      );
      final already = await txn.query(
        'reward_game_sessions',
        where: 'session_id=?',
        whereArgs: [completion.sessionId],
      );
      if (already.isNotEmpty) {
        final receipt = await txn.rawQuery(
          'SELECT COALESCE(SUM(amount), 0) AS amount FROM reward_transactions WHERE reference_id=? AND amount>0',
          [completion.sessionId],
        );
        final paid = receipt.first['amount'] as int? ?? 0;
        return BibleGameRewardResult(
          gameCoins: paid,
          perfectBonus: 0,
          dailyBonus: 0,
          streakBonus: 0,
          achievementBonus: 0,
          unlockedAchievements: const [],
          wallet: oldWallet,
          previousLevel: oldLevel,
          level: oldLevel,
          duplicate: true,
        );
      }
      final now = DateTime.now();
      final today = _dateKey(now);
      await txn.insert('reward_game_sessions', {
        'session_id': completion.sessionId,
        'game_type': completion.gameType.name,
        'difficulty': completion.difficulty,
        'correct_answers': completion.correctAnswers,
        'total_questions': completion.totalQuestions,
        'completed_at': now.toIso8601String(),
        'local_date': today,
      });

      var gameCoins = BibleCoinRewards.forGame(
        completion.gameType,
        completion.difficulty,
      );
      var perfectBonus =
          completion.gameType == BibleGameType.bibleQuiz &&
              completion.correctAnswers == completion.totalQuestions
          ? BibleCoinRewards.perfectQuizBonus
          : 0;
      var dailyBonus = 0;
      var streakBonus = 0;
      var streak = oldWallet.currentStreak;
      var longest = oldWallet.longestStreak;
      var dailyCount = oldWallet.dailyChallenges;
      final previousDay = oldWallet.lastChallengeDate;
      if (previousDay != today &&
          (previousDay == null || today.compareTo(previousDay) > 0)) {
        await txn.insert('reward_daily_challenges', {
          'local_date': today,
          'session_id': completion.sessionId,
        });
        dailyBonus = BibleCoinRewards.dailyChallenge;
        dailyCount++;
        if (previousDay == _dateKey(now.subtract(const Duration(days: 1)))) {
          streak++;
        } else {
          streak = 1;
        }
        longest = streak > longest ? streak : longest;
        if (streak > 0 && streak % 7 == 0) {
          streakBonus = BibleCoinRewards.sevenDayStreak;
        }
        await txn.rawUpdate(
          '''UPDATE reward_wallet SET daily_challenges=?, current_streak=?,
            longest_streak=?, last_challenge_date=? WHERE id=1''',
          [dailyCount, streak, longest, today],
        );
      }

      await txn.rawUpdate(
        '''UPDATE reward_wallet SET balance=balance+?, lifetime_earned=lifetime_earned+?,
          completed_games=completed_games+1, completed_quizzes=completed_quizzes+? WHERE id=1''',
        [
          gameCoins + perfectBonus + dailyBonus + streakBonus,
          gameCoins + perfectBonus + dailyBonus + streakBonus,
          completion.gameType == BibleGameType.bibleQuiz ? 1 : 0,
        ],
      );
      final gained = <(RewardTransactionType, int, String)>[
        (
          RewardTransactionType.gameReward,
          gameCoins,
          '${completion.gameType.name} completed',
        ),
        if (perfectBonus > 0)
          (
            RewardTransactionType.perfectBonus,
            perfectBonus,
            'Perfect quiz bonus',
          ),
        if (dailyBonus > 0)
          (
            RewardTransactionType.dailyReward,
            dailyBonus,
            'Daily game challenge',
          ),
        if (streakBonus > 0)
          (
            RewardTransactionType.streakReward,
            streakBonus,
            'Seven-day game streak',
          ),
      ];
      var balance = BibleCoinWallet.fromRow(
        (await txn.query('reward_wallet', where: 'id=1')).first,
      ).balance;
      for (final item in gained) {
        final after = balance;
        final before = balance - item.$2;
        await txn.insert('reward_transactions', {
          'id': '${completion.sessionId}:${item.$1.name}',
          'type': item.$1.name,
          'amount': item.$2,
          'description': item.$3,
          'reference_id': completion.sessionId,
          'created_at': now.toIso8601String(),
          'balance_after': after,
        });
        balance = before;
      }

      final counts = await txn.rawQuery(
        'SELECT completed_games, completed_quizzes FROM reward_wallet WHERE id=1',
      );
      final completed = counts.first['completed_games'] as int;
      final quizzes = counts.first['completed_quizzes'] as int;
      final unlocked = <String>[];
      var achievementBonus = 0;
      Future<void> unlock(String id, int progress) async {
        final def = BibleAchievementCatalog.achievements.firstWhere(
          (a) => a.id == id,
        );
        final current = await txn.query(
          'reward_achievements',
          where: 'achievement_id=?',
          whereArgs: [id],
        );
        if (current.isNotEmpty && current.first['unlocked_at'] != null) return;
        final when = DateTime.now().toIso8601String();
        await txn.insert('reward_achievements', {
          'achievement_id': id,
          'progress': progress,
          'unlocked_at': when,
          'claimed': 1,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
        achievementBonus += def.reward;
        unlocked.add(id);
      }

      Future<void> progress(String id, int value) async {
        final def = BibleAchievementCatalog.achievements.firstWhere(
          (a) => a.id == id,
        );
        final current = await txn.query(
          'reward_achievements',
          where: 'achievement_id=?',
          whereArgs: [id],
        );
        if (current.isNotEmpty && current.first['unlocked_at'] != null) return;
        final clipped = value.clamp(0, def.target);
        if (clipped >= def.target) {
          await unlock(id, clipped);
          return;
        }
        await txn.insert('reward_achievements', {
          'achievement_id': id,
          'progress': clipped,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }

      await unlock('first_steps', completed);
      await progress('bible_explorer', completed);
      await progress('wisdom_seeker', completed);
      await progress('scripture_master', completed);
      await progress('bible_scholar', completed);
      await progress('quiz_champion', quizzes);
      await progress('daily_challenger', dailyCount);
      await progress('streak_champion', streak);
      if (perfectBonus > 0) await unlock('perfect_score', 1);
      if (achievementBonus > 0) {
        await txn.rawUpdate(
          'UPDATE reward_wallet SET balance=balance+?, lifetime_earned=lifetime_earned+? WHERE id=1',
          [achievementBonus, achievementBonus],
        );
        final after =
            (await txn.rawQuery(
                  'SELECT balance FROM reward_wallet WHERE id=1',
                )).first['balance']
                as int;
        await txn.insert('reward_transactions', {
          'id': '${completion.sessionId}:achievements',
          'type': RewardTransactionType.achievementReward.name,
          'amount': achievementBonus,
          'description': 'Achievement unlocked',
          'reference_id': completion.sessionId,
          'created_at': now.toIso8601String(),
          'balance_after': after,
        });
      }
      final wallet = BibleCoinWallet.fromRow(
        (await txn.query('reward_wallet', where: 'id=1')).first,
      );
      return BibleGameRewardResult(
        gameCoins: gameCoins,
        perfectBonus: perfectBonus,
        dailyBonus: dailyBonus,
        streakBonus: streakBonus,
        achievementBonus: achievementBonus,
        unlockedAchievements: unlocked,
        wallet: wallet,
        previousLevel: oldLevel,
        level: BiblePlayerLevel.fromLifetimeEarnings(wallet.lifetimeEarned),
        duplicate: false,
      );
    });
  }

  Future<RewardPurchaseResult> purchase(String rewardId) async {
    if (!BibleRewardCatalog.containsProduct(rewardId)) {
      throw ArgumentError.value(rewardId, 'rewardId');
    }
    final price = BibleRewardCatalog.productPrice(rewardId);
    final name = BibleRewardCatalog.productName(rewardId);
    final db = await _database();
    return db.transaction((txn) async {
      final owned = await txn.query(
        'reward_owned_items',
        where: 'reward_id=?',
        whereArgs: [rewardId],
      );
      final wallet = BibleCoinWallet.fromRow(
        (await txn.query('reward_wallet', where: 'id=1')).first,
      );
      if (owned.isNotEmpty) {
        return RewardPurchaseResult(wallet: wallet, alreadyOwned: true);
      }
      if (wallet.balance < price) {
        throw const InsufficientBibleCoinsException();
      }
      await txn.rawUpdate(
        'UPDATE reward_wallet SET balance=balance-?, total_spent=total_spent+? WHERE id=1 AND balance>=?',
        [price, price, price],
      );
      await txn.insert('reward_owned_items', {
        'reward_id': rewardId,
        'purchased_at': DateTime.now().toIso8601String(),
      });
      final after =
          (await txn.rawQuery(
                'SELECT balance FROM reward_wallet WHERE id=1',
              )).first['balance']
              as int;
      await txn.insert('reward_transactions', {
        'id': 'purchase:$rewardId',
        'type': RewardTransactionType.purchase.name,
        'amount': -price,
        'description': name,
        'reference_id': rewardId,
        'created_at': DateTime.now().toIso8601String(),
        'balance_after': after,
      });
      return RewardPurchaseResult(
        wallet: BibleCoinWallet.fromRow(
          (await txn.query('reward_wallet', where: 'id=1')).first,
        ),
        alreadyOwned: false,
      );
    });
  }

  Future<void> equipTheme(String rewardId) async {
    if (!BibleRewardCatalog.themes.any((item) => item.id == rewardId)) {
      throw ArgumentError.value(rewardId);
    }
    final db = await _database();
    await db.transaction((txn) async {
      if ((await txn.query(
        'reward_owned_items',
        where: 'reward_id=?',
        whereArgs: [rewardId],
      )).isEmpty) {
        throw const UnownedBibleRewardException();
      }
      await txn.update('reward_owned_items', {'equipped': 0});
      await txn.update(
        'reward_owned_items',
        {'equipped': 1},
        where: 'reward_id=?',
        whereArgs: [rewardId],
      );
    });
  }

  Future<BibleRewardsSnapshot> snapshot() async {
    final db = await _database();
    await _syncFaithfulReader(db);
    final wallet = BibleCoinWallet.fromRow(
      (await db.query('reward_wallet', where: 'id=1')).first,
    );
    final achievementRows = await db.query('reward_achievements');
    final byId = {
      for (final row in achievementRows) row['achievement_id'] as String: row,
    };
    final achievements = BibleAchievementCatalog.achievements.map((definition) {
      final row = byId[definition.id];
      return BibleAchievementProgress(
        definition: definition,
        progress: row?['progress'] as int? ?? 0,
        unlockedAt: row?['unlocked_at'] as String?,
      );
    }).toList();
    final ownedRows = await db.query('reward_owned_items');
    final today = _dateKey(DateTime.now());
    final completed = (await db.query(
      'reward_daily_challenges',
      where: 'local_date=?',
      whereArgs: [today],
    )).isNotEmpty;
    return BibleRewardsSnapshot(
      wallet: wallet,
      level: BiblePlayerLevel.fromLifetimeEarnings(wallet.lifetimeEarned),
      achievements: achievements,
      ownedRewardIds: ownedRows.map((r) => r['reward_id'] as String).toSet(),
      transactions: await transactions(limit: 12),
      todayChallengeCompleted: completed,
      dailyChallengeAvailable: !completed,
    );
  }

  Future<void> _syncFaithfulReader(Database db) async {
    final row = (await db.rawQuery(
      'SELECT COUNT(*) AS days FROM reading_days WHERE verses_read > 0',
    )).first;
    final days = row['days'] as int? ?? 0;
    final definition = BibleAchievementCatalog.achievements.firstWhere(
      (item) => item.id == 'faithful_reader',
    );
    await db.transaction((txn) async {
      final existing = await txn.query(
        'reward_achievements',
        where: 'achievement_id=?',
        whereArgs: [definition.id],
      );
      if (existing.isNotEmpty && existing.first['unlocked_at'] != null) return;
      if (days < definition.target) {
        await txn.insert('reward_achievements', {
          'achievement_id': definition.id,
          'progress': days.clamp(0, definition.target),
        }, conflictAlgorithm: ConflictAlgorithm.replace);
        return;
      }
      final now = DateTime.now().toIso8601String();
      await txn.insert('reward_achievements', {
        'achievement_id': definition.id,
        'progress': definition.target,
        'unlocked_at': now,
        'claimed': 1,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      await txn.rawUpdate(
        'UPDATE reward_wallet SET balance=balance+?, lifetime_earned=lifetime_earned+? WHERE id=1',
        [definition.reward, definition.reward],
      );
      final balance =
          (await txn.rawQuery(
                'SELECT balance FROM reward_wallet WHERE id=1',
              )).first['balance']
              as int;
      await txn.insert('reward_transactions', {
        'id': 'achievement:${definition.id}',
        'type': RewardTransactionType.achievementReward.name,
        'amount': definition.reward,
        'description': definition.title,
        'reference_id': definition.id,
        'created_at': now,
        'balance_after': balance,
      });
    });
  }

  String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}
