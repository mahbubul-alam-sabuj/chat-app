import 'package:dio/dio.dart';

class AuthRemoteDataSource {
  final Dio dio;

  AuthRemoteDataSource(this.dio);

  Future<Map<String, dynamic>> signup({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final response = await dio.post(
        '/auth/signup',
        data: {'name': name, 'email': email, 'password': password},
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return response.data as Map<String, dynamic>;
      }

      throw Exception(
        'Signup failed: ${response.statusCode} ${response.statusMessage}',
      );
    } on DioException catch (error) {
      throw Exception(
        'Signup failed: ${error.response?.data ?? error.message}',
      );
    }
  }

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await dio.post(
        '/auth/login',
        data: {'email': email, 'password': password},
      );

      if (response.statusCode == 200) {
        return response.data as Map<String, dynamic>;
      }

      throw Exception(
        'Login failed: ${response.statusCode} ${response.statusMessage}',
      );
    } on DioException catch (error) {
      throw Exception('Login failed: ${error.response?.data ?? error.message}');
    }
  }

  Future<Map<String, dynamic>> me() async {
    try {
      final response = await dio.get('/auth/me');
      if (response.statusCode == 200) {
        return response.data as Map<String, dynamic>;
      }
      throw Exception('Failed to fetch user');
    } on DioException catch (error) {
      throw Exception(
        'Failed to fetch user: ${error.response?.data ?? error.message}',
      );
    }
  }
}
