# Changelog

All notable changes to this project will be documented in this file.

## [1.1.0] - 2026-02-18

### Context

During implementation of the GPU-based vLLM deployment, we encountered a critical blocker: **inability to provision VMs with GPU** due to quota/availability constraints in Azure. This led to the development of a CPU-only alternative using Ollama.

See [GPU vs CPU Context](GPU-VS-CPU-CONTEXT.md) for the full story.

### Added
- **CPU-Only Ollama Deployment** - Deploy without GPU requirements
  - New values file: `values-cpu-ollama.yaml`
  - Supports deployment on any Kubernetes cluster
  - Includes llama3.2:3b chat model (2GB)
  - Includes nomic-embed-text embedding model (274MB, 768-dim)
  - Significantly lower cost than GPU deployments (~92% savings)
  - OpenAI-compatible API endpoints
  - Full documentation in `OLLAMA-DEPLOYMENT-GUIDE.md`

- **Documentation for GPU Blocker Context**
  - `GPU-VS-CPU-CONTEXT.md` - Complete explanation of why we moved to CPU-only
  - Details on GPU provisioning issues
  - Configuration comparison (GPU vs CPU)
  - Migration path for future GPU availability

- **Example Scripts and Documentation**
  - `test-ollama-embedding.sh` - Bash script to test deployment
  - `example-ollama-usage.py` - Python integration examples
  - `OLLAMA-DEPLOYMENT-GUIDE.md` - Complete deployment guide

### Changed
- Updated `README.md` to include CPU-only deployment option
- Updated `DEPLOYMENT-OPTIONS.md` with comprehensive comparison
- Updated `helm/ai-workshop/README.md` with new deployment type
- Updated `Chart.yaml` to version 1.1.0
- Fixed init container in `ollama-deployment.yaml` to use `ollama list` instead of curl

### Enhanced
- Main README now shows three deployment options (GPU, CPU, M1 Mac)
- Added CPU-only option to all comparison tables
- Updated cost analysis with CPU deployment pricing
- Added performance benchmarks for CPU inference
- Enhanced decision tree for choosing deployment type

## [1.0.0] - 2024-XX-XX

### Initial Release
- vLLM deployment on Azure AKS with NVIDIA A100 GPU
- Ollama deployment on M1 Mac with Metal acceleration
- Support for chat and embedding models
- Helm chart with multiple values files
- Comprehensive documentation
