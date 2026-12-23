part of 'store_setup_bloc.dart';

enum StoreSetupStatus { initial, loading, success, failure }

class StoreSetupState extends Equatable {
  const StoreSetupState({
    this.status = StoreSetupStatus.initial,
    this.profile,
    this.errorMessage,
  });

  final StoreSetupStatus status;
  final StoreProfile? profile;
  final String? errorMessage;

  bool get isLoading => status == StoreSetupStatus.loading;

  StoreSetupState copyWith({
    StoreSetupStatus? status,
    StoreProfile? profile,
    String? errorMessage,
    bool clearError = false,
    bool clearStoreProfile = false,
  }) {
    return StoreSetupState(
      status: status ?? this.status,
      profile: clearStoreProfile ? null : (profile ?? this.profile),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [status, profile, errorMessage];
}
