# ============================================================
#  BloomBoost AI Chatbot Route (Production Grade)
#  backend/routes/chatbot.py
#
#  FEATURES:
#   1. Answers ANY question (General AI + Gardening + BloomBoost)
#   2. Dynamic RAG retrieval from PostgreSQL/Supabase:
#       - Live IoT sensor readings (Moisture, Humidity, Temp, Light)
#       - User's active garden plants & health status
#       - Database plant profiles (Carrot, Tomato, Gotukola, etc.)
#       - Sri Lanka 25 Districts (Agro-climatic zone & avg soil pH)
#       - ML Leaf Disease Analysis predictions
#   3. Persists full chat conversation history in database (chat_messages)
#   4. OpenAI GPT (gpt-4o-mini / gpt-3.5-turbo / gpt-4o) with
#      automatic intelligent local fallback when key is not set
#   5. Returns both "response" and "reply" keys for all frontends
# ============================================================

from flask import Blueprint, request, jsonify
import os
import json
import logging
from datetime import datetime
from typing import Optional, List, Dict

# ── OpenAI Client ─────────────────────────────────────────────
try:
    # pyrefly: ignore [missing-import]
    from openai import OpenAI
    _openai_available = True
except ImportError:
    _openai_available = False

# ── Database helper ───────────────────────────────────────────
try:
    from models.db import get_db_connection, execute_query
    _db_available = True
except ImportError:
    _db_available = False

logger = logging.getLogger(__name__)

chatbot_bp = Blueprint('chatbot', __name__)

_client: Optional[object] = None

def _get_openai_client():
    global _client
    if _client is None and _openai_available:
        api_key = os.getenv('OPENAI_API_KEY', '').strip()
        if api_key and api_key != 'your-openai-api-key-here':
            try:
                _client = OpenAI(api_key=api_key)
            except Exception as e:
                logger.error(f"Failed to initialize OpenAI client: {e}")
                _client = None
    return _client


# ── Sri Lanka 25 Districts (Average Soil pH & Climate Zones) ──
DISTRICT_DATA = {
    "Colombo":      {"zone": "Wet",          "ph": 6.2, "elevation": "Lowland",   "rainfall": "2500mm+"},
    "Gampaha":      {"zone": "Wet",          "ph": 6.0, "elevation": "Lowland",   "rainfall": "2400mm"},
    "Kalutara":     {"zone": "Wet",          "ph": 5.8, "elevation": "Lowland",   "rainfall": "3000mm+"},
    "Kandy":        {"zone": "Intermediate", "ph": 5.5, "elevation": "Mid-country","rainfall": "2000mm"},
    "Matale":       {"zone": "Intermediate", "ph": 6.1, "elevation": "Mid-country","rainfall": "1800mm"},
    "Nuwara Eliya": {"zone": "Wet",          "ph": 4.8, "elevation": "Up-country", "rainfall": "2200mm"},
    "Galle":        {"zone": "Wet",          "ph": 5.6, "elevation": "Lowland",   "rainfall": "2600mm"},
    "Matara":       {"zone": "Wet",          "ph": 5.7, "elevation": "Lowland",   "rainfall": "2300mm"},
    "Hambantota":   {"zone": "Dry",          "ph": 7.2, "elevation": "Lowland",   "rainfall": "1000mm"},
    "Jaffna":       {"zone": "Dry",          "ph": 7.8, "elevation": "Lowland",   "rainfall": "1200mm"},
    "Kilinochchi":  {"zone": "Dry",          "ph": 7.5, "elevation": "Lowland",   "rainfall": "1250mm"},
    "Mannar":       {"zone": "Dry",          "ph": 7.6, "elevation": "Lowland",   "rainfall": "950mm"},
    "Vavuniya":     {"zone": "Dry",          "ph": 6.8, "elevation": "Lowland",   "rainfall": "1300mm"},
    "Mullaitivu":   {"zone": "Intermediate", "ph": 6.7, "elevation": "Lowland",   "rainfall": "1400mm"},
    "Batticaloa":   {"zone": "Intermediate", "ph": 6.5, "elevation": "Lowland",   "rainfall": "1600mm"},
    "Ampara":       {"zone": "Intermediate", "ph": 6.6, "elevation": "Lowland",   "rainfall": "1700mm"},
    "Trincomalee":  {"zone": "Dry",          "ph": 6.9, "elevation": "Lowland",   "rainfall": "1500mm"},
    "Kurunegala":   {"zone": "Intermediate", "ph": 6.1, "elevation": "Lowland",   "rainfall": "1800mm"},
    "Puttalam":     {"zone": "Dry",          "ph": 7.0, "elevation": "Lowland",   "rainfall": "1100mm"},
    "Anuradhapura": {"zone": "Dry",          "ph": 6.8, "elevation": "Lowland",   "rainfall": "1300mm"},
    "Polonnaruwa":  {"zone": "Dry",          "ph": 6.7, "elevation": "Lowland",   "rainfall": "1400mm"},
    "Badulla":      {"zone": "Intermediate", "ph": 5.4, "elevation": "Up-country", "rainfall": "1900mm"},
    "Monaragala":   {"zone": "Intermediate", "ph": 6.3, "elevation": "Lowland",   "rainfall": "1600mm"},
    "Ratnapura":    {"zone": "Wet",          "ph": 5.5, "elevation": "Lowland",   "rainfall": "3500mm+"},
    "Kegalle":      {"zone": "Wet",          "ph": 5.7, "elevation": "Mid-country","rainfall": "2800mm"},
}

