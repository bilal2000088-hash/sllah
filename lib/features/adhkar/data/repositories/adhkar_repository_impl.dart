import '../../domain/entities/dhikr_category.dart';
import '../../domain/repositories/adhkar_repository.dart';
import '../datasources/adhkar_local_datasource.dart';
import '../datasources/adhkar_progress_datasource.dart';

class AdhkarRepositoryImpl implements AdhkarRepository {
  AdhkarRepositoryImpl(this._local, this._progress);

  final AdhkarLocalDatasource _local;
  final AdhkarProgressDatasource _progress;
  Map<String, int>? _cache;

  Future<Map<String, int>> _getCache() async {
    if (_cache != null) return _cache!;
    _cache = await _progress.load();
    return _cache!;
  }

  @override
  Future<List<DhikrCategory>> getCategories() => _local.loadAll();

  @override
  Future<DhikrCategory?> getCategory(String categoryId) async {
    final list = await getCategories();
    try {
      return list.firstWhere((c) => c.id == categoryId);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> saveRemainingCount(String dhikrId, int remaining) async {
    final cache = await _getCache();
    cache[dhikrId] = remaining;
    await _progress.save(cache);
  }

  @override
  Future<int?> getRemainingCount(String dhikrId) async {
    final cache = await _getCache();
    return cache[dhikrId];
  }

  @override
  Future<Map<String, int>> getAllProgress() => _getCache();
}
