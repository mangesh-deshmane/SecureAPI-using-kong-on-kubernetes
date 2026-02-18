# Secrets Management Guide

## ⚠️ **CRITICAL: Production Secret Management**

This guide explains how to properly manage secrets for the Secure API Platform.

## Issues with Current Configuration

The following files contain placeholder secrets that **MUST** be changed in production:

1. `helm/user-service/values.yaml` - Line 167: `jwtSecretKey`
2. `helm/kong/values.yaml` - Line 183: `secret`
3. `kong/kong.yaml` - Line 343: `secret`

## Production-Ready Solutions

### Option 1: External Secrets Operator (Recommended)

Use [External Secrets Operator](https://external-secrets.io/) to sync secrets from external secret management systems.

```yaml
apiVersion: external-secrets.io/v1beta1
kind: ExternalSecret
metadata:
  name: user-service-secrets
  namespace: api-platform
spec:
  refreshInterval: 1h
  secretStoreRef:
    name: aws-secretsmanager  # or vault, gcpsm, azurekv
    kind: SecretStore
  target:
    name: user-service-secret
  data:
    - secretKey: jwt-secret
      remoteRef:
        key: prod/api-platform/jwt-secret
```

### Option 2: Sealed Secrets

Use [Bitnami Sealed Secrets](https://github.com/bitnami-labs/sealed-secrets) to encrypt secrets before committing to Git.

```bash
# Generate a strong JWT secret
JWT_SECRET=$(openssl rand -hex 32)

# Create sealed secret
kubectl create secret generic user-service-secret \
  --from-literal=jwt-secret=$JWT_SECRET \
  --dry-run=client -o yaml | \
  kubeseal -o yaml > sealed-secret.yaml
```

### Option 3: Kubernetes Secrets (Manual)

For smaller deployments, manually create Kubernetes secrets:

```bash
# Generate secrets
JWT_SECRET=$(openssl rand -hex 32)

# Create secret in Kubernetes
kubectl create secret generic user-service-secret \
  --from-literal=jwt-secret=$JWT_SECRET \
  --namespace=api-platform

# Update Helm values to reference existing secret
helm upgrade user-service ./helm/user-service \
  --set secrets.existingSecret=user-service-secret \
  --namespace=api-platform
```

### Option 4: HashiCorp Vault Integration

For enterprise deployments:

```yaml
apiVersion: secrets.hashicorp.com/v1beta1
kind: VaultStaticSecret
metadata:
  name: user-service-secrets
  namespace: api-platform
spec:
  vaultAuthRef: vault-auth
  mount: secret
  path: api-platform/jwt
  destination:
    name: user-service-secret
    create: true
  refreshAfter: 12h
```

## Implementation Steps

### Step 1: Generate Strong Secrets

```bash
# JWT secret (32 bytes = 256 bits)
openssl rand -hex 32

# Or using Python
python3 -c "import secrets; print(secrets.token_hex(32))"
```

### Step 2: Store Secrets Securely

Choose one of the options above based on your infrastructure.

### Step 3: Update Helm Values

Modify `helm/user-service/values.yaml`:

```yaml
secrets:
  # Use existing secret instead of hardcoded value
  existingSecret: "user-service-secret"
  # Or keep for development only with clear warning
  jwtSecretKey: ""  # MUST be overridden in production
```

### Step 4: Update Deployment

Add secret reference validation:

```yaml
env:
  - name: JWT_SECRET_KEY
    valueFrom:
      secretKeyRef:
        name: {{ .Values.secrets.existingSecret | default (include "user-service.secretName" .) }}
        key: jwt-secret
```

## Secret Rotation

### Automated Rotation (Recommended)

```yaml
# Add to helm chart
apiVersion: v1
kind: ConfigMap
metadata:
  name: secret-rotation-policy
data:
  rotation-period: "90d"
  notification-before: "7d"
```

### Manual Rotation Process

1. Generate new secret
2. Create new Kubernetes secret with versioned name
3. Update deployment to use new secret
4. Wait for all pods to restart
5. Delete old secret after grace period

## Auditing

Enable audit logging for secret access:

```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: audit-policy
data:
  policy.yaml: |
    rules:
      - level: Metadata
        resources:
          - group: ""
            resources: ["secrets"]
```

## Environment-Specific Secrets

```bash
# Development
kubectl create secret generic user-service-secret \
  --from-literal=jwt-secret=dev-secret-not-for-prod \
  --namespace=api-platform-dev

# Staging
kubectl create secret generic user-service-secret \
  --from-literal=jwt-secret=$(openssl rand -hex 32) \
  --namespace=api-platform-staging

# Production
kubectl create secret generic user-service-secret \
  --from-literal=jwt-secret=$(openssl rand -hex 32) \
  --namespace=api-platform-prod
```

## Validation

Add secret validation to your deployment:

```python
# In config.py
import os
import sys

def validate_secrets():
    if os.getenv('FLASK_ENV') == 'production':
        if Config.JWT_SECRET_KEY in ['dev-secret-change-in-production', 
                                      'your-super-secret-jwt-key-change-in-production']:
            print("ERROR: Production secret not configured!")
            sys.exit(1)
```

## Checklist

- [ ] Secrets are not hardcoded in code
- [ ] Secrets are not committed to version control
- [ ] Secrets are different for each environment
- [ ] Secrets are rotated periodically
- [ ] Secret access is audited
- [ ] Secrets are encrypted at rest
- [ ] Secrets have appropriate RBAC permissions
- [ ] Backup/restore process includes secrets

## Additional Resources

- [Kubernetes Secrets](https://kubernetes.io/docs/concepts/configuration/secret/)
- [External Secrets Operator](https://external-secrets.io/)
- [OWASP Secrets Management](https://cheatsheetseries.owasp.org/cheatsheets/Secrets_Management_Cheat_Sheet.html)
- [AWS Secrets Manager](https://aws.amazon.com/secrets-manager/)
- [HashiCorp Vault](https://www.vaultproject.io/)
