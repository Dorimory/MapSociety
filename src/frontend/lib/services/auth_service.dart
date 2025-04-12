import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_model.dart';
import '../utils/constants.dart';
import '../utils/http_exception.dart';

/// 인증 관련 작업을 처리하는 서비스 클래스
/// 
/// 로그인, 회원가입, 토큰 관리 등의 기능 제공
class AuthService with ChangeNotifier {
  // 인증 토큰
  String? _token;
  
  // 현재 로그인한 사용자 ID
  int? _userId;
  
  // 현재 로그인한 사용자 이름
  String? _username;
  
  // 현재 로그인한 사용자 정보 객체
  User? _user;
  
  // 토큰 만료 시간
  DateTime? _expiryDate;
  
  // 자동 로그아웃 타이머
  Timer? _authTimer;
  
  // 안전한 저장소 인스턴스
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  /// 토큰 getter
  String? get token => _token;
  
  /// 사용자 ID getter
  int? get userId => _userId;
  
  /// 사용자 이름 getter
  String? get username => _username;
  
  /// 사용자 정보 getter
  User? get user => _user;
  
  /// 로그인 상태 확인
  bool get isAuth => _token != null && _userId != null;

  /// 회원가입 메서드
  Future<void> register(String username, String email, String password) async {
    final url = ApiConstants.baseUrl + ApiConstants.register;
    
    try {
      // API 요청 전송
      final response = await http.post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'username': username,
          'email': email,
          'password': password,
        }),
      );
      
      // 응답 처리
      final responseData = json.decode(response.body);
      
      // 오류 응답 확인
      if (response.statusCode >= 400) {
        throw HttpException(
          responseData['message'] ?? '회원가입에 실패했습니다.',
          statusCode: response.statusCode,
        );
      }
      
      // 회원가입 성공 시, 자동으로 로그인 처리
      _token = responseData['token'];
      _userId = responseData['user_id'];
      _username = responseData['username'];
      
      // 토큰 만료 시간 설정 (24시간)
      _expiryDate = DateTime.now().add(const Duration(hours: 24));
      
      // 자동 로그아웃 타이머 설정
      _autoLogout();
      
      // 사용자 정보 저장
      await _saveAuthData();
      
      // 리스너에게 상태 변경 알림
      notifyListeners();
    } catch (error) {
      rethrow;
    }
  }

  /// 로그인 메서드
  Future<void> login(String email, String password) async {
    final url = ApiConstants.baseUrl + ApiConstants.login;
    
    if (kDebugMode) {
      print('로그인 요청 URL: $url');
      print('로그인 요청 데이터: email=$email, password=***');
    }
    
    try {
      // API 요청 전송 (타임아웃 설정)
      final response = await http.post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'email': email,
          'password': password,
        }),
      ).timeout(
        const Duration(seconds: 10), // 10초 타임아웃
        onTimeout: () {
          if (kDebugMode) {
            print('로그인 요청 타임아웃');
          }
          throw HttpException('네트워크 요청 시간이 초과되었습니다.', statusCode: 408);
        },
      );
      
      if (kDebugMode) {
        print('로그인 응답 상태 코드: ${response.statusCode}');
        print('로그인 응답 데이터: ${response.body}');
      }
      
      // 응답 처리
      final responseData = json.decode(response.body);
      
      // 오류 응답 확인
      if (response.statusCode >= 400) {
        throw HttpException(
          responseData['message'] ?? '로그인에 실패했습니다.',
          statusCode: response.statusCode,
        );
      }
      
      // 로그인 성공 처리
      _token = responseData['token'];
      _userId = responseData['user_id'];
      _username = responseData['username'];
      
      // 토큰 만료 시간 설정 (24시간)
      _expiryDate = DateTime.now().add(const Duration(hours: 24));
      
      // 자동 로그아웃 타이머 설정
      _autoLogout();
      
      // 사용자 정보 저장
      await _saveAuthData();
      
      // 리스너에게 상태 변경 알림
      notifyListeners();
    } catch (error) {
      rethrow;
    }
  }

  /// 자동 로그인 시도 메서드
  Future<bool> tryAutoLogin() async {
    try {
      // 저장된 토큰 확인
      final token = await _secureStorage.read(key: StorageKeys.authToken);
      if (token == null) {
        return false;
      }
      
      // 사용자 정보 가져오기
      final prefs = await SharedPreferences.getInstance();
      if (!prefs.containsKey(StorageKeys.userId)) {
        return false;
      }
      
      // 토큰 만료 시간 확인
      final expiryDateMillis = prefs.getInt('expiryDate');
      if (expiryDateMillis == null) {
        return false;
      }
      
      final expiryDate = DateTime.fromMillisecondsSinceEpoch(expiryDateMillis);
      if (expiryDate.isBefore(DateTime.now())) {
        return false;
      }
      
      // 저장된 인증 데이터 로드
      _token = token;
      _userId = prefs.getInt(StorageKeys.userId);
      _username = prefs.getString(StorageKeys.username);
      _expiryDate = expiryDate;
      
      // 자동 로그아웃 타이머 설정
      _autoLogout();
      
      // 사용자 정보 가져오기
      await fetchUserProfile();
      
      // 리스너에게 상태 변경 알림
      notifyListeners();
      return true;
    } catch (error) {
      if (kDebugMode) {
        print('자동 로그인 오류: $error');
      }
      return false;
    }
  }

  /// 로그아웃 메서드
  Future<void> logout() async {
    _token = null;
    _userId = null;
    _username = null;
    _user = null;
    _expiryDate = null;
    
    // 자동 로그아웃 타이머 취소
    if (_authTimer != null) {
      _authTimer!.cancel();
      _authTimer = null;
    }
    
    // 저장된 인증 데이터 삭제
    await _secureStorage.delete(key: StorageKeys.authToken);
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    
    // 리스너에게 상태 변경 알림
    notifyListeners();
  }

  /// 자동 로그아웃 타이머 설정 메서드
  void _autoLogout() {
    // 기존 타이머 취소
    if (_authTimer != null) {
      _authTimer!.cancel();
    }
    
    // 만료 시간까지 남은 시간 계산
    final timeToExpiry = _expiryDate!.difference(DateTime.now()).inSeconds;
    
    // 새 타이머 설정
    _authTimer = Timer(Duration(seconds: timeToExpiry), logout);
  }

  /// 인증 데이터 저장 메서드
  Future<void> _saveAuthData() async {
    // 보안 저장소에 토큰 저장
    await _secureStorage.write(key: StorageKeys.authToken, value: _token);
    
    // SharedPreferences에 사용자 정보 저장
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(StorageKeys.userId, _userId!);
    await prefs.setString(StorageKeys.username, _username!);
    await prefs.setInt('expiryDate', _expiryDate!.millisecondsSinceEpoch);
  }
  
  /// 사용자 프로필 정보 가져오기
  Future<void> fetchUserProfile() async {
    if (!isAuth) return;
    
    final url = ApiConstants.baseUrl + ApiConstants.userProfile;
    
    try {
      // API 요청 전송
      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_token',
        },
      );
      
      // 응답 처리
      final responseData = json.decode(response.body);
      
      // 오류 응답 확인
      if (response.statusCode >= 400) {
        throw HttpException(
          responseData['message'] ?? '사용자 정보를 가져오는데 실패했습니다.',
          statusCode: response.statusCode,
        );
      }
      
      // 사용자 정보 설정
      _user = User.fromJson(responseData);
      
      // 사용자 설정 저장
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(StorageKeys.fontPreference, _user!.fontPreference);
      await prefs.setString(StorageKeys.colorPreference, _user!.colorPreference);
      
      // 리스너에게 상태 변경 알림
      notifyListeners();
    } catch (error) {
      if (kDebugMode) {
        print('사용자 프로필 가져오기 오류: $error');
      }
    }
  }
  
  /// 사용자 프로필 업데이트
  Future<void> updateUserProfile({
    String? username,
    String? profileImage,
    String? fontPreference,
    String? colorPreference,
  }) async {
    if (!isAuth) return;
    
    final url = ApiConstants.baseUrl + ApiConstants.userProfile;
    
    try {
      // 업데이트 요청 데이터 준비
      final updateData = <String, dynamic>{};
      if (username != null) updateData['username'] = username;
      if (profileImage != null) updateData['profile_image'] = profileImage;
      if (fontPreference != null) updateData['font_preference'] = fontPreference;
      if (colorPreference != null) updateData['color_preference'] = colorPreference;
      
      // API 요청 전송
      final response = await http.put(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_token',
        },
        body: json.encode(updateData),
      );
      
      // 응답 처리
      final responseData = json.decode(response.body);
      
      // 오류 응답 확인
      if (response.statusCode >= 400) {
        throw HttpException(
          responseData['message'] ?? '프로필 업데이트에 실패했습니다.',
          statusCode: response.statusCode,
        );
      }
      
      // 사용자 정보 업데이트
      _user = User.fromJson(responseData);
      if (_user!.username != _username) {
        _username = _user!.username;
        
        // 사용자 이름 저장
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(StorageKeys.username, _username!);
      }
      
      // 사용자 설정 저장
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(StorageKeys.fontPreference, _user!.fontPreference);
      await prefs.setString(StorageKeys.colorPreference, _user!.colorPreference);
      
      // 리스너에게 상태 변경 알림
      notifyListeners();
    } catch (error) {
      rethrow;
    }
  }
} 