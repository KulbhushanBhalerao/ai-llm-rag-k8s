# Ollama Deployment on M1 Mac with Minikube

This guide shows how to deploy Ollama on your M1 Mac using Minikube. Ollama automatically leverages Apple's Metal GPU for acceleration.

## Why Ollama for M1 Mac?

✅ **Native M1 Support** - Optimized for Apple Silicon  
✅ **Metal GPU Acceleration** - Uses your M1's GPU automatically  
✅ **Smaller Models** - Efficient models that run great on M1  
✅ **OpenAI Compatible API** - Easy integration  
✅ **No CUDA Required** - Works perfectly without NVIDIA GPUs  

## Prerequisites

```bash
# Install tools
brew install minikube helm kubectl

# Start Minikube with adequate resources
minikube start --cpus=4 --memory=8192 --driver=docker
```

## Quick Start

### Deploy Ollama

```bash
# From repository root
helm install ai-workshop ./helm/ai-workshop \
  -f ./helm/ai-workshop/values-ollama-m1.yaml \
  --namespace ai \
  --create-namespace
```

### Check Status

```bash
# Watch deployment
kubectl get pods -n ai -w

# Check logs (model pulling happens in init container)
kubectl logs -n ai -l app.kubernetes.io/component=ollama-server -c pull-models

# Once running, check main container logs
kubectl logs -n ai -l app.kubernetes.io/component=ollama-server -c ollama -f
```

## Pre-configured Models

The default configuration pulls these models on startup:

| Model | Size | Purpose | Use Case |
|-------|------|---------|----------|
| `llama3.2:3b` | 2GB | Chat/Generation | Fast, efficient chat model |
| `nomic-embed-text` | 274MB | Embeddings | RAG, semantic search |

### Change Models

Edit [values-ollama-m1.yaml](helm/ai-workshop/values-ollama-m1.yaml):

```yaml
ollama:
  models:
    chat:
      - "llama3.2:1b"        # Ultra-light (1.3GB)
      - "llama3.2:3b"        # Recommended (2GB)
      - "llama3.1:8b"        # Larger/slower (4.7GB)
    embedding:
      - "nomic-embed-text"   # Recommended
      - "mxbai-embed-large"  # Alternative
```

Available models: https://ollama.com/library

## Access Ollama

### Option 1: NodePort (Recommended for Minikube)

```bash
# Get Minikube IP
export OLLAMA_HOST=$(minikube ip):30434

# Test connection
curl http://$OLLAMA_HOST/api/tags
```

### Option 2: Port Forward

```bash
# Forward to localhost
kubectl port-forward -n ai svc/ai-workshop-ollama 11434:80

# Set environment variable
export OLLAMA_HOST=localhost:11434
```

### Option 3: Minikube Tunnel (LoadBalancer)

```bash
# In separate terminal
minikube tunnel

# Access via LoadBalancer IP
kubectl get svc -n ai ai-workshop-ollama
```

## Test Ollama

### List Available Models

```bash
curl http://$OLLAMA_HOST/api/tags
```

### Chat Completion

```bash
curl http://$OLLAMA_HOST/api/generate -d '{
  "model": "llama3.2:3b",
  "prompt": "Why is the sky blue?",
  "stream": false
}'
```

### Streaming Chat

```bash
curl http://$OLLAMA_HOST/api/generate -d '{
  "model": "llama3.2:3b",
  "prompt": "Write a haiku about Kubernetes",
  "stream": true
}'
```

### Generate Embeddings

```bash
curl http://$OLLAMA_HOST/api/embeddings -d '{
  "model": "nomic-embed-text",
  "prompt": "Hello world"
}'
```

### OpenAI Compatible API

Ollama also provides OpenAI-compatible endpoints:

```bash
# Chat completion (OpenAI format)
curl http://$OLLAMA_HOST/v1/chat/completions -d '{
  "model": "llama3.2:3b",
  "messages": [
    {"role": "user", "content": "Hello!"}
  ]
}'

# Embeddings (OpenAI format)
curl http://$OLLAMA_HOST/v1/embeddings -d '{
  "model": "nomic-embed-text",
  "input": "Hello world"
}'
```

## Manage Models at Runtime

### Pull New Model

```bash
# Get pod name
POD=$(kubectl get pod -n ai -l app.kubernetes.io/component=ollama-server -o jsonpath='{.items[0].metadata.name}')

# Pull a new model
kubectl exec -n ai $POD -- ollama pull llama3.1:8b
```

