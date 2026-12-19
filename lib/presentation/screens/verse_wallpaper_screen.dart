import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/download_bytes.dart';
import '../../data/models/bible_models.dart';
import '../../domain/rewards/reward_models.dart';
import '../providers/app_providers.dart';

/// Creates a shareable, locally rendered portrait Scripture wallpaper.
class VerseWallpaperScreen extends ConsumerStatefulWidget {
  const VerseWallpaperScreen({
    super.key,
    required this.style,
    this.initialVerse,
  });
  final BibleWallpaperStyle style;
  final BibleVerse? initialVerse;

  @override
  ConsumerState<VerseWallpaperScreen> createState() =>
      _VerseWallpaperScreenState();
}

class _VerseWallpaperScreenState extends ConsumerState<VerseWallpaperScreen> {
  final _previewKey = GlobalKey();
  static const _wallpaperChannel = MethodChannel('veralume/verse_wallpaper');
  static const _mediaChannel = MethodChannel('veralume/media_save');
  BibleVerse? _verse;
  bool _loadingVerse = true;
  bool _working = false;

  bool get _canSetWallpaper =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  void initState() {
    super.initState();
    _verse = widget.initialVerse;
    _loadingVerse = _verse == null;
    if (_verse == null) _loadRandomVerse();
  }

