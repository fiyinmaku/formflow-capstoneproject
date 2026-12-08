#!/usr/bin/env bash
set -euo pipefail

RG="rg-formflow"
VM="vm-formflow"
LOCATION="${1:-eastus}"
SIZE="${2:-Standard_B2s_v2}"
ADMIN="azureuser"
PUBKEY="$HOME/.ssh/formflow_deploy.pub"

echo "Creating resource group $RG in $LOCATION..."
az group create --name "$RG" --location "$LOCATION" -o table

echo "Creating VM $VM ($SIZE)..."
az vm create \
  --resource-group "$RG" \
  --name "$VM" \
  --image Ubuntu2204 \
  --size "$SIZE" \
  --admin-username "$ADMIN" \
  --ssh-key-values "$PUBKEY" \
  --public-ip-sku Standard \
  --authentication-type ssh \
  -o table

echo "Opening port 80 (HTTP)..."
az vm open-port --resource-group "$RG" --name "$VM" --port 80 --priority 1010 -o none

IP=$(az vm show -d -g "$RG" -n "$VM" --query publicIps -o tsv)
echo "VM public IP: $IP"
echo "SSH test: ssh -i ~/.ssh/formflow_deploy $ADMIN@$IP"
