# AI Workshop Helm Chart

This Helm chart deploys AI LLM inference on Kubernetes with support for both cloud GPU deployments and local M1 Mac development.

## Overview

### Production (Azure AKS with NVIDIA A100 GPU)
Deploys two vLLM models on a single NVIDIA A100 GPU:
- **Chat Model:** GPT-OSS 20B (8-bit quantized, 16k context)
- **Embedding Model:** Nomic-Embed-Text-v1.5 for RAG

**Note:** This deployment option requires GPU resources which may have availability or quota limitations. See [GPU vs CPU Context](GPU-VS-CPU-CONTEXT.md) for details on GPU resource constraints.

### Kubernetes CPU-Only (Ollama)
**NEW:** Cloud-native Ollama deployment without GPU requirements:
- **Chat Model:** Llama 3.2 (3B parameters, CPU inference)
- **Embedding Model:** Nomic-Embed-Text (768-dim vectors for RAG)
- **Platform:** Any Kubernetes cluster (no GPU required)
- **Resources:** 2-4 CPU cores, 4-8 GiB RAM

**Why CPU-Only?** This option was developed as a solution when GPU VM provisioning was blocked due to quota/availability constraints. It provides 92% cost savings while maintaining OpenAI-compatible API functionality. See [GPU vs CPU Context](GPU-VS-CPU-CONTEXT.md) for the full story.

### Local Development (M1 Mac with Minikube)
Deploys Ollama with Apple Metal GPU acceleration:
- **Chat Model:** Llama 3.2 (3B parameters, optimized for M1)
- **Embedding Model:** Nomic-Embed-Text for RAG

## Prerequisites

### For AKS Deployment
- Kubernetes cluster with GPU nodepool configured
- Helm 3.x installed
- kubectl configured to access the cluster
- GPU nodepool with `workload_type=gpu_inference` label and `sku=gpu:NoSchedule` taint

### For M1 Mac Development
- Minikube installed
- Helm 3.x installed
- kubectl installed
- 8GB+ RAM available

## Installation

### Quick Start: CPU-Only Ollama (No GPU Required)

```bash
# Deploy to any Kubernetes cluster
helm install ai-workshop ./helm/ai-workshop \
  -f ./helm/ai-workshop/values-cpu-ollama.yaml \
  --namespace ai \
  --create-namespace

# Verify deployment
kubectl get pods -n ai -l app.kubernetes.io/component=ollama-server
kubectl exec -n ai deployment/ai-workshop-ollama -- ollama list
```

📚 **[Complete Ollama Deployment Guide →](OLLAMA-DEPLOYMENT-GUIDE.md)**

### Quick Start: M1 Mac (Ollama)

```bash
# Automated deployment
./deploy-ollama-m1.sh

# Or manually
minikube start --cpus=4 --memory=8192
helm install ai-workshop ./helm/ai-workshop \
  -f ./helm/ai-workshop/values-ollama-m1.yaml \
  --namespace ai \
  --create-namespace
```

📚 **[Complete M1 Mac Guide →](OLLAMA-M1-MAC.md)**

### Production: Azure AKS (vLLM)

```bash
# Install with AKS GPU configuration
helm install ai-workshop ./helm/ai-workshop \
  -f ./helm/ai-workshop/values-aks.yaml \
  --namespace ai \
  --create-namespace
```

### Custom Installation

```bash
# Install with default values
helm install ai-workshop ./helm/ai-workshop

# Install with custom release name and namespace
helm install my-workshop ./helm/ai-workshop \
  -f ./helm/ai-workshop/values-aks.yaml \
  --namespace ai-workshop \
  --create-namespace
```

## Configuration

The following table lists the configurable parameters and their default values.

| Parameter | Description | Default |
|-----------|-------------|---------|
| `replicaCount` | Number of pod replicas | `1` |
| `chatModel.enabled` | Enable chat model container | `true` |
| `chatModel.model` | Chat model name | `gpt-oss-20b` |
| `chatModel.gpuMemoryUtilization` | GPU memory % for chat | `0.90` |
| `embeddingModel.enabled` | Enable embedding model container | `true` |
| `embeddingModel.model` | Embedding model name | `nomic-ai/nomic-embed-text-v1.5` |
| `embeddingModel.gpuMemoryUtilization` | GPU memory % for embeddings | `0.05` |
| `service.type` | Kubernetes service type | `ClusterIP` |
| `storage.ephemeral.enabled` | Use ephemeral storage | `true` |
| `storage.persistentVolume.enabled` | Use persistent volume | `false` |

