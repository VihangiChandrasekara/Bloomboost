# ============================================================
#  AI Plant Recommendation Engine
#  backend/ai/recommender.py
#
#  HOW THE AI WORKS (3-method hybrid approach):
#
#  Method 1 – Rule-Based Scoring (50% weight)
#    Compares the user's current sensor readings against each
#    plant's ideal growing conditions. Plants that best match
#    the user's real environment score highest.
#
#  Method 2 – Content-Based Filtering (30% weight)
#    Uses scikit-learn's TF-IDF vectorizer to convert each
#    plant's features (zone, category, sunlight, etc.) into
#    numerical vectors. Then cosine similarity finds plants
#    similar to what the user already grows.
#
#  Method 3 – User Preference Scoring (20% weight)
#    Reads the user's activity history (plants they've viewed,
#    added, searched) from the database. Plants in the same
#    category/zone as the user's garden get higher scores.
#
#  Final Score = 0.5 × rule_score + 0.3 × similarity_score
#              + 0.2 × preference_score
# ============================================================

import numpy as np
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.metrics.pairwise import cosine_similarity
import sys, os

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from models.db import get_db_connection


class PlantRecommender:
    """
    Hybrid AI recommendation engine for BloomBoost.

    Usage:
        recommender = PlantRecommender()
        recommendations = recommender.recommend(
            user_id=1,
            user_zone='wet',
            sensor={'moisture': 65, 'humidity': 75, 'temperature': 27, 'light': 18000}
        )
    """

    def __init__(self):
        # TF-IDF vectorizer for content-based filtering
        self.vectorizer = TfidfVectorizer()
        self._all_plants   = []   # Cached plant list from DB
        self._tfidf_matrix = None # Vectorized plant features

    def _load_plants(self) -> list:
        """
        Load all system plants from the database.
        Returns a list of plant dictionaries.
        """
        conn = get_db_connection()
        try:
            with conn.cursor() as cursor:
                cursor.execute(
                    """SELECT id, name, scientific_name, category, zone, sunlight,
                              moisture_min, moisture_max, humidity_min, humidity_max,
                              temp_min, temp_max, match_score, image_url, tips
                       FROM plants
                       WHERE is_custom = 0 OR is_custom IS NULL
                       ORDER BY id"""
                )
                return cursor.fetchall()
        finally:
            conn.close()

    def _build_feature_string(self, plant: dict) -> str:
        """
        Convert a plant's attributes into a text string for TF-IDF.

        This is how content-based filtering works:
        We represent each plant as a "document" of its features,
        then use TF-IDF to measure similarity between plants.

        Example output: "herb wet intermediate partial low-moisture cool"
        """
        parts = []

        # Add category (e.g., "Herb", "Fruit", "Vegetable")
        if plant.get('category'):
            parts.append(plant['category'].lower())

        # Add climate zones
        if plant.get('zone'):
            for z in plant['zone'].split(','):
                parts.append(z.strip().lower())

        # Add sunlight requirement
        if plant.get('sunlight'):
            parts.append(plant['sunlight'].lower().replace(' ', '_'))

        # Discretize moisture range into categories
        avg_moisture = (plant.get('moisture_min', 60) + plant.get('moisture_max', 80)) / 2
        if avg_moisture < 50:
            parts.append('drought_tolerant')
        elif avg_moisture < 70:
            parts.append('moderate_moisture')
        else:
            parts.append('high_moisture')

        # Discretize temperature range
        avg_temp = (plant.get('temp_min', 22) + plant.get('temp_max', 30)) / 2
        if avg_temp < 22:
            parts.append('cool_climate')
        elif avg_temp < 28:
            parts.append('warm_climate')
        else:
            parts.append('hot_climate')

        return ' '.join(parts)

    def train(self):
        """
        Load plants from the database and build the TF-IDF model.
        Call this once when the Flask app starts (done in app.py).
        """
        self._all_plants = self._load_plants()

        if not self._all_plants:
            print("[WARNING] No plants in database. Run sql/seed_data.sql first.")
            return

        # Build feature strings for every plant
        feature_strings = [self._build_feature_string(p) for p in self._all_plants]

        # Fit TF-IDF and transform features into numerical matrix
        self._tfidf_matrix = self.vectorizer.fit_transform(feature_strings)
        print(f"[OK] Plant recommender trained on {len(self._all_plants)} plants.")

    def _rule_based_score(self, plant: dict, sensor: dict, user_zone: str) -> float:
        """
        Method 1: Environmental match score (0.0 to 1.0).

        Checks how well current sensor readings fit the plant's
        ideal growing conditions. Also checks climate zone match.
        """
        score = 0.0
        total = 4.0   # 4 factors to check

        moisture    = sensor.get('moisture', 65)
        humidity    = sensor.get('humidity', 75)
        temperature = sensor.get('temperature', 27)
        light       = sensor.get('light', 15000)

        # Check each condition: add 1.0 if within range, partial credit if close
        def range_score(val, min_val, max_val):
            if min_val <= val <= max_val:
                return 1.0   # Perfect
            # Partial credit if within 10 units of range
            margin = max(10, (max_val - min_val) * 0.2)
            if val < min_val:
                return max(0.0, 1.0 - (min_val - val) / margin)
            return max(0.0, 1.0 - (val - max_val) / margin)

        score += range_score(moisture,    plant['moisture_min'], plant['moisture_max'])
        score += range_score(humidity,    plant['humidity_min'], plant['humidity_max'])
        score += range_score(temperature, plant['temp_min'],     plant['temp_max'])

        # Sunlight/light check
        sunlight_need = plant.get('sunlight', 'Partial')
        if sunlight_need == 'Full Sun' and light > 15000:
            score += 1.0
        elif sunlight_need == 'Partial' and 5000 < light <= 20000:
            score += 1.0
        elif sunlight_need == 'Shade' and light < 8000:
            score += 1.0
        else:
            score += 0.3   # Partial credit

        # Zone match bonus (extra 20% if zone matches user's zone)
        zone_bonus = 0.0
        if user_zone and plant.get('zone'):
            if user_zone.lower() in plant['zone'].lower():
                zone_bonus = 0.2

        return min(1.0, (score / total) + zone_bonus)

    def _similarity_score(self, garden_plant_ids: list) -> np.ndarray:
        """
        Method 2: Content-based similarity scores.

        Finds plants similar to those already in the user's garden
        by computing cosine similarity on TF-IDF feature vectors.

        Returns:
            np.ndarray: Similarity score (0.0–1.0) for each plant.
        """
        if self._tfidf_matrix is None or not garden_plant_ids:
            # No garden data – return uniform scores
            return np.ones(len(self._all_plants)) * 0.5

        # Find indices of garden plants in our all_plants list
        all_ids = [p['id'] for p in self._all_plants]
        garden_indices = [
            all_ids.index(gid) for gid in garden_plant_ids
            if gid in all_ids
        ]

        if not garden_indices:
            return np.ones(len(self._all_plants)) * 0.5

        # Get TF-IDF vectors for the user's garden plants
        garden_vectors = self._tfidf_matrix[garden_indices]

        # Compute mean similarity of each plant to the garden
        similarities = cosine_similarity(self._tfidf_matrix, garden_vectors)
        return similarities.mean(axis=1)  # Average across all garden plants

    def _preference_score(self, user_id: int) -> dict:
        """
        Method 3: User preference learning.

        Reads what the user has viewed/added/searched and returns
        a score per category, indicating user interests.

        Returns:
            dict: { plant_id: score } preference scores
        """
        conn = get_db_connection()
        try:
            with conn.cursor() as cursor:
                # Get user's activity history
                cursor.execute(
                    """SELECT plant_id,
                              SUM(CASE action WHEN 'add'    THEN 3
                                              WHEN 'view'   THEN 1
                                              WHEN 'search' THEN 2
                                              ELSE 0 END) AS weight
                       FROM user_activity
                       WHERE user_id = %s
                       GROUP BY plant_id""",
                    (user_id,)
                )
                activity = cursor.fetchall()

                if not activity:
                    return {}

                # Get categories of plants the user interacted with
                interacted_ids = [row['plant_id'] for row in activity]
                cursor.execute(
                    f"SELECT id, category FROM plants WHERE id IN ({','.join(['%s']*len(interacted_ids))})",
                    interacted_ids
                )
                categories = {row['id']: row['category'] for row in cursor.fetchall()}

                # Aggregate weights by category
                cat_weights = {}
                for row in activity:
                    cat = categories.get(row['plant_id'], 'Other')
                    cat_weights[cat] = cat_weights.get(cat, 0) + row['weight']

                # Normalize category weights
                max_weight = max(cat_weights.values(), default=1)
                cat_scores = {cat: w / max_weight for cat, w in cat_weights.items()}

                return cat_scores

        finally:
            conn.close()

    def recommend(self, user_id: int, user_zone: str,
                  sensor: dict, limit: int = 8) -> list:
        """
        Generate AI plant recommendations for a user.

        Args:
            user_id   (int):  The user's database ID.
            user_zone (str):  User's climate zone ('wet'/'dry'/'intermediate').
            sensor    (dict): Current sensor readings.
            limit     (int):  Max number of recommendations to return.

        Returns:
            list: Sorted list of recommended plants with scores and reasons.
        """
        if not self._all_plants:
            self.train()  # Auto-train if not done yet

        # ── 1. Get the user's current garden plant IDs ────────
        conn = get_db_connection()
        try:
            with conn.cursor() as cursor:
                cursor.execute(
                    "SELECT plant_id FROM garden_plants WHERE user_id = %s",
                    (user_id,)
                )
                garden_ids = [row['plant_id'] for row in cursor.fetchall()]
        finally:
            conn.close()

        # ── 2. Compute similarity scores (Method 2) ───────────
        similarity_scores = self._similarity_score(garden_ids)

        # ── 3. Get user preferences (Method 3) ────────────────
        cat_preferences = self._preference_score(user_id)

        # ── 4. Score every plant ──────────────────────────────
        results = []
        for idx, plant in enumerate(self._all_plants):
            # Skip plants already in garden
            if plant['id'] in garden_ids:
                continue

            # Method 1: Rule-based environmental match
            rule_score = self._rule_based_score(plant, sensor, user_zone)

            # Method 2: Content similarity to user's garden
            sim_score = float(similarity_scores[idx]) if idx < len(similarity_scores) else 0.5

            # Method 3: Preference based on category interactions
            pref_score = float(cat_preferences.get(plant.get('category', 'Other'), 0.5))

            # Hybrid final score (weighted combination)
            final_score = (0.5 * rule_score) + (0.3 * sim_score) + (0.2 * pref_score)

            # Build a human-readable reason string
            reasons = []
            if rule_score > 0.8:
                reasons.append("Excellent match for your current climate")
            elif rule_score > 0.6:
                reasons.append("Good match for your environment")
            if user_zone and plant.get('zone') and user_zone in plant['zone']:
                reasons.append(f"Grows well in {user_zone} zone")
            if sim_score > 0.7:
                reasons.append("Similar to plants in your garden")
            if pref_score > 0.7:
                reasons.append(f"Matches your interest in {plant.get('category', '')}s")

            reason = ' • '.join(reasons) if reasons else "Recommended for Sri Lanka gardens"

            results.append({
                'plant':        plant,
                'score':        round(final_score, 4),
                'rule_score':   round(rule_score,  4),
                'sim_score':    round(sim_score,   4),
                'pref_score':   round(pref_score,  4),
                'reason':       reason,
            })

        # Sort by final score (highest first) and return top N
        results.sort(key=lambda x: x['score'], reverse=True)
        return results[:limit]
