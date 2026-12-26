part of 'store_setup_bloc.dart';

sealed class StoreSetupEvent extends Equatable {
  const StoreSetupEvent();

  @override
  List<Object> get props => [];
}

final class SetupStoreProfile extends StoreSetupEvent {
  const SetupStoreProfile(this.profile);

  final StoreProfile profile;

  @override
  List<Object> get props => [profile];
}

final class UpdateStoreProfile extends StoreSetupEvent {
  const UpdateStoreProfile(this.profile);

  final StoreProfile profile;

  @override
  List<Object> get props => [profile];
}

final class GetCurrentStoreProfile extends StoreSetupEvent {
  const GetCurrentStoreProfile();
}

final class ResetStore extends StoreSetupEvent {
  const ResetStore();
}
