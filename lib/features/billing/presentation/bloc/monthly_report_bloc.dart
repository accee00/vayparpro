import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vayparpro/features/billing/domain/entities/bill.dart';
import 'package:vayparpro/features/billing/domain/usecases/get_bills_for_month_usecase.dart';

part 'monthly_report_event.dart';
part 'monthly_report_state.dart';

class MonthlyReportBloc extends Bloc<MonthlyReportEvent, MonthlyReportState> {
  MonthlyReportBloc({required this._getBillsForMonthUseCase})
    : super(
        MonthlyReportState(
          month: DateTime(DateTime.now().year, DateTime.now().month),
        ),
      ) {
    on<LoadMonthlyReport>(_onLoad);
  }

  final GetBillsForMonthUseCase _getBillsForMonthUseCase;

  Future<void> _onLoad(
    LoadMonthlyReport event,
    Emitter<MonthlyReportState> emit,
  ) async {
    final normalized = DateTime(event.month.year, event.month.month);
    emit(
      state.copyWith(
        status: MonthlyReportStatus.loading,
        month: normalized,
        clearError: true,
      ),
    );
    final result = await _getBillsForMonthUseCase(normalized);
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: MonthlyReportStatus.failure,
          errorMessage: failure.message,
        ),
      ),
      (bills) => emit(
        state.copyWith(
          status: MonthlyReportStatus.loaded,
          bills: bills,
          clearError: true,
        ),
      ),
    );
  }
}
