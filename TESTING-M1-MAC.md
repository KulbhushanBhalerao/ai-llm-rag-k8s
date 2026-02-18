# Testing on M1 Mac with Minikube

## ⚠️ Critical Limitations

**vLLM does NOT support Apple Silicon GPUs.** The vLLM container used in this project requires NVIDIA CUDA GPUs. On M1 Mac, you have these options:

### Option 1: CPU-Only Testing (Very Limited)
- **Status:** Will likely crash or be extremely slow
- **Use Case:** Only for testing Helm chart structure, not actual inference
- **Models:** Only small embedding models might work

### Option 2: Alternative Frameworks (Recommended)
For actual LLM inference on M1 Mac, use:
- **Ollama** - Best for M1 Mac, optimized for Apple Silicon
- **llama.cpp** - Supports Metal GPU acceleration
- **MLX** - Apple's framework for M1/M2/M3

## Prerequisites

1. **Install Minikube**
```bash
brew install minikube
```

2. **Install Helm**
```bash
brew install helm
```

3. **Install kubectl**
```bash
brew install kubectl
```

## Setup Minikube

### Start Minikube with Adequate Resources
```bash
# Start with enough CPU and memory
minikube start --cpus=4 --memory=16384 --driver=docker

# Verify cluster is running
minikube status
```

## Deploy with M1 Mac Values

### Install the Chart
```bash
# From repository root
helm install ai-workshop ./helm/ai-workshop \
  -f ./helm/ai-workshop/values-m1-mac.yaml \
  --namespace ai \
  --create-namespace
```

### Check Deployment Status
```bash
# Watch pods starting
kubectl get pods -n ai -w

# Check pod logs
kubectl logs -n ai -l app.kubernetes.io/name=ai-workshop -c ai-embedding-model

# Check services
kubectl get svc -n ai
```

## Access the Services

### Option 1: NodePort Access
```bash
# Get minikube IP
minikube ip

# Access services at:
# Chat model: http://<minikube-ip>:30080
# Embedding model: http://<minikube-ip>:30081
```

### Option 2: Port Forwarding
```bash
# Forward embedding service
kubectl port-forward -n ai svc/ai-workshop-embedding 8081:81

# Test embedding endpoint
curl http://localhost:8081/v1/embeddings \
  -H "Content-Type: application/json" \
  -d '{
    "input": "Hello world",
    "model": "nomic-ai/nomic-embed-text-v1.5"
  }'
```

### Option 3: Minikube Tunnel (LoadBalancer)
```bash
# In a separate terminal
minikube tunnel

# This will expose LoadBalancer services on localhost
```

## Testing the Deployment

### Test Embedding Model (Most Likely to Work)
```bash
# Port forward the embedding service
kubectl port-forward -n ai svc/ai-workshop-embedding 8081:81

# Test with curl
curl http://localhost:8081/v1/embeddings \
  -H "Content-Type: application/json" \
  -d '{
    "input": "The quick brown fox jumps over the lazy dog",
    "model": "nomic-ai/nomic-embed-text-v1.5"
  }'
```

### Monitor Resource Usage
```bash
# Watch resource consumption
kubectl top pods -n ai
kubectl top nodes
```

## Troubleshooting

### Pods in CrashLoopBackOff
This is expected! vLLM will crash because it can't find NVIDIA CUDA GPUs.

**Check logs:**
```bash
kubectl logs -n ai <pod-name> -c ai-embedding-model
```

**Common error:**
```
RuntimeError: No CUDA GPUs are available
```

### Out of Memory
Reduce memory requests in values-m1-mac.yaml:
```yaml
resources:
  requests:
    memory: "4Gi"
  limits:
    memory: "8Gi"
```

### Slow Startup
On CPU, model loading takes much longer. Increase readiness probe delays:
```yaml
embeddingModel:
  readinessProbe:
    initialDelaySeconds: 300
```

## Alternative: Use Ollama Instead

For actual M1 Mac LLM inference, use Ollama:

```bash
# Install Ollama
brew install ollama

# Start Ollama service
ollama serve &

# Pull a model
ollama pull llama3.2

# Pull embedding model
ollama pull nomic-embed-text

# Test chat
curl http://localhost:11434/api/generate \
  -d '{
    "model": "llama3.2",
    "prompt": "Why is the sky blue?",
    "stream": false
  }'

# Test embeddings
curl http://localhost:11434/api/embeddings \
  -d '{
    "model": "nomic-embed-text",
    "prompt": "Hello world"
  }'
```

## Cleanup

### Uninstall the chart
```bash
helm uninstall ai-workshop -n ai
```

### Stop Minikube
```bash
minikube stop
```

### Delete Minikube cluster
```bash
minikube delete
```

## Recommended Approach for M1 Mac

Instead of trying to force vLLM to work, I recommend creating a separate Ollama-based deployment:

1. Use Ollama for LLM serving (optimized for M1)
2. Deploy Ollama in a container on Kubernetes
3. Use the same Helm chart structure but with Ollama image
4. Leverage Metal GPU acceleration automatically

Would you like me to create an Ollama-based Helm chart for M1 Mac instead?
