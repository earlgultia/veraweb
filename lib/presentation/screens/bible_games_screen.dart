import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/bible_models.dart';
import '../../data/repositories/bible_rewards_repository.dart';
import '../../domain/rewards/reward_models.dart';
import '../providers/app_providers.dart';
import '../widgets/glass_card.dart';
import '../widgets/question_countdown.dart';

enum _GameDifficulty { easy, medium, hard }

enum _BookScrambleMode { letterMix, vowelVault, backwards, wordShuffle }

extension on _BookScrambleMode {
  String get label => switch (this) {
    _BookScrambleMode.letterMix => 'LETTER MIX',
    _BookScrambleMode.vowelVault => 'VOWEL VAULT',
    _BookScrambleMode.backwards => 'BACKWARDS',
    _BookScrambleMode.wordShuffle => 'WORD SHUFFLE',
  };

  String get instruction => switch (this) {
    _BookScrambleMode.letterMix => 'Put the mixed letters back in order.',
    _BookScrambleMode.vowelVault => 'The vowels are hidden. Find the book.',
    _BookScrambleMode.backwards => 'Read the letters from right to left.',
    _BookScrambleMode.wordShuffle =>
      'The words are out of order. Rearrange them.',
  };
}

extension on _GameDifficulty {
  String get label => switch (this) {
    _GameDifficulty.easy => 'Easy',
    _GameDifficulty.medium => 'Medium',
    _GameDifficulty.hard => 'Hard',
  };

  int get characterRoundSize => switch (this) {
    _GameDifficulty.easy => 8,
    _GameDifficulty.medium => 10,
    _GameDifficulty.hard => 12,
  };

  int get bookRoundSize => switch (this) {
    _GameDifficulty.easy => 8,
    _GameDifficulty.medium => 10,
    _GameDifficulty.hard => 12,
  };

  int get answerChoiceCount => switch (this) {
    _GameDifficulty.easy => 4,
    _GameDifficulty.medium => 6,
    _GameDifficulty.hard => 8,
  };

  int get characterPoints => switch (this) {
    _GameDifficulty.easy => 3,
    _GameDifficulty.medium => 5,
    _GameDifficulty.hard => 8,
  };

  int get bookPoints => switch (this) {
    _GameDifficulty.easy => 1,
    _GameDifficulty.medium => 2,
    _GameDifficulty.hard => 3,
  };
}

class _GameDifficultyPicker extends StatelessWidget {
  const _GameDifficultyPicker({
    required this.value,
    required this.summary,
    required this.onChanged,
  });

  final _GameDifficulty value;
  final String summary;
  final ValueChanged<_GameDifficulty> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'DIFFICULTY',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: AppTheme.gold,
            fontWeight: FontWeight.w800,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 7),
        Wrap(
          spacing: 8,
          children: [
            for (final level in _GameDifficulty.values)
              ChoiceChip(
                label: Text(level.label),
                selected: value == level,
                onSelected: (_) => onChanged(level),
              ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          summary,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    ),
  );
}

class BibleGamesScreen extends ConsumerStatefulWidget {
  const BibleGamesScreen({
    super.key,
    required this.onOpenQuiz,
    this.embedded = false,
  });

  final VoidCallback onOpenQuiz;
  final bool embedded;

  @override
  ConsumerState<BibleGamesScreen> createState() => _BibleGamesScreenState();
}

class _BibleGamesScreenState extends ConsumerState<BibleGamesScreen> {
  final _rewards = BibleRewardsRepository();
  ({int day, int amount, bool claimedToday})? _dailyReward;
  bool _dailyRewardDismissed = false;

  @override
  void initState() {
    super.initState();
    _loadDailyReward();
  }

  Future<void> _loadDailyReward() async {
    try {
      final reward = await _rewards.dailyLoginRewardState();
      if (mounted) setState(() => _dailyReward = reward);
    } catch (_) {
      // Games remain available if local rewards cannot be read.
    }
  }

