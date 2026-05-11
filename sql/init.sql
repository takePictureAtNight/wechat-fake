-- wx-app 数据库初始化 (MySQL 8.0+)
CREATE DATABASE IF NOT EXISTS wx_app DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE wx_app;

DROP TABLE IF EXISTS chat_message;
DROP TABLE IF EXISTS moment_visible_group;
DROP TABLE IF EXISTS moment;
DROP TABLE IF EXISTS friend_request;
DROP TABLE IF EXISTS friend_link;
DROP TABLE IF EXISTS group_invite_code;
DROP TABLE IF EXISTS group_member;
DROP TABLE IF EXISTS chat_group;
DROP TABLE IF EXISTS sys_user;

CREATE TABLE sys_user (
  id BIGINT NOT NULL AUTO_INCREMENT,
  username VARCHAR(64) NOT NULL,
  password VARCHAR(128) NOT NULL,
  nickname VARCHAR(64) NOT NULL,
  avatar_url MEDIUMTEXT DEFAULT NULL,
  role VARCHAR(16) NOT NULL DEFAULT 'USER' COMMENT 'USER, ADMIN',
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uk_username (username)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE chat_group (
  id BIGINT NOT NULL AUTO_INCREMENT,
  name VARCHAR(128) NOT NULL,
  owner_user_id BIGINT NOT NULL,
  avatar_url MEDIUMTEXT DEFAULT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_owner (owner_user_id),
  CONSTRAINT fk_group_owner FOREIGN KEY (owner_user_id) REFERENCES sys_user (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE group_member (
  id BIGINT NOT NULL AUTO_INCREMENT,
  group_id BIGINT NOT NULL,
  user_id BIGINT NOT NULL,
  role_in_group VARCHAR(16) NOT NULL DEFAULT 'MEMBER' COMMENT 'OWNER, MEMBER',
  joined_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uk_group_user (group_id, user_id),
  KEY idx_user (user_id),
  CONSTRAINT fk_gm_group FOREIGN KEY (group_id) REFERENCES chat_group (id),
  CONSTRAINT fk_gm_user FOREIGN KEY (user_id) REFERENCES sys_user (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE group_invite_code (
  id BIGINT NOT NULL AUTO_INCREMENT,
  group_id BIGINT NOT NULL,
  code VARCHAR(32) NOT NULL,
  creator_user_id BIGINT NOT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uk_code (code),
  KEY idx_group (group_id),
  CONSTRAINT fk_gic_group FOREIGN KEY (group_id) REFERENCES chat_group (id),
  CONSTRAINT fk_gic_creator FOREIGN KEY (creator_user_id) REFERENCES sys_user (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE friend_link (
  id BIGINT NOT NULL AUTO_INCREMENT,
  user_a BIGINT NOT NULL COMMENT '较小 user_id',
  user_b BIGINT NOT NULL COMMENT '较大 user_id',
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uk_pair (user_a, user_b),
  CONSTRAINT fk_fa FOREIGN KEY (user_a) REFERENCES sys_user (id),
  CONSTRAINT fk_fb FOREIGN KEY (user_b) REFERENCES sys_user (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE friend_request (
  id BIGINT NOT NULL AUTO_INCREMENT,
  from_user_id BIGINT NOT NULL,
  to_user_id BIGINT NOT NULL,
  status VARCHAR(16) NOT NULL DEFAULT 'PENDING' COMMENT 'PENDING, ACCEPTED, REJECTED',
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_to (to_user_id, status),
  KEY idx_from (from_user_id),
  CONSTRAINT fk_fr_from FOREIGN KEY (from_user_id) REFERENCES sys_user (id),
  CONSTRAINT fk_fr_to FOREIGN KEY (to_user_id) REFERENCES sys_user (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE moment (
  id BIGINT NOT NULL AUTO_INCREMENT,
  user_id BIGINT NOT NULL,
  content TEXT NOT NULL,
  image_urls TEXT DEFAULT NULL COMMENT 'JSON 数组字符串',
  visibility VARCHAR(16) NOT NULL COMMENT 'ALL, SELF, GROUPS',
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_user_time (user_id, created_at),
  CONSTRAINT fk_m_user FOREIGN KEY (user_id) REFERENCES sys_user (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE moment_visible_group (
  moment_id BIGINT NOT NULL,
  group_id BIGINT NOT NULL,
  PRIMARY KEY (moment_id, group_id),
  CONSTRAINT fk_mvg_moment FOREIGN KEY (moment_id) REFERENCES moment (id) ON DELETE CASCADE,
  CONSTRAINT fk_mvg_group FOREIGN KEY (group_id) REFERENCES chat_group (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE chat_message (
  id BIGINT NOT NULL AUTO_INCREMENT,
  sender_id BIGINT NOT NULL,
  receiver_user_id BIGINT DEFAULT NULL COMMENT '私聊对方',
  group_id BIGINT DEFAULT NULL COMMENT '群聊',
  content TEXT NOT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_private (sender_id, receiver_user_id, created_at),
  KEY idx_private_rev (receiver_user_id, sender_id, created_at),
  KEY idx_group (group_id, created_at),
  CONSTRAINT fk_msg_sender FOREIGN KEY (sender_id) REFERENCES sys_user (id),
  CONSTRAINT fk_msg_recv FOREIGN KEY (receiver_user_id) REFERENCES sys_user (id),
  CONSTRAINT fk_msg_group FOREIGN KEY (group_id) REFERENCES chat_group (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
