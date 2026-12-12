import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'data/practice_sync.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'app/hire_drill_app.dart';
import 'app/launch_splash.dart';
import 'data/practice_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  final store = _store();
  const url = String.fromEnvironment('SUPABASE_URL');
  const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  if (url.isEmpty || key.isEmpty) {
    runApp(
      LaunchSplash(
        child: HireDrillApp(store: store, onboarding: store),
      ),
    );
    return;
  }
  try {
    await Supabase.initialize(
      url: url,
      publishableKey: key,
      authOptions: const FlutterAuthClientOptions(
        authFlowType: AuthFlowType.pkce,
      ),
    );
  } catch (_) {
    runApp(
      LaunchSplash(
        child: HireDrillApp(store: store, onboarding: store),
      ),
    );
    return;
  }
  runApp(
    LaunchSplash(
      child: _ConnectedApp(guest: store, client: Supabase.instance.client),
    ),
  );
}

SqlitePracticeStore _store([String? userId]) => kIsWeb
    ? SqlitePracticeStore(
        factory: databaseFactoryFfiWeb,
        path: userId == null ? 'hiredrill-preview.db' : 'hiredrill-$userId.db',
        accountId: userId,
      )
    : SqlitePracticeStore(accountId: userId);

class _ConnectedApp extends StatefulWidget {
  const _ConnectedApp({required this.guest, required this.client});
  final SqlitePracticeStore guest;
  final SupabaseClient client;

  @override
  State<_ConnectedApp> createState() => _ConnectedAppState();
}

class _ConnectedAppState extends State<_ConnectedApp> {
  PracticeSync? _sync;

  @override
  Widget build(BuildContext context) => StreamBuilder<AuthState>(
    stream: widget.client.auth.onAuthStateChange,
    builder: (context, snapshot) {
      final userId = widget.client.auth.currentSession?.user.id;
      if (_sync?.userId != userId) {
        _sync?.dispose();
        _sync = userId == null
            ? null
            : PracticeSync(widget.client, _store(userId), userId);
      }
      return PracticeSyncScope(
        client: widget.client,
        guest: widget.guest,
        notifier: _sync,
        child: HireDrillApp(
          key: ValueKey(userId),
          store: _sync?.store ?? widget.guest,
          onboarding: widget.guest,
        ),
      );
    },
  );

  @override
  void dispose() {
    _sync?.dispose();
    super.dispose();
  }
}
