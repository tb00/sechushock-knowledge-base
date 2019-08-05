[metadata]: # (/*
Title: How to redirect HTTP to HTTPS in IBM HTTP Server or Apache HTTP Server
Description: Redirect all traffic coming on port 80 to port 443.
Date: 2019-07-08
Author: Tamas Bures
Template: index
*/)
## Redirect HTTP to HTTPS

1. Open the `<IHS/Apache install dir>/conf/httpd.conf` file with a text editor.
2. Enable the `mod_rewrite.<so|dll>` by uncommenting the line:

	```bash
	#LoadModule rewrite_module modules/mod_rewrite.<so|dll>
	```
	
	to
	
	```bash
	LoadModule rewrite_module modules/mod_rewrite.<so|dll>
	```

3. Append the following configuration block to the end of the file.

	```bash
	RewriteEngine on
	RewriteCond %{SERVER_PORT} =80
	RewriteRule ^(.*) https://%{SERVER_NAME}%{REQUEST_URI} [R,L]
	```