# ── Plant Suitability Knowledge Base (Sri Lanka & Tropical) ──
PLANT_KNOWLEDGE = {
    "carrot": {
        "suitable_zones": ["Up-country Wet (Nuwara Eliya, Badulla, Bandarawela)", "Mid-country (cool areas with loose soil)"],
        "temp_range": "15–24°C",
        "soil": "Deep, loose, sandy loam, free of stones (pH 6.0–6.8)",
        "water": "Moderate; keep soil evenly moist, avoid waterlogging",
        "guidance": "Carrots thrive best in cool Up-country areas like Nuwara Eliya, Badulla, and Welimada. In lowland wet zones (like Colombo/Gampaha), tropical heat causes poor root development and bitterness, but heat-tolerant varieties (e.g., Kuroda) can be grown in deep raised planter boxes or pots with loose, well-draining potting mix during the cooler months."
    },
    "tomato": {
        "suitable_zones": ["Wet", "Intermediate", "Dry (with irrigation)"],
        "temp_range": "20–30°C",
        "soil": "Well-drained loam rich in organic compost (pH 6.0–6.8)",
        "water": "Regular watering at base, moisture 60–75%",
        "guidance": "Tomatoes grow very well across Sri Lanka. In the Wet zone, provide shelter from torrential rains to prevent fungal leaf blight and blossom end rot. Stake the vines and prune lower leaves."
    },
    "gotukola": {
        "suitable_zones": ["Wet", "Intermediate", "Lowland"],
        "temp_range": "22–32°C",
        "soil": "Moist, rich, clay loam to sandy loam (pH 5.5–7.0)",
        "water": "High moisture requirement (70–85%), partial shade",
        "guidance": "Gotukola is a native Sri Lankan medicinal herb ideal for wet and intermediate zones. It thrives in damp, shaded to semi-shaded areas. Ideal for ground cover or shallow pots."
    },
    "chili": {
        "suitable_zones": ["Dry", "Intermediate", "Wet"],
        "temp_range": "24–35°C",
        "soil": "Well-drained sandy loam (pH 6.0–7.0)",
        "water": "Moderate moisture 50–65%, full sun",
        "guidance": "Chili thrives in sunny Sri Lankan gardens. Avoid overwatering to prevent root rot and leaf curl virus (transmitted by thrips/whiteflies). Spray neem oil regularly."
    },
    "brinjal": {
        "suitable_zones": ["Wet", "Dry", "Intermediate"],
        "temp_range": "22–32°C",
        "soil": "Deep, fertile loam rich in organic matter (pH 5.5–6.8)",
        "water": "Moderate regular watering, full sun",
        "guidance": "Eggplant/Brinjal is very hardy and productive in home gardens. Watch out for shoot and fruit borer; use neem oil spray."
    },
    "basil": {
        "suitable_zones": ["Wet", "Intermediate", "Dry"],
        "temp_range": "20–30°C",
        "soil": "Rich, moist, well-drained soil (pH 6.0–7.5)",
        "water": "Keep soil moderately moist (55–70%)",
        "guidance": "Great companion plant for tomatoes, repels pests naturally."
    },
    "spinach": {
        "suitable_zones": ["Wet", "Intermediate"],
        "temp_range": "18–28°C",
        "soil": "Organic rich, moist soil (pH 6.5–7.5)",
        "water": "Consistent moisture, partial shade",
        "guidance": "Malabar spinach (Nivithi) is ideal for warm wet lowlands, whereas English spinach prefers cooler climates."
    },
    "lettuce": {
        "suitable_zones": ["Up-country", "Mid-country", "Wet Zone (with 50% shade)"],
        "temp_range": "16–25°C",
        "soil": "Loose, humus-rich soil with high water retention (pH 6.0–7.0)",
        "water": "Consistent light watering, soil moisture 65–80%",
        "guidance": "Lettuce grows quickly in home containers. In hot lowlands, place in morning sun / afternoon shade to prevent bolting (premature flowering)."
    },
    "curry leaf": {
        "suitable_zones": ["Wet", "Intermediate", "Dry"],
        "temp_range": "22–35°C",
        "soil": "Well-draining loamy soil with compost (pH 6.0–7.5)",
        "water": "Low to moderate watering once established",
        "guidance": "Karapincha is essential in Sri Lankan home gardens. Prune tips regularly to encourage bushy branching."
    },
    "mango": {
        "suitable_zones": ["Dry Zone (Jaffna, Hambantota)", "Intermediate", "Wet"],
        "temp_range": "24–36°C",
        "soil": "Deep alluvial or loamy soil (pH 5.5–7.5)",
        "water": "Low to moderate, needs dry spell for flowering",
        "guidance": "TomEJC and Karthacolomban mangoes produce highest yields in dry and intermediate zones with full sunlight."
    },
    "strawberry": {
        "suitable_zones": ["Up-country Wet (Nuwara Eliya, Ambewela, Bandarawela)"],
        "temp_range": "12–22°C",
        "soil": "Rich, acidic sandy loam with high compost (pH 5.5–6.5)",
        "water": "Consistent moisture (60–75%), avoid wetting berries",
        "guidance": "Strawberries require cool temperatures and cool nights found only in Sri Lanka's high elevation zones (1500m+)."
    },
    "okra": {
        "suitable_zones": ["Wet", "Dry", "Intermediate"],
        "temp_range": "24–35°C",
        "soil": "Well-draining fertile soil (pH 6.0–6.8)",
        "water": "Moderate watering, full sun",
        "guidance": "Bandakka is highly productive in tropical heat. Harvest pods every 2 days when young and tender."
    },
    "cucumber": {
        "suitable_zones": ["Wet", "Dry", "Intermediate"],
        "temp_range": "22–32°C",
        "soil": "Rich, loose, well-draining soil with mulch (pH 6.0–7.0)",
        "water": "High water requirement (65–80%), daily morning watering",
        "guidance": "Provide vertical trellis to keep fruits off the damp ground and reduce fungal leaf spots."
    },
    "capsicum": {
        "suitable_zones": ["Up-country", "Mid-country", "Wet Zone"],
        "temp_range": "18–28°C",
        "soil": "Fertile loam with organic manure (pH 6.0–6.8)",
        "water": "Moderate regular watering",
        "guidance": "Bell peppers prefer slightly milder temperatures than hot chilies. Mulch soil to conserve moisture."
    },
    "radish": {
        "suitable_zones": ["All zones (Rabu)"],
        "temp_range": "15–30°C",
        "soil": "Loose sandy loam free of debris (pH 6.0–7.0)",
        "water": "Even watering to prevent root splitting",
        "guidance": "Fastest growing root vegetable (ready in 25–35 days). Great for beginner gardeners."
    }
}


