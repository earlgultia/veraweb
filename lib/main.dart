import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'presentation/providers/app_providers.dart';
import 'presentation/screens/app_shell.dart';
import 'presentation/screens/living_bible_splash.dart';
import 'data/services/smart_update_service.dart';
import 'data/database/database_factory_setup.dart';

final GlobalKey<NavigatorState> veralumeNavigatorKey =
    GlobalKey<NavigatorState>();

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  configureDatabaseFactory();
  runApp(const ProviderScope(child: VeralumeApp()));
}

class VeralumeApp extends ConsumerWidget {
  const VeralumeApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    return MaterialApp(
      navigatorKey: veralumeNavigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'Veralume',
      theme: AppTheme.forTheme(settings.theme),
      themeMode: ThemeMode.light,
      builder: (context, child) => ColoredBox(
        color: AppTheme.palettes[settings.theme]!.background,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: child ?? const SizedBox.shrink(),
              ),
            ),
            if (settings.theme == VeralumeTheme.paperWhite)
              Positioned.fill(child: AppTheme.paperTextureOverlay()),
          ],
        ),
      ),
      home: !settings.loaded ? const _SplashScreen() : const _StartupGate(),
    );
  }
}

class _StartupGate extends ConsumerStatefulWidget {
  const _StartupGate();

  @override
  ConsumerState<_StartupGate> createState() => _StartupGateState();
}

class _StartupGateState extends ConsumerState<_StartupGate>
    with WidgetsBindingObserver {
  bool _finished = false;
  bool _checkedUpdateTap = false;

  @override
  void initState() {
    super.initState();
    const updateChannel = MethodChannel('veralume/smart_updates');
    updateChannel.setMethodCallHandler((call) async {
      if (call.method == 'openUpdate') await _openPendingUpdate();
    });
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (kIsWeb ||
          defaultTargetPlatform != TargetPlatform.android ||
          !SmartUpdateService.configured ||
          !mounted)
        return;
      try {
        final prefs = await SharedPreferences.getInstance();
        if (!(prefs.getBool(SmartUpdateService.autoKey) ?? true)) return;
        await SmartUpdateService(prefs).setAutomaticChecks(true);
      } catch (_) {
        // Optional update scheduling must never delay or block app startup.
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    const MethodChannel('veralume/smart_updates').setMethodCallHandler(null);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _openPendingUpdate();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_checkedUpdateTap) return;
    _checkedUpdateTap = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _openPendingUpdate());
  }

  Future<void> _openPendingUpdate() async {
    try {
      final version = await const MethodChannel(
        'veralume/smart_updates',
      ).invokeMethod<int>('consumePendingUpdate');
      if (version != null && mounted) {
        veralumeNavigatorKey.currentState?.push(
          MaterialPageRoute<void>(builder: (_) => const SmartUpdateScreen()),
        );
      }
    } on PlatformException {
      // Android-only notification entry point; regular app launch is unaffected.
    } on MissingPluginException {
      // iOS uses its App Store update flow.
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final shouldAnimate =
        settings.openingAnimationEnabled &&
        !reducedMotion &&
        (settings.openingAnimationMode == 'every' ||
            (settings.openingAnimationMode == 'first' &&
                !settings.openingAnimationSeen));
    final finished = _finished || !shouldAnimate;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 320),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) =>
          FadeTransition(opacity: animation, child: child),
      child: finished
          ? const AppShell(key: ValueKey('dashboard'))
          : LivingBibleSplash(
              key: const ValueKey('opening'),
              onFinished: () async {
                if (settings.openingAnimationMode == 'first' &&
                    !settings.openingAnimationSeen) {
                  await ref
                      .read(settingsProvider.notifier)
                      .update(settings.copyWith(openingAnimationSeen: true));
                }
                if (mounted) setState(() => _finished = true);
              },
            ),
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();
  @override
  Widget build(BuildContext context) => const Scaffold(
    backgroundColor: Color(0xFF071126),
    body: Center(
      child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.gold),
    ),
  );
}
