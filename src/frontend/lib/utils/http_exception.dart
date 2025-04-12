/// HTTP 요청 처리 시 발생하는 예외를 관리하는 클래스
///
/// 서버 응답의 오류 메시지와 상태 코드를 포함
class HttpException implements Exception {
  /// 오류 메시지
  final String message;
  
  /// HTTP 상태 코드
  final int? statusCode;
  
  /// 생성자
  HttpException(this.message, {this.statusCode});
  
  /// 오류 문자열 표현
  @override
  String toString() {
    return message;
  }
  
  /// 오류 유형에 따른 사용자 친화적 메시지 반환
  String getFriendlyMessage() {
    if (statusCode == null) {
      return message;
    }
    
    switch (statusCode) {
      case 400:
        return '잘못된 요청입니다: $message';
      case 401:
        return '인증이 필요합니다: $message';
      case 403:
        return '접근 권한이 없습니다: $message';
      case 404:
        return '요청한 리소스를 찾을 수 없습니다: $message';
      case 409:
        return '충돌이 발생했습니다: $message';
      case 500:
      case 501:
      case 502:
      case 503:
        return '서버 오류가 발생했습니다: $message';
      default:
        return message;
    }
  }
  
  /// 네트워크 연결 오류 생성
  static HttpException networkError() {
    return HttpException('네트워크 연결에 문제가 있습니다. 인터넷 연결을 확인하세요.');
  }
  
  /// 서버 오류 생성
  static HttpException serverError() {
    return HttpException('서버 오류가 발생했습니다.', statusCode: 500);
  }
  
  /// 인증 오류 생성
  static HttpException authError() {
    return HttpException('인증에 실패했습니다. 다시 로그인해주세요.', statusCode: 401);
  }
} 