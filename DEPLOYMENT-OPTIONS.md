# Deployment Options Comparison

This guide helps you choose the right deployment configuration for your use case.

> **📖 Context:** This project originally targeted GPU-based deployments but encountered GPU VM provisioning blockers (quota/availability issues). The CPU-only Ollama option was developed as a pragmatic solution. See [GPU vs CPU Context](GPU-VS-CPU-CONTEXT.md) for the full story of why we moved to CPU-only deployment.

## Decision Tree

```
Are you deploying to production?
├── YES → Do you have GPU resources?
│   ├── YES → Use vLLM on Azure AKS (values-aks.yaml)
│   └── NO → Use Ollama CPU-only (values-cpu-ollama.yaml) 🆕
└── NO → Are you using M1 Mac for local testing?
    ├── YES → Use Ollama (values-ollama-m1.yaml) ✅ RECOMMENDED
    └── NO → Do you have NVIDIA GPU locally?
        ├── YES → Use vLLM (values.yaml)
        └── NO → Use Ollama CPU-only (values-cpu-ollama.yaml) 🆕
```

## Detailed Comparison

### 1. Ollama on M1 Mac (Local Development) ⭐ RECOMMENDED FOR M1

**Values File:** `values-ollama-m1.yaml`  
**Script:** `./deploy-ollama-m1.sh`  
**Documentation:** [OLLAMA-M1-MAC.md](OLLAMA-M1-MAC.md)

| Aspect | Details |
|--------|---------|
| **Platform** | Apple Silicon (M1/M2/M3) + Minikube |
| **GPU** | Metal (automatic acceleration) |
| **Setup Time** | 5-10 minutes |
| **Models** | llama3.2:3b (2GB), nomic-embed-text (274MB) |
| **Download Size** | ~2.3GB |
| **Performance** | Excellent for local dev |
| **Cost** | Free (local) |
| **Best For** | Local development, testing, learning |
| **Limitations** | Smaller models, not production-ready |

**Pros:**
- ✅ Native M1 support with Metal GPU
- ✅ Easy setup with automated script
- ✅ OpenAI-compatible API
- ✅ No cloud costs
- ✅ Perfect for development and testing

**Cons:**
- ❌ Smaller models than production
- ❌ Not suitable for high load
- ❌ Requires local resources

**Quick Start:**
```bash
./deploy-ollama-m1.sh
```

---

### 2. Ollama on Kubernetes (CPU-Only) 🆕 NO GPU REQUIRED

**Values File:** `values-cpu-ollama.yaml`  
**Documentation:** [OLLAMA-DEPLOYMENT-GUIDE.md](OLLAMA-DEPLOYMENT-GUIDE.md)

> **💡 Why This Exists:** This deployment option was created when we encountered GPU VM provisioning blockers. It provides a production-ready alternative without GPU dependencies. See [GPU vs CPU Context](GPU-VS-CPU-CONTEXT.md) for the full story.

| Aspect | Details |
|--------|---------|
| **Platform** | Any Kubernetes cluster (AKS, EKS, GKE, on-prem) |
| **GPU** | None - Pure CPU inference |
| **Setup Time** | 5-10 minutes |
| **Models** | llama3.2:3b (2GB), nomic-embed-text (274MB) |
| **Download Size** | ~2.3GB |
| **Performance** | Good for moderate workloads |
| **Cost** | Low (standard VM pricing, no GPU) - **~$0.30/hr vs $3.67/hr** |
| **Best For** | Cost-effective deployment, no GPU available, **unblocking GPU constraints** |
| **Limitations** | Slower than GPU inference |

**Pros:**
- ✅ No GPU required - deploy anywhere
- ✅ Significantly lower cost than GPU VMs (92% savings)
- ✅ OpenAI-compatible API
- ✅ Same models as M1 deployment
- ✅ Works on any Kubernetes cluster
- ✅ Easy integration with existing services
- ✅ **Unblocks GPU availability issues**

**Cons:**
- ❌ Slower inference than GPU deployments
- ❌ Smaller models than vLLM/A100
- ❌ Not optimal for high-concurrency scenarios

**Quick Start:**
```bash
helm install ai-workshop ./helm/ai-workshop \
  -f ./helm/ai-workshop/values-cpu-ollama.yaml \
  -n ai --create-namespace

# Verify
kubectl get pods -n ai -l app.kubernetes.io/component=ollama-server
kubectl exec -n ai deployment/ai-workshop-ollama -- ollama list
```

**Integration Example:**
```python
import requests

# From within cluster
OLLAMA_URL = "http://ai-workshop-ollama.ai.svc.cluster.local"

# Get embeddings
response = requests.post(f"{OLLAMA_URL}/api/embeddings", json={
    "model": "nomic-embed-text",
    "prompt": "Your text here"
})
embeddings = response.json()["embedding"]  # 768-dimensional vector
```

---

### 3. vLLM on Azure AKS (Production) 🚀 RECOMMENDED FOR PRODUCTION

**Values File:** `values-aks.yaml`  
**Documentation:** [DEPLOYMENT.md](helm/ai-workshop/DEPLOYMENT.md)

