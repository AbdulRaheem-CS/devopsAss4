# CoreReputation - DevOps Deployment Guide

## Files Created for Docker & Kubernetes Deployment

### 1. Dockerfile
Multi-stage Docker build optimized for Next.js production deployment.

### 2. .dockerignore
Excludes unnecessary files from Docker image.

### 3. next.config.mjs
Updated with `output: 'standalone'` for optimal Docker builds.

---

## Deployment Steps on EC2

### Prerequisites (Already done on EC2)
- Docker installed
- Minikube installed
- kubectl installed

---

## Step-by-Step Guide

### 1. **SSH into EC2 Instance**
```bash
ssh -i your-key.pem ubuntu@your-ec2-public-ip
```

Look for the prompt: `ubuntu@ip-172-31-6-251:~$`

---

### 2. **Clone Repository on EC2**
```bash
cd ~
git clone https://github.com/david-clinger/coreReputation.git app
cd app
ls -la
```

You should see: `Dockerfile`, `package.json`, `src/`, etc.

---

### 3. **Create Environment Variables File**
```bash
cat > .env.production << 'EOF'
MONGODB_URI=mongodb://your-mongo-uri
JWT_SECRET=your-secret-key-here
NEXT_PUBLIC_API_URL=http://your-ec2-ip:3000
EOF
```

---

### 4. **Build Docker Image**
Replace `YOUR_DOCKERHUB_USERNAME` with your actual Docker Hub username:

```bash
docker build -t YOUR_DOCKERHUB_USERNAME/corereputation:1.0 .
```

This will take 5-10 minutes.

---

### 5. **Test Docker Image Locally (Optional)**
```bash
docker run -p 3000:3000 \
  -e MONGODB_URI=mongodb://dummy \
  YOUR_DOCKERHUB_USERNAME/corereputation:1.0
```

Press `Ctrl+C` to stop.

---

### 6. **Push to Docker Hub**
```bash
# Login to Docker Hub
docker login

# Push image
docker push YOUR_DOCKERHUB_USERNAME/corereputation:1.0
```

---

### 7. **Start Minikube**
```bash
minikube start --driver=docker
minikube status
```

---

### 8. **Create Kubernetes Deployment**

Create `k8s-deployment.yaml`:
```bash
cat > k8s-deployment.yaml << 'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: corereputation-deployment
spec:
  replicas: 2
  selector:
    matchLabels:
      app: corereputation
  template:
    metadata:
      labels:
        app: corereputation
    spec:
      containers:
      - name: corereputation
        image: YOUR_DOCKERHUB_USERNAME/corereputation:1.0
        ports:
        - containerPort: 3000
        env:
        - name: MONGODB_URI
          value: "mongodb://your-mongo-uri"
        - name: JWT_SECRET
          value: "your-secret-key"
---
apiVersion: v1
kind: Service
metadata:
  name: corereputation-service
spec:
  type: NodePort
  selector:
    app: corereputation
  ports:
  - protocol: TCP
    port: 3000
    targetPort: 3000
    nodePort: 30000
EOF
```

**Remember to replace `YOUR_DOCKERHUB_USERNAME`!**

---

### 9. **Deploy to Kubernetes**
```bash
kubectl apply -f k8s-deployment.yaml
```

---

### 10. **Verify Deployment**
```bash
# Check pods
kubectl get pods

# Check services
kubectl get services

# Check deployment
kubectl get deployments
```

Wait until pods show `Running` status.

---

### 11. **Access Your Application**

**Option A - Using Minikube Service:**
```bash
minikube service corereputation-service --url
```

**Option B - Port Forward:**
```bash
kubectl port-forward service/corereputation-service 3000:3000
```

Then access: `http://your-ec2-ip:3000`

---

## Useful Kubernetes Commands

```bash
# View logs
kubectl logs -l app=corereputation

# Scale deployment
kubectl scale deployment corereputation-deployment --replicas=3

# Delete deployment
kubectl delete -f k8s-deployment.yaml

# Restart deployment
kubectl rollout restart deployment/corereputation-deployment

# View pod details
kubectl describe pod <pod-name>
```

---

## Troubleshooting

### Image Pull Error
```bash
# Make sure image is public on Docker Hub or create secret
kubectl create secret docker-registry regcred \
  --docker-username=YOUR_USERNAME \
  --docker-password=YOUR_PASSWORD
```

### Pods Not Starting
```bash
kubectl describe pod <pod-name>
kubectl logs <pod-name>
```

### Port Not Accessible
```bash
# Check EC2 security group allows port 30000
# Check Minikube tunnel
minikube tunnel
```

---

## Environment Variables (Important!)

Before deploying, update these in `k8s-deployment.yaml`:
- `MONGODB_URI` - Your MongoDB connection string
- `JWT_SECRET` - Your JWT secret key
- Any other env vars your app needs

---

## Project Structure
```
.
├── Dockerfile              # Docker build configuration
├── .dockerignore          # Files to exclude from Docker
├── k8s-deployment.yaml    # Kubernetes deployment config
├── package.json           # Node.js dependencies
├── next.config.mjs        # Next.js config (with standalone output)
└── src/                   # Source code
```

---

## Next Steps After Deployment

1. **Set up MongoDB** (if not done)
2. **Configure environment variables** properly
3. **Set up CI/CD pipeline** (GitHub Actions)
4. **Configure domain and SSL**
5. **Set up monitoring** (Prometheus/Grafana)

---

## Assignment Deliverables Checklist

- [x] Dockerfile created
- [x] .dockerignore created
- [x] next.config.mjs updated for Docker
- [ ] Docker image built and pushed to Docker Hub
- [ ] Kubernetes deployment YAML created
- [ ] Application deployed to Minikube
- [ ] Application accessible via browser

---

## Important Notes

⚠️ **Run all Docker/Kubernetes commands on EC2, NOT on your MacBook!**

✅ **Verify you're on EC2 by checking the prompt:** `ubuntu@ip-172-31-6-251:~$`

🔑 **Don't commit sensitive environment variables to Git!**

---

Good luck with your deployment! 🚀