## Usage

### Scale to start workshop

```bash
helm upgrade ai-workshop ./helm/ai-workshop \
  -f ./helm/ai-workshop/values-aks.yaml \
  --set replicaCount=1
```

### Scale to stop billing

```bash
helm upgrade ai-workshop ./helm/ai-workshop \
  -f ./helm/ai-workshop/values-aks.yaml \
  --set replicaCount=0
```

### Port-forward for access

```bash
kubectl port-forward svc/ai-workshop 8080:80 8081:81
```

### Verify deployment

```bash
# Check pod status
kubectl get pods -l app=ai-inference

# Check service
kubectl get svc ai-workshop

# View logs
kubectl logs -l app=ai-inference -c vllm-chat
kubectl logs -l app=ai-inference -c vllm-embed
```

## Uninstallation

```bash
helm uninstall ai-workshop -n ai
```

## Documentation

- **[🚀 Deployment Options Comparison](DEPLOYMENT-OPTIONS.md)** - Choose the right deployment for your use case
- **[⚡ GPU vs CPU Context](GPU-VS-CPU-CONTEXT.md)** - **Why we moved to CPU-only** (GPU availability blockers)
- **[🐳 Ollama CPU Deployment Guide](OLLAMA-DEPLOYMENT-GUIDE.md)** - **NEW:** Deploy Ollama without GPU on any K8s cluster
- **[⚡ Ollama Quick Start](QUICKSTART-OLLAMA.md)** - Quick reference for M1 Mac deployment
- **[📖 M1 Mac / Ollama Guide](OLLAMA-M1-MAC.md)** - Complete guide for local development with Ollama
- **[🧪 M1 Mac Testing Guide](TESTING-M1-MAC.md)** - Testing with vLLM on M1 (limitations apply)
- **[🏗️ Deployment Guide](helm/ai-workshop/DEPLOYMENT.md)** - Production deployment details
- **[⚙️ LLM Configuration](AI-WORKSHOP-LLM-CONFIGURATION.md)** - Model configuration and cost analysis

## Quick Comparisons

### Ollama vs vLLM

| Feature | Ollama (M1 Mac) | vLLM (NVIDIA GPU) |
|---------|----------------|-------------------|
| Platform | Apple Silicon | NVIDIA CUDA |
| GPU Support | Metal (Auto) | CUDA Required |
| Model Size | 1-8GB optimal | 20GB+ supported |
| Setup | Simple | Complex |
| Best For | Local dev/testing | Production inference |
| Performance | Excellent on M1 | Excellent on A100 |

### Available Values Files

| File | Purpose | Platform |
|------|---------|----------|
| `values.yaml` | Base configuration | Any K8s with GPU |
| `values-aks.yaml` | Production AKS | Azure NVIDIA GPU |
| `values-cpu-ollama.yaml` | **CPU-only Ollama** | **Any K8s (no GPU)** |
| `values-ollama-m1.yaml` | **Local M1 development** | **M1 Mac + Minikube** |
| `values-m1-mac.yaml` | vLLM testing (limited) | M1 Mac CPU-only |
| `values-normal-nodepool.yaml` | CPU testing (not recommended) | Any K8s |

## Values Files

- `values.yaml` - Default configuration for any Kubernetes cluster
- `values-aks.yaml` - Optimized for dp1-aks-aauk-kul cluster in kul-atsbnl resource group

## Upgrading

```bash
helm upgrade ai-workshop ./helm/ai-workshop \
  -f ./helm/ai-workshop/values-aks.yaml
```

## Troubleshooting

### Pods stuck in Pending
- Check if GPU nodepool is available: `kubectl get nodes -l agentpool=gpupool`
- Verify node labels and taints match the values

### Models not downloading
- Check container logs: `kubectl logs -l app=ai-inference -c vllm-chat`
- Verify network connectivity to HuggingFace

### Out of GPU memory
- Adjust `gpuMemoryUtilization` values in values.yaml
- Ensure total utilization doesn't exceed 100%

## Support

For issues and questions, please refer to the main documentation in the repository.
