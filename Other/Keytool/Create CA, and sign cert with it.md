[metadata]: # (/*
Title: Create CA, and sign cert with it
Description: 
Author: Adam Bulla
Template: index
*/)
## Create CA cert for signing

```bash
keytool -genkey -alias ISIMCA -keystore ISIMCA_keystore.pfx -storetype PKCS12 -dname CN=$FQDN,C=CH -ext san=dns:$HOSTNAME,ip:$IP -keyalg RSA -validity 3600 -keysize 4096
```

### Validate cert is in keystore

```bash
keytool -list -v -keystore ISIMCA_keystore.pfx -storetype PKCS12
```

### Export the cert if needed

```bash
keytool -export -alias ISIMCA -keystore ISIMCA_keystore.pfx -storetype PKCS12 -rfc -file cert.cer
```

## Sign the CSR with the CA cert

```bash
keytool.exe -gencert -alias ISIMCA -keystore ISIMCA_keystore.pfx -storetype PKCS12 -rfc -infile <CERTIFICATE REQUEST NAME> -outfile agent.cer
```

<!--script src="https://cdn.jsdelivr.net/npm/vue/dist/vue.js"></script>
<script type="text/javascript">
  var app = new Vue({
  el: 'article',
  data: {
    hostname: "",
    port: "",
    path:"",
    label:"",
    password:"",
    username:""
  }
})
</script-->