  Future<void> _claimDailyReward() async {
    final claimedDay = _dailyReward?.day ?? 1;
    final claimedAmount = _dailyReward?.amount ?? 0;
    final claimed = await _rewards.claimDailyLoginReward();
    if (!mounted) return;
    if (claimed) {
      setState(() {
        _dailyRewardDismissed = true;
        _dailyReward = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Day $claimedDay reward: $claimedAmount Bible Coins added.',
          ),
        ),
      );
      return;
    }
    await _loadDailyReward();
  }

  @override
  Widget build(BuildContext context) {
    final content = ListView(
      padding: EdgeInsets.fromLTRB(
        18,
        14,
        18,
        32 + MediaQuery.viewPaddingOf(context).bottom + 132,
      ),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(25),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                const Color(0xFF11172E),
                const Color(0xFF34265C),
                const Color(0xFF15505A),
              ],
            ),
            border: Border.all(color: AppTheme.gold.withValues(alpha: .3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.gold.withValues(alpha: .14),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                        color: AppTheme.gold.withValues(alpha: .35),
                      ),
                    ),
                    child: const Icon(
                      Icons.sports_esports_rounded,
                      color: AppTheme.gold,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'OFFLINE ARCADE',
                    style: TextStyle(
                      color: Color(0xFFFFD875),
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.3,
                    ),
                  ),
                  const Spacer(),
                  const Icon(
                    Icons.bolt_rounded,
                    color: Color(0xFF9BE9D2),
                    size: 18,
                  ),
                  const SizedBox(width: 3),
                  const Text(
                    'LEVEL UP',
                    style: TextStyle(
                      color: Color(0xFF9BE9D2),
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: .6,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'Play. Learn. Level up.',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Quick Bible games for a little fun and learning. Everything works offline.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: const Color(0xFFD5D7E4),
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: const [
                  _ArcadeBadge(icon: Icons.extension_rounded, label: '5 GAMES'),
                  _ArcadeBadge(
                    icon: Icons.wifi_off_rounded,
                    label: 'PLAY OFFLINE',
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _GameCard(
          icon: Icons.person_search_rounded,
          accent: const Color(0xFF65D7C1),
          number: '01',
          mode: 'CLUE HUNT',
          title: 'Who Am I?',
          subtitle: 'Guess the Bible character from three clues.',
          label: 'CHARACTER CLUES',
          onTap: () => Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const BibleCharacterGame())),
        ),
        const SizedBox(height: 12),
        _GameCard(
          icon: Icons.spellcheck_rounded,
          accent: const Color(0xFF9E8BFF),
          number: '02',
          mode: 'WORD RUSH',
          title: 'Book Scramble',
          subtitle: 'Unscramble a Bible book name and pick the right answer.',
          label: 'WORD CHALLENGE',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const BibleBookScrambleGame()),
          ),
        ),
        const SizedBox(height: 12),
        _GameCard(
          icon: Icons.quiz_rounded,
          accent: const Color(0xFFFFC66D),
          number: '03',
          mode: 'QUIZ ARENA',
          title: 'Bible Quiz',
          subtitle: 'Choose easy, medium, or hard for a 10-question round.',
          label: 'SCRIPTURE QUIZ',
          onTap: widget.onOpenQuiz,
        ),
        const SizedBox(height: 12),
        _GameCard(
          icon: Icons.grid_view_rounded,
          accent: const Color(0xFFF184B5),
          number: '04',
          mode: 'VERSE RECONSTRUCTION',
          title: 'Verse Cipher',
          subtitle:
              'Rebuild an exact Scripture phrase from shuffled word tiles.',
          label: 'EXPERT · 10 ROUNDS',
          onTap: () => Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const VerseCipherGame())),
        ),
        const SizedBox(height: 12),
        _GameCard(
          icon: Icons.reorder_rounded,
          accent: const Color(0xFF64C9FF),
          number: '05',
          mode: 'SCRIPTURE TIMELINE',
          title: 'Chronicle Master',
          subtitle: 'Put six major Bible events in their historical order.',
          label: 'EXPERT · 5 ROUNDS',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const ChronicleMasterGame()),
          ),
        ),
      ],
    );
    final showReward =
        !_dailyRewardDismissed &&
        _dailyReward != null &&
        !_dailyReward!.claimedToday;
    final body = Stack(
      children: [
        Positioned.fill(child: content),
        if (showReward)
          Positioned.fill(
            child: SafeArea(
              minimum: const EdgeInsets.all(16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: _DailyRewardPopup(
                    day: _dailyReward!.day,
                    amount: _dailyReward!.amount,
                    onDismiss: () =>
                        setState(() => _dailyRewardDismissed = true),
                    onClaim: _claimDailyReward,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
    if (widget.embedded) return body;
    return Scaffold(
      appBar: AppBar(title: const Text('Bible Games')),
      body: body,
    );
  }
}

class _DailyRewardPopup extends StatelessWidget {
  const _DailyRewardPopup({
    required this.day,
    required this.amount,
    required this.onDismiss,
    required this.onClaim,
  });
  final int day, amount;
  final VoidCallback onDismiss, onClaim;

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFF17172B),
    elevation: 18,
    borderRadius: BorderRadius.circular(24),
    clipBehavior: Clip.antiAlias,
    child: Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.gold.withValues(alpha: .75)),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF252347), Color(0xFF173D46)],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(18, 15, 14, 15),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(Icons.card_giftcard_rounded, color: AppTheme.gold),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  'DAILY LOGIN REWARD',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: AppTheme.gold,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  ),
                ),
              ),
              IconButton(
                onPressed: onDismiss,
                tooltip: 'Minimize reward',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.close_rounded, color: Colors.white70),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              Container(
                width: 54,
                height: 54,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppTheme.gold.withValues(alpha: .15),
                  border: Border.all(
                    color: AppTheme.gold.withValues(alpha: .65),
                  ),
                ),
                child: Text(
                  '$day',
                  style: const TextStyle(
                    color: AppTheme.gold,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Day $day of 7',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Claim today to unlock the next day',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .72),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.monetization_on_rounded,
                color: Color(0xFFFFD875),
                size: 23,
              ),
              const SizedBox(width: 4),
              Text(
                '$amount BC',
                style: const TextStyle(
                  color: Color(0xFFFFD875),
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              for (var index = 1; index <= 7; index++)
                Expanded(
                  child: Container(
                    margin: EdgeInsets.only(right: index == 7 ? 0 : 5),
                    height: 4,
                    decoration: BoxDecoration(
                      color: index <= day
                          ? AppTheme.gold
                          : Colors.white.withValues(alpha: .17),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 13),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onClaim,
              icon: const Icon(Icons.redeem_rounded),
              label: Text('Claim $amount Bible Coins'),
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.gold,
                foregroundColor: const Color(0xFF242033),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _ArcadeBadge extends StatelessWidget {
  const _ArcadeBadge({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .08),
      borderRadius: BorderRadius.circular(30),
      border: Border.all(color: Colors.white.withValues(alpha: .14)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: const Color(0xFF9BE9D2)),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFFE7EAF5),
            fontSize: 9,
            fontWeight: FontWeight.w800,
            letterSpacing: .7,
          ),
        ),
      ],
    ),
  );
}

class _GameCard extends StatelessWidget {
  const _GameCard({
    required this.icon,
    required this.accent,
    required this.number,
    required this.mode,
    required this.title,
    required this.subtitle,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final Color accent;
  final String number, mode;
  final String title, subtitle, label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFF11172A),
    borderRadius: BorderRadius.circular(25),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(25),
          border: Border.all(color: accent.withValues(alpha: .44)),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              accent.withValues(alpha: .18),
              const Color(0xFF141A2D),
              const Color(0xFF1A2037),
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: .07),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 60,
              height: 68,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: .13),
                borderRadius: BorderRadius.circular(17),
                border: Border.all(color: accent.withValues(alpha: .45)),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(icon, color: accent, size: 27),
                  Positioned(
                    right: 5,
                    top: 5,
                    child: Text(
                      number,
                      style: TextStyle(
                        color: accent.withValues(alpha: .65),
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    mode,
                    style: TextStyle(
                      color: accent,
                      fontSize: 9,
                      letterSpacing: 1,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: Color(0xFFE0E3EE),
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .06),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      label,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .83),
                        fontSize: 8,
                        fontWeight: FontWeight.w800,
                        letterSpacing: .6,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: .14),
                shape: BoxShape.circle,
                border: Border.all(color: accent.withValues(alpha: .48)),
              ),
              child: Icon(Icons.play_arrow_rounded, color: accent, size: 24),
            ),
          ],
        ),
      ),
    ),
  );
}

class BibleCharacterGame extends StatefulWidget {
  const BibleCharacterGame({super.key});

  @override
  State<BibleCharacterGame> createState() => _BibleCharacterGameState();
}

class _BibleCharacterGameState extends State<BibleCharacterGame> {
  final _random = Random();
  _GameDifficulty _difficulty = _GameDifficulty.easy;
  late List<_CharacterCard> _round;
  int _index = 0;
  int _clueIndex = 0;
  int _score = 0;
  int _correctCount = 0;
  String _sessionId = '';
  int _coinsEarned = 0;
  String? _answer;
  late List<String> _choices;

  _CharacterCard get _current => _round[_index];
  List<_CharacterCard> get _characterPool => switch (_difficulty) {
    _GameDifficulty.easy => _characters,
    _GameDifficulty.medium => [..._characters, ..._mediumCharacters],
    _GameDifficulty.hard => [..._mediumCharacters, ..._hardCharacters],
  };

  @override
  void initState() {
    super.initState();
    _newRound();
  }

  void _newRound() {
    _sessionId = 'whoami-${DateTime.now().microsecondsSinceEpoch}';
    _round = [..._characterPool]..shuffle(_random);
    _round = _round.take(_difficulty.characterRoundSize).toList();
    _index = 0;
    _score = 0;
    _correctCount = 0;
    _coinsEarned = 0;
    _prepareQuestion();
  }

  void _prepareQuestion() {
    _clueIndex = 0;
    _answer = null;
    final wrong =
        _characterPool
            .map((character) => character.name)
            .where((name) => name != _current.name)
            .toList()
          ..shuffle(_random);
    _choices = [_current.name, ...wrong.take(_difficulty.answerChoiceCount - 1)]
      ..shuffle(_random);
  }

  void _timeOut() {
    if (!mounted || _answer != null) return;
    setState(() => _answer = '');
  }

