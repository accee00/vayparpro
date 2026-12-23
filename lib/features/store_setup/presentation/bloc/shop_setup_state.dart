part of 'shop_setup_bloc.dart';

sealed class ShopSetupState extends Equatable {
  const ShopSetupState();
  
  @override
  List<Object> get props => [];
}

final class ShopSetupInitial extends ShopSetupState {}
