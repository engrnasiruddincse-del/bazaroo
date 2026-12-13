import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/repository_providers.dart';

class FavoritesController extends Notifier<Set<String>> {
  @override
  Set<String> build() => ref.read(favoritesRepositoryProvider).load();

  /// Returns true if the product is now a favourite.
  bool toggle(String productId) {
    final next = {...state};
    final added = next.add(productId);
    if (!added) next.remove(productId);
    state = next;
    ref.read(favoritesRepositoryProvider).save(next);
    return added;
  }
}

final favoritesControllerProvider =
    NotifierProvider<FavoritesController, Set<String>>(FavoritesController.new);
