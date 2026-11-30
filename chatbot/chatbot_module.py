"""
BloomBoost AI Chatbot Implementation
OpenAI GPT-powered plant care assistant
For IoT-based home garden monitoring in Sri Lanka

Author: IT Researcher
Date: 2026
"""

import openai
from dotenv import load_dotenv
import os
import json
from datetime import datetime
import logging
from typing import List, Dict, Optional
import time

# Load environment variables
load_dotenv()

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s',
    handlers=[
        logging.FileHandler('logs/chatbot.log'),
        logging.StreamHandler()
    ]
)
logger = logging.getLogger(__name__)

# ============================================================================
# MAIN CHATBOT CLASS
# ============================================================================

class BloomBoostChatbot:
    """
    AI-powered plant care chatbot using OpenAI GPT
    Provides expert advice for BloomBoost users
    """
    
    def __init__(self):
        """Initialize chatbot with OpenAI API configuration"""
        
        # Set API key
        api_key = os.getenv('OPENAI_API_KEY')
        if not api_key:
            raise ValueError("OPENAI_API_KEY not found in environment variables")
        
        openai.api_key = api_key
        
        # Configuration
        self.model = os.getenv('OPENAI_MODEL', 'gpt-3.5-turbo')
        self.max_tokens = int(os.getenv('OPENAI_MAX_TOKENS', '500'))
        self.temperature = float(os.getenv('OPENAI_TEMPERATURE', '0.7'))
        self.max_history = int(os.getenv('CHATBOT_MAX_HISTORY', '20'))
        
        logger.info(f"Chatbot initialized with model: {self.model}")
        
        # System prompt
        self.system_prompt = self._create_system_prompt()
    
    def _create_system_prompt(self) -> str:
        """Create detailed system prompt for the chatbot"""
        
        return """You are BloomBoost, an expert AI plant care advisor for home gardens in Sri Lanka.

YOU ARE:
✓ Knowledgeable about Sri Lankan climate zones (Wet, Dry, Intermediate)
✓ Expert on common garden plants (Tomato, Chili, Basil, Mango, Coconut, Spinach, Brinjal, Lettuce)
✓ Skilled in plant health diagnosis from sensor readings
✓ Specialist in sustainable urban agriculture
✓ Expert in pest and disease management
✓ Knowledgeable about optimal care practices for tropical gardens
✓ Trained in IoT plant monitoring systems

YOUR APPROACH:
1. Provide practical, actionable advice
2. Be friendly, encouraging, and approachable
3. Ask clarifying questions when needed
4. Reference sensor data when available
5. Explain WHY you recommend something
6. Suggest both immediate and long-term solutions
7. Promote sustainable and organic methods
8. Adapt advice to Sri Lankan climate and conditions

COMMUNICATION STYLE:
- Keep responses concise (under 500 tokens)
- Use bullet points for multiple recommendations
- Include specific measurements and timeframes
- Be encouraging about successes
- Offer solutions even for severe problems
- Provide step-by-step instructions for treatments

KNOWLEDGE BASE:
- Plant-specific care (watering, light, nutrients, temperature, humidity)
- Common pests in Sri Lanka (mites, thrips, whiteflies, caterpillars, etc.)
- Common diseases (fungal, bacterial, viral, root rot)
- Soil management and composting
- Water conservation techniques
- Organic pest and disease control
- Seasonal planting guides for Sri Lanka
- IoT sensor interpretation

RESPONSES SHOULD INCLUDE:
When diagnosing problems:
1. Likely cause(s)
2. Immediate action needed
3. Prevention for future
4. When to seek expert help

When advising on care:
1. Current best practices
2. Specific measurements/schedules
3. Warning signs to watch
4. Resources for learning more"""
    
    def get_response(self, 
                    user_message: str,
                    conversation_history: Optional[List[Dict]] = None,
                    plant_type: Optional[str] = None,
                    health_status: Optional[str] = None,
                    sensor_data: Optional[Dict] = None,
                    climate_zone: Optional[str] = None) -> Dict:
        """
        Get AI response to user query
        
        Args:
            user_message: User's question or message
            conversation_history: Previous messages in conversation
            plant_type: Type of plant (e.g., 'Tomato')
            health_status: Current health status (e.g., 'Stressed')
            sensor_data: Current sensor readings
            climate_zone: Geographic zone (Wet, Dry, Intermediate)
        
        Returns:
            dict: Response with message, token usage, metadata
        """
        
        try:
            # Initialize conversation if not provided
            if conversation_history is None:
                conversation_history = []
            
            # Build context from provided information
            context = self._build_context(
                plant_type=plant_type,
                health_status=health_status,
                sensor_data=sensor_data,
                climate_zone=climate_zone
            )
            
            # Prepare messages for API
            messages = [
                {"role": "system", "content": self.system_prompt}
            ]
            
            # Add context as system message if available
            if context.strip():
                messages.append({
                    "role": "system",
                    "content": f"CURRENT CONTEXT:\n{context}"
                })
            
            # Add conversation history (limit to prevent token overflow)
            if conversation_history:
                # Keep only recent messages
                messages.extend(conversation_history[-self.max_history:])
            
            # Add current user message
            messages.append({
                "role": "user",
                "content": user_message
            })
            
            logger.info(f"Sending request to OpenAI with {len(messages)} messages")
            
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
            usage = response['usage']
            
            logger.info(f"API Response - Tokens: {usage['total_tokens']}, "
                       f"Prompt: {usage['prompt_tokens']}, "
                       f"Completion: {usage['completion_tokens']}")
            
            return {
                'success': True,
                'message': assistant_message,
                'model': self.model,
                'tokens_used': usage['total_tokens'],
                'prompt_tokens': usage['prompt_tokens'],
                'completion_tokens': usage['completion_tokens'],
                'timestamp': datetime.now().isoformat(),
                'conversation_id': self._generate_conversation_id()
            }
        
        except openai.error.RateLimitError as e:
            logger.error(f"Rate limit exceeded: {str(e)}")
            return {
                'success': False,
                'error': 'Too many requests. Please wait a moment and try again.',
                'error_type': 'rate_limit',
                'retry_after': 60
            }
        
        except openai.error.AuthenticationError as e:
            logger.error(f"Authentication error: {str(e)}")
            return {
                'success': False,
                'error': 'Authentication failed. Check your API key.',
                'error_type': 'authentication_error'
            }
        
        except openai.error.APIError as e:
            logger.error(f"OpenAI API error: {str(e)}")
            return {
                'success': False,
                'error': 'Unable to process your request. Please try again.',
                'error_type': 'api_error'
            }
        
        except Exception as e:
            logger.error(f"Unexpected error: {str(e)}")
            return {
                'success': False,
                'error': 'An unexpected error occurred. Please try again later.',
                'error_type': 'unknown_error',
                'details': str(e)
            }
    
    def stream_response(self, 
                       user_message: str,
                       conversation_history: Optional[List[Dict]] = None):
        """
        Stream response for real-time output (for web UI)
        
        Args:
            user_message: User's question
            conversation_history: Previous messages
        
        Yields:
            str: Chunks of response text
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
                if 'content' in chunk['choices'][0].get('delta', {}):
                    content = chunk['choices'][0]['delta']['content']
                    full_response += content
                    yield content
            
            logger.info(f"Streamed {len(full_response)} characters")
        
        except Exception as e:
            logger.error(f"Stream error: {str(e)}")
            yield f"\nError: {str(e)}"
    
    def get_plant_care_advice(self, 
                             plant_type: str,
                             climate_zone: str,
                             specific_question: Optional[str] = None) -> Dict:
        """
        Get comprehensive care advice for a specific plant
        
        Args:
            plant_type: Type of plant
            climate_zone: Geographic zone
            specific_question: Additional question to answer
        
        Returns:
            dict: Care advice response
        """
        
        prompt = f"""Please provide comprehensive care advice for {plant_type} plants in {climate_zone} zone.

