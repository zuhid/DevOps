@description('Name of the container group, also used as its DNS label: the host becomes <name>.<region>.azurecontainer.io (must be unique in the region)')
param name string

@description('Username for the web UI and API (basic auth)')
param mailpit_ui_username string

@secure()
@description('Password for the web UI and API (no spaces or colons)')
param mailpit_ui_password string

@description('Username for SMTP authentication')
param mailpit_smtp_username string

@secure()
@description('Password for SMTP authentication (no spaces or colons)')
param mailpit_smtp_password string

@description('Azure region for the container group')
param location string = resourceGroup().location

var mailpit_container_image = 'ghcr.io/axllent/mailpit:latest'
var mailpit_smtp_port = 1025 // Mailpit's default SMTP port
var mailpit_web_port = 8025 // Mailpit's default web UI port

var ports = [
  {
    port: mailpit_smtp_port
    protocol: 'TCP'
  }
  {
    port: mailpit_web_port
    protocol: 'TCP'
  }
]

resource container_group 'Microsoft.ContainerInstance/containerGroups@2023-05-01' = {
  name: name
  location: location
  properties: {
    osType: 'Linux'
    restartPolicy: 'Always'
    containers: [
      {
        name: 'mailpit'
        properties: {
          image: mailpit_container_image
          ports: ports
          environmentVariables: [
            {
              // basic auth for the web UI and API, format "user:password"
              name: 'MP_UI_AUTH'
              secureValue: '${mailpit_ui_username}:${mailpit_ui_password}'
            }
            {
              // SMTP auth, format "user:password"
              name: 'MP_SMTP_AUTH'
              secureValue: '${mailpit_smtp_username}:${mailpit_smtp_password}'
            }
            {
              // there is no TLS, so Mailpit must be told to accept logins over plain SMTP
              name: 'MP_SMTP_AUTH_ALLOW_INSECURE'
              value: 'true'
            }
          ]
          resources: {
            requests: {
              cpu: 1
              memoryInGB: json('0.5')
            }
          }
        }
      }
    ]
    ipAddress: {
      type: 'Public'
      dnsNameLabel: name
      ports: ports
    }
  }
}

output fqdn string = container_group.properties.ipAddress.fqdn
output smtp_host string = '${container_group.properties.ipAddress.fqdn}:${mailpit_smtp_port}'
output web_url string = 'http://${container_group.properties.ipAddress.fqdn}:${mailpit_web_port}'
