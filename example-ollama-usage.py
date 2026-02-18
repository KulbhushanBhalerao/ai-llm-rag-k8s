"""
Example: Using Ollama for RAG with nomic embeddings and llama3.2:3b
This shows how to connect from within your cluster or via port-forward
"""
import requests
import json

# Service endpoint (use this from within the cluster)
OLLAMA_URL = "http://ai-workshop-ollama.ai.svc.cluster.local"
# Or for local testing with port-forward: "http://localhost:11434"

def get_embedding(text: str) -> list[float]:
    """Get embedding vector from nomic-embed-text model"""
    response = requests.post(
        f"{OLLAMA_URL}/api/embeddings",
        json={
            "model": "nomic-embed-text",
            "prompt": text
        }
    )
    response.raise_for_status()
    return response.json()["embedding"]

def chat(prompt: str, stream: bool = False) -> str:
    """Send chat request to llama3.2:3b model"""
    response = requests.post(
        f"{OLLAMA_URL}/api/generate",
        json={
            "model": "llama3.2:3b",
            "prompt": prompt,
            "stream": stream
        }
    )
    response.raise_for_status()
    return response.json()["response"]

def list_models():
    """List available models"""
    response = requests.get(f"{OLLAMA_URL}/api/tags")
    response.raise_for_status()
    return response.json()["models"]

# Example usage
if __name__ == "__main__":
    # Get embeddings for RAG
    texts = [
        "Kubernetes is a container orchestration platform",
        "Docker containers are lightweight virtual machines",
        "Python is a programming language"
    ]
    
    print("📊 Generating embeddings...")
    embeddings = [get_embedding(text) for text in texts]
    print(f"✅ Generated {len(embeddings)} embeddings")
    print(f"   Vector dimension: {len(embeddings[0])}")
    print(f"   First 5 values: {embeddings[0][:5]}")
    
    print("\n💬 Testing chat model...")
    answer = chat("What is Kubernetes? Answer in one sentence.")
    print(f"✅ Response: {answer}")
    
    print("\n📋 Available models:")
    models = list_models()
    for model in models:
        print(f"   - {model['name']} ({model['size'] // 1_000_000} MB)")
