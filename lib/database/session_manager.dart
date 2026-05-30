import '../models/admin_model.dart';
import '../models/user_model.dart';

class SessionManager {
  SessionManager._internal();

  static final SessionManager _instance = SessionManager._internal();

  factory SessionManager() => _instance;

  User? currentUser;
  Admin? currentAdmin;

  bool get isLoggedIn => currentUser != null || currentAdmin != null;
  bool get isAdmin => currentAdmin != null;

  void setUser(User user) {
    currentUser = user;
    currentAdmin = null;
  }

  void setAdmin(Admin admin) {
    currentAdmin = admin;
    currentUser = null;
  }

  void clear() {
    currentUser = null;
    currentAdmin = null;
  }
}
