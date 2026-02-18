# Quick Reference: Ollama on M1 Mac

## One-Line Deploy
```bash
./deploy-ollama-m1.sh
```

## Manual Steps
```bash
# 1. Start Minikube
minikube start --cpus=4 --memory=8192

# 2. Deploy
helm install ai-workshop ./helm/ai-workshop \
  -f ./helm/ai-workshop/values-ollama-m1.yaml \
  -n ai --create-namespace

# 3. Get Access URL
export OLLAMA_HOST=$(minikube ip):30434
echo $OLLAMA_HOST
```

## Test Commands

### Chat
```bash
curl http://$OLLAMA_HOST/api/generate -d '{
  "model": "llama3.2:3b",
  "prompt": "Why is the sky blue?",
  "stream": false
}'
```

### Embeddings
```bash
curl http://$OLLAMA_HOST/api/embeddings -d '{
  "model": "nomic-embed-text",
  "prompt": "Hello world"
}'
```

### OpenAI Format
```bash
curl http://$OLLAMA_HOST/v1/chat/completions -d '{
  "model": "llama3.2:3b",
  "messages": [{"role": "user", "content": "Hello!"}]
}'
```

## Common Tasks

```bash
# Get pod name
POD=$(kubectl get pod -n ai -l app.kubernetes.io/component=ollama-server -o jsonpath='{.items[0].metadata.name}')

# View logs
kubectl logs -n ai $POD -c ollama -f

# List models
kubectl exec -n ai $POD -- ollama list

# Pull new model
kubectl exec -n ai $POD -- ollama pull llama3.1:8b

# Port forward to localhost
kubectl port-forward -n ai svc/ai-workshop-ollama 11434:80

# Check resource usage
kubectl top pods -n ai

# Scale down
kubectl scale deployment -n ai ai-workshop-ollama --replicas=0

# Scale up
kubectl scale deployment -n ai ai-workshop-ollama --replicas=1
```

## Cleanup
```bash
# Uninstall
helm uninstall ai-workshop -n ai

# Stop minikube
minikube stop

# Delete minikube
minikube delete
```

## Available Models

### Chat Models (pick one)
- `llama3.2:1b` - 1.3GB (ultra-light, fastest)
- `llama3.2:3b` - 2GB (recommended, good balance)
- `llama3.1:8b` - 4.7GB (larger, slower)

### Embedding Models
- `nomic-embed-text` - 274MB (recommended)
- `mxbai-embed-large` - 670MB (alternative)

Browse more: https://ollama.com/library

## Troubleshooting

**Pod stuck in Init?**
```bash
kubectl logs -n ai $POD -c pull-models -f
# Models are downloading, wait 2-5 minutes
```

**Out of memory?**
```bash
# Use smaller model
# Edit values-ollama-m1.yaml:
# models.chat: ["llama3.2:1b"]
```

**Slow performance?**
```bash
# Close other apps
# Use llama3.2:3b or smaller
```

## Integration Examples

### Python + OpenAI SDK
```python
from openai import OpenAI

client = OpenAI(
    base_url=f"http://{minikube_ip}:30434/v1",
    api_key="ollama"
)

response = client.chat.completions.create(
    model="llama3.2:3b",
    messages=[{"role": "user", "content": "Hello!"}]
)
print(response.choices[0].message.content)
```

### Python + LangChain
```python
from langchain_community.llms import Ollama

llm = Ollama(
    base_url=f"http://{minikube_ip}:30434",
    model="llama3.2:3b"
)
response = llm.invoke("Why is the sky blue?")
```

### JavaScript
```javascript
const response = await fetch('http://<minikube-ip>:30434/api/generate', {
  method: 'POST',
  headers: { 'Content-Type': 'application/json' },
  body: JSON.stringify({
    model: 'llama3.2:3b',
    prompt: 'Why is the sky blue?',
    stream: false
  })
});
const data = await response.json();
console.log(data.response);
```

## Performance Tips

✅ **Do:**
- Use models < 4GB for best performance
- Close resource-heavy apps
- Use ephemeral storage for testing
- Let init container finish model downloads

❌ **Don't:**
- Don't use models > 8GB on M1
- Don't interrupt model downloads
- Don't expect production-level speed
- Don't compare with NVIDIA GPU performance

---

📚 **Full Documentation:** [OLLAMA-M1-MAC.md](OLLAMA-M1-MAC.md)
