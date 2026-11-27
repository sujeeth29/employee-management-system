#!/bin/bash
sudo apt update -y
## Kubectl installation
curl -O https://s3.us-west-2.amazonaws.com/amazon-eks/1.35.6/2026-07-05/bin/linux/amd64/kubectl

if "$?" != 0; then
    exit 1
fi

openssl sha1 -sha256 kubectl
if "$?" != 0; then
    exit 1
fi

chmod +x ./kubectl
if "$?" != 0; then
    exit 1
fi

mkdir -p $HOME/bin && cp ./kubectl $HOME/bin/kubectl
if "$?" != 0; then
    exit 1
fi

export PATH=$HOME/bin:$PATH
if "$?" != 0; then
    exit 1
fi

## ZIP command installation
sudo apt install zip unzip -y

## AWS cli installation
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip awscliv2.zip
sudo ./aws/install
