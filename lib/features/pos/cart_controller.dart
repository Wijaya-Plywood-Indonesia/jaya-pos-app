import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/bill_repository.dart';
import '../../data/models.dart';
import '../../data/order_models.dart';
import '../session/session_controller.dart';

class CartState {
  const CartState({
    this.lines = const [],
    this.type = OrderType.dineIn,
    this.tableId,
    this.customerName = '',
    this.discount,
  });

  final List<CartLine> lines;
  final OrderType type;
  final int? tableId;
  final String customerName;
  final AppliedDiscount? discount;

  bool get isEmpty => lines.isEmpty;

  /// Jumlah porsi (bukan jumlah baris).
  int get count => lines.fold(0, (s, l) => s + l.qty);

  CartState copyWith({
    List<CartLine>? lines,
    OrderType? type,
    int? tableId,
    bool clearTable = false,
    String? customerName,
    AppliedDiscount? discount,
    bool clearDiscount = false,
  }) {
    return CartState(
      lines: lines ?? this.lines,
      type: type ?? this.type,
      tableId: clearTable ? null : (tableId ?? this.tableId),
      customerName: customerName ?? this.customerName,
      discount: clearDiscount ? null : (discount ?? this.discount),
    );
  }
}

final cartProvider = NotifierProvider<CartController, CartState>(CartController.new);

/// Potongan diskon saat ini. [bad] terisi bila syarat minimal belanjanya belum terpenuhi.
final cartDiscountProvider = Provider<({int amount, String? bad})>((ref) {
  final cart = ref.watch(cartProvider);
  final subtotal = cart.lines.fold<int>(0, (s, l) => s + l.lineTotal);

  return cart.discount?.amountFor(subtotal) ?? (amount: 0, bad: null);
});

/// Rincian tagihan pesanan aktif, dihitung dari pengaturan pajak, service,
/// dan pembulatan cafe.
final cartTotalsProvider = Provider<OrderTotals>((ref) {
  final cart = ref.watch(cartProvider);
  final cafe = ref.watch(sessionProvider.select((s) => s.value?.cafe));

  final discount = ref.watch(cartDiscountProvider);

  return OrderTotals.forCart(cart.lines, cafe, discount: discount.amount);
});

class CartController extends Notifier<CartState> {
  @override
  CartState build() {
    // Ganti akun atau keluar: pesanan yang belum dibayar tidak ikut terbawa
    ref.watch(sessionProvider.select((s) => s.value?.user?.id));

    return const CartState();
  }

  void add(CartLine line) {
    final lines = [...state.lines];
    final i = lines.indexWhere((l) => l.key == line.key);

    if (i >= 0) {
      lines[i] = lines[i].copyWith(qty: lines[i].qty + line.qty);
    } else {
      lines.add(line);
    }

    state = state.copyWith(lines: lines);
  }

  /// [qty] <= 0 menghapus baris.
  void setQty(String key, int qty) {
    final lines = [...state.lines];
    final i = lines.indexWhere((l) => l.key == key);
    if (i < 0) return;

    if (qty <= 0) {
      lines.removeAt(i);
    } else {
      lines[i] = lines[i].copyWith(qty: qty);
    }

    state = state.copyWith(lines: lines);
  }

  void setType(OrderType type) => state = state.copyWith(type: type);

  void setTable(int? id) {
    state = id == null ? state.copyWith(clearTable: true) : state.copyWith(tableId: id);
  }

  void setDiscount(AppliedDiscount? discount) {
    state = discount == null ? state.copyWith(clearDiscount: true) : state.copyWith(discount: discount);
  }

  void setName(String name) => state = state.copyWith(customerName: name);

  MenuData? _menu;

  /// Samakan harga di pesanan dengan menu terbaru dari server (harga menu atau opsi yang diubah di web).
  void syncWith(MenuData data) {
    _menu = data;
    _reprice();
  }

  void _reprice() {
    final data = _menu;
    if (data == null || state.lines.isEmpty) return;

    final products = {for (final p in data.products) p.id: p};
    final options = {
      for (final g in data.optionGroups)
        for (final o in g.options) o.id: o,
    };

    var changed = false;

    final lines = state.lines.map((l) {
      final p = products[l.productId];
      if (p == null) return l;

      final opts = l.options.map((o) {
        final fresh = options[o.optionId];
        if (fresh == null) return o;
        if (fresh.extraPrice == o.extraPrice && fresh.name == o.name) return o;

        changed = true;
        return SelectedOption(optionId: o.optionId, name: fresh.name, extraPrice: fresh.extraPrice);
      }).toList();

      if (p.price == l.basePrice && p.name == l.name && !changed) return l;

      changed = true;
      return CartLine(
        productId: l.productId,
        name: p.name,
        basePrice: p.price,
        qty: l.qty,
        options: opts,
        note: l.note,
      );
    }).toList();

    if (changed) state = state.copyWith(lines: lines);
  }

  /// Buka bill tersimpan: pesanan aktif diganti persis dengan isi bill (tidak digabung).
  /// Pemanggil menyimpan dulu pesanan aktif yang belum kosong sebagai bill baru.
  void restore(SavedBill bill) {
    state = CartState(
      lines: [...bill.lines],
      type: bill.type,
      tableId: bill.tableId,
      customerName: bill.customerName ?? '',
      discount: bill.discount,
    );
    _reprice();
  }

  /// Kosongkan pesanan. Jenis pesanan (Dine In / Take Away) tetap dipertahankan.
  void clear() => state = CartState(type: state.type);
}
