-- Map Society Database Schema

-- 시/도 정보 테이블
CREATE TABLE IF NOT EXISTS city (
    city_id INT AUTO_INCREMENT PRIMARY KEY,
    city_name VARCHAR(50) NOT NULL,
    UNIQUE KEY (city_name)
);

-- 구/군 정보 테이블
CREATE TABLE IF NOT EXISTS district (
    district_id INT AUTO_INCREMENT PRIMARY KEY,
    city_id INT NOT NULL,
    district_name VARCHAR(50) NOT NULL,
    FOREIGN KEY (city_id) REFERENCES city(city_id),
    UNIQUE KEY (city_id, district_name)
);

-- 도로명 정보 테이블
CREATE TABLE IF NOT EXISTS road (
    road_id INT AUTO_INCREMENT PRIMARY KEY,
    district_id INT NOT NULL,
    road_name VARCHAR(100) NOT NULL,
    FOREIGN KEY (district_id) REFERENCES district(district_id),
    UNIQUE KEY (district_id, road_name)
);

-- 도로명 번호 블록 정보 테이블 (번호를 일정 범위로 블록화)
CREATE TABLE IF NOT EXISTS address_block (
    block_id INT AUTO_INCREMENT PRIMARY KEY,
    road_id INT NOT NULL,
    number_start INT NOT NULL,
    number_end INT NOT NULL,
    FOREIGN KEY (road_id) REFERENCES road(road_id),
    UNIQUE KEY (road_id, number_start, number_end)
);

-- 사용자 정보 테이블
CREATE TABLE IF NOT EXISTS user (
    user_id INT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(50) NOT NULL,
    email VARCHAR(100) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    last_login TIMESTAMP NULL,
    profile_image VARCHAR(255) NULL,
    font_preference VARCHAR(50) DEFAULT 'default',
    color_preference VARCHAR(50) DEFAULT 'default',
    UNIQUE KEY (username),
    UNIQUE KEY (email)
);

-- 코멘트 테이블
CREATE TABLE IF NOT EXISTS comment (
    comment_id INT AUTO_INCREMENT PRIMARY KEY,
    block_id INT NOT NULL,
    user_id INT NOT NULL,
    content TEXT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NULL ON UPDATE CURRENT_TIMESTAMP,
    likes INT DEFAULT 0,
    dislikes INT DEFAULT 0,
    FOREIGN KEY (block_id) REFERENCES address_block(block_id),
    FOREIGN KEY (user_id) REFERENCES user(user_id)
) PARTITION BY LIST COLUMNS(block_id) (
    -- 실제 파티션은 데이터 증가에 따라 동적으로 관리
    PARTITION p_default VALUES IN (1)
);

-- 좋아요/싫어요 기록 테이블
CREATE TABLE IF NOT EXISTS comment_reaction (
    reaction_id INT AUTO_INCREMENT PRIMARY KEY,
    comment_id INT NOT NULL,
    user_id INT NOT NULL,
    reaction_type ENUM('like', 'dislike') NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (comment_id) REFERENCES comment(comment_id),
    FOREIGN KEY (user_id) REFERENCES user(user_id),
    UNIQUE KEY (comment_id, user_id)
);

-- 친구 관계 테이블
CREATE TABLE IF NOT EXISTS friendship (
    friendship_id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    friend_id INT NOT NULL,
    status ENUM('pending', 'accepted', 'rejected') DEFAULT 'pending',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NULL ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES user(user_id),
    FOREIGN KEY (friend_id) REFERENCES user(user_id),
    UNIQUE KEY (user_id, friend_id)
);

-- 지역 별 채팅방 테이블
CREATE TABLE IF NOT EXISTS chat_room (
    room_id INT AUTO_INCREMENT PRIMARY KEY,
    district_id INT NOT NULL,
    room_name VARCHAR(100) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (district_id) REFERENCES district(district_id),
    UNIQUE KEY (district_id, room_name)
);

-- 채팅 메시지 테이블
CREATE TABLE IF NOT EXISTS chat_message (
    message_id INT AUTO_INCREMENT PRIMARY KEY,
    room_id INT NOT NULL,
    user_id INT NOT NULL,
    content TEXT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (room_id) REFERENCES chat_room(room_id),
    FOREIGN KEY (user_id) REFERENCES user(user_id)
) PARTITION BY RANGE (UNIX_TIMESTAMP(created_at)) (
    -- 실제 파티션은 날짜 기준으로 동적으로 관리
    PARTITION p_default VALUES LESS THAN (MAXVALUE)
);

-- 인덱스 추가
CREATE INDEX idx_comment_block_id ON comment(block_id);
CREATE INDEX idx_comment_user_id ON comment(user_id);
CREATE INDEX idx_comment_created_at ON comment(created_at);
CREATE INDEX idx_chat_message_room_id ON chat_message(room_id);
CREATE INDEX idx_chat_message_user_id ON chat_message(user_id);
CREATE INDEX idx_chat_message_created_at ON chat_message(created_at); 