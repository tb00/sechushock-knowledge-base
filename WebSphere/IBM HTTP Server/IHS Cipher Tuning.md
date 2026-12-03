---
Title: Adjust SSL ciphers in IBM HTTP Server
Description: Customize SSL ciphers on IBM IHS.
Date: 2019-07-18
Modified: 2026-12-03
Author: Tamas Bures, Tibor Bősze
---
# Adjust SSL ciphers in IBM HTTP Server

This article supersedes an old snippet originally authored by Tamás. The original is retained below for reference, followed by new content which aims to:

- Include exact versions this article applies to
- Give context on why this is not just another Apache config example
- Explain where the difference between IHS and Apache comes from
- Precisely point the reader to the specification/further documentation
- Cover configuration with correct syntax and semantics
- Provide a reasonably secure sample configuration snippet

## The original content

1. Open the `<IHS/Apache install dir>/conf/httpd.conf` file with a text editor.
2. Locate the SSL virtual host in your config file:

	```
	Listen 443
	<VirtualHost *:443>
		ServerName ihs.ibm.hu
		DocumentRoot "/opt/IBM/WebSphere/HTTPServer/htdocs"
		ErrorLog logs/ssl_error.log
		LogLevel Debug
		SSLEnable
		SSLClientAuth None
		SSLServerCert ihs_wildcard_cert
		...
	</VirtualHost>
	```
3. Adjust the ciphers with the following keyword inside teh `<VirtualHost>` definition:

	```
	SSSLCipherSpec <cipher name> (for example: TLSv12 TLS_ECDHE_RSA_WITH_AES_128_CBC_SHA256)
	```

4. Save the changes when you are done and restart the server.

## A complete rewrite

### TD;DR

Directive `SSLCipherSuite` will not work, as GSKit based `mod_ibm_ssl` is used by IBM HTTP Server, not OpenSSL based `mod_ssl`.

Basic syntax:
```
SSLCipherSpec [ protocol-name ] [+|-] cipher-name [[+|-] cipher-name ...]
```
**NOTE:** Multiple `SSLCipherSpec` entries are evaluated top-to-bottom, first-to-last, setting cipher preference order.

