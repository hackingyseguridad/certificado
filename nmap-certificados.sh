#!/bin/bash
# (c) hacking y seguridad .com
#
# nmap-certificados.sh - Detecta certificados TLS autofirmados,
# caducados o que no son autenticos, con nmap y openssl
#
# QUE HACE
#   Primero pasa los scripts NSE de nmap que miran certificados:
#     ssl-cert      vuelca el certificado: subject, issuer, fechas,
#                   SAN, algoritmo y huella
#     ssl-date      compara las fechas del certificado con la hora
#                   del sistema y avisa si esta caducado o aun no
#                   es valido
#     ssl-known-key avisa si la clave publica es una clave privada
#                   conocida o comprometida de su lista
#   Y despues hace la parte que nmap NO hace: valida la cadena con
#   openssl contra las CA de confianza del sistema y comprueba que
#   el nombre coincide, igual que un navegador. Con eso separa el
#   veredicto en AUTENTICO, AUTOFIRMADO, CADUCADO, NOMBRE QUE NO
#   COINCIDE o NO AUTENTICO, en vez de dejarte mirando el issuer.
#
# PARA QUE SIRVE
#   Para cazar de un vistazo el certificado simulado: un autofirmado
#   puede copiar el subject y el issuer de uno verdadero y ssl-cert
#   lo ensena igual que el bueno, pero no puede firmar como una CA
#   publica y la validacion de openssl lo delata. Tambien caza el
#   caducado que nadie renovo y el que se presenta para otro nombre.
#
# USO
#   ./nmap-certificados.sh host [puerto] [nombre]
#
#   host    IP o dominio donde esta el servicio TLS.
#   puerto  Puerto TCP del servicio. Si no se pone, 443. Vale
#           cualquier puerto TLS: 993 IMAPS, 995 POP3S, 465 SMTPS,
#           8443 administracion, o el raro que hayas visto abierto.
#   nombre  Nombre que el certificado dice ser, su commonName o uno
#           de sus SAN. Imprescindible cuando conectas por IP: sin
#           el se comprobaria contra la IP y saldria nombre que no
#           coincide aunque el certificado sea bueno. Si conectas
#           por dominio puedes omitirlo y se usa el host.
#
# EJEMPLOS
#   Web normal, por dominio, puerto 443 por defecto:
#     ./nmap-certificados.sh hackingyseguridad.com
#   Correo seguro por dominio:
#     ./nmap-certificados.sh pop3.movistar.es 995
#   IP y puerto raro, con el nombre que dice ser el certificado:
#     ./nmap-certificados.sh 95.216.43.40 4993 pop3.movistar.es
#
# QUE SIGNIFICA EL RESULTADO
#   AUTENTICO    cadena valida hasta una CA publica de confianza
#                del sistema y el nombre coincide.
#   AUTOFIRMADO  se firma a si mismo: subject e issuer son el
#                mismo y ninguna CA de confianza lo avala. Es el
#                certificado simulado clasico.
#   CADUCADO     la fecha de fin ya paso. ssl-date tambien lo
#                canta en la parte de nmap.
#   NOMBRE QUE NO COINCIDE
#                el certificado puede ser de una CA de verdad,
#                pero no es para el nombre que esperabas.
#   NO AUTENTICO CA privada no instalada en este equipo, cadena
#                incompleta u otro fallo; el error de openssl que
#                sale justo antes dice cual es.
#   SIN CONEXION no se pudo conectar o el servicio no habla TLS.
#
# NOTAS
#   Si nmap no esta instalado, avisa y sigue solo con openssl, que
#   es la parte que da el veredicto. Solo lee: no cambia nada en el
#   servidor ni en tu equipo.

HOST="$1"
PUERTO="$2"
NOMBRE="$3"
test "$PUERTO" = "" && PUERTO="443"
test "$NOMBRE" = "" && NOMBRE="$HOST"

echo "Host: $HOST:$PUERTO  Nombre esperado: $NOMBRE"
echo
echo "== nmap: ssl-cert, ssl-date, ssl-known-key =="
if command -v nmap > /dev/null 2>&1
then
    nmap -Pn -p "$PUERTO" --script ssl-cert,ssl-date,ssl-known-key "$HOST"
else
    echo "nmap no esta instalado en este equipo, sigo solo con openssl"
fi
echo
echo "== openssl: validacion de la cadena =="

CADENA="/tmp/cadena$$.pem"
HOJA="/tmp/hoja$$.pem"
INTER="/tmp/inter$$.pem"

case "$HOST" in
    *:*) CONECTA="[$HOST]:$PUERTO" ;;
    *)   CONECTA="$HOST:$PUERTO" ;;
esac

echo | openssl s_client -connect "$CONECTA" -servername "$NOMBRE" -showcerts 2>/tmp/error$$.txt | sed -n '/-----BEGIN CERTIFICATE-----/,/-----END CERTIFICATE-----/p' > "$CADENA"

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

SUBJECT=`openssl x509 -in "$HOJA" -noout -subject 2>/dev/null | sed 's/^subject=//'`
ISSUER=`openssl x509 -in "$HOJA" -noout -issuer 2>/dev/null | sed 's/^issuer=//'`
test "$SUBJECT" = "$ISSUER" && echo "subject = issuer: el certificado se firma a si mismo"

openssl x509 -in "$HOJA" -noout -checkend 0 > /dev/null 2>&1
CADUCADO="$?"

test -s "$INTER" || cp "$HOJA" "$INTER"
SALIDA=`openssl verify -untrusted "$INTER" -verify_hostname "$NOMBRE" "$HOJA" 2>&1`
echo "$SALIDA"

if test "$CADUCADO" = "1"
then
    echo "CADUCADO: la fecha de fin del certificado ya paso"
else
case "$SALIDA" in
    *": OK")
        echo "AUTENTICO: cadena valida hasta una CA de confianza del sistema y el nombre coincide" ;;
    *"error 10"*)
        echo "CADUCADO: la fecha de fin del certificado ya paso" ;;
    *"error 18"*|*"error 19"*)
        echo "AUTOFIRMADO: ninguna CA de confianza lo avala, se lo ha firmado el mismo" ;;
    *"error 62"*)
        echo "NOMBRE QUE NO COINCIDE: el certificado no es para $NOMBRE" ;;
    *)
        echo "NO AUTENTICO: CA privada no instalada, cadena incompleta o autofirmado sin cadena" ;;
esac
fi

rm -f "$CADENA" "$HOJA" "$INTER"
