@description('Azure region for all resources')
param location string = resourceGroup().location

@description('Name of the Mailpit container group, also used as its DNS label (must be unique in the region)')
param mailpit_name string

@description('Username for the Mailpit web UI and API')
param mailpit_ui_username string

@secure()
@description('Password for the Mailpit web UI and API (no spaces or colons)')
param mailpit_ui_password string

@description('Username for Mailpit SMTP authentication')
param mailpit_smtp_username string

@secure()
@description('Password for Mailpit SMTP authentication (no spaces or colons)')
param mailpit_smtp_password string

module mailpit 'modules/aci-mailpit.bicep' = {
  name: 'aci-mailpit'
  params: {
    name: mailpit_name
    location: location
    mailpit_ui_username: mailpit_ui_username
    mailpit_ui_password: mailpit_ui_password
    mailpit_smtp_username: mailpit_smtp_username
    mailpit_smtp_password: mailpit_smtp_password
  }
}

output smtp_host string = mailpit.outputs.smtp_host
output web_url string = mailpit.outputs.web_url
