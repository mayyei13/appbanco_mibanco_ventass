import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'operador_nav_item.dart';

/// Estado de navegación indexada del shell del Operador (sidebar + IndexedStack).
class OperadorNavNotifier extends StateNotifier<int> {
  OperadorNavNotifier() : super(OperadorNavItem.cartera.tabIndex);

  void selectTab(int index) {
    if (index < 0 || index >= OperadorNavItem.ordered.length) return;
    if (state == index) return;
    state = index;
  }

  void selectItem(OperadorNavItem item) => selectTab(item.tabIndex);

  OperadorNavItem get currentItem => OperadorNavItem.fromIndex(state);
}

final operadorNavProvider =
    StateNotifierProvider<OperadorNavNotifier, int>((ref) {
  return OperadorNavNotifier();
});
