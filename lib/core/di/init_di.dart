import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:logging/logging.dart';
import 'package:vayparpro/core/utils/custom_logger.dart';
import 'package:vayparpro/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:vayparpro/features/auth/data/repositories/auth_respository_impl.dart';
import 'package:vayparpro/features/auth/domain/repositories/auth_repository.dart';
import 'package:vayparpro/features/auth/domain/usecases/get_current_user_usecase.dart';
import 'package:vayparpro/features/auth/domain/usecases/log_out_usecase.dart';
import 'package:vayparpro/features/auth/domain/usecases/sign_in_usecase.dart';
import 'package:vayparpro/features/auth/domain/usecases/sign_up_usecase.dart';
import 'package:vayparpro/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vayparpro/features/billing/data/datasources/billing_remote_data_source.dart';
import 'package:vayparpro/features/billing/data/repositories/billing_repository_impl.dart';
import 'package:vayparpro/features/billing/domain/repositories/billing_repository.dart';
import 'package:vayparpro/features/billing/domain/usecases/cancel_bill_usecase.dart';
import 'package:vayparpro/features/billing/domain/usecases/complete_bill_usecase.dart';
import 'package:vayparpro/features/billing/domain/usecases/get_bill_by_id_usecase.dart';
import 'package:vayparpro/features/billing/domain/usecases/get_bills_for_month_usecase.dart';
import 'package:vayparpro/features/billing/domain/usecases/get_bills_usecase.dart';
import 'package:vayparpro/features/billing/presentation/bloc/billing_bloc.dart';
import 'package:vayparpro/features/billing/presentation/bloc/monthly_report_bloc.dart';
import 'package:vayparpro/features/inventory/data/datasources/inventory_remote_data_source.dart';
import 'package:vayparpro/features/inventory/data/repositories/inventory_repository_impl.dart';
import 'package:vayparpro/features/inventory/domain/repositories/inventory_repository.dart';
import 'package:vayparpro/features/inventory/domain/usecases/adjust_stock_usecase.dart';
import 'package:vayparpro/features/inventory/domain/usecases/get_stock_movements_usecase.dart';
import 'package:vayparpro/core/services/printer/thermal_printer_service.dart';
import 'package:vayparpro/features/inventory/presentation/bloc/inventory_bloc.dart';
import 'package:vayparpro/features/products/data/datasources/product_remote_data_source.dart';
import 'package:vayparpro/features/products/data/repositories/product_repository_impl.dart';
import 'package:vayparpro/features/products/domain/repositories/product_repository.dart';
import 'package:vayparpro/features/products/domain/usecases/delete_product_usecase.dart';
import 'package:vayparpro/features/products/domain/usecases/get_products_usecase.dart';
import 'package:vayparpro/features/products/domain/usecases/save_product_usecase.dart';
import 'package:vayparpro/features/products/domain/usecases/toggle_product_active_usecase.dart';
import 'package:vayparpro/features/products/presentation/bloc/product_bloc.dart';
import 'package:vayparpro/features/store_setup/data/datasources/store_setup_datasource.dart';
import 'package:vayparpro/features/store_setup/data/repositories/store_setup_repository_impl.dart';
import 'package:vayparpro/features/store_setup/domain/repositories/store_setup_repository.dart';
import 'package:vayparpro/features/store_setup/domain/usecases/get_store_profile_usecase.dart';
import 'package:vayparpro/features/store_setup/domain/usecases/set_store_profile_usecase.dart';
import 'package:vayparpro/features/store_setup/presentation/bloc/store_setup_bloc.dart';
import 'package:vayparpro/features/udhaar/data/datasources/udhaar_remote_data_source.dart';
import 'package:vayparpro/features/udhaar/data/repositories/udhaar_repository_impl.dart';
import 'package:vayparpro/features/udhaar/domain/repositories/udhaar_repository.dart';
import 'package:vayparpro/features/udhaar/domain/usecases/get_customers_usecase.dart';
import 'package:vayparpro/features/udhaar/domain/usecases/get_udhaar_entries_usecase.dart';
import 'package:vayparpro/features/udhaar/domain/usecases/record_udhaar_entry_usecase.dart';
import 'package:vayparpro/features/udhaar/domain/usecases/save_customer_usecase.dart';
import 'package:vayparpro/features/udhaar/presentation/bloc/udhaar_bloc.dart';

final GetIt sl = GetIt.instance;

