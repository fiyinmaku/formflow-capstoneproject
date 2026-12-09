#!/usr/bin/env bash
# Provision the FormFlow VM. Safe to re-run: skips everything if the VM already exists.
# Usage: ./provision-vm.sh [location] [size]
set -euo pipefail

RG="rg-formflow"
VM="vm-formflow"
LOCATION="${1:-eastus}"
SIZE="${2:-Standard_D2s_v4}"
ADMIN="azureuser"
PUBKEY="$HOME/.ssh/formflow_deploy.pub"

[ -f "$PUBKEY" ] || { echo "Missing $PUBKEY. Create the deploy key first."; exit 1; }

# 1. Skip if the VM already exists
if az vm show -g "$RG" -n "$VM" >/dev/null 2>&1; then
  IP=$(az vm show -d -g "$RG" -n "$VM" --query publicIps -o tsv)
  echo "VM $VM already exists in $RG. Skipping creation."
  echo "VM public IP: $IP"
  echo "SSH test: ssh -i ~/.ssh/formflow_deploy $ADMIN@$IP"
  exit 0
fi

# 2. Reuse the resource group if it exists (it is tied to its original region)
if az group show --name "$RG" >/dev/null 2>&1; then
  LOCATION=$(az group show --name "$RG" --query location -o tsv)
  echo "Resource group $RG already exists in $LOCATION. Reusing it."
else
  echo "Creating resource group $RG in $LOCATION..."
  az group create --name "$RG" --location "$LOCATION" -o table
fi

# 3. Create the VM
echo "Creating VM $VM ($SIZE) in $LOCATION..."
az vm create \
  --resource-group "$RG" \
  --name "$VM" \
  --location "$LOCATION" \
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