  @override
  Widget build(BuildContext context) {
    final done = _index >= _round.length;
    return Scaffold(
      appBar: AppBar(title: const Text('Who Am I?')),
      body: SafeArea(
        top: false,
        child: done ? _results(context) : _question(context),
      ),
    );
  }

  Widget _question(BuildContext context) {
    final theme = Theme.of(context);
    final answered = _answer != null;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 30),
      children: [
        _GameDifficultyPicker(
          value: _difficulty,
          summary:
              '${_difficulty.characterRoundSize} characters · ${_difficulty.answerChoiceCount} answers · up to ${_difficulty.characterPoints} points',
          onChanged: (difficulty) => setState(() {
            _difficulty = difficulty;
            _newRound();
          }),
        ),
        _GameProgress(current: _index + 1, total: _round.length, score: _score),
        if (!answered) ...[
          const SizedBox(height: 10),
          QuestionCountdown(
            key: ValueKey('who-am-i-$_index'),
            seconds: 10,
            onExpired: _timeOut,
          ),
        ],
        const SizedBox(height: 18),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.person_search_rounded,
                color: AppTheme.gold,
                size: 32,
              ),
              const SizedBox(height: 10),
              Text(
                'Who am I?',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontFamily: 'serif',
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 14),
              for (var i = 0; i <= _clueIndex; i++) ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${i + 1}. ',
                      style: const TextStyle(
                        color: AppTheme.gold,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Expanded(child: Text(_current.clues[i])),
                  ],
                ),
                if (i < _clueIndex) const SizedBox(height: 10),
              ],
              if (!answered && _clueIndex < _current.clues.length - 1) ...[
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: () => setState(() => _clueIndex++),
                  icon: const Icon(Icons.lightbulb_outline_rounded),
                  label: const Text('Reveal another clue'),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        for (final option in _choices)
          Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: _AnswerOption(
              title: option,
              selected: _answer == option,
              correct: _current.name == option,
              answered: answered,
              onTap: answered ? null : () => _choose(option),
            ),
          ),
        if (answered) ...[
          const SizedBox(height: 5),
          Text(
            _answer == _current.name
                ? 'That’s right! ${_current.reference}'
                : 'The answer is ${_current.name}. ${_current.reference}',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: _answer == _current.name
                  ? const Color(0xFF32845F)
                  : theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              if (_index + 1 == _round.length) {
                try {
                  final reward = await BibleRewardsRepository().completeGame(
                    BibleGameCompletion(
                      sessionId: _sessionId,
                      gameType: BibleGameType.whoAmI,
                      difficulty: _difficulty.name,
                      correctAnswers: _correctCount,
                      totalQuestions: _round.length,
                    ),
                  );
                  if (!mounted) return;
                  setState(() {
                    _coinsEarned = reward.totalCoins;
                    _index++;
                  });
                } catch (_) {
                  if (!mounted) return;
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Could not save this reward. Please try again.',
                      ),
                    ),
                  );
                }
              } else {
                setState(() {
                  _index++;
                  _prepareQuestion();
                });
              }
            },
            icon: const Icon(Icons.arrow_forward_rounded),
            label: Text(_index + 1 == _round.length ? 'See score' : 'Next'),
          ),
        ],
      ],
    );
  }

  void _choose(String option) => setState(() {
    _answer = option;
    if (option == _current.name) {
      _correctCount++;
      final basePoints = _difficulty.characterPoints;
      _score += max(1, basePoints - _clueIndex);
    }
  });

  Widget _results(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: GlassCard(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.emoji_events_rounded,
              color: AppTheme.gold,
              size: 66,
            ),
            const SizedBox(height: 12),
            Text(
              '${_difficulty.label} round complete',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 7),
            Text(
              '$_score points',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: AppTheme.gold,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '$_correctCount / ${_round.length} correct · +$_coinsEarned BC',
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () => setState(_newRound),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Play again'),
            ),
          ],
        ),
      ),
    ),
  );
}

class BibleBookScrambleGame extends StatefulWidget {
  const BibleBookScrambleGame({super.key});

  @override
  State<BibleBookScrambleGame> createState() => _BibleBookScrambleGameState();
}

class _BibleBookScrambleGameState extends State<BibleBookScrambleGame> {
  final _random = Random();
  _GameDifficulty _difficulty = _GameDifficulty.easy;
  late List<String> _round;
  List<String> _previousRound = const [];
  late List<_BookScrambleMode> _modeDeck;
  late _BookScrambleMode _mode;
  int _index = 0;
  int _score = 0;
  int _correctCount = 0;
  String _sessionId = '';
  int _coinsEarned = 0;
  String? _answer;
  late String _scrambledBook;
  late List<String> _choices;

  String get _book => _round[_index];
  List<String> get _bookPool => switch (_difficulty) {
    _GameDifficulty.easy => _easyBooks,
    _GameDifficulty.medium => _books,
    _GameDifficulty.hard => {..._books, ..._hardBooks}.toList(),
  };

  @override
  void initState() {
    super.initState();
    _newRound();
  }

  void _newRound() {
    _sessionId = 'bookscramble-${DateTime.now().microsecondsSinceEpoch}';
    var nextRound = <String>[];
    for (var attempt = 0; attempt < 6; attempt++) {
      final pool = [..._bookPool]..shuffle(_random);
      nextRound = pool.take(_difficulty.bookRoundSize).toList();
      final sameSet =
          nextRound.length == _previousRound.length &&
          nextRound.toSet().containsAll(_previousRound);
      if (!sameSet) break;
    }
    _round = nextRound;
    _previousRound = List.of(_round);
    _modeDeck = [..._BookScrambleMode.values]..shuffle(_random);
    _index = 0;
    _score = 0;
    _correctCount = 0;
    _coinsEarned = 0;
    _prepareQuestion();
  }

  void _prepareQuestion() {
    _answer = null;
    _mode = _modeDeck[_index % _modeDeck.length];
    final words = _book.split(' ');
    switch (_mode) {
      case _BookScrambleMode.letterMix:
        if (_difficulty == _GameDifficulty.hard) {
          _scrambledBook = _mixLetters(_book.replaceAll(' ', ''));
        } else {
          _scrambledBook = words.map(_scrambleWord).join('   ');
        }
      case _BookScrambleMode.vowelVault:
        _scrambledBook = _book.replaceAll(
          RegExp(r'[AEIOU]', caseSensitive: false),
          '_',
        );
      case _BookScrambleMode.backwards:
        _scrambledBook = _book.split('').reversed.join(' ');
      case _BookScrambleMode.wordShuffle:
        if (words.length > 1) {
          var shuffled = [...words]..shuffle(_random);
          if (shuffled.join(' ') == _book) {
            shuffled = shuffled.reversed.toList();
          }
          _scrambledBook = shuffled.join('   ');
        } else {
          _scrambledBook = _mixLetters(_book);
        }
    }
    final wrong =
        (_difficulty == _GameDifficulty.easy
                ? _bookPool
                : {..._books, ..._hardBooks}.toList())
            .where((book) => book != _book)
            .toList()
          ..shuffle(_random);
    _choices = [_book, ...wrong.take(_difficulty.answerChoiceCount - 1)]
      ..shuffle(_random);
  }

  void _timeOut() {
    if (!mounted || _answer != null) return;
    setState(() => _answer = '');
  }

  String _scrambleWord(String word) {
    if (word.length < 2) return word;
    return _mixLetters(word);
  }

