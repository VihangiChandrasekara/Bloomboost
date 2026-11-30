-- ============================================================
--  BloomBoost MySQL Schema
--  Run this ONCE in phpMyAdmin or MySQL CLI to create all tables.
--
--  Steps:
--    1. Open phpMyAdmin → http://localhost/phpmyadmin
--    2. Create database: bloomboost
--    3. Select bloomboost → SQL tab → paste this file → Go
-- ============================================================

CREATE DATABASE IF NOT EXISTS bloomboost
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE bloomboost;

-- ─────────────────────────────────────────────────────────────
--  USERS
-- ─────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS users (
  id           INT AUTO_INCREMENT PRIMARY KEY,
  name         VARCHAR(120)  NOT NULL,
  email        VARCHAR(180)  NOT NULL UNIQUE,
  password     VARCHAR(255)  NOT NULL,
  location     VARCHAR(120)  DEFAULT 'Sri Lanka',
  zone         ENUM('wet','dry','intermediate','arid') DEFAULT 'wet',
  created_at   DATETIME      DEFAULT CURRENT_TIMESTAMP
);

-- ─────────────────────────────────────────────────────────────
--  PLANTS
-- ─────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS plants (
  id               INT AUTO_INCREMENT PRIMARY KEY,
  name             VARCHAR(120)  NOT NULL,
  scientific_name  VARCHAR(180)  DEFAULT '',
  icon_key         VARCHAR(50)   DEFAULT 'herb',
  image_url        TEXT          DEFAULT '',
  zone             VARCHAR(100)  DEFAULT 'wet',
  category         VARCHAR(60)   DEFAULT 'Herb',
  match_score      INT           DEFAULT 80,
  moisture_min     DECIMAL(5,1)  DEFAULT 50.0,
  moisture_max     DECIMAL(5,1)  DEFAULT 80.0,
  humidity_min     DECIMAL(5,1)  DEFAULT 60.0,
  humidity_max     DECIMAL(5,1)  DEFAULT 85.0,
  temp_min         DECIMAL(5,1)  DEFAULT 20.0,
  temp_max         DECIMAL(5,1)  DEFAULT 30.0,
  sunlight         VARCHAR(30)   DEFAULT 'Partial',
  tips             JSON,
  diseases         JSON,
  is_custom        BOOLEAN       DEFAULT FALSE,
  created_by       INT           DEFAULT NULL,
  created_at       DATETIME      DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (created_by) REFERENCES users(id) ON DELETE SET NULL
);

-- ─────────────────────────────────────────────────────────────
--  GARDEN PLANTS  (user's personal collection)
-- ─────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS garden_plants (
  id            INT AUTO_INCREMENT PRIMARY KEY,
  user_id       INT          NOT NULL,
  plant_id      INT          NOT NULL,
  nickname      VARCHAR(120) DEFAULT '',
  location      VARCHAR(120) DEFAULT 'Front Garden',
  health_status ENUM('healthy','warning','risk') DEFAULT 'healthy',
  added_date    DATE         DEFAULT (CURRENT_DATE),
  FOREIGN KEY (user_id)  REFERENCES users(id)  ON DELETE CASCADE,
  FOREIGN KEY (plant_id) REFERENCES plants(id) ON DELETE CASCADE,
  UNIQUE KEY unique_user_plant (user_id, plant_id)
);

-- ─────────────────────────────────────────────────────────────
--  SENSOR READINGS
-- ─────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS sensor_readings (
  id           INT AUTO_INCREMENT PRIMARY KEY,
  user_id      INT           NOT NULL,
  moisture     DECIMAL(5,1)  NOT NULL,
  humidity     DECIMAL(5,1)  NOT NULL,
  temperature  DECIMAL(5,1)  NOT NULL,
  light        DECIMAL(10,1) DEFAULT 0,
  recorded_at  DATETIME      DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- ─────────────────────────────────────────────────────────────
--  ALERTS
-- ─────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS alerts (
  id          INT AUTO_INCREMENT PRIMARY KEY,
  user_id     INT          NOT NULL,
  title       VARCHAR(120) NOT NULL,
  message     TEXT         NOT NULL,
  severity    ENUM('info','warning','critical','ok') DEFAULT 'info',
  is_read     BOOLEAN      DEFAULT FALSE,
  created_at  DATETIME     DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- ─────────────────────────────────────────────────────────────
--  USER ACTIVITY  (used by AI recommendation engine)
-- ─────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS user_activity (
  id          INT AUTO_INCREMENT PRIMARY KEY,
  user_id     INT         NOT NULL,
  plant_id    INT         NOT NULL,
  action      ENUM('view','add','remove') DEFAULT 'view',
  created_at  DATETIME    DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id)  REFERENCES users(id)  ON DELETE CASCADE,
  FOREIGN KEY (plant_id) REFERENCES plants(id) ON DELETE CASCADE
);
