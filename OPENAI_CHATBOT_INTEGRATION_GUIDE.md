# BloomBoost AI Chatbot Integration Guide
## Adding OpenAI ChatGPT to Your Plant Monitoring App

---

## 🔗 OpenAI API Official Resources

### Main Links
- **OpenAI Official Website**: https://openai.com/
- **OpenAI API Documentation**: https://platform.openai.com/docs/api-reference
- **OpenAI API Getting Started**: https://platform.openai.com/docs/guides/gpt
- **OpenAI Chat Completions**: https://platform.openai.com/docs/guides/gpt/chat-completions-api
- **OpenAI Python Library**: https://github.com/openai/openai-python
- **OpenAI API Pricing**: https://openai.com/pricing

### API Keys & Account
- **Get API Key**: https://platform.openai.com/account/api-keys
- **Create New Organization**: https://platform.openai.com/account/org-settings/organization/billing/overview
- **Billing Settings**: https://platform.openai.com/account/billing/overview

---

## 📋 Table of Contents

1. [Setup & Prerequisites](#setup--prerequisites)
2. [API Integration Methods](#api-integration-methods)
3. [Implementation Guide](#implementation-guide)
4. [Code Examples](#code-examples)
5. [Frontend Integration](#frontend-integration)
6. [Cost Analysis](#cost-analysis)
7. [Best Practices](#best-practices)

---

## Setup & Prerequisites

### Step 1: Create OpenAI Account

1. Go to https://platform.openai.com/signup
2. Sign up with email or Google/Microsoft account
3. Complete email verification
4. Add payment method
5. Accept terms of service

### Step 2: Get API Key

1. Visit https://platform.openai.com/account/api-keys
2. Click "Create new secret key"
3. Copy and save securely (shown only once!)
4. Store in `.env` file (NEVER commit to git)

### Step 3: Set Up Billing

1. Go to https://platform.openai.com/account/billing/overview
2. Add payment method (credit/debit card)
3. Set usage limits (recommended for safety)
4. Monitor usage at https://platform.openai.com/account/billing/usage

### Step 4: Install Python Library

```bash
pip install openai
pip install python-dotenv
```

---

## API Integration Methods

### Method 1: Simple Chat Completion (Recommended for Beginners)

```python
import openai

openai.api_key = "your-api-key-here"

response = openai.ChatCompletion.create(
    model="gpt-3.5-turbo",  # or "gpt-4"
    messages=[
        {"role": "system", "content": "You are a helpful plant care expert."},
        {"role": "user", "content": "How do I care for tomatoes?"}
    ],
    max_tokens=500,
    temperature=0.7
)

print(response['choices'][0]['message']['content'])
```

### Method 2: Streaming Responses (Real-time Output)

```python
import openai

openai.api_key = "your-api-key-here"

response = openai.ChatCompletion.create(
    model="gpt-3.5-turbo",
    messages=[
        {"role": "system", "content": "You are a helpful plant care expert."},
        {"role": "user", "content": "What are the signs of plant disease?"}
    ],
    stream=True
)

for chunk in response:
    if 'content' in chunk['choices'][0]['delta']:
        print(chunk['choices'][0]['delta']['content'], end='')
```

### Method 3: Conversation History (Memory)

```python
class ChatbotConversation:
    def __init__(self):
        self.conversation_history = []
        openai.api_key = "your-api-key-here"
    
    def add_message(self, role, content):
        self.conversation_history.append({
            "role": role,
            "content": content
        })
    
    def get_response(self, user_message):
        self.add_message("user", user_message)
        
        response = openai.ChatCompletion.create(
            model="gpt-3.5-turbo",
            messages=[
                {"role": "system", "content": "You are a helpful plant care expert for Sri Lankan gardens."}
            ] + self.conversation_history,
            max_tokens=500,
            temperature=0.7
        )
        
        assistant_message = response['choices'][0]['message']['content']
        self.add_message("assistant", assistant_message)
        
        return assistant_message
```

---

## Implementation Guide

### Step 1: Update requirements.txt

```
# Add to your existing requirements.txt
openai>=0.27.0
python-dotenv>=0.19.0
```

Install:
```bash
pip install -r requirements.txt
```

### Step 2: Configure Environment Variables

Create/Update `.env` file:
```env
OPENAI_API_KEY=sk-xxx...xxx
OPENAI_MODEL=gpt-3.5-turbo  # or gpt-4
OPENAI_MAX_TOKENS=500
OPENAI_TEMPERATURE=0.7
CHATBOT_MAX_HISTORY=20      # Keep last 20 messages
```

### Step 3: Create Chatbot Module

Create `chatbot_module.py`:

```python
import openai
from dotenv import load_dotenv
import os
from datetime import datetime
import logging

load_dotenv()

logger = logging.getLogger(__name__)

class BloomBoostChatbot:
    """
    AI Chatbot for BloomBoost plant monitoring system
    Provides expert plant care advice using OpenAI GPT
    """
    
    def __init__(self):
        openai.api_key = os.getenv('OPENAI_API_KEY')
        self.model = os.getenv('OPENAI_MODEL', 'gpt-3.5-turbo')
        self.max_tokens = int(os.getenv('OPENAI_MAX_TOKENS', '500'))
        self.temperature = float(os.getenv('OPENAI_TEMPERATURE', '0.7'))
        self.max_history = int(os.getenv('CHATBOT_MAX_HISTORY', '20'))
        
        # System prompt - customize for your domain
        self.system_prompt = """You are an expert plant care advisor for BloomBoost, 
        an IoT-based plant monitoring system in Sri Lanka. You have knowledge about:
        
        1. Sri Lankan climate zones (Wet, Dry, Intermediate)
        2. Common garden plants (Tomato, Chili, Basil, Mango, Coconut, etc.)
        3. Plant health diagnosis from sensor readings
        4. Sustainable urban agriculture
        5. Pest and disease management
        6. Optimal care practices for tropical gardens
        
        Provide practical, actionable advice. Be friendly and encouraging.
        Always ask clarifying questions if needed. Reference plant health data when available."""
    
    def create_user_context(self, plant_type=None, health_status=None, 
                           sensor_data=None, climate_zone=None):
        """Create contextual prompt based on user's plants and sensor data"""
        
        context = ""
        
        if plant_type and health_status:
            context += f"User has a {plant_type} plant with {health_status} health status. "
        
        if sensor_data:
            context += f"Current conditions: "
            if 'soil_moisture' in sensor_data:
                context += f"Soil moisture {sensor_data['soil_moisture']}%, "
            if 'humidity' in sensor_data:
                context += f"Humidity {sensor_data['humidity']}%, "
            if 'temperature' in sensor_data:
                context += f"Temperature {sensor_data['temperature']}°C. "
        
        if climate_zone:
            context += f"Growing in {climate_zone} zone. "
        
        return context
    
    def get_response(self, user_message, conversation_history=None, 
                    plant_type=None, health_status=None, sensor_data=None):
        """
        Get chatbot response to user message
        
        Args:
            user_message (str): User's message/question
            conversation_history (list): Previous messages in conversation
            plant_type (str): Type of plant user is asking about
            health_status (str): Current plant health status
            sensor_data (dict): Current sensor readings
        
        Returns:
            dict: Response with content, tokens used, etc.
        """
        
        try:
            # Initialize conversation if not provided
            if conversation_history is None:
                conversation_history = []
            
            # Add context from plant/sensor data
            context = self.create_user_context(
                plant_type=plant_type,
                health_status=health_status,
                sensor_data=sensor_data
            )
            
            # Prepare messages
            messages = [
                {"role": "system", "content": self.system_prompt}
            ]
            
            # Add context as assistant message if available
            if context.strip():
                messages.append({
                    "role": "system",
                    "content": f"Context: {context}"
                })
            
            # Add conversation history (limit to prevent token overflow)
            if conversation_history:
                # Keep only recent messages to stay within token limit
                messages.extend(conversation_history[-self.max_history:])
            
            # Add user message
            messages.append({"role": "user", "content": user_message})
            
            # Call OpenAI API
            response = openai.ChatCompletion.create(
                model=self.model,
                messages=messages,
                max_tokens=self.max_tokens,
                temperature=self.temperature,
                top_p=0.9,
                frequency_penalty=0.5,
                presence_penalty=0.5
            )
            
            # Extract response
            assistant_message = response['choices'][0]['message']['content']
            
            # Log API usage
            usage = response['usage']
            logger.info(f"API Usage - Prompt: {usage['prompt_tokens']}, "
                       f"Completion: {usage['completion_tokens']}, "
                       f"Total: {usage['total_tokens']}")
            
            return {
                'success': True,
                'message': assistant_message,
                'model': self.model,
                'tokens_used': usage['total_tokens'],
                'prompt_tokens': usage['prompt_tokens'],
                'completion_tokens': usage['completion_tokens'],
                'timestamp': datetime.now().isoformat()
            }
        
        except openai.error.RateLimitError:
            logger.error("Rate limit exceeded")
            return {
                'success': False,
                'error': 'Too many requests. Please try again later.',
                'error_type': 'rate_limit'
            }
        
        except openai.error.APIError as e:
            logger.error(f"OpenAI API error: {str(e)}")
            return {
                'success': False,
                'error': 'Unable to process request. Please try again.',
                'error_type': 'api_error'
            }
        
        except Exception as e:
            logger.error(f"Unexpected error: {str(e)}")
            return {
                'success': False,
                'error': 'An unexpected error occurred.',
                'error_type': 'unknown_error'
            }
    
    def stream_response(self, user_message, conversation_history=None):
        """
        Stream response for real-time output
        Useful for web UI where you want to show text appearing gradually
        """
        
        try:
            if conversation_history is None:
                conversation_history = []
            
            messages = [
                {"role": "system", "content": self.system_prompt}
            ] + conversation_history[-self.max_history:] + [
                {"role": "user", "content": user_message}
            ]
            
            response = openai.ChatCompletion.create(
                model=self.model,
                messages=messages,
                max_tokens=self.max_tokens,
                temperature=self.temperature,
                stream=True
            )
            
            full_response = ""
            for chunk in response:
                if 'content' in chunk['choices'][0]['delta']:
                    content = chunk['choices'][0]['delta']['content']
                    full_response += content
                    yield content
            
            logger.info(f"Streamed response completed. Length: {len(full_response)}")
        
        except Exception as e:
            logger.error(f"Stream error: {str(e)}")
            yield f"Error: {str(e)}"
    
    def get_plant_care_advice(self, plant_type, climate_zone, specific_question=None):
        """Get specific plant care advice"""
        
        prompt = f"""Provide comprehensive care advice for {plant_type} in {climate_zone} zone.
        Include:
        1. Optimal watering schedule
        2. Light requirements
        3. Temperature and humidity preferences
        4. Common pests and diseases
        5. Fertilization recommendations
        
        {f'Also answer: {specific_question}' if specific_question else ''}"""
        
        return self.get_response(prompt)
    
    def diagnose_problem(self, plant_type, symptoms, sensor_data):
        """Diagnose plant health problems"""
        
        sensor_info = ""
        if sensor_data:
            sensor_info = f"Sensor readings: {sensor_data}"
        
        prompt = f"""My {plant_type} plant is showing these symptoms: {symptoms}
        {sensor_info}
        
        Please help diagnose the problem and suggest solutions."""
        
        return self.get_response(prompt)
    
    def save_conversation(self, user_id, conversation, filename=None):
        """Save conversation to database/file"""
        
        if filename is None:
            filename = f"conversations/{user_id}_{datetime.now().strftime('%Y%m%d_%H%M%S')}.json"
        
        import json
        os.makedirs(os.path.dirname(filename), exist_ok=True)
        
        with open(filename, 'w') as f:
            json.dump({
                'user_id': user_id,
                'timestamp': datetime.now().isoformat(),
                'messages': conversation
            }, f, indent=2)
        
        return filename
```

---

## Code Examples

### Example 1: Flask API Endpoint

```python
# Add to your plant_health_api.py or create new routes/chatbot.py

from flask import Blueprint, request, jsonify, Response
from chatbot_module import BloomBoostChatbot
import logging

logger = logging.getLogger(__name__)
chatbot_bp = Blueprint('chatbot', __name__, url_prefix='/api/v1/chatbot')

# Initialize chatbot
chatbot = BloomBoostChatbot()

# Store conversations in memory (use database in production)
conversations = {}  # {user_id: [messages]}

@chatbot_bp.route('/chat', methods=['POST'])
def chat():
    """
    Chat endpoint
    
    Request:
    {
        "user_id": "user_123",
        "message": "How do I care for my tomato plant?",
        "plant_type": "Tomato",
        "health_status": "Stressed",
        "climate_zone": "Wet",
        "sensor_data": {
            "soil_moisture": 45,
            "humidity": 60,
            "temperature": 28
        }
    }
    """
    
    try:
        data = request.get_json()
        user_id = data.get('user_id')
        user_message = data.get('message')
        plant_type = data.get('plant_type')
        health_status = data.get('health_status')
        climate_zone = data.get('climate_zone')
        sensor_data = data.get('sensor_data')
        
        # Validate input
        if not user_id or not user_message:
            return jsonify({'error': 'Missing user_id or message'}), 400
        
        # Get or create conversation history
        if user_id not in conversations:
            conversations[user_id] = []
        
        conversation_history = conversations[user_id]
        
        # Get response from chatbot
        response = chatbot.get_response(
            user_message=user_message,
            conversation_history=conversation_history,
            plant_type=plant_type,
            health_status=health_status,
            sensor_data=sensor_data
        )
        
        if response['success']:
            # Add to conversation history
            conversation_history.append({
                "role": "user",
                "content": user_message
            })
            conversation_history.append({
                "role": "assistant",
                "content": response['message']
            })
            
            # Keep history manageable
            if len(conversation_history) > 40:
                conversations[user_id] = conversation_history[-40:]
            
            return jsonify({
                'success': True,
                'response': response['message'],
                'tokens_used': response['tokens_used'],
                'model': response['model']
            }), 200
        else:
            return jsonify({
                'success': False,
                'error': response['error'],
                'error_type': response.get('error_type')
            }), 500
    
    except Exception as e:
        logger.error(f"Error in chat endpoint: {str(e)}")
        return jsonify({'error': str(e)}), 500


@chatbot_bp.route('/chat-stream', methods=['POST'])
def chat_stream():
    """Stream chat response"""
    
    data = request.get_json()
    user_id = data.get('user_id')
    user_message = data.get('message')
    
    if not user_id or not user_message:
        return jsonify({'error': 'Missing user_id or message'}), 400
    
    # Get conversation history
    conversation_history = conversations.get(user_id, [])
    
    def stream_generator():
        """Generator function for streaming"""
        for chunk in chatbot.stream_response(user_message, conversation_history):
            yield f"data: {chunk}\n\n"
    
    return Response(
        stream_generator(),
        mimetype='text/event-stream'
    )


@chatbot_bp.route('/plant-advice/<plant_type>', methods=['GET'])
def get_plant_advice(plant_type):
    """Get advice for specific plant"""
    
    climate_zone = request.args.get('climate_zone', 'Wet')
    specific_question = request.args.get('question')
    
    response = chatbot.get_plant_care_advice(
        plant_type=plant_type,
        climate_zone=climate_zone,
        specific_question=specific_question
    )
    
    return jsonify(response), 200 if response['success'] else 500


@chatbot_bp.route('/diagnose', methods=['POST'])
def diagnose():
    """Diagnose plant problems"""
    
    data = request.get_json()
    plant_type = data.get('plant_type')
    symptoms = data.get('symptoms')
    sensor_data = data.get('sensor_data')
    
    response = chatbot.diagnose_problem(
        plant_type=plant_type,
        symptoms=symptoms,
        sensor_data=sensor_data
    )
    
    return jsonify(response), 200 if response['success'] else 500


@chatbot_bp.route('/clear-history/<user_id>', methods=['DELETE'])
def clear_history(user_id):
    """Clear conversation history"""
    
    if user_id in conversations:
        del conversations[user_id]
    
    return jsonify({'success': True}), 200


# Register blueprint in main app
# In your main app.py:
# from routes.chatbot import chatbot_bp
# app.register_blueprint(chatbot_bp)
```

---

## Frontend Integration

### React/React Native Implementation

```javascript
// chatbot.js
import React, { useState, useRef, useEffect } from 'react';
import './chatbot.css';

const ChatbotWidget = ({ plantType, healthStatus, sensorData }) => {
  const [messages, setMessages] = useState([
    {
      id: 1,
      role: 'assistant',
      content: 'Hi! I\'m your BloomBoost plant care assistant. How can I help you today?',
      timestamp: new Date()
    }
  ]);
  const [input, setInput] = useState('');
  const [loading, setLoading] = useState(false);
  const messagesEndRef = useRef(null);

  const scrollToBottom = () => {
    messagesEndRef.current?.scrollIntoView({ behavior: 'smooth' });
  };

  useEffect(() => {
    scrollToBottom();
  }, [messages]);

  const sendMessage = async (e) => {
    e.preventDefault();
    
    if (!input.trim()) return;

    // Add user message
    const userMessage = {
      id: messages.length + 1,
      role: 'user',
      content: input,
      timestamp: new Date()
    };
    setMessages([...messages, userMessage]);
    setInput('');
    setLoading(true);

    try {
      const response = await fetch('http://localhost:5000/api/v1/chatbot/chat', {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          user_id: localStorage.getItem('user_id') || 'guest',
          message: input,
          plant_type: plantType,
          health_status: healthStatus,
          sensor_data: sensorData
        })
      });

      const data = await response.json();

      if (data.success) {
        const assistantMessage = {
          id: messages.length + 2,
          role: 'assistant',
          content: data.response,
          tokens: data.tokens_used,
          timestamp: new Date()
        };
        setMessages(prev => [...prev, assistantMessage]);
      } else {
        const errorMessage = {
          id: messages.length + 2,
          role: 'assistant',
          content: `Error: ${data.error}`,
          timestamp: new Date()
        };
        setMessages(prev => [...prev, errorMessage]);
      }
    } catch (error) {
      console.error('Error:', error);
      const errorMessage = {
        id: messages.length + 2,
        role: 'assistant',
        content: 'Sorry, I encountered an error. Please try again.',
        timestamp: new Date()
      };
      setMessages(prev => [...prev, errorMessage]);
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="chatbot-container">
      <div className="chat-header">
        <h3>🌱 BloomBoost Assistant</h3>
        <p>Ask me about plant care</p>
      </div>
      
      <div className="chat-messages">
        {messages.map((msg) => (
          <div key={msg.id} className={`message ${msg.role}`}>
            <div className={`message-content ${msg.role}`}>
              {msg.content}
              {msg.tokens && (
                <span className="token-count">({msg.tokens} tokens)</span>
              )}
            </div>
            <span className="timestamp">
              {msg.timestamp.toLocaleTimeString([], {
                hour: '2-digit',
                minute: '2-digit'
              })}
            </span>
          </div>
        ))}
        {loading && (
          <div className="message assistant">
            <div className="message-content assistant typing">
              <span></span><span></span><span></span>
            </div>
          </div>
        )}
        <div ref={messagesEndRef} />
      </div>

      <form onSubmit={sendMessage} className="chat-input-form">
        <input
          type="text"
          value={input}
          onChange={(e) => setInput(e.target.value)}
          placeholder="Ask about your plants..."
          disabled={loading}
          className="chat-input"
        />
        <button type="submit" disabled={loading} className="send-btn">
          {loading ? '...' : 'Send'}
        </button>
      </form>

      <div className="chat-footer">
        <small>Powered by OpenAI GPT</small>
      </div>
    </div>
  );
};

export default ChatbotWidget;
```

### CSS Styling

```css
/* chatbot.css */

.chatbot-container {
  display: flex;
  flex-direction: column;
  height: 500px;
  background: white;
  border-radius: 12px;
  box-shadow: 0 2px 8px rgba(0, 0, 0, 0.1);
  overflow: hidden;
}

.chat-header {
  background: linear-gradient(135deg, #2ecc71 0%, #27ae60 100%);
  color: white;
  padding: 16px;
  text-align: center;
}

.chat-header h3 {
  margin: 0;
  font-size: 18px;
  font-weight: 600;
}

.chat-header p {
  margin: 4px 0 0 0;
  font-size: 12px;
  opacity: 0.9;
}

.chat-messages {
  flex: 1;
  overflow-y: auto;
  padding: 16px;
  background: #f8f9fa;
}

.message {
  display: flex;
  flex-direction: column;
  margin-bottom: 12px;
}

.message.user {
  align-items: flex-end;
}

.message.assistant {
  align-items: flex-start;
}

.message-content {
  max-width: 80%;
  padding: 12px 16px;
  border-radius: 8px;
  word-wrap: break-word;
}

.message-content.user {
  background: #2ecc71;
  color: white;
  border-bottom-right-radius: 2px;
}

.message-content.assistant {
  background: white;
  color: #333;
  border: 1px solid #ddd;
  border-bottom-left-radius: 2px;
}

.timestamp {
  font-size: 11px;
  color: #999;
  margin-top: 4px;
}

.token-count {
  font-size: 10px;
  opacity: 0.7;
  margin-left: 8px;
}

.chat-input-form {
  display: flex;
  gap: 8px;
  padding: 12px;
  background: white;
  border-top: 1px solid #eee;
}

.chat-input {
  flex: 1;
  padding: 10px 12px;
  border: 1px solid #ddd;
  border-radius: 6px;
  font-size: 14px;
  font-family: inherit;
}

.chat-input:focus {
  outline: none;
  border-color: #2ecc71;
  box-shadow: 0 0 0 3px rgba(46, 204, 113, 0.1);
}

.send-btn {
  padding: 10px 16px;
  background: #2ecc71;
  color: white;
  border: none;
  border-radius: 6px;
  cursor: pointer;
  font-weight: 600;
  transition: background 0.2s;
}

.send-btn:hover:not(:disabled) {
  background: #27ae60;
}

.send-btn:disabled {
  opacity: 0.5;
  cursor: not-allowed;
}

.chat-footer {
  padding: 8px;
  background: #f8f9fa;
  text-align: center;
  color: #999;
}

/* Typing animation */
.typing span {
  animation: typing 1.4s infinite;
}

.typing span:nth-child(2) {
  animation-delay: 0.2s;
}

.typing span:nth-child(3) {
  animation-delay: 0.4s;
}

@keyframes typing {
  0%, 60%, 100% {
    opacity: 0.5;
  }
  30% {
    opacity: 1;
  }
}
```

---

## Cost Analysis

### OpenAI Pricing (Current - April 2024)

| Model | Input | Output |
|-------|-------|--------|
| **GPT-3.5-turbo** | $0.0005/1K tokens | $0.0015/1K tokens |
| **GPT-4** | $0.03/1K tokens | $0.06/1K tokens |
| **GPT-4 Turbo** | $0.01/1K tokens | $0.03/1K tokens |

### Cost Examples

**Scenario 1: 100 Users, 5 Daily Queries per User (GPT-3.5-turbo)**
- Daily: 500 queries
- Avg tokens per query: 200 input + 150 output = 350 total
- Daily tokens: 175,000
- Daily cost: 175,000 × $0.0000006 ≈ **$0.105**
- Monthly cost: **~$3.15**

**Scenario 2: 1,000 Users, 10 Daily Queries per User (GPT-4)**
- Daily: 10,000 queries
- Avg tokens: 300 input + 200 output = 500 total
- Daily tokens: 5,000,000
- Daily cost: 5M × $0.000045 ≈ **$225**
- Monthly cost: **~$6,750**

### Cost Optimization Tips

1. **Use GPT-3.5-turbo** (10x cheaper than GPT-4)
2. **Implement caching** for common questions
3. **Set max_tokens** limits (default: 500)
4. **Monitor usage** at https://platform.openai.com/account/billing/usage
5. **Set spending limits** for safety
6. **Batch non-urgent requests** if possible

---

## Best Practices

### 1. API Key Security
```python
# ✅ GOOD
import os
from dotenv import load_dotenv

load_dotenv()
api_key = os.getenv('OPENAI_API_KEY')

# ❌ BAD
api_key = "sk-xxx...xxx"  # Don't hardcode!
```

### 2. Error Handling
```python
import openai

try:
    response = openai.ChatCompletion.create(...)
except openai.error.RateLimitError:
    # Wait and retry
    print("Rate limited, retrying in 60 seconds...")
except openai.error.APIError as e:
    # API error
    print(f"API error: {e}")
except Exception as e:
    # Unexpected error
    print(f"Error: {e}")
```

### 3. Token Management
```python
# Monitor token usage
def estimate_tokens(text):
    """Rough estimate: 1 token ≈ 4 characters"""
    return len(text) // 4

# Set limits
max_tokens = 500
if estimate_tokens(conversation) > 2000:
    # Clear old messages
    conversation = conversation[-10:]
```

### 4. Rate Limiting
```python
from functools import wraps
import time

def rate_limit(max_calls_per_minute=60):
    def decorator(func):
        last_called = [0.0]
        min_interval = 60.0 / max_calls_per_minute
        
        @wraps(func)
        def wrapper(*args, **kwargs):
            elapsed = time.time() - last_called[0]
            left_to_wait = min_interval - elapsed
            
            if left_to_wait > 0:
                time.sleep(left_to_wait)
            
            ret = func(*args, **kwargs)
            last_called[0] = time.time()
            return ret
        
        return wrapper
    return decorator

@rate_limit(max_calls_per_minute=60)
def call_openai_api(*args, **kwargs):
    return openai.ChatCompletion.create(*args, **kwargs)
```

### 5. Conversation History Management
```python
def clean_conversation_history(messages, max_messages=20):
    """Keep only recent messages to manage tokens"""
    if len(messages) > max_messages:
        # Keep system message + recent messages
        return messages[:1] + messages[-(max_messages-1):]
    return messages
```

### 6. Input Validation
```python
def validate_chatbot_input(message, max_length=500):
    """Validate user input before sending to API"""
    if not message or not message.strip():
        raise ValueError("Message cannot be empty")
    
    if len(message) > max_length:
        raise ValueError(f"Message exceeds {max_length} characters")
    
    # Check for harmful content (optional)
    harmful_words = ['password', 'private', 'secret']
    if any(word in message.lower() for word in harmful_words):
        raise ValueError("Message contains sensitive information")
    
    return message.strip()
```

---

## Integration Checklist

- [ ] Create OpenAI account
- [ ] Get API key
- [ ] Add payment method
- [ ] Set spending limits
- [ ] Install required packages: `pip install openai python-dotenv`
- [ ] Create `.env` file with API key
- [ ] Create `chatbot_module.py`
- [ ] Create Flask endpoints in `routes/chatbot.py`
- [ ] Register blueprint in `app.py`
- [ ] Create React/mobile component
- [ ] Test in development
- [ ] Add error handling
- [ ] Implement token monitoring
- [ ] Add rate limiting
- [ ] Deploy to production
- [ ] Monitor usage and costs

---

## Testing the API

### Using cURL

```bash
# Basic chat
curl -X POST http://localhost:5000/api/v1/chatbot/chat \
  -H "Content-Type: application/json" \
  -d '{
    "user_id": "user_123",
    "message": "How do I care for tomatoes?",
    "plant_type": "Tomato",
    "climate_zone": "Wet"
  }'

# Get plant advice
curl "http://localhost:5000/api/v1/chatbot/plant-advice/Tomato?climate_zone=Wet"

# Diagnose problem
curl -X POST http://localhost:5000/api/v1/chatbot/diagnose \
  -H "Content-Type: application/json" \
  -d '{
    "plant_type": "Tomato",
    "symptoms": "Yellow leaves, wilting",
    "sensor_data": {"soil_moisture": 30, "humidity": 45}
  }'
```

### Using Python Requests

```python
import requests

# Chat endpoint
response = requests.post('http://localhost:5000/api/v1/chatbot/chat', json={
    'user_id': 'user_123',
    'message': 'My plant is wilting. What should I do?',
    'plant_type': 'Tomato',
    'health_status': 'Stressed'
})

print(response.json())
```

---

## Troubleshooting

### Error: Invalid API Key
**Solution**: Check `.env` file, regenerate key from https://platform.openai.com/account/api-keys

### Error: Rate Limit Exceeded
**Solution**: 
- Implement exponential backoff retry
- Upgrade to paid plan for higher limits
- Batch requests

### Error: Model Not Found
**Solution**: Use correct model name - `gpt-3.5-turbo` or `gpt-4`

### High Token Usage
**Solution**:
- Reduce conversation history
- Set lower max_tokens
- Use GPT-3.5-turbo instead of GPT-4
- Implement response caching

---

## Resources & Links

### Official Documentation
- OpenAI API Docs: https://platform.openai.com/docs/api-reference
- Python Library: https://github.com/openai/openai-python
- Guides & Examples: https://platform.openai.com/docs/guides

### Community & Support
- OpenAI Community Forum: https://community.openai.com/
- GitHub Issues: https://github.com/openai/openai-python/issues
- OpenAI Help Center: https://help.openai.com/

### Tutorials & Examples
- OpenAI Cookbook: https://github.com/openai/openai-cookbook
- Tutorial Videos: https://platform.openai.com/docs/guides/gpt
- Blog Posts: https://openai.com/blog/

---

## Next Steps

1. **Create OpenAI Account**: https://platform.openai.com/signup
2. **Get API Key**: https://platform.openai.com/account/api-keys
3. **Install Packages**: `pip install openai`
4. **Copy chatbot_module.py** code above
5. **Create Flask endpoint** in your app
6. **Test with cURL or Python**
7. **Build frontend** with React/Mobile
8. **Monitor usage** at https://platform.openai.com/account/billing/usage
9. **Optimize costs** based on usage
10. **Deploy to production**

---

**You're ready to add AI chatbot to your BloomBoost app!** 🚀

For any issues, check the official OpenAI documentation at https://platform.openai.com/docs/api-reference
