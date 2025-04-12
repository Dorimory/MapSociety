import requests
import os
import json
import numpy as np
import pandas as pd
from collections import Counter
from dotenv import load_dotenv
from transformers import pipeline, AutoModelForSequenceClassification, AutoTokenizer

# 환경 변수 로드
load_dotenv()

class CommunityVibeAnalyzer:
    """
    커뮤니티 분위기 분석기
    
    지역별 코멘트를 분석하여 해당 지역의 전반적인 분위기를 요약합니다.
    """
    
    def __init__(self, use_openai=False):
        """
        Parameters
        ----------
        use_openai : bool, default=False
            OpenAI API를 사용할지 여부. False인 경우 로컬 모델 사용
        """
        self.use_openai = use_openai
        
        if not use_openai:
            # Huggingface 모델 로드
            model_name = "klue/bert-base-multilingual-cased"  # 한국어를 지원하는 다국어 모델
            
            try:
                self.tokenizer = AutoTokenizer.from_pretrained(model_name)
                self.model = AutoModelForSequenceClassification.from_pretrained(model_name)
                self.sentiment_pipeline = pipeline(
                    "sentiment-analysis", 
                    model=self.model, 
                    tokenizer=self.tokenizer
                )
            except Exception as e:
                print(f"모델 로드 실패: {e}")
                print("기본 영어 감성 분석 모델을 사용합니다.")
                self.sentiment_pipeline = pipeline("sentiment-analysis")
        else:
            # OpenAI API 키 확인
            self.api_key = os.getenv("OPENAI_API_KEY")
            if not self.api_key:
                raise ValueError("OpenAI API 키가 설정되지 않았습니다. .env 파일에 OPENAI_API_KEY를 설정하세요.")
    
    def analyze_sentiment(self, text):
        """
        텍스트의 감성 분석
        
        Parameters
        ----------
        text : str
            분석할 텍스트
            
        Returns
        -------
        str
            감성 (positive, neutral, negative)
        float
            감성 점수 (0~1)
        """
        if not self.use_openai:
            # 로컬 모델 사용
            try:
                result = self.sentiment_pipeline(text)[0]
                label = result['label']
                score = result['score']
                
                # 모델 출력에 따라 감성 결정
                if 'positive' in label.lower():
                    sentiment = 'positive'
                elif 'negative' in label.lower():
                    sentiment = 'negative'
                else:
                    sentiment = 'neutral'
                
                return sentiment, score
            except Exception as e:
                print(f"감성 분석 오류: {e}")
                return 'neutral', 0.5
        else:
            # OpenAI API 사용
            try:
                response = requests.post(
                    "https://api.openai.com/v1/chat/completions",
                    headers={
                        "Authorization": f"Bearer {self.api_key}",
                        "Content-Type": "application/json"
                    },
                    json={
                        "model": "gpt-3.5-turbo",
                        "messages": [
                            {"role": "system", "content": "텍스트의 감성을 분석하고 'positive', 'neutral', 'negative' 중 하나와 신뢰도 점수(0~1)를 JSON 형식으로 반환해주세요."},
                            {"role": "user", "content": text}
                        ],
                        "temperature": 0.3,
                        "max_tokens": 50
                    }
                )
                
                response_data = response.json()
                result = json.loads(response_data['choices'][0]['message']['content'])
                
                return result['sentiment'], result['score']
            except Exception as e:
                print(f"OpenAI API 오류: {e}")
                return 'neutral', 0.5
    
    def analyze_community_vibe(self, comments):
        """
        커뮤니티 분위기 분석
        
        Parameters
        ----------
        comments : list of str
            분석할 코멘트 목록
            
        Returns
        -------
        dict
            분석 결과
        """
        if not comments:
            return {
                "overall_sentiment": "neutral",
                "sentiment_distribution": {
                    "positive": 0,
                    "neutral": 0,
                    "negative": 0
                },
                "average_score": 0.5,
                "summary": "데이터가 충분하지 않습니다."
            }
        
        results = []
        
        # 각 코멘트의 감성 분석
        for comment in comments:
            sentiment, score = self.analyze_sentiment(comment)
            results.append({
                "text": comment,
                "sentiment": sentiment,
                "score": score
            })
        
        # 감성 분포 계산
        sentiments = [r['sentiment'] for r in results]
        sentiment_counts = Counter(sentiments)
        total_comments = len(sentiments)
        
        sentiment_distribution = {
            "positive": sentiment_counts.get('positive', 0) / total_comments,
            "neutral": sentiment_counts.get('neutral', 0) / total_comments,
            "negative": sentiment_counts.get('negative', 0) / total_comments
        }
        
        # 전체 평균 점수 계산
        avg_score = np.mean([r['score'] for r in results])
        
        # 전반적인 분위기 결정
        max_sentiment = max(sentiment_distribution.items(), key=lambda x: x[1])[0]
        
        # 분위기 요약
        summary = self._generate_summary(comments, sentiment_distribution, max_sentiment)
        
        return {
            "overall_sentiment": max_sentiment,
            "sentiment_distribution": sentiment_distribution,
            "average_score": float(avg_score),
            "summary": summary
        }
    
    def _generate_summary(self, comments, sentiment_distribution, overall_sentiment):
        """
        분위기 요약 생성
        
        Parameters
        ----------
        comments : list of str
            코멘트 목록
        sentiment_distribution : dict
            감성 분포
        overall_sentiment : str
            전반적인 분위기
            
        Returns
        -------
        str
            분위기 요약
        """
        if self.use_openai:
            try:
                # OpenAI API를 사용한 요약 생성
                comments_text = "\n".join(comments[:10])  # 처음 10개 코멘트만 사용
                
                response = requests.post(
                    "https://api.openai.com/v1/chat/completions",
                    headers={
                        "Authorization": f"Bearer {self.api_key}",
                        "Content-Type": "application/json"
                    },
                    json={
                        "model": "gpt-3.5-turbo",
                        "messages": [
                            {"role": "system", "content": "다음 코멘트들의 전반적인 분위기를 한 문장으로 요약해주세요."},
                            {"role": "user", "content": f"코멘트들:\n{comments_text}\n\n감성 분포: {sentiment_distribution}\n전반적인 분위기: {overall_sentiment}"}
                        ],
                        "temperature": 0.5,
                        "max_tokens": 100
                    }
                )
                
                response_data = response.json()
                summary = response_data['choices'][0]['message']['content'].strip()
                
                return summary
            except Exception as e:
                print(f"OpenAI API 요약 오류: {e}")
        
        # 기본 요약 (OpenAI API 사용하지 않거나 오류 발생 시)
        pos = sentiment_distribution['positive']
        neg = sentiment_distribution['negative']
        neu = sentiment_distribution['neutral']
        
        if overall_sentiment == 'positive':
            return f"이 지역은 긍정적인 코멘트({pos:.1%})가 많으며, 전반적으로 좋은 평가를 받고 있습니다."
        elif overall_sentiment == 'negative':
            return f"이 지역은 부정적인 코멘트({neg:.1%})가 많으며, 일부 문제점들이 언급되고 있습니다."
        else:
            return f"이 지역은 중립적인 코멘트({neu:.1%})가 많으며, 다양한 의견이 공존합니다."

