---
Title: Secret Server Remote Password Changer for Guardium
Description: Steps to create a Secret Server (Privilege Vault) Remote Password Changer for Guardium. (Originally created in 2021, provided as-is, not maintained.) 
Date: 2021-11-13
Author: Richard Lennert
Modified: 2021-11-13
Product: Thyoctic / Delinea Secret Server | IBM Security Verify Privilege Vault
Template: index
---
# Setting up the Remote Password Changer (RPC) for Guardium in Secret Server

This guide shows the steps needed to create a Secret Server (Privilege Vault) Remote Password Changer for Guardium. (Originally created in 2021, provided as-is, not maintained.)

This integration adds the capability to perform automatic password rotation and validation of Guardium Web accounts from Secret Server. The necessary steps are detailed in the Secret Server documentation ![here](https://docs.delinea.com/online-help/secret-server/api-scripting/scripting/powershell-scripts/powershell-winrm/configuring-winrm-powershell/index.htm).

## Prerequisites

The modules in this repository require a Secret Server environment with the ability to run PowerShell scripts set up.

HTTPS connections must be possible from all Secret Server nodes to Guardium's REST API endpoint(s).

The scripts were tested with Secret Server version 11.5 and Guardium version 11.5, on Windows Server 2022 with the system default PowerShell version.

## Create Guardium OAUTH Token secret
The password changer for Guardium requires an OAUTH token, this will be stored in a secret.
Navigate to `Admin > Secret Templates` and click `Create Template`.

![](guardium_01_oauth_template.png)

Provide `Guardium OAUTH Token` as the name and click `Save`.

![](guardium_02_oauth_template_name.png)

Add the following fields to the template:

![](guardium_03_oauth_template_fields.png)

There's no need to configure password changing and launchers for this template, OAUTH information is long lived and can be managed in Guardium directly.
Create a `Guardium OAUTH Token` type secret with Guardium's host, an OAUTH client ID and secret, set permissions, checkout and password changing as appropriate. For example:

![](guardium_04_oauth_secret.png)

## Create Guardium password changer
Navigate to `Admin > Scripts` and create the following two Powershell script resources. Use the `Heartbeat` category for the validate script.

![](guardium_05_validate_script.png)

Use the following script for `ValidateGuardiumPassword`:

```powershell
[System.Net.ServicePointManager]::SecurityProtocol = [System.Net.SecurityProtocolType]::Tls12

#Validate user password in Guardium

$GuardiumHost = $args[0]
$Username = $args[1]
$Password = $args[2]

$Url = "https://" + $GuardiumHost + "/sqlguardnewui?request.preventCache=" + [Math]::Round((Get-Date).ToFileTime() / 10000000 - 11644473600)

$Body = @{
    NewUI = ""
    action = "JLoginUser"
    username = $Username
    password = $Password
}

$Session = ""

$Headers = @{
    "Accept" = "application/json"
}

$Login = Invoke-RestMethod -Uri $Url -Method "POST" -Body $Body -ContentType "application/x-www-form-urlencoded" -TimeoutSec 60 -SessionVariable Session -Headers $Headers

if ($Login.rc -ne 0){
    throw "Invalid Guardium username or password."
    Exit -1
}

$Url = "https://" + $GuardiumHost + "/sqlguardnewui?action=JLogoutUser&newUI=&request.preventCache=" + [Math]::Round((Get-Date).ToFileTime() / 10000000 - 11644473600)

try {
    $Logout = Invoke-RestMethod -Uri $Url -Method "POST" -ContentType "application/json" -TimeoutSec 60 -WebSession $Session
} catch {
    Exit 0
}
```

![](guardium_06_rotate_script.png)

Select the `Password Changing` category for the password change script. Use the following script for `ChangeGuardiumPassword`:

```powershell
[System.Net.ServicePointManager]::SecurityProtocol = [System.Net.SecurityProtocolType]::Tls12

#Rotate user password in Guardium

$GuardiumHost = $args[0]
$Username = $args[1]
$NewPassword = $args[2]
$ClientID = $args[3]
$ClientSecret = $args[4]
$AdminUser = $args[5]
$AdminPassword = $args[6]

$TokenURL = "https://" + $GuardiumHost + "/oauth/token"

$Body = @{
    client_id = $ClientID
    client_secret = $ClientSecret
    grant_type = "password"
    username = $AdminUser
    password = $AdminPassword
}

$Token = Invoke-RestMethod -Uri $TokenURL -Method "POST" -Body $Body -ContentType "application/x-www-form-urlencoded" -TimeoutSec 60

$AccessToken = $Token.access_token

$ChangeUserUrl = "https://" + $GuardiumHost + "/restAPI/user"

$Body = @{
    "password" = $NewPassword
    "confirmPassword" = $NewPassword
    "userName" = $Username
}

$Json = $Body | ConvertTo-Json -Compress

$Headers = @{
    "Authorization" = "Bearer " + $AccessToken
}

Invoke-RestMethod -Uri $ChangeUserUrl -Method "PUT" -Headers $Headers -Body $Json -ContentType "application/json" -TimeoutSec 60
```

Navigate to `Admin > Remote Password Changing`, and click `Configure Password Changers`.

![](guardium_07_open_rpc_screen.png)

Click `Create Password Changer`.

![](guardium_08_create_rpc.png)

Select `Powershell Script` as the `Base Password Changer`, set `Guardium (Powershell)` as the name, then click `Save`.

![](guardium_09_name_rpc.png)

Fill out the forms the following way:

![](guardium_10_setup_rpc.png)
 
*Verify Password:*\
Powershell Script: `ValidateGuardiumPassword`\
Script Args: `$[1]$HOST $USERNAME $PASSWORD`

*Change Password:*\
Powershell Script: `ChangeGuardiumPassword`\
Script Args: `$[1]$HOST $USERNAME $NEWPASSWORD $[1]$CLIENTID $[1]$CLIENTSECRET $[2]$USERNAME $[2]$PASSWORD`

***Important!*** Both `Save` buttons must be clicked on this screen, so the exclamation mark next to the eye icons disappears.

## Create Secret Template

Navigate to `Admin > Secret Templates` and click `Create Template`.

![](guardium_11_web_account_template.png)

Provide `Guardium Web Account` as the name and click `Save`.

![](guardium_12_name_web_template.png)

Add the following fields to the template:

![](guardium_13_web_template_fields.png)

On the `Mapping` tab click `Add Mapping`.

![](guardium_14_add_launcher.png)

Map the following values, then click `Save`.

![](guardium_15_configure_launcher.png)

Click `Edit` in the `Password Changing` section.

![](guardium_16_add_rpc.png)

Enable `Remote Password Changing` and `Heartbeat`, select the `Guardium (Powershell)` password changer, then map the attributes as shown.

![](guardium_17_setup_rpc.png)

For the `Default Privileged Account` provide an AD account that has the necessary privileges to run Powershell scripts on the Web and Distributed Engine nodes (by default a member of Remote Management Users group).

## Create Guardium Secrets

Password changing in Guardium requires an admin account on top of the OAUTH credentials, first create a secret containing these credentials with the `Guardium Web Account` template (e.g. `rest_accessmgr` user).

![](guardium_18_admin_secret.png)

To use the password changer create a secret using the `Guardium Web Account` template. For example:

![](guardium_19_test_account.png)

On the `Remote Password Changing` tab add the following secrets in this exact order to the `Associated Secrets` section.

  1. OUATH Secret
  2. Admin account (same template as this)

Also make sure that the `Change Password Using Privileged Account` is set to the correct technical user.

![](guardium_20_test_account_rpc_setup.png)

## Test password changer
Finally, test the heartbeat and password changing functions by clicking the `Heartbeat` and `Change Password Now` buttons. Check the results on the `Audit` tab.

![](guardium_21_smoke_test.png)

## Troubleshooting

In case of technical issues it is recommended to run the scripts manually on one of the Secret Server nodes to determine whether the root cause is in the scripts themselves or in the Secret Server configuration. Command line parameters should be replaced with hardcoded values in this case (`$args[N]` lines in the beginning).

By default Secret Server (as of version 10.7) doesn't include any messages printed by PowerShell scripts in any logs, so manual logging to a text file should temporarily be added to aid troubleshooting. For example:

```powershell
$Variable | Out-File -FilePath "C:\path\to\file.log" -Append
```
