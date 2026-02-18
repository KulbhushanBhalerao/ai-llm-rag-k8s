# Quick Reference - GPU vs CPU Configurations

## Configuration Files Quick Comparison

### GPU Configuration (Blocked ⚠️)

**File:** `values-aks.yaml`

```yaml
# GPU-specific node scheduling
nodeSelector:
  workload_type: gpu_inference

tolerations:
  - key: "sku"
    operator: "Equal"
    value: "gpu"
    effect: "NoSchedule"

# GPU resource requirement
resources:
  limits:
    nvidia.com/gpu: 1

# vLLM deployment
chatModel:
  enabled: true
  model: "gpt-oss-20b"

embeddingModel:
  enabled: true
  model: "nomic-ai/nomic-embed-text-v1.5"
```

**Status:** ❌ Cannot deploy due to GPU VM provisioning issues

---

### CPU Configuration (Working ✅)

**File:** `values-cpu-ollama.yaml`

```yaml
# No GPU requirements
nodeSelector: null
tolerations: []
affinity: null

# CPU-only resources
ollama:
  enabled: true
  resources:
    requests:
      cpu: "2"
      memory: "4Gi"
    limits:
      cpu: "4"
      memory: "8Gi"

# Ollama models
models:
  chat:
    - "llama3.2:3b"
  embedding:
    - "nomic-embed-text"

# Disable vLLM
chatModel:
  enabled: false
embeddingModel:
  enabled: false
```

**Status:** ✅ Deployed and working in `ai` namespace

---

## Key Differences

| Aspect | GPU (values-aks.yaml) | CPU (values-cpu-ollama.yaml) |
|--------|----------------------|------------------------------|
| **Status** | ⚠️ Blocked | ✅ Working |
| **Node Selector** | `workload_type: gpu_inference` | `null` |
| **Tolerations** | GPU taint required | None |
| **Resource Limit** | `nvidia.com/gpu: 1` | CPU/Memory only |
| **Engine** | vLLM | Ollama |
| **Chat Model** | gpt-oss-20b (20B) | llama3.2:3b (3B) |
| **Embedding Model** | nomic-ai/nomic-embed-text-v1.5 | nomic-embed-text |
| **Cost** | $3.67/hour | $0.30/hour |
| **Availability** | Depends on GPU quota | Always available |

---

## When to Use Each

### Use GPU Configuration (`values-aks.yaml`)
- ✅ GPU resources available and allocated
- ✅ Need maximum performance
- ✅ Require 20B+ parameter models
- ✅ Large context windows (16k tokens)
- ✅ High concurrent user load

### Use CPU Configuration (`values-cpu-ollama.yaml`)
- ✅ GPU resources unavailable or blocked
- ✅ Cost is a concern (92% savings)
- ✅ Moderate performance acceptable
- ✅ 3B parameter models sufficient
- ✅ Standard Kubernetes cluster

---

## Deployment Commands

### GPU Deployment (when available)
```bash
helm install ai-workshop ./helm/ai-workshop \
  -f ./helm/ai-workshop/values-aks.yaml \
  --namespace ai \
  --create-namespace
```

### CPU Deployment (working now)
```bash
helm install ai-workshop ./helm/ai-workshop \
  -f ./helm/ai-workshop/values-cpu-ollama.yaml \
  --namespace ai \
  --create-namespace
```

---

## Current State

```
┌─────────────────────────────────────┐
│   Original Plan (GPU)               │
│   values-aks.yaml                   │
│   ❌ BLOCKED                        │
│   Cannot provision GPU VMs          │
└─────────────────────────────────────┘
              │
              │ Problem: GPU quota/availability
              ▼
┌─────────────────────────────────────┐
│   Solution (CPU)                    │
│   values-cpu-ollama.yaml            │
│   ✅ WORKING                        │
│   Deployed in 'ai' namespace        │
└─────────────────────────────────────┘
```

---

## See Also

- **[GPU-VS-CPU-CONTEXT.md](GPU-VS-CPU-CONTEXT.md)** - Full story and detailed comparison
- **[OLLAMA-DEPLOYMENT-GUIDE.md](OLLAMA-DEPLOYMENT-GUIDE.md)** - Complete deployment guide
- **[DEPLOYMENT-OPTIONS.md](DEPLOYMENT-OPTIONS.md)** - All deployment options
