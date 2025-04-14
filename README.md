# Map Society

위치 기반 익명 커뮤니티 애플리케이션

## 프로젝트 소개

Map Society는 지도 기반의 익명 커뮤니티 플랫폼입니다. 사용자들은 특정 위치(도로명 주소)에 익명으로 코멘트를 작성하고 공유할 수 있습니다. 이를 통해 지역 주민들만이 알고 있는 현지 정보를 공유하고 실시간으로 소통할 수 있습니다.

## 주요 기능

- 도로명 주소 기반 익명 코멘트 작성 및 조회
- 코멘트에 대한 좋아요/싫어요 기능
- 지역별(구 단위) 커뮤니티 채팅방
- 사용자 프로필 및 친구 기능
- 위치 공유 기능

## 기술 스택

### 백엔드
- 서버: Ubuntu + Docker
- 데이터베이스: MySQL
- API: JSON 기반

### 프론트엔드
- 흑백 테마 기반 UI
- 사용자 정의 폰트 및 색상 지원

### AI 기능
- 광고 차단 (MLP, 로지스틱 회귀)
- 커뮤니티 분위기 요약
- 게시물 추천 시스템
- 부적절한 게시물 검열

## 프로젝트 구조

```
src/
├── backend/       # 서버, 로그인, API 관련 코드
├── frontend/      # UI 및 사용자 인터페이스 관련 코드
├── database/      # 데이터베이스 스키마 및 관련 코드
└── ai/            # AI 기능 관련 코드
```

## 개발 환경 설정 및 시범 구동 방법

### 필요한 소프트웨어 및 버전
- Node.js: v16.0.0 이상
- Flutter: 최신 버전
- Python: 3.9 이상 (AI 기능 사용 시)
- MySQL: 8.0 이상 (로컬 개발 환경)
- Git: 최신 버전

### 백엔드 설정
1. 저장소 클론:
   ```
   git clone https://github.com/Quantum-Jump-Map/Map-Society.git
   cd Map-Society
   ```

2. 의존성 설치:
   ```
   npm install
   ```

3. 환경 변수 설정:
   - `.env.example` 파일을 복사하여 `.env` 파일 생성
   - 필요한 환경 변수 값 설정
   ```
   DB_HOST=localhost
   DB_USER=root
   DB_PASSWORD=your_password
   DB_NAME=map_society
   JWT_SECRET=your_secret_key
   ```

4. 서버 실행:
   ```
   npm run dev
   ```

### 프론트엔드 설정
1. Flutter 프로젝트 디렉토리로 이동:
   ```
   cd src/frontend
   ```

2. 의존성 설치:
   ```
   flutter pub get
   ```

3. API 키 설정:
   - `lib/utils/api_keys.dart.example` 파일을 복사하여 `lib/utils/api_keys.dart` 생성
   - 실제 API 키 값으로 수정

4. 앱 실행:
   ```
   flutter run
   ```

### AI 모듈 설정 (선택사항)
1. Python 가상환경 생성 및 활성화:
   ```
   cd src/ai
   python -m venv venv
   # Windows
   venv\Scripts\activate
   # macOS/Linux
   source venv/bin/activate
   ```

2. 의존성 설치:
   ```
   pip install -r requirements.txt
   ```

3. OpenAI API 키 설정 (선택사항):
   - `.env.example` 파일을 복사하여 `.env` 파일 생성
   - OpenAI API 키 설정

## 주의사항

### 개발 시
- API 키와 같은 민감한 정보는 `.env` 또는 `api_keys.dart` 파일에 저장하고, 절대 Git에 커밋하지 마세요.
- 프론트엔드와 백엔드를 동시에 실행해야 앱이 올바르게 작동합니다.
- Windows에서 Git을 사용할 때 줄 바꿈 문자(LF/CRLF) 관련 경고가 발생할 수 있으나, 기능에는 영향이 없습니다.

### 배포 시
- 실제 배포 환경에서는 보안을 위해 환경 변수 값을 변경하세요.
- 프로덕션 환경에서는 `npm start` 명령어를 사용하여 서버를 실행하세요. 