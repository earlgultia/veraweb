import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/profile_image_picker.dart';
import '../../core/utils/profile_photo_provider.dart';
import '../../data/database/app_database.dart';
import '../../data/models/journey_models.dart';
import '../../data/repositories/journey_repository.dart';
import 'journey_screens.dart';

class PlayerProfileScreen extends StatefulWidget {
  const PlayerProfileScreen({super.key});
  @override
  State<PlayerProfileScreen> createState() => _PlayerProfileScreenState();
}

class _PlayerProfileScreenState extends State<PlayerProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _age = TextEditingController();
  final _church = TextEditingController();
  final _displayName = TextEditingController();
  final _favoriteScripture = TextEditingController();
  final _personalMotto = TextEditingController();
  final _readingPreferences = TextEditingController();
  int _xp = 0, _academy = 0, _games = 0;
  String? _photoPath;
  bool _loading = true;
  bool get _showIosAnalytics =>
      defaultTargetPlatform == TargetPlatform.iOS;

  static const _ranks = <(String, IconData, int)>[
    ('Pathfinder', Icons.explore_rounded, 0),
    ('Disciple', Icons.menu_book_rounded, 100),
    ('Shepherd', Icons.diversity_3_rounded, 1000),
    ('Wisdom Keeper', Icons.auto_awesome_rounded, 1800),
    ('Lampbearer', Icons.workspace_premium_rounded, 2500),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    _first.text = p.getString('playerFirstName') ?? '';
    _last.text = p.getString('playerLastName') ?? '';
    _age.text = p.getString('playerAge') ?? '';
    _church.text = p.getString('playerChurch') ?? '';
    _displayName.text = p.getString('playerDisplayName') ?? '';
    _favoriteScripture.text = p.getString('playerFavoriteScripture') ?? '';
    _personalMotto.text = p.getString('playerPersonalMotto') ?? '';
    _readingPreferences.text = p.getString('playerReadingPreferences') ?? '';
    _photoPath = p.getString('playerPhotoPath');
    try {
      final db = await AppDatabase.instance.database;
      final reading = await db.rawQuery(
        'SELECT COALESCE(SUM(reading_seconds),0) AS seconds FROM reading_days',
      );
      final games = await db.rawQuery(
        'SELECT COUNT(*) AS count FROM reward_game_sessions',
      );
      final academy = await db.rawQuery(
        'SELECT COUNT(*) AS count FROM academy_achievements',
      );
      final seconds = (reading.first['seconds'] as num?)?.toInt() ?? 0;
      _games = (games.first['count'] as num?)?.toInt() ?? 0;
      _academy = (academy.first['count'] as num?)?.toInt() ?? 0;
      // XP is deliberately paced: 1 per 30 minutes of reading (max 10/day
      // using earned reading minutes), 20 per Academy achievement, 2 per game.
      _xp = ((seconds ~/ 1800) + _academy * 20 + _games * 2).clamp(0, 5000);
    } catch (_) {
      /* Keep the profile usable if optional progress is unavailable. */
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _pickPhoto() async {
    try {
      final path = kIsWeb
          ? await pickProfileImageOnWeb()
          : await const MethodChannel(
              'veralume/profile_image',
            ).invokeMethod<String>('pick');
      if (path == null || !mounted) return;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('playerPhotoPath', path);
      setState(() => _photoPath = path);
    } on PlatformException catch (error) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.message ?? 'Could not save the profile photo.'),
          ),
        );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Bad state: ', '')),
          ),
        );
      }
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final p = await SharedPreferences.getInstance();
    await Future.wait([
      p.setString('playerFirstName', _first.text.trim()),
      p.setString('playerLastName', _last.text.trim()),
      p.setString('playerAge', _age.text.trim()),
      p.setString('playerChurch', _church.text.trim()),
      p.setString('playerDisplayName', _displayName.text.trim()),
      p.setString('playerFavoriteScripture', _favoriteScripture.text.trim()),
      p.setString('playerPersonalMotto', _personalMotto.text.trim()),
      p.setString('playerReadingPreferences', _readingPreferences.text.trim()),
    ]);
    if (mounted) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile saved on this device.')),
      );
    }
  }

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    _age.dispose();
    _church.dispose();
    _displayName.dispose();
    _favoriteScripture.dispose();
    _personalMotto.dispose();
    _readingPreferences.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rankIndex = _ranks.lastIndexWhere((r) => _xp >= r.$3).clamp(0, 4);
    final rank = _ranks[rankIndex];
    final next = rankIndex == 4 ? 5000 : _ranks[rankIndex + 1].$3;
    final fullName = '${_first.text} ${_last.text}'.trim();
    final profileName = _displayName.text.trim().isNotEmpty
        ? _displayName.text.trim()
        : fullName.isNotEmpty
        ? fullName
        : 'Your Scripture journey';
    return Scaffold(
      appBar: AppBar(title: const Text('My Profile')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF171A35), Color(0xFF28505A)],
                    ),
                    border: Border.all(
                      color: AppTheme.gold.withValues(alpha: .55),
                    ),
                  ),
                  child: Column(
                    children: [
                      Semantics(
                        button: true,
                        label: 'Change profile picture',
                        child: InkWell(
                          onTap: _pickPhoto,
                          customBorder: const CircleBorder(),
                          child: CircleAvatar(
                            radius: 38,
                            backgroundColor: AppTheme.gold.withValues(
                              alpha: .16,
                            ),
                            backgroundImage: profilePhotoProvider(_photoPath),
                            child: _photoPath == null
                                ? Icon(rank.$2, color: AppTheme.gold, size: 34)
                                : null,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        profileName,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Semantics(
                        label: '${rank.$1} rank',
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              rank.$1,
                              style: const TextStyle(
                                color: AppTheme.gold,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(width: 9),
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppTheme.gold.withValues(alpha: .16),
                                border: Border.all(
                                  color: AppTheme.gold.withValues(alpha: .65),
                                ),
                              ),
                              child: Icon(
                                rank.$2,
                                color: AppTheme.gold,
                                size: 19,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      LinearProgressIndicator(
                        value: ((_xp - rank.$3) / (next - rank.$3)).clamp(0, 1),
                        color: AppTheme.gold,
                        backgroundColor: Colors.white24,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$_xp / 5000 EXP',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: .045),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'YOUR DETAILS',
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                color: AppTheme.gold,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.2,
                              ),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _first,
                          decoration: const InputDecoration(
                            labelText: 'First name',
                            prefixIcon: Icon(Icons.person_outline_rounded),
                            filled: true,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.all(
                                Radius.circular(16),
                              ),
                            ),
                          ),
                          textCapitalization: TextCapitalization.words,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _last,
                          decoration: const InputDecoration(
                            labelText: 'Last name',
                            prefixIcon: Icon(Icons.badge_outlined),
                            filled: true,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.all(
                                Radius.circular(16),
                              ),
                            ),
                          ),
                          textCapitalization: TextCapitalization.words,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _age,
                          decoration: const InputDecoration(
                            labelText: 'Age (optional)',
                            prefixIcon: Icon(Icons.cake_outlined),
                            filled: true,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.all(
                                Radius.circular(16),
                              ),
                            ),
                          ),
                          keyboardType: TextInputType.number,
                          validator: (v) =>
                              v == null || v.isEmpty || int.tryParse(v) != null
                              ? null
                              : 'Enter a valid age',
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _church,
                          decoration: const InputDecoration(
                            labelText: 'Church name (optional)',
                            prefixIcon: Icon(Icons.church_outlined),
                            filled: true,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.all(
                                Radius.circular(16),
                              ),
                            ),
                          ),
                          textCapitalization: TextCapitalization.words,
                        ),
                        const SizedBox(height: 22),
                        Text(
                          'FAITH PROFILE',
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                color: AppTheme.gold,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.2,
                              ),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _displayName,
                          decoration: const InputDecoration(
                            labelText: 'Display name',
                            prefixIcon: Icon(Icons.account_circle_outlined),
                            hintText: 'How you would like to be known',
                            filled: true,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.all(
                                Radius.circular(16),
                              ),
                            ),
                          ),
                          textCapitalization: TextCapitalization.words,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _favoriteScripture,
                          decoration: const InputDecoration(
                            labelText: 'Favorite Scripture',
                            prefixIcon: Icon(Icons.menu_book_outlined),
                            hintText: 'For example, Psalm 23:1',
                            filled: true,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.all(
                                Radius.circular(16),
                              ),
                            ),
                          ),
                          textCapitalization: TextCapitalization.sentences,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _personalMotto,
                          decoration: const InputDecoration(
                            labelText: 'Personal motto',
                            prefixIcon: Icon(Icons.format_quote_rounded),
                            hintText: 'A phrase that guides you',
                            filled: true,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.all(
                                Radius.circular(16),
                              ),
                            ),
                          ),
                          textCapitalization: TextCapitalization.sentences,
                          maxLines: 2,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _readingPreferences,
                          decoration: const InputDecoration(
                            labelText: 'Reading preferences',
                            prefixIcon: Icon(Icons.tune_rounded),
                            hintText: 'Translation, time, or reading routine',
                            filled: true,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.all(
                                Radius.circular(16),
                              ),
                            ),
                          ),
                          textCapitalization: TextCapitalization.sentences,
                          maxLines: 2,
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: _save,
                            icon: const Icon(Icons.save_rounded),
                            label: const Text('Save profile'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Your achievements',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                if (_showIosAnalytics) ...[
                  Card(
                    child: ListTile(
                      leading: const Icon(
                        Icons.insights_rounded,
                        color: AppTheme.gold,
                      ),
                      title: const Text('Analytics'),
                      subtitle: const Text(
                        'Reading streaks, Scripture progress, and milestones',
                      ),
                      trailing: const Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 16,
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const _ProfileAnalyticsLoader(),
                        ),
                      ),
                    ),
                  ),
                ],
                Card(
                  child: ListTile(
                    leading: const Icon(
                      Icons.school_rounded,
                      color: AppTheme.gold,
                    ),
                    title: const Text('Veralume Academy'),
                    subtitle: Text('$_academy achievements earned'),
                    trailing: const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 16,
                    ),
                    onTap: () => Navigator.of(context).pop('academy'),
                  ),
                ),
                Card(
                  child: ListTile(
                    leading: const Icon(
                      Icons.sports_esports_rounded,
                      color: Color(0xFF65D7C1),
                    ),
                    title: const Text('Games'),
                    subtitle: Text('$_games completed rounds · $_xp total EXP'),
                    trailing: const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 16,
                    ),
                    onTap: () => Navigator.of(context).pop('games'),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Ranks',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                for (var i = 0; i < _ranks.length; i++)
                  Card(
                    child: ListTile(
                      title: Text(
                        _ranks[i].$1,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        i == 4
                            ? '2500–5000 EXP'
                            : '${_ranks[i].$3}–${_ranks[i + 1].$3} EXP',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (i == rankIndex) ...[
                            const Icon(
                              Icons.check_circle_rounded,
                              color: AppTheme.gold,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                          ],
                          CircleAvatar(
                            radius: 17,
                            backgroundColor: i <= rankIndex
                                ? AppTheme.gold.withValues(alpha: .2)
                                : Theme.of(
                                    context,
                                  ).colorScheme.surfaceContainerHighest,
                            child: Icon(
                              _ranks[i].$2,
                              size: 18,
                              color: i <= rankIndex
                                  ? AppTheme.gold
                                  : Theme.of(context).disabledColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _ProfileAnalyticsLoader extends StatefulWidget {
  const _ProfileAnalyticsLoader();

  @override
  State<_ProfileAnalyticsLoader> createState() =>
      _ProfileAnalyticsLoaderState();
}

class _ProfileAnalyticsLoaderState extends State<_ProfileAnalyticsLoader> {
  late final Future<(JourneyStats, List<JourneyMilestone>)> _analytics =
      _loadAnalytics();

  Future<(JourneyStats, List<JourneyMilestone>)> _loadAnalytics() async {
    final repository = JourneyRepository();
    final stats = await repository.stats();
    final milestones = await repository.milestones();
    return (stats, milestones);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<
    (JourneyStats, List<JourneyMilestone>)
  >(
    future: _analytics,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Scaffold(
          appBar: AppBar(title: const Text('Analytics')),
          body: const Center(
            child: Text('Reading analytics could not be loaded.'),
          ),
        );
      }
      final data = snapshot.data;
      if (data == null) {
        return Scaffold(
          appBar: AppBar(title: const Text('Analytics')),
          body: const Center(child: CircularProgressIndicator()),
        );
      }
      return JourneyStatisticsScreen(stats: data.$1, milestones: data.$2);
    },
  );
}
