import 'package:equatable/equatable.dart';

enum ErrorType {
  auth,
  network,
  notFound,
  permissionDenied,
  validation,
  unexpected,
}

class Failure extends Equatable {
  const Failure(this.message, {this.errorType = ErrorType.unexpected});

  final String message;
  final ErrorType errorType;

  @override
  List<Object?> get props => [message, errorType];
}
