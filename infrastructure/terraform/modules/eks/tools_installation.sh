#!/bin/bash

set -e

sudo apt update -y

sudo apt install zip unzip -y

## aws cli installation

curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip awscliv2.zip
sudo ./aws/install

aws --version
# Kubectl installation
curl -O https://s3.us-west-2.amazonaws.com/amazon-eks/1.35.6/2026-07-05/bin/linux/amd64/kubectl

openssl sha1 -sha256 kubectl

chmod +x ./kubectl

mkdir -p $HOME/bin && cp ./kubectl $HOME/bin/kubectl

export PATH=$HOME/bin:$PATH

kubectl version

## Docker installation

sudo apt install docker.io -y