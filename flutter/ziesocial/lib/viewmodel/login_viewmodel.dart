import 'package:flutter/foundation.dart';
import 'package:ziesocial/core/contants.dart';
import 'package:ziesocial/core/network.dart';
import 'package:ziesocial/model/user_model.dart';

class LoginViewModel extends ChangeNotifier {
  final ApiClient _apiClient;

  LoginViewModel(this._apiClient);

  ApiClient get apiClient => _apiClient;

  bool _isLoading = false;
  String? _errorMessage;
  UserModel? _user;
  String _statusLabel = 'Lagi berkarya';

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  UserModel? get user => _user;
  String get statusLabel => _statusLabel;

  void setStatusLabel(String status) {
    _statusLabel = status;
    notifyListeners();
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;

    notifyListeners();

    try {
      final response = await _apiClient.post(
        ApiConstants.login,
        body: {
          'email': email,
          'password': password,
        },
      );

      _user = UserModel.fromJson(response['user']);
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst(
        'Exception: ',
        '',
      );
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> register({
    required String name,
    required String username,
    required String email,
    required String password,
    String? bio,
  }) async {
    _isLoading = true;
    _errorMessage = null;

    notifyListeners();

    try {
      await _apiClient.post(
        ApiConstants.register,
        body: {
          'name': name,
          'username': username,
          'email': email,
          'password': password,
          'bio': bio ?? '',
        },
      );
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst(
        'Exception: ',
        '',
      );
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void updateUser({
    required String name,
    required String username,
    String? avatar,
    String? bio,
  }) {
    if (_user != null) {
      _user = _user!.copyWith(
        name: name,
        username: username,
        avatar: avatar ?? _user!.avatar,
        bio: bio ?? _user!.bio,
      );
      notifyListeners();
    }
  }

  void logout() {
    _user = null;

    notifyListeners();
  }
}