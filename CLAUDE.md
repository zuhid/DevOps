# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Working rules

- **Do only what is asked, nothing more.** Don't make extra changes on the side. In particular, don't update `README.md` files or this `CLAUDE.md` unless explicitly asked to.
- **Only modify files. Never run the scripts** in this repo (e.g. `shared/deploy.sh`, `commit.sh`) and never run `az` commands. They act on live Azure resources or push to the remote. The user runs them.
- The scripts (`shared/deploy.sh`, `app/create.sh`, `app/delete.sh`) use `#!/bin/sh`, so keep them POSIX `sh`-compatible: no bash-isms such as `&>`, `[[ ]]` or arrays. Use `>/dev/null 2>&1` instead of `&>/dev/null`.
- Never put secrets in committed files, and never print the contents of `*.env` files.
- Prefer Bicep templates over imperative `az <resource> create` commands for new resources.

## Repository layout

- `commit.sh` (bash): stages everything, commits with a timestamp as the message, and pushes.
- `README.md`: repo overview, prerequisites, and links to each folder's README.
- `.gitignore` (root): ignores `.git`, `*.env` and `tmp`.
- `shared/`: shared infrastructure (currently only Mailpit), deployed into its own resource group. See `shared/README.md`.
  - `deploy.sh`: sets `env="test"` (or `"prod"`) and `location` (`centralus`) at the top; it takes no arguments. It sources and exports `./<env>.env` (`set -a`) so the `.bicepparam` file can read the values with `readEnvironmentVariable()`, sets `resource_group` to `$base_name-rg`, then runs `az deployment group create --parameters ./<env>.bicepparam`. Run it from inside `shared/` (`cd shared && ./deploy.sh`), since paths are relative. The `az login`, group delete and group create lines are commented out, so the resource group must already exist.
  - `<env>.env` (`test.env`, `prod.env`): git-ignored (`*.env` in `shared/.gitignore`). Holds `base_name` (the resource name prefix, different per environment) and the passwords `mailpit_ui_password` and `mailpit_smtp_password` (no spaces or colons).
  - `test.bicepparam`, `prod.bicepparam`: committed parameter files (`using './main.bicep'`); the CLI finds the template from the `using` line. They read `base_name` and the passwords from the environment, set `mailpit_name` to `${base_name}-mailpit` (used as both the container group name and its DNS label) and set the usernames (`admin`) directly. `location` is left out, so it defaults to the resource group's.
  - `main.bicep`: entry point. Calls the modules in `modules/`. Outputs `smtp_host` and `web_url`.
  - `modules/aci-mailpit.bicep`: Mailpit (MailHog-compatible SMTP test server) in Azure Container Instances with a public IP and DNS label, exposing SMTP (1025) and the web UI (8025) over plain TCP/HTTP. The image (`ghcr.io/axllent/mailpit:latest`) and ports are fixed `var`s, not settings. ACI is used rather than App Service because App Service only exposes HTTP(S), so SMTP would be unreachable from outside Azure. The web UI and API require basic auth (`MP_UI_AUTH`), and SMTP requires a login (`MP_SMTP_AUTH`) with `MP_SMTP_AUTH_ALLOW_INSECURE=true`, because there is no TLS: credentials travel in plain text, fine for test only. Both are passed as secure environment variables. Outputs `fqdn`, `smtp_host`, `web_url`. The image comes from GitHub Container Registry, not Docker Hub: anonymous Docker Hub pulls from ACI failed with `RegistryErrorResponse`.
- `app/`: app infrastructure, same layout as `shared/` but the deploy script is `create.sh` (`create.sh`, `delete.sh`, `power.sh`, `main.bicep`, `<env>.bicepparam`, git-ignored `<env>.env`). See `app/README.md`. Work on `test` only; don't edit `prod.bicepparam` unless asked (it sets the same params as `test.bicepparam`, with `aspnetcore_environment = 'Production'`).
  - `main.bicep` has `targetScope = 'subscription'` and creates the resource group `${base_name}-rg` itself; `location` defaults to `deployment().location`. Resources inside the group go in as modules with `scope: rg`. Outputs `resource_group_name`, `app_service_plan_id`, `notification_url`, `document_url`, `storage_name`.
  - `modules/app-service-plan.bicep`: Linux App Service plan (`kind: 'linux'`, `reserved: true`; `reserved` is what actually makes it Linux). Named `${base_name}-plan`; SKU from `app_service_plan_sku`, limited to `B1` or `S1` with `@allowed(['B1', 'S1'])` in both the module and `main.bicep` (default `B1`). Outputs `id` and `name`.
  - `modules/notification.bicep`: the notification web app (`Microsoft.Web/sites`, `kind: 'app,linux'`), resource symbol `notification`. Named by `notification_name` (`${base_name}-notification`), which must be globally unique (`<name>.azurewebsites.net`). The runtime `DOTNETCORE|10.0` is written inline in `linuxFxVersion`, not a param or var. HTTPS only, FTPS disabled, TLS 1.2. Called from `main.bicep` as module `notification` (deployment name `notification`). Outputs `notification_name` and `notification_url`.
  - `modules/document.bicep`: the document web app, same settings as `notification.bicep` on the same plan. Named by `document_name` (`${base_name}-document`, globally unique). Takes `storage_name`, references the account as `existing`, and builds the connection string with `listKeys()` inside the module so the key never passes through a module output. Sets it as app setting `Storage__ConnectionString` (`Storage:ConnectionString` in .NET; `__` because `:` isn't allowed in Linux env var names). `main.bicep` passes `storage.outputs.storage_name` (not the param) so the document module waits for the storage account. Outputs `document_name` and `document_url`.
  - `modules/storage.bicep`: storage account (`StorageV2`, `Standard_LRS`, `accessTier: 'Hot'`, HTTPS only, TLS 1.2, `allowBlobPublicAccess: false` because documents are served through the API). Named by `storage_name`, which the `.bicepparam` builds as `${toLower(replace(base_name, '-', ''))}storage` (3-24 lowercase letters and digits, globally unique). Outputs `storage_name` and `blob_endpoint`.
  - `create.sh`: sets `env` and `location` at the top, sources and exports `<env>.env`, then runs `az deployment sub create --name $base_name-app --location $location` (not `group create`), so no pre-existing resource group is needed. Prints the outputs with `--query "properties.outputs" --output jsonc`. A commented-out `jq` + `column` alternative (one row per output) sits below the command, not inside it, because a comment inside a `\` continuation would end the command. `<env>.env` currently holds only `base_name`.
  - `delete.sh`: sets `env` at the top, loads `<env>.env` and runs `az group delete --name $base_name-rg --yes`, so it deletes without asking for confirmation.
  - `power.sh`: takes `on` or `off`; sets `env` and `sku` (keep in step with `app_service_plan_sku`) at the top and loads `<env>.env`, building the resource names the same way as the `.bicepparam` (the storage name with `tr`). `off` stops both web apps, scales the plan to `F1` and sets the storage account's access tier to `Cool`; `on` sets storage to `Hot`, scales the plan to `$sku` and starts both apps. Stopping the apps alone saves nothing, since a paid plan is billed whether its apps run or not. Running `create.sh` resets the storage tier to `Hot`.

There are no build, lint or test commands.

## Hosting

- Azure DevOps Repos (`origin` = `git@ssh.dev.azure.com:v3/tzather/Zuhid/DevOps`), not GitHub, so `gh` CLI commands for PRs and issues won't work here. Use `az repos` or the Azure DevOps web UI instead.
- Default branch: `main`.
