import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:sembast/sembast.dart';

import 'store.dart';
import 'db_io.dart' if (dart.library.js_interop) 'db_web.dart';

abstract interface class HouseholdRepository {
  Future<String?> read();
  Future<void> save(String data);
}

class DeviceRepository implements HouseholdRepository {
  final Database db;
  DeviceRepository(this.db);
  static Future<DeviceRepository> open() async =>
      DeviceRepository(await openLocal());
  final record = StoreRef<String, String>.main().record('foyer');
  String? _last;
  @override
  Future<String?> read() async => _last = await record.get(db);
  @override
  Future<void> save(String data) async {
    await db.transaction((txn) async {
      if (await record.get(txn) != _last) {
        throw StateError('Modifié dans un autre onglet');
      }
      await record.put(txn, data);
    });
    _last = data;
  }
}

// Un seul document atomique pour les soldes, justificatifs et clés de réessai.
// Les écritures asynchrones sont ordonnées, même lors d’une navigation rapide.
class Session {
  final HouseholdRepository? repository;
  final Clock clock;
  Kitchen? personal, draft, example;
  String mode = 'welcome';
  final error = ValueNotifier<bool>(false);
  Future<void> _queue = Future.value();
  Session({this.repository, this.clock = DateTime.now});
  static Future<Session> load(
    HouseholdRepository repo, {
    Clock clock = DateTime.now,
  }) async {
    final session = Session(repository: repo, clock: clock);
    final raw = await repo.read();
    if (raw != null) {
      final data = jsonDecode(raw);
      Kitchen? read(String key) =>
          data[key] == null ? null : restore(data[key], clock: clock);
      session
        ..personal = read('personal')
        ..draft = read('draft')
        ..example = read('example')
        ..mode = data['mode'];
      for (final k in [session.personal, session.example, session.draft]) {
        k?.addListener(session.save);
      }
    }
    return session;
  }

  Kitchen? get active => mode == 'personal'
      ? personal
      : mode == 'example'
      ? example
      : null;
  Kitchen begin() {
    if (active == null) mode = 'setup';
    if (draft != null) {
      save();
      return draft!;
    }
    final k = Kitchen(clock: clock)..addListener(save);
    k.prefs.excluded.clear();
    draft = k;
    save();
    return k;
  }

  Kitchen demo() {
    example ??= Kitchen.example(clock: clock)..addListener(save);
    return example!;
  }

  void use(Kitchen k) {
    if (k.demo) {
      example = k;
      mode = 'example';
    } else {
      if (personal != k) personal?.removeListener(save);
      personal = k;
      if (draft == k) draft = null;
      mode = 'personal';
    }
    save();
  }

  void save() {
    if (repository == null) return;
    final data = jsonEncode({
      'mode': mode,
      'personal': personal?.snapshot(),
      'draft': draft?.snapshot(),
      'example': example?.snapshot(),
    });
    _queue = _queue.then((_) async {
      try {
        await repository!.save(data);
        error.value = false;
      } catch (_) {
        error.value = true;
      }
    });
  }

  Future<bool> flush() async {
    await _queue;
    return !error.value;
  }
}
