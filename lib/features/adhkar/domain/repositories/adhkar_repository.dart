import '../entities/dhikr_category.dart';

abstract class AdhkarRepository {
  Future<List<DhikrCategory>> getCategories();
  Future<DhikrCategory?> getCategory(String categoryId);
  Future<void> saveRemainingCount(String dhikrId, int remaining);
  Future<int?> getRemainingCount(String dhikrId);
  Future<Map<String, int>> getAllProgress();
}