Include:
1. **Watering Schedule**: How often and how much
2. **Light Requirements**: Hours and type of light
3. **Temperature & Humidity**: Optimal ranges
4. **Soil & Nutrients**: Soil type, fertilizer schedule
5. **Common Problems**: Pests and diseases for this plant
6. **Seasonal Variations**: Changes throughout the year in Sri Lanka
7. **Propagation**: How to grow more from this plant

"""
        
        if specific_question:
            prompt += f"Also address: {specific_question}"
        
        return self.get_response(prompt)
    
    def diagnose_problem(self, 
                        plant_type: str,
                        symptoms: str,
                        sensor_data: Optional[Dict] = None) -> Dict:
        """
        Diagnose plant health problems
        
        Args:
            plant_type: Type of affected plant
            symptoms: Description of symptoms
            sensor_data: Sensor readings if available
        
        Returns:
            dict: Diagnosis and treatment plan
        """
        
        sensor_info = ""
        if sensor_data:
            sensor_info = "\n\nSensor Readings:\n"
            for key, value in sensor_data.items():
                sensor_info += f"- {key}: {value}\n"
        
        prompt = f"""My {plant_type} plant is showing these symptoms:
{symptoms}
{sensor_info}

Please:
1. Identify the likely cause(s)
2. Assess severity (Mild/Moderate/Severe)
3. Provide immediate action plan
4. Suggest long-term prevention
5. Recommend when to seek expert help
6. Suggest organic/sustainable solutions"""
        
        return self.get_response(prompt)
    
    def get_seasonal_advice(self, climate_zone: str, month: int) -> Dict:
        """
        Get seasonal gardening advice for current month
        
        Args:
            climate_zone: Geographic zone
            month: Month number (1-12)
        
        Returns:
            dict: Seasonal guidance
        """
        
        months = ['January', 'February', 'March', 'April', 'May', 'June',
                 'July', 'August', 'September', 'October', 'November', 'December']
        
        month_name = months[month - 1] if 1 <= month <= 12 else 'January'
        
        prompt = f"""What should I do in my garden in {month_name} in the {climate_zone} zone of Sri Lanka?

Please include:
1. What to plant this month
2. What to harvest
3. Watering and maintenance schedule
4. Pest and disease management
5. Preparation for upcoming season
6. Seasonal tips specific to the {climate_zone} zone"""
        
        return self.get_response(prompt)
    
    def get_pest_solution(self, 
                         plant_type: str,
                         pest_name: str,
                         severity: str = "moderate") -> Dict:
        """
        Get solution for pest infestation
        
        Args:
            plant_type: Type of plant affected
            pest_name: Name of pest
            severity: mild/moderate/severe
        
        Returns:
            dict: Pest control recommendations
        """
        
        prompt = f"""My {plant_type} has a {severity} infestation of {pest_name}.

Please provide:
1. Quick identification tips
2. Immediate action (within 24 hours)
3. Treatment plan (organic first, then chemical if needed)
4. Duration until recovery expected
5. Prevention for future
6. When to call professional help
7. Safe handling and application methods"""
        
        return self.get_response(prompt)
    
    def get_disease_treatment(self,
                             plant_type: str,
                             disease_name: str,
                             severity: str = "moderate") -> Dict:
        """
        Get treatment for plant disease
        
        Args:
            plant_type: Type of plant
            disease_name: Name of disease
            severity: mild/moderate/severe
        
        Returns:
            dict: Disease treatment recommendations
        """
        
        prompt = f"""My {plant_type} has {disease_name} infection ({severity} severity).

Please provide:
1. Confirmation of identification
2. Why this disease occurred
3. Immediate treatment steps
4. Complete treatment plan with timeline
5. Isolation measures to prevent spread
6. Recovery expectations
7. Organic and sustainable solutions
8. When to seek expert help"""
        
        return self.get_response(prompt)
    
    @staticmethod
    def _build_context(plant_type: Optional[str] = None,
                      health_status: Optional[str] = None,
                      sensor_data: Optional[Dict] = None,
                      climate_zone: Optional[str] = None) -> str:
        """Build contextual information for the chatbot"""
        
        context = ""
        
        if plant_type and health_status:
            context += f"Plant: {plant_type} | Status: {health_status}\n"
        
        if sensor_data:
            context += "Sensor Readings:\n"
            # Format sensor data nicely
            if 'soil_moisture' in sensor_data:
                moisture = sensor_data['soil_moisture']
                status = "Good" if 40 <= moisture <= 70 else "Check watering"
                context += f"- Soil Moisture: {moisture}% ({status})\n"
            
            if 'humidity' in sensor_data:
                humidity = sensor_data['humidity']
                context += f"- Air Humidity: {humidity}%\n"
            
            if 'temperature' in sensor_data:
                temp = sensor_data['temperature']
                context += f"- Temperature: {temp}°C\n"
            
            if 'light_intensity' in sensor_data:
                light = sensor_data['light_intensity']
                context += f"- Light: {light} lux\n"
            
            if 'soil_ph' in sensor_data:
                ph = sensor_data['soil_ph']
                context += f"- Soil pH: {ph}\n"
            
            if 'ec_value' in sensor_data:
                ec = sensor_data['ec_value']
                context += f"- Nutrient Level (EC): {ec} mS/cm\n"
        
        if climate_zone:
            context += f"Location: {climate_zone} zone\n"
        
        return context.strip()
    
    @staticmethod
    def _generate_conversation_id() -> str:
        """Generate unique conversation ID"""
        return datetime.now().strftime("%Y%m%d_%H%M%S")
    
    def save_conversation(self, user_id: str, messages: List[Dict]) -> str:
        """
        Save conversation history to file
        
        Args:
            user_id: User identifier
            messages: List of messages in conversation
        
        Returns:
            str: Filepath of saved conversation
        """
        
        filename = f"conversations/{user_id}_{datetime.now().strftime('%Y%m%d_%H%M%S')}.json"
        
        os.makedirs('conversations', exist_ok=True)
        
        with open(filename, 'w') as f:
            json.dump({
                'user_id': user_id,
                'timestamp': datetime.now().isoformat(),
                'message_count': len(messages),
                'messages': messages
            }, f, indent=2)
        
        logger.info(f"Conversation saved to {filename}")
        return filename


# ============================================================================
# HELPER FUNCTIONS
# ============================================================================

def estimate_tokens(text: str) -> int:
    """
    Rough estimate of token count
    Approximation: 1 token ≈ 4 characters
    """
    return len(text) // 4


def validate_chatbot_input(message: str, max_length: int = 500) -> str:
    """
    Validate user input before sending to API
    
    Args:
        message: User message
        max_length: Maximum allowed length
    
    Returns:
        str: Cleaned message
    
    Raises:
        ValueError: If validation fails
    """
    
    if not message or not message.strip():
        raise ValueError("Message cannot be empty")
    
    if len(message) > max_length:
        raise ValueError(f"Message exceeds {max_length} characters")
    
    # Check for harmful content patterns (optional)
    harmful_keywords = ['password', 'credit card', 'private key', 'api key']
    
    lower_message = message.lower()
    for keyword in harmful_keywords:
        if keyword in lower_message:
            raise ValueError(f"Message contains sensitive information: {keyword}")
    
    return message.strip()


def cleanup_conversation_history(messages: List[Dict], 
                                 max_messages: int = 20) -> List[Dict]:
    """
    Clean up old messages from conversation history
    
    Args:
        messages: Conversation messages
        max_messages: Maximum messages to keep
    
    Returns:
        list: Cleaned messages
    """
    
    if len(messages) > max_messages:
        # Keep system messages and recent messages
        return messages[:1] + messages[-(max_messages-1):]
    
    return messages


# ============================================================================
# EXAMPLE USAGE
# ============================================================================

if __name__ == "__main__":
    
    print("\n" + "="*70)
    print("BloomBoost AI Chatbot - Example Usage")
    print("="*70 + "\n")
    
    # Initialize chatbot
    try:
        chatbot = BloomBoostChatbot()
        print("✓ Chatbot initialized successfully\n")
    except ValueError as e:
        print(f"❌ Error: {e}")
        print("Make sure OPENAI_API_KEY is set in .env file")
        exit(1)
    
    # Example 1: Simple chat
    print("[Example 1] Simple Chat")
    print("-" * 70)
    response = chatbot.get_response(
        user_message="My tomato plant leaves are turning yellow. What should I do?",
        plant_type="Tomato",
        health_status="Stressed",
        sensor_data={
            'soil_moisture': 25,  # Too dry
            'humidity': 40,
            'temperature': 32
        },
        climate_zone="Wet"
    )
    
    if response['success']:
        print(f"Bot: {response['message'][:500]}...")
        print(f"Tokens used: {response['tokens_used']}\n")
    else:
        print(f"Error: {response['error']}\n")
    
    # Example 2: Plant care advice
    print("[Example 2] Plant Care Advice")
    print("-" * 70)
    response = chatbot.get_plant_care_advice(
        plant_type="Basil",
        climate_zone="Dry"
    )
    
    if response['success']:
        print(f"Bot: {response['message'][:500]}...")
        print(f"Tokens used: {response['tokens_used']}\n")
    else:
        print(f"Error: {response['error']}\n")
    
    # Example 3: Diagnosis
    print("[Example 3] Problem Diagnosis")
    print("-" * 70)
    response = chatbot.diagnose_problem(
        plant_type="Chili",
        symptoms="White powdery coating on leaves, slow growth",
        sensor_data={'humidity': 85, 'temperature': 28}
    )
    
    if response['success']:
        print(f"Bot: {response['message'][:500]}...")
        print(f"Tokens used: {response['tokens_used']}\n")
    else:
        print(f"Error: {response['error']}\n")
    
    # Example 4: Pest solution
    print("[Example 4] Pest Control")
    print("-" * 70)
    response = chatbot.get_pest_solution(
        plant_type="Tomato",
        pest_name="spider mites",
        severity="moderate"
    )
    
    if response['success']:
        print(f"Bot: {response['message'][:500]}...")
        print(f"Tokens used: {response['tokens_used']}\n")
    else:
        print(f"Error: {response['error']}\n")
    
    print("="*70)
    print("Examples completed!")
    print("="*70)
