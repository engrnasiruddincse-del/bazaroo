import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../core/storage/local_storage.dart';
import '../../data/models/post.dart';
import '../../data/repositories/interfaces/community_repository.dart';
import '../../data/repositories/repository_providers.dart';
import '../authentication/auth_controller.dart';
import '../location/location_controller.dart';

class CommunityController extends AsyncNotifier<List<Post>> {
  CommunityRepository get _repo => ref.read(communityRepositoryProvider);

  @override
  Future<List<Post>> build() async {
    final posts = await _repo.fetchPosts();
    final hidden = _repo.hiddenPosts();
    return posts.where((p) => !hidden.contains(p.id)).toList();
  }

  List<Post> get _current => state.asData?.value ?? const [];

  Future<void> publish({
    required String text,
    required PostType type,
    String image = '',
    String? productId,
  }) async {
    final user = ref.read(authControllerProvider);
    final loc = ref.read(locationControllerProvider).location;
    final now = DateTime.now();
    final post = Post(
      id: 'w${now.microsecondsSinceEpoch}',
      authorId: AppConstants.currentUserId,
      authorName: user?.name ?? 'আপনি',
      authorAvatar: user?.avatarUrl ?? '',
      area: loc?.area ?? loc?.upazila ?? '',
      district: loc?.district ?? '',
      text: text.trim(),
      type: type,
      image: image,
      productId: productId,
      createdAt: now,
    );
    await _repo.savePost(post);
    state = AsyncData([post, ..._current]);
  }

  Future<void> toggleLike(Post p) => _update(p.copyWith(
      likedByMe: !p.likedByMe, likes: p.likes + (p.likedByMe ? -1 : 1)));

  Future<void> comment(Post p, String text) {
    final now = DateTime.now();
    return _update(p.copyWith(comments: [
      ...p.comments,
      PostComment(
        id: 'c${now.microsecondsSinceEpoch}',
        authorId: AppConstants.currentUserId,
        authorAvatar: ref.read(authControllerProvider)?.avatarUrl ?? '',
        authorName: ref.read(authControllerProvider)?.name ?? 'আপনি',
        text: text.trim(),
        createdAt: now,
      ),
    ]));
  }

  Future<void> _update(Post post) async {
    state = AsyncData(
        [for (final p in _current) p.id == post.id ? post : p]);
    await _repo.savePost(post);
  }

  Future<void> delete(String id) async {
    await _repo.deletePost(id);
    _drop(id);
  }

  Future<void> hide(String id) async {
    await _repo.setHiddenPosts({..._repo.hiddenPosts(), id});
    _drop(id);
  }

  void _drop(String id) =>
      state = AsyncData(_current.where((p) => p.id != id).toList());
}

final communityControllerProvider =
    AsyncNotifierProvider<CommunityController, List<Post>>(
        CommunityController.new);

final postByIdProvider = Provider.family<Post?, String>((ref, id) => ref
    .watch(communityControllerProvider)
    .asData
    ?.value
    .where((p) => p.id == id)
    .firstOrNull);

class FollowsController extends Notifier<Set<String>> {
  @override
  Set<String> build() =>
      ref.watch(communityRepositoryProvider).followedAuthors();

  Future<void> toggle(String authorId) async {
    state = state.contains(authorId)
        ? ({...state}..remove(authorId))
        : {...state, authorId};
    await ref.read(communityRepositoryProvider).setFollowedAuthors(state);
  }
}

final followsControllerProvider =
    NotifierProvider<FollowsController, Set<String>>(FollowsController.new);

final postsByAuthorProvider = Provider.family<List<Post>, String>((ref, id) =>
    (ref.watch(communityControllerProvider).asData?.value ?? const [])
        .where((p) => p.authorId == id)
        .toList());

/// The user's own profile cover photo (local file path).
class CoverPhotoController extends Notifier<String> {
  @override
  String build() =>
      ref.watch(localStorageProvider).getString(LocalStorage.kCoverPhoto) ?? '';

  Future<void> set(String path) async {
    state = path;
    await ref
        .read(localStorageProvider)
        .setString(LocalStorage.kCoverPhoto, path);
  }
}

final coverPhotoProvider =
    NotifierProvider<CoverPhotoController, String>(CoverPhotoController.new);