  Future<void> _loadRandomVerse() async {
    setState(() => _loadingVerse = true);
    try {
      final settings = ref.read(settingsProvider);
      final verses = await ref
          .read(bibleRepositoryProvider)
          .randomVerses(settings.defaultVersionId, limit: 1);
      if (!mounted) return;
      setState(() {
        _verse = verses.firstOrNull;
        _loadingVerse = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingVerse = false);
    }
  }

  Future<void> _chooseSavedVerse() async {
    final repository = ref.read(bibleRepositoryProvider);
    List<SavedVerse> saved;
    try {
      saved = await repository.bookmarks();
    } catch (_) {
      saved = const [];
    }
    if (!mounted) return;
    if (saved.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bookmark a verse first, or use a surprise verse.'),
        ),
      );
      return;
    }
    final verse = await showModalBottomSheet<BibleVerse>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(sheetContext).height * .72,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
                child: Text(
                  'Choose a saved verse',
                  style: Theme.of(
                    sheetContext,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                ),
              ),
              for (final item in saved.take(60))
                Card(
                  child: ListTile(
                    title: Text(
                      item.verse.reference,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: Text(
                      item.verse.text,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () => Navigator.pop(sheetContext, item.verse),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (verse != null && mounted) setState(() => _verse = verse);
  }

  Future<Uint8List> _renderWallpaper() async {
    if (_verse == null) throw StateError('Choose a verse first.');
    await WidgetsBinding.instance.endOfFrame;
    final boundary =
        _previewKey.currentContext?.findRenderObject()
            as RenderRepaintBoundary?;
    if (boundary == null || boundary.size.isEmpty) {
      throw StateError('The wallpaper preview is not ready yet.');
    }
    final ratio = (1080 / boundary.size.width).clamp(2.5, 4.0).toDouble();
    final image = await boundary.toImage(pixelRatio: ratio);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) {
        throw StateError('Wallpaper image could not be created.');
      }
      return data.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  Future<void> _exportWallpaper() async {
    if (_verse == null || _working) return;
    setState(() => _working = true);
    try {
      final bytes = await _renderWallpaper();
      final fileName =
          'veralume_verse_${DateTime.now().millisecondsSinceEpoch}.png';
      if (!kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS)) {
        await _mediaChannel.invokeMethod<Object?>('saveVerseImage', {
          'pngBytes': bytes,
          'fileName': fileName,
        });
        if (mounted) {
          final location = defaultTargetPlatform == TargetPlatform.android
              ? 'Pictures/Veralume'
              : 'Photos';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Verse image saved to $location.')),
          );
        }
      } else if (kIsWeb) {
        await downloadBytesOnWeb(bytes, fileName, 'image/png');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Verse wallpaper downloaded.')),
          );
        }
      } else {
        final directory = await getTemporaryDirectory();
        final file = File('${directory.path}/$fileName');
        await file.writeAsBytes(bytes, flush: true);
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(file.path, mimeType: 'image/png')],
            text: '${_verse!.reference} · ${_verse!.versionAbbreviation}',
            subject: 'Veralume Verse Image',
          ),
        );
      }
    } on PlatformException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.message ?? 'Could not save the verse image.'),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        debugPrint('Verse wallpaper export failed: $error');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not export the wallpaper. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _setAsWallpaper() async {
    if (!_canSetWallpaper || _verse == null || _working) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Set as phone wallpaper?'),
        content: const Text(
          'This will replace your current home and lock screen wallpaper.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Set wallpaper'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _working = true);
    try {
      final pngBytes = await _renderWallpaper();
      await _wallpaperChannel.invokeMethod<void>('setVerseWallpaper', {
        'pngBytes': pngBytes,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Your wallpaper has been updated.')),
        );
      }
    } on PlatformException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.message ?? 'Could not set the wallpaper.'),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        debugPrint('Setting verse wallpaper failed: $error');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not set the wallpaper. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Verse Wallpaper'),
        actions: [
          IconButton(
            tooltip: 'Surprise me with a verse',
            onPressed: _loadingVerse || _working ? null : _loadRandomVerse,
            icon: const Icon(Icons.shuffle_rounded),
          ),
          IconButton(
            tooltip: 'Choose a bookmarked verse',
            onPressed: _working ? null : _chooseSavedVerse,
            icon: const Icon(Icons.bookmark_add_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
            child: Column(
              children: [
                Text(
                  style.name.toUpperCase(),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: AppTheme.gold,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.6,
                  ),
                ),
                const SizedBox(height: 7),
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: 350,
                        maxHeight: constraints.maxHeight * .9,
                      ),
                      child: AspectRatio(
                        aspectRatio: 9 / 16,
                        child: RepaintBoundary(
                          key: _previewKey,
                          child: _WallpaperArtwork(
                            style: style,
                            verse: _verse,
                            loading: _loadingVerse,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    if (_canSetWallpaper) ...[
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _verse == null || _working
                              ? null
                              : _setAsWallpaper,
                          icon: _working
                              ? const SizedBox(
                                  width: 17,
                                  height: 17,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.wallpaper_rounded),
                          label: Text(_working ? 'Working…' : 'Set wallpaper'),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _verse == null || _working
                            ? null
                            : _exportWallpaper,
                        icon: const Icon(Icons.ios_share_rounded),
                        label: const Text('Save image'),
                      ),
                    ),
                  ],
                ),
                if (constraints.maxHeight > 430) ...[
                  const SizedBox(height: 6),
                  Text(
                    _canSetWallpaper
                        ? 'Set it directly, or save and share the PNG image.'
                        : 'Save the PNG image or share it with another app.',
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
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

class _WallpaperArtwork extends StatelessWidget {
  const _WallpaperArtwork({
    required this.style,
    required this.verse,
    required this.loading,
  });
  final BibleWallpaperStyle style;
  final BibleVerse? verse;
  final bool loading;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(28),
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: style.colors,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -55,
            right: -35,
            child: _Glow(size: 190, color: style.accent),
          ),
          Positioned(
            bottom: -70,
            left: -55,
            child: _Glow(size: 220, color: style.colors[1]),
          ),
          Positioned.fill(
            child: CustomPaint(painter: _WallpaperStarsPainter(style.accent)),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: style.accent.withValues(alpha: .72),
                  width: 1.2,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                child: Column(
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      color: style.accent,
                      size: 24,
                    ),
                    const Spacer(),
                    if (loading)
                      CircularProgressIndicator(color: style.accent)
                    else
                      Text(
                        verse == null
                            ? 'Your verse will appear here'
                            : '“${verse!.text.trim()}”',
                        textAlign: TextAlign.center,
                        maxLines: 9,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontFamily: 'serif',
                          fontSize: 24,
                          height: 1.42,
                          fontWeight: FontWeight.w600,
                          shadows: [
                            Shadow(
                              color: Colors.black.withValues(alpha: .3),
                              blurRadius: 12,
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 18),
                    Container(
                      width: 42,
                      height: 1.5,
                      color: style.accent.withValues(alpha: .9),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      verse?.reference.toUpperCase() ?? 'VERALUME',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: style.accent,
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.8,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'LET HIS WORD ILLUMINATE YOUR LIFE',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .72),
                        fontSize: 8,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _Glow extends StatelessWidget {
  const _Glow({required this.size, required this.color});
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: .2),
      ),
    ),
  );
}

class _WallpaperStarsPainter extends CustomPainter {
  const _WallpaperStarsPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color.withValues(alpha: .62);
    const points = <Offset>[
      Offset(.16, .12),
      Offset(.82, .18),
      Offset(.24, .28),
      Offset(.76, .34),
      Offset(.13, .49),
      Offset(.86, .55),
      Offset(.23, .72),
      Offset(.77, .83),
      Offset(.43, .11),
      Offset(.58, .89),
      Offset(.9, .68),
      Offset(.1, .88),
    ];
    for (var i = 0; i < points.length; i++) {
      final point = points[i];
      final radius = i % 3 == 0 ? 1.7 : 1.1;
      canvas.drawCircle(
        Offset(point.dx * size.width, point.dy * size.height),
        radius,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WallpaperStarsPainter oldDelegate) =>
      oldDelegate.color != color;
}