> **⚠️ Note:** This deployment option requires GPU resources. During our implementation, we encountered GPU VM provisioning issues (quota/availability constraints) which led to the development of the CPU-only alternative. See [GPU vs CPU Context](GPU-VS-CPU-CONTEXT.md).

| Aspect | Details |
|--------|---------|
| **Platform** | Azure AKS with NVIDIA A100 GPU |
| **GPU** | NVIDIA A100 80GB (CUDA) |
| **Setup Time** | 15-20 minutes (first run) |
| **Models** | gpt-oss-20b (quantized), nomic-embed-text-v1.5 |
| **Model Size** | ~40GB total |
| **Performance** | Excellent for production |
| **Cost** | $3.67/hour (~$15 for 4-hour workshop) |
| **Best For** | Production, workshops, high performance |
| **Limitations** | Requires NVIDIA GPU, cloud costs, **may have availability constraints** |

**Pros:**
- ✅ Large models (20B parameters)
- ✅ High performance inference
- ✅ Handles multiple concurrent users
- ✅ Production-ready
- ✅ 16k context window

**Cons:**
- ❌ Requires cloud resources ($$$)
- ❌ Complex GPU setup
- ❌ NVIDIA GPU required
- ⚠️ **May encounter GPU quota/availability issues**

**Quick Start:**
```bash
helm install ai-workshop ./helm/ai-workshop \
  -f ./helm/ai-workshop/values-aks.yaml \
  -n ai --create-namespace
```

---

### 4. vLLM on M1 Mac (CPU) ⚠️ NOT RECOMMENDED

**Values File:** `values-m1-mac.yaml`  
**Documentation:** [TESTING-M1-MAC.md](TESTING-M1-MAC.md)

