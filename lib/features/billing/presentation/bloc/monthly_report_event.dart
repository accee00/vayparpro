part of 'monthly_report_bloc.dart';

sealed class MonthlyReportEvent extends Equatable {
  const MonthlyReportEvent();

  @override
  List<Object?> get props => [];
}

final class LoadMonthlyReport extends MonthlyReportEvent {
  const LoadMonthlyReport(this.month);

  final DateTime month;

  @override
  List<Object?> get props => [month];
}
