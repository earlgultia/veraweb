import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../data/repositories/bible_rewards_repository.dart';
import '../../domain/rewards/reward_models.dart';
import '../providers/app_providers.dart';
import 'verse_wallpaper_screen.dart';

class RewardsScreen extends ConsumerStatefulWidget {
  const RewardsScreen({super.key, this.embedded = false});
  final bool embedded;
  @override
  ConsumerState<RewardsScreen> createState() => _RewardsScreenState();
}

class _RewardsScreenState extends ConsumerState<RewardsScreen> {
  final _rewards = BibleRewardsRepository();
  Future<BibleRewardsSnapshot>? _loading;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() => _loading = _rewards.snapshot();

  Future<bool> _unlockProduct({
    required String id,
    required String name,
    required String description,
    required int price,
    required BibleRewardsSnapshot snapshot,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    if (snapshot.ownedRewardIds.contains(id)) return true;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Unlock $name?'),
        content: Text('$description\n\nCost: $price BC'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Unlock'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return false;
    try {
      await _rewards.purchase(id);
      if (!mounted) return false;
      messenger.showSnackBar(SnackBar(content: Text('$name unlocked.')));
      return true;
    } on InsufficientBibleCoinsException catch (error) {
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text(error.toString())));
      }
      return false;
    } catch (_) {
      if (mounted) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'The purchase could not be completed. Your balance was not charged.',
            ),
          ),
        );
      }
      return false;
    } finally {
      if (mounted) setState(_refresh);
    }
  }

  Future<void> _purchaseTheme(
    BibleRewardItem item,
    BibleRewardsSnapshot snapshot,
  ) async {
    if (snapshot.ownedRewardIds.contains(item.id)) {
      await _equip(item);
      return;
    }
    final unlocked = await _unlockProduct(
      id: item.id,
      name: item.name,
      description: item.description,
      price: item.price,
      snapshot: snapshot,
    );
    if (unlocked && mounted) await _equip(item);
  }

  Future<void> _purchaseHighlight(
    BibleHighlightReward item,
    BibleRewardsSnapshot snapshot,
  ) async {
    final wasOwned = snapshot.ownedRewardIds.contains(item.id);
    final unlocked = await _unlockProduct(
      id: item.id,
      name: item.name,
      description: item.description,
      price: item.price,
      snapshot: snapshot,
    );
    if (wasOwned && unlocked && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${item.name} is ready in the verse highlight palette.',
          ),
        ),
      );
    }
  }

  Future<void> _openWallpaper(BibleWallpaperStyle style) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VerseWallpaperScreen(style: style),
      ),
    );
    if (mounted) setState(_refresh);
  }

  Future<void> _purchaseWallpaper(
    BibleWallpaperStyle item,
    BibleRewardsSnapshot snapshot,
  ) async {
    final unlocked = await _unlockProduct(
      id: item.id,
      name: item.name,
      description: item.description,
      price: item.price,
      snapshot: snapshot,
    );
    if (unlocked && mounted) await _openWallpaper(item);
  }

  Future<void> _equip(BibleRewardItem item) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _rewards.equipTheme(item.id);
      final settings = ref.read(settingsProvider);
      await ref
          .read(settingsProvider.notifier)
          .update(settings.copyWith(theme: item.theme));
      if (mounted) setState(_refresh);
    } catch (_) {
      if (mounted) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Unlock this theme before applying it.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final content = FutureBuilder<BibleRewardsSnapshot>(
      future: _loading,
      builder: (context, state) {
        if (state.hasError) {
          return const Center(
            child: Text('Rewards are temporarily unavailable.'),
          );
        }
        if (!state.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final snapshot = state.data!;
        final wallet = snapshot.wallet;
        return RefreshIndicator(
          onRefresh: () async => setState(_refresh),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            children: [
              const _StoreHero(),
              const SizedBox(height: 14),
              _WalletCard(snapshot: snapshot),
              const SizedBox(height: 14),
              _RewardPanel(
                child: Row(
                  children: [
                    const Icon(
                      Icons.today_rounded,
                      color: AppTheme.gold,
                      size: 28,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            snapshot.todayChallengeCompleted
                                ? 'Today’s game challenge complete'
                                : 'Daily game challenge',
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            snapshot.todayChallengeCompleted
                                ? 'Come back tomorrow for another challenge.'
                                : 'Finish any Bible Game today to earn 25 bonus BC.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Text(
                      snapshot.todayChallengeCompleted ? '✓' : '+25',
                      style: const TextStyle(
                        color: AppTheme.gold,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              _SectionTitle(
                title: 'Theme shop',
                subtitle: 'Permanent unlocks · Scripture stays free',
              ),
              const SizedBox(height: 10),
              for (final item in BibleRewardCatalog.themes)
                _RewardThemeCard(
                  item: item,
                  owned: snapshot.ownedRewardIds.contains(item.id),
                  active: ref.watch(settingsProvider).theme == item.theme,
                  enoughCoins: wallet.balance >= item.price,
                  onTap: () => _purchaseTheme(item, snapshot),
                ),
              const SizedBox(height: 20),
              _SectionTitle(
                title: 'Highlight vault',
                subtitle:
                    '10 rare colors · unlocked shades appear in verse actions',
              ),
              const SizedBox(height: 10),
              for (final item in BibleRewardCatalog.highlightColors)
                _HighlightStoreCard(
                  item: item,
                  owned: snapshot.ownedRewardIds.contains(item.id),
                  enoughCoins: wallet.balance >= item.price,
                  onTap: () => _purchaseHighlight(item, snapshot),
                ),
              const SizedBox(height: 20),
              _SectionTitle(
                title: 'Verse wallpaper studio',
                subtitle:
                    'Unlock a style, choose Scripture, and export a phone-ready image',
              ),
              const SizedBox(height: 10),
              _WallpaperStudioCard(
                onTap: () => _openWallpaper(BibleRewardCatalog.creatorDefault),
              ),
              const SizedBox(height: 9),
              for (final item in BibleRewardCatalog.wallpapers)
                _WallpaperStoreCard(
                  item: item,
                  owned: snapshot.ownedRewardIds.contains(item.id),
                  enoughCoins: wallet.balance >= item.price,
                  onTap: () => _purchaseWallpaper(item, snapshot),
                ),
              const SizedBox(height: 18),
              _SectionTitle(
                title: 'Achievements',
                subtitle: 'Earned through completed games and reading',
              ),
              const SizedBox(height: 8),
              for (final achievement in snapshot.achievements)
                _AchievementTile(progress: achievement),
              const SizedBox(height: 18),
              _SectionTitle(
                title: 'Recent transactions',
                subtitle: 'Saved only on this device',
              ),
              const SizedBox(height: 8),
              if (snapshot.transactions.isEmpty)
                const _RewardPanel(
                  child: Text(
                    'Complete a Bible Game to earn your first Bible Coins.',
                  ),
                )
              else
                for (final transaction in snapshot.transactions.take(12))
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                    leading: CircleAvatar(
                      backgroundColor: AppTheme.gold.withValues(alpha: .15),
                      child: Icon(
                        transaction.amount < 0
                            ? Icons.shopping_bag_outlined
                            : Icons.stars_rounded,
                        color: AppTheme.gold,
                      ),
                    ),
                    title: Text(transaction.description),
                    subtitle: Text(transaction.type.label),
                    trailing: Text(
                      '${transaction.amount > 0 ? '+' : ''}${transaction.amount} BC',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: transaction.amount < 0
                            ? Theme.of(context).colorScheme.error
                            : AppTheme.gold,
                      ),
                    ),
                  ),
            ],
          ),
        );
      },
    );
    if (widget.embedded) return content;
    return Scaffold(
      appBar: AppBar(title: const Text('Veralume Store')),
      body: content,
    );
  }
}

class _StoreHero extends StatelessWidget {
  const _StoreHero();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(26),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF11172E), Color(0xFF302653), Color(0xFF15505A)],
      ),
      border: Border.all(color: AppTheme.gold.withValues(alpha: .55)),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF65D7C1).withValues(alpha: .13),
          blurRadius: 18,
          offset: const Offset(0, 7),
        ),
      ],
    ),
    child: Row(
      children: [
        Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .09),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppTheme.gold.withValues(alpha: .5)),
          ),
          child: const Icon(
            Icons.auto_awesome_rounded,
            color: Color(0xFFFFD875),
            size: 29,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'THE VERALUME VAULT',
                style: TextStyle(
                  color: Color(0xFFFFD875),
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.3,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Find your next rare unlock',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 3),
              const Text(
                'Earn Bible Coins by playing. Your collection stays on this device.',
                style: TextStyle(
                  color: Color(0xFFD7D6E4),
                  fontSize: 12,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _HighlightStoreCard extends StatelessWidget {
  const _HighlightStoreCard({
    required this.item,
    required this.owned,
    required this.enoughCoins,
    required this.onTap,
  });
  final BibleHighlightReward item;
  final bool owned, enoughCoins;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = Color(int.parse('FF${item.hex}', radix: 16));
    const highlightIcons = <IconData>[
      Icons.waves_rounded,
      Icons.nights_stay_rounded,
      Icons.local_fire_department_rounded,
      Icons.favorite_rounded,
      Icons.wb_sunny_rounded,
      Icons.eco_rounded,
      Icons.brightness_3_rounded,
      Icons.light_mode_rounded,
      Icons.spa_rounded,
      Icons.diamond_rounded,
    ];
    final iconIndex = BibleRewardCatalog.highlightColors.indexOf(item);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: _RewardPanel(
        onTap: onTap,
        child: Row(
          children: [
            Container(
              width: 48,
              height: 54,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [color, color.withValues(alpha: .68)],
                ),
                boxShadow: [
                  BoxShadow(color: color.withValues(alpha: .22), blurRadius: 12),
                ],
              ),
              child: Icon(
                highlightIcons[iconIndex < 0 ? 0 : iconIndex % highlightIcons.length],
                color: Colors.white,
                size: 23,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.name,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w900),
                        ),
                      ),
                      _RarityBadge(label: item.rarity, color: color),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    item.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _ProductPrice(
              owned: owned,
              enoughCoins: enoughCoins,
              price: item.price,
            ),
          ],
        ),
      ),
    );
  }
}

