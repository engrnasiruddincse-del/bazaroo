import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/local_storage.dart';
import '../../data/repositories/repository_providers.dart';

class RecentSearchesController extends Notifier<List<String>> {
  LocalStorage get _storage => ref.read(localStorageProvider);

  @override
  List<String> build() => _storage.getStringList(LocalStorage.kRecentSearches);

  void add(String query) {
    final q = query.trim();
    if (q.isEmpty) return;
    state = [q, ...state.where((e) => e != q)].take(8).toList();
    _storage.setStringList(LocalStorage.kRecentSearches, state);
  }

  void remove(String query) {
    state = state.where((e) => e != query).toList();
    _storage.setStringList(LocalStorage.kRecentSearches, state);
  }

  void clear() {
    state = [];
    _storage.setStringList(LocalStorage.kRecentSearches, state);
  }
}

final recentSearchesProvider =
    NotifierProvider<RecentSearchesController, List<String>>(
        RecentSearchesController.new);
