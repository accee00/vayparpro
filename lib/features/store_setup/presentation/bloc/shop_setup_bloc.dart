import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vayparpro/features/store_setup/domain/entities/store_profile.dart';

part 'shop_setup_event.dart';
part 'shop_setup_state.dart';

class ShopSetupBloc extends Bloc<ShopSetupEvent, ShopSetupState> {
  ShopSetupBloc() : super(ShopSetupInitial()) {
    on<ShopSetupEvent>((event, emit) {
      // TODO: implement event handler
    });
  }
}
