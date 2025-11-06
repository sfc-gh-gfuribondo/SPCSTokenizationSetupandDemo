#!/bin/sh

echo "==========================================="
echo "Initializing HashiCorp Vault for Tokenization"
echo "==========================================="

# Wait for Vault to be ready
sleep 5

export VAULT_ADDR=http://vault:8200
export VAULT_TOKEN=root

# Enable Transform Secrets Engine
echo "Enabling Transform Secrets Engine..."
vault secrets enable transform || echo "Transform engine already enabled"

# Create transformations for different data types

# 1. Credit Card Transformation (FPE with credit card format)
echo "Creating credit-card-transform..."
vault write transform/transformations/fpe/credit-card-transform \
    template=builtin/creditcardnumber \
    tweak_source=internal \
    allowed_roles=tokenization-role || echo "Credit card transform already exists"

# 2. SSN Transformation (FPE with SSN format)
echo "Creating ssn-transform..."
vault write transform/transformations/fpe/ssn-transform \
    template=builtin/socialsecuritynumber \
    tweak_source=internal \
    allowed_roles=tokenization-role || echo "SSN transform already exists"

# 3. Email Transformation (using masking)
echo "Creating email-transform..."
vault write transform/transformations/masking/email-transform \
    template=builtin/email \
    masking_character=* \
    allowed_roles=tokenization-role || echo "Email transform already exists"

# 4. Default Transformation (general purpose FPE)
echo "Creating default-transform..."
vault write transform/alphabet/alphanumeric \
    alphabet="0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ" || echo "Alphabet already exists"

vault write transform/template/alphanumeric-template \
    type=regex \
    pattern='(.*)' \
    alphabet=alphanumeric || echo "Template already exists"

vault write transform/transformations/fpe/default-transform \
    template=alphanumeric-template \
    tweak_source=internal \
    allowed_roles=tokenization-role || echo "Default transform already exists"

# Create a role that can use all transformations
echo "Creating tokenization-role..."
vault write transform/role/tokenization-role \
    transformations=credit-card-transform,ssn-transform,email-transform,default-transform || echo "Role already exists"

# Create a policy for the tokenization service
echo "Creating tokenization policy..."
vault policy write tokenization-policy - <<EOF
# Allow transforming data
path "transform/encode/*" {
  capabilities = ["create", "update"]
}

path "transform/decode/*" {
  capabilities = ["create", "update"]
}

# Allow reading transformation metadata
path "transform/transformation/*" {
  capabilities = ["read"]
}

path "transform/role/*" {
  capabilities = ["read"]
}

# Allow health checks
path "sys/health" {
  capabilities = ["read"]
}
EOF

echo "==========================================="
echo "Vault initialization complete!"
echo "==========================================="
echo ""
echo "Available Transformations:"
echo "  - credit-card-transform (Format-Preserving)"
echo "  - ssn-transform (Format-Preserving)"
echo "  - email-transform (Masking)"
echo "  - default-transform (General FPE)"
echo ""
echo "Vault UI: http://localhost:8200"
echo "Root Token: root"
echo "==========================================="

# Keep container running for logs
tail -f /dev/null