  String _mixLetters(String word) {
    final letters = word.split('');
    if (letters.length < 2) return word;
    do {
      letters.shuffle(_random);
    } while (letters.join() == word);
    return letters.join();
  }

  @override
  Widget build(BuildContext context) {
    final done = _index >= _round.length;
    return Scaffold(
      appBar: AppBar(title: const Text('Book Scramble')),
      body: SafeArea(
        top: false,
        child: done ? _results(context) : _question(context),
      ),
    );
  }

  Widget _question(BuildContext context) {
    final answered = _answer != null;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 30),
      children: [
        _GameDifficultyPicker(
          value: _difficulty,
          summary:
              '${_difficulty.bookRoundSize} books · ${_difficulty.answerChoiceCount} choices · ${_difficulty.bookPoints} point${_difficulty.bookPoints == 1 ? '' : 's'} each',
          onChanged: (difficulty) => setState(() {
            _difficulty = difficulty;
            _newRound();
          }),
        ),
        _GameProgress(current: _index + 1, total: _round.length, score: _score),
        if (!answered) ...[
          const SizedBox(height: 10),
          QuestionCountdown(
            key: ValueKey('book-scramble-$_index'),
            seconds: 5,
            onExpired: _timeOut,
          ),
        ],
        const SizedBox(height: 18),
        GlassCard(
          child: Column(
            children: [
              const Icon(
                Icons.spellcheck_rounded,
                color: AppTheme.gold,
                size: 32,
              ),
              const SizedBox(height: 12),
              Text(
                '${_mode.label} · ${_difficulty.label.toUpperCase()}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: AppTheme.gold,
                  letterSpacing: 1,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                _mode.instruction,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                'Unscramble this Bible book',
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  _scrambledBook.toUpperCase(),
                  key: ValueKey('scramble-$_index'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: AppTheme.gold,
                    letterSpacing: 3,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        for (final option in _choices)
          Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: _AnswerOption(
              title: option,
              selected: _answer == option,
              correct: _book == option,
              answered: answered,
              onTap: answered ? null : () => _choose(option),
            ),
          ),
        if (answered) ...[
          const SizedBox(height: 5),
          Text(
            _answer == _book ? 'Correct!' : 'The book is $_book.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: _answer == _book
                  ? const Color(0xFF32845F)
                  : Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              if (_index + 1 == _round.length) {
                try {
                  final reward = await BibleRewardsRepository().completeGame(
                    BibleGameCompletion(
                      sessionId: _sessionId,
                      gameType: BibleGameType.bookScramble,
                      difficulty: _difficulty.name,
                      correctAnswers: _correctCount,
                      totalQuestions: _round.length,
                    ),
                  );
                  if (!mounted) return;
                  setState(() {
                    _coinsEarned = reward.totalCoins;
                    _index++;
                  });
                } catch (_) {
                  if (!mounted) return;
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Could not save this reward. Please try again.',
                      ),
                    ),
                  );
                }
              } else {
                setState(() {
                  _index++;
                  _prepareQuestion();
                });
              }
            },
            icon: const Icon(Icons.arrow_forward_rounded),
            label: Text(
              _index + 1 == _round.length ? 'See score' : 'Next book',
            ),
          ),
        ],
      ],
    );
  }

  void _choose(String option) => setState(() {
    _answer = option;
    if (option == _book) {
      _correctCount++;
      _score += _difficulty.bookPoints;
    }
  });

  Widget _results(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: GlassCard(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.auto_stories_rounded,
              color: AppTheme.gold,
              size: 66,
            ),
            const SizedBox(height: 12),
            Text(
              '${_difficulty.label} round complete',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 7),
            Text(
              '$_score points',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: AppTheme.gold,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '$_correctCount / ${_round.length} correct · +$_coinsEarned BC',
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () => setState(_newRound),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Play again'),
            ),
          ],
        ),
      ),
    ),
  );
}

class _GameProgress extends StatelessWidget {
  const _GameProgress({
    required this.current,
    required this.total,
    required this.score,
  });
  final int current, total, score;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(value: current / total, minHeight: 8),
        ),
      ),
      const SizedBox(width: 12),
      Text('$current / $total'),
      const SizedBox(width: 12),
      Icon(Icons.stars_rounded, color: AppTheme.gold, size: 18),
      const SizedBox(width: 3),
      Text('$score'),
    ],
  );
}

class _AnswerOption extends StatelessWidget {
  const _AnswerOption({
    required this.title,
    required this.selected,
    required this.correct,
    required this.answered,
    required this.onTap,
  });

  final String title;
  final bool selected, correct, answered;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isCorrect = answered && correct;
    final isWrongSelection = answered && selected && !correct;
    final color = isCorrect
        ? const Color(0xFF32845F)
        : isWrongSelection
        ? theme.colorScheme.error
        : theme.colorScheme.outlineVariant;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            color: color.withValues(
              alpha: isCorrect || isWrongSelection ? .10 : .04,
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withValues(alpha: .55)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              if (isCorrect)
                Icon(Icons.check_circle_rounded, color: color)
              else if (isWrongSelection)
                Icon(Icons.cancel_rounded, color: color),
            ],
          ),
        ),
      ),
    );
  }
}

class VerseCipherGame extends ConsumerStatefulWidget {
  const VerseCipherGame({super.key});

  @override
  ConsumerState<VerseCipherGame> createState() => _VerseCipherGameState();
}

class _VerseCipherGameState extends ConsumerState<VerseCipherGame> {
  final _random = Random();
  List<BibleVerse> _round = const [];
  List<String> _target = const [];
  List<int> _scrambled = const [];
  final List<int> _selected = [];
  int _index = 0;
  int _correctCount = 0;
  int _score = 0;
  int _coinsEarned = 0;
  bool _loading = true;
  bool? _correct;
  String _sessionId = '';
  String? _error;

  BibleVerse get _verse => _round[_index];

  @override
  void initState() {
    super.initState();
    _loadRound();
  }