void initDi() {
  initLogger(level: kDebugMode ? Level.ALL : Level.OFF);
  sl.registerLazySingleton<FirebaseAuth>(() => FirebaseAuth.instance);
  sl.registerLazySingleton<FirebaseFirestore>(
    () => FirebaseFirestore.instanceFor(
      app: Firebase.app(),
      databaseId: 'vayparpro',
    ),
  );
  sl.registerLazySingleton<FirebaseStorage>(() => FirebaseStorage.instance);

  _initAuth();
  _initStoreSetup();
  _initProducts();
  _initInventory();
  _initBilling();
  _initUdhaar();
  _initPrinter();
}

void _initAuth() {
  sl
    ..registerLazySingleton<AuthRemoteDataSource>(
      () => AuthRemoteDataSourceImpl(
        auth: sl<FirebaseAuth>(),
        fireStore: sl<FirebaseFirestore>(),
      ),
    )
    ..registerLazySingleton<AuthRepository>(
      () => AuthRepositoryImpl(remoteDataSource: sl<AuthRemoteDataSource>()),
    )
    ..registerLazySingleton<SignUpUseCase>(
      () => SignUpUseCase(sl<AuthRepository>()),
    )
    ..registerLazySingleton<SignInUseCase>(
      () => SignInUseCase(sl<AuthRepository>()),
    )
    ..registerLazySingleton<LogOutUseCase>(
      () => LogOutUseCase(sl<AuthRepository>()),
    )
    ..registerLazySingleton<GetCurrentUserUseCase>(
      () => GetCurrentUserUseCase(sl<AuthRepository>()),
    )
    ..registerFactory<AuthBloc>(
      () => AuthBloc(
        signUpUseCase: sl<SignUpUseCase>(),
        signInUseCase: sl<SignInUseCase>(),
        logOutUseCase: sl<LogOutUseCase>(),
        getCurrentUserUseCase: sl<GetCurrentUserUseCase>(),
      ),
    );
}

void _initStoreSetup() {
  sl
    ..registerLazySingleton<StoreSetupDatasource>(
      () => StoreSetupDatasourceImpl(
        auth: sl<FirebaseAuth>(),
        fireStore: sl<FirebaseFirestore>(),
      ),
    )
    ..registerLazySingleton<StoreSetupRepository>(
      () => StoreSetupRepositoryImpl(
        remoteDataSource: sl<StoreSetupDatasource>(),
      ),
    )
    ..registerLazySingleton<SetStoreProfileUseCase>(
      () => SetStoreProfileUseCase(sl<StoreSetupRepository>()),
    )
    ..registerLazySingleton<GetStoreProfileUseCase>(
      () => GetStoreProfileUseCase(sl<StoreSetupRepository>()),
    )
    ..registerFactory<StoreBloc>(
      () => StoreBloc(
        setStoreProfileUseCase: sl<SetStoreProfileUseCase>(),
        getStoreProfileUseCase: sl<GetStoreProfileUseCase>(),
      ),
    );
}

void _initProducts() {
  sl
    ..registerLazySingleton<ProductRemoteDataSource>(
      () => ProductRemoteDataSourceImpl(
        auth: sl<FirebaseAuth>(),
        fireStore: sl<FirebaseFirestore>(),
      ),
    )
    ..registerLazySingleton<ProductRepository>(
      () => ProductRepositoryImpl(
        remoteDataSource: sl<ProductRemoteDataSource>(),
      ),
    )
    ..registerLazySingleton<GetProductsUseCase>(
      () => GetProductsUseCase(sl<ProductRepository>()),
    )
    ..registerLazySingleton<SaveProductUseCase>(
      () => SaveProductUseCase(sl<ProductRepository>()),
    )
    ..registerLazySingleton<ToggleProductActiveUseCase>(
      () => ToggleProductActiveUseCase(sl<ProductRepository>()),
    )
    ..registerLazySingleton<DeleteProductUseCase>(
      () => DeleteProductUseCase(sl<ProductRepository>()),
    )
    ..registerFactory<ProductBloc>(
      () => ProductBloc(
        getProductsUseCase: sl<GetProductsUseCase>(),
        saveProductUseCase: sl<SaveProductUseCase>(),
        toggleProductActiveUseCase: sl<ToggleProductActiveUseCase>(),
        deleteProductUseCase: sl<DeleteProductUseCase>(),
      ),
    );
}

