[metadata]: # (/*
Title: Windows Update stucks on Windows 7
Description: Microsoft changed the Update mechanism in Windows, and if you have a pretty old Windows 7 installation, the Windows Update Service will take forever to find and apply patches.
Author: Tamas Bures
Date: 2016-08-18
Template: index
*/)

# Windows Update stucks on Windows 7
Microsoft changed the Update mechanism in Windows, and if you have a pretty old Windows 7 installation, the Windows Update Service will take forever to find and apply patches.
## Prerequisites
- Installed Windows 7 SP 1
- Download the following packages:
	- Windows Update Service fix
		- [32 bit](http://www.microsoft.com/downloads/details.aspx?FamilyId=fcd6bf5d-f004-4ca3-aa7e-1de462b91dd0)
		- [64 bit](http://www.microsoft.com/downloads/details.aspx?FamilyId=4fe566bd-31b1-4413-8c4c-412b52533669)
	- [April 2015 update](https://support.microsoft.com/en-us/kb/3020369)
	- [Julay 2016 update](https://support.microsoft.com/en-us/kb/3172605)

## Installation

### Stop Windows Update Service

1. Open Control Panel - Administration Tools - Services
2. Search for `Windows Update Service` and stop it

### Install Windows Update Service fix

1. Start the installer and go through the sections.

### Install April 2015 fix

1. Open Control Panel - Administration Tools - Services
2. Search for `Windows Update Service` and stop it
3. Start the installer and go through the sections.

### Install July 2016 fix

1. Open Control Panel - Administration Tools - Services
2. Search for `Windows Update Service` and stop it
3. Start the installer and go through the sections.

# Updating Windows
If the configuration was successful, Windows Update now should find the new patches and you can install them.

# Resources
[Compact guide from SuperUser](http://superuser.com/a/996072)
