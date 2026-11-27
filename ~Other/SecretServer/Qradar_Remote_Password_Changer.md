---
Title: Secret Server Remote Password Changer for QRadar
Description: Steps to create a Secret Server (Privilege Vault) Remote Password Changer for QRadar. (Originally created in 2021, provided as-is, not maintained.) 
Date: 2021-11-16
Author: Richard Lennert
Modified: 2021-11-16
Product: Thyoctic / Delinea Secret Server | IBM Security Verify Privilege Vault
Template: index
---
# Setting up the Remote Password Changer (RPC) for QRadar in Secret Server

This guide shows the steps needed to create a Secret Server (Privilege Vault) Remote Password Changer for QRadar. (Originally created in 2021, provided as-is, not maintained.)

This integration adds the capability to perform automatic password rotation and validation of QRadar accounts from Secret Server.

## Prerequisites

The modules in this repository require a Secret Server environment with the ability to run PowerShell scripts set up. The necessary steps are detailed in the Secret Server documentation [here](https://docs.delinea.com/online-help/secret-server/api-scripting/scripting/powershell-scripts/powershell-winrm/configuring-winrm-powershell/index.htm).

HTTPS connections must be possible from all Secret Server nodes to QRadar's REST API endpoint(s) for the RPC for web users.
SSH connections must be possible from all Secret Server nodes to QRadar for the RPC for the `root` account.

The scripts were tested with Secret Server version 11.5 and QRadar REST API version 20.0, on Windows Server 2022 with the system default PowerShell version.

## Troubleshooting

In case of technical issues it is recommended to run the scripts manually on one of the Secret Server nodes to determine whether the root cause is in the scripts themselves or in the Secret Server configuration. Command line parameters should be replaced with hardcoded values in this case (`$args[N]` lines in the beginning).

By default Secret Server (as of version 10.7) doesn't include any messages printed by PowerShell scripts in any logs, so manual logging to a text file should temporarily be added to aid troubleshooting. For example:

```powershell
$Variable | Out-File -FilePath "C:\path\to\file.log" -Append
```

## Setting up the RPC for QRadar Web users in Secret Server

### Before getting started
The following information is needed from QRadar to set up a password changer.
- QRadar API key
- QRadar host and port information
- An account whose password will be changed

### Create QRadar API Key secret
The password changer for QRadar requires an API key, this will be stored in a secret.
Navigate to `Admin > Secret Templates` and click `Create Template`.

![](qradar_01_new_apikey_template.png)

Provide `QRadar API Key` as the name and click `Save`.

![](qradar_02_apikey_template_name.png)

Add the following fields to the template:

![](qradar_03_apikey_template_fields.png)

There's no need to configure password changing and launchers for this template, API keys are long lived and are managed in QRadar directly.
Create a `QRadar API Key` type secret with QRadar's host and its API Key, set permissions, checkout and password changing as appropriate. For example:

![](qradar_04_apikey_secret.png)

### Create QRadar password changer
Navigate to `Admin > Scripts` and create the following two Powershell script resources. Use the `Heartbeat` category for the validate script.

![](qradar_05_validate_script.png)
 
Use the following script for `ValidateQradarPassword`:

```powershell
[System.Net.ServicePointManager]::SecurityProtocol = [System.Net.SecurityProtocolType]::Tls12

#Validate user password in QRadar

$QRadarHost = $args[0]
$Username = $args[1]
$Password = $args[2]
$Url = "https://" + $QRadarHost + "/api/access/login_attempts"

$Text = $Username + ":" + $Password
$Bytes = [System.Text.Encoding]::UTF8.GetBytes($Text)
$EncodedText =[Convert]::ToBase64String($Bytes)

$Headers = @{
    "Authorization" = "Basic " + $EncodedText
    "Version" = "20.0"
}

$Response = Invoke-RestMethod -Uri $Url -Headers $Headers -TimeoutSec 60
```

Select the `Password Changing` category for the password change script. 

![](qradar_06_change_script.png)
 
Use the following script for `ChangeQradarPassword`:

```powershell
[System.Net.ServicePointManager]::SecurityProtocol = [System.Net.SecurityProtocolType]::Tls12

#Rotate user password in QRadar

$QRadarHost = $args[0]
$Username = $args[1]
$NewPassword = $args[2]
$APIToken = $args[3]

$UsersUrl = "https://" + $QRadarHost + "/api/staged_config/access/users"

$Headers = @{
    "Version" = "20.0"
    "SEC" = $APIToken
    "accept" = "application/json"
}

$Users = Invoke-RestMethod -Uri $UsersUrl -Headers $Headers -TimeoutSec 60

foreach($User in $Users){
    if($User.username -eq $Username){
        $UserID = $User.id
        break
    }
}

if($UserID -eq $null){
    throw "User [" + $Username + "] not found in QRadar."
}

$ChangeUserUrl = $UsersUrl + "/" + $UserID

$Body = @{
    "password" = $NewPassword
    "local_only_account" = $False
}

$Json = $Body | ConvertTo-Json -Compress

$Result = Invoke-RestMethod -Uri $ChangeUserUrl -Method "POST" -Headers $Headers -Body $Json -ContentType "application/json" -TimeoutSec 60
```

Navigate to `Admin > Remote Password Changing`, and click `Configure Password Changers`.

![](qradar_07_add_password_changer.png)

Click `Create Password Changer`.

![](qradar_08_new_password_changer.png)

Select `Powershell Script` as the `Base Password Changer`, set `QRadar (Powershell)` as the name, then click `Save`.

![](qradar_09_name_password_changer.png)

Fill out the forms the following way:

![](qradar_10_rpc_setup.png)

*Verify Password:*\
Powershell Script: `ValidateQradarPassword`\
Script Args: `$[1]$HOST $USERNAME $PASSWORD`

*Change Password:*\
Powershell Script: `ChangeQradarPassword`\
Script Args: `$[1]$HOST $USERNAME $NEWPASSWORD $[1]$PASSWORD`

***Important!*** Both `Save` buttons must be clicked on this screen, so the exclamation mark next to the eye icons disappears.

### Create Secret Template
Navigate to `Admin > Secret Templates` and click `Create Template`.

![](qradar_11_new_secret_template.png)

Provide `QRadar Account` as the name and click `Save`.

![](qradar_12_secret_template_name.png)

Add the following fields to the template:

![](qradar_13_secret_template_fields.png)

On the `Mapping` tab click `Add Mapping`.

![](qradar_14_set_launcher.png)

Map the following values, then click `Save`.

![](qradar_15_configure_launcher.png)

Click `Edit` in the `Password Changing` section.

![](qradar_16_configure_template_rpc.png)

Enable `Remote Password Changing` and `Heartbeat`, select the `QRadar (Powershell)` password changer, then map the attributes as shown and click `Save`.

![](qradar_17_set_up_rpc.png)

For the `Default Privileged Account` provide an AD account that has the necessary privileges to run Powershell scripts on the Web and Distributed Engine nodes (by default a member of Remote Management Users group).

### Create QRadar Secret
To use the password changer create a secret using the `QRadar Account` template. For example:

![](qradar_18_create_qradar_secret.png)

On the `Remote Password Changing` tab in the `Associated Secrets` section add the `QRadar API key` account created previously. Also make sure that the `Change Password Using Privileged Account` is set to the correct technical user.

![](qradar_19_account_rpc_settings.png)
 
### Test password changer
Finally, test the heartbeat and password changing functions by clicking the `Heartbeat` and `Change Password Now` buttons. Check the results on the `Audit` tab.

![](qradar_20_smoketest.png)

## Setting up the RPC for QRadar SSH users in Secret Server

### Create QRadar SSH password changer
Navigate to `Admin > Remote Password Changing`, and click `Configure Password Changers`.

![](qradar_07_add_password_changer.png)

Click `Create Password Changer`.

![](qradar_08_new_password_changer.png)

Select `Unix Account Custom (SSH)` as the `Base Password Changer`, set `QRadar root (SSH)` as the name, then click `Save`.

![](qradar_21_cli_rpc_name.png)

Fill out the forms the following way, set the `Pause` value as shown as well:
(*Tip*: Basically only one change needs to be made from the OOTB RPC, the line injecting the current current password in the `Change Password` step must be removed, everything else can stay as is.)

*Verify Password:*

![](qradar_22_cli_verify_commands.png)

Authenticate as:\
Username: `$USERNAME`\
Password: `$CURRENTPASSWORD`

Commands:
(*empty*)

*Change Password:*

![](qradar_23_cli_change_commands.png)

Authenticate as:\
Username: `$USERNAME`\
Password: `$CURRENTPASSWORD`

Commands:
| Order | Command | Pause (ms) |
| ----------- | ----------- | ----------- |
| `1` | `passwd` | `2000` |
| `2` | `$NEWPASSWORD` | `2000` |
| `3` | `$NEWPASSWORD` | `30000` |

### Create Secret Template
Navigate to `Admin > Secret Templates` and click `Create Template`.

![](qradar_11_new_secret_template.png)

Provide `QRadar root account` as the name and click `Save`.

![](qradar_24_cli_create_template.png)

Add the following fields to the template on the `Fields` tab:

![](qradar_25_cli_template_fields.png)

On the `Mapping` tab click `Add Mapping`.

![](qradar_26_cli_add_launcher.png)

Map the following values, then click `Save`.

![](qradar_27_cli_config_launcher.png)

Click `Edit` in the `Password Changing` section.

![](qradar_28_cli_add_rpc.png)

Enable `Remote Password Changing` and `Heartbeat`, select the `QRadar root (SSH)` password changer, then map the attributes as shown. Click `Save`.

![](qradar_29_cli_config_rpc.png)

### Create QRadar root Secret
To use the password changer create a secret using the `QRadar root account` template. For example:

![](qradar_30_cli_test_account.png)

On the `Remote Password Changing` tab in the `Associated Secrets` section add the secret itself needs to be referenced, for the RPC to work properly.

![](qradar_31_cli_test_rpc_config.png)

### Test password changer
Finally, test the heartbeat and password changing functions by clicking the `Heartbeat` and `Change Password Now` buttons. Check the results on the `Audit` tab.

![](qradar_32_cli_smoke_test.png)
