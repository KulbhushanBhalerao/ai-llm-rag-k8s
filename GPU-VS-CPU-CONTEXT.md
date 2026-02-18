# GPU vs CPU Deployment - Context and Decision

## Background

This project originally targeted **GPU-based deployments** using vLLM on Azure AKS with NVIDIA A100 GPUs for high-performance LLM inference. However, during implementation, we encountered a critical blocker that led to the development of a CPU-only alternative.

---

## The GPU Blocker

### What Happened

When attempting to deploy the GPU-based solution, we encountered:

**Issue:** Unable to provision VMs with GPU in Azure
- GPU quota limitations in the subscription
- GPU VM availability constraints in the target region
- Long lead times for GPU resource allocation
- High costs associated with GPU resources

### Impact

This blocker prevented the deployment of the original vLLM-based solution which required:
- NVIDIA A100 or similar GPU
- Specialized GPU nodepool with taints and labels
- GPU-specific node selectors: `workload_type=gpu_inference`
- GPU resource requests: `nvidia.com/gpu: 1`

---

## The Solution: CPU-Only Ollama

Instead of waiting for GPU resources, we implemented a **CPU-only alternative** using Ollama:

### Why Ollama?

1. **No GPU Required** - Runs on standard CPU VMs
2. **Significantly Lower Cost** - ~$0.30/hr vs $3.67/hr (GPU)
3. **Immediate Availability** - No waiting for GPU quota/resources
4. **Same API Compatibility** - OpenAI-compatible endpoints
5. **Good Performance** - Acceptable for moderate workloads
6. **Production Ready** - Proven in cloud environments

### Trade-offs

| Aspect | GPU (vLLM) | CPU (Ollama) | Impact |
|--------|------------|--------------|--------|
| **Model Size** | 20B parameters | 3B parameters | Smaller but still capable |
| **Inference Speed** | 50-80 tok/s | 10-25 tok/s | 2-5x slower but acceptable |
| **Cost** | $3.67/hour | $0.30/hour | 92% cost savings |
| **Availability** | ❌ Blocked | ✅ Available | Unblocking deployment |
| **Context Window** | 16k tokens | 4k tokens | Smaller but sufficient |

---

## Configuration Comparison

### GPU Configuration (values-aks.yaml)

**Target Platform:** Azure AKS with NVIDIA A100 GPU

```yaml
# Node scheduling for GPU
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
    memory: "64Gi"

# Large models
chatModel:
  enabled: true
  model: "gpt-oss-20b"
  gpuMemoryUtilization: "0.90"
  maxModelLen: "16384"

embeddingModel:
  enabled: true
  model: "nomic-ai/nomic-embed-text-v1.5"
  gpuMemoryUtilization: "0.05"
```

**Status:** ⚠️ **Blocked** - Cannot provision GPU VMs

---

### CPU Configuration (values-cpu-ollama.yaml)

**Target Platform:** Any Kubernetes cluster (no GPU required)

```yaml
# No GPU-specific scheduling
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

# Smaller, efficient models
models:
  chat:
    - "llama3.2:3b"
  embedding:
    - "nomic-embed-text"

# Disable vLLM models
chatModel:
  enabled: false
embeddingModel:
  enabled: false
```

**Status:** ✅ **Deployed and Working** - Running in `ai` namespace

---

## Why This Approach Works

### 1. **Removes Infrastructure Blockers**
- No dependency on GPU quotas or availability
- Can deploy on any standard Kubernetes cluster
- Works with existing node pools

### 2. **Maintains Core Functionality**
- Same OpenAI-compatible API
- Both chat and embedding models available
- Easy integration with applications
- Compatible with Open WebUI

### 3. **Better Economics**
```
GPU Cost:  $3.67/hour × 24 hours = $88.08/day
CPU Cost:  $0.30/hour × 24 hours = $7.20/day
Savings:   $80.88/day (92% reduction)
```

### 4. **Acceptable Performance**
While slower than GPU inference, CPU performance is:
- Good enough for development and testing
- Acceptable for moderate production workloads
- Can be scaled horizontally if needed

---

## Migration Path (When GPU Becomes Available)

If GPU resources become available in the future, you can easily switch:

### Step 1: Verify GPU Availability
```bash
# Check GPU nodes
kubectl get nodes -l workload_type=gpu_inference

# Verify GPU resources
kubectl describe node <gpu-node-name> | grep nvidia.com/gpu
```

