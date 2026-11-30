"""
BloomBoost Chatbot Flask Routes
RESTful API endpoints for the AI chatbot

Add this to your Flask app:
    from routes.chatbot import chatbot_bp
    app.register_blueprint(chatbot_bp)
"""

from flask import Blueprint, request, jsonify, Response
from chatbot_module import BloomBoostChatbot, validate_chatbot_input
import logging
from datetime import datetime
import json

logger = logging.getLogger(__name__)
chatbot_bp = Blueprint('chatbot', __name__, url_prefix='/api/v1/chatbot')

# Initialize chatbot (singleton)
try:
    chatbot = BloomBoostChatbot()
    logger.info("Chatbot initialized successfully")
except Exception as e:
    logger.error(f"Failed to initialize chatbot: {str(e)}")
    chatbot = None

# Store conversations in memory (use database in production)
conversations = {}  # {user_id: [messages]}
max_conversations = 1000  # Prevent memory overflow


# ============================================================================
# HELPER FUNCTIONS
# ============================================================================

def get_conversation(user_id: str) -> list:
    """Get or create conversation for user"""
    if user_id not in conversations:
        conversations[user_id] = []
    return conversations[user_id]


def save_message(user_id: str, role: str, content: str):
    """Save message to conversation history"""
    conversation = get_conversation(user_id)
    conversation.append({
        "role": role,
        "content": content,
        "timestamp": datetime.now().isoformat()
    })
    
    # Keep conversations manageable
    if len(conversation) > 100:
        conversations[user_id] = conversation[-100:]


def cleanup_conversations():
    """Remove old conversations to prevent memory overflow"""
    if len(conversations) > max_conversations:
        # Remove oldest 10% of conversations
        num_to_remove = max_conversations // 10
        for user_id in list(conversations.keys())[:num_to_remove]:
            del conversations[user_id]
        logger.warning(f"Cleaned up {num_to_remove} old conversations")


# ============================================================================
# MAIN CHAT ENDPOINT
# ============================================================================

@chatbot_bp.route('/chat', methods=['POST'])
def chat():
    """
    Main chat endpoint
    
    Request JSON:
    {
        "user_id": "user_123",
        "message": "How do I care for tomatoes?",
        "plant_type": "Tomato" (optional),
        "health_status": "Healthy" (optional),
        "climate_zone": "Wet" (optional),
        "sensor_data": {
            "soil_moisture": 65,
            "humidity": 55,
            "temperature": 25,
            "light_intensity": 600,
            "soil_ph": 6.5,
            "ec_value": 1.8
        } (optional)
    }
    
    Response:
    {
        "success": true,
        "response": "Plant care advice...",
        "model": "gpt-3.5-turbo",
        "tokens_used": 150,
        "message_count": 3,
        "timestamp": "2026-04-21T10:30:00"
    }
    """
    
    if not chatbot:
        return jsonify({'error': 'Chatbot not initialized'}), 503
    
    try:
        data = request.get_json()
        
        # Validate required fields
        user_id = data.get('user_id')
        user_message = data.get('message')
        
        if not user_id or not user_message:
            return jsonify({
                'error': 'Missing required fields: user_id, message'
            }), 400
        
        # Validate input
        try:
            user_message = validate_chatbot_input(user_message)
        except ValueError as e:
            return jsonify({'error': str(e)}), 400
        
        # Optional parameters
        plant_type = data.get('plant_type')
        health_status = data.get('health_status')
        climate_zone = data.get('climate_zone')
        sensor_data = data.get('sensor_data')
        
        # Get conversation history
        conversation_history = get_conversation(user_id)
        
        # Get messages without timestamps for API
        api_history = [
            {"role": msg.get("role"), "content": msg.get("content")}
            for msg in conversation_history
            if "role" in msg and "content" in msg
        ]
        
        # Get response from chatbot
        response = chatbot.get_response(
            user_message=user_message,
            conversation_history=api_history,
            plant_type=plant_type,
            health_status=health_status,
            sensor_data=sensor_data,
            climate_zone=climate_zone
        )
        
        if response['success']:
            # Save to conversation history
            save_message(user_id, "user", user_message)
            save_message(user_id, "assistant", response['message'])
            
            # Cleanup if needed
            cleanup_conversations()
            
            return jsonify({
                'success': True,
                'response': response['message'],
                'model': response['model'],
                'tokens_used': response['tokens_used'],
                'message_count': len(get_conversation(user_id)),
                'timestamp': response['timestamp']
            }), 200
        else:
            return jsonify({
                'success': False,
                'error': response['error'],
                'error_type': response.get('error_type'),
                'retry_after': response.get('retry_after')
            }), 503 if response.get('error_type') == 'rate_limit' else 500
    
    except Exception as e:
        logger.error(f"Error in chat endpoint: {str(e)}")
        return jsonify({'error': str(e)}), 500