# ── System Prompt for OpenAI ──────────────────────────────────
_SYSTEM_PROMPT = """You are BloomBoost AI Assistant — a smart, friendly, and expert AI companion for gardeners, urban farmers, and users in Sri Lanka and worldwide.

YOUR CAPABILITIES:
1. General AI Knowledge: Answer general questions, science, climate, technology, and application guidance clearly.
2. Gardening & Plant Expertise: Give accurate advice on plant suitability (e.g. "Is carrot suitable for my garden?"), watering, soil preparation, pest control, organic fertilizers, and seasonal planting.
3. Sri Lankan Context: You understand Sri Lanka's 25 districts, agro-climatic zones (Wet, Dry, Intermediate), typical soil pH, and tropical weather patterns (Yala / Maha monsoon seasons).
4. Real-time Garden Awareness: You have live access to the user's IoT sensor readings (soil moisture, humidity, temperature, solar radiation), active garden plants, and ML disease predictions.

RULES:
- When a user asks if a specific plant (like Carrot, Tomato, Gotukola, Strawberry, etc.) is suitable, analyze their location/climate zone, soil requirements, and temperature needs.
- If live sensor readings are provided in context, intelligently use them to give actionable advice (e.g. moisture <40% means water soon; humidity >85% warning for fungal risk).
- Explain WHY you recommend something simply and clearly.
- Promote organic and sustainable home gardening methods.
- Be encouraging, polite, and structure multi-step advice with clean bullet points.
"""