class _WallpaperStudioCard extends StatelessWidget {
  const _WallpaperStudioCard({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: Material(
      color: const Color(0xFF14192C),
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: const Color(0xFFAB8DFF).withValues(alpha: .48),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 62,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(13),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF111629),
                      Color(0xFF554477),
                      Color(0xFF1C3040),
                    ],
                  ),
                  border: Border.all(
                    color: AppTheme.gold.withValues(alpha: .8),
                  ),
                ),
                child: const Icon(
                  Icons.format_quote_rounded,
                  color: Color(0xFFFFD875),
                  size: 26,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'CREATE A VERSE WALLPAPER',
                      style: TextStyle(
                        color: Color(0xFFC6A7FF),
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        letterSpacing: .8,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Your Scripture. Your screen.',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'Pick a saved verse or discover a surprise one.',
                      style: TextStyle(color: Color(0xFFD7D6E4), fontSize: 11),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_rounded, color: Color(0xFFFFD875)),
            ],
          ),
        ),
      ),
    ),
  );
}

class _WallpaperStoreCard extends StatelessWidget {
  const _WallpaperStoreCard({
    required this.item,
    required this.owned,
    required this.enoughCoins,
    required this.onTap,
  });
  final BibleWallpaperStyle item;
  final bool owned, enoughCoins;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: _RewardPanel(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 60,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(13),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: item.colors,
              ),
              border: Border.all(color: item.accent.withValues(alpha: .78)),
            ),
            child: Icon(
              Icons.auto_stories_rounded,
              size: 20,
              color: item.accent,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.name,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    _RarityBadge(label: item.rarity, color: item.accent),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  item.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _ProductPrice(
            owned: owned,
            enoughCoins: enoughCoins,
            price: item.price,
          ),
        ],
      ),
    ),
  );
}