| Aspect | Details |
|--------|---------|
| **Platform** | M1 Mac + Minikube (CPU-only) |
| **GPU** | None (vLLM can't use Metal) |
| **Status** | ⚠️ Experimental / Will likely fail |
| **Best For** | Nothing - use Ollama instead |

**Why Not Use This:**
- ❌ vLLM requires NVIDIA CUDA GPUs
- ❌ Won't work on M1's Metal GPU
- ❌ CPU-only mode is extremely slow
- ❌ Will crash or timeout

**Alternative:** Use `values-ollama-m1.yaml` instead!

---

### 5. vLLM on Generic K8s (Custom)

**Values File:** `values.yaml`  
**Documentation:** [README.md](README.md)

| Aspect | Details |
|--------|---------|
| **Platform** | Any Kubernetes with NVIDIA GPU |
| **GPU** | NVIDIA GPU (CUDA support required) |
| **Setup** | Manual configuration needed |
| **Best For** | Custom K8s clusters with GPU nodes |

**Quick Start:**
```bash
helm install ai-workshop ./helm/ai-workshop
```

---

## Use Case Matrix

| Use Case | Recommended Option | Values File |
|----------|-------------------|-------------|
| **Local M1 Development** | Ollama | `values-ollama-m1.yaml` |
| **Cloud without GPU** | Ollama CPU | `values-cpu-ollama.yaml` |
| **Production Deployment** | vLLM on AKS | `values-aks.yaml` |
| **Workshop/Demo** | vLLM on AKS | `values-aks.yaml` |
| **Testing on M1** | Ollama | `values-ollama-m1.yaml` |
| **Custom K8s + NVIDIA** | vLLM Custom | `values.yaml` |
| **Learning/Experimenting** | Ollama | `values-ollama-m1.yaml` |
| **High Performance** | vLLM on AKS | `values-aks.yaml` |
| **Cost-Free Testing** | Ollama | `values-ollama-m1.yaml` |
| **Budget-Conscious Cloud** | Ollama CPU | `values-cpu-ollama.yaml` |
| **No GPU Available** | Ollama CPU | `values-cpu-ollama.yaml` |

## Model Comparison

### Chat Models

| Model | Platform | Size | Context | Speed | Use Case |
|-------|----------|------|---------|-------|----------|
| gpt-oss-20b | vLLM/A100 | ~40GB | 16k | Fast | Production |
| llama3.1:8b | Ollama/M1 | 4.7GB | 8k | Medium | Dev/Testing |
| llama3.2:3b | Ollama/M1 | 2GB | 4k | Fast | Dev/Testing |
| llama3.2:1b | Ollama/M1 | 1.3GB | 2k | Very Fast | Quick Testing |

### Embedding Models

| Model | Platform | Size | Dimensions | Use Case |
|-------|----------|------|------------|----------|
| nomic-embed-text-v1.5 | vLLM | ~4GB | 768 | Production RAG |
| nomic-embed-text | Ollama | 274MB | 768 | Dev/Testing RAG |

## Cost Analysis

### Ollama (M1 Mac - Local)
- **Setup:** Free
- **Running:** Free (uses local resources)
- **Storage:** Free (ephemeral or local disk)
- **Total:** $0

### Ollama (Kubernetes CPU-Only)
- **Compute:** ~$0.20-0.40/hour (standard 4-core VM)
- **Storage:** Ephemeral (included) or ~$1/month for 10GB
- **Total:** ~$150-300/month (if running 24/7)
- **Note:** Much cheaper than GPU VMs

### vLLM (Azure AKS)
- **Compute:** $3.67/hour (A100 GPU)
- **4-Hour Workshop:** ~$15
- **8-Hour Day:** ~$30
- **Storage (Optional):** $5/month for 64GB disk
- **Note:** Stop when not in use (scale to 0)

## Feature Comparison

| Feature | Ollama (M1) | Ollama (CPU) | vLLM (AKS) |
|---------|-------------|--------------|------------|
| OpenAI API | ✅ | ✅ | ✅ |
| Streaming | ✅ | ✅ | ✅ |
| Embeddings | ✅ | ✅ | ✅ |
| Function Calling | ❌ | ❌ | ✅ |
| Large Context | ❌ (max 4k) | ❌ (max 4k) | ✅ (16k) |
| Multi-GPU | ❌ | ❌ | ✅ |
| Quantization | Auto | Auto | Manual |
| Setup Complexity | Easy | Easy | Medium |
| Cloud Native | ❌ | ✅ | ✅ |
| GPU Required | ❌ | ❌ | ✅ |

## Performance Benchmarks (Approximate)

### Inference Speed (tokens/second)

| Model | Platform | Speed |
|-------|----------|-------|
| gpt-oss-20b | A100 GPU | ~50-80 tok/s |
| llama3.2:3b | M1 Max | ~20-40 tok/s |
| llama3.2:3b | CPU (4 cores) | ~10-25 tok/s |
| llama3.2:1b | M1 Max | ~40-80 tok/s |

### Startup Time

| Platform | First Start | Subsequent |
|----------|-------------|------------|
| Ollama (ephemeral) | 3-5 min | 3-5 min |
| Ollama (persistent) | 3-5 min | 30 sec |
| vLLM (ephemeral) | 3-4 min | 3-4 min |
| vLLM (persistent) | 3-4 min | 1 min |

## Recommendations by Role

### Developer
→ **Ollama on M1 Mac** (`values-ollama-m1.yaml`)
- Fast iteration
- No cloud costs
- Good enough for testing
- Easy setup

### DevOps Engineer
→ **vLLM on AKS** (`values-aks.yaml`) or **Ollama CPU** (`values-cpu-ollama.yaml`)
- vLLM for production-ready, high-performance
- Ollama CPU for cost-effective, no GPU
- Both are scalable and cloud-native
- Infrastructure as Code

### Platform Engineer (No GPU Budget)
→ **Ollama CPU** (`values-cpu-ollama.yaml`)
- Deploy on standard compute
- No GPU costs
- Good for internal tools
- Easy to integrate

### Data Scientist
→ **Both:**
- Ollama for experimentation
- vLLM for model evaluation

### Workshop Instructor
→ **vLLM on AKS** (`values-aks.yaml`)
- Handles multiple users
- Consistent performance
- Large models available

### Student/Learner
→ **Ollama on M1 Mac** (`values-ollama-m1.yaml`)
- Free
- Easy to use
- Good learning platform

## Migration Path

### Development → Production

1. **Start with Ollama locally**
   ```bash
   ./deploy-ollama-m1.sh
   ```

2. **Test your application**
   - Integrate via OpenAI-compatible API
   - Test embeddings and chat
   - Validate RAG pipeline

3. **Deploy to AKS for production**
   ```bash
   helm install ai-workshop ./helm/ai-workshop \
     -f ./helm/ai-workshop/values-aks.yaml \
     -n ai --create-namespace
   ```

4. **Update your application config**
   - Change base URL from Minikube IP to AKS service
   - Update model names if needed
   - Test in production environment

## Quick Decision Checklist

**Use Ollama on M1 Mac if:**
- ✅ You have an M1/M2/M3 Mac
- ✅ You want free local testing
- ✅ You're learning or experimenting
- ✅ You don't need huge models
- ✅ You prefer simple setup

**Use Ollama CPU (Kubernetes) if:**
- ✅ You need cloud deployment
- ✅ No GPU resources available
- ✅ Budget constrained
- ✅ Moderate performance acceptable
- ✅ Want easy integration with K8s services

**Use vLLM on AKS if:**
- ✅ You need production deployment
- ✅ You require large models (20B+)
- ✅ You have budget for cloud resources
- ✅ You need high performance
- ✅ You're running a workshop/demo

---

**Still unsure?** 

- **No GPU?** Start with Ollama CPU on Kubernetes
- **Have M1 Mac?** Start with Ollama locally - it's free, easy, and great for learning!
- **Need performance?** Go with vLLM on AKS

```bash
# For M1 Mac
./deploy-ollama-m1.sh

# For any Kubernetes cluster (no GPU)
helm install ai-workshop ./helm/ai-workshop \
  -f ./helm/ai-workshop/values-cpu-ollama.yaml \
  -n ai --create-namespace
```
