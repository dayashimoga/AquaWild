import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/models/beverage_type.dart';

/// Offline-first preferences for pinned 1-tap favorite beverages and the active
/// beverage poured when long-pressing the Sanctuary companion vessel.
class BeveragePreferencesState {
  final List<String> favoriteIds;
  final String activePourBeverageId;

  const BeveragePreferencesState({
    this.favoriteIds = const ['pure_water'],
    this.activePourBeverageId = 'pure_water',
  });

  bool isFavorite(String beverageId) => favoriteIds.contains(beverageId);

  BeverageType get activePourBeverage =>
      BeverageType.findById(activePourBeverageId);

  /// Returns all beverages with pinned favorites prioritized cleanly at the
  /// front while keeping every catalog beverage uniquely listed once.
  List<BeverageType> orderedBeverages([List<BeverageType>? catalog]) {
    final source = catalog ?? BeverageType.allBeverages;
    final pinned = <BeverageType>[];
    final regular = <BeverageType>[];

    for (final bev in source) {
      if (favoriteIds.contains(bev.id)) {
        pinned.add(bev);
      } else {
        regular.add(bev);
      }
    }

    // Preserve explicit pin order among favorites when possible
    pinned.sort(
      (a, b) =>
          favoriteIds.indexOf(a.id).compareTo(favoriteIds.indexOf(b.id)),
    );
    return [...pinned, ...regular];
  }

  BeveragePreferencesState copyWith({
    List<String>? favoriteIds,
    String? activePourBeverageId,
  }) {
    return BeveragePreferencesState(
      favoriteIds: favoriteIds ?? this.favoriteIds,
      activePourBeverageId: activePourBeverageId ?? this.activePourBeverageId,
    );
  }
}

class BeveragePreferencesNotifier extends Notifier<BeveragePreferencesState> {
  static const String _favoritesKey = 'aquawild_favorite_beverages_v3';
  static const String _activePourKey = 'aquawild_active_pour_beverage_v3';

  @override
  BeveragePreferencesState build() {
    Future.microtask(_load);
    return const BeveragePreferencesState();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!ref.mounted) return;
      final savedFavorites = prefs.getStringList(_favoritesKey);
      final savedPourId = prefs.getString(_activePourKey);
      state = BeveragePreferencesState(
        favoriteIds: savedFavorites != null && savedFavorites.isNotEmpty
            ? List<String>.unmodifiable(savedFavorites)
            : const ['pure_water'],
        activePourBeverageId: savedPourId ?? 'pure_water',
      );
    } catch (_) {
      // Fall back cleanly to default offline state in headless/test targets
    }
  }

  Future<void> toggleFavorite(String beverageId) async {
    final current = List<String>.from(state.favoriteIds);
    if (current.contains(beverageId)) {
      current.remove(beverageId);
    } else {
      current.add(beverageId);
    }
    state = state.copyWith(favoriteIds: List<String>.unmodifiable(current));
    await _persistFavorites(current);
  }

  Future<void> setFavorite(String beverageId, bool pinned) async {
    final current = List<String>.from(state.favoriteIds);
    if (pinned) {
      if (!current.contains(beverageId)) {
        current.add(beverageId);
      }
    } else {
      current.remove(beverageId);
    }
    state = state.copyWith(favoriteIds: List<String>.unmodifiable(current));
    await _persistFavorites(current);
  }

  Future<void> setActivePourBeverage(String beverageId) async {
    if (state.activePourBeverageId == beverageId) return;
    state = state.copyWith(activePourBeverageId: beverageId);
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!ref.mounted) return;
      await prefs.setString(_activePourKey, beverageId);
    } catch (_) {}
  }

  Future<void> _persistFavorites(List<String> favorites) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!ref.mounted) return;
      await prefs.setStringList(_favoritesKey, favorites);
    } catch (_) {}
  }
}

final beveragePreferencesProvider =
    NotifierProvider<BeveragePreferencesNotifier, BeveragePreferencesState>(
  BeveragePreferencesNotifier.new,
);
