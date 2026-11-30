# OpenAI ChatBot for BloomBoost - Quick Reference Card

---

## 🔗 CRITICAL API LINKS

### Official Resources
| Resource | URL |
|----------|-----|
| **OpenAI Main** | https://openai.com/ |
| **API Documentation** | https://platform.openai.com/docs/api-reference |
| **Chat API Guide** | https://platform.openai.com/docs/guides/gpt/chat-completions-api |
| **Get API Key** | https://platform.openai.com/account/api-keys |
| **Billing & Usage** | https://platform.openai.com/account/billing/overview |
| **Python Library** | https://github.com/openai/openai-python |

---

## 💻 QUICK START (5 STEPS)

### Step 1: Create OpenAI Account
```
1. Go to https://platform.openai.com/signup
2. Sign up with email or Google
3. Verify email
4. Add payment method
```

### Step 2: Get API Key
```
1. Visit https://platform.openai.com/account/api-keys
2. Click "Create new secret key"
3. Copy the key (shown only once!)
4. Save securely in .env file
```

### Step 3: Install Python Package
```bash
pip install openai python-dotenv
```

### Step 4: Create .env File
```env
OPENAI_API_KEY=sk-your-key-here
OPENAI_MODEL=gpt-3.5-turbo
OPENAI_MAX_TOKENS=500
OPENAI_TEMPERATURE=0.7
```

### Step 5: Use in Your App
```python
import openai
openai.api_key = "your-key"

response = openai.ChatCompletion.create(
    model="gpt-3.5-turbo",
    messages=[
        {"role": "system", "content": "You are helpful."},
        {"role": "user", "content": "Hello!"}
    ]
)

print(response['choices'][0]['message']['content'])
```

---

## 📊 MODELS & PRICING

### Available Models (2024)

| Model | Speed | Cost | Best For |
|-------|-------|------|----------|
| **gpt-3.5-turbo** | ⚡⚡⚡ Fast | $0.50/1M input | Most use cases |
| **gpt-4** | ⚡⚡ Medium | $30/1M input | Complex reasoning |
| **gpt-4-turbo** | ⚡⚡ Medium | $10/1M input | Balanced |

### Pricing Example (gpt-3.5-turbo)
```
Input:  $0.0005 per 1,000 tokens
Output: $0.0015 per 1,000 tokens

Average chat: ~350 tokens = $0.000675
1,000 chats/day = $0.675/day = $20/month
```

---

## 🛠️ INSTALLATION

### Requirements
```
Python 3.8+
pip (Python package manager)
OpenAI API key
Internet connection
```

### Install Dependencies
```bash
# Create virtual environment
python -m venv env
source env/bin/activate  # Windows: env\Scripts\activate

# Install packages
pip install -r requirements_chatbot.txt
```

### requirements_chatbot.txt
```
openai>=0.27.0
python-dotenv>=0.19.0
Flask>=2.0.0
```

---

## 📁 FILES PROVIDED

### 1. **OPENAI_CHATBOT_INTEGRATION_GUIDE.md**
   - Comprehensive 400+ line guide
   - Setup instructions
   - Code examples
   - Cost analysis
   - Best practices

### 2. **chatbot_module.py**
   - Core chatbot class
   - 600+ lines
   - Multiple methods for different use cases
   - Error handling
   - Logging

### 3. **routes_chatbot.py**
   - Flask API endpoints
   - 500+ lines
   - 10+ REST endpoints
   - Conversation management
   - Statistics tracking

### 4. **QUICK_REFERENCE_OPENAI.md** (This File)
   - Quick lookup
   - Common tasks
   - Troubleshooting

---

## 🚀 IMPLEMENTATION

### Option 1: Copy-Paste Code (Easiest)

```python
# Copy this code to use immediately
import openai
import os
from dotenv import load_dotenv

load_dotenv()
openai.api_key = os.getenv('OPENAI_API_KEY')

# Make a request
response = openai.ChatCompletion.create(
    model="gpt-3.5-turbo",
    messages=[
        {"role": "system", "content": "You are a helpful plant expert."},
        {"role": "user", "content": "How do I water tomatoes?"}
    ],
    max_tokens=500
)

print(response['choices'][0]['message']['content'])
```