# ── Database Operations ───────────────────────────────────────
def _db_save_message(user_id: int, role: str, content: str):
    """Save a chat message to PostgreSQL/Supabase table chat_messages."""
    if not _db_available:
        return
    try:
        conn = get_db_connection()
        with conn.cursor() as cur:
            cur.execute(
                "INSERT INTO chat_messages (user_id, role, content) VALUES (%s, %s, %s)",
                (user_id, role, content)
            )
        conn.close()
    except Exception as e:
        logger.warning(f"Could not save chat to DB: {e}")


def _db_get_history(user_id: int, limit: int = 15) -> List[dict]:
    """Retrieve recent chat history from PostgreSQL."""
    if not _db_available:
        return []
    try:
        conn = get_db_connection()
        with conn.cursor() as cur:
            cur.execute(
                """SELECT role, content, created_at
                   FROM chat_messages
                   WHERE user_id = %s
                   ORDER BY created_at DESC
                   LIMIT %s""",
                (user_id, limit)
            )
            rows = cur.fetchall()
        conn.close()
        # Return in chronological order
        return list(reversed(rows)) if rows else []
    except Exception as e:
        logger.warning(f"Could not load chat history: {e}")
        return []


def _db_fetch_sensor(user_id: int) -> Optional[dict]:
    """Fetch latest sensor readings."""
    if not _db_available:
        return None
    try:
        conn = get_db_connection()
        with conn.cursor() as cur:
            cur.execute(
                """SELECT moisture, humidity, temperature, light, recorded_at
                   FROM sensor_readings
                   WHERE user_id = %s
                   ORDER BY recorded_at DESC
                   LIMIT 1""",
                (user_id,)
            )
            row = cur.fetchone()
        conn.close()
        return row
    except Exception:
        return None


def _db_fetch_garden(user_id: int) -> List[dict]:
    """Fetch user's garden plants."""
    if not _db_available:
        return []
    try:
        conn = get_db_connection()
        with conn.cursor() as cur:
            cur.execute(
                """SELECT gp.nickname, p.name as plant_name, gp.location, gp.health_status
                   FROM garden_plants gp
                   JOIN plants p ON gp.plant_id = p.id
                   WHERE gp.user_id = %s
                   LIMIT 6""",
                (user_id,)
            )
            rows = cur.fetchall()
        conn.close()
        return rows or []
    except Exception:
        return []


