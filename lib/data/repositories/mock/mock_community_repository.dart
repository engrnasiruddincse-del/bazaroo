import '../../../core/storage/local_storage.dart';
import '../../mock_data/mock_posts.dart';
import '../../models/post.dart';
import '../interfaces/community_repository.dart';

class MockCommunityRepository implements CommunityRepository {
  MockCommunityRepository(this._storage);
  final LocalStorage _storage;

  List<Post> _load() {
    final raw = _storage.getJson(LocalStorage.kPosts);
    if (raw is! List) return seedPosts();
    final saved = raw
        .map((e) => Post.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    // Demo posts added by an app update join the ones already saved.
    final ids = saved.map((p) => p.id).toSet();
    return [...saved, ...seedPosts().where((p) => !ids.contains(p.id))];
  }

  Future<void> _save(List<Post> posts) => _storage.setJson(
      LocalStorage.kPosts, posts.map((p) => p.toJson()).toList());

  @override
  Future<List<Post>> fetchPosts() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return _load()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<void> savePost(Post post) async {
    final list = _load();
    final i = list.indexWhere((p) => p.id == post.id);
    i < 0 ? list.insert(0, post) : list[i] = post;
    await _save(list);
  }

  @override
  Future<void> deletePost(String postId) =>
      _save(_load()..removeWhere((p) => p.id == postId));

  @override
  Set<String> followedAuthors() =>
      _storage.getStringList(LocalStorage.kFollowedAuthors).toSet();

  @override
  Future<void> setFollowedAuthors(Set<String> ids) =>
      _storage.setStringList(LocalStorage.kFollowedAuthors, ids.toList());

  @override
  Set<String> hiddenPosts() =>
      _storage.getStringList(LocalStorage.kHiddenPosts).toSet();

  @override
  Future<void> setHiddenPosts(Set<String> ids) =>
      _storage.setStringList(LocalStorage.kHiddenPosts, ids.toList());
}
