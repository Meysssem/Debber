import 'package:sembast/sembast_io.dart';

import 'package:path_provider/path_provider.dart';

Future<Database> openLocal() async {
  final directory = await getApplicationSupportDirectory();
  return databaseFactoryIo.openDatabase('${directory.path}/debber.db');
}
