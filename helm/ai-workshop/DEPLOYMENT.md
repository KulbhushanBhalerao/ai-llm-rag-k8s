# AI Workshop Deployment Guide

This Helm chart deploys AI models (chat and embedding) using vLLM on AKS.

## Deployment Architecture

The chart now uses **separated deployments** for each model:
- `ai-chat-deployment.yaml` - Chat model deployment (ai-chat-model)
- `ai-embedding-deployment.yaml` - Embedding model deployment (ai-embedding-model)
- `ai-chat-service.yaml` - Service for chat model on port 80
- `ai-embedding-service.yaml` - Service for embedding model on port 81

## Prerequisites

**GPU Nodepool Required**: vLLM requires GPU nodes to run. Ensure you have a GPU nodepool with:
- Node label: `workload_type=gpu_inference`
- Taint: `sku=gpu:NoSchedule`
- GPU resource: `nvidia.com/gpu`

## Deployment Options

### Option 1: Deploy on GPU Nodepool (Recommended)

Use the default values or AKS-specific values:

```bash
# Using default GPU settings
helm install ai-workshop ./helm/ai-workshop -n ai --create-namespace

# Using AKS-specific settings
helm install ai-workshop ./helm/ai-workshop -f ./helm/ai-workshop/values-aks.yaml -n ai --create-namespace
```

### Option 2: Deploy on Normal Nodepool (Not Supported)

vLLM does **not work on CPU-only nodes**. The `values-normal-nodepool.yaml` file was created for testing but will result in CrashLoopBackOff errors.

For CPU deployment, consider alternatives:
- Ollama with CPU support
- sentence-transformers for embeddings
- llama.cpp for chat models

## Configuration Files

- **values.yaml** - Base configuration with GPU settings
- **values-aks.yaml** - Production AKS configuration with GPU
- **values-normal-nodepool.yaml** - CPU configuration (not functional with vLLM)

## Model Configuration

### Chat Model (ai-chat-model)
- Model: `gpt-oss-20b`
- Port: 8000 (exposed as port 80 on service)
- GPU Memory: 90% (~72GB on A100)
- Context: 16k tokens

### Embedding Model (ai-embedding-model)
- Model: `nomic-ai/nomic-embed-text-v1.5`
- Port: 8001 (exposed as port 81 on service)
- GPU Memory: 5% (~4GB on A100)
- Context: 8k tokens

## Enable/Disable Models

Edit values file to enable/disable specific models:

```yaml
chatModel:
  enabled: true  # Set to false to disable chat model

embeddingModel:
  enabled: true  # Set to false to disable embedding model
```

## Deployment Commands

```bash
# Install
helm install ai-workshop ./helm/ai-workshop -f ./helm/ai-workshop/values-aks.yaml -n ai

# Upgrade
helm upgrade ai-workshop ./helm/ai-workshop -f ./helm/ai-workshop/values-aks.yaml -n ai

# Uninstall
helm uninstall ai-workshop -n ai

# Check status
kubectl get pods -n ai -l app.kubernetes.io/name=ai-workshop
kubectl get svc -n ai -l app.kubernetes.io/name=ai-workshop
```

## Services

When deployed, you'll have:
- `ai-workshop-chat` - ClusterIP service on port 80
- `ai-workshop-embedding` - ClusterIP service on port 81

## Storage

Uses ephemeral storage by default (models downloaded on each pod start). For persistent storage, update:

```yaml
storage:
  ephemeral:
    enabled: false
  persistentVolume:
    enabled: true
    size: 64Gi
    storageClass: "managed-premium"
```

## Next Steps

1. Provision GPU nodepool in AKS
2. Deploy using: `helm install ai-workshop ./helm/ai-workshop -f ./helm/ai-workshop/values-aks.yaml -n ai`
3. Verify pods are running: `kubectl get pods -n ai`
4. Access services via ClusterIP or configure ingress