# ============================================================================
# STREAMING ENDPOINT
# ============================================================================

@chatbot_bp.route('/chat-stream', methods=['POST'])
def chat_stream():
    """
    Stream chat response (Server-Sent Events)
    Useful for real-time UI updates
    """
    
    if not chatbot:
        return jsonify({'error': 'Chatbot not initialized'}), 503
    
    try:
        data = request.get_json()
        user_id = data.get('user_id')
        user_message = data.get('message')
        
        if not user_id or not user_message:
            return jsonify({'error': 'Missing required fields'}), 400
        
        # Get conversation history
        conversation_history = get_conversation(user_id)
        api_history = [
            {"role": msg.get("role"), "content": msg.get("content")}
            for msg in conversation_history
        ]
        
        # Save user message
        save_message(user_id, "user", user_message)
        
        def stream_generator():
            """Generator for streaming response"""
            try:
                full_response = ""
                for chunk in chatbot.stream_response(user_message, api_history):
                    full_response += chunk
                    yield f"data: {json.dumps({'chunk': chunk})}\n\n"
                
                # Save assistant message
                save_message(user_id, "assistant", full_response)
                
                # Send completion signal
                yield f"data: {json.dumps({'complete': True, 'total_length': len(full_response)})}\n\n"
            
            except Exception as e:
                logger.error(f"Stream error: {str(e)}")
                yield f"data: {json.dumps({'error': str(e)})}\n\n"
        
        return Response(
            stream_generator(),
            mimetype='text/event-stream',
            headers={
                'Cache-Control': 'no-cache',
                'Connection': 'keep-alive'
            }
        )
    
    except Exception as e:
        logger.error(f"Error in stream endpoint: {str(e)}")
        return jsonify({'error': str(e)}), 500


# ============================================================================
# PLANT-SPECIFIC ENDPOINTS
# ============================================================================

@chatbot_bp.route('/plant-advice/<plant_type>', methods=['GET'])
def get_plant_advice(plant_type):
    """
    Get comprehensive care advice for specific plant
    
    Query parameters:
    - climate_zone: Wet, Dry, or Intermediate (default: Wet)
    - question: Additional specific question (optional)
    """
    
    if not chatbot:
        return jsonify({'error': 'Chatbot not initialized'}), 503
    
    try:
        climate_zone = request.args.get('climate_zone', 'Wet')
        specific_question = request.args.get('question')
        
        response = chatbot.get_plant_care_advice(
            plant_type=plant_type,
            climate_zone=climate_zone,
            specific_question=specific_question
        )
        
        status_code = 200 if response['success'] else 500
        return jsonify(response), status_code
    
    except Exception as e:
        logger.error(f"Error in plant advice: {str(e)}")
        return jsonify({'error': str(e)}), 500


