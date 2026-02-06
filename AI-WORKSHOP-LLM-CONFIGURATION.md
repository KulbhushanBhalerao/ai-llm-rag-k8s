# AI Workshop LLM Configuration

## Scenario Overview

**Workshop Details:**
- **Students:** 12 participants
- **Chat Model:** gpt-oss-20b with 16k context
- **Embedding Model:** nomic-embed-text for RAG
- **GPU:** NVIDIA A100 (80GB)
- **Duration:** 4-hour workshop
- **Region:** West Europe
- **Resource Group:** kul-atsbnl
- **Cluster:** dp1-aks-aauk-kul
- **Namespace:** ai

## GPU Selection Rationale

For a 12-person workshop with large context requirements, we utilize the **Standard_NC24ads_A100_v4** (80GB A100). This ensures stability where smaller GPUs would crash due to memory constraints when handling:
- Large context windows (16k tokens)
- Multiple concurrent requests
- RAG operations with embedding models

## Cost Analysis

### Option A: Persistent Storage (Download Once)
**Best for daily use** - Fastest boot time

| Cost Component | Amount |
|----------------|--------|
| **Monthly Fixed Cost** | $5.00/month (64GB Managed Disk) |
| **Startup Cost** | ~1 minute (load from disk) |
| **Running Cost** | $3.67/hour |
| **4-Hour Workshop Total** | $14.74 + Monthly Fee |

**Pros:**
- Fastest startup (~1 minute)
- No repeated downloads
- Predictable boot time

**Cons:**
- Monthly storage costs even when not in use
- Best value only if used frequently (daily)

### Option B: Ephemeral Storage (Download Each Time)
**Best for occasional workshops** - No monthly fees

| Cost Component | Amount |
|----------------|--------|
| **Monthly Fixed Cost** | $0.00/month (Uses Free Temp Storage) |
| **Startup Cost** | ~3 minutes (download model on boot) |
| **Running Cost** | $3.67/hour |
| **4-Hour Workshop Total** | $14.86 |

**Pros:**
- No monthly storage costs
- Pay only when running
- Clean slate each boot

**Cons:**
- Slower startup (~3 minutes)
- Network dependency for model downloads
- Slightly higher workshop cost

### Recommendation

**This document assumes Option B** - download the model each time vLLM starts.

This is optimal for occasional workshops and testing scenarios where the ~2 minute additional startup time is acceptable compared to ongoing monthly storage costs.

## Model Deployment Architecture

This setup deploys two models on a single A100 GPU:

1. **Chat Model:** GPT-OSS 20B (8-bit quantized, 16k context) for text generation
2. **Embedding Model:** Nomic-Embed-Text-v1.5 for RAG/vector search

Both models share the GPU memory safely using vLLM's GPU utilization flags to prevent OOM (Out of Memory) errors.

### Memory Allocation Strategy

| Model | Memory Allocation | Purpose |
|-------|------------------|---------|
| GPT-OSS 20B (8-bit) | ~60GB | Chat/generation with 16k context |
| Nomic-Embed-Text | ~15GB | Embedding generation for RAG |
| System/Overhead | ~5GB | CUDA, vLLM runtime |

**Total:** ~80GB (fits within A100 80GB capacity)

## Prerequisites

Before proceeding with the deployment, ensure you have:

### 1. Azure CLI
```bash
# Check if Azure CLI is installed
az --version

# If not installed, install Azure CLI
# macOS
brew install azure-cli

# Login to Azure
az login

# Verify you're using the correct subscription
az account show
```

### 2. kubectl Configuration
```bash
# Configure kubectl to access your AKS cluster
az aks get-credentials \
  --resource-group kul-atsbnl \
  --cluster-name dp1-aks-aauk-kul

# Verify connectivity
kubectl get nodes
```

### 3. GPU Quota

Ensure you have quota for **24 vCPUs** of **Standard_NC24ads_A100_v4** in your Azure subscription.

**Check current quota:**
```bash
# Check quota in West Europe (your cluster region)
az vm list-usage \
  --location westeurope \
  --query "[?contains(name.value, 'NCADS_A100')]" \
  --output table

# Expected output:
# CurrentValue    Limit    LocalName
# --------------  -------  -----------------------------------
# 0               0        Standard NCADS_A100_v4 Family vCPUs
#
# ⚠️  You currently have 0 quota - request increase before deploying
```

