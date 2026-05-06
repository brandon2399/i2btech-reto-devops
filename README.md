# i2btech-reto-devops

## Descripción

Solución técnica para el reto DevOps sobre el repositorio base entregado.

La aplicación es un servicio Node.js/Express ubicado en `src/` que expone cuatro endpoints HTTP y genera logs locales en un directorio `logs/` al mismo nivel de `index.js`.

La solución implementa:

* Dockerización de la aplicación
* Exposición HTTPS con Nginx
* Protección del endpoint `/private` con autenticación básica
* Persistencia de logs mediante volumen
* Helm Chart para despliegue en Kubernetes
* Automatización con Terraform
* Aprovisionamiento local con Ansible sobre Minikube

---

# Estructura del repositorio

```text
.
├── src/
│   ├── README.md
│   ├── index.js
│   ├── package.json
│   ├── package-lock.json
│   ├── tests/
│   └── utils/
│
├── docker/
│   ├── Dockerfile
│   ├── docker-compose.yml
│   └── nginx/
│       ├── nginx.conf
│       ├── .htpasswd
│       └── certs/
│
├── helm/
│   └── basicservice/
│
├── terraform/
│
└── ansible/
```

---

# Arquitectura de la solución

## Docker local

El flujo local es:

```text
Browser HTTPS
      │
      ▼
   Nginx
      │
      ▼
 Node.js App
      │
      ▼
 logs/ (volumen persistente)
```

### Responsabilidades

### Aplicación

* expone endpoints
* genera logs con `pino`
* escucha en `0.0.0.0:3000`

### Nginx

* termina TLS
* publica la aplicación vía HTTPS
* protege `/private` con `auth_basic`
* hace reverse proxy hacia la app

---

## Kubernetes local

El flujo en Kubernetes es:

```text
Browser
   │
   ▼
Ingress
   │
   ▼
Service
   │
   ▼
Deployment
   │
   ▼
hostPath logs
```

### Componentes

* Deployment
* Service
* Ingress público
* Ingress privado
* Secret para autenticación básica
* volumen persistente `hostPath`

---

# Requisitos previos

Debe existir en la máquina:

* Docker
* kubectl
* Minikube
* Helm
* Terraform
* Ansible

Validación rápida:

```bash
docker --version
kubectl version --client
minikube version
helm version
terraform version
ansible --version
```

---

# Parte 1 — Ejecución con Docker

## Generar certificados locales

Desde `docker/`:

```bash
mkdir -p nginx/certs

openssl req -x509 -nodes -days 365 \
  -newkey rsa:2048 \
  -keyout nginx/certs/tls.key \
  -out nginx/certs/tls.crt \
  -subj "/CN=localhost"
```

---

## Levantar entorno

```bash
cd docker
docker compose up --build
```

---

## Validación

### Endpoint público

```bash
curl -k https://localhost/
```

### Endpoint público con token

```bash
curl -k https://localhost/public
```

### Endpoint protegido sin credenciales

```bash
curl -k -i https://localhost/private
```

Debe responder `401 Unauthorized`.

### Endpoint protegido con credenciales

```bash
curl -k -u devops:devops123 https://localhost/private
```

### Health check

```bash
curl -k https://localhost/health_check
```

---

## Validar persistencia de logs

```bash
ls -la ../src/logs
cat ../src/logs/app.log
```

---

# Parte 2 — Kubernetes con Helm

## Iniciar Minikube

```bash
minikube start --driver=docker
```

---

## Habilitar ingress

```bash
minikube addons enable ingress
```

Validar:

```bash
kubectl get pods -n ingress-nginx
```

---

## Construir imagen dentro de Minikube

Desde la raíz:

```bash
minikube image build -t basicservice:latest -f docker/Dockerfile .
```

Validar:

```bash
minikube image ls | grep basicservice
```

---

## Deploy con Helm

```bash
helm install basicservice ./helm/basicservice
```

Validar:

```bash
kubectl get pods
kubectl get ingress
```

---

## Exponer ingress localmente

En una terminal separada:

```bash
minikube tunnel
```

---

## Agregar entrada en hosts

```bash
echo "$(minikube ip) basicservice.local" | sudo tee -a /etc/hosts
```

---

# Endpoints disponibles vía browser

Una vez desplegado, los 4 endpoints quedan disponibles.

## Root

```text
http://basicservice.local/
```

---

## Public

```text
http://basicservice.local/public
```

---

## Private (requiere autenticación básica)

```text
http://basicservice.local/private
```

Credenciales:

```text
usuario: devops
password: devops123
```

---

## Health check

```text
http://basicservice.local/health_check
```

---

# Validación por terminal

## Root

```bash
curl http://basicservice.local/
```

## Public

```bash
curl http://basicservice.local/public
```

## Private sin auth

```bash
curl -i http://basicservice.local/private
```

Debe devolver `401 Unauthorized`.

## Private con auth

```bash
curl -i -u devops:devops123 http://basicservice.local/private
```

## Health check

```bash
curl http://basicservice.local/health_check
```

---

# Parte 3 — Terraform

Desde `terraform/`:

## Inicializar

```bash
terraform init
```

## Revisar plan

```bash
terraform plan
```

## Aplicar

```bash
terraform apply -auto-approve
```

## Validar

```bash
kubectl get pods
kubectl get ingress
```

---

# Parte 4 — Ansible

Desde `ansible/`:

```bash
ansible-playbook playbook.yml
```

El playbook realiza:

* validación de Minikube
* arranque del cluster
* habilitación de ingress
* build de imagen
* `terraform init`
* `terraform apply`
* actualización de `/etc/hosts`

---

# Limpieza del entorno

## Terraform

```bash
cd terraform
terraform destroy -auto-approve
```

---

## Minikube

```bash
minikube delete
```

---

## Hosts

Eliminar manualmente:

```text
<minikube-ip> basicservice.local
```

del archivo:

```text
/etc/hosts
```

---

# Consideraciones técnicas

## Seguridad

La protección del endpoint `/private` se implementó en la capa de proxy/ingress para desacoplarla de la lógica de aplicación.

---

## Persistencia

Los logs se mantienen fuera del contenedor:

* Docker: bind mount
* Kubernetes: `hostPath`

---

## Separación de responsabilidades

### Docker

Entorno local de ejecución

### Helm

Empaquetado Kubernetes

### Terraform

Estado declarativo de despliegue

### Ansible

Bootstrap y automatización del entorno

---

# Resultado validado

La solución fue validada funcionalmente contra el repositorio original entregado.

Se comprobó:

* despliegue local en Docker
* HTTPS funcional
* autenticación básica
* persistencia de logs
* despliegue en Kubernetes
* ingress funcional
* despliegue con Helm
* automatización con Terraform
* automatización con Ansible
* disponibilidad de los 4 endpoints vía navegador
