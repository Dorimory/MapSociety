import React, { useState } from 'react';
import './CommentCard.css';

/**
 * Comment card component that displays a single comment with like/dislike functionality
 * 
 * @param {Object} props - Component props
 * @param {Object} props.comment - Comment data
 * @param {Function} props.onReactionChange - Callback function when reaction changes
 * @param {boolean} props.isAuthenticated - Whether user is authenticated
 */
const CommentCard = ({ comment, onReactionChange, isAuthenticated }) => {
  const [isReacting, setIsReacting] = useState(false);

  // Calculate time ago from now
  const getTimeAgo = (timestamp) => {
    const now = new Date();
    const commentTime = new Date(timestamp);
    const diffInSeconds = Math.floor((now - commentTime) / 1000);
    
    if (diffInSeconds < 60) {
      return `${diffInSeconds}초 전`;
    } else if (diffInSeconds < 3600) {
      return `${Math.floor(diffInSeconds / 60)}분 전`;
    } else if (diffInSeconds < 86400) {
      return `${Math.floor(diffInSeconds / 3600)}시간 전`;
    } else if (diffInSeconds < 604800) {
      return `${Math.floor(diffInSeconds / 86400)}일 전`;
    } else {
      return commentTime.toLocaleDateString('ko-KR');
    }
  };

  // Handle reaction click
  const handleReaction = async (type) => {
    if (!isAuthenticated) {
      alert('로그인이 필요합니다.');
      return;
    }
    
    if (isReacting) return;
    
    // If clicked on the same reaction, remove it
    const newReaction = comment.user_reaction === type ? null : type;
    
    setIsReacting(true);
    try {
      await onReactionChange(comment.comment_id, newReaction);
    } catch (error) {
      console.error('Reaction error:', error);
    } finally {
      setIsReacting(false);
    }
  };

  return (
    <div className="comment-card">
      <div className="comment-header">
        <div className="comment-user">{comment.username}</div>
        <div className="comment-time">{getTimeAgo(comment.created_at)}</div>
      </div>
      
      <div className="comment-content">{comment.content}</div>
      
      <div className="comment-actions">
        <button 
          className={`reaction-btn like-btn ${comment.user_reaction === 'like' ? 'active' : ''}`}
          onClick={() => handleReaction('like')}
          disabled={isReacting}
        >
          <span className="reaction-icon">👍</span>
          <span className="reaction-count">{comment.likes}</span>
        </button>
        
        <button 
          className={`reaction-btn dislike-btn ${comment.user_reaction === 'dislike' ? 'active' : ''}`}
          onClick={() => handleReaction('dislike')}
          disabled={isReacting}
        >
          <span className="reaction-icon">👎</span>
          <span className="reaction-count">{comment.dislikes}</span>
        </button>
      </div>
    </div>
  );
};

export default CommentCard; 