### List Models

```bash
kubectl exec -n ai $POD -- ollama list
```

### Delete Model

```bash
kubectl exec -n ai $POD -- ollama rm llama3.2:1b
```

## Performance Monitoring

### Check Resource Usage

```bash
# Pod resources
kubectl top pods -n ai

# Node resources
kubectl top nodes
```

### Check Logs

```bash
# Follow logs
kubectl logs -n ai -l app.kubernetes.io/component=ollama-server -c ollama -f

# Check init container (model pulling)
kubectl logs -n ai -l app.kubernetes.io/component=ollama-server -c pull-models
```

## Storage Options

### Ephemeral (Default)

Models are re-downloaded on pod restart. Good for testing.

### Persistent Storage

Keep models between restarts:

```yaml
storage:
  ollama:
    ephemeral: false
    persistentVolume:
      enabled: true
      size: 10Gi
```

## Integration Examples

### Python with LangChain

```python
from langchain_community.llms import Ollama
from langchain_community.embeddings import OllamaEmbeddings

# Chat
llm = Ollama(
    base_url=f"http://{minikube_ip}:30434",
    model="llama3.2:3b"
)
response = llm.invoke("Why is the sky blue?")

# Embeddings
embeddings = OllamaEmbeddings(
    base_url=f"http://{minikube_ip}:30434",
    model="nomic-embed-text"
)
vectors = embeddings.embed_query("Hello world")
```

### Python with OpenAI SDK

```python
from openai import OpenAI

client = OpenAI(
    base_url=f"http://{minikube_ip}:30434/v1",
    api_key="ollama"  # Required but unused
)

# Chat
response = client.chat.completions.create(
    model="llama3.2:3b",
    messages=[
        {"role": "user", "content": "Hello!"}
    ]
)
print(response.choices[0].message.content)

# Embeddings
embedding = client.embeddings.create(
    model="nomic-embed-text",
    input="Hello world"
)
print(embedding.data[0].embedding)
```

### JavaScript/TypeScript

```typescript
// Using fetch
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

## Troubleshooting

### Pod Stuck in Init

Check init container logs:
```bash
kubectl logs -n ai <pod-name> -c pull-models
```

Models are being downloaded. This can take several minutes on first startup.

### Out of Memory

Reduce model size or increase minikube memory:
```bash
minikube delete
minikube start --cpus=4 --memory=16384
```

Or use a smaller model:
```yaml
ollama:
  models:
    chat:
      - "llama3.2:1b"  # Only 1.3GB
```

### Slow Performance

- M1 Macs work best with models < 4GB
- Use `llama3.2:3b` or `llama3.2:1b` for best performance
- Close other applications to free up memory

### Model Not Found

Pull the model manually:
```bash
POD=$(kubectl get pod -n ai -l app.kubernetes.io/component=ollama-server -o jsonpath='{.items[0].metadata.name}')
kubectl exec -n ai $POD -- ollama pull llama3.2:3b
```

## Cleanup

### Uninstall

```bash
helm uninstall ai-workshop -n ai
kubectl delete namespace ai
```

### Stop Minikube

```bash
minikube stop
```

### Delete Minikube

```bash
minikube delete
```

## Upgrade Deployment

### Update Models

Edit values file and upgrade:
```bash
helm upgrade ai-workshop ./helm/ai-workshop \
  -f ./helm/ai-workshop/values-ollama-m1.yaml \
  -n ai
```

### Scale Down/Up

```bash
# Scale down (stop using resources)
kubectl scale deployment -n ai ai-workshop-ollama --replicas=0

# Scale up
kubectl scale deployment -n ai ai-workshop-ollama --replicas=1
```

## Next Steps

- Try different models from [Ollama Library](https://ollama.com/library)
- Integrate with your applications using OpenAI-compatible API
- Set up persistent storage for faster restarts
- Deploy to a real cluster (same chart works on standard K8s)

## Comparison: Ollama vs vLLM

| Feature | Ollama (M1 Mac) | vLLM (NVIDIA GPU) |
|---------|----------------|-------------------|
| M1 Support | ✅ Native | ❌ No |
| GPU | Metal (Auto) | CUDA Required |
| Model Size | 1-8GB optimal | 20GB+ supported |
| Setup | Simple | Complex |
| Performance on M1 | Excellent | Won't work |
| Use Case | Local dev/testing | Production inference |
