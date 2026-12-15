import '../../models/post.dart';

abstract class CommunityRepository {
  Future<List<Post>> fetchPosts();
  Future<void> savePost(Post post);
  Future<void> deletePost(String postId);

  Set<String> followedAuthors();
  Future<void> setFollowedAuthors(Set<String> ids);

  /// Posts the user has hidden or reported.
  Set<String> hiddenPosts();
  Future<void> setHiddenPosts(Set<String> ids);
}