**Request quota increase (REQUIRED):**
1. Navigate to [Azure Portal → Subscriptions → Usage + quotas](https://portal.azure.com/#view/Microsoft_Azure_Capacity/QuotaMenuBlade/~/myQuotas)
2. Filter by Location: **West Europe**
3. Search for "Standard NCADS_A100_v4 Family vCPUs"
4. Click "Request increase"
5. Request: **24 vCPUs** (minimum for 1 node)
6. Wait for approval (typically 1-3 business days)

**Current Status:** ⚠️ You have 0 quota - deployment will fail until approved

### 4. GPU Nodepool Setup

A dedicated GPU nodepool has been created for running GPU-intensive workloads such as LLM inference using NVIDIA A100 GPUs.

#### Cluster Information

- **Resource Group:** `kul-atsbnl`
- **Cluster Name:** `dp1-aks-aauk-kul`
- **Nodepool Name:** `gpupool`

#### Nodepool Configuration

The nodepool is configured with the following specifications:

| Parameter | Value | Description |
|-----------|-------|-------------|
| VM Size | Standard_NC24ads_A100_v4 | Azure VM with NVIDIA A100 GPU |
| Initial Node Count | 0 | Starts with no nodes to save costs |
| Minimum Count | 0 | Can scale down to zero nodes |
| Maximum Count | 1 | Can scale up to 1 node maximum |
| Autoscaling | Enabled | Automatically scales based on workload |
| Mode | User | User nodepool (not system) |
| Node Labels | workload_type=gpu_inference | Used for pod scheduling |
| Node Taints | sku=gpu:NoSchedule | Prevents non-GPU pods from scheduling |

#### Creating the GPU Nodepool (If Not Already Created)

If the GPU nodepool doesn't exist yet, create it using:

```bash
az aks nodepool add \
  --resource-group kul-atsbnl \
  --cluster-name dp1-aks-aauk-kul \
  --name gpupool \
  --node-vm-size Standard_NC24ads_A100_v4 \
  --node-count 0 \
  --min-count 0 \
  --max-count 1 \
  --enable-cluster-autoscaler \
  --mode User \
  --labels workload_type=gpu_inference \
  --node-taints sku=gpu:NoSchedule
```

#### Key Features

**Cost Optimization:**
- **Zero-to-One Scaling:** The nodepool starts with 0 nodes and can scale up to 1 node, minimizing costs when GPU workloads are not running.
- **Automatic Scaling:** The cluster autoscaler will automatically provision nodes when GPU workloads are scheduled and deallocate them when idle.

**Workload Isolation:**
- **Node Taints:** The `sku=gpu:NoSchedule` taint ensures that only pods with matching tolerations can be scheduled on GPU nodes.
- **Node Labels:** The `workload_type=gpu_inference` label allows precise pod placement using node selectors.

**GPU Configuration:**
- **GPU Driver:** Automatically installs GPU drivers
- **VM Type:** Standard_NC24ads_A100_v4 provides NVIDIA A100 GPU for high-performance inference workloads

#### Verification Commands

Check if GPU nodepool exists:
```bash
az aks nodepool show \
  --resource-group kul-atsbnl \
  --cluster-name dp1-aks-aauk-kul \
  --name gpupool
```

List all nodes in the nodepool:
```bash
kubectl get nodes -l agentpool=gpupool -o wide
```

Check GPU availability on nodes:
```bash
kubectl describe nodes -l agentpool=gpupool | grep -A 5 "Capacity"
```

## Step 2: Create the Unified Deployment Manifest

Save the following manifest as `workshop-stack.yaml`.

This defines a **Multi-Container Pod** with two vLLM instances sharing a single A100 GPU:
- **Container 1 (Chat):** Takes 90% of VRAM. Listens on internal port 8000.
- **Container 2 (Embed):** Takes 5% of VRAM. Listens on internal port 8001.

### Deployment Manifest

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: workshop-ai-stack
  labels:
    app: ai-inference
spec:
  replicas: 1  # Scale to 0 to stop billing
  selector:
    matchLabels:
      app: ai-inference
  template:
    metadata:
      labels:
        app: ai-inference
    spec:
      # 1. Force Pod onto the GPU Node
      tolerations:
      - key: "sku"
        operator: "Equal"
        value: "gpu"
        effect: "NoSchedule"
      
      affinity:
        nodeAffinity:
          requiredDuringSchedulingIgnoredDuringExecution:
            nodeSelectorTerms:
            - matchExpressions:
              - key: workload_type
                operator: In
                values:
                - gpu_inference
      
      containers:
      # ====================================
      # CONTAINER 1: CHAT MODEL (GPT-OSS 20B)
      # ====================================
      - name: vllm-chat
        image: vllm/vllm-openai:latest
        args:
        - "--model"
        - "gpt-oss-20b"  # Replace with actual model name
        - "--port"
        - "8000"
        - "--download-dir"
        - "/mnt/temp"
        - "--gpu-memory-utilization"
        - "0.90"  # RESERVES 90% VRAM (~72GB)
        - "--max-model-len"
        - "16384"  # 16k context
        - "--quantization"
        - "bitsandbytes"  # 8-bit quantization
        - "--load-format"
        - "bitsandbytes"
        ports:
        - containerPort: 8000
        resources:
          limits:
            nvidia.com/gpu: 1  # Request the GPU
        volumeMounts:
        - mountPath: /mnt/temp
          name: ephemeral-storage
        readinessProbe:
          httpGet:
            path: /health
            port: 8000
          initialDelaySeconds: 180  # Allow time for model download
          periodSeconds: 10
      
      # ====================================
      # CONTAINER 2: EMBEDDING MODEL (NOMIC)
      # ====================================
      - name: vllm-embed
        image: vllm/vllm-openai:latest
        args:
        - "--model"
        - "nomic-ai/nomic-embed-text-v1.5"
        - "--port"
        - "8001"
        - "--download-dir"
        - "/mnt/temp"
        - "--gpu-memory-utilization"
        - "0.05"  # RESERVES 5% VRAM (~4GB)
        - "--max-model-len"
        - "8192"
        ports:
        - containerPort: 8001
        resources:
          limits:
            nvidia.com/gpu: 1  # Shares the SAME GPU
        volumeMounts:
        - mountPath: /mnt/temp
          name: ephemeral-storage
        readinessProbe:
          httpGet:
            path: /health
            port: 8001
          initialDelaySeconds: 30
          periodSeconds: 10
      
      volumes:
      - name: ephemeral-storage
        emptyDir: {}
---
apiVersion: v1
kind: Service
metadata:
  name: ai-gateway
spec:
  selector:
    app: ai-inference
  ports:
  # Port 80 -> Chat Model
  - name: chat
    protocol: TCP
    port: 80
    targetPort: 8000
  # Port 81 -> Embedding Model
  - name: embeddings
    protocol: TCP
    port: 81
    targetPort: 8001
  type: ClusterIP
```

### Key Configuration Details

**GPU Memory Allocation:**
- Chat model: 90% GPU memory utilization (~72GB on A100)
- Embedding model: 5% GPU memory utilization (~4GB on A100)
- System overhead: ~5% (~4GB)

**Pod Scheduling:**
- `tolerations`: Allows scheduling on GPU nodes with `sku=gpu:NoSchedule` taint
- `nodeAffinity`: Ensures pod only schedules on nodes with `workload_type=gpu_inference` label
- Both containers share the same GPU using `nvidia.com/gpu: 1`

**Storage:**
- Uses `emptyDir` for ephemeral model storage (Option B - download on each boot)
- Models download to `/mnt/temp` on container startup

**Service Exposure:**
- Internal ClusterIP service exposes both models
- Chat model accessible at `ai-gateway:80`
- Embedding model accessible at `ai-gateway:81`

### Deploying the Stack

```bash
# Deploy using Helm (recommended)
helm install ai-workshop ./helm/ai-workshop \
  -f ./helm/ai-workshop/values-aks.yaml \
  --namespace ai

# Or apply the manifest directly
kubectl apply -f workshop-stack.yaml -n ai

# Watch pod startup (this will take 3-5 minutes for model downloads)
kubectl get pods -n ai -l app=ai-inference -w

# Check logs for chat model
kubectl logs -n ai -l app=ai-inference -c vllm-chat -f

# Check logs for embedding model
kubectl logs -n ai -l app=ai-inference -c vllm-embed -f
```

## Step 3: Apply Configuration

Run the deployment. This will trigger the autoscaler to provision the A100 node.

**Using Helm (recommended):**
```bash
# Scale up to 1 replica to start the workshop
helm upgrade ai-workshop ./helm/ai-workshop \
  -f ./helm/ai-workshop/values-aks.yaml \
  --namespace ai \
  --set replicaCount=1
```

**Or using kubectl:**
```bash
kubectl scale deployment ai-workshop --replicas=1 -n ai
```

**Or using the manifest:**
```bash
kubectl apply -f workshop-stack.yaml -n ai
```

### Verify Progress

Monitor the pod creation and model download process:

```bash
# Watch for "Pending" -> "ContainerCreating" -> "Running"
# This typically takes 4-5 minutes for model downloads
kubectl get pods -n ai -l app=ai-inference -w
```

**Expected Timeline:**
1. **Pending (0-2 min):** Autoscaler provisions the A100 node
2. **ContainerCreating (2-3 min):** Node is ready, containers starting
3. **Running (3-5 min):** Models downloading from HuggingFace
4. **Ready (5+ min):** Health checks pass, services available

### Check Logs

If the pod appears stuck, check the logs:

```bash
# Chat model logs
kubectl logs -n ai -f -l app=ai-inference -c vllm-chat

# Embedding model logs
kubectl logs -n ai -f -l app=ai-inference -c vllm-embed

# Watch for download progress
kubectl logs -n ai -l app=ai-inference -c vllm-chat | grep -i "download"
```

Common log messages to expect:
- "Downloading model from HuggingFace..."
- "Loading model weights..."
- "vLLM engine started successfully"
- "Application startup complete"

## Step 4: Connect Students (Workshop Setup)

Use port-forwarding to make the cluster accessible from the instructor's laptop (which students can connect to via local LAN) or for testing purposes.

### Open Service Tunnels

```bash
# Open tunnels to both services
# This command runs in the foreground - keep it running during the workshop
kubectl port-forward -n ai svc/ai-workshop 8080:80 8081:81
```

**Keep this terminal window open throughout the workshop!**

### Connection Details for Code

Students should use the following endpoints in their applications:

| Service | Base URL | Purpose |
|---------|----------|---------|
| Chat Model | `http://localhost:8080/v1` | Text generation (OpenAI-compatible) |
| Embedding Model | `http://localhost:8081/v1` | Vector embeddings for RAG |
| API Key | _(empty/not required)_ | No authentication needed |

### Example Client Code

**Python (using OpenAI SDK):**
```python
from openai import OpenAI

# Chat model client
chat_client = OpenAI(
    base_url="http://localhost:8080/v1",
    api_key="not-needed"
)

# Embedding model client
embed_client = OpenAI(
    base_url="http://localhost:8081/v1",
    api_key="not-needed"
)

# Test chat completion
response = chat_client.chat.completions.create(
    model="gpt-oss-20b",
    messages=[{"role": "user", "content": "Hello!"}],
    max_tokens=100
)
print(response.choices[0].message.content)

# Test embeddings
embedding = embed_client.embeddings.create(
    model="nomic-ai/nomic-embed-text-v1.5",
    input="Sample text for embedding"
)
print(embedding.data[0].embedding[:5])  # First 5 dimensions
```

**cURL (for testing):**
```bash
# Test chat endpoint
curl http://localhost:8080/v1/chat/completions \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gpt-oss-20b",
    "messages": [{"role": "user", "content": "Hello!"}],
    "max_tokens": 100
  }'

# Test embeddings endpoint
curl http://localhost:8081/v1/embeddings \
  -H "Content-Type: application/json" \
  -d '{
    "model": "nomic-ai/nomic-embed-text-v1.5",
    "input": "Sample text for embedding"
  }'
```

### Network Access for Students

**Option A: Local Network Access (Recommended for Workshops)**

If students need direct access from their laptops:

1. Find your instructor laptop's local IP:
   ```bash
   # macOS/Linux
   ifconfig | grep "inet " | grep -v 127.0.0.1
   ```

2. Use `kubectl port-forward` with `--address`:
   ```bash
   kubectl port-forward -n ai svc/ai-workshop 8080:80 8081:81 --address 0.0.0.0
   ```

3. Students connect to: `http://<instructor-ip>:8080/v1` and `http://<instructor-ip>:8081/v1`

**Option B: Individual Port Forwards (For Testing)**

Each student can run their own port-forward if they have kubectl access:
```bash
kubectl port-forward -n ai svc/ai-workshop 8080:80 8081:81
```

## Step 5: Sample Python Code for Students

Provide this snippet to your workshop attendees to verify their setup.

### Quick Start Test Script

```python
from openai import OpenAI

# 1. Setup Chat Client
chat_client = OpenAI(
    base_url="http://localhost:8080/v1",
    api_key="EMPTY"
)

# 2. Setup Embedding Client
embed_client = OpenAI(
    base_url="http://localhost:8081/v1",
    api_key="EMPTY"
)

# --- Test Chat ---
print("Testing Chat...")
response = chat_client.chat.completions.create(
    model="openai/gpt-oss-20b",
    messages=[
        {"role": "user", "content": "Hello! Explain embeddings briefly."}
    ]
)
print(response.choices[0].message.content)

# --- Test Embeddings ---
print("\nTesting Embeddings...")
emb = embed_client.embeddings.create(
    model="nomic-ai/nomic-embed-text-v1.5",
    input="search_query: What are vectors?"  # Note: Nomic uses prefixes
)
print(f"Vector Dimensions: {len(emb.data[0].embedding)}")
```

### Installation Requirements

Students should install the OpenAI Python client:

```bash
pip install openai
```

### Expected Output

When the script runs successfully, students should see:

```
Testing Chat...
Embeddings are numerical representations of text that capture semantic meaning...
[model's response continues]

Testing Embeddings...
Vector Dimensions: 768
```

### Troubleshooting for Students

**Connection Refused:**
- Verify port-forward is running: `kubectl get svc ai-workshop -n ai`
- Check if pods are ready: `kubectl get pods -n ai -l app=ai-inference`

**Model Not Found:**
- Wait for models to finish downloading (check logs)
- Verify model names match the deployment configuration

**Slow Response:**
- First request takes longer (model warm-up)
- Subsequent requests should be faster

## Step 6: End of Workshop (Critical)

**IMPORTANT:** Stop the billing immediately after the session ends.

### Scale Down to Zero

```bash
# Using kubectl
kubectl scale deployment ai-workshop --replicas=0 -n ai

# Or using Helm
helm upgrade ai-workshop ./helm/ai-workshop \
  -f ./helm/ai-workshop/values-aks.yaml \
  --namespace ai \
  --set replicaCount=0
```

This command will:
1. **Immediately** terminate the running pods
2. **Stop** GPU compute charges ($3.67/hour)
3. **Trigger** the autoscaler to deallocate the A100 node

### Expected Behavior

- **Pods:** Terminate immediately
- **Node Deallocation:** A100 node will automatically delete itself within ~10-15 minutes
- **Billing:** GPU charges stop as soon as the pod is terminated

### Verify Shutdown

```bash
# Confirm pods are terminated
kubectl get pods -n ai -l app=ai-inference

# Watch node scale down (optional)
kubectl get nodes -l agentpool=gpupool -w

# Expected output after ~15 minutes: No resources found
```

### Cost Impact

| Action | Billing Status |
|--------|---------------|
| Replicas = 1 | ✗ **Actively billing** $3.67/hour |
| Replicas = 0 | ✓ **No charges** (node scales to zero) |

**Always verify the node has scaled down** to ensure you're not being charged for idle resources.

### Restarting for Next Workshop

To restart the stack for another workshop:

```bash
# Scale back up
kubectl scale deployment ai-workshop --replicas=1 -n ai

# Wait for node provisioning and model downloads (3-5 minutes)
kubectl get pods -n ai -l app=ai-inference -w

# Resume port-forwarding
kubectl port-forward -n ai svc/ai-workshop 8080:80 8081:81
```

### Verify Deployment

```bash
# Check if pod is running
kubectl get pods -n ai -l app=ai-inference

# Verify GPU allocation
kubectl describe pod -n ai -l app=ai-inference | grep -A 5 "Limits"

# Check service endpoints
kubectl get svc ai-workshop -n ai

# Test chat model health
kubectl run -it --rm debug --image=curlimages/curl --restart=Never -n ai -- \
  curl http://ai-workshop:80/health

# Test embedding model health
kubectl run -it --rm debug --image=curlimages/curl --restart=Never -n ai -- \
  curl http://ai-workshop:81/health
```

## Next Steps

After deploying the stack:

1. **Test Chat Model** - Send sample inference requests to verify functionality
2. **Test Embedding Model** - Generate embeddings for RAG pipeline testing
3. **Deploy RAG Pipeline** - Set up the retrieval-augmented generation workflow
4. **Load Testing** - Verify the setup handles 12 concurrent users
5. **Monitor Performance** - Set up metrics and logging for the workshop
6. **Scale Down** - Set replicas to 0 when not in use to stop billing

## Important Notes

- **Startup Time:** Allow 3-5 minutes for model downloads on first boot (Option B)
- **Concurrent Users:** The A100 can handle 12 concurrent users with proper batching
- **Context Length:** 16k context requires careful memory management
- **Autoscaling:** The GPU nodepool will automatically provision the node when pods are scheduled

## Cost Summary

For a single 4-hour workshop using Option B (Ephemeral):

- **Compute:** $14.86 (4 hours × $3.67/hour)
- **Storage:** $0.00 (using temp storage)
- **Network:** Minimal (model downloads)

**Total Workshop Cost:** ~$15.00

For regular monthly workshops (4 workshops/month):
- **Option A Total:** $59.00 + $5.00/month = $64.00/month
- **Option B Total:** $59.44/month

**Break-even:** If you run more than 2-3 workshops per month, Option A becomes more cost-effective.

## Appendix: GPU Nodepool Management

### Pod Specification for GPU Workloads

To schedule a pod on the GPU nodepool, use the following configuration:

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: gpu-inference-pod
spec:
  nodeSelector:
    workload_type: gpu_inference
  tolerations:
  - key: "sku"
    operator: "Equal"
    value: "gpu"
    effect: "NoSchedule"
  containers:
  - name: inference-container
    image: your-gpu-image:latest
    resources:
      limits:
        nvidia.com/gpu: 1  # Request 1 GPU
```

### Scaling Operations

#### Manual Scaling

Scale up to 1 node:
```bash
az aks nodepool scale \
  --resource-group kul-atsbnl \
  --cluster-name dp1-aks-aauk-kul \
  --name gpupool \
  --node-count 1
```

Scale down to 0 nodes:
```bash
az aks nodepool scale \
  --resource-group kul-atsbnl \
  --cluster-name dp1-aks-aauk-kul \
  --name gpupool \
  --node-count 0
```

#### Autoscaler Behavior

The cluster autoscaler will automatically:
- **Scale Up:** When pods with GPU requests are pending and cannot be scheduled
- **Scale Down:** When nodes are underutilized for a period of time (default: 10 minutes)

### Troubleshooting

#### Check Autoscaler Logs
```bash
kubectl logs -n kube-system -l app=cluster-autoscaler
```

#### Verify GPU Driver Installation
```bash
kubectl exec -it <pod-name> -- nvidia-smi
```

#### Check Node Readiness
```bash
kubectl get nodes -l agentpool=gpupool -o wide
```

### GPU Nodepool Cost Considerations

- **A100 GPU VM Cost:** Standard_NC24ads_A100_v4 is a premium SKU. Monitor usage carefully.
- **Idle Time:** With min-count=0, the nodepool will scale to zero when not in use, eliminating idle costs.
- **Startup Time:** Allow ~5-7 minutes for new GPU nodes to become ready.

## References

- [vLLM Documentation](https://docs.vllm.ai/)
- [GPT-OSS Model Card](https://huggingface.co/gpt-oss)
- [Nomic Embed Text](https://huggingface.co/nomic-ai/nomic-embed-text-v1.5)
- [Azure A100 VM Pricing](https://azure.microsoft.com/en-us/pricing/details/virtual-machines/linux/)
- [AKS GPU Node Pools Documentation](https://docs.microsoft.com/en-us/azure/aks/gpu-cluster)
- [NVIDIA GPU Operator](https://docs.nvidia.com/datacenter/cloud-native/gpu-operator/overview.html)
- [Kubernetes Device Plugins](https://kubernetes.io/docs/concepts/extend-kubernetes/compute-storage-net/device-plugins/)

---

**Document Version:** 1.0  
**Last Updated:** January 30, 2026  
**Status:** Prerequisites Complete ✓
