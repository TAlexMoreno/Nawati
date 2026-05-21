import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nawati/objectbox.g.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

class ObjectboxDb {
  late final Store store;
  ObjectboxDb._create(this.store);
  static Future<ObjectboxDb> create() async {
    final appDir = await getApplicationDocumentsDirectory();
    final store = await openStore(directory: p.join(appDir.path, 'nawati_obx'));
    return ObjectboxDb._create(store);
  }
}

final objectboxDbProvider = Provider<ObjectboxDb>((ref) {
  throw UnimplementedError("ObjectboxDb must be overriden on main.dart");
});
