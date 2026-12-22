import 'package:equatable/equatable.dart';

class UserEntity extends Equatable {
  final String uid;
  final String name;
  final String email;
  final String? fcmToken;

  const UserEntity({
    required this.email,
    required this.name,
    required this.uid,
    this.fcmToken,
  });

  @override
  List<Object?> get props => [uid, name, email];
}