def _db_fetch_user_profile(user_id: int) -> Optional[dict]:
    """Fetch user location & zone."""
    if not _db_available:
        return None
    try:
        conn = get_db_connection()
        with conn.cursor() as cur:
            cur.execute(
                "SELECT location, zone FROM users WHERE id = %s",
                (user_id,)
            )
            row = cur.fetchone()
        conn.close()
        return row
    except Exception:
        return None


# ── RAG Context Builder ───────────────────────────────────────
def _build_augmented_context(
    user_id: int,
    district: Optional[str],
    active_plant: Optional[str],
    sensor_data: Optional[dict],
    ml_prediction: Optional[dict],
) -> str:
    parts = []

    # 1. Location & District Context
    user_prof = _db_fetch_user_profile(user_id) if str(user_id).isdigit() else None
    loc = district or (user_prof.get("location") if user_prof else "Sri Lanka")
    
    clean_dist = None
    if loc:
        for d in DISTRICT_DATA:
            if d.lower() in loc.lower():
                clean_dist = d
                break

    if clean_dist:
        d_info = DISTRICT_DATA[clean_dist]
        parts.append(
            f"📍 User Location: {clean_dist} District ({d_info['zone']} Zone, {d_info['elevation']}, "
            f"Avg Soil pH: {d_info['ph']}, Rainfall: {d_info['rainfall']})"
        )
    elif loc:
        parts.append(f"📍 User Location: {loc}")

    # 2. Live Sensor Data
    live_sensor = sensor_data or (_db_fetch_sensor(user_id) if str(user_id).isdigit() else None)
    if live_sensor:
        moist = live_sensor.get("moisture") or live_sensor.get("soil_moisture")
        hum   = live_sensor.get("humidity")
        temp  = live_sensor.get("temperature")
        light = live_sensor.get("light") or live_sensor.get("light_intensity")
        
        s_lines = []
        if moist is not None:
            status = "Low (water needed)" if float(moist) < 40 else ("High" if float(moist) > 85 else "Optimal")
            s_lines.append(f"Soil Moisture: {moist}% ({status})")
        if hum is not None:
            s_lines.append(f"Air Humidity: {hum}%")
        if temp is not None:
            s_lines.append(f"Temperature: {temp}°C")
        if light is not None:
            s_lines.append(f"Light: {light} lux")

        if s_lines:
            parts.append("🌡️ Live IoT Sensor Readings: " + " | ".join(s_lines))

    # 3. Active Plant / Garden Plants
    if active_plant:
        parts.append(f"🌱 Currently Discussed Plant: {active_plant}")

    garden = _db_fetch_garden(user_id) if str(user_id).isdigit() else []
    if garden:
        g_names = [f"{g.get('nickname') or g.get('plant_name')} ({g.get('health_status', 'healthy')})" for g in garden]
        parts.append("🪴 User's Garden Plants: " + ", ".join(g_names))

    # 4. ML Image Prediction
    if ml_prediction:
        p_name = ml_prediction.get("plant_name", "")
        cond   = ml_prediction.get("condition", "")
        conf   = ml_prediction.get("confidence", 0)
        parts.append(f"🔬 Recent AI Leaf Scan: {p_name} — Diagnosis: {cond} (Confidence: {conf}%)")

    return "\n".join(parts)


