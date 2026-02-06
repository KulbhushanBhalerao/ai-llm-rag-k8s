# AI Workshop Helm Chart

This Helm chart deploys the AI Workshop LLM stack on Azure Kubernetes Service (AKS) with GPU support.

## Overview

Deploys two vLLM models on a single NVIDIA A100 GPU:
- **Chat Model:** GPT-OSS 20B (8-bit quantized, 16k context)
- **Embedding Model:** Nomic-Embed-Text-v1.5 for RAG

## Prerequisites

- Kubernetes cluster with GPU nodepool configured
- Helm 3.x installed
- kubectl configured to access the cluster
- GPU nodepool with `workload_type=gpu_inference` label and `sku=gpu:NoSchedule` taint

## Installation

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
