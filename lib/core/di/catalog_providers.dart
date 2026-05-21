import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nawati/core/local_db/objectbox_db.dart';
import 'package:nawati/features/catalog/domain/repos/i_product_repository.dart';
import 'package:nawati/features/catalog/domain/repos/objectbox_catalog_repository.dart';

final catalogRepositoryProvider = Provider<ICatalogRepository>((ref) {
  final objectBox = ref.watch(objectboxDbProvider);
  return ObjectboxCatalogRepository(objectBox);
});
