// Cible de recette Web autonome, exécutée dans une vraie origine de navigateur.
// N’ouvre jamais la base de l’application.
import 'dart:js_interop';

import 'package:sembast_web/sembast_web.dart';
import 'package:debber/store.dart';
import 'package:debber/repository.dart';
import 'package:debber/main.dart';
import 'package:material_ui/material_ui.dart';

@JS('document.documentElement.setAttribute')
external void marker(JSString name, JSString value);
void check(bool ok, String message) {
  if (!ok) throw StateError(message);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final name = 'debber-test-${newId()}';
  try {
    final db = await databaseFactoryWeb.openDatabase(name);
    final app = await Session.load(DeviceRepository(db));
    final k = app.begin();
    app.use(k);
    final token = k.purchaseId;
    final item = Lot('Tomates', 500, paid: 80);
    check(k.purchase([item], token) == Outcome.applied, 'achat');
    final scanned = Lot(
      'TOMATE',
      100,
      barcode: '1234567890128',
      purchased: true,
    );
    check(k.addStock([scanned], 'scan') == Outcome.applied, 'association');
    check(
      k.addStock([Lot('123', 10)], 'invalid') == Outcome.invalid,
      'validation',
    );
    check(await app.flush(), 'sauvegarde');
    await db.close();
    final reopened = await databaseFactoryWeb.openDatabase(name);
    final session = await Session.load(DeviceRepository(reopened));
    check(session.active!.available('Tomates') == 600, 'stock');
    check(
      session.active!.purchase([item], token) == Outcome.duplicate,
      'doublon',
    );
    check(session.active!.expenses.first.paid == 80, 'dépense');
    final restored = session.active!;
    check(
      restored.stock.length == 2 &&
          restored.groupsFor(query: 'tomate').length == 1,
      'lots',
    );
    check(
      restored.lookup('1234567890128', CodeKind.gtin)?.productId == 'tomato',
      'association locale',
    );
    check(restored.partial && restored.expenses.length == 2, 'prix en attente');
    await reopened.close();
    await databaseFactoryWeb.deleteDatabase(name);
    final preview = Session(clock: () => DateTime(2027, 1, 25, 10));
    preview.use(preview.demo());
    runApp(Debber(session: preview));
    await WidgetsBinding.instance.endOfFrame;
    marker('data-debber-test'.toJS, 'ok'.toJS);
  } catch (e) {
    marker('data-debber-test'.toJS, 'erreur · $e'.toJS);
    rethrow;
  }
}
