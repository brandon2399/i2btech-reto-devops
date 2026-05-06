# Docker
cd docker
docker compose up --build

# Kubernetes local
minikube start --driver=docker
minikube addons enable ingress
minikube image build -t basicservice:latest -f docker/Dockerfile .

# Terraform
cd terraform
terraform init
terraform apply -auto-approve

# Ansible
cd ansible
ansible-playbook playbook.yml