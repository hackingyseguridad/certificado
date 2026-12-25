

# conecta por TLS a todos los hosts de fqdn.txt y detectar certificados con problemas. Por defecto va al puerto 443


tlsx -l fqdn.txt -ex -ss -mm -re -un
