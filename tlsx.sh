#!/bin/sh
#
# certificados.sh - Revisa certificados y TLS de una lista de hosts
# Compatible con sh / bash antiguos (sin if, sin [[ ]], sin funciones)
#
# Uso:       sh certificados.sh
# Requiere:  tlsx (ProjectDiscovery) en el PATH
# Entrada:   fqdn.txt          un host por linea
# Salida:    certificados.txt  certificados con problemas
#            tls.txt           version TLS y cifrado negociado
#

# Termina si fqdn.txt no existe o esta vacio
test -s fqdn.txt || { echo "Error: falta fqdn.txt o esta vacio"; exit 1; }

# ------------------------------------------------------------
# 1) Certificados con problemas
#    -l   lista de hosts
#    -p   puertos: 443 HTTPS, 8443 HTTPS alternativo,
#         993 IMAPS, 995 POP3S, 465 SMTPS
#    -ex  caducado (expired)
#    -ss  autofirmado (self-signed)
#    -mm  nombre no coincide (mismatched)
#    -re  revocado (revoked)
#    -un  CA no confiable (untrusted)
#    -o   guarda el resultado en un fichero
# ------------------------------------------------------------
echo "[1] Buscando certificados con problemas..."
tlsx -l fqdn.txt -p 443,8443,993,995,465 -ex -ss -mm -re -un -o certificados.txt

# ------------------------------------------------------------
# 2) Version TLS y cifrado (puerto 443 por defecto)
#    -tv      muestra la version TLS negociada
#    -cipher  muestra el cifrado negociado
#    Nota: es solo lo negociado, no todo lo que admite el servidor
# ------------------------------------------------------------
echo "[2] Version TLS y cifrado..."
tlsx -l fqdn.txt -tv -cipher -o tls.txt

echo "Fin. Resultados en certificados.txt y tls.txt"
