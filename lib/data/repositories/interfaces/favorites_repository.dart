abstract class FavoritesRepository {
  Set<String> load();
  Future<void> save(Set<String> ids);
}
