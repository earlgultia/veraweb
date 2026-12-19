import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'bible_games_screen.dart';
import 'rewards_screen.dart';

/// One home for play and the offline coin shop, reachable from the footer.
class GamesHubScreen extends StatefulWidget {
  const GamesHubScreen({super.key, required this.onOpenQuiz});
  final VoidCallback onOpenQuiz;

  @override
  State<GamesHubScreen> createState() => _GamesHubScreenState();
}

class _GamesHubScreenState extends State<GamesHubScreen> {
  int _section = 0;

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(_section == 0 ? 'Games' : 'Veralume Store'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.gold.withValues(alpha: .14),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppTheme.gold.withValues(alpha: .4),
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.offline_bolt_rounded,
                      size: 15,
                      color: AppTheme.gold,
                    ),
                    SizedBox(width: 5),
                    Text(
                      'OFFLINE',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: .8,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
            child: Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: palette.surfaceContainerHighest.withValues(alpha: .82),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: palette.outlineVariant.withValues(alpha: .62),
                ),
                boxShadow: [
                  BoxShadow(
                    color: palette.shadow.withValues(alpha: .06),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Row(
                children: [
                  _HubChoice(
                    selected: _section == 0,
                    icon: Icons.sports_esports_rounded,
                    label: 'PLAY',
                    onTap: () => setState(() => _section = 0),
                  ),
                  _HubChoice(
                    selected: _section == 1,
                    icon: Icons.storefront_rounded,
                    label: 'STORE',
                    onTap: () => setState(() => _section = 1),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              switchInCurve: Curves.easeOutCubic,
              child: _section == 0
                  ? BibleGamesScreen(
                      key: const ValueKey('game-list'),
                      onOpenQuiz: widget.onOpenQuiz,
                      embedded: true,
                    )
                  : const RewardsScreen(
                      key: ValueKey('game-store'),
                      embedded: true,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HubChoice extends StatelessWidget {
  const _HubChoice({
    required this.selected,
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final bool selected;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = selected
        ? const Color(0xFF17162B)
        : Theme.of(context).colorScheme.onSurfaceVariant;
    return Expanded(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
                  colors: [Color(0xFFFFE49A), Color(0xFFE8B84F)],
                )
              : null,
          borderRadius: BorderRadius.circular(14),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppTheme.gold.withValues(alpha: .28),
                    blurRadius: 15,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 11),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 18, color: foreground),
                  const SizedBox(width: 7),
                  Text(
                    label,
                    style: TextStyle(
                      color: foreground,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.1,
                      fontSize: 12,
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
}