  Future<void> _loadRound() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final versionId = ref.read(settingsProvider).defaultVersionId;
      final verses = await ref
          .read(bibleRepositoryProvider)
          .randomVerses(versionId, limit: 220);
      final candidates =
          verses.where((verse) => _wordTokens(verse.text).length >= 8).toList()
            ..shuffle(_random);
      if (candidates.isEmpty) {
        throw StateError('No eligible verses were found.');
      }
      final round = candidates.take(10).toList();
      while (round.length < 10) {
        round.add(candidates[round.length % candidates.length]);
      }
      if (!mounted) return;
      setState(() {
        _round = round;
        _index = 0;
        _correctCount = 0;
        _score = 0;
        _coinsEarned = 0;
        _sessionId = 'verse-cipher-${DateTime.now().microsecondsSinceEpoch}';
        _loading = false;
        _preparePuzzle();
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'The offline Bible could not prepare this challenge.';
        });
      }
    }
  }

  void _preparePuzzle() {
    final words = _wordTokens(_verse.text);
    final start = words.length > 8 ? _random.nextInt(words.length - 7) : 0;
    _target = words.skip(start).take(8).toList();
    final originalOrder = List.generate(_target.length, (index) => index);
    do {
      _scrambled = [...originalOrder]..shuffle(_random);
    } while (List.generate(
      _scrambled.length,
      (index) => index,
    ).every((index) => _scrambled[index] == originalOrder[index]));
    _selected.clear();
    _correct = null;
  }

  List<String> _wordTokens(String value) => value
      .trim()
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .toList();

  void _toggleWord(int index) {
    if (_correct != null) return;
    setState(() {
      if (_selected.contains(index)) {
        _selected.remove(index);
      } else {
        _selected.add(index);
      }
    });
  }

  void _checkAnswer() {
    if (_selected.length != _target.length) return;
    final answer = _selected.map((index) => _target[index]).toList();
    final correct = List.generate(
      _target.length,
      (index) => index,
    ).every((index) => answer[index] == _target[index]);
    setState(() {
      _correct = correct;
      if (correct) {
        _correctCount++;
        _score += 100;
      }
    });
  }

  void _timeOut() {
    if (!mounted || _correct != null) return;
    setState(() => _correct = false);
  }

  Future<void> _next() async {
    if (_index + 1 < _round.length) {
      setState(() {
        _index++;
        _preparePuzzle();
      });
      return;
    }
    try {
      final reward = await BibleRewardsRepository().completeGame(
        BibleGameCompletion(
          sessionId: _sessionId,
          gameType: BibleGameType.verseCipher,
          difficulty: 'hard',
          correctAnswers: _correctCount,
          totalQuestions: _round.length,
        ),
      );
      if (mounted) setState(() => _coinsEarned = reward.totalCoins);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'The round is complete, but its coins could not be saved.',
            ),
          ),
        );
      }
    }
    if (mounted) setState(() => _index++);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Verse Cipher')),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : _error != null
        ? Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_error!, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _loadRound,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Try again'),
                  ),
                ],
              ),
            ),
          )
        : _index >= _round.length
        ? _HardGameResults(
            title: 'Cipher solved',
            score: _score,
            correct: _correctCount,
            total: _round.length,
            coins: _coinsEarned,
            onAgain: _loadRound,
          )
        : _question(context),
  );

  Widget _question(BuildContext context) {
    final theme = Theme.of(context);
    final selectedWords = _selected.map((index) => _target[index]).join(' ');
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 30),
      children: [
        _HardGameBanner(
          icon: Icons.grid_view_rounded,
          title: 'Expert challenge',
          subtitle:
              'Rebuild eight consecutive words in exact Scripture order. No clues.',
        ),
        const SizedBox(height: 14),
        _GameProgress(current: _index + 1, total: _round.length, score: _score),
        if (_correct == null) ...[
          const SizedBox(height: 10),
          QuestionCountdown(
            key: ValueKey('verse-cipher-$_index'),
            seconds: 20,
            accent: const Color(0xFFF184B5),
            onExpired: _timeOut,
          ),
        ],
        const SizedBox(height: 16),
        _PuzzlePanel(
          title: 'Reconstruct the passage',
          subtitle: 'Tap each tile in the order it appears in the verse.',
          accent: const Color(0xFFF184B5),
          child: Text(
            selectedWords.isEmpty
                ? 'Your phrase will appear here'
                : selectedWords,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge?.copyWith(
              color: selectedWords.isEmpty
                  ? theme.colorScheme.onSurfaceVariant
                  : theme.colorScheme.onSurface,
              fontFamily: 'serif',
              fontWeight: FontWeight.w700,
              height: 1.45,
            ),
          ),
        ),
        const SizedBox(height: 13),
        Wrap(
          spacing: 8,
          runSpacing: 9,
          alignment: WrapAlignment.center,
          children: [
            for (final tile in _scrambled)
              ChoiceChip(
                label: Text(_target[tile]),
                selected: _selected.contains(tile),
                onSelected: _correct == null ? (_) => _toggleWord(tile) : null,
                selectedColor: const Color(0xFFF184B5).withValues(alpha: .3),
                side: BorderSide(
                  color: _selected.contains(tile)
                      ? const Color(0xFFF184B5)
                      : theme.colorScheme.outlineVariant,
                ),
              ),
          ],
        ),
        const SizedBox(height: 15),
        if (_correct != null) ...[
          _AnswerFeedback(
            correct: _correct!,
            reference: _verse.reference,
            detail: _verse.text,
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _next,
            icon: const Icon(Icons.arrow_forward_rounded),
            label: Text(
              _index + 1 == _round.length ? 'Finish challenge' : 'Next cipher',
            ),
          ),
        ] else
          FilledButton.icon(
            onPressed: _selected.length == _target.length ? _checkAnswer : null,
            icon: const Icon(Icons.lock_open_rounded),
            label: Text(
              'Submit phrase · ${_selected.length}/${_target.length}',
            ),
          ),
      ],
    );
  }
}

class ChronicleMasterGame extends StatefulWidget {
  const ChronicleMasterGame({super.key});

  @override
  State<ChronicleMasterGame> createState() => _ChronicleMasterGameState();
}

class _ChronicleMasterGameState extends State<ChronicleMasterGame> {
  final _random = Random();
  late List<_BibleTimelineEvent> _round;
  late List<_BibleTimelineEvent> _displayed;
  final List<_BibleTimelineEvent> _ordered = [];
  int _index = 0;
  int _correctCount = 0;
  int _score = 0;
  int _coinsEarned = 0;
  bool? _correct;
  String _sessionId = '';

  static const _roundCount = 5;
  static const _eventsPerRound = 6;

  @override
  void initState() {
    super.initState();
    _newGame();
  }

  void _newGame() {
    _sessionId = 'chronicle-${DateTime.now().microsecondsSinceEpoch}';
    _index = 0;
    _correctCount = 0;
    _score = 0;
    _coinsEarned = 0;
    _prepareRound();
  }

  void _prepareRound() {
    _round = [..._bibleTimelineEvents]..shuffle(_random);
    _round = _round.take(_eventsPerRound).toList()
      ..sort((a, b) => a.order.compareTo(b.order));
    do {
      _displayed = [..._round]..shuffle(_random);
    } while (List.generate(
      _round.length,
      (index) => index,
    ).every((index) => _displayed[index].id == _round[index].id));
    _ordered.clear();
    _correct = null;
  }

  void _check() {
    final correct = List.generate(
      _round.length,
      (i) => i,
    ).every((i) => i < _ordered.length && _ordered[i].id == _round[i].id);
    setState(() {
      _correct = correct;
      if (correct) {
        _correctCount++;
        _score += 200;
      }
    });
  }

  void _timeOut() {
    if (!mounted || _correct != null) return;
    _check();
  }

