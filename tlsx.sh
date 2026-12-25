#!/bin/sh
#
# ============================================================
#  tlsx.sh - Auditoria de certificados y TLS con tlsx
# ============================================================
#
# DESCRIPCION
#   Conecta por TLS a cada host de fqdn.txt y detecta
#   certificados con problemas. Despues muestra la version TLS
#   y el cifrado negociado con cada host.
#
# COMPATIBILIDAD
#   Sintaxis basica de sh / bash antiguos:
#   sin if, sin [[ ]], sin funciones y sin arrays.
#
# REQUISITOS
#   tlsx, de ProjectDiscovery, accesible en el PATH.
#   Web:          https://github.com/projectdiscovery/tlsx
#   Instalacion (requiere una version reciente de Go):
#     go install github.com/projectdiscovery/tlsx/cmd/tlsx@latest
#
# USO
#   sh tlsx.sh
#   o bien:
#   chmod +x tlsx.sh
#   ./tlsx.sh
#
# ENTRADA
#   fqdn.txt, en la carpeta desde la que se ejecuta el script.
#   Un host por linea, sin http:// ni https://
#   Ejemplo:
#     www.ejemplo.com
#     mail.ejemplo.com
#     192.0.2.10
#
# SALIDA
#   certificados.txt  hosts con certificados con problemas
#   tls.txt           version TLS y cifrado negociado
#
# PUERTOS REVISADOS EN EL PASO 1
#   443   HTTPS
#   8443  HTTPS alternativo, paneles de administracion
#   993   IMAPS (correo entrante)
#   995   POP3S (correo entrante)
#   465   SMTPS (correo saliente)
#
# PROBLEMAS QUE DETECTA
#   expired      certificado caducado
#   self-signed  firmado por si mismo, no por una CA
#   mismatched   el nombre (CN/SAN) no coincide con el host
#   revoked      anulado por la CA antes de caducar
#   untrusted    la cadena no llega a una CA de confianza
#
# LIMITACIONES
#   - Un host que no aparece no esta necesariamente bien:
#     puede no responder o usar TLS en otro puerto.
#   - El paso 2 solo muestra lo negociado, no todas las
#     versiones ni cifrados que admite el servidor.
#
# AVISO
#   Usar solo sobre sistemas propios o con autorizacion.
#
# ============================================================

# Termina si fqdn.txt no existe o esta vacio
test -s fqdn.txt || { echo "Error: falta fqdn.txt o esta vacio"; exit 1; }

# ------------------------------------------------------------
# 1) Certificados con problemas
#    -l   lista de hosts
#    -p   puertos a revisar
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
#    -o       guarda el resultado en un fichero
# ------------------------------------------------------------
echo "[2] Version TLS y cifrado..."
tlsx -l fqdn.txt -tv -cipher -o tls.txt

echo "Fin. Resultados en certificados.txt y tls.txt"