void _initInventory() {
  sl
    ..registerLazySingleton<InventoryRemoteDataSource>(
      () => InventoryRemoteDataSourceImpl(
        auth: sl<FirebaseAuth>(),
        fireStore: sl<FirebaseFirestore>(),
      ),
    )
    ..registerLazySingleton<InventoryRepository>(
      () => InventoryRepositoryImpl(
        remoteDataSource: sl<InventoryRemoteDataSource>(),
      ),
    )
    ..registerLazySingleton<AdjustStockUseCase>(
      () => AdjustStockUseCase(sl<InventoryRepository>()),
    )
    ..registerLazySingleton<GetStockMovementsUseCase>(
      () => GetStockMovementsUseCase(sl<InventoryRepository>()),
    )
    ..registerFactory<InventoryBloc>(
      () => InventoryBloc(
        adjustStockUseCase: sl<AdjustStockUseCase>(),
        getStockMovementsUseCase: sl<GetStockMovementsUseCase>(),
      ),
    );
}

void _initBilling() {
  sl
    ..registerLazySingleton<BillingRemoteDataSource>(
      () => BillingRemoteDataSourceImpl(
        auth: sl<FirebaseAuth>(),
        fireStore: sl<FirebaseFirestore>(),
      ),
    )
    ..registerLazySingleton<BillingRepository>(
      () => BillingRepositoryImpl(
        remoteDataSource: sl<BillingRemoteDataSource>(),
      ),
    )
    ..registerLazySingleton<GetBillsUseCase>(
      () => GetBillsUseCase(sl<BillingRepository>()),
    )
    ..registerLazySingleton<GetBillByIdUseCase>(
      () => GetBillByIdUseCase(sl<BillingRepository>()),
    )
    ..registerLazySingleton<GetBillsForMonthUseCase>(
      () => GetBillsForMonthUseCase(sl<BillingRepository>()),
    )
    ..registerFactory<MonthlyReportBloc>(
      () => MonthlyReportBloc(
        getBillsForMonthUseCase: sl<GetBillsForMonthUseCase>(),
      ),
    )
    ..registerLazySingleton<CompleteBillUseCase>(
      () => CompleteBillUseCase(sl<BillingRepository>()),
    )
    ..registerLazySingleton<CancelBillUseCase>(
      () => CancelBillUseCase(sl<BillingRepository>()),
    )
    ..registerFactory<BillingBloc>(
      () => BillingBloc(
        getBillsUseCase: sl<GetBillsUseCase>(),
        completeBillUseCase: sl<CompleteBillUseCase>(),
        cancelBillUseCase: sl<CancelBillUseCase>(),
      ),
    );
}

void _initUdhaar() {
  sl
    ..registerLazySingleton<UdhaarRemoteDataSource>(
      () => UdhaarRemoteDataSourceImpl(
        auth: sl<FirebaseAuth>(),
        fireStore: sl<FirebaseFirestore>(),
      ),
    )
    ..registerLazySingleton<UdhaarRepository>(
      () => UdhaarRepositoryImpl(
        remoteDataSource: sl<UdhaarRemoteDataSource>(),
      ),
    )
    ..registerLazySingleton<GetCustomersUseCase>(
      () => GetCustomersUseCase(sl<UdhaarRepository>()),
    )
    ..registerLazySingleton<SaveCustomerUseCase>(
      () => SaveCustomerUseCase(sl<UdhaarRepository>()),
    )
    ..registerLazySingleton<GetUdhaarEntriesUseCase>(
      () => GetUdhaarEntriesUseCase(sl<UdhaarRepository>()),
    )
    ..registerLazySingleton<RecordUdhaarEntryUseCase>(
      () => RecordUdhaarEntryUseCase(sl<UdhaarRepository>()),
    )
    ..registerFactory<UdhaarBloc>(
      () => UdhaarBloc(
        getCustomersUseCase: sl<GetCustomersUseCase>(),
        saveCustomerUseCase: sl<SaveCustomerUseCase>(),
        getUdhaarEntriesUseCase: sl<GetUdhaarEntriesUseCase>(),
        recordUdhaarEntryUseCase: sl<RecordUdhaarEntryUseCase>(),
        getBillByIdUseCase: sl<GetBillByIdUseCase>(),
      ),
    );
}

void _initPrinter() {
  sl.registerLazySingleton<ThermalPrinterService>(
    () => ThermalPrinterService(),
  );
}
