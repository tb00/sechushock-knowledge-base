[metadata]: # (/*
Title: Query users and/or groups DN from Active Directory.
Description: Because basic LDAP query is out of MS' scope...
Date: 2019-04-17
Author: Tamas Bures
Template: index
*/)

# Query users and/or groups DN from Active Directory.

1. Open a Windows Command Prompt.
2. Use the following command:

## Users

```bash
dsquery user -name <known username>
```

**For example:**
	
```
dsquery user -name A*
```
	
**Example output:**

```
dsquery user -name A*

"CN=Administrator,CN=Users,DC=hu,DC=ibm,DC=isec,DC=com"
"CN=Alison Greene,CN=Users,DC=hu,DC=ibm,DC=isec,DC=com"
```

## Groups

```bash
dsquery group -name <known group name>
```

**For example:**
	
```
dsquery group -name A*
```
	
**Example output:**

```
dsquery group -name A*

"CN=Administrators,CN=Builtin,DC=hu,DC=ibm,DC=isec,DC=com"
"CN=Access Control Assistance Operators,CN=Builtin,DC=hu,DC=ibm,DC=isec,DC=com"
"CN=Account Operators,CN=Builtin,DC=hu,DC=ibm,DC=isec,DC=com"
"CN=Allowed RODC Password Replication Group,CN=Users,DC=hu,DC=ibm,DC=isec,DC=com"
```