### Step 2: Deploy GPU Configuration
```bash
# Deploy vLLM with GPU
helm upgrade ai-workshop ./helm/ai-workshop \
  -f ./helm/ai-workshop/values-aks.yaml \
  --namespace ai
```

### Step 3: Update Application Endpoints
The API endpoints remain the same, only internal model changes:
- Service name stays the same
- Port configuration unchanged
- API compatibility maintained

---

## Current Deployment Architecture

### What's Running Now

```
┌─────────────────────────────────────────────┐
│    Kubernetes Cluster (ai namespace)        │
│                                             │
│  ┌──────────────┐      ┌──────────────┐   │
│  │  Open WebUI  │─────▶│   Ollama     │   │
│  │              │      │              │   │
│  └──────────────┘      │ CPU-ONLY     │   │
│                        │              │   │
│  ┌──────────────┐      │ llama3.2:3b  │   │
│  │ Applications │─────▶│ nomic-embed  │   │
│  └──────────────┘      │              │   │
│                        └──────────────┘   │
│                                             │
│  Standard Node Pool (No GPU)                │
│  ✅ Available                               │
│  ✅ Cost-effective                          │
│  ✅ Production-ready                        │
└─────────────────────────────────────────────┘
```

### Benefits Realized

✅ **Unblocked Deployment** - No longer waiting for GPU resources  
✅ **Cost Savings** - 92% reduction in infrastructure costs  
✅ **Immediate Availability** - Deployed and working today  
✅ **Same Developer Experience** - OpenAI-compatible API  
✅ **Future Flexibility** - Can migrate to GPU when available  

---

## Configuration Files Overview

| File | Purpose | Status | GPU Required |
|------|---------|--------|--------------|
| `values.yaml` | Base GPU config | Default | ✅ Yes |
| `values-aks.yaml` | Production GPU (AKS) | ⚠️ Blocked | ✅ Yes |
| `values-cpu-ollama.yaml` | **CPU-only Ollama** | **✅ Working** | **❌ No** |
| `values-ollama-m1.yaml` | M1 Mac local dev | ✅ Working | ❌ No |
| `values-normal-nodepool.yaml` | CPU vLLM (experimental) | ⚠️ Not recommended | ❌ No |

---

## Lessons Learned

### 1. **Always Have a Fallback Plan**
GPU resources can have availability issues. Having a CPU-only alternative prevents project delays.

### 2. **Cost vs Performance**
For many use cases, the cost savings of CPU deployment outweigh the performance difference.

### 3. **Model Selection Matters**
Smaller models (3B parameters) on CPU can be more cost-effective than large models (20B) on GPU.

### 4. **Infrastructure Flexibility**
Designing for multiple deployment targets (GPU/CPU) provides better resilience.

---

## Recommendations

### Use CPU-Only Ollama When:
- ✅ GPU resources unavailable or quota limited
- ✅ Cost is a primary concern
- ✅ Performance requirements are moderate
- ✅ Development or testing environment
- ✅ Need immediate deployment

### Wait for GPU (vLLM) When:
- ⏳ Need maximum performance (high throughput)
- ⏳ Require large models (20B+ parameters)
- ⏳ Large context windows essential (16k+ tokens)
- ⏳ Budget available for GPU costs
- ⏳ GPU resources guaranteed

---

## Current Status Summary

| Component | Status | Details |
|-----------|--------|---------|
| **GPU Deployment** | ⚠️ Blocked | Cannot provision GPU VMs |
| **CPU Deployment** | ✅ Active | Running in `ai` namespace |
| **Models** | ✅ Loaded | llama3.2:3b + nomic-embed-text |
| **API** | ✅ Working | OpenAI-compatible endpoints |
| **Integration** | ✅ Ready | Compatible with Open WebUI |
| **Cost** | ✅ Optimized | ~92% cheaper than GPU |

---

## Conclusion

The move from GPU to CPU-only Ollama was a **pragmatic solution** to infrastructure constraints. While it involves trade-offs in model size and performance, it successfully:

1. **Unblocks the project** - No longer dependent on GPU availability
2. **Reduces costs dramatically** - 92% cost savings
3. **Maintains functionality** - Same API, same integration
4. **Provides flexibility** - Can migrate to GPU when available

This approach demonstrates that **production-ready LLM deployments don't always require GPUs** - CPU-based solutions can be viable, especially when considering cost and availability constraints.
