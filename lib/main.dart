import 'package:material_ui/material_ui.dart';

import 'screens/home_screen.dart';
import 'state/balance_state.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const BalanceCheckerApp());
}

/// Root widget for the Balance Checker application.
class BalanceCheckerApp extends StatefulWidget {
  const BalanceCheckerApp({
    super.key,
    this.balanceState,
  });

  /// Optional injected state for widget tests.
  final BalanceState? balanceState;

  @override
  State<BalanceCheckerApp> createState() => _BalanceCheckerAppState();
}

class _BalanceCheckerAppState extends State<BalanceCheckerApp> {
  late final BalanceState _ownedState;
  late final bool _ownsState;
  bool _ready = false;
  Object? _initializationError;

  BalanceState get _state => widget.balanceState ?? _ownedState;

  @override
  void initState() {
    super.initState();
    _ownsState = widget.balanceState == null;
    _ownedState = widget.balanceState ?? BalanceState();
    if (_ownedState.isInitialized) {
      _ready = true;
    } else {
      _ownedState.initialize().then((_) {
        if (mounted) setState(() => _ready = true);
      }).catchError((Object error) {
        if (mounted) setState(() => _initializationError = error);
      });
    }
  }

  @override
  void dispose() {
    if (_ownsState) {
      _ownedState.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Balance Checker',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(),
      home: _initializationError != null
          ? const Scaffold(
              body: Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Your saved money records could not be opened. Please restart SAVEMATE.',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            )
          : _ready
              ? HomeScreen(state: _state)
              : const Scaffold(
                  body: Center(child: Text('Opening your saved balance…')),
                ),
    );
  }
}
