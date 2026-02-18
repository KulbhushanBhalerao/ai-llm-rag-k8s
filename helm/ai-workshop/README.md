# AI Workshop Helm Chart

This Helm chart deploys the AI Workshop LLM stack on Kubernetes with multiple deployment options:
- **GPU-based (vLLM):** High-performance inference with NVIDIA GPUs
- **CPU-based (Ollama):** No GPU required, cost-effective deployment
- **M1 Mac (Ollama):** Local development with Metal acceleration

## Overview

### GPU Deployment (vLLM on NVIDIA A100)
Deploys two vLLM models on a single NVIDIA A100 GPU:
- **Chat Model:** GPT-OSS 20B (8-bit quantized, 16k context)
- **Embedding Model:** Nomic-Embed-Text-v1.5 for RAG

### CPU Deployment (Ollama - No GPU Required) 🆕
Deploys Ollama with CPU-only inference:
- **Chat Model:** Llama 3.2 (3B parameters)
- **Embedding Model:** Nomic-Embed-Text (768-dim vectors for RAG)
- **Platform:** Any Kubernetes cluster
- **Resources:** 2-4 CPU cores, 4-8 GiB RAM

## Prerequisites

### For GPU Deployment (vLLM)
- Kubernetes cluster with GPU nodepool configured
- Helm 3.x installed
- kubectl configured to access the cluster
- GPU nodepool with `workload_type=gpu_inference` label and `sku=gpu:NoSchedule` taint

### For CPU Deployment (Ollama)
- Any Kubernetes cluster (no GPU required)
- Helm 3.x installed
- kubectl configured to access the cluster

## Installation

### CPU-Only Deployment (No GPU Required) 🆕

```bash
# Deploy Ollama with CPU inference
helm install ai-workshop . \
  -f values-cpu-ollama.yaml \
  --namespace ai \
  --create-namespace

# Verify deployment
kubectl get pods -n ai -l app.kubernetes.io/component=ollama-server

# Check models
kubectl exec -n ai deployment/ai-workshop-ollama -- ollama list
```

📚 **[Complete CPU Deployment Guide](../../OLLAMA-DEPLOYMENT-GUIDE.md)**

### Install with default values

```bash
helm install ai-workshop ./helm/ai-workshop
```

### Install with AKS-specific values

```bash
helm install ai-workshop ./helm/ai-workshop -f ./helm/ai-workshop/values-aks.yaml
```

### Install with custom release name and namespace

```bash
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

#### vLLM Deployment
```bash
# Check pod status
kubectl get pods -l app=ai-inference

# Check service
kubectl get svc ai-workshop

# View logs
kubectl logs -l app=ai-inference -c vllm-chat
kubectl logs -l app=ai-inference -c vllm-embed
```

#### Ollama Deployment
```bash
# Check pod status
kubectl get pods -n ai -l app.kubernetes.io/component=ollama-server

# Check service
kubectl get svc -n ai ai-workshop-ollama

# List models
kubectl exec -n ai deployment/ai-workshop-ollama -- ollama list

# Test chat model
kubectl exec -n ai deployment/ai-workshop-ollama -- \
  ollama run llama3.2:3b "Hello, world!"

# View logs
kubectl logs -n ai -l app.kubernetes.io/component=ollama-server -c ollama
```

## Configuration Values Files

| Values File | Description | Platform |
|-------------|-------------|----------|
| `values.yaml` | Base configuration (GPU) | Any K8s with NVIDIA GPU |
| `values-aks.yaml` | Production AKS (GPU) | Azure AKS with A100 |
| `values-cpu-ollama.yaml` | **CPU-only Ollama** | **Any K8s (no GPU)** |
| `values-ollama-m1.yaml` | Local M1 development | M1 Mac + Minikube |
| `values-normal-nodepool.yaml` | CPU testing (vLLM) | Not recommended |

## Uninstallation

```bash
helm uninstall ai-workshop
```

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