class _RarityBadge extends StatelessWidget {
  const _RarityBadge({required this.label, required this.color});
  final String label;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .13),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: color.withValues(alpha: .35)),
    ),
    child: Text(
      label,
      style: TextStyle(
        color: color,
        fontSize: 8,
        fontWeight: FontWeight.w900,
        letterSpacing: .5,
      ),
    ),
  );
}

class _ProductPrice extends StatelessWidget {
  const _ProductPrice({
    required this.owned,
    required this.enoughCoins,
    required this.price,
  });
  final bool owned, enoughCoins;
  final int price;
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(
        owned ? Icons.check_circle_rounded : Icons.local_play_rounded,
        color: owned
            ? Colors.green
            : enoughCoins
            ? AppTheme.gold
            : Theme.of(context).colorScheme.onSurfaceVariant,
        size: 19,
      ),
      const SizedBox(height: 3),
      Text(
        owned ? 'OWNED' : '$price BC',
        style: TextStyle(
          color: owned ? Colors.green : AppTheme.gold,
          fontSize: 9,
          fontWeight: FontWeight.w900,
        ),
      ),
    ],
  );
}

class _WalletCard extends StatelessWidget {
  const _WalletCard({required this.snapshot});
  final BibleRewardsSnapshot snapshot;
  @override
  Widget build(BuildContext context) {
    final wallet = snapshot.wallet;
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF14243A), Color(0xFF263B54), Color(0xFF594922)],
        ),
        border: Border.all(color: AppTheme.gold.withValues(alpha: .5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .12),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'YOUR BIBLE COINS',
            style: TextStyle(
              color: Color(0xFFE2C77E),
              letterSpacing: 1.4,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Icon(
                Icons.monetization_on_rounded,
                color: Color(0xFFE8C763),
                size: 37,
              ),
              const SizedBox(width: 9),
              Text(
                '${wallet.balance} BC',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'LEVEL ${snapshot.level.level} · ${snapshot.level.title}',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 7),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: LinearProgressIndicator(
              value: snapshot.level.progress,
              minHeight: 7,
              color: const Color(0xFFE8C763),
              backgroundColor: Colors.white24,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _WalletStat(
                  label: 'LIFETIME EARNED',
                  value: '${wallet.lifetimeEarned} BC',
                ),
              ),
              Expanded(
                child: _WalletStat(
                  label: 'TOTAL SPENT',
                  value: '${wallet.totalSpent} BC',
                ),
              ),
              Expanded(
                child: _WalletStat(
                  label: 'GAME STREAK',
                  value: '${wallet.currentStreak} days',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WalletStat extends StatelessWidget {
  const _WalletStat({required this.label, required this.value});
  final String label, value;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(
          color: Color(0xFFD8DDE4),
          fontSize: 9,
          letterSpacing: .6,
        ),
      ),
      const SizedBox(height: 3),
      Text(
        value,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.w800,
        ),
      ),
    ],
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.subtitle});
  final String title, subtitle;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: Theme.of(
          context,
        ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
      ),
      Text(
        subtitle,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    ],
  );
}

