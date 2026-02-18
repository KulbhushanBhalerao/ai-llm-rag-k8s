#!/bin/bash
# Quick test script for M1 Mac deployment

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${YELLOW}=== AI Workshop M1 Mac Test Script ===${NC}\n"

# Check prerequisites
echo "Checking prerequisites..."

if ! command -v minikube &> /dev/null; then
    echo -e "${RED}❌ minikube not found. Install with: brew install minikube${NC}"
    exit 1
fi
echo -e "${GREEN}✅ minikube found${NC}"

if ! command -v helm &> /dev/null; then
    echo -e "${RED}❌ helm not found. Install with: brew install helm${NC}"
    exit 1
fi
echo -e "${GREEN}✅ helm found${NC}"

if ! command -v kubectl &> /dev/null; then
    echo -e "${RED}❌ kubectl not found. Install with: brew install kubectl${NC}"
    exit 1
fi
echo -e "${GREEN}✅ kubectl found${NC}"

echo ""

# Check if minikube is running
if ! minikube status &> /dev/null; then
    echo -e "${YELLOW}Starting minikube...${NC}"
    minikube start --cpus=4 --memory=16384 --driver=docker
else
    echo -e "${GREEN}✅ minikube is already running${NC}"
fi

echo ""

# Display warning
echo -e "${YELLOW}⚠️  WARNING: vLLM requires NVIDIA CUDA GPUs${NC}"
echo -e "${YELLOW}   This deployment will likely fail on M1 Mac.${NC}"
echo -e "${YELLOW}   Only the embedding model (CPU mode) might work.${NC}"
echo ""
read -p "Continue anyway? (y/N) " -n 1 -r
echo ""
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Aborted."
    exit 0
fi

echo ""

# Deploy
echo -e "${YELLOW}Deploying ai-workshop to minikube...${NC}"
helm upgrade --install ai-workshop ./helm/ai-workshop \
  -f ./helm/ai-workshop/values-m1-mac.yaml \
  --namespace ai \
  --create-namespace

echo ""
echo -e "${GREEN}✅ Deployment initiated${NC}"
echo ""

# Wait for pods
echo -e "${YELLOW}Waiting for pods to be ready (this may take a while or fail)...${NC}"
kubectl wait --for=condition=ready pod \
  -l app.kubernetes.io/name=ai-workshop \
  -n ai \
  --timeout=300s || echo -e "${RED}❌ Pods failed to become ready (expected on M1)${NC}"

echo ""

# Show status
echo -e "${YELLOW}=== Pod Status ===${NC}"
kubectl get pods -n ai

echo ""
echo -e "${YELLOW}=== Services ===${NC}"
kubectl get svc -n ai

echo ""
echo -e "${YELLOW}=== Pod Logs (last 20 lines) ===${NC}"
kubectl logs -n ai -l app.kubernetes.io/name=ai-workshop --tail=20 --all-containers=true || true

echo ""
echo -e "${GREEN}=== Access Instructions ===${NC}"
echo ""
echo "Get minikube IP:"
echo "  minikube ip"
echo ""
echo "Access services:"
echo "  Embedding: http://\$(minikube ip):30081"
echo ""
echo "Or use port-forward:"
echo "  kubectl port-forward -n ai svc/ai-workshop-embedding 8081:81"
echo "  Then access: http://localhost:8081"
echo ""
echo "Test embedding endpoint:"
echo '  curl http://localhost:8081/v1/embeddings \'
echo '    -H "Content-Type: application/json" \'
echo '    -d '"'"'{"input": "Hello world", "model": "nomic-ai/nomic-embed-text-v1.5"}'"'"
echo ""
echo "View logs:"
echo "  kubectl logs -n ai -l app.kubernetes.io/name=ai-workshop -c ai-embedding-model -f"
echo ""
echo -e "${YELLOW}To uninstall:${NC}"
echo "  helm uninstall ai-workshop -n ai"
echo ""