@chatbot_bp.route('/diagnose', methods=['POST'])
def diagnose_problem():
    """
    Diagnose plant health problems
    
    Request JSON:
    {
        "plant_type": "Tomato",
        "symptoms": "Yellow leaves, wilting",
        "sensor_data": {
            "soil_moisture": 30,
            "humidity": 45,
            "temperature": 32
        }
    }
    """
    
    if not chatbot:
        return jsonify({'error': 'Chatbot not initialized'}), 503
    
    try:
        data = request.get_json()
        plant_type = data.get('plant_type')
        symptoms = data.get('symptoms')
        sensor_data = data.get('sensor_data')
        
        if not plant_type or not symptoms:
            return jsonify({
                'error': 'Missing required fields: plant_type, symptoms'
            }), 400
        
        response = chatbot.diagnose_problem(
            plant_type=plant_type,
            symptoms=symptoms,
            sensor_data=sensor_data
        )
        
        status_code = 200 if response['success'] else 500
        return jsonify(response), status_code
    
    except Exception as e:
        logger.error(f"Error in diagnose: {str(e)}")
        return jsonify({'error': str(e)}), 500


@chatbot_bp.route('/pest-solution', methods=['POST'])
def get_pest_solution():
    """
    Get solution for pest infestation
    
    Request JSON:
    {
        "plant_type": "Tomato",
        "pest": "spider mites",
        "severity": "moderate"
    }
    """
    
    if not chatbot:
        return jsonify({'error': 'Chatbot not initialized'}), 503
    
    try:
        data = request.get_json()
        plant_type = data.get('plant_type')
        pest = data.get('pest')
        severity = data.get('severity', 'moderate')
        
        if not plant_type or not pest:
            return jsonify({
                'error': 'Missing required fields: plant_type, pest'
            }), 400
        
        response = chatbot.get_pest_solution(
            plant_type=plant_type,
            pest_name=pest,
            severity=severity
        )
        
        status_code = 200 if response['success'] else 500
        return jsonify(response), status_code
    
    except Exception as e:
        logger.error(f"Error in pest solution: {str(e)}")
        return jsonify({'error': str(e)}), 500


@chatbot_bp.route('/disease-treatment', methods=['POST'])
def get_disease_treatment():
    """
    Get treatment for plant disease
    
    Request JSON:
    {
        "plant_type": "Tomato",
        "disease": "early blight",
        "severity": "moderate"
    }
    """
    
    if not chatbot:
        return jsonify({'error': 'Chatbot not initialized'}), 503
    
    try:
        data = request.get_json()
        plant_type = data.get('plant_type')
        disease = data.get('disease')
        severity = data.get('severity', 'moderate')
        
        if not plant_type or not disease:
            return jsonify({
                'error': 'Missing required fields: plant_type, disease'
            }), 400
        
        response = chatbot.get_disease_treatment(
            plant_type=plant_type,
            disease_name=disease,
            severity=severity
        )
        
        status_code = 200 if response['success'] else 500
        return jsonify(response), status_code
    
    except Exception as e:
        logger.error(f"Error in disease treatment: {str(e)}")
        return jsonify({'error': str(e)}), 500


@chatbot_bp.route('/seasonal-advice', methods=['GET'])
def get_seasonal_advice():
    """
    Get seasonal gardening advice
    
    Query parameters:
    - climate_zone: Wet, Dry, Intermediate (required)
    - month: 1-12 (default: current month)
    """
    
    if not chatbot:
        return jsonify({'error': 'Chatbot not initialized'}), 503
    
    try:
        climate_zone = request.args.get('climate_zone', 'Wet')
        month = int(request.args.get('month', datetime.now().month))
        
        if not 1 <= month <= 12:
            return jsonify({'error': 'Month must be between 1 and 12'}), 400
        
        response = chatbot.get_seasonal_advice(
            climate_zone=climate_zone,
            month=month
        )
        
        status_code = 200 if response['success'] else 500
        return jsonify(response), status_code
    
    except ValueError:
        return jsonify({'error': 'Invalid month format'}), 400
    except Exception as e:
        logger.error(f"Error in seasonal advice: {str(e)}")
        return jsonify({'error': str(e)}), 500