  Future<void> _next() async {
    if (_index + 1 < _roundCount) {
      setState(() {
        _index++;
        _prepareRound();
      });
      return;
    }
    try {
      final reward = await BibleRewardsRepository().completeGame(
        BibleGameCompletion(
          sessionId: _sessionId,
          gameType: BibleGameType.chronicleMaster,
          difficulty: 'hard',
          correctAnswers: _correctCount,
          totalQuestions: _roundCount,
        ),
      );
      if (mounted) setState(() => _coinsEarned = reward.totalCoins);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'The timeline is complete, but its coins could not be saved.',
            ),
          ),
        );
      }
    }
    if (mounted) setState(() => _index++);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Chronicle Master')),
    body: _index >= _roundCount
        ? _HardGameResults(
            title: 'Timeline mastered',
            score: _score,
            correct: _correctCount,
            total: _roundCount,
            coins: _coinsEarned,
            onAgain: () => setState(_newGame),
          )
        : _question(context),
  );

  Widget _question(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(18, 18, 18, 30),
    children: [
      _HardGameBanner(
        icon: Icons.reorder_rounded,
        title: 'Expert timeline',
        subtitle:
            'Order six events from earliest to latest. Five rounds. No year hints.',
      ),
      const SizedBox(height: 14),
      _GameProgress(current: _index + 1, total: _roundCount, score: _score),
      if (_correct == null) ...[
        const SizedBox(height: 10),
        QuestionCountdown(
          key: ValueKey('chronicle-master-$_index'),
          seconds: 30,
          accent: const Color(0xFF64C9FF),
          onExpired: _timeOut,
        ),
      ],
      const SizedBox(height: 14),
      _PuzzlePanel(
        title: 'Tap in chronological order',
        subtitle: _correct == null
            ? 'Your picks: ${_ordered.length}/$_eventsPerRound'
            : 'Correct timeline, earliest to latest',
        accent: const Color(0xFF64C9FF),
        child: Column(
          children: [
            if (_correct == null)
              for (var i = 0; i < _displayed.length; i++)
                _TimelineChoice(
                  event: _displayed[i],
                  rank:
                      _ordered.indexWhere(
                        (event) => event.id == _displayed[i].id,
                      ) +
                      1,
                  selected: _ordered.any(
                    (event) => event.id == _displayed[i].id,
                  ),
                  onTap: () => setState(() {
                    final event = _displayed[i];
                    final selectedAt = _ordered.indexWhere(
                      (item) => item.id == event.id,
                    );
                    if (selectedAt >= 0) {
                      _ordered.removeAt(selectedAt);
                    } else {
                      _ordered.add(event);
                    }
                  }),
                )
            else
              for (var i = 0; i < _round.length; i++)
                _TimelineAnswer(event: _round[i], number: i + 1),
          ],
        ),
      ),
      const SizedBox(height: 12),
      if (_correct == null)
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _ordered.isEmpty
                    ? null
                    : () => setState(_ordered.clear),
                icon: const Icon(Icons.undo_rounded),
                label: const Text('Reset picks'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                onPressed: _ordered.length == _eventsPerRound ? _check : null,
                icon: const Icon(Icons.check_rounded),
                label: const Text('Lock order'),
              ),
            ),
          ],
        )
      else ...[
        _AnswerFeedback(
          correct: _correct!,
          reference: _correct! ? 'Round ${_index + 1}' : 'Correct order',
          detail: _correct!
              ? 'Study the references above, then take on the next timeline.'
              : 'Review the references above, then take on the next timeline.',
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _next,
          icon: const Icon(Icons.arrow_forward_rounded),
          label: Text(
            _index + 1 == _roundCount ? 'Finish challenge' : 'Next timeline',
          ),
        ),
      ],
    ],
  );
}

class _HardGameBanner extends StatelessWidget {
  const _HardGameBanner({
    required this.icon,
    required this.title,
    required this.subtitle,
  });
  final IconData icon;
  final String title, subtitle;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(17),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(22),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF101529), Color(0xFF332550), Color(0xFF183D49)],
      ),
      border: Border.all(color: AppTheme.gold.withValues(alpha: .42)),
    ),
    child: Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: AppTheme.gold.withValues(alpha: .14),
            borderRadius: BorderRadius.circular(15),
          ),
          child: Icon(icon, color: AppTheme.gold),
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
                      title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const _ExpertBadge(),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(
                  color: Color(0xFFD7D9E4),
                  fontSize: 12,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _ExpertBadge extends StatelessWidget {
  const _ExpertBadge();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
    decoration: BoxDecoration(
      color: const Color(0xFFF184B5).withValues(alpha: .15),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: const Color(0xFFF184B5).withValues(alpha: .4)),
    ),
    child: const Text(
      'EXPERT',
      style: TextStyle(
        color: Color(0xFFF184B5),
        fontSize: 8,
        fontWeight: FontWeight.w900,
        letterSpacing: .7,
      ),
    ),
  );
}

class _PuzzlePanel extends StatelessWidget {
  const _PuzzlePanel({
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.child,
  });
  final String title, subtitle;
  final Color accent;
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: accent.withValues(alpha: .35)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 15),
        child,
      ],
    ),
  );
}

class _AnswerFeedback extends StatelessWidget {
  const _AnswerFeedback({
    required this.correct,
    required this.reference,
    required this.detail,
  });
  final bool correct;
  final String reference, detail;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color:
          (correct
                  ? const Color(0xFF36A97A)
                  : Theme.of(context).colorScheme.error)
              .withValues(alpha: .11),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color:
            (correct
                    ? const Color(0xFF36A97A)
                    : Theme.of(context).colorScheme.error)
                .withValues(alpha: .32),
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          correct ? 'Correct!' : 'Not quite',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            color: correct
                ? const Color(0xFF23835A)
                : Theme.of(context).colorScheme.error,
          ),
        ),
        const SizedBox(height: 4),
        Text(reference, style: const TextStyle(fontWeight: FontWeight.w800)),
        Text(
          detail,
          maxLines: 4,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    ),
  );
}

