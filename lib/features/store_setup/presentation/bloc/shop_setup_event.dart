part of 'shop_setup_bloc.dart';

sealed class ShopSetupEvent extends Equatable {
  const ShopSetupEvent();

  @override
  List<Object> get props => [];
}

final class SetupShopProfile extends ShopSetupEvent {
  const SetupShopProfile(this.profile);

  final StoreProfile profile;

  @override
  List<Object> get props => [profile];
}

final class UpdateStoreProfile extends ShopSetupEvent {
  const UpdateStoreProfile(this.profile);

  final StoreProfile profile;

  @override
  List<Object> get props => [profile];
}

final class GetCurrentStoreProfile extends ShopSetupEvent {}
