-- ============================================================
--  BloomBoost Seed Data
--  Run AFTER schema.sql
--
--  HOW TO USE:
--  1. Open phpMyAdmin → bloomboost database → SQL tab
--  2. Paste this file and click 'Go'
-- ============================================================

USE bloomboost;

-- ─────────────────────────────────────────
-- SEED PLANTS TABLE
-- These are the system plants (same as Flutter plant_database.dart)
-- ─────────────────────────────────────────
INSERT INTO plants (id, name, scientific_name, category, zone, image_url,
    moisture_min, moisture_max, humidity_min, humidity_max,
    temp_min, temp_max, sunlight, match_score, tips, is_custom, created_by)
VALUES

-- 1. Gotukola
(1, 'Gotukola', 'Centella asiatica', 'Herb', 'wet,intermediate',
    'assets/images/gotukola.jpg',
    60, 80, 70, 90, 22, 28, 'Partial', 95,
    '["Water twice daily in dry season","Grows well in shaded areas","Rich in antioxidants – harvest regularly"]',
    FALSE, NULL),

-- 2. Jak Fruit
(2, 'Jak Fruit', 'Artocarpus heterophyllus', 'Fruit', 'wet,intermediate',
    'assets/images/jackfruit.png',
    55, 75, 70, 85, 22, 30, 'Full Sun', 88,
    '["Deep roots – avoid waterlogging","Common in Sri Lanka tropical home gardens","Mulch base to retain moisture"]',
    FALSE, NULL),

-- 3. Banana
(3, 'Banana', 'Musa acuminata', 'Fruit', 'wet,intermediate,dry',
    'https://images.unsplash.com/photo-1571771894821-ce9b6c11b08e?w=400',
    65, 80, 65, 85, 24, 30, 'Full Sun', 86,
    '["Needs shelter from strong winds","High potassium feeder","Remove older outer leaves regularly"]',
    FALSE, NULL),

-- 4. Tomato
(4, 'Tomato', 'Solanum lycopersicum', 'Vegetable', 'intermediate,wet',
    'https://images.unsplash.com/photo-1592924357228-91a4daadcfea?w=400',
    60, 75, 60, 80, 20, 28, 'Full Sun', 82,
    '["Support with stakes as plant grows","Water consistently to prevent blossom-end rot","Remove suckers for bigger fruits"]',
    FALSE, NULL),

-- 5. Eggplant
(5, 'Eggplant', 'Solanum melongena', 'Vegetable', 'dry,intermediate',
    'assets/images/eggplant.png',
    50, 70, 50, 70, 22, 32, 'Full Sun', 80,
    '["Water regularly – inconsistency causes bitter fruit","Watch for whitefly infestations","Harvest when glossy"]',
    FALSE, NULL),

-- 6. Curry Leaf
(6, 'Curry Leaf', 'Murraya koenigii', 'Herb', 'wet,intermediate,dry',
    'assets/images/curry_leaf.jpg',
    40, 65, 50, 75, 18, 35, 'Full Sun', 90,
    '["Drought tolerant once established","Prune regularly to encourage bushy growth","Rich aromatic leaves used in Sri Lankan cuisine"]',
    FALSE, NULL),

-- 7. Coconut
(7, 'Coconut', 'Cocos nucifera', 'Fruit', 'wet,intermediate',
    'assets/images/coconut.jpg',
    60, 80, 70, 90, 25, 35, 'Full Sun', 85,
    '["Needs full sun and warm climate","Salt tolerant – good for coastal areas","Takes 6-10 years to first fruit"]',
    FALSE, NULL),

-- 8. Moringa
(8, 'Moringa', 'Moringa oleifera', 'Herb', 'dry,intermediate',
    'assets/images/moringa.jpg',
    30, 60, 40, 70, 20, 38, 'Full Sun', 78,
    '["Extremely drought tolerant","Fast growing – harvest leaves within 3 months","Known as the drumstick tree – all parts edible"]',
    FALSE, NULL),

