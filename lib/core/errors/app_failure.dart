import 'dart:async';
import 'dart:io';

/// A failure carrying a user-facing Bangla message.
class AppFailure implements Exception {
  const AppFailure(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => 'AppFailure($message, cause: $cause)';
}

/// Centralised translation of any thrown error into Bangla UI text.
class ErrorMapper {
  ErrorMapper._();

  static String toBangla(Object error) {
    if (error is AppFailure) return error.message;
    if (error is TimeoutException) {
      return 'সময় শেষ হয়ে গেছে। আবার চেষ্টা করুন।';
    }
    if (error is SocketException) {
      return 'ইন্টারনেট সংযোগ নেই। সংযোগ পরীক্ষা করে আবার চেষ্টা করুন।';
    }
    return 'কিছু একটা সমস্যা হয়েছে। আবার চেষ্টা করুন।';
  }
}
