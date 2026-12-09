using './main.bicep'

// test environment; passwords come from test.env (git-ignored), exported by deploy.sh
var base_name = readEnvironmentVariable('base_name')

// location is left out: main.bicep defaults it to the resource group's location
param mailpit_name = '${base_name}-mailpit'
param mailpit_ui_username = 'admin'
param mailpit_ui_password = readEnvironmentVariable('mailpit_ui_password')
param mailpit_smtp_username = 'admin'
param mailpit_smtp_password = readEnvironmentVariable('mailpit_smtp_password')