-- 9. Capsicum / Bell Pepper
(9, 'Capsicum', 'Capsicum annuum', 'Vegetable', 'intermediate,dry',
    'https://images.unsplash.com/photo-1563565375-f3fdfdbefa83?w=400',
    55, 75, 55, 75, 20, 30, 'Full Sun', 77,
    '["Water deeply but infrequently","Avoid waterlogging","Harvest when firm and full colored"]',
    FALSE, NULL),

-- 10. Turmeric
(10, 'Turmeric', 'Curcuma longa', 'Spice', 'wet,intermediate',
    'https://images.unsplash.com/photo-1615485925600-97237c4fc1ec?w=400',
    65, 85, 70, 90, 22, 32, 'Partial', 83,
    '["Grows well in well-drained loamy soil","Rhizomes need 8-10 months to mature","Excellent anti-inflammatory spice"]',
    FALSE, NULL),

-- 11. Lemongrass
(11, 'Lemongrass', 'Cymbopogon citratus', 'Herb', 'wet,intermediate,dry',
    'https://images.unsplash.com/photo-1622467827417-bbe2237067a9?w=400',
    50, 70, 60, 80, 20, 35, 'Full Sun', 88,
    '["Very low maintenance","Repels mosquitoes naturally","Harvest outer stalks and leave center to regrow"]',
    FALSE, NULL),

-- 12. Papaya
(12, 'Papaya', 'Carica papaya', 'Fruit', 'wet,dry,intermediate',
    'https://images.unsplash.com/photo-1598512752271-33f913a5af13?w=400',
    60, 80, 65, 85, 22, 33, 'Full Sun', 84,
    '["Grows fast – fruits within 6 months","Cannot tolerate frost or waterlogging","Plant on raised mounds for drainage"]',
    FALSE, NULL);

-- ─────────────────────────────────────────
-- SEED A TEST USER (password: test123 bcrypt hashed)
-- You can log in with: vihangi@gmail.com / test123
-- ─────────────────────────────────────────
INSERT INTO users (id, name, email, password, location, zone)
VALUES (1, 'Vihangi Chandrasekara', 'vihangi@gmail.com',
    '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMeBl14u5mNSF8vJ8IjbM.FMkm',
    'Kurunegala', 'wet');

-- ─────────────────────────────────────────
-- SEED SOME SENSOR READINGS FOR TEST USER
-- ─────────────────────────────────────────
INSERT INTO sensor_readings (user_id, moisture, humidity, temperature, light, recorded_at)
VALUES
    (1, 62.0, 74.0, 27.5, 18400, DATE_SUB(NOW(), INTERVAL 24 HOUR)),
    (1, 65.2, 76.1, 27.1, 17500, DATE_SUB(NOW(), INTERVAL 20 HOUR)),
    (1, 58.7, 72.4, 28.0, 19200, DATE_SUB(NOW(), INTERVAL 16 HOUR)),
    (1, 61.3, 75.0, 27.8, 16800, DATE_SUB(NOW(), INTERVAL 12 HOUR)),
    (1, 55.0, 70.5, 28.5, 20100, DATE_SUB(NOW(), INTERVAL 8  HOUR)),
    (1, 63.8, 78.2, 27.2, 15200, DATE_SUB(NOW(), INTERVAL 4  HOUR)),
    (1, 67.4, 79.0, 26.9, 18600, NOW());

-- ─────────────────────────────────────────
-- SEED ALERTS FOR TEST USER
-- ─────────────────────────────────────────
INSERT INTO alerts (user_id, title, message, severity, created_at)
VALUES
    (1, 'Moisture Low',
        'Soil moisture dropped to 38% – consider watering your Gotukola.',
        'warning', DATE_SUB(NOW(), INTERVAL 14 MINUTE)),
    (1, 'Optimal Conditions',
        'Temperature and humidity are ideal for Curry Leaf growth today.',
        'ok', DATE_SUB(NOW(), INTERVAL 1 HOUR)),
    (1, 'Rain Forecast',
        'Heavy rainfall expected tonight in Kurunegala. No watering needed.',
        'info', DATE_SUB(NOW(), INTERVAL 3 HOUR)),
    (1, 'Humidity Spike',
        'Humidity exceeded 95% — fungal risk. Improve air circulation.',
        'critical', DATE_SUB(NOW(), INTERVAL 6 HOUR));
