#!/bin/bash
# (c) hacking y seguridad .com
#
# verifica_certificado.sh - Verifica online si un certificado TLS es
# autentico, emitido por la CA que dice, o un autofirmado simulado
#
# QUE HACE
#   Conecta al host y puerto dados, recoge la cadena de certificados que
#   presenta el servidor y la valida contra el almacen de CA de
#   confianza del sistema, igual que hace un navegador. Muestra quien
#   dice ser el certificado (subject, SAN), quien dice haberlo emitido
#   (issuer) y el veredicto: AUTENTICO si la cadena llega hasta una CA
#   publica de confianza, NO AUTENTICO si es autofirmado, de una CA
#   privada no instalada, caducado o no coincide con el nombre.
#
# PARA QUE SIRVE
#   Para desenmascarar certificados falsos o simulados en cualquier
#   puerto TLS, tambien los raros: un autofirmado puede copiar el
#   subject y el issuer de uno verdadero, pero no puede firmar como
#   DigiCert, Let's Encrypt ni ninguna CA publica, y ahi se le pilla.
#
# USO
#   ./verifica_certificado.sh host puerto [nombre]
#
#   host    IP o dominio donde esta el servicio. Vale cualquier
#           servicio TLS: web, correo, VPN, puertos raros de
#           administracion, lo que sea que hable TLS.
#   puerto  Puerto TCP del servicio: 443 web, 993 IMAPS, 995 POP3S,
#           465 SMTPS, 8443 administracion, o el que hayas encontrado
#           abierto, por ejemplo con nmap --script=ssl-cert.
#   nombre  Nombre que el certificado dice ser, su commonName o uno
#           de sus SAN. Imprescindible cuando conectas por IP: sin el
#           se comprobaria contra la IP y daria NO AUTENTICO aunque el
#           certificado sea bueno, porque ninguna CA firma para esa
#           IP. Si conectas por dominio y es el mismo nombre, puedes
#           omitirlo y se usa el host.
#
# EJEMPLOS
#   Servicio de correo en IP y puerto raro, como el de nmap:
#     ./verifica_certificado.sh 95.216.43.40 4993 pop3.movistar.es
#   Web normal, por dominio:
#     ./verifica_certificado.sh hackingyseguridad.com 443
#   Correo por dominio, sin tercer dato:
#     ./verifica_certificado.sh pop3.movistar.es 995
#
# EJEMPLO REAL, CON MI PROPIO DOMINIO
#   sh verifica_certificado.sh 172.67.214.32 443 hackingyseguridad.com
#   Host: 172.67.214.32:443  Nombre esperado: hackingyseguridad.com
#
#   subject=CN=hackingyseguridad.com
#   issuer=C=US, O=Let's Encrypt, CN=YE2
#   notBefore=Nov 30 17:05:09 2026 GMT
#   notAfter=Feb 28 17:05:08 2027 GMT
#   X509v3 Subject Alternative Name:
#       DNS:*.hackingyseguridad.com, DNS:hackingyseguridad.com
#
#   /tmp/hoja3375.pem: OK
#   AUTENTICO: cadena valida hasta una CA de confianza del sistema
#
# QUE SIGNIFICA EL RESULTADO
#   AUTENTICO    la cadena llega hasta una CA publica de confianza
#                del sistema y el nombre coincide: el certificado
#                lo emitio de verdad la CA que dice el issuer.
#   NO AUTENTICO autofirmado simulando uno verdadero, CA privada no
#                instalada en este equipo, caducado, o el nombre no
#                coincide con el certificado. El error de openssl
#                que sale justo antes dice cual de los casos es.

HOST="$1"
PUERTO="$2"
NOMBRE="$3"
test "$NOMBRE" = "" && NOMBRE="$HOST"

CADENA="/tmp/cadena$$.pem"
HOJA="/tmp/hoja$$.pem"
INTER="/tmp/inter$$.pem"

case "$HOST" in
    *:*) CONECTA="[$HOST]:$PUERTO" ;;
    *)   CONECTA="$HOST:$PUERTO" ;;
esac

echo | openssl s_client -connect "$CONECTA" -servername "$NOMBRE" -showcerts 2>/tmp/error$$.txt | sed -n '/-----BEGIN CERTIFICATE-----/,/-----END CERTIFICATE-----/p' > "$CADENA"

echo "Host: $HOST:$PUERTO  Nombre esperado: $NOMBRE"
echo

if test ! -s "$CADENA"
then
    echo "SIN CONEXION: no se pudo conectar o el servicio no habla TLS"
    grep -i "error" /tmp/error$$.txt | head -1
    rm -f "$CADENA" /tmp/error$$.txt
    exit 2
fi
rm -f /tmp/error$$.txt

awk 'BEGIN{c=0} /BEGIN CERT/{c++} c==1 {print} /END CERT/ && c==1 {exit}' "$CADENA" > "$HOJA"
awk 'BEGIN{c=0} /BEGIN CERT/{c++} c>1 {print}' "$CADENA" > "$INTER"

openssl x509 -in "$HOJA" -noout -subject -issuer -dates -ext subjectAltName 2>/dev/null
echo

test -s "$INTER" || cp "$HOJA" "$INTER"
openssl verify -untrusted "$INTER" -verify_hostname "$NOMBRE" "$HOJA"
if test "$?" = "0"
then
    echo "AUTENTICO: cadena valida hasta una CA de confianza del sistema"
else
    echo "NO AUTENTICO: autofirmado, CA privada no instalada, caducado o nombre que no coincide"
fi

rm -f "$CADENA" "$HOJA" "$INTER"
