# DevOps

Infrastructure as code for Zuhid, deployed to Azure with Bicep and the Azure CLI.

## Contents

| Path | Purpose |
| --- | --- |
| [`shared/`](shared/README.md) | Shared infrastructure, deployed into its own resource group per environment (`test`, `prod`). Currently a Mailpit test SMTP server in Azure Container Instances. |
| [`app/`](app/README.md) | App infrastructure per environment (`test`, `prod`). Currently the resource group (created by a subscription-scope deployment), a Linux App Service plan, the notification and document web apps, and a storage account for the documents. `power.sh` turns an environment off or on to save money while it is not in use. |
| `commit.sh` | Stages all changes, commits with a timestamp as the message, and pushes. |

## Prerequisites

- [Azure CLI](https://learn.microsoft.com/cli/azure/install-azure-cli) with Bicep (`az bicep install`)
- An Azure subscription you can sign in to with `az login`
- A POSIX shell to run the scripts

## Getting started

Each folder has its own README with setup and deploy steps. Start with [`shared/README.md`](shared/README.md).

Secrets live in git-ignored `*.env` files (`*.env` in the root `.gitignore`) next to the templates that use them. Never commit them.

## Repository

Hosted on Azure DevOps Repos. The default branch is `main`.
