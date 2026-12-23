import 'package:equatable/equatable.dart';

class UserEntity extends Equatable {
  final String uid;
  final String name;
  final String email;
  final String? fcmToken;
  final String? storeId;

  const UserEntity({
    required this.email,
    required this.name,
    required this.uid,
    this.fcmToken,
    this.storeId,
  });

  bool get hasStore => storeId != null && storeId!.isNotEmpty;

  @override
  List<Object?> get props => [uid, name, email, fcmToken, storeId];
}
