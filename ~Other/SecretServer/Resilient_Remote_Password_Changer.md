---
Title: Secret Server Remote Password Changer for Resilient
Description: Steps to create a Secret Server (Privilege Vault) Remote Password Changer for Resilient. (Originally created in 2021, provided as-is, not maintained.) 
Date: 2021-11-16
Author: Richard Lennert
Modified: 2021-11-16
Product: Thyoctic / Delinea Secret Server | IBM Security Verify Privilege Vault
Template: index
---
# Setting up the Remote Password Changer (RPC) for Resilient in Secret Server

This guide shows the steps needed to create a Secret Server (Privilege Vault) Remote Password Changer for Resilient Web and CLI/SSH accounts. (Originally created in 2021, provided as-is, not maintained.)

This integration adds the capability to perform automatic password rotation and validation of Resilient accounts from Secret Server.

## Prerequisites

The modules in this repository require a Secret Server environment.

This integration was tested with Secret Server version 11.5 and Resilient version 45.

For the password changer for web users `curl` is required to be installed on all Resilient nodes.

SSH connections must be possible from all Secret Server nodes to the Resilient node(s).

The password changer for Resilient requires a privileged account that can run the `resutil resetuser` command in Resilient.

## Setting up the RPC for Resilient Web users in Secret Server

### Create Resilient OS secret
Create a `Unix Account (SSH)` type secret with that user's credentials, set permissions, checkout and password changing as appropriate.

![](resilient_01_os_account.png)

(`Private Key Passphrase` is empty.)

### Create Resilient SSH password changer
Navigate to `Admin > Remote Password Changing`, and click `Configure Password Changers`.

![](resilient_02_add_rpc.png)

Click `Create Password Changer`.

![](resilient_03_new_rpc.png)

Select `Unix Account Custom (SSH)` as the `Base Password Changer`, set `Resilient (SSH)` as the name, then click `Save`.

![](resilient_04_name_rpc.png)

Fill out the forms the following way, set the `Pause` value as shown as well:

*Verify Password*

![](resilient_05_verify_commands.png)

Authenticate as:\
Username: `$[1]$USERNAME`\
Password: `$[1]$PASSWORD`

Commands:
| Order | Command | Pause (ms) |
| ----------- | ----------- | ----------- |
| `1` | `export HISTFILE=/dev/null` | `2000` |
| `2` | `curl -kv -H "Content-Type:application/json" -d '{"email":"$USERNAME", "password":"$CURRENTPASSWORD"}' "https://localhost/rest/session"` | `10000` |
| `3` | `$$CHECKCONTAINS HTTP/1.1 200` | `2000` |

**Note**: This guide was written in a test evinronment, so the `curl` command above used to verify the password uses the `-k` switch, which disables server certificate validation. This should be removed in production environments, like so: `curl -v -H "Content-Type:application/json" -d '{"email":"$USERNAME", "password":"$CURRENTPASSWORD"}' "https://localhost/rest/session"`.

*Change Password:*

![](resilient_06_change_commands.png)

Authenticate as:\
Username: `$[1]$USERNAME`\
Password: `$[1]$PASSWORD`

Commands:
| Order | Command | Pause (ms) |
| ----------- | ----------- | ----------- |
| `1` | `export HISTFILE=/dev/null` | `2000` |
| `2` | `sudo resutil resetuser -email $USERNAME -setpassword` | `2000` |
| `3` | `$[1]$PASSWORD` | `30000` |
| `4` | `$NEWPASSWORD` | `2000` |
| `5` | `$NEWPASSWORD` | `2000` |
| `6` | `$$CHECKCONTAINS User successfully updated` | `2000` |

### Create Secret Template
Navigate to `Admin > Secret Templates` and click `Create Template`.

![](resilient_07_create_template.png)

Provide `Resilient Account` as the name and click `Save`.

![](resilient_08_name_template.png)

Add the following fields to the template on the `Fields` tab:

![](resilient_09_template_fields.png)

On the `Mapping` tab click `Add Mapping`.

![](resilient_10_add_launcher.png)

Map the following values, then click `Save`.

![](resilient_11_config_launcher.png)

Click `Edit` in the `Password Changing` section.

![](resilient_12_add_rpc.png)

Enable `Remote Password Changing` and `Heartbeat`, select the `Resilient (SSH)` password changer, then map the attributes as shown. Click `Save`.

![](resilient_13_config_rpc.png)

### Create Resilient Secret
To use the password changer create a secret using the `Resilient Account` template. For example:

![](resilient_14_test_account.png)

On the `Remote Password Changing` tab in the `Associated Secrets` section add the `Resilient technical account` created previously.

![](resilient_15_test_rpc_config.png)

### Test password changer
Finally, test the heartbeat and password changing functions by clicking the `Heartbeat` and `Change Password Now` buttons. Check the results on the `Audit` tab.

![](resilient_16_smoke_test.png)

## Setting up the RPC for Resilient CLI/SSH users in Secret Server

### Create Resilient OS secret
Create a `Unix Account (SSH)` type secret with that user's credentials, set permissions, checkout and password changing as appropriate.

![](resilient_01_os_account.png)

(`Private Key Passphrase` is empty.)

### Create Secret Template
Navigate to `Admin > Secret Templates` and click `Create Template`.

![](resilient_07_create_template.png)

Provide `Resilient CLI Account` as the name and click `Save`.

![](resilient_17_cli_template.png)

Add the following fields to the template on the `Fields` tab:

![](resilient_18_cli_template_fields.png)

On the `Mapping` tab click `Add Mapping`.

![](resilient_19_cli_template_mapping.png)

Map the following values, then click `Save`.

![](resilient_20_cli_launcher_config.png)

Click `Edit` in the `Password Changing` section.

![](resilient_21_cli_add_rpc.png)

Enable `Remote Password Changing` and `Heartbeat`, select the `Unix Account SUDO Takeover (SSH)` password changer, then map the attributes as shown. Click `Save`.

![](resilient_22_cli_config_rpc.png)

### Create Resilient Secret
To use the password changer create a secret using the `Resilient CLI Account` template. For example:

![](resilient_23_cli_test_account.png)

On the `Remote Password Changing` tab in the `Associated Secrets` section add the `Resilient technical account` created previously.

![](resilient_24_cli_test_rpc_config.png)

### Test password changer
Finally, test the heartbeat and password changing functions by clicking the `Heartbeat` and `Change Password Now` buttons. Check the results on the `Audit` tab.

![](resilient_25_cli_smoke_test.png)
