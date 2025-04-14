# Map Society

소셜 지도 기반 커뮤니티 서비스

## 개발 환경 설정

1. 프로젝트 클론:
   ```
   git clone https://github.com/사용자명/map-society.git
   cd map-society
   ```

2. API 키 설정:
   - `lib/utils/api_keys.dart.example` 파일을 복사하여 `lib/utils/api_keys.dart` 생성
   - 실제 API 키 값으로 수정
   - **주의**: `api_keys.dart` 파일은 .gitignore에 포함되어 있으므로 Git에 추가되지 않습니다.

3. 의존성 설치:
   ```
   flutter pub get
   ```

4. 앱 실행:
   ```
   flutter run
   ```

## API 키 획득 방법

### Google Maps & Places API
1. [Google Cloud Console](https://console.cloud.google.com)에 로그인
2. 프로젝트 생성 또는 선택
3. API 및 서비스 > 라이브러리로 이동
4. "Maps SDK for Android", "Maps SDK for iOS", "Places API" 활성화
5. API 및 서비스 > 사용자 인증 정보로 이동
6. API 키 만들기 클릭
7. 생성된 API 키를 `api_keys.dart` 파일에 입력

## Git 사용 시 주의사항

- API 키와 같은 민감한 정보는 절대 Git에 커밋하지 마세요.
- 커밋 전에 항상 `git status`로 변경 사항을 확인하세요.
- 실수로 API 키가 커밋된 경우 즉시 키를 재발급하고 변경하세요.
- 팀원들에게 API 키를 개별적으로 설정하도록 안내하세요.