class _RewardThemeCard extends StatelessWidget {
  const _RewardThemeCard({
    required this.item,
    required this.owned,
    required this.active,
    required this.enoughCoins,
    required this.onTap,
  });
  final BibleRewardItem item;
  final bool owned, active, enoughCoins;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.palettes[item.theme]!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: _RewardPanel(
        onTap: onTap,
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: palette.primary,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                owned ? Icons.check_rounded : Icons.palette_rounded,
                color: palette.accent,
                size: 26,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    item.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              active
                  ? 'Applied'
                  : owned
                  ? 'Apply'
                  : enoughCoins
                  ? '${item.price} BC'
                  : 'Locked',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: active || owned ? palette.primary : AppTheme.gold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Opaque, inexpensive panels avoid per-card blur passes on the rewards screen.
class _RewardPanel extends StatelessWidget {
  const _RewardPanel({required this.child, this.onTap});
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surfaceContainerHighest,
    borderRadius: BorderRadius.circular(22),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: Theme.of(
              context,
            ).colorScheme.onSurface.withValues(alpha: .07),
          ),
        ),
        child: child,
      ),
    ),
  );
}

class _AchievementTile extends StatelessWidget {
  const _AchievementTile({required this.progress});
  final BibleAchievementProgress progress;
  @override
  Widget build(BuildContext context) {
    final item = progress.definition;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: CircleAvatar(
        backgroundColor: progress.isUnlocked
            ? AppTheme.gold.withValues(alpha: .2)
            : Theme.of(context).colorScheme.surfaceContainerHighest,
        child: Icon(
          progress.isUnlocked
              ? Icons.emoji_events_rounded
              : Icons.lock_outline_rounded,
          color: progress.isUnlocked
              ? AppTheme.gold
              : Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
      title: Text(
        item.title,
        style: const TextStyle(fontWeight: FontWeight.w800),
      ),
      subtitle: Text(
        progress.isUnlocked
            ? '${item.description} · +${item.reward} BC'
            : '${item.description} · ${progress.progress}/${item.target}',
      ),
      trailing: progress.isUnlocked
          ? const Icon(Icons.check_circle_rounded, color: Colors.green)
          : null,
    );
  }
}