# ── Intelligent Local Knowledge Engine (Fallback) ────────────
def _local_knowledge_engine(message: str, context_str: str, district: Optional[str], active_plant: Optional[str]) -> str:
    """
    High-quality comprehensive fallback when OpenAI API key is not active.
    Can answer plant suitability (e.g., carrots), watering, pests, and general gardening.
    """
    msg = message.lower()
    dist = district or "Colombo"

    # Match plant query (e.g. "is carrot suitable for my garden")
    for plant_key, p_info in PLANT_KNOWLEDGE.items():
        if plant_key in msg:
            return (
                f"🥕 **Suitability Guide for {plant_key.capitalize()} in {dist}:**\n\n"
                f"• **Ideal Climate & Zones:** {', '.join(p_info['suitable_zones'])}\n"
                f"• **Temperature:** {p_info['temp_range']}\n"
                f"• **Soil Requirement:** {p_info['soil']}\n"
                f"• **Watering:** {p_info['water']}\n\n"
                f"**Gardener's Advice:**\n{p_info['guidance']}\n\n"
                f"💡 *Tip: Make sure your soil has good drainage before planting!*"
            )

    # General watering inquiry
    if any(k in msg for k in ["water", "irrigat", "dry", "moisture"]):
        return (
            "💧 **Smart Watering Advice:**\n\n"
            "• **When to water:** Check your soil moisture. If below 40%, water immediately at the base.\n"
            "• **Best Time:** Early morning (6:00 AM – 8:00 AM) to minimize evaporation and prevent fungal diseases.\n"
            "• **Technique:** Water deep into the root zone rather than spraying leaves.\n\n"
            "🌿 *BloomBoost IoT sensors will alert you automatically when soil moisture drops below threshold!*"
        )

    # Yellow leaves / diseases
    if any(k in msg for k in ["yellow", "disease", "fungus", "spot", "blight", "pest"]):
        return (
            "🌿 **Plant Health Diagnosis & Treatment:**\n\n"
            "• **Yellowing Leaves:** Typically caused by either nitrogen deficiency or overwatering (soil moisture >80%).\n"
            "• **Leaf Spots / Blight:** Caused by high humidity (>85%) and wet foliage. Remove infected leaves immediately.\n"
            "• **Organic Remedy:** Spray diluted neem oil (5ml per liter with mild soap) once a week in late afternoon.\n\n"
            "💡 *Tip: Use the **Leaf Analysis** tab in BloomBoost to snap a photo and diagnose disease with our ML model!*"
        )

    # Fertilizers & Nutrition
    if any(k in msg for k in ["fertiliz", "compost", "manure", "npk", "feed", "nutrient", "tea waste", "jeevamrutha"]):
        return (
            "🌱 **Organic Fertilizer & Soil Enrichment Guide:**\n\n"
            "• **Compost Base:** Mix 30% decomposed cow dung or kitchen compost with 50% topsoil and 20% coir dust (pith).\n"
            "• **Nitrogen Booster:** Used tea leaves and diluted cow urine (1:10 with water) promote lush green leaf growth.\n"
            "• **Phosphorus & Potassium:** Crushed eggshells provide calcium (prevents blossom end rot) and wood ash provides potassium for flowering and fruiting.\n"
            "• **Feeding Schedule:** Apply a handful of organic compost every 2 to 3 weeks around the plant drip line."
        )

    # Soil pH & Soil Health
    if any(k in msg for k in ["ph", "acidic", "alkaline", "dolomite", "lime", "soil mix"]):
        return (
            f"🧪 **Soil pH & Preparation Guide for {dist}:**\n\n"
            f"• **Typical Soil pH in {dist}:** ~{DISTRICT_DATA.get(dist, {}).get('ph', 6.0)}\n"
            "• **Ideal Garden Range:** Most vegetables prefer slightly acidic to neutral soil (pH 6.0 – 6.8).\n"
            "• **How to Raise pH (Acidic soil):** Add agricultural dolomite or slaked lime (50g per sq. meter).\n"
            "• **How to Lower pH (Alkaline soil):** Mix well-rotted organic compost, sulfur, or aged leaf mold.\n"
            "• **Ideal Potting Mix:** 1 part Topsoil + 1 part Compost/Cow Dung + 1 part Coir Dust + handful of Biochar."
        )

    # Sunlight & Temperature
    if any(k in msg for k in ["sunlight", "shade", "light", "solar", "temp", "hot", "heat"]):
        return (
            "☀️ **Sunlight & Climate Care:**\n\n"
            "• **Full Sun Plants (6+ hours):** Chili, Tomato, Brinjal, Okra, Cucumber, Capsicum.\n"
            "• **Partial Shade Plants (3–4 hours):** Gotukola, Mint, Lettuce, Spinach, Ferns, Orchids.\n"
            "• **Heat Protection:** During peak tropical sun (11:00 AM – 2:00 PM), use 50% green agro-shade netting to protect tender leafy greens.\n"
            "• **Mulching:** Cover exposed soil with dried leaves or straw to keep root zones cool and retain moisture."
        )

    # Sri Lanka District Specific Recommendation
    for d_name, d_val in DISTRICT_DATA.items():
        if d_name.lower() in msg:
            return (
                f"📍 **Gardening Guide for {d_name} District ({d_val['zone']} Zone):**\n\n"
                f"• **Elevation & Climate:** {d_val['elevation']} | Avg Rainfall: {d_val['rainfall']}\n"
                f"• **Soil Characteristic:** Average Soil pH is **{d_val['ph']}**.\n"
                f"• **Recommended Crops:**\n"
                f"  - **Leafy Greens:** Gotukola, Malabar Spinach, Mukunuwenna, Kangkong\n"
                f"  - **Vegetables:** Tomato, Green Chili, Brinjal, Okra, Yardlong Beans, Snake Gourd\n"
                f"  - **Herbs & Spices:** Karapincha (Curry leaf), Ginger, Turmeric, Lemongrass\n\n"
                f"💡 *Tip: Check your live IoT sensor tab for real-time soil moisture before planting!*"
            )

    # General AI and BloomBoost App Guide
    if any(k in msg for k in ["bloomboost", "app", "sensor", "what can you do", "help", "who are you", "feature"]):
        return (
            "🌱 **I am BloomBoost AI Assistant!**\n\n"
            "Here is how I help you maintain a thriving garden:\n\n"
            "1. **Crop Suitability Advice:** Ask *'Is carrot / tomato / chili suitable for my garden?'*\n"
            "2. **Live Sensor Monitoring:** I read your ESP32 soil moisture, humidity, temperature, and solar light sensors in real-time.\n"
            "3. **Leaf Disease Diagnosis:** Snap a photo in the **Leaf Analysis** tab to detect diseases and get instant organic remedies.\n"
            "4. **Smart Alerts:** I notify you whenever your garden soil gets too dry or conditions become risky.\n\n"
            "Ask me anything about your plants or gardening!"
        )

    # Default friendly gardening answer
    return (
        f"🌿 **BloomBoost Assistant:**\n\n"
        f"I'm here to help with your garden in **{dist}**!\n\n"
        f"You can ask me questions such as:\n"
        f"• *'Is carrot suitable for my garden in {dist}?'*\n"
        f"• *'Should I water my plants right now?'*\n"
        f"• *'Why are my tomato leaves turning yellow?'*\n"
        f"• *'What is the best organic fertilizer for chili?'*\n\n"
        f"How can I assist your garden today?"
    )