Reference: [official IBM documentation](https://www.ibm.com/docs/en/ibm-http-server/9.0.5?topic=communications-ssl-directives#rihs_ssldirs__SSLCipherSpec__title__1)

### Versions, dependencies, SSL modules

IBM HTTP Server (IHS) 9.0.5.0 was released on June 28 2019, and as of December 2026, the latest version is 9.0.5.29 (Q3 quarterly update, Fix Pack 29). IHS 9.0.5 is built on Apache HTTP Server 2.4.12 but includes applicable security fixes backported from newer upstream Apache HTTP Server versions.

- Applying the latest cumulative security interim fix on top of 9.0.5.29 brings its security patch parity up through Apache HTTP Server 2.4.69.
- Because IBM backports security patches onto its original 2.4.12 baseline rather than rebasing the core binary version string, automated vulnerability scanners checking only banner or version numbers often report false positives for CVEs already resolved in 9.0.5.29.
- See list of APARs and CVE coverage on the [IBM HTTP Server Version 9.0 Fix List](https://www.ibm.com/support/pages/fix-list-ibm-http-server-version-90).

IHS 9.0.5.29 does not use OpenSSL for its SSL/TLS operations, it uses **IBM Global Security Kit (GSKit) version 8.0.60.5** instead. One can confirm the GSKit version by running `gskver.sh`.

- IHS replaces `mod_ssl` and OpenSSL `mod_ibm_ssl` module backed by GSKit. Even if OpenSSL is installed on the operating system, IHS does not load or link against it.
- CVEs against Apache related to OpenSSL do not apply to IHS.
- The command `apachectl -V` will list the CVE ids of included vulnerability fixes in the server itself, but it will not list vulnerabilities from the GSKit TLS security library.
- IBM publishes GSKit APARs and security bulletin to track cryptographic flaws in GSKit.

### Fundamental differences between Apache and IHS SSL configuration

As IHS is based on Apache, one might intuitively assume that [generating a hardened SSL configuration for Apache 2.4.12](https://www.ssl.org/server-config-generator#server=apache&version=2.4.12) would work, but unfortunately that is not the case. The module `mod_ibm_ssl` exposes [SSL directives](https://www.ibm.com/docs/en/ibm-http-server/9.0.5?topic=communications-ssl-directives) which differ in syntax from the [directives of `mod_ssl`](https://httpd.apache.org/docs/current/mod/mod_ssl.html).

Further, the names of cipher suites copied over from Apache `mod_ssl` configuration might not work with IHS/GSKit. GSKit expects official IANA/RFC names (or hex codes), while OpenSSL uses its own condensed dash-separated syntax and supports additional keywords.

To cite a modern example, **ECDHE with ECDSA & AES-128-GCM** is available in both but is referenced with different naming convensions:
- GSKit / IANA: `TLS_ECDHE_ECDSA_WITH_AES_128_GCM_SHA256` (or hex `C02B`)
- OpenSSL: `ECDHE-ECDSA-AES128-GCM-SHA256`

One can determine the list of ciphers supported in a particular version of IHS by configuring it to load `mod_ibm_ssl` and running `bin/apachectl -t -f path/to/httpd.conf -DDUMP_SSL_CIPHERS`.

### Hardening SSL cipher configuration in IHS

Readers are advised take conscious decisions before altering web server configuration rather than just copying and pasting content. The following sequence of steps shall serve as general advice:

0. Check supported ciphers in the specific target IHS version via `-DDUMP_SSL_CIPHERS`, as described above.
1. Decide which ciphers to use, see [mapping of IANA to OpenSSL names](https://www.ssl.org/cipher-suite-mapping) and pick secure ones only.
2. Use standard IANA/RFC names: enable using their full names, such as `TLS_ECDHE_ECDSA_WITH_AES_128_GCM_SHA256`.
3. For **TLS 1.2**, match ciphers to certificate type:
    - `ECDHE_RSA` ciphers work with RSA keypair based certificates.
    - `ECDHE_ECDSA` ciphers require an Elliptic Curve (ECC) based certificates.
4. Backup first, then make changes. Stage and test configuration before rollout.

Example with reasonably secure protocols and ciphers (as of 2026):
```apacheconf
<VirtualHost *:443>
    ServerName example.com
    SSLEnable
    KeyFile /opt/IBM/HTTPServer/conf/key.kdb
    SSLStashFile /opt/IBM/HTTPServer/conf/key.sth

    # Enable TLS 1.2 and TLS 1.3 only
    SSLProtocolDisable SSLv2 SSLv3 TLSv10 TLSv11
    SSLProtocolEnable TLSv12 TLSv13

    # Clear default ciphers first
    SSLCipherSpec ALL NONE

    # TLS 1.3 Ciphers (with both ECDSA and RSA certificates)
    SSLCipherSpec TLSv13 TLS_AES_128_GCM_SHA256
    SSLCipherSpec TLSv13 TLS_AES_256_GCM_SHA384
    SSLCipherSpec TLSv13 TLS_CHACHA20_POLY1305_SHA256

    # TLS 1.2 ECDSA Ciphers (requires an ECC certificate in key.kdb)
    SSLCipherSpec TLSv12 TLS_ECDHE_ECDSA_WITH_AES_128_GCM_SHA256
    SSLCipherSpec TLSv12 TLS_ECDHE_ECDSA_WITH_AES_256_GCM_SHA384
    SSLCipherSpec TLSv12 TLS_ECDHE_ECDSA_WITH_CHACHA20_POLY1305_SHA256

    # TLS 1.2 RSA Ciphers (with RSA cert for legacy fallback)
    SSLCipherSpec TLSv12 TLS_ECDHE_RSA_WITH_AES_128_GCM_SHA256
    SSLCipherSpec TLSv12 TLS_ECDHE_RSA_WITH_AES_256_GCM_SHA384
</VirtualHost>
```
