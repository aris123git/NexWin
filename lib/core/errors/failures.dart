class AppFailure implements Exception {
  const AppFailure(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => 'AppFailure($code): $message';
}

class AuthFailure extends AppFailure {
  const AuthFailure(super.message, {super.code});
}

class ScratchFailure extends AppFailure {
  const ScratchFailure(super.message, {super.code});
}

class NetworkFailure extends AppFailure {
  const NetworkFailure([super.message = 'Connexion indisponible']);
}