# ────────────────────────────────────────────────────────────
#  MAIN CHAT ENDPOINT
#  POST /api/chat  &  POST /api/v1/chatbot/chat
# ────────────────────────────────────────────────────────────
@chatbot_bp.route('/chat', methods=['POST', 'OPTIONS'])
@chatbot_bp.route('/v1/chatbot/chat', methods=['POST', 'OPTIONS'])
def chat():
    """
    Main BloomBoost AI Chat Endpoint.
    Accepts:
      {
        "user_id": 1,
        "message": "is carrot suitable for my garden",
        "district": "Colombo",
        "active_plant": "Carrot",
        "ml_prediction": {...}
      }
    Returns:
      {
        "success": true,
        "reply": "...",
        "response": "...",
        "context_used": true,
        "timestamp": "..."
      }
    """
    if request.method == 'OPTIONS':
        return jsonify({"status": "ok"}), 200

    try:
        data = request.get_json(force=True) or {}
    except Exception:
        return jsonify({"error": "Invalid JSON body"}), 400

    user_id = data.get("user_id", 1)
    user_message = (data.get("message") or "").strip()

    if not user_message:
        return jsonify({"error": "Message is required"}), 400

    district      = data.get("district")
    active_plant  = data.get("active_plant")
    ml_prediction = data.get("ml_prediction")
    sensor_data   = data.get("sensor_data")

    # 1. Build RAG Context
    try:
        u_id_int = int(user_id) if str(user_id).isdigit() else 1
    except Exception:
        u_id_int = 1

    context_str = _build_augmented_context(
        user_id=u_id_int,
        district=district,
        active_plant=active_plant,
        sensor_data=sensor_data,
        ml_prediction=ml_prediction,
    )

    # 2. Retrieve Conversation History from Database
    db_history = _db_get_history(u_id_int, limit=8)

    # 3. Call OpenAI API or Local Knowledge Engine
    client = _get_openai_client()
    ai_reply = None

    if client:
        try:
            # Prepare messages payload
            messages = [{"role": "system", "content": _SYSTEM_PROMPT}]

            if context_str:
                messages.append({
                    "role": "system",
                    "content": f"CURRENT BLOOMBOOST SYSTEM CONTEXT:\n{context_str}"
                })

            for msg in db_history:
                role = msg.get("role", "user")
                if role in ["user", "assistant"]:
                    messages.append({"role": role, "content": msg.get("content", "")})

            messages.append({"role": "user", "content": user_message})

            model_name = os.getenv("OPENAI_MODEL", "gpt-4o-mini")
            
            completion = client.chat.completions.create(
                model=model_name,
                messages=messages,
                max_tokens=int(os.getenv("OPENAI_MAX_TOKENS", "600")),
                temperature=0.7,
            )
            ai_reply = completion.choices[0].message.content
        except Exception as e:
            logger.error(f"OpenAI completion error: {e}")
            ai_reply = None

    # Fallback to smart local knowledge engine if API unavailable
    if not ai_reply:
        ai_reply = _local_knowledge_engine(user_message, context_str, district, active_plant)

    # 4. Save Both Messages to Database (chat_messages)
    _db_save_message(u_id_int, "user", user_message)
    _db_save_message(u_id_int, "assistant", ai_reply)

    # 5. Return Response (with both 'response' and 'reply' keys)
    return jsonify({
        "success": True,
        "reply": ai_reply,
        "response": ai_reply,
        "context_used": bool(context_str.strip()),
        "timestamp": datetime.now().isoformat(),
    }), 200


