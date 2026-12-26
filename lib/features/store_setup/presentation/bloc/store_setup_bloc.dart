import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vayparpro/core/usecase/usecase.dart';
import 'package:vayparpro/features/store_setup/domain/entities/store_profile.dart';
import 'package:vayparpro/features/store_setup/domain/usecases/get_store_profile_usecase.dart';
import 'package:vayparpro/features/store_setup/domain/usecases/set_store_profile_usecase.dart';

part 'store_setup_event.dart';
part 'store_setup_state.dart';

class StoreBloc extends Bloc<StoreSetupEvent, StoreSetupState> {
  final SetStoreProfileUseCase _setStoreProfileUseCase;
  final GetStoreProfileUseCase _getStoreProfileUseCase;

  StoreBloc({
    required this._setStoreProfileUseCase,
    required this._getStoreProfileUseCase,
  }) : super(const StoreSetupState()) {
    on<SetupStoreProfile>(_onSetupStoreProfile);
    on<UpdateStoreProfile>(_onUpdateStoreProfile);
    on<GetCurrentStoreProfile>(_onGetStoreProfile);
    on<ResetStore>((_, emit) => emit(const StoreSetupState()));
  }

  Future<void> _onSetupStoreProfile(
    SetupStoreProfile event,
    Emitter<StoreSetupState> emit,
  ) => _saveStoreProfile(event.profile, emit);

  Future<void> _onUpdateStoreProfile(
    UpdateStoreProfile event,
    Emitter<StoreSetupState> emit,
  ) => _saveStoreProfile(event.profile, emit);

  Future<void> _saveStoreProfile(
    StoreProfile profile,
    Emitter<StoreSetupState> emit,
  ) async {
    emit(state.copyWith(status: StoreSetupStatus.loading, clearError: true));
    final result = await _setStoreProfileUseCase(profile);
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: StoreSetupStatus.failure,
          errorMessage: failure.message,
        ),
      ),
      (saved) => emit(
        state.copyWith(status: StoreSetupStatus.success, profile: saved),
      ),
    );
  }

  Future<void> _onGetStoreProfile(
    GetCurrentStoreProfile event,
    Emitter<StoreSetupState> emit,
  ) async {
    emit(state.copyWith(status: StoreSetupStatus.loading, clearError: true));
    final result = await _getStoreProfileUseCase(const NoParams());
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: StoreSetupStatus.failure,
          errorMessage: failure.message,
        ),
      ),
      (profile) => emit(
        state.copyWith(
          status: StoreSetupStatus.success,
          profile: profile,
          clearStoreProfile: profile == null,
        ),
      ),
    );
  }
}
