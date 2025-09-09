FROM nvidia/cuda:12.8.0-cudnn-devel-ubuntu22.04


ENV DEBIAN_FRONTEND=noninteractive
ENV PYTHONUNBUFFERED=1
ENV HF_TOKEN=${HF_TOKEN}  

# 시스템 패키지 설치
RUN apt-get update && apt-get install -y \
    python3 \
    python3-pip \
    python3-dev \
    git \
    wget \
    curl \
    build-essential \
    && rm -rf /var/lib/apt/lists/*

RUN ln -s /usr/bin/python3 /usr/bin/python

# pip 업그레이드

# 관련 패키지 설치
RUN pip install torch torchvision torchao, transformers, peft
RUN pip install torchtune bitsandbytes accelerate

WORKDIR /workspace

RUN mkdir -p /tmp/models

# HuggingFace CLI 설치 및 로그인
RUN pip install huggingface_hub[cli]

# 모델 다운로드 스크립트
RUN echo '#!/bin/bash\n\
echo "Downloading Llama 3.1 8B model..."\n\
tune download meta-llama/Meta-Llama-3.1-8B-Instruct \\\n\
  --output-dir /tmp/Meta-Llama-3.1-8B-Instruct \\\n\
  --ignore-patterns "original/consolidated.00.pth" \\\n\
  --hf-token $HF_TOKEN\n\
\n\
echo "Downloading Llama 3.2 1B model..."\n\
tune download meta-llama/Meta-Llama-3.2-1B-Instruct \\\n\
  --output-dir /tmp/Meta-Llama-3.2-1B-Instruct \\\n\
  --ignore-patterns "original/consolidated.00.pth" \\\n\
  --hf-token $HF_TOKEN\n\
\n\
echo "Model download completed!"\n\
ls -la /tmp/\n\
' > /workspace/download_models.sh && chmod +x /workspace/download_models.sh

# 환경 확인 스크립트
RUN echo '#!/bin/bash\n\
echo "=== Environment Check ==="\n\
python --version\n\
pip list | grep -E "(torch|torchtune|bitsandbytes)"\n\
echo "CUDA Available: $(python -c \"import torch; print(torch.cuda.is_available())\")"\n\
echo "CUDA Devices: $(python -c \"import torch; print(torch.cuda.device_count())\")"\n\
echo "GPU Info:"\n\
nvidia-smi --query-gpu=name,memory.total --format=csv,noheader,nounits\n\
' > /workspace/check_env.sh && chmod +x /workspace/check_env.sh

# 파인튜닝 실행 스크립트 템플릿
RUN echo '#!/bin/bash\n\
\n\
# 사용법: ./run_finetune.sh [model_size] [method] [data_file]\n\
# 예시: ./run_finetune.sh 8B lora /workspace/train_data.csv\n\
\n\
MODEL_SIZE=${1:-8B}\n\
METHOD=${2:-lora}\n\
DATA_FILE=${3:-/workspace/train_data.csv}\n\
\n\
if [ "$MODEL_SIZE" == "8B" ]; then\n\
    MODEL_DIR="/tmp/Meta-Llama-3.1-8B-Instruct"\n\
    if [ "$METHOD" == "lora" ]; then\n\
        CONFIG="llama3_1/8B_lora_single_device"\n\
        CMD="lora_finetune_single_device"\n\
    else\n\
        CONFIG="llama3_1/8B_full_single_device"\n\
        CMD="full_finetune_single_device"\n\
    fi\n\
elif [ "$MODEL_SIZE" == "1B" ]; then\n\
    MODEL_DIR="/tmp/Meta-Llama-3.2-1B-Instruct"\n\
    CONFIG="llama3_2/1B_lora_single_device"\n\
    CMD="lora_finetune_single_device"\n\
fi\n\
\n\
echo "Running $METHOD finetune on $MODEL_SIZE model with data: $DATA_FILE"\n\
\n\
tune run $CMD \\\n\
  --config $CONFIG \\\n\
  dataset.source=csv \\\n\
  dataset.data_files=$DATA_FILE\n\
' > /workspace/run_finetune.sh && chmod +x /workspace/run_finetune.sh

RUN pip install jupyter notebook

EXPOSE 8123

# 시작 스크립트
RUN echo '#!/bin/bash\n\
echo "=== TorchTune Docker Container Started ==="\n\
echo "Available commands:"\n\
echo "  ./check_env.sh          - Check environment"\n\
echo "  ./download_models.sh    - Download models"\n\
echo "  ./run_finetune.sh      - Run finetuning"\n\
echo "  jupyter notebook       - Start Jupyter (optional)"\n\
echo ""\n\
echo "To start Jupyter:"\n\
jupyter notebook --ip=0.0.0.0 --port=8123 --no-browser --allow-root\n\
echo ""\n\
exec "$@"\n\
' > /workspace/entrypoint.sh && chmod +x /workspace/entrypoint.sh

ENTRYPOINT ["/workspace/entrypoint.sh"]
CMD ["/bin/bash"]