[metadata]: # (/*
Title: Reset Password through multiple RDP
Description: How to change the password in an inner layer of Remote Desktop, through multiple Remote Desktop sessions.
Author: Adam Bulla
Date: 2019-08-09
Template: index
*/)

# How to reset password through multiple levels of RDP

When in a nested Remote Desktop Session, using the regular CTRL-ALT-DEL, or CTRL-ALT-END hotkeys only brings up the respective menus of the host machine, or the outer layer of RDP. 

To reach the password change menu of the inner RDP, use the on screen keyboard of the inner machine, and try using that to hit CTRL-ALT-END.

Steps:

* Run *osk.exe*
* Hit the CTRL ALT and END keys.
* If the previous didn't work, try holding the CTRL and ALT buttons on the phisical keyboard, and pressing the END key on the inner RDP machine.


As seen here:

[https://social.technet.microsoft.com/Forums/windowsserver/en-US/9c2ea402-087a-40a0-83de-170b49fdaac5/how-to-change-password-in-rdp-session?forum=winserverTS](https://social.technet.microsoft.com/Forums/windowsserver/en-US/9c2ea402-087a-40a0-83de-170b49fdaac5/how-to-change-password-in-rdp-session?forum=winserverTS)
