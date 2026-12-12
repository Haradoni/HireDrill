import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'practice_store.dart';

class PracticeSync extends ChangeNotifier {
  PracticeSync(this.client, this.store, this.userId) {
    store.onCompletion = refresh;
    _timer = Timer.periodic(const Duration(seconds: 20), (_) => refresh());
    unawaited(refresh());
  }

  final SupabaseClient client;
  final SqlitePracticeStore store;
  final String userId;
  late final Timer _timer;
  bool busy = false;
  bool failed = false;
  int revision = 0;
  bool _disposed = false;
  bool get _active => !_disposed && client.auth.currentUser?.id == userId;

  Future<void> refresh() async {
    if (busy || !_active) return;
    busy = true;
    notifyListeners();
    var changed = false;
    try {
      final table = client.from('practice_results');
      while (_active) {
        final removals = await store.pendingRemovals();
        final results = await store.pendingResults();
        if (removals.isEmpty && results.isEmpty) break;
        for (final id in removals) {
          if (!_active) return;
          await table.upsert({
            'user_id': userId,
            'id': id,
            'result': null,
          }, ignoreDuplicates: true);
          if (!_active) return;
          await table
              .update({'result': null})
              .eq('user_id', userId)
              .eq('id', id);
          await store.markUploaded(id, removed: true);
        }
        if (!_active) return;
        if (results.isNotEmpty) {
          await table.upsert([
            for (final row in results)
              {
                'user_id': userId,
                'id': row['sync_id'],
                'result': {
                  for (final key in [
                    'snapshot',
                    'responses',
                    'mode',
                    'started_at',
                    'ended_at',
                    'elapsed_ms',
                  ])
                    key: row[key],
                },
              },
          ], ignoreDuplicates: true);
          for (final row in results) {
            await store.markUploaded(row['sync_id'] as String);
          }
        }
      }

      var cursor = '';
      while (_active) {
        final rows = await table
            .select('id,result')
            .eq('user_id', userId)
            .gt('id', cursor)
            .order('id')
            .limit(50);
        if (rows.isEmpty) break;
        for (final row in rows) {
          if (!_active) return;
          cursor = row['id'] as String;
          if (await store.mergeResult(
            cursor,
            row['result'] as Map<String, dynamic>?,
          ))
            changed = true;
        }
      }
      failed = false;
    } catch (_) {
      failed = true;
    } finally {
      if (changed) revision++;
      busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _timer.cancel();
    store.onCompletion = null;
    super.dispose();
  }
}

class PracticeSyncScope extends InheritedNotifier<PracticeSync> {
  const PracticeSyncScope({
    super.key,
    required this.client,
    required this.guest,
    required super.notifier,
    required super.child,
  });

  final SupabaseClient client;

  final SqlitePracticeStore guest;

  Future<void> signInWithGoogle() async {
    final launched = await client.auth.signInWithOAuth(
      OAuthProvider.google,
      authScreenLaunchMode: LaunchMode.externalApplication,
      redirectTo: kIsWeb ? Uri.base.origin : 'hiredrill://auth/callback',
    );
    if (!launched) throw StateError('Google OAuth did not open.');
  }

  static PracticeSyncScope? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PracticeSyncScope>();
}

class PracticeSyncPanel extends StatefulWidget {
  const PracticeSyncPanel({super.key});

  @override
  State<PracticeSyncPanel> createState() => _PracticeSyncPanelState();
}

class _PracticeSyncPanelState extends State<PracticeSyncPanel> {
  bool _working = false;
  bool _failed = false;

  Future<void> _auth(PracticeSyncScope scope) async {
    setState(() {
      _working = true;
      _failed = false;
    });
    try {
      if (scope.notifier == null) {
        await scope.signInWithGoogle();
      } else {
        await scope.client.auth.signOut(scope: SignOutScope.local);
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _import(PracticeSyncScope scope) async {
    setState(() {
      _working = true;
      _failed = false;
    });
    final sync = scope.notifier!;
    try {
      await sync.store.importGuestResults(scope.guest);
      sync.revision++;
      await sync.refresh();
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = PracticeSyncScope.of(context);
    if (scope == null) return const SizedBox.shrink();
    final sync = scope.notifier;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        if (sync == null)
          const Text(
            'Masuk untuk sinkronkan latihan baru antara HP dan web. Progres tamu tetap tersimpan di perangkat ini.',
          )
        else ...[
          Text(
            sync.busy
                ? 'Menyinkronkan progres…'
                : sync.failed
                ? 'Sinkronisasi tertunda. Progres tetap tersimpan di perangkat.'
                : 'Progres akun tersinkron. Latihan bisa dilanjutkan offline.',
          ),
          OutlinedButton(
            onPressed: sync.busy ? null : sync.refresh,
            child: const Text('Sinkronkan sekarang'),
          ),
          TextButton(
            onPressed: sync.busy || _working ? null : () => _import(scope),
            child: const Text('Salin progres tamu ke akun ini'),
          ),
        ],
        if (_failed)
          const Text('Akun belum bisa diakses. Coba lagi saat online.'),
        TextButton(
          onPressed: _working ? null : () => _auth(scope),
          child: Text(
            sync == null ? 'Masuk dengan Google' : 'Keluar dari akun',
          ),
        ),
      ],
    );
  }
}
