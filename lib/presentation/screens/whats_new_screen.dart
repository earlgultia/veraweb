import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../widgets/glass_card.dart';
import 'biblical_map_screen.dart';

class WhatsNewScreen extends StatelessWidget {
  const WhatsNewScreen({super.key});

  static const _features = <(IconData, String, String)>[
    (
      Icons.workspace_premium_rounded,
      'Veralume Rewards',
      'Earn Bible Coins by completing Bible Quiz, Who Am I?, and Book Scramble. Track your level, daily game challenge, streak, achievements, and transactions, then unlock new color themes. Your wallet and purchases stay on this device, and Scripture remains free.',
    ),
    (
      Icons.map_rounded,
      'Interactive Biblical Map',
      'Explore an offline illustrated map of important biblical places. Tap Jerusalem, Bethlehem, Nazareth, the Sea of Galilee, and more to see each location’s story, historical context, and related Scripture references.',
    ),
    (
      Icons.school_rounded,
      'Veralume Academy',
      'Grow through a structured offline Bible school with courses, lessons, quizzes, study notes, bookmarks, and learning progress saved on your device.',
    ),
    (
      Icons.edit_note_rounded,
      'Sermon Builder Studio',
      'Prepare sermons with reusable templates, nested outlines, passages from the offline Bible, autosaved manuscripts, presentation slides, and PDF export. Your sermon work stays on your device.',
    ),
    (
      Icons.auto_awesome_rounded,
      'Sam-Sam intelligence improvements',
      'Sam-Sam now grounds Bible answers in relevant verses from your selected offline translation, with clearer guidance to avoid unsupported quotations and references and to be honest when uncertain.',
    ),
    (
      Icons.auto_stories_rounded,
      'More Bible Stories & Bible Facts',
      'Explore five additional Bible stories and eight new educational facts, with Scripture references. Both collections are bundled in the app and available offline.',
    ),
    (
      Icons.celebration_rounded,
      'New Year color theme',
      'Welcome the new year with a fresh palette of midnight blue, bright azure, pearl, and champagne gold. Choose New Year from Settings → Appearance → Color theme.',
    ),
    (
      Icons.sports_esports_rounded,
      'New Bible games',
      'Find all three offline games together: Bible Quiz, Who Am I? character clues, and Book Scramble. Choose a new round whenever you want to play again.',
    ),
    (
      Icons.check_circle_outline_rounded,
      'Minor bug fixes & improvements',
      'Improved app stability and performance, with small refinements for a smoother experience moving between screens.',
    ),
    (
      Icons.system_update_alt_rounded,
      'Simpler app updates',
      'This release keeps the Veralume Android package identity and update signing key consistent, and raises the app version so compatible existing installs can update without uninstalling.',
    ),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('What’s New')),
    body: Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppTheme.gold.withValues(alpha: .12),
            Theme.of(context).scaffoldBackgroundColor,
          ],
        ),
      ),
      child: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 40),
          children: [
            Semantics(
              header: true,
              child: Text(
                'VERALUME 1.5.8 — NEW DAWN',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: AppTheme.gold,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 2,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'A NEW BEGINNING',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontFamily: 'serif',
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'A more immersive way to explore the places and stories of God’s Word.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 26),
            for (final feature in _features) ...[
              GlassCard(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: AppTheme.gold.withValues(alpha: .16),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(feature.$1, color: AppTheme.gold),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            feature.$2,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 17,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(feature.$3, style: const TextStyle(height: 1.4)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const BiblicalMapScreen()),
              ),
              icon: const Icon(Icons.explore_rounded),
              label: const Text('Explore the Biblical Map'),
            ),
            const SizedBox(height: 8),
            const Text(
              'VERALUME 1.5.8 · NEW DAWN',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.gold,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
