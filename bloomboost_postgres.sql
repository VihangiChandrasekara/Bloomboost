-- PostgreSQL Dump Converted from MySQL


CREATE TABLE "users" (
  "id" SERIAL PRIMARY KEY,
  "name" VARCHAR(100) NOT NULL,
  "email" VARCHAR(150) NOT NULL UNIQUE,
  "password" VARCHAR(255) NOT NULL,
  "location" VARCHAR(100) DEFAULT 'Sri Lanka',
  "zone" VARCHAR(50) DEFAULT 'wet',
  "created_at" TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  "updated_at" TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE "plants" (
  "id" SERIAL PRIMARY KEY,
  "name" VARCHAR(100) NOT NULL,
  "scientific_name" VARCHAR(150) DEFAULT NULL,
  "category" VARCHAR(50) DEFAULT NULL,
  "zone" VARCHAR(50) DEFAULT NULL,
  "image_url" TEXT DEFAULT NULL,
  "moisture_min" REAL DEFAULT 50,
  "moisture_max" REAL DEFAULT 80,
  "humidity_min" REAL DEFAULT 60,
  "humidity_max" REAL DEFAULT 85,
  "temp_min" REAL DEFAULT 20,
  "temp_max" REAL DEFAULT 30,
  "sunlight" VARCHAR(50) DEFAULT 'Partial',
  "match_score" INTEGER DEFAULT 80,
  "tips" TEXT DEFAULT NULL,
  "is_custom" INTEGER DEFAULT 0,
  "created_by" INTEGER REFERENCES "users"("id") ON DELETE SET NULL,
  "created_at" TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE "alerts" (
  "id" SERIAL PRIMARY KEY,
  "user_id" INTEGER NOT NULL REFERENCES "users"("id") ON DELETE CASCADE,
  "title" VARCHAR(150) NOT NULL,
  "message" TEXT NOT NULL,
  "severity" VARCHAR(50) DEFAULT 'info',
  "is_read" INTEGER DEFAULT 0,
  "created_at" TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE "garden_plants" (
  "id" SERIAL PRIMARY KEY,
  "user_id" INTEGER NOT NULL REFERENCES "users"("id") ON DELETE CASCADE,
  "plant_id" INTEGER NOT NULL REFERENCES "plants"("id") ON DELETE CASCADE,
  "nickname" VARCHAR(100) DEFAULT NULL,
  "location" VARCHAR(100) DEFAULT 'Front Garden',
  "added_date" TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  "health_status" VARCHAR(50) DEFAULT 'healthy'
);

CREATE TABLE "health_predictions" (
  "id" SERIAL PRIMARY KEY,
  "garden_plant_id" INTEGER NOT NULL REFERENCES "garden_plants"("id") ON DELETE CASCADE,
  "status" VARCHAR(50) DEFAULT 'healthy',
  "confidence" REAL DEFAULT 0.75,
  "label" VARCHAR(100) DEFAULT NULL,
  "advice" TEXT DEFAULT NULL,
  "issues" TEXT DEFAULT NULL,
  "predicted_at" TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE "plant_recommendations" (
  "id" SERIAL PRIMARY KEY,
  "user_id" INTEGER NOT NULL REFERENCES "users"("id") ON DELETE CASCADE,
  "plant_id" INTEGER NOT NULL REFERENCES "plants"("id") ON DELETE CASCADE,
  "score" REAL DEFAULT 0,
  "reason" VARCHAR(255) DEFAULT NULL,
  "generated_at" TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE "sensor_readings" (
  "id" SERIAL PRIMARY KEY,
  "user_id" INTEGER NOT NULL REFERENCES "users"("id") ON DELETE CASCADE,
  "moisture" REAL NOT NULL,
  "humidity" REAL NOT NULL,
  "temperature" REAL NOT NULL,
  "light" REAL NOT NULL,
  "recorded_at" TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE "user_activity" (
  "id" SERIAL PRIMARY KEY,
  "user_id" INTEGER NOT NULL REFERENCES "users"("id") ON DELETE CASCADE,
  "plant_id" INTEGER NOT NULL REFERENCES "plants"("id") ON DELETE CASCADE,
  "action" VARCHAR(50) NOT NULL,
  "recorded_at" TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Data Inserts

INSERT INTO "alerts" ("id", "user_id", "title", "message", "severity", "is_read", "created_at") VALUES
(1, 1, 'Moisture Low', 'Soil moisture dropped to 38% – consider watering your Gotukola.', 'warning', 0, '2026-07-22 15:14:34'),
(2, 1, 'Optimal Conditions', 'Temperature and humidity are ideal for Curry Leaf growth today.', 'ok', 0, '2026-07-22 14:28:34'),
(3, 1, 'Rain Forecast', 'Heavy rainfall expected tonight in Kurunegala. No watering needed.', 'info', 0, '2026-07-22 12:28:34'),
(4, 1, 'Humidity Spike', 'Humidity exceeded 95% — fungal risk. Improve air circulation.', 'critical', 0, '2026-07-22 09:28:34');

INSERT INTO "garden_plants" ("id", "user_id", "plant_id", "nickname", "location", "added_date", "health_status") VALUES
(1, 2, 5, 'Eggplant', 'Front Garden', '2026-07-22 15:55:09', 'healthy'),
(2, 2, 4, 'Tomato', 'Front Garden', '2026-07-22 15:55:15', 'healthy'),
(3, 1, 3, 'Banana', 'Front Garden', '2026-07-23 11:04:44', 'healthy'),
(4, 1, 1, 'Gotukola', 'Garden', '2026-07-23 11:04:55', 'healthy'),
(5, 1, 5, 'Eggplant', 'Garden', '2026-07-23 11:05:05', 'healthy'),
(6, 1, 4, 'Tomato', 'Garden', '2026-07-23 11:21:29', 'healthy');

INSERT INTO "plants" ("id", "name", "scientific_name", "category", "zone", "image_url", "moisture_min", "moisture_max", "humidity_min", "humidity_max", "temp_min", "temp_max", "sunlight", "match_score", "tips", "is_custom", "created_by", "created_at") VALUES
(1, 'Gotukola', 'Centella asiatica', 'Herb', 'wet,intermediate', 'assets/images/gotukola.jpg', 60, 80, 70, 90, 22, 28, 'Partial', 95, '[\"Water twice daily in dry season\",\"Grows well in shaded areas\",\"Rich in antioxidants – harvest regularly\"]', 0, NULL, '2026-07-22 15:28:34'),
(2, 'Jak Fruit', 'Artocarpus heterophyllus', 'Fruit', 'wet,intermediate', 'assets/images/jackfruit.png', 55, 75, 70, 85, 22, 30, 'Full Sun', 88, '[\"Deep roots – avoid waterlogging\",\"Common in Sri Lanka tropical home gardens\",\"Mulch base to retain moisture\"]', 0, NULL, '2026-07-22 15:28:34'),
(3, 'Banana', 'Musa acuminata', 'Fruit', 'wet,intermediate,dry', 'https://images.unsplash.com/photo-1571771894821-ce9b6c11b08e?w=400', 65, 80, 65, 85, 24, 30, 'Full Sun', 86, '[\"Needs shelter from strong winds\",\"High potassium feeder\",\"Remove older outer leaves regularly\"]', 0, NULL, '2026-07-22 15:28:34'),
(4, 'Tomato', 'Solanum lycopersicum', 'Vegetable', 'intermediate,wet', 'https://images.unsplash.com/photo-1592924357228-91a4daadcfea?w=400', 60, 75, 60, 80, 20, 28, 'Full Sun', 82, '[\"Support with stakes as plant grows\",\"Water consistently to prevent blossom-end rot\",\"Remove suckers for bigger fruits\"]', 0, NULL, '2026-07-22 15:28:34'),
(5, 'Eggplant', 'Solanum melongena', 'Vegetable', 'dry,intermediate', 'assets/images/eggplant.png', 50, 70, 50, 70, 22, 32, 'Full Sun', 80, '[\"Water regularly – inconsistency causes bitter fruit\",\"Watch for whitefly infestations\",\"Harvest when glossy\"]', 0, NULL, '2026-07-22 15:28:34'),
(6, 'Curry Leaf', 'Murraya koenigii', 'Herb', 'wet,intermediate,dry', 'assets\\images\\curryleaf.png', 40, 65, 50, 75, 18, 35, 'Full Sun', 90, '[\"Drought tolerant once established\",\"Prune regularly to encourage bushy growth\",\"Rich aromatic leaves used in Sri Lankan cuisine\"]', 0, NULL, '2026-07-28 13:41:37'),
(7, 'Coconut', 'Cocos nucifera', 'Fruit', 'wet,intermediate', 'assets\\images\\coconut.png', 60, 80, 70, 90, 25, 35, 'Full Sun', 85, '[\"Needs full sun and warm climate\",\"Salt tolerant – good for coastal areas\",\"Takes 6-10 years to first fruit\"]', 0, NULL, '2026-07-28 13:41:37'),
(8, 'Moringa', 'Moringa oleifera', 'Herb, Vegetable', 'dry,intermediate', 'assets/images/moringa.jpg', 30, 60, 40, 70, 20, 38, 'Full Sun', 78, '[\"Extremely drought tolerant\",\"Fast growing – harvest leaves within 3 months\",\"Known as the drumstick tree – all parts edible\"]', 0, NULL, '2026-07-28 13:41:37'),
(9, 'Capsicum', 'Capsicum annuum', 'Vegetable', 'intermediate,dry', 'https://images.unsplash.com/photo-1563565375-f3fdfdbefa83?w=400', 55, 75, 55, 75, 20, 30, 'Full Sun', 77, '[\"Water deeply but infrequently\",\"Avoid waterlogging\",\"Harvest when firm and full colored\"]', 0, NULL, '2026-07-28 13:41:37'),
(10, 'Turmeric', 'Curcuma longa', 'Spice, herb', 'wet,intermediate', 'assets\\images\\turmeric.png', 65, 85, 70, 90, 22, 32, 'Partial', 83, '[\"Grows well in well-drained loamy soil\",\"Rhizomes need 8-10 months to mature\",\"Excellent anti-inflammatory spice\"]', 0, NULL, '2026-07-28 13:41:37'),
(11, 'Lemongrass', 'Cymbopogon citratus', 'Herb', 'wet,intermediate,dry', 'assets\\images\\lemongrass.png', 50, 70, 60, 80, 20, 35, 'Full Sun', 88, '[\"Very low maintenance\",\"Repels mosquitoes naturally\",\"Harvest outer stalks and leave center to regrow\"]', 0, NULL, '2026-07-28 13:41:37'),
(12, 'Papaya', 'Carica papaya', 'Fruit', 'wet,dry,intermediate', 'assets\\images\\papaya.png', 60, 80, 65, 85, 22, 33, 'Full Sun', 84, '[\"Grows fast – fruits within 6 months\",\"Cannot tolerate frost or waterlogging\",\"Plant on raised mounds for drainage\"]', 0, NULL, '2026-07-28 13:41:37'),
(14, 'Anoda', 'Annona muricata', 'Fruit', 'wet,intermediate', 'assets\\images\\anoda.png', 60, 80, 70, 85, 25, 28, 'Full Sun', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(15, 'Pineapple', 'Ananas comosus', 'Fruit', 'wet,dry,intermediate', 'assets\\images\\pineapple.png', 60, 70, 70, 85, 20, 30, 'Full Sun', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(17, 'Avocado', 'Persea americana', 'Fruit', 'wet,intermediate', 'assets\\images\\avacado.png', 60, 80, 65, 85, 20, 28, 'Full Sun', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(18, 'Bael', 'Aegle marmelos', 'Fruit', 'dry,intermediate', 'assets\\images\\beli.png', 50, 70, 60, 75, 25, 35, 'Full Sun', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(19, 'Delum(pomegranate)', 'Punica granatum', 'Fruit', 'dry', 'assets\\images\\pomegranate.png', 50, 70, 60, 70, 25, 35, 'Full Sun', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(21, 'Guava', 'Psidium guajava', 'Fruit', 'wet,dry,intermediate', 'assets\\images\\guava.png', 60, 70, 65, 80, 20, 30, 'Full Sun', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(24, 'Rose Apple', 'Syzygium jambos', 'Fruit', 'wet,intermediate', 'assets\\images\\jambu.png', 70, 80, 75, 85, 22, 30, 'Full Sun', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(25, 'Karamba(Jamson)', 'Carissa carandas', 'Fruit', 'dry', 'assets\\images\\karamba.png', 40, 60, 55, 70, 25, 35, 'Full Sun', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(27, 'Katu Anoda', 'Annona reticulata', 'Fruit', 'dry,intermediate', 'assets\\images\\katuanoda.png', 50, 70, 60, 75, 25, 32, 'Full Sun', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(28, 'Lime', 'Citrus aurantiifolia', 'Fruit', 'wet,dry,intermediate', 'assets\\images\\lime.png', 60, 80, 70, 85, 20, 30, 'Full Sun', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(29, 'Ma Dan(Java plum)', 'Syzygium cumini', 'Fruit', 'wet,dry,intermediate', 'assets\\images\\madan.png', 60, 80, 65, 80, 22, 30, 'Full Sun', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(30, 'Mangosteen', 'Garcinia mangostana', 'Fruit', 'wet', 'assets\\images\\mangus.png', 70, 90, 75, 90, 25, 32, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(31, 'Nelli', 'Phyllanthus emblica', 'Fruit, Herb', 'dry,intermediate', 'assets\\images\\nelli.png', 50, 70, 60, 75, 25, 35, 'Full Sun', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(33, 'Passion Fruit', 'Passiflora edulis', 'Fruit', 'wet,intermediate', 'assets\\images\\passion.png', 60, 80, 65, 80, 20, 28, 'Full Sun', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(36, 'Rambutan', 'Nephelium lappaceum', 'Fruit', 'wet', 'assets\\images\\rambutan.png', 70, 85, 75, 90, 25, 30, 'Full Sun', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(37, 'Sapodilla', 'Manilkara zapota', 'Fruit', 'dry,intermediate', 'assets\\images\\sapadilla.png', 50, 70, 65, 80, 25, 35, 'Full Sun', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(38, 'Star Fruit', 'Averrhoa carambola', 'Fruit', 'wet,intermediate', 'assets\\images\\starfruit.png', 70, 80, 75, 85, 22, 30, 'Full Sun', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(39, 'Uguressa', 'Flacourtia indica', 'Fruit', 'dry,intermediate', 'assets\\images\\ugurassa.png', 50, 70, 60, 75, 25, 35, 'Full Sun', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(40, 'Veralu', 'Elaeocarpus serratus', 'Fruit', 'wet,intermediate', 'assets\\images\\veralu.png', 70, 85, 75, 90, 22, 28, 'Full Sun', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(47, 'Gal Siyambala', 'Tamarindus indica', 'Fruit', 'dry', 'assets\\images\\galsiyabala.png', 50, 70, 60, 75, 25, 35, 'Full Sun', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(49, 'Cashew Nut', 'Anacardium occidentale', 'Fruit', 'dry', 'assets\\images\\cashew.png', 50, 70, 60, 75, 25, 35, 'Full Sun', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(55, 'Mora', 'Morus alba', 'Fruit, tree', 'wet,dry,intermediate', 'assets\\images\\mora.png', 60, 80, 65, 80, 20, 30, 'Full Sun', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(57, 'Palu', 'Manilkara hexandra', 'Fruit', 'dry', 'assets\\images\\palu.png', 50, 70, 60, 75, 25, 35, 'Full Sun', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(58, 'Pani Dodam', 'Citrus maxima', 'Fruit', 'wet,dry,intermediate', 'assets\\images\\dodam.png', 60, 80, 70, 85, 20, 30, 'Full Sun', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(64, 'Potatto', 'Colocasia esculenta', 'Vegetable', 'wet', 'assets\\images\\potato.png', 70, 90, 75, 90, 22, 28, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(67, 'Batu Karavila', 'Momordica charantia', 'Vegetable', 'wet,dry,intermediate', 'assets\\images\\batukaravila.png', 50, 70, 60, 75, 25, 32, 'Full Sun', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(68, 'Beans', 'Phaseolus vulgaris', 'Vegetable', 'wet', 'assets\\images\\bean.png', 60, 80, 65, 80, 15, 25, 'Full Sun', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(69, 'Cabbage', 'Brassica oleracea', 'Vegetable', 'wet', 'assets\\images\\cabbage.png', 60, 80, 65, 80, 15, 20, 'Full Sun', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(70, 'Carrot', 'Daucus carota', 'Vegetable', 'wet', 'assets\\images\\carrot.png', 60, 80, 65, 80, 15, 25, 'Full Sun', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(71, 'Cauliflower', 'Brassica oleracea', 'Vegetable', 'wet', 'assets\\images\\cauliflower.png', 60, 80, 65, 80, 15, 20, 'Full Sun', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(72, 'Chillies', 'Capsicum annuum', 'Vegetable', 'wet,dry,intermediate', 'assets\\images\\chilli.png', 50, 70, 55, 70, 24, 32, 'Full Sun', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(73, 'Cucumber', 'Cucumis sativus', 'Vegetable', 'wet,dry,intermediate', 'assets\\images\\cucumber.png', 60, 80, 65, 80, 22, 30, 'Full Sun', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(87, 'Kohila', 'Ipomoea aquatica', 'Vegetable', 'wet', 'assets\\images\\kohila.png', 80, 95, 75, 90, 25, 32, 'Full Sun', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(93, 'Nivithi', 'Basella alba', 'Vegetable', 'wet,dry,intermediate', 'assets\\images\\nivithi.png', 60, 80, 65, 80, 22, 30, 'Full Sun', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(100, 'Sweet Potato', 'Ipomoea batatas', 'Vegetable', 'wet,dry,intermediate', NULL, 50, 70, 60, 75, 22, 30, 'Full Sun', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(101, 'Thebu', 'Costus speciosus', 'Vegetable', 'wet', NULL, 70, 90, 75, 90, 22, 28, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(102, 'Thibbatu', 'Solanum torvum', 'Vegetable', 'wet,dry,intermediate', 'assets\\images\\thibbatu.png', 50, 70, 60, 75, 22, 30, 'Full Sun', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(107, 'Winged Bean', 'Psophocarpus tetragonolobus', 'Vegetable', 'wet', 'assets\\images\\Wingedbean.png', 70, 85, 75, 90, 22, 28, 'Full Sun', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(108, 'Bitter Gourd', 'Momordica charantia', 'Vegetable', 'wet,dry,intermediate', NULL, 50, 70, 60, 75, 25, 32, 'Full Sun', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(109, 'Ash Pumpkin', 'Benincasa hispida', 'Vegetable', 'wet,dry,intermediate', 'assets\\images\\ashpumkin.png', 60, 80, 65, 80, 22, 30, 'Full Sun', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(110, 'Sponge Gourd', 'Luffa aegyptiaca', 'Vegetable', 'wet,dry,intermediate', 'assets\\images\\spongegourd.png', 60, 80, 65, 80, 22, 30, 'Full Sun', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(112, 'Cassava', 'Manihot esculenta', 'Vegetable', 'dry', 'assets\\images\\cassava.png', 50, 70, 60, 75, 25, 32, 'Full Sun', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(114, 'Aloe Vera', 'Aloe barbadensis', 'Herb', 'dry', 'assets\\images\\aloevera.png', 40, 60, 50, 70, 25, 35, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(125, 'Ginger', 'Zingiber officinale', 'Herb', 'wet,intermediate', 'assets\\images\\Ginger.png', 70, 85, 75, 90, 22, 28, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(129, 'Heen Bowitiya', 'Osbeckia octandra', 'Herb', 'wet', 'assets\\images\\heenbovitiya.png', 70, 90, 75, 90, 22, 28, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(132, 'Holy Basil', 'Ocimum tenuiflorum', 'Herb', 'wet,dry,intermediate', NULL, 50, 70, 60, 75, 22, 30, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(133, 'Iramusu', 'Hemidesmus indicus', 'Herb', 'dry,intermediate', NULL, 50, 70, 60, 75, 25, 30, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(137, 'Kohomba', 'Azadirachta indica', 'Herb, Tree', 'dry', 'assets\\images\\kohomba.png', 40, 60, 50, 70, 25, 35, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(138, 'Koththamalli', 'Coriandrum sativum', 'Herb', 'wet,dry,intermediate', NULL, 50, 70, 60, 75, 22, 30, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(139, 'Kowakka', 'Coccinia grandis', 'Herb', 'wet,dry,intermediate', NULL, 50, 70, 60, 75, 22, 30, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(141, 'Lemon Grass', 'Cymbopogon citratus', 'Herb', 'wet,dry,intermediate', NULL, 45, 65, 55, 80, 20, 34, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(144, 'Mee', 'Madhuca longifolia', 'Herb', 'dry', NULL, 40, 60, 50, 70, 25, 35, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(145, 'Mimosa', 'Mimosa pudica', 'Herb', 'wet,dry,intermediate', NULL, 50, 70, 60, 75, 22, 30, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(147, 'Mukunuwenna (Herb)', 'Alternanthera sessilis', 'Herb', 'wet', 'assets\\images\\mukunuwenna.png', 65, 85, 70, 90, 22, 30, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(149, 'Nithul', 'Bacopa monnieri', 'Herb', 'wet', NULL, 80, 95, 80, 90, 22, 28, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(150, 'Olu', 'Nymphaea nouchali', 'Herb', 'wet', NULL, 80, 95, 80, 90, 22, 28, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(152, 'Pethithora', 'Cassia tora', 'Herb', 'dry,intermediate', NULL, 50, 70, 60, 75, 25, 30, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(155, 'Ruk Attana', 'Alangium salviifolium', 'Herb', 'dry', NULL, 40, 60, 50, 70, 25, 35, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(156, 'Sandalwood', 'Santalum album', 'Herb', 'dry', NULL, 40, 60, 50, 70, 25, 35, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(161, 'Turmeric', 'Curcuma longa', 'Herb', 'wet,intermediate', NULL, 70, 85, 75, 90, 22, 28, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(162, 'Venivelgeta', 'Coscinium fenestratum', 'Herb', 'wet', NULL, 70, 90, 75, 90, 22, 28, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(163, 'Nil Manel', 'Nymphaea nouchali', 'Ornamental', 'wet', NULL, 80, 95, 80, 90, 22, 28, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(164, 'Nelum', 'Nelumbo nucifera', 'Ornamental', 'wet', NULL, 80, 95, 80, 90, 22, 28, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(165, 'Orchid Tree', 'Bauhinia purpurea', 'Ornamental', 'wet,dry,intermediate', NULL, 60, 80, 65, 80, 22, 30, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(166, 'Mousetail Plant', 'Phyllanthus myrtifolius', 'Ornamental', 'wet,dry,intermediate', NULL, 50, 70, 60, 75, 22, 30, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(167, 'Wild Jasmine', 'Jasminum angustifolium', 'Ornamental', 'wet,dry,intermediate', NULL, 50, 70, 60, 75, 22, 30, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(170, 'Bougainvillea', 'Bougainvillea glabra', 'Ornamental', 'wet,dry,intermediate', NULL, 40, 60, 50, 70, 22, 35, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(171, 'Hibiscus', 'Hibiscus rosa-sinensis', 'Ornamental', 'wet,dry,intermediate', NULL, 60, 80, 65, 80, 22, 30, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(172, 'Ixora', 'Ixora coccinea', 'Ornamental', 'wet,dry,intermediate', NULL, 60, 80, 65, 80, 22, 30, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(173, 'Jasmine', 'Jasminum sambac', 'Ornamental', 'wet,dry,intermediate', NULL, 60, 80, 65, 80, 22, 30, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(174, 'Allamanda', 'Allamanda cathartica', 'Ornamental', 'wet', NULL, 60, 80, 65, 80, 22, 30, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(175, 'Crown of Thorns', 'Euphorbia milii', 'Ornamental', 'dry', NULL, 40, 60, 50, 70, 25, 35, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(176, 'Frangipani', 'Plumeria rubra', 'Ornamental', 'dry', NULL, 40, 60, 50, 70, 25, 35, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(177, 'Golden Trumpet', 'Tabebuia aurea', 'Ornamental', 'dry', NULL, 40, 60, 50, 70, 25, 35, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(178, 'Jade Plant', 'Crassula ovata', 'Ornamental', 'dry', NULL, 40, 60, 50, 70, 22, 30, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(179, 'Kalanchoe', 'Kalanchoe pinnata', 'Ornamental', 'dry', NULL, 40, 60, 50, 70, 22, 30, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(182, 'Pagoda Plant', 'Clerodendrum paniculatum', 'Ornamental', 'wet', NULL, 70, 85, 75, 90, 22, 28, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(183, 'Poinciana', 'Delonix regia', 'Ornamental', 'dry', NULL, 50, 70, 60, 75, 25, 35, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(184, 'Portulaca', 'Portulaca grandiflora', 'Ornamental', 'dry', NULL, 40, 60, 50, 70, 25, 35, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(185, 'Rose', 'Rosa spp.', 'Ornamental', 'wet', NULL, 60, 80, 65, 80, 15, 25, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(186, 'Crape Jasmine', 'Tabernaemontana divaricata', 'Ornamental', 'wet,dry,intermediate', NULL, 60, 80, 65, 80, 22, 30, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(187, 'Tecoma', 'Tecoma stans', 'Ornamental', 'dry', NULL, 40, 60, 50, 70, 25, 35, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(189, 'Acalypha', 'Acalypha hispida', 'Ornamental', 'wet', NULL, 60, 80, 70, 85, 22, 30, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(190, 'Beach Morning Glory', 'Ipomoea pes-caprae', 'Ornamental', 'dry', NULL, 40, 60, 60, 75, 25, 35, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(191, 'Breadfruit Ornamental', 'Artocarpus altilis', 'Ornamental', 'wet', NULL, 70, 85, 75, 90, 22, 30, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(192, 'Chinese Hibiscus', 'Hibiscus rosa-sinensis', 'Ornamental', 'wet,dry,intermediate', NULL, 60, 80, 65, 80, 22, 30, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(193, 'Coconut Palm', 'Cocos nucifera', 'Ornamental', 'wet,dry,intermediate', NULL, 60, 80, 80, 90, 27, 27, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(194, 'Copper Leaf', 'Acalypha wilkesiana', 'Ornamental', 'wet', NULL, 60, 80, 70, 85, 22, 30, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(195, 'Coral Plant', 'Jatropha multifida', 'Ornamental', 'dry', NULL, 40, 60, 50, 70, 25, 35, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(196, 'Croton', 'Codiaeum variegatum', 'Ornamental', 'wet,dry,intermediate', NULL, 60, 80, 65, 80, 22, 30, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(197, 'Dwarf Umbrella Tree', 'Schefflera arboricola', 'Ornamental', 'wet', NULL, 60, 80, 70, 85, 22, 28, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(198, 'Firecracker Flower', 'Crossandra infundibuliformis', 'Ornamental', 'wet', NULL, 60, 80, 70, 85, 22, 30, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(199, 'Golden Shower', 'Cassia fistula', 'Ornamental', 'dry', NULL, 40, 60, 50, 70, 25, 35, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(200, 'Hedychium', 'Hedychium coronarium', 'Ornamental', 'wet', NULL, 70, 90, 75, 90, 22, 28, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(201, 'Heliconia', 'Heliconia rostrata', 'Ornamental', 'wet', NULL, 70, 90, 75, 90, 22, 28, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(202, 'Jatropha', 'Jatropha curcas', 'Ornamental', 'dry', NULL, 40, 60, 50, 70, 25, 35, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(203, 'Kopsia', 'Kopsia fruticosa', 'Ornamental', 'wet', NULL, 60, 80, 70, 85, 22, 28, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(204, 'Monstera', 'Monstera deliciosa', 'Ornamental', 'wet', NULL, 70, 85, 75, 90, 22, 28, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(205, 'Nerium', 'Nerium oleander', 'Ornamental', 'dry', NULL, 40, 60, 50, 70, 25, 35, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(207, 'Pigeon Berry', 'Duranta erecta', 'Ornamental', 'wet,dry,intermediate', NULL, 50, 70, 60, 75, 22, 30, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(208, 'Plumeria', 'Plumeria obtusa', 'Ornamental', 'dry', NULL, 40, 60, 50, 70, 25, 35, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(209, 'Pongam', 'Pongamia pinnata', 'Ornamental', 'wet,dry,intermediate', NULL, 50, 70, 60, 75, 25, 35, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(210, 'Rangoon Creeper', 'Combretum indicum', 'Ornamental', 'wet,dry,intermediate', NULL, 60, 80, 65, 80, 22, 30, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02'),
(211, 'Red Ginger', 'Alpinia purpurata', 'Ornamental', 'wet', NULL, 70, 90, 75, 90, 22, 28, 'Partial', 80, '[]', 0, NULL, '2026-07-28 13:22:02');

INSERT INTO "sensor_readings" ("id", "user_id", "moisture", "humidity", "temperature", "light", "recorded_at") VALUES
(1, 1, 62, 74, 27.5, 18400, '2026-07-21 15:28:34'),
(2, 1, 65.2, 76.1, 27.1, 17500, '2026-07-21 19:28:34'),
(3, 1, 58.7, 72.4, 28, 19200, '2026-07-21 23:28:34'),
(4, 1, 61.3, 75, 27.8, 16800, '2026-07-22 03:28:34'),
(5, 1, 55, 70.5, 28.5, 20100, '2026-07-22 07:28:34'),
(6, 1, 63.8, 78.2, 27.2, 15200, '2026-07-22 11:28:34'),
(7, 1, 67.4, 79, 26.9, 18600, '2026-07-22 15:28:34');

INSERT INTO "users" ("id", "name", "email", "password", "location", "zone", "created_at", "updated_at") VALUES
(1, 'Vihangi Chandrasekara', 'vihangi@gmail.com', '$2b$12$.PAkvKt7d9w5Kn2Ts14At.p/atZtDtbqC8MG0Nt6sKqGIxzC6P/xK', 'Kurunegala', 'wet', '2026-07-22 15:28:34', '2026-07-23 11:04:17'),
(2, 'vihangi chandrasekara', 'vihangii@gmail.com', '$2b$12$lGc29icVGIIIjp5PYJjP/uOvLA3QyfkxycBqujF2iMvDxiTYknEHK', 'kurunagala', 'intermediate', '2026-07-22 15:33:59', '2026-07-22 15:33:59'),
(3, 'Test User', 'testdistrict@gmail.com', '$2b$12$7Y6dZ7bhxHVRn5ZWCP1jb.MJFMsCnYKepRVEMkwAwszP0VoudGpbC', 'Kurunegala', 'intermediate', '2026-07-23 11:41:05', '2026-07-23 11:41:05'),
(4, 'crazy', 'crazyi@gmail.com', '$2b$12$hsf3rEVVjYB2DnkQcoapbu5KCI4v7WU1fxVxxqZmG8DJK72P9H4ZG', 'colombo', 'wet', '2026-07-23 11:42:34', '2026-07-23 11:42:34');

INSERT INTO "user_activity" ("id", "user_id", "plant_id", "action", "recorded_at") VALUES
(1, 2, 5, 'add', '2026-07-22 15:55:09'),
(2, 2, 4, 'add', '2026-07-22 15:55:15'),
(3, 1, 3, 'add', '2026-07-23 11:04:44'),
(4, 1, 1, 'add', '2026-07-23 11:04:55'),
(5, 1, 5, 'add', '2026-07-23 11:05:05'),
(6, 1, 4, 'add', '2026-07-23 11:21:29');

