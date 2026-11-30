-- ============================================================
--  BloomBoost Seed Data
--  Run AFTER schema.sql.
--
--  Mirrors lib/services/plant_database.dart exactly.
--  All 9 plants: Gotukola, Jak Fruit, Banana, Tomato,
--                Eggplant, Curry Leaf, Coconut, Bitter Melon, Mango
-- ============================================================

USE bloomboost;

-- Clear existing plant data before re-seeding
DELETE FROM user_activity;
DELETE FROM garden_plants;
DELETE FROM plants WHERE is_custom = FALSE OR is_custom IS NULL;

-- Reset auto-increment
ALTER TABLE plants AUTO_INCREMENT = 1;

INSERT INTO plants
  (id, name, scientific_name, icon_key, image_url, zone, category, match_score,
   moisture_min, moisture_max, humidity_min, humidity_max, temp_min, temp_max,
   sunlight, tips, diseases)
VALUES

-- 1. Gotukola
(1, 'Gotukola', 'Centella asiatica', 'herb',
 'assets/images/gotukola.jpg',
 'wet,intermediate', 'Herb', 95,
 60.0, 80.0, 70.0, 90.0, 22.0, 28.0, 'Partial',
 '["Water twice daily in dry season","Grows well in shaded areas","Rich in antioxidants – harvest regularly"]',
 '["Leaf Blight (Phytophthora sp.)","Root Rot (Pythium sp.)","Powdery Mildew"]'),

-- 2. Jak Fruit
(2, 'Jak Fruit', 'Artocarpus heterophyllus', 'fruit',
 'assets/images/jackfruit.png',
 'wet,intermediate', 'Fruit', 88,
 55.0, 75.0, 70.0, 85.0, 22.0, 30.0, 'Full Sun',
 '["Deep roots – avoid waterlogging","Common in Sri Lanka tropical home gardens","Mulch base to retain moisture"]',
 '["Pink Disease (Erythricium salmonicolor)","Fruit Rot (Rhizopus artocarpi)","Anthracnose (Colletotrichum sp.)"]'),

-- 3. Banana
(3, 'Banana', 'Musa acuminata', 'fruit',
 'https://images.unsplash.com/photo-1571771894821-ce9b6c11b08e?w=400',
 'wet,intermediate,dry', 'Fruit', 86,
 65.0, 80.0, 65.0, 85.0, 24.0, 30.0, 'Full Sun',
 '["Needs shelter from strong winds","High potassium feeder","Remove older outer leaves regularly"]',
 '["Panama Wilt (Fusarium oxysporum)","Black Sigatoka (Mycosphaerella fijiensis)","Bunchy Top Virus (BBTV)"]'),

-- 4. Tomato
(4, 'Tomato', 'Solanum lycopersicum', 'vegetable',
 'https://images.unsplash.com/photo-1592924357228-91a4daadcfea?w=400',
 'intermediate,wet', 'Vegetable', 82,
 60.0, 75.0, 60.0, 80.0, 20.0, 28.0, 'Full Sun',
 '["Support with stakes as plant grows","Water consistently to prevent blossom-end rot","Remove suckers for bigger fruits"]',
 '["Early Blight (Alternaria solani)","Late Blight (Phytophthora infestans)","Tomato Mosaic Virus (ToMV)","Fusarium Wilt"]'),

-- 5. Eggplant
(5, 'Eggplant', 'Solanum melongena', 'vegetable',
 'assets/images/eggplant.png',
 'dry,intermediate', 'Vegetable', 80,
 50.0, 70.0, 50.0, 70.0, 22.0, 32.0, 'Full Sun',
 '["Water regularly – inconsistency causes bitter fruit","Watch for whitefly infestations","Harvest when glossy"]',
 '["Phomopsis Blight (Phomopsis vexans)","Little Leaf Disease (Phytoplasma)","Fruit and Shoot Borer"]'),

-- 6. Curry Leaf
(6, 'Curry Leaf', 'Murraya koenigii', 'herb',
 'https://images.unsplash.com/photo-1566907379-950e6a0cf0d1?w=400',
 'wet,dry,intermediate', 'Herb', 91,
 45.0, 65.0, 55.0, 75.0, 22.0, 35.0, 'Full Sun',
 '["Prune regularly to encourage bushy growth","Well-draining sandy loam soil is ideal","Harvest young leaves for best aroma"]',
 '["Leaf Spot (Cercospora sp.)","Root Rot (Phytophthora sp.)","Sooty Mold (from aphid infestation)"]'),