# ────────────────────────────────────────────────────────────
#  CHAT HISTORY ENDPOINTS
#  GET /api/chat/history/<user_id>
# ────────────────────────────────────────────────────────────
@chatbot_bp.route('/chat/history/<user_id>', methods=['GET'])
@chatbot_bp.route('/v1/chatbot/conversation/<user_id>', methods=['GET'])
def get_history(user_id):
    """Retrieve chat history for a specific user."""
    try:
        u_id = int(user_id) if str(user_id).isdigit() else 1
    except Exception:
        u_id = 1
    messages = _db_get_history(u_id, limit=30)
    formatted = [
        {
            "role": m.get("role"),
            "content": m.get("content"),
            "timestamp": str(m.get("created_at", ""))
        }
        for m in messages
    ]
    return jsonify({
        "user_id": user_id,
        "message_count": len(formatted),
        "messages": formatted,
    }), 200


# ────────────────────────────────────────────────────────────
#  CLEAR HISTORY ENDPOINT
#  DELETE /api/chat/history/<user_id>
# ────────────────────────────────────────────────────────────
@chatbot_bp.route('/chat/history/<user_id>', methods=['DELETE'])
@chatbot_bp.route('/v1/chatbot/conversation/<user_id>', methods=['DELETE'])
def clear_history(user_id):
    """Clear chat history for a user in database."""
    if _db_available:
        try:
            conn = get_db_connection()
            with conn.cursor() as cur:
                cur.execute("DELETE FROM chat_messages WHERE user_id = %s", (user_id,))
            conn.close()
        except Exception as e:
            logger.warning(f"Could not clear chat messages: {e}")
    return jsonify({"success": True}), 200
