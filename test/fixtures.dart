import 'package:debber/main.dart';
import 'package:debber/repository.dart';

DateTime monday() => DateTime(2026, 12, 14, 9);
Debber exampleApp() {
  final session = Session(clock: monday);
  session.use(session.demo());
  return Debber(session: session);
}
