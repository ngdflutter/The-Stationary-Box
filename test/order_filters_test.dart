import 'package:active_ecommerce_flutter/helpers/order_filters.dart';
import 'package:flutter_test/flutter_test.dart';

class O {
  O(this.code, this.date, this.grand_total, this.payment_type);
  final String code;
  final String date;
  final String grand_total;
  final String payment_type;
  @override
  String toString() => code;
}

void main() {
  final now = DateTime(2026, 12, 11);
  // As the server sends them: newest first, "dd-MM-yyyy", "₹x,xxx.xx".
  final orders = [
    O('20261211-161939', '11-12-2026', '₹2,099.00', 'cash_on_delivery'),
    O('20261211-160646', '11-12-2026', '₹750.00', 'cash_on_delivery'),
    O('20261128-101010', '28-11-2026', '₹12,500.00', 'razorpay'),
    O('20260905-090909', '05-09-2026', '₹4,999.00', 'razorpay'),
    O('20251220-080808', '20-12-2025', '₹6,000.00', 'cash_on_delivery'),
  ];
  List<String> codes(OrderFilters f) =>
      f.apply(orders, now: now).map((o) => o.code).toList();

  test('default keeps the server order', () {
    expect(codes(const OrderFilters()), orders.map((o) => o.code).toList());
    expect(const OrderFilters().needsAllOrders, isFalse);
  });

  test('date ranges', () {
    expect(codes(const OrderFilters(dateRange: OrderDateRange.last7Days)),
        ['20261211-161939', '20261211-160646']);
    expect(codes(const OrderFilters(dateRange: OrderDateRange.last30Days)),
        ['20261211-161939', '20261211-160646', '20261128-101010']);
    expect(codes(const OrderFilters(dateRange: OrderDateRange.last3Months)),
        ['20261211-161939', '20261211-160646', '20261128-101010']);
    expect(codes(const OrderFilters(dateRange: OrderDateRange.thisYear)).length,
        4);
  });

  test('amount ranges', () {
    expect(codes(const OrderFilters(amountRange: OrderAmountRange.under1000)),
        ['20261211-160646']);
    expect(
        codes(const OrderFilters(
            amountRange: OrderAmountRange.from1000To5000)),
        ['20261211-161939', '20260905-090909']);
    expect(codes(const OrderFilters(amountRange: OrderAmountRange.above10000)),
        ['20261128-101010']);
  });

  test('sorting', () {
    expect(codes(const OrderFilters(sort: OrderSort.amountHigh)).first,
        '20261128-101010');
    expect(codes(const OrderFilters(sort: OrderSort.amountLow)).first,
        '20261211-160646');
    expect(codes(const OrderFilters(sort: OrderSort.oldest)),
        ['20251220-080808', '20260905-090909', '20261128-101010',
         '20261211-160646', '20261211-161939']);
  });

  test('payment method and order-number search combine', () {
    expect(
        codes(const OrderFilters(paymentType: 'razorpay', search: '0905')),
        ['20260905-090909']);
    expect(OrderFilters.paymentLabel('cash_on_delivery'), 'Cash on delivery');
  });

  test('parsing', () {
    expect(OrderFilters.parseAmount('₹2,099.00'), 2099.0);
    expect(OrderFilters.parseOrderDate('11-12-2026'), DateTime(2026, 12, 11));
    expect(OrderFilters.parseOrderDate('2026-12-11'), DateTime(2026, 12, 11));
    expect(OrderFilters.parseOrderDate('rubbish'), isNull);
  });
}