# 테스트 코드
if __name__ == "__main__":
    # 테스트 코멘트
    test_comments = [
        "이 동네 조용하고 살기 좋아요.",
        "주변에 편의시설이 많아서 편리해요.",
        "최근에 교통이 좀 불편해졌어요.",
        "밤에 치안이 걱정돼요.",
        "공원이 가까워서 산책하기 좋아요.",
        "주차 공간이 부족해서 힘들어요.",
        "이웃들이 친절해서 좋아요.",
        "최근에 맛집이 많이 생겨서 좋아요.",
        "집값이 너무 비싸요.",
        "학교가 가까워서 아이들 키우기 좋아요."
    ]
    
    # 로컬 모델 사용
    print("=== 로컬 모델 사용 ===")
    analyzer = CommunityVibeAnalyzer(use_openai=False)
    result = analyzer.analyze_community_vibe(test_comments)
    print(json.dumps(result, indent=2, ensure_ascii=False))
    
    # OpenAI API 사용 (API 키가 설정된 경우에만)
    api_key = os.getenv("OPENAI_API_KEY")
    if api_key:
        print("\n=== OpenAI API 사용 ===")
        analyzer = CommunityVibeAnalyzer(use_openai=True)
        result = analyzer.analyze_community_vibe(test_comments)
        print(json.dumps(result, indent=2, ensure_ascii=False)) 