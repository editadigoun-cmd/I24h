import 'package:i24h_native/core/services/i24h_api_client.dart';

class I24hUser {
  const I24hUser({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
  });

  final String id;
  final String email;
  final String fullName;
  final String role;

  factory I24hUser.fromJson(Map<String, dynamic> json) => I24hUser(
        id: json['id']?.toString() ?? '',
        email: json['email']?.toString() ?? '',
        fullName: (json['full_name'] ?? json['name'] ?? '').toString(),
        role: json['role']?.toString() ?? 'member',
      );
}

class I24hAuthService {
  I24hAuthService._();
  static final I24hAuthService instance = I24hAuthService._();

  final I24hApiClient _api = I24hApiClient.instance;

  Future<I24hUser> login(String email, String password) async {
    final result = await _api.request(
      '/api/auth/login',
      method: 'POST',
      authenticated: false,
      body: {'email': email.trim(), 'password': password},
    );
    final token = result['token']?.toString();
    final user = result['user'];
    if (token == null || user is! Map<String, dynamic>) {
      throw const ApiException('La réponse de connexion est incomplète.');
    }
    await _api.saveToken(token);
    return I24hUser.fromJson(user);
  }

  Future<I24hUser> register(String fullName, String email, String password) async {
    final result = await _api.request(
      '/api/auth/register',
      method: 'POST',
      authenticated: false,
      body: {'full_name': fullName.trim(), 'email': email.trim(), 'password': password},
    );
    final token = result['token']?.toString();
    final user = result['user'];
    if (token == null || user is! Map<String, dynamic>) {
      throw const ApiException('La réponse de création du compte est incomplète.');
    }
    await _api.saveToken(token);
    return I24hUser.fromJson(user);
  }

  Future<void> logout() async {
    try {
      await _api.request('/api/auth/logout', method: 'POST');
    } finally {
      await _api.clearToken();
    }
  }

  Future<I24hUser?> currentUser() async {
    final token = await _api.readToken();
    if (token == null || token.isEmpty) return null;
    try {
      final result = await _api.request('/api/auth/me');
      final user = result['user'];
      return user is Map<String, dynamic> ? I24hUser.fromJson(user) : null;
    } on ApiException {
      await _api.clearToken();
      return null;
    }
  }
}
