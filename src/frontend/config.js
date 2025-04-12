/**
 * 프론트엔드 설정 파일
 */

// API 서버 기본 URL
export const API_BASE_URL = process.env.REACT_APP_API_URL || 'http://localhost:3000';

// 인증 관련 설정
export const AUTH_CONFIG = {
  tokenKey: 'map_society_token', // 로컬 스토리지 토큰 키
  expiresInDays: 1, // 토큰 유효 기간 (일)
};

// 지도 관련 설정
export const MAP_CONFIG = {
  defaultCenter: { lat: 37.5665, lng: 126.9780 }, // 서울
  defaultZoom: 15,
  minZoom: 13,
  maxZoom: 18,
};

// UI 테마 설정
export const UI_CONFIG = {
  theme: 'dark', // 'dark' 또는 'light'
  
  // 사용자 정의 가능한 폰트 목록
  availableFonts: [
    { id: 'default', name: '기본', value: 'system-ui, -apple-system, sans-serif' },
    { id: 'casual', name: '캐주얼', value: 'Comic Sans MS, cursive, sans-serif' },
    { id: 'serious', name: '클래식', value: 'Times New Roman, Times, serif' },
    { id: 'modern', name: '모던', value: 'Roboto, Helvetica, Arial, sans-serif' },
  ],
  
  // 사용자 정의 가능한 색상 목록
  availableColors: [
    { id: 'default', name: '기본', value: '#FFFFFF' },
    { id: 'green', name: '그린', value: '#33AA66' },
    { id: 'blue', name: '블루', value: '#3399FF' },
    { id: 'purple', name: '퍼플', value: '#9933CC' },
    { id: 'orange', name: '오렌지', value: '#FF9933' },
  ],
  
  // 고급 사용자 기준 (좋아요 수)
  premiumUserThreshold: 50,
};

// API 엔드포인트
export const API_ENDPOINTS = {
  auth: {
    register: '/auth/register',
    login: '/auth/login',
  },
  locations: {
    base: '/locations',
    comments: (blockId) => `/locations/${blockId}/comments`,
  },
  comments: {
    reaction: (commentId) => `/comments/${commentId}/reaction`,
  },
  user: {
    profile: '/user/profile',
  },
  districts: {
    chatRooms: (districtId) => `/districts/${districtId}/chat-rooms`,
  },
  chatRooms: {
    messages: (roomId) => `/chat-rooms/${roomId}/messages`,
  },
};

// 에러 메시지
export const ERROR_MESSAGES = {
  network: '네트워크 연결에 문제가 있습니다.',
  unauthorized: '로그인이 필요합니다.',
  forbidden: '접근 권한이 없습니다.',
  notFound: '찾을 수 없습니다.',
  server: '서버 오류가 발생했습니다.',
  unknown: '알 수 없는 오류가 발생했습니다.',
};

// 폼 검증 설정
export const VALIDATION_CONFIG = {
  username: {
    minLength: 3,
    maxLength: 20,
    pattern: /^[a-zA-Z0-9가-힣_]+$/,
    message: '사용자 이름은 3-20자의 영문, 숫자, 한글, 밑줄만 가능합니다.',
  },
  password: {
    minLength: 6,
    message: '비밀번호는 최소 6자 이상이어야 합니다.',
  },
  comment: {
    maxLength: 500,
    message: '댓글은 500자 이내로 작성해주세요.',
  },
}; 