### Option 2: Use BloomBoost Module (Recommended)

```python
from chatbot_module import BloomBoostChatbot

# Initialize
chatbot = BloomBoostChatbot()

# Get response
response = chatbot.get_response(
    user_message="My plant is sick",
    plant_type="Tomato",
    health_status="Stressed",
    sensor_data={'soil_moisture': 30, 'humidity': 40}
)

print(response['message'])
```

### Option 3: Use Flask API (Production)

```python
from routes_chatbot import chatbot_bp

# In your Flask app
app.register_blueprint(chatbot_bp)

# Then call API
curl -X POST http://localhost:5000/api/v1/chatbot/chat \
  -H "Content-Type: application/json" \
  -d '{"user_id": "user_1", "message": "Help with my plant"}'
```

---

## 🔑 ENVIRONMENT VARIABLES

```env
# Required
OPENAI_API_KEY=sk-...

# Optional (Defaults provided)
OPENAI_MODEL=gpt-3.5-turbo
OPENAI_MAX_TOKENS=500
OPENAI_TEMPERATURE=0.7
CHATBOT_MAX_HISTORY=20
```

### Get These Values From:
- **API_KEY**: https://platform.openai.com/account/api-keys
- **MODEL**: See models list above
- **MAX_TOKENS**: Max response length (100-2000)
- **TEMPERATURE**: Creativity 0.0-1.0 (0=deterministic, 1=creative)

---

## 📡 API ENDPOINTS (All Provided)

### Chat Endpoints
```
POST   /api/v1/chatbot/chat              # Main chat
POST   /api/v1/chatbot/chat-stream       # Stream response
```

### Plant-Specific
```
GET    /api/v1/chatbot/plant-advice/<type>
POST   /api/v1/chatbot/diagnose
POST   /api/v1/chatbot/pest-solution
POST   /api/v1/chatbot/disease-treatment
GET    /api/v1/chatbot/seasonal-advice
```

### Management
```
GET    /api/v1/chatbot/conversation/<user_id>
DELETE /api/v1/chatbot/conversation/<user_id>
GET    /api/v1/chatbot/stats
GET    /api/v1/chatbot/health
```

---

## ⚙️ CONFIGURATION

### Basic Setup
```python
import openai
openai.api_key = "your-key-here"

# Minimal example
response = openai.ChatCompletion.create(
    model="gpt-3.5-turbo",
    messages=[{"role": "user", "content": "Hello"}]
)
```

### Advanced Setup
```python
response = openai.ChatCompletion.create(
    model="gpt-3.5-turbo",
    messages=[...],
    max_tokens=500,           # Max response length
    temperature=0.7,          # 0=deterministic, 1=random
    top_p=0.9,               # Nucleus sampling
    frequency_penalty=0.5,    # Reduce repetition
    presence_penalty=0.5      # Encourage new topics
)
```

---

## 🐛 TROUBLESHOOTING

### Issue: "Invalid API Key"
```
Solution:
1. Check https://platform.openai.com/account/api-keys
2. Verify .env file has correct key
3. Make sure key starts with 'sk-'
```

### Issue: "Rate Limit Exceeded"
```
Solution:
1. Wait 60 seconds before retry
2. Upgrade to paid plan for higher limits
3. Implement exponential backoff:
   
import time
wait_time = 2
while True:
    try:
        response = openai.ChatCompletion.create(...)
        break
    except openai.error.RateLimitError:
        time.sleep(wait_time)
        wait_time *= 2  # Exponential backoff
```

### Issue: "Model Not Found"
```
Solution:
Use correct model name:
- "gpt-3.5-turbo"  ✓
- "gpt-4"          ✓
- "gpt-3"          ✗ (old, not available)
```

### Issue: "High Token Usage"
```
Solution:
1. Set lower max_tokens (default 500 is good)
2. Reduce conversation history length
3. Use gpt-3.5-turbo instead of gpt-4
4. Implement response caching
5. Check tokens at https://platform.openai.com/account/billing/usage
```

### Issue: "API Timeout"
```
Solution:
Try again with error handling:

try:
    response = openai.ChatCompletion.create(...)
except openai.error.APIError:
    print("API error, retrying...")
    # Retry logic
```

---

## 💰 COST MONITORING

### Check Usage
1. Visit: https://platform.openai.com/account/billing/usage
2. View daily/monthly usage
3. See costs by model

### Set Spending Limit
1. Go to: https://platform.openai.com/account/billing/limits
2. Set hard limit (recommended: $10-50 for testing)
3. Get email alerts when approaching limit

### Estimate Costs
```
Daily cost = (tokens_per_request × requests_per_day) × (price_per_token)

Example:
- 200 tokens/request
- 100 requests/day
- $0.0005 per input token + $0.0015 per output token
= (200 × 100) × $0.000625 = $12.50/day = $375/month
```

---

## 🎯 COMMON TASKS

### Task 1: Simple Chat
```python
response = openai.ChatCompletion.create(
    model="gpt-3.5-turbo",
    messages=[
        {"role": "system", "content": "You are helpful."},
        {"role": "user", "content": user_input}
    ]
)
```

### Task 2: Keep Conversation History
```python
messages = [{"role": "system", "content": "You are helpful."}]

for user_input in user_inputs:
    messages.append({"role": "user", "content": user_input})
    
    response = openai.ChatCompletion.create(
        model="gpt-3.5-turbo",
        messages=messages
    )
    
    messages.append({
        "role": "assistant",
        "content": response['choices'][0]['message']['content']
    })
```

### Task 3: Stream Response
```python
response = openai.ChatCompletion.create(
    model="gpt-3.5-turbo",
    messages=[...],
    stream=True
)

for chunk in response:
    if 'content' in chunk['choices'][0].get('delta', {}):
        print(chunk['choices'][0]['delta']['content'], end='')
```

### Task 4: Handle Errors
```python
try:
    response = openai.ChatCompletion.create(...)
except openai.error.RateLimitError:
    print("Too many requests")
except openai.error.AuthenticationError:
    print("Bad API key")
except openai.error.APIError as e:
    print(f"API error: {e}")
```

---

## 📚 LEARNING RESOURCES

### Official
- OpenAI Docs: https://platform.openai.com/docs
- API Reference: https://platform.openai.com/docs/api-reference
- Cookbook: https://github.com/openai/openai-cookbook
- Community: https://community.openai.com/

### Tutorials
- Getting Started: https://platform.openai.com/docs/guides/gpt
- Chat Completions: https://platform.openai.com/docs/guides/gpt/chat-completions-api
- Examples: https://platform.openai.com/examples

---

## ✅ IMPLEMENTATION CHECKLIST

- [ ] Create OpenAI account (https://platform.openai.com/signup)
- [ ] Get API key (https://platform.openai.com/account/api-keys)
- [ ] Add payment method (https://platform.openai.com/account/billing/overview)
- [ ] Install Python packages: `pip install openai python-dotenv`
- [ ] Create `.env` file with API_KEY
- [ ] Copy `chatbot_module.py` to your project
- [ ] Copy `routes_chatbot.py` to your project
- [ ] Register blueprint in Flask app
- [ ] Test with simple message
- [ ] Monitor usage at https://platform.openai.com/account/billing/usage
- [ ] Set spending limit
- [ ] Deploy to production
- [ ] Monitor costs and adjust as needed

---

## 🚀 NEXT STEPS

1. **Register**: https://platform.openai.com/signup
2. **Get Key**: https://platform.openai.com/account/api-keys
3. **Install**: `pip install openai`
4. **Copy Files**: Get `chatbot_module.py` and `routes_chatbot.py`
5. **Configure**: Create `.env` with your API key
6. **Test**: Run the example code above
7. **Deploy**: Use Flask routes in your app
8. **Monitor**: Track usage at https://platform.openai.com/account/billing/usage

---

## 📞 SUPPORT

- **OpenAI Docs**: https://platform.openai.com/docs
- **Help Center**: https://help.openai.com/
- **Community Forum**: https://community.openai.com/
- **GitHub Issues**: https://github.com/openai/openai-python/issues

---

**Ready? Start at Step 1: Create your OpenAI account!** 🎉

**Total time to integrate: 30 minutes**
