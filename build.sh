#!/bin/bash

# TorchTune Docker 빌드 및 실행 스크립트

echo "=== TorchTune Docker Setup ==="

# 1. Docker 이미지 빌드
echo "Building Docker image..."
docker build -t torchtune-finetune .

# 2. 필요한 디렉토리 생성
echo "Creating directories..."
mkdir -p data outputs

# 3. 샘플 데이터 생성 (선택사항)
if [ ! -f "data/train_data.csv" ]; then
    echo "Creating sample training data..."
    cat > data/train_data.csv << EOF
instruction,input,output
"Explain what artificial intelligence is","","Artificial intelligence (AI) refers to the simulation of human intelligence in machines that are programmed to think and learn like humans."
"What is machine learning?","","Machine learning is a subset of AI that involves training algorithms to recognize patterns in data and make predictions or decisions without being explicitly programmed."
"How does deep learning work?","","Deep learning uses artificial neural networks with multiple layers to model and understand complex patterns in large amounts of data."
EOF
fi

# 4. Docker Compose로 실행
echo "Starting container with docker-compose..."
docker-compose up -d

# 5. 컨테이너 상태 확인
echo "Container status:"
docker-compose ps

echo ""
echo "=== Usage Instructions ==="
echo "1. Enter container:"
echo "   docker-compose exec torchtune bash"
echo ""
echo "2. Check environment:"
echo "   ./check_env.sh"
echo ""
echo "3. Download models:"
echo "   ./download_models.sh"
echo ""
echo "4. Run finetuning:"
echo "   ./run_finetune.sh 8B lora /workspace/data/train_data.csv"
echo ""
echo "5. Access Jupyter (optional):"
echo "   docker-compose exec torchtune jupyter notebook --ip=0.0.0.0 --port=8888 --no-browser --allow-root"
echo "   Then visit: http://localhost:8888"
echo ""
echo "6. Stop container:"
echo "   docker-compose down"

# 6. 자동으로 컨테이너 접속
read -p "Do you want to enter the container now? (y/n): " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    docker-compose exec torchtune bash
fi