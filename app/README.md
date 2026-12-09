# App infrastructure

Bicep templates for the app, deployed per environment (`test`, `prod`).

## What gets deployed

| Resource | Name | Notes |
| --- | --- | --- |
| Resource group | `<base_name>-rg` | Created by the template itself |
| App Service plan | `<base_name>-plan` | Linux; tier `B1` (Basic) or `S1` (Standard), set by `app_service_plan_sku` in `<env>.bicepparam` |
| Web app (notification) | `<base_name>-notification` | Linux, .NET 10 (`DOTNETCORE\|10.0`), HTTPS only, FTP off, TLS 1.2 minimum. Served at `https://<base_name>-notification.azurewebsites.net`, so the name must be unique across Azure |
| Web app (document) | `<base_name>-document` | Same settings as the notification app, on the same plan. Served at `https://<base_name>-document.azurewebsites.net`, so the name must be unique across Azure. Gets the storage connection string as the app setting `Storage__ConnectionString` (read in .NET as `Storage:ConnectionString`) |
| Storage account | `<base_name>storage`, lowercased with hyphens removed | `StorageV2`, `Standard_LRS`, `Hot` access tier, HTTPS only, TLS 1.2 minimum, no public blob access (documents are served through the API, not by blob URL). Name must be 3-24 lowercase letters and digits and unique across Azure |

The template is deployed at subscription scope (`az deployment sub create`) so that it can create the resource group itself. Resources inside the group are modules with `scope: rg`.

The document app's connection string is built inside `modules/document.bicep` with `listKeys()` on the existing storage account, so the account key is never passed through a module output (outputs are visible in the deployment history). The document module takes the storage account name from the storage module's output, which makes it wait until the account exists.

## Files

| File | Purpose |
| --- | --- |
| `create.sh` | Deploys the chosen environment and prints the outputs |
| `delete.sh` | Deletes the chosen environment's resource group and everything in it |
| `power.sh` | Turns the environment off (stops the web apps, scales the plan down to Free, moves storage to Cool) or back on |
| `main.bicep` | Entry point (subscription scope); creates the resource group, calls the modules, and outputs `resource_group_name`, `app_service_plan_id`, `notification_url`, `document_url` and `storage_name` |
| `modules/app-service-plan.bicep` | Linux App Service plan |
| `modules/notification.bicep` | Notification web app (Linux, .NET 10) |
| `modules/document.bicep` | Document web app (Linux, .NET 10), with the storage connection string as an app setting |
| `modules/storage.bicep` | Storage account for the documents |
| `test.bicepparam`, `prod.bicepparam` | Parameter values per environment |
| `test.env`, `prod.env` | Resource name prefix (git-ignored, create them yourself) |

## Setup

Create `test.env` (and `prod.env`) in this folder. They are git-ignored (`*.env` in the root `.gitignore`) and must never be committed:

```sh
# resource name prefix: <base_name>-rg, <base_name>-plan, <base_name>-notification,
# <base_name>-document and <base_name>storage (lowercased, hyphens removed)
base_name=my-app-test
```

## Create

1. Set `env="test"` or `env="prod"` and `location` at the top of `create.sh`.
2. Sign in with `az login`.
3. Run it from this folder:

   ```sh
   cd app
   ./create.sh
   ```

The deployment is named `<base_name>-app` and shows up in the Azure portal under the subscription's **Deployments**. When it finishes, `create.sh` prints the outputs as JSON (`--query "properties.outputs" --output jsonc`). A commented-out alternative at the bottom of the script uses `jq` to print one row per output instead.

## Delete

`delete.sh` deletes the resource group `<base_name>-rg` and every resource in it. It runs `az group delete --yes`, so it **does not ask for confirmation**, and it cannot be undone.

1. Set `env="test"` or `env="prod"` at the top of `delete.sh`.
2. Run it from this folder:

   ```sh
   cd app
   ./delete.sh
   ```

## Power off and on

`power.sh` saves money while the environment is not in use, without deleting anything.

| Command | What it does |
| --- | --- |
| `./power.sh off` | Stops the notification and document web apps, scales the App Service plan down to `F1` (Free) and moves the storage account to the `Cool` access tier |
| `./power.sh on` | Moves the storage account back to `Hot`, scales the plan back up to `sku`, then starts both web apps |

Stopping a web app alone saves nothing: the App Service plan is billed for as long as it exists at a paid tier, whether its apps run or not. Moving the plan to `F1` stops that charge and keeps every setting.

The storage account cannot be stopped, so `off` switches its default access tier to `Cool`: storing data costs less, reading it costs more, which suits an environment nobody is using. `on` switches it back to `Hot`. Blobs without a tier of their own follow the account tier, and each switch adds a small one-off charge per blob. The storage account name is worked out the same way as in `<env>.bicepparam` (`base_name` lowercased, hyphens removed, plus `storage`). Running `create.sh` also sets the tier back to `Hot`, since `modules/storage.bicep` sets `accessTier: 'Hot'`.

1. Set `env="test"` or `env="prod"` at the top of `power.sh`, and set `sku` to the same tier as `app_service_plan_sku` in `<env>.bicepparam` (`B1` or `S1`).
2. Run it from this folder:

   ```sh
   cd app
   ./power.sh off   # or: ./power.sh on
   ```
