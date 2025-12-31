import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final _auth = FirebaseAuth.instance;

  Future<User?> signIn() async {
    if (_auth.currentUser != null) return _auth.currentUser;
    final result = await _auth.signInAnonymously();
    return result.user;
  }

  User? currentUser() => _auth.currentUser;
}
