import 'package:flutter/material.dart';

import 'services/challenge_engine.dart';
import 'services/native_bridge_service.dart';
import 'services/storage_service.dart';
import 'state/scroll_controller_state.dart';
import 'theme/app_theme.dart';
import 'screens/challenge_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/lock_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ScrollStopApp());
}

/// Root widget aplikasi ScrollStop yang menginisialisasi layanan lokal,
/// jembatan native, dan sinkronisasi rute otomatis saat challenge/lock terpicu.
class ScrollStopApp extends StatefulWidget {
  const ScrollStopApp({super.key});

  @override
  State<ScrollStopApp> createState() => _ScrollStopAppState();
}

class _ScrollStopAppState extends State<ScrollStopApp>
    with WidgetsBindingObserver {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  late final StorageService _storageService;
  late final NativeBridgeService _nativeBridge;
  late final ChallengeEngine _challengeEngine;
  late final ScrollControllerState _controllerState;

  bool _isPresentingGate = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _storageService = StorageService();
    _nativeBridge = NativeBridgeService();
    _challengeEngine = ChallengeEngine();
    _controllerState = ScrollControllerState(
      storageService: _storageService,
      nativeBridge: _nativeBridge,
      challengeEngine: _challengeEngine,
    );

    _controllerState.addListener(_handleStateChange);
    _controllerState.initialize();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controllerState.removeListener(_handleStateChange);
    _controllerState.dispose();
    _nativeBridge.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _controllerState.refreshOnResume();
    }
  }

  void _handleStateChange() {
    if (!_controllerState.isInitialized) return;

    final routeRequest = _controllerState.requestedOverlayRoute;
    final snap = _controllerState.snapshot;

    if (routeRequest != null) {
      _controllerState.consumeOverlayRouteRequest();
      _openGateIfNeeded(routeRequest);
      return;
    }

    if (snap.isLocked && !_isPresentingGate) {
      _openGateIfNeeded('open_lock');
    } else if (snap.pendingChallenge && !_isPresentingGate) {
      _openGateIfNeeded('open_challenge');
    }
  }

  void _openGateIfNeeded(String action) {
    final nav = _navigatorKey.currentState;
    if (nav == null || _isPresentingGate) return;

    _isPresentingGate = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        if (action == 'open_lock' || _controllerState.snapshot.isLocked) {
          await nav.push(
            MaterialPageRoute<void>(
              builder: (_) => LockScreen(
                state: _controllerState,
                engine: _challengeEngine,
              ),
            ),
          );
        } else if (action == 'open_challenge' ||
            _controllerState.snapshot.pendingChallenge) {
          await nav.push(
            MaterialPageRoute<void>(
              builder: (_) => ChallengeScreen(
                state: _controllerState,
                engine: _challengeEngine,
              ),
            ),
          );
        }
      } finally {
        _isPresentingGate = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ScrollStop',
      navigatorKey: _navigatorKey,
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.system,
      theme: AppTheme.lightTheme(),
      darkTheme: AppTheme.darkTheme(),
      home: AnimatedBuilder(
        animation: _controllerState,
        builder: (context, _) {
          if (!_controllerState.isInitialized) {
            return const Scaffold(
              body: Center(
                child: CircularProgressIndicator(),
              ),
            );
          }

          return DashboardScreen(
            state: _controllerState,
            engine: _challengeEngine,
          );
        },
      ),
    );
  }
}
