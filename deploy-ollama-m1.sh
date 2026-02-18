#!/bin/bash
# Ollama deployment test script for M1 Mac

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}╔════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║  AI Workshop - Ollama on M1 Mac Deployer  ║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════════╝${NC}\n"

# Check prerequisites
echo -e "${YELLOW}📋 Checking prerequisites...${NC}"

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
    echo -e "${YELLOW}🚀 Starting minikube...${NC}"
    minikube start --cpus=4 --memory=8192 --driver=docker
    echo -e "${GREEN}✅ Minikube started${NC}"
else
    echo -e "${GREEN}✅ Minikube is already running${NC}"
fi

echo ""

# Display info
echo -e "${BLUE}ℹ️  Deployment Information:${NC}"
echo -e "  • Platform: Apple Silicon (M1/M2/M3)"
echo -e "  • Framework: Ollama"
echo -e "  • GPU: Metal (automatic)"
echo -e "  • Models: llama3.2:3b (2GB), nomic-embed-text (274MB)"
echo -e "  • Total Download: ~2.3GB"
echo ""

read -p "$(echo -e ${YELLOW}Continue with deployment? \(y/N\)${NC}) " -n 1 -r
echo ""
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Deployment cancelled."
    exit 0
fi

echo ""

# Deploy
echo -e "${YELLOW}📦 Deploying Ollama to Minikube...${NC}"
helm upgrade --install ai-workshop ./helm/ai-workshop \
  -f ./helm/ai-workshop/values-ollama-m1.yaml \
  --namespace ai \
  --create-namespace

echo ""
echo -e "${GREEN}✅ Deployment initiated${NC}"
echo ""

# Wait for pod to be created
echo -e "${YELLOW}⏳ Waiting for pod to be created...${NC}"
sleep 5

# Show pod status
POD_NAME=$(kubectl get pod -n ai -l app.kubernetes.io/component=ollama-server -o jsonpath='{.items[0].metadata.name}' 2>/dev/null || echo "")

if [ -z "$POD_NAME" ]; then
    echo -e "${RED}❌ Pod not found. Checking deployment...${NC}"
    kubectl get deployment -n ai
    exit 1
fi

echo -e "${GREEN}✅ Pod created: $POD_NAME${NC}"
echo ""

# Follow init container logs (model pulling)
echo -e "${BLUE}╔════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║       Pulling Models (Please Wait)        ║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════════╝${NC}\n"
echo -e "${YELLOW}📥 Downloading models (this may take 2-5 minutes)...${NC}\n"

kubectl logs -n ai $POD_NAME -c pull-models -f 2>/dev/null || {
    echo -e "${YELLOW}Init container not ready yet, waiting...${NC}"
    sleep 10
    kubectl logs -n ai $POD_NAME -c pull-models -f 2>/dev/null || echo -e "${YELLOW}Still initializing...${NC}"
}

echo ""

# Wait for pod to be ready
echo -e "${YELLOW}⏳ Waiting for Ollama to be ready...${NC}"
kubectl wait --for=condition=ready pod -n ai -l app.kubernetes.io/component=ollama-server --timeout=300s || {
    echo -e "${RED}❌ Pod failed to become ready${NC}"
    echo ""
    echo -e "${YELLOW}Checking pod status:${NC}"
    kubectl get pods -n ai
    echo ""
    echo -e "${YELLOW}Recent logs:${NC}"
    kubectl logs -n ai $POD_NAME -c ollama --tail=30
    exit 1
}

echo -e "${GREEN}✅ Ollama is ready!${NC}"
echo ""

# Get service info
echo -e "${BLUE}╔════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║            Access Information              ║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════════╝${NC}\n"

MINIKUBE_IP=$(minikube ip)
echo -e "${GREEN}Minikube IP: $MINIKUBE_IP${NC}"
echo -e "${GREEN}Ollama URL: http://$MINIKUBE_IP:30434${NC}"
echo ""

# Test connection
echo -e "${YELLOW}🧪 Testing Ollama connection...${NC}"
sleep 2

if curl -s http://$MINIKUBE_IP:30434/api/tags > /dev/null; then
    echo -e "${GREEN}✅ Ollama is responding!${NC}\n"
    
    echo -e "${BLUE}📋 Available Models:${NC}"
    curl -s http://$MINIKUBE_IP:30434/api/tags | grep -o '"name":"[^"]*"' | cut -d'"' -f4 | sed 's/^/  • /'
    echo ""
else
    echo -e "${YELLOW}⚠️  Ollama not responding yet. Try again in a few seconds.${NC}\n"
fi

# Show usage examples
echo -e "${BLUE}╔════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║              Usage Examples                ║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════════╝${NC}\n"

echo -e "${YELLOW}Set environment variable:${NC}"
echo -e "${GREEN}export OLLAMA_HOST=$MINIKUBE_IP:30434${NC}\n"

echo -e "${YELLOW}Test chat completion:${NC}"
cat << EOF
${GREEN}curl http://$MINIKUBE_IP:30434/api/generate -d '{
  "model": "llama3.2:3b",
  "prompt": "Why is the sky blue?",
  "stream": false
}'${NC}
EOF
echo ""

echo -e "${YELLOW}Test embeddings:${NC}"
cat << EOF
${GREEN}curl http://$MINIKUBE_IP:30434/api/embeddings -d '{
  "model": "nomic-embed-text",
  "prompt": "Hello world"
}'${NC}
EOF
echo ""

echo -e "${YELLOW}OpenAI-compatible chat:${NC}"
cat << EOF
${GREEN}curl http://$MINIKUBE_IP:30434/v1/chat/completions -d '{
  "model": "llama3.2:3b",
  "messages": [{"role": "user", "content": "Hello!"}]
}'${NC}
EOF
echo ""

echo -e "${YELLOW}List models:${NC}"
echo -e "${GREEN}kubectl exec -n ai $POD_NAME -- ollama list${NC}\n"

echo -e "${YELLOW}Pull additional model:${NC}"
echo -e "${GREEN}kubectl exec -n ai $POD_NAME -- ollama pull llama3.1:8b${NC}\n"

echo -e "${YELLOW}View logs:${NC}"
echo -e "${GREEN}kubectl logs -n ai -l app.kubernetes.io/component=ollama-server -c ollama -f${NC}\n"

echo -e "${YELLOW}Port forward to localhost:${NC}"
echo -e "${GREEN}kubectl port-forward -n ai svc/ai-workshop-ollama 11434:80${NC}\n"

# Show cleanup commands
echo -e "${BLUE}╔════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║                 Cleanup                    ║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════════╝${NC}\n"

echo -e "${YELLOW}Uninstall:${NC}"
echo -e "${GREEN}helm uninstall ai-workshop -n ai${NC}\n"

echo -e "${YELLOW}Stop minikube:${NC}"
echo -e "${GREEN}minikube stop${NC}\n"

echo -e "${YELLOW}Delete minikube:${NC}"
echo -e "${GREEN}minikube delete${NC}\n"

echo -e "${BLUE}╔════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║          Deployment Complete! 🎉           ║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════════╝${NC}\n"

echo -e "${GREEN}For more information, see: OLLAMA-M1-MAC.md${NC}"
