-- ============================================================
--  BloomBoost Database Schema
--  Database: bloomboost
--  Server:   XAMPP MySQL (localhost:3306)
--
--  HOW TO USE:
--  1. Open phpMyAdmin (http://localhost/phpmyadmin)
--  2. Click on the 'bloomboost' database in the left panel
--  3. Click the 'SQL' tab at the top
--  4. Paste this entire file and click 'Go'
-- ============================================================

USE bloomboost;

-- ─────────────────────────────────────────
-- 1. USERS TABLE
--    Stores registered user accounts
-- ─────────────────────────────────────────
CREATE TABLE IF NOT EXISTS users (
    id          INT AUTO_INCREMENT PRIMARY KEY,
    name        VARCHAR(100)        NOT NULL,
    email       VARCHAR(150)        NOT NULL UNIQUE,
    password    VARCHAR(255)        NOT NULL,   -- bcrypt hashed
    location    VARCHAR(100)        DEFAULT 'Sri Lanka',
    zone        ENUM('wet','dry','intermediate','arid') DEFAULT 'wet',
    created_at  DATETIME            DEFAULT CURRENT_TIMESTAMP,
    updated_at  DATETIME            DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- ─────────────────────────────────────────
-- 2. PLANTS TABLE
--    Master list of all available plants
-- ─────────────────────────────────────────
CREATE TABLE IF NOT EXISTS plants (
    id              INT AUTO_INCREMENT PRIMARY KEY,
    name            VARCHAR(100)    NOT NULL,
    scientific_name VARCHAR(150),
    category        VARCHAR(50),                -- Herb, Fruit, Vegetable, Spice, Flower, Other
    zone            VARCHAR(50),                -- comma-separated: wet,dry,intermediate
    image_url       TEXT,
    moisture_min    FLOAT           DEFAULT 50,
    moisture_max    FLOAT           DEFAULT 80,
    humidity_min    FLOAT           DEFAULT 60,
    humidity_max    FLOAT           DEFAULT 85,
    temp_min        FLOAT           DEFAULT 20,
    temp_max        FLOAT           DEFAULT 30,
    sunlight        VARCHAR(50)     DEFAULT 'Partial',  -- Full Sun / Partial / Shade
    match_score     INT             DEFAULT 80,
    tips            TEXT,                       -- JSON array of tips stored as string
    is_custom       BOOLEAN         DEFAULT FALSE,
    created_by      INT             DEFAULT NULL,  -- NULL = system plant, user_id = custom plant
    created_at      DATETIME        DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (created_by) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- ─────────────────────────────────────────
-- 3. GARDEN_PLANTS TABLE
--    Plants added to a specific user's garden
-- ─────────────────────────────────────────
CREATE TABLE IF NOT EXISTS garden_plants (
    id          INT AUTO_INCREMENT PRIMARY KEY,
    user_id     INT             NOT NULL,
    plant_id    INT             NOT NULL,
    nickname    VARCHAR(100),
    location    VARCHAR(100)    DEFAULT 'Front Garden',
    added_date  DATETIME        DEFAULT CURRENT_TIMESTAMP,
    health_status ENUM('healthy','warning','risk') DEFAULT 'healthy',
    FOREIGN KEY (user_id)  REFERENCES users(id)  ON DELETE CASCADE,
    FOREIGN KEY (plant_id) REFERENCES plants(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- ─────────────────────────────────────────
-- 4. SENSOR_READINGS TABLE
--    IoT sensor data pushed by ESP32/Arduino
--    Each reading is linked to a user (garden)
-- ─────────────────────────────────────────
CREATE TABLE IF NOT EXISTS sensor_readings (
    id              INT AUTO_INCREMENT PRIMARY KEY,
    user_id         INT             NOT NULL,
    moisture        FLOAT           NOT NULL,    -- % 0-100
    humidity        FLOAT           NOT NULL,    -- % 0-100
    temperature     FLOAT           NOT NULL,    -- °C
    light           FLOAT           NOT NULL,    -- lux
    recorded_at     DATETIME        DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Index for fast latest-reading queries
CREATE INDEX idx_sensor_user_time ON sensor_readings(user_id, recorded_at DESC);


-- ─────────────────────────────────────────
-- 5. ALERTS TABLE
--    System or sensor-triggered alerts
-- ─────────────────────────────────────────
CREATE TABLE IF NOT EXISTS alerts (
    id          INT AUTO_INCREMENT PRIMARY KEY,
    user_id     INT             NOT NULL,
    title       VARCHAR(150)    NOT NULL,
    message     TEXT            NOT NULL,
    severity    ENUM('info','warning','critical','ok') DEFAULT 'info',
    is_read     BOOLEAN         DEFAULT FALSE,
    created_at  DATETIME        DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- ─────────────────────────────────────────
-- 6. HEALTH_PREDICTIONS TABLE
--    AI health prediction results per garden plant
-- ─────────────────────────────────────────
CREATE TABLE IF NOT EXISTS health_predictions (
    id              INT AUTO_INCREMENT PRIMARY KEY,
    garden_plant_id INT             NOT NULL,
    status          ENUM('healthy','warning','risk') DEFAULT 'healthy',
    confidence      FLOAT           DEFAULT 0.75,
    label           VARCHAR(100),
    advice          TEXT,
    issues          TEXT,           -- JSON array of issue strings
    predicted_at    DATETIME        DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (garden_plant_id) REFERENCES garden_plants(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- ─────────────────────────────────────────
-- 7. USER_ACTIVITY TABLE
--    Tracks user interactions for AI preference learning
--    (which plants they view, add, search)
-- ─────────────────────────────────────────
CREATE TABLE IF NOT EXISTS user_activity (
    id          INT AUTO_INCREMENT PRIMARY KEY,
    user_id     INT             NOT NULL,
    plant_id    INT             NOT NULL,
    action      ENUM('view','add','search','remove') NOT NULL,
    recorded_at DATETIME        DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id)  REFERENCES users(id)  ON DELETE CASCADE,
    FOREIGN KEY (plant_id) REFERENCES plants(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- ─────────────────────────────────────────
-- 8. PLANT_RECOMMENDATIONS TABLE
--    Cached AI recommendation results
-- ─────────────────────────────────────────
CREATE TABLE IF NOT EXISTS plant_recommendations (
    id              INT AUTO_INCREMENT PRIMARY KEY,
    user_id         INT             NOT NULL,
    plant_id        INT             NOT NULL,
    score           FLOAT           DEFAULT 0.0,   -- 0.0–1.0 recommendation score
    reason          VARCHAR(255),                  -- "Matches your zone and climate"
    generated_at    DATETIME        DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id)  REFERENCES users(id)  ON DELETE CASCADE,
    FOREIGN KEY (plant_id) REFERENCES plants(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
