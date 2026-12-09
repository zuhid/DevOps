# Shared infrastructure

Bicep templates for infrastructure shared across projects, deployed into its own Azure resource group per environment (`test`, `prod`).

## What gets deployed

**Mailpit**, a test SMTP server with a web UI for reading captured mail, running in Azure Container Instances with a public DNS name:

| Service | Address | Auth |
| --- | --- | --- |
| SMTP | `<base_name>-mailpit.<region>.azurecontainer.io:1025` | user `admin`, password `mailpit_smtp_password` |
| Web UI and API | `http://<base_name>-mailpit.<region>.azurecontainer.io:8025` | user `admin`, password `mailpit_ui_password` |

There is no TLS, so SMTP and web credentials travel in plain text. Use it for test mail only.

ACI is used instead of App Service because App Service only exposes HTTP(S), so SMTP would not be reachable from outside Azure. The image is pulled from GitHub Container Registry (`ghcr.io/axllent/mailpit`), because anonymous Docker Hub pulls from ACI fail.

## Files

| File | Purpose |
| --- | --- |
| `deploy.sh` | Deploys the chosen environment |
| `power.sh` | Stops or starts the Mailpit container group to save cost |
| `main.bicep` | Entry point; calls the modules and outputs `smtp_host` and `web_url` |
| `modules/aci-mailpit.bicep` | Mailpit container group |
| `test.bicepparam`, `prod.bicepparam` | Parameter values per environment |
| `test.env`, `prod.env` | Resource name prefix and passwords (git-ignored, create them yourself) |

## Setup

Create `test.env` (and `prod.env`) in this folder. They are git-ignored and must never be committed:

```sh
# resource name prefix: the resource group is <base_name>-rg, Mailpit is <base_name>-mailpit
base_name=my-shared-test

# no spaces or colons
mailpit_ui_password=change-me
mailpit_smtp_password=change-me
```

The Mailpit name is also its DNS label, so `base_name` must make it unique in the region.

## Deploy

1. Set `env="test"` or `env="prod"` at the top of `deploy.sh`.
2. Sign in with `az login`, and make sure the resource group `<base_name>-rg` exists (the create and delete lines in `deploy.sh` are commented out).
3. Run it from this folder:

   ```sh
   cd shared
   ./deploy.sh
   ```

The deployment outputs `smtp_host` and `web_url`. You can find them on the deployment in the Azure portal, under the resource group's **Deployments**.

## Stop and start

Container Instances bills only while the container group runs, so stop Mailpit when you don't need it. `power.sh` uses the `env` set at its top (`test` by default); run it from this folder:

```sh
cd shared
./power.sh off   # stop the container group
./power.sh on    # start it again
```

Every setting is kept. The public IP may change on start, but the DNS name stays the same, so `smtp_host` and `web_url` still work. Mailpit keeps mail in memory, so stopping it deletes every stored message.
