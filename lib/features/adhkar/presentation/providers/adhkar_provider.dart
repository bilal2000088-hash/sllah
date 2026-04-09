import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../shared/providers/shared_preferences_provider.dart';
import '../../data/datasources/adhkar_local_datasource.dart';
import '../../data/datasources/adhkar_progress_datasource.dart';
import '../../data/repositories/adhkar_repository_impl.dart';
import '../../domain/entities/dhikr_category.dart';
import '../../domain/repositories/adhkar_repository.dart';

final adhkarLocalDatasourceProvider = Provider<AdhkarLocalDatasource>((ref) {
  return AdhkarLocalDatasource();
});

final adhkarProgressDatasourceProvider = Provider<AdhkarProgressDatasource>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return AdhkarProgressDatasource(prefs);
});

final adhkarRepositoryProvider = Provider<AdhkarRepository>((ref) {
  final local = ref.watch(adhkarLocalDatasourceProvider);
  final progress = ref.watch(adhkarProgressDatasourceProvider);
  return AdhkarRepositoryImpl(local, progress);
});

/// Loaded once per screen; used to pass initial remaining count to each [DhikrCard].
final adhkarProgressMapProvider = FutureProvider<Map<String, int>>((ref) {
  final repo = ref.watch(adhkarRepositoryProvider);
  return repo.getAllProgress();
});

final adhkarCategoriesProvider = FutureProvider<List<DhikrCategory>>((ref) {
  final repo = ref.watch(adhkarRepositoryProvider);
  return repo.getCategories();
});

final adhkarCategoryProvider =
    FutureProvider.family<DhikrCategory?, String>((ref, categoryId) async {
  final repo = ref.watch(adhkarRepositoryProvider);
  return repo.getCategory(categoryId);
});