-- 7. Coconut
(7, 'Coconut', 'Cocos nucifera', 'tree',
 'https://images.unsplash.com/photo-1610832958506-aa56368176cf?w=400',
 'wet,dry', 'Tree', 78,
 60.0, 75.0, 60.0, 80.0, 25.0, 35.0, 'Full Sun',
 '["Requires deep, well-drained loamy soil","Salt-tolerant – thrives near coastal areas","Fertilize every 3 months with NPK"]',
 '["Weligama Wilt (Phytoplasma)","Bud Rot (Phytophthora palmivora)","Lethal Yellowing Disease","Coconut Mite (Aceria guerreronis)"]'),

-- 8. Bitter Melon
(8, 'Bitter Melon', 'Momordica charantia', 'vegetable',
 'https://images.unsplash.com/photo-1601493700631-2b16ec4b4716?w=400',
 'dry,intermediate', 'Vegetable', 76,
 50.0, 70.0, 50.0, 75.0, 24.0, 32.0, 'Full Sun',
 '["Provide a trellis for vertical growth","Harvest when green – do not let over-ripen","Soak seeds before planting to improve germination"]',
 '["Downy Mildew (Pseudoperonospora cubensis)","Powdery Mildew (Podosphaera xanthii)","Mosaic Virus (Papaya ringspot virus)"]'),

-- 9. Mango
(9, 'Mango', 'Mangifera indica', 'fruit',
 'https://images.unsplash.com/photo-1553279768-865429fa0078?w=400',
 'wet,dry,intermediate', 'Fruit', 90,
 60.0, 80.0, 70.0, 80.0, 24.0, 30.0, 'Full Sun',
 '["Water deeply but infrequently – allow soil to dry between watering","Avoid waterlogging – plant on raised ground or well-drained soil","Prune after harvest to encourage new fruiting branches"]',
 '["Anthracnose (Colletotrichum gloeosporioides)","Powdery Mildew (Oidium mangiferae)","Mango Malformation Disease","Stem-end Rot (Lasiodiplodia theobromae)"]');


-- ─────────────────────────────────────────────────────────────
--  DEFAULT DEMO USER
-- ─────────────────────────────────────────────────────────────
INSERT IGNORE INTO users (id, name, email, password, location, zone)
VALUES (1, 'Vihangi Chandrasekara', 'vihangi@gmail.com',
        '$2b$12$placeholder_hash_replace_with_real', 'Kurunegala', 'intermediate');

-- ─────────────────────────────────────────────────────────────
--  SAMPLE GARDEN ENTRIES
-- ─────────────────────────────────────────────────────────────
INSERT IGNORE INTO garden_plants (user_id, plant_id, nickname, location)
VALUES
  (1, 1, 'My Gotukola',   'Backyard Shade'),
  (1, 6, 'Kitchen Curry', 'Kitchen Garden'),
  (1, 3, 'Banana Corner', 'Front Garden'),
  (1, 9, 'Mango Tree',    'Front Garden');

-- ─────────────────────────────────────────────────────────────
--  SAMPLE ALERTS
-- ─────────────────────────────────────────────────────────────
INSERT IGNORE INTO alerts (user_id, title, message, severity)
VALUES
  (1, 'Soil Moisture Low',  'Soil moisture dropped to 38% – please water your garden.', 'warning'),
  (1, 'Water Needed',       'Gotukola requires watering. Moisture below optimal range.', 'critical'),
  (1, 'Humidity Too High',  'Humidity exceeded 95% — fungal risk. Improve air circulation.', 'critical'),
  (1, 'Disease Found',      'Possible Leaf Blight detected on Gotukola. Check plant health.', 'critical'),
  (1, 'Optimal Conditions', 'Temperature and humidity are ideal for Curry Leaf growth today.', 'ok'),
  (1, 'Rain Forecast',      'Heavy rainfall expected tonight in Colombo. No watering needed.', 'info');

-- ─────────────────────────────────────────────────────────────
--  SAMPLE SENSOR READINGS
-- ─────────────────────────────────────────────────────────────
INSERT IGNORE INTO sensor_readings (user_id, moisture, humidity, temperature, light)
VALUES
  (1, 62.0, 74.0, 27.5, 18400),
  (1, 58.0, 71.0, 27.8, 17200),
  (1, 65.0, 76.0, 27.2, 19100),
  (1, 60.0, 73.0, 28.0, 18000),
  (1, 55.0, 70.0, 28.3, 16500),
  (1, 63.0, 75.0, 27.6, 18800),
  (1, 61.0, 72.0, 27.9, 17900);
