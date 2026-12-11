/// Filters and sorting for Purchase History, applied in the app to the
/// orders already loaded (the server only filters by payment and delivery
/// status, which are hidden for now).
library;

enum OrderSort { newest, oldest, amountHigh, amountLow }

enum OrderDateRange { all, last7Days, last30Days, last3Months, thisYear }

enum OrderAmountRange { any, under1000, from1000To5000, from5000To10000, above10000 }

class OrderFilters {
  const OrderFilters({
    this.sort = OrderSort.newest,
    this.dateRange = OrderDateRange.all,
    this.amountRange = OrderAmountRange.any,
    this.paymentType = '',
    this.search = '',
  });

  final OrderSort sort;
  final OrderDateRange dateRange;
  final OrderAmountRange amountRange;

  /// Raw payment_type from the server ('' = all).
  final String paymentType;

  /// Part of the order number.
  final String search;

  /// True when something narrows the list (sorting alone does not).
  bool get narrows =>
      dateRange != OrderDateRange.all ||
      amountRange != OrderAmountRange.any ||
      paymentType.isNotEmpty ||
      search.trim().isNotEmpty;

  bool get isDefault => !narrows && sort == OrderSort.newest;

  /// Anything other than the server's own order needs every page loaded.
  bool get needsAllOrders => !isDefault;

  OrderFilters copyWith({
    OrderSort? sort,
    OrderDateRange? dateRange,
    OrderAmountRange? amountRange,
    String? paymentType,
    String? search,
  }) =>
      OrderFilters(
        sort: sort ?? this.sort,
        dateRange: dateRange ?? this.dateRange,
        amountRange: amountRange ?? this.amountRange,
        paymentType: paymentType ?? this.paymentType,
        search: search ?? this.search,
      );

  /// The matching orders, sorted. [orders] items need `code`, `date`
  /// ("dd-MM-yyyy"), `grand_total` (e.g. "₹2,099.00") and `payment_type`.
  List<T> apply<T>(List<T> orders, {DateTime? now}) {
    final today = now ?? DateTime.now();
    final query = search.trim().toLowerCase();
    final result = <T>[];
    for (final order in orders) {
      final o = order as dynamic;
      if (query.isNotEmpty &&
          !('${o.code ?? ''}'.toLowerCase().contains(query))) {
        continue;
      }
      if (paymentType.isNotEmpty && '${o.payment_type ?? ''}' != paymentType) {
        continue;
      }
      if (dateRange != OrderDateRange.all) {
        final date = parseOrderDate(o.date);
        if (date == null || !_inDateRange(date, today)) continue;
      }
      if (amountRange != OrderAmountRange.any) {
        final amount = parseAmount(o.grand_total);
        if (amount == null || !_inAmountRange(amount)) continue;
      }
      result.add(order);
    }

    int byDate(T a, T b) {
      final da = parseOrderDate((a as dynamic).date);
      final db = parseOrderDate((b as dynamic).date);
      if (da == null && db == null) return 0;
      if (da == null) return 1;
      if (db == null) return -1;
      return da.compareTo(db);
    }

    int byAmount(T a, T b) =>
        (parseAmount((a as dynamic).grand_total) ?? 0)
            .compareTo(parseAmount((b as dynamic).grand_total) ?? 0);

    switch (sort) {
      case OrderSort.newest:
        // The server already lists newest first; keep its order (orders on
        // the same day keep their exact sequence).
        break;
      case OrderSort.oldest:
        // Reverse first so same-day orders are oldest first too.
        final reversed = result.reversed.toList();
        _stableSort(reversed, byDate);
        return reversed;
      case OrderSort.amountHigh:
        _stableSort(result, (a, b) => byAmount(b, a));
      case OrderSort.amountLow:
        _stableSort(result, byAmount);
    }
    return result;
  }

  bool _inDateRange(DateTime date, DateTime now) {
    final day = DateTime(now.year, now.month, now.day);
    switch (dateRange) {
      case OrderDateRange.all:
        return true;
      case OrderDateRange.last7Days:
        return !date.isBefore(day.subtract(const Duration(days: 6)));
      case OrderDateRange.last30Days:
        return !date.isBefore(day.subtract(const Duration(days: 29)));
      case OrderDateRange.last3Months:
        return !date.isBefore(DateTime(now.year, now.month - 3, now.day));
      case OrderDateRange.thisYear:
        return date.year == now.year;
    }
  }

  bool _inAmountRange(double amount) {
    switch (amountRange) {
      case OrderAmountRange.any:
        return true;
      case OrderAmountRange.under1000:
        return amount < 1000;
      case OrderAmountRange.from1000To5000:
        return amount >= 1000 && amount < 5000;
      case OrderAmountRange.from5000To10000:
        return amount >= 5000 && amount < 10000;
      case OrderAmountRange.above10000:
        return amount >= 10000;
    }
  }

  static void _stableSort<T>(List<T> list, int Function(T, T) compare) {
    final indexed = List.generate(list.length, (i) => (i, list[i]));
    indexed.sort((a, b) {
      final c = compare(a.$2, b.$2);
      return c != 0 ? c : a.$1.compareTo(b.$1);
    });
    for (var i = 0; i < list.length; i++) {
      list[i] = indexed[i].$2;
    }
  }

  /// "11-12-2026" (day-month-year) -> DateTime. Also accepts "2026-12-11".
  static DateTime? parseOrderDate(dynamic value) {
    final text = '${value ?? ''}'.trim();
    final m = RegExp(r'^(\d{1,2})[-/](\d{1,2})[-/](\d{4})').firstMatch(text);
    if (m != null) {
      return DateTime(
          int.parse(m.group(3)!), int.parse(m.group(2)!), int.parse(m.group(1)!));
    }
    return DateTime.tryParse(text);
  }

  /// "₹2,099.00" -> 2099.0
  static double? parseAmount(dynamic value) {
    if (value is num) return value.toDouble();
    final digits = '${value ?? ''}'.replaceAll(RegExp(r'[^0-9.]'), '');
    return double.tryParse(digits);
  }

  // ------------------------------------------------------------ labels

  static String sortLabel(OrderSort s) => switch (s) {
        OrderSort.newest => 'Newest first',
        OrderSort.oldest => 'Oldest first',
        OrderSort.amountHigh => 'Amount: high to low',
        OrderSort.amountLow => 'Amount: low to high',
      };

  static String dateLabel(OrderDateRange d) => switch (d) {
        OrderDateRange.all => 'All time',
        OrderDateRange.last7Days => 'Last 7 days',
        OrderDateRange.last30Days => 'Last 30 days',
        OrderDateRange.last3Months => 'Last 3 months',
        OrderDateRange.thisYear => 'This year',
      };

  static String amountLabel(OrderAmountRange a) => switch (a) {
        OrderAmountRange.any => 'Any amount',
        OrderAmountRange.under1000 => 'Under ₹1,000',
        OrderAmountRange.from1000To5000 => '₹1,000 – ₹5,000',
        OrderAmountRange.from5000To10000 => '₹5,000 – ₹10,000',
        OrderAmountRange.above10000 => 'Above ₹10,000',
      };

  /// "cash_on_delivery" -> "Cash on delivery"
  static String paymentLabel(String type) {
    if (type.isEmpty) return 'All methods';
    final words = type.replaceAll('_', ' ').trim();
    if (words.isEmpty) return type;
    return words[0].toUpperCase() + words.substring(1);
  }
}