class _TimelineChoice extends StatelessWidget {
  const _TimelineChoice({
    required this.event,
    required this.rank,
    required this.selected,
    required this.onTap,
  });
  final _BibleTimelineEvent event;
  final int rank;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Material(
      color: selected
          ? const Color(0xFF64C9FF).withValues(alpha: .13)
          : Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: selected
                  ? const Color(0xFF64C9FF).withValues(alpha: .62)
                  : Theme.of(
                      context,
                    ).colorScheme.outlineVariant.withValues(alpha: .45),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected
                      ? const Color(0xFF64C9FF)
                      : Theme.of(context).colorScheme.surfaceContainerHighest,
                ),
                child: Text(
                  selected ? '$rank' : '·',
                  style: TextStyle(
                    color: selected
                        ? const Color(0xFF101529)
                        : Theme.of(context).colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  event.title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              if (selected)
                const Icon(
                  Icons.check_rounded,
                  color: Color(0xFF64C9FF),
                  size: 18,
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _TimelineAnswer extends StatelessWidget {
  const _TimelineAnswer({required this.event, required this.number});
  final _BibleTimelineEvent event;
  final int number;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: Color(0xFF64C9FF),
            shape: BoxShape.circle,
          ),
          child: Text(
            '$number',
            style: const TextStyle(
              color: Color(0xFF101529),
              fontSize: 11,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                event.title,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              Text(
                event.reference,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: const Color(0xFF328BB8)),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _HardGameResults extends StatelessWidget {
  const _HardGameResults({
    required this.title,
    required this.score,
    required this.correct,
    required this.total,
    required this.coins,
    required this.onAgain,
  });
  final String title;
  final int score, correct, total, coins;
  final VoidCallback onAgain;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: AppTheme.gold.withValues(alpha: .4)),
          boxShadow: [
            BoxShadow(
              color: AppTheme.gold.withValues(alpha: .09),
              blurRadius: 24,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.workspace_premium_rounded,
              color: AppTheme.gold,
              size: 66,
            ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            Text(
              '$score XP',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: AppTheme.gold,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              '$correct / $total correct · +$coins BC',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: onAgain,
              icon: const Icon(Icons.replay_rounded),
              label: const Text('Play again'),
            ),
          ],
        ),
      ),
    ),
  );
}

class _BibleTimelineEvent {
  const _BibleTimelineEvent(this.id, this.order, this.title, this.reference);
  final String id, title, reference;
  final int order;
}

const _bibleTimelineEvents = <_BibleTimelineEvent>[
  _BibleTimelineEvent(
    'creation',
    1,
    'God forms Adam from the dust',
    'Genesis 2:7',
  ),
  _BibleTimelineEvent('flood', 2, 'The great flood begins', 'Genesis 7:11–12'),
  _BibleTimelineEvent(
    'abraham',
    3,
    'Abram is called to leave his homeland',
    'Genesis 12:1–4',
  ),
  _BibleTimelineEvent(
    'isaac',
    4,
    'Isaac is born to Abraham and Sarah',
    'Genesis 21:1–3',
  ),
  _BibleTimelineEvent(
    'jacob',
    5,
    'Jacob and Esau are born',
    'Genesis 25:24–26',
  ),
  _BibleTimelineEvent(
    'joseph',
    6,
    'Joseph is sold by his brothers',
    'Genesis 37:28',
  ),
  _BibleTimelineEvent(
    'exodus',
    7,
    'Moses leads Israel out of Egypt',
    'Exodus 12:31–41',
  ),
  _BibleTimelineEvent(
    'jordan',
    8,
    'Israel crosses the Jordan into Canaan',
    'Joshua 3:14–17',
  ),
  _BibleTimelineEvent(
    'saul',
    9,
    'Saul is anointed Israel’s first king',
    '1 Samuel 10:1',
  ),
  _BibleTimelineEvent(
    'david',
    10,
    'David is crowned king over all Israel',
    '2 Samuel 5:1–5',
  ),
  _BibleTimelineEvent(
    'temple',
    11,
    'Solomon dedicates the temple',
    '1 Kings 8:1–11',
  ),
  _BibleTimelineEvent(
    'exile',
    12,
    'Jerusalem falls to Babylon',
    '2 Kings 25:8–11',
  ),
  _BibleTimelineEvent(
    'return',
    13,
    'Cyrus permits the exiles to return',
    'Ezra 1:1–4',
  ),
  _BibleTimelineEvent('birth', 14, 'Jesus is born in Bethlehem', 'Luke 2:1–7'),
  _BibleTimelineEvent(
    'baptism',
    15,
    'Jesus is baptized in the Jordan',
    'Mark 1:9–11',
  ),
  _BibleTimelineEvent(
    'last_supper',
    16,
    'Jesus shares the Last Supper',
    'Luke 22:14–20',
  ),
  _BibleTimelineEvent('cross', 17, 'Jesus is crucified', 'John 19:16–18'),
  _BibleTimelineEvent(
    'resurrection',
    18,
    'Jesus rises from the dead',
    'Luke 24:1–6',
  ),
  _BibleTimelineEvent(
    'pentecost',
    19,
    'The Holy Spirit comes at Pentecost',
    'Acts 2:1–4',
  ),
  _BibleTimelineEvent('stephen', 20, 'Stephen is martyred', 'Acts 7:59–60'),
  _BibleTimelineEvent(
    'paul',
    21,
    'Saul encounters Jesus on the road',
    'Acts 9:3–6',
  ),
  _BibleTimelineEvent(
    'mission',
    22,
    'Paul and Barnabas begin a mission',
    'Acts 13:2–4',
  ),
  _BibleTimelineEvent('rome', 23, 'Paul arrives in Rome', 'Acts 28:16'),
];

class _CharacterCard {
  const _CharacterCard(this.name, this.reference, this.clues);
  final String name, reference;
  final List<String> clues;
}

const _characters = <_CharacterCard>[
  _CharacterCard('Moses', 'Exodus 3; 14', [
    'God spoke to me from a bush that burned without being consumed.',
    'I returned to Egypt and confronted Pharaoh.',
    'God used me to lead Israel through the sea.',
  ]),
  _CharacterCard('Ruth', 'Ruth 1-4', [
    'I chose to remain with my mother-in-law after we both lost our husbands.',
    'I gleaned leftover grain in the fields near Bethlehem.',
    'I became the great-grandmother of King David.',
  ]),
  _CharacterCard('Esther', 'Esther 4-7', [
    'I became queen in Persia.',
    'I asked my people to fast before I approached the king.',
    'I risked my life to speak up for the Jewish people.',
  ]),
  _CharacterCard('Peter', 'Luke 22; John 21', [
    'I was a fisherman when Jesus called me.',
    'I denied knowing Jesus three times before the rooster crowed.',
    'After the resurrection, Jesus restored me and entrusted me with his people.',
  ]),
  _CharacterCard('Paul', 'Acts 9; 13-28', [
    'I once persecuted followers of Jesus.',
    'I encountered Jesus on the road to Damascus.',
    'I traveled widely and wrote letters to early churches.',
  ]),
  _CharacterCard('Daniel', 'Daniel 1; 6', [
    'I was taken from Judah to live in Babylon.',
    'I continued praying even when the king forbade it.',
    'I was placed in a den of lions, and God kept me safe.',
  ]),
  _CharacterCard('Joseph', 'Genesis 37; 41; 45', [
    'My father gave me a special robe, and I had dreams about my family.',
    'My brothers sold me, and I was taken to Egypt.',
    'I later forgave my brothers and helped them during a famine.',
  ]),
  _CharacterCard('Deborah', 'Judges 4-5', [
    'I served Israel as a prophet and judge.',
    'I summoned Barak and encouraged him to gather an army.',
    'After victory, I joined Barak in singing a song of praise.',
  ]),
  _CharacterCard('Zacchaeus', 'Luke 19:1-10', [
    'I was a chief tax collector in Jericho.',
    'I was short, so I climbed a tree to see Jesus.',
    'I welcomed Jesus and promised to repay those I had cheated.',
  ]),
  _CharacterCard('Mary Magdalene', 'John 20:1-18', [
    'I followed Jesus and was present near his crucifixion.',
    'I went to Jesus’ tomb early on the first day of the week.',
    'I met the risen Jesus and told the disciples I had seen him.',
  ]),
];

const _mediumCharacters = <_CharacterCard>[
  _CharacterCard('Noah', 'Genesis 6-9', [
    'I built an ark after God warned of a flood.',
    'My family and pairs of animals entered the ark.',
    'After the flood, a rainbow became a sign of God’s promise.',
  ]),
  _CharacterCard('David', '1 Samuel 16-17; 2 Samuel 5', [
    'I was the youngest son in my family.',
    'I faced a Philistine champion with a sling and stones.',
    'I became king and was described as a man after God’s heart.',
  ]),
  _CharacterCard('Solomon', '1 Kings 3; 6', [
    'I asked God for wisdom when I became king.',
    'Two women brought a disputed baby before me.',
    'I built the temple in Jerusalem.',
  ]),
  _CharacterCard('Samuel', '1 Samuel 3; 7', [
    'I served at the sanctuary as a boy.',
    'I heard God call me during the night.',
    'I anointed both Saul and David as kings.',
  ]),
  _CharacterCard('Joshua', 'Joshua 1-6', [
    'I served Moses before leading Israel.',
    'I led the people across the Jordan River.',
    'The walls of Jericho fell after Israel marched around the city.',
  ]),
  _CharacterCard('Elijah', '1 Kings 17-19', [
    'I announced a drought during Ahab’s reign.',
    'I challenged the prophets of Baal on Mount Carmel.',
    'I heard God in a gentle whisper at Horeb.',
  ]),
  _CharacterCard('Gideon', 'Judges 6-8', [
    'An angel called me a mighty warrior while I was hiding grain.',
    'I asked for signs using a fleece.',
    'With only three hundred men, I defeated Midian.',
  ]),
  _CharacterCard('John the Baptist', 'Luke 1; 3; 7', [
    'I preached in the wilderness and called people to repent.',
    'I baptized people in the Jordan River.',
    'I baptized Jesus and saw the Spirit descend like a dove.',
  ]),
  _CharacterCard('Martha', 'Luke 10:38-42; John 11', [
    'I welcomed Jesus into my home with my sister.',
    'I was busy serving while my sister listened to Jesus.',
    'I told Jesus I believed he was the Messiah before Lazarus was raised.',
  ]),
  _CharacterCard('Timothy', 'Acts 16; 1 Timothy 4', [
    'My mother Eunice and grandmother Lois taught me the Scriptures.',
    'Paul invited me to travel with him.',
    'Paul wrote two letters in the New Testament addressed to me.',
  ]),
];

const _hardCharacters = <_CharacterCard>[
  _CharacterCard('Ehud', 'Judges 3:15-30', [
    'I was a left-handed judge from the tribe of Benjamin.',
    'I carried a hidden double-edged sword when I visited King Eglon.',
    'After I escaped, I rallied Israel to defeat Moab.',
  ]),
  _CharacterCard('Jael', 'Judges 4:17-22', [
    'I welcomed Sisera into my tent after his army fled.',
    'I gave him milk and covered him while he slept.',
    'I killed Sisera with a tent peg.',
  ]),
  _CharacterCard('Bezalel', 'Exodus 31:1-11; 35:30-35', [
    'God filled me with skill, knowledge, and ability for a special task.',
    'I worked with Oholiab and taught other craftspeople.',
    'I helped make the tabernacle and its furnishings.',
  ]),
  _CharacterCard('Huldah', '2 Kings 22:14-20', [
    'I lived in Jerusalem in the Second Quarter.',
    'King Josiah’s officials came to ask me about a book found in the temple.',
    'I was a prophet who confirmed the message of the Book of the Law.',
  ]),
  _CharacterCard('Mephibosheth', '2 Samuel 9', [
    'I was the son of Jonathan and grandson of King Saul.',
    'I was living in Lo-debar when David sent for me.',
    'David restored my family’s land and invited me to eat at his table.',
  ]),
  _CharacterCard('Ebed-melech', 'Jeremiah 38:7-13', [
    'I was a Cushite official serving in King Zedekiah’s palace.',
    'I appealed to the king after Jeremiah was thrown into a cistern.',
    'I rescued Jeremiah from the mud using ropes and worn-out clothes.',
  ]),
  _CharacterCard('Agabus', 'Acts 11:27-28; 21:10-11', [
    'I came from Judea and spoke through the Holy Spirit.',
    'I used Paul’s belt to act out a warning about his arrest.',
    'I foretold a severe famine during the reign of Claudius.',
  ]),
  _CharacterCard('Tabitha', 'Acts 9:36-42', [
    'I lived in Joppa and was known for doing good and helping the poor.',
    'My Greek name was Dorcas.',
    'Peter prayed, and I was raised to life.',
  ]),
  _CharacterCard('Tychicus', 'Ephesians 6:21-22; Colossians 4:7-9', [
    'Paul called me a dear brother and faithful servant.',
    'I carried news and encouragement to churches while Paul was imprisoned.',
    'I was sent with Onesimus to the believers in Colossae.',
  ]),
  _CharacterCard('Epaphroditus', 'Philippians 2:25-30; 4:18', [
    'I traveled from Philippi to help Paul while he was imprisoned.',
    'I became seriously ill while serving Christ.',
    'Paul sent me back with the letter to the Philippians.',
  ]),
  _CharacterCard('Onesimus', 'Philemon 10-21; Colossians 4:9', [
    'Paul called me his child while he was in chains.',
    'Paul asked Philemon to welcome me as a brother.',
    'I returned to Philemon carrying Paul’s personal letter.',
  ]),
  _CharacterCard('Priscilla', 'Acts 18:1-3, 24-26', [
    'I worked as a tentmaker with my husband Aquila.',
    'My husband and I invited Apollos aside to explain the way of God more accurately.',
    'I helped teach the eloquent preacher Apollos in Ephesus.',
  ]),
];

const _books = <String>[
  'Genesis',
  'Exodus',
  'Leviticus',
  'Numbers',
  'Deuteronomy',
  'Joshua',
  'Judges',
  'Ruth',
  '1 Samuel',
  '2 Samuel',
  '1 Kings',
  '2 Kings',
  '1 Chronicles',
  '2 Chronicles',
  'Ezra',
  'Nehemiah',
  'Esther',
  'Job',
  'Psalms',
  'Proverbs',
  'Ecclesiastes',
  'Song of Solomon',
  'Isaiah',
  'Jeremiah',
  'Lamentations',
  'Ezekiel',
  'Daniel',
  'Hosea',
  'Joel',
  'Amos',
  'Obadiah',
  'Jonah',
  'Micah',
  'Nahum',
  'Habakkuk',
  'Zephaniah',
  'Haggai',
  'Zechariah',
  'Malachi',
  'Matthew',
  'Mark',
  'Luke',
  'John',
  'Acts',
  'Romans',
  '1 Corinthians',
  '2 Corinthians',
  'Galatians',
  'Ephesians',
  'Philippians',
  'Colossians',
  '1 Thessalonians',
  '2 Thessalonians',
  '1 Timothy',
  '2 Timothy',
  'Titus',
  'Philemon',
  'Hebrews',
  'James',
  '1 Peter',
  '2 Peter',
  '1 John',
  '2 John',
  '3 John',
  'Jude',
  'Revelation',
];

const _easyBooks = <String>[
  'Genesis',
  'Exodus',
  'Numbers',
  'Joshua',
  'Ruth',
  'Esther',
  'Job',
  'Psalms',
  'Proverbs',
  'Isaiah',
  'Daniel',
  'Jonah',
  'Matthew',
  'Mark',
  'Luke',
  'John',
  'Acts',
  'Romans',
  'Philippians',
  'Revelation',
];

const _hardBooks = <String>[
  'Leviticus',
  'Deuteronomy',
  '1 Chronicles',
  '2 Chronicles',
  'Ecclesiastes',
  'Lamentations',
  'Obadiah',
  'Nahum',
  'Habakkuk',
  'Zephaniah',
  'Haggai',
  'Zechariah',
  '1 Thessalonians',
  '2 Thessalonians',
  'Colossians',
  '1 Timothy',
  '2 Timothy',
  'Titus',
  'Philemon',
  '2 Peter',
  '3 John',
  'Jude',
  'Song of Solomon',
];
