import numpy as np
import pandas as pd
from sklearn.model_selection import train_test_split
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression
from sklearn.neural_network import MLPClassifier
from sklearn.pipeline import Pipeline
from sklearn.metrics import classification_report, accuracy_score
import joblib
import re
import os

class AdFilterModel:
    """
    광고 필터링을 위한 머신러닝 모델
    
    텍스트 데이터를 분석하여 광고성 콘텐츠를 탐지합니다.
    """
    
    def __init__(self, model_type='logistic'):
        """
        Parameters
        ----------
        model_type : str, default='logistic'
            사용할 모델 유형. 'logistic' 또는 'mlp'
        """
        self.model_type = model_type
        self.model_path = os.path.join(os.path.dirname(__file__), 'models', f'ad_filter_{model_type}.pkl')
        self.vectorizer = TfidfVectorizer(
            max_features=10000,
            ngram_range=(1, 2),
            min_df=2
        )
        
        if model_type == 'logistic':
            self.classifier = LogisticRegression(
                C=1.0,
                class_weight='balanced',
                max_iter=1000,
                random_state=42
            )
        elif model_type == 'mlp':
            self.classifier = MLPClassifier(
                hidden_layer_sizes=(100, 50),
                activation='relu',
                solver='adam',
                alpha=0.0001,
                batch_size=200,
                learning_rate='adaptive',
                max_iter=500,
                random_state=42
            )
        else:
            raise ValueError("model_type must be 'logistic' or 'mlp'")
        
        self.pipeline = Pipeline([
            ('vectorizer', self.vectorizer),
            ('classifier', self.classifier)
        ])
        
        self.is_trained = False
        
    def preprocess_text(self, text):
        """
        텍스트 전처리
        
        Parameters
        ----------
        text : str
            전처리할 텍스트
            
        Returns
        -------
        str
            전처리된 텍스트
        """
        # 소문자 변환
        text = text.lower()
        
        # URL 제거
        text = re.sub(r'https?://\S+|www\.\S+', '', text)
        
        # 특수문자 제거
        text = re.sub(r'[^\w\s가-힣]', '', text)
        
        # 여러 공백 제거
        text = re.sub(r'\s+', ' ', text).strip()
        
        return text
    
    def train(self, X, y):
        """
        모델 학습
        
        Parameters
        ----------
        X : array-like of shape (n_samples,)
            학습 데이터 (텍스트)
        y : array-like of shape (n_samples,)
            레이블 (0: 일반, 1: 광고)
            
        Returns
        -------
        self
        """
        # 텍스트 전처리
        X_processed = [self.preprocess_text(text) for text in X]
        
        # 학습/검증 분할
        X_train, X_val, y_train, y_val = train_test_split(
            X_processed, y, test_size=0.2, random_state=42, stratify=y
        )
        
        # 모델 학습
        self.pipeline.fit(X_train, y_train)
        
        # 검증
        y_val_pred = self.pipeline.predict(X_val)
        accuracy = accuracy_score(y_val, y_val_pred)
        report = classification_report(y_val, y_val_pred)
        
        print(f"Validation Accuracy: {accuracy:.4f}")
        print("Classification Report:")
        print(report)
        
        self.is_trained = True
        
        # 모델 저장
        os.makedirs(os.path.dirname(self.model_path), exist_ok=True)
        joblib.dump(self.pipeline, self.model_path)
        
        return self
    
    def predict(self, text):
        """
        텍스트가 광고인지 예측
        
        Parameters
        ----------
        text : str
            예측할 텍스트
            
        Returns
        -------
        int
            예측 결과 (0: 일반, 1: 광고)
        float
            광고일 확률
        """
        if not self.is_trained:
            try:
                self.load_model()
            except:
                raise RuntimeError("모델이 학습되지 않았거나 로드할 수 없습니다.")
        
        # 텍스트 전처리
        processed_text = self.preprocess_text(text)
        
        # 예측
        pred = self.pipeline.predict([processed_text])[0]
        prob = self.pipeline.predict_proba([processed_text])[0][1]
        
        return int(pred), float(prob)
    
    def load_model(self):
        """저장된 모델 로드"""
        self.pipeline = joblib.load(self.model_path)
        self.is_trained = True
        return self
    
    def save_model(self):
        """모델 저장"""
        if not self.is_trained:
            raise RuntimeError("학습되지 않은 모델은 저장할 수 없습니다.")
            
        os.makedirs(os.path.dirname(self.model_path), exist_ok=True)
        joblib.dump(self.pipeline, self.model_path)
    
# 샘플 데이터로 모델 테스트
if __name__ == "__main__":
    # 샘플 데이터 생성 (실제 구현 시 실제 데이터로 대체)
    sample_texts = [
        "오늘 날씨가 정말 좋네요.",
        "이 식당 음식이 맛있어요, 추천합니다!",
        "여기 근처에 주차하기 좋은 곳 알려주세요.",
        "이 동네 살기 어때요? 조용한가요?",
        "최저가 상품! 지금 바로 구매하세요!",
        "라인 친추하고 할인쿠폰 받아가세요!",
        "신규가입 시 5천원 즉시할인! 링크클릭!",
        "상담문의 010-1234-5678로 연락주세요.",
        "이벤트 참여하고 경품 받아가세요! 기간한정!",
        "오픈 이벤트! 선착순 100명 무료!"
    ]
    
    # 샘플 레이블 (0: 일반, 1: 광고)
    sample_labels = [0, 0, 0, 0, 1, 1, 1, 1, 1, 1]
    
    # 모델 인스턴스 생성 및 학습
    model = AdFilterModel(model_type='logistic')
    model.train(sample_texts, sample_labels)
    
    # 테스트
    test_texts = [
        "이 지역 맛집 추천해주세요!",
        "최신상품 50% 할인! 지금 구매하세요!"
    ]
    
    for text in test_texts:
        is_ad, prob = model.predict(text)
        print(f"Text: {text}")
        print(f"Is Ad: {'예' if is_ad else '아니오'}")
        print(f"Probability: {prob:.4f}")
        print("-" * 50) 