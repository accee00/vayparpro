part of 'monthly_report_bloc.dart';

enum MonthlyReportStatus { initial, loading, loaded, failure }

class DailySalesSummary extends Equatable {
  const DailySalesSummary({
    required this.date,
    required this.total,
    required this.billCount,
  });

  final DateTime date;
  final double total;
  final int billCount;

  @override
  List<Object?> get props => [date, total, billCount];
}

class TopItemSummary extends Equatable {
  const TopItemSummary({
    required this.name,
    required this.quantity,
    required this.unitSymbol,
    required this.revenue,
  });

  final String name;
  final double quantity;
  final String unitSymbol;
  final double revenue;

  @override
  List<Object?> get props => [name, quantity, unitSymbol, revenue];
}

class MonthlyReportState extends Equatable {
  const MonthlyReportState({
    this.status = MonthlyReportStatus.initial,
    required this.month,
    this.bills = const [],
    this.errorMessage,
  });

  final MonthlyReportStatus status;
  final DateTime month;
  final List<Bill> bills;
  final String? errorMessage;

  List<Bill> get completedBills =>
      bills.where((b) => !b.isCancelled).toList(growable: false);

  List<Bill> get cancelledBills =>
      bills.where((b) => b.isCancelled).toList(growable: false);

  double get totalSales =>
      completedBills.fold<double>(0, (sum, b) => sum + b.total);

  double get cashTotal =>
      completedBills.fold<double>(0, (sum, b) => sum + b.cashAmount);

  double get upiTotal =>
      completedBills.fold<double>(0, (sum, b) => sum + b.upiAmount);

  double get udhaarTotal =>
      completedBills.fold<double>(0, (sum, b) => sum + b.udhaarAmount);

  double get cancelledTotal =>
      cancelledBills.fold<double>(0, (sum, b) => sum + b.total);

  double get avgBill =>
      completedBills.isEmpty ? 0 : totalSales / completedBills.length;

  List<DailySalesSummary> get dailyBreakdown {
    final byDay = <DateTime, (double total, int count)>{};
    for (final b in completedBills) {
      final key = DateTime(b.createdAt.year, b.createdAt.month, b.createdAt.day);
      final prev = byDay[key] ?? (0.0, 0);
      byDay[key] = (prev.$1 + b.total, prev.$2 + 1);
    }
    final list = [
      for (final e in byDay.entries)
        DailySalesSummary(date: e.key, total: e.value.$1, billCount: e.value.$2),
    ];
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  List<TopItemSummary> get topItems {
    final map = <String, (String name, double qty, String unit, double rev)>{};
    for (final b in completedBills) {
      for (final item in b.items) {
        final key = item.productId.isNotEmpty ? item.productId : item.name;
        final prev = map[key];
        if (prev == null) {
          map[key] = (item.name, item.quantity, item.unit.symbol, item.lineTotal);
        } else {
          map[key] = (
            prev.$1,
            prev.$2 + item.quantity,
            prev.$3,
            prev.$4 + item.lineTotal,
          );
        }
      }
    }
    final list = [
      for (final v in map.values)
        TopItemSummary(
          name: v.$1,
          quantity: v.$2,
          unitSymbol: v.$3,
          revenue: v.$4,
        ),
    ];
    list.sort((a, b) => b.revenue.compareTo(a.revenue));
    return list.take(5).toList();
  }

  MonthlyReportState copyWith({
    MonthlyReportStatus? status,
    DateTime? month,
    List<Bill>? bills,
    String? errorMessage,
    bool clearError = false,
  }) {
    return MonthlyReportState(
      status: status ?? this.status,
      month: month ?? this.month,
      bills: bills ?? this.bills,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [status, month, bills, errorMessage];
}
