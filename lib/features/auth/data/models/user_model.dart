import 'package:vayparpro/features/auth/domain/entities/user_entity.dart';

class UserModel extends UserEntity {
  const UserModel({
    required super.email,
    required super.name,
    required super.uid,
    super.fcmToken,
    super.storeId,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      email: json['email']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      uid: json['uid']?.toString() ?? '',
      fcmToken: json['fcmToken']?.toString(),
      storeId: json['storeId']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'email': email,
      'name': name,
      'uid': uid,
      'fcmToken': fcmToken,
      'storeId': storeId,
    };
  }
}