# ============================================================================
# CONVERSATION MANAGEMENT
# ============================================================================

@chatbot_bp.route('/conversation/<user_id>', methods=['GET'])
def get_conversation_history(user_id):
    """Get conversation history for user"""
    
    if user_id not in conversations:
        return jsonify({'messages': []}), 200
    
    return jsonify({
        'user_id': user_id,
        'message_count': len(conversations[user_id]),
        'messages': conversations[user_id]
    }), 200


@chatbot_bp.route('/conversation/<user_id>', methods=['DELETE'])
def clear_conversation(user_id):
    """Clear conversation history"""
    
    if user_id in conversations:
        del conversations[user_id]
        logger.info(f"Cleared conversation for user {user_id}")
    
    return jsonify({'success': True}), 200


@chatbot_bp.route('/conversation/<user_id>/export', methods=['GET'])
def export_conversation(user_id):
    """Export conversation as JSON"""
    
    if user_id not in conversations:
        return jsonify({'error': 'No conversation found'}), 404
    
    filename = f"{user_id}_conversation_{datetime.now().strftime('%Y%m%d_%H%M%S')}.json"
    
    return jsonify({
        'success': True,
        'user_id': user_id,
        'message_count': len(conversations[user_id]),
        'messages': conversations[user_id],
        'timestamp': datetime.now().isoformat()
    }), 200


# ============================================================================
# STATISTICS & MONITORING
# ============================================================================

@chatbot_bp.route('/stats', methods=['GET'])
def get_stats():
    """Get chatbot statistics"""
    
    total_conversations = len(conversations)
    total_messages = sum(len(msgs) for msgs in conversations.values())
    avg_conversation_length = (
        total_messages // total_conversations if total_conversations > 0 else 0
    )
    
    return jsonify({
        'total_conversations': total_conversations,
        'total_messages': total_messages,
        'avg_conversation_length': avg_conversation_length,
        'max_conversations': max_conversations,
        'chatbot_status': 'operational' if chatbot else 'error'
    }), 200


@chatbot_bp.route('/health', methods=['GET'])
def chatbot_health():
    """Health check for chatbot"""
    
    return jsonify({
        'status': 'healthy' if chatbot else 'error',
        'timestamp': datetime.now().isoformat(),
        'model': chatbot.model if chatbot else None
    }), 200 if chatbot else 503


# ============================================================================
# ERROR HANDLERS
# ============================================================================

@chatbot_bp.errorhandler(404)
def not_found(error):
    return jsonify({'error': 'Endpoint not found'}), 404


@chatbot_bp.errorhandler(500)
def server_error(error):
    return jsonify({'error': 'Internal server error'}), 500


"""
INTEGRATION EXAMPLE

In your main app.py:

    from routes.chatbot import chatbot_bp
    
    # Register chatbot blueprint
    app.register_blueprint(chatbot_bp)

The following endpoints will be available:

    POST   /api/v1/chatbot/chat                          - Main chat
    POST   /api/v1/chatbot/chat-stream                   - Stream response
    GET    /api/v1/chatbot/plant-advice/<plant_type>    - Plant care
    POST   /api/v1/chatbot/diagnose                      - Diagnosis
    POST   /api/v1/chatbot/pest-solution                 - Pest help
    POST   /api/v1/chatbot/disease-treatment             - Disease help
    GET    /api/v1/chatbot/seasonal-advice               - Seasonal tips
    GET    /api/v1/chatbot/conversation/<user_id>        - Get history
    DELETE /api/v1/chatbot/conversation/<user_id>        - Clear history
    GET    /api/v1/chatbot/stats                         - Statistics
    GET    /api/v1/chatbot/health                        - Health check
"""
