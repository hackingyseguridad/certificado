#!/bin/bash
# (c) hacking y seguridad .com 2026
#
# verifica_fqdn.sh - Verifica  solo 443 TCP , los certificados HTTPS de una
# lista de dominios, lista en fichero fqnd.txt 
#
# Para comorobar antes los fqdn que tienen el puerto 443 tcp abierto : 
# grep -v '^#\|^$' ${1:-fqdn.txt} | tr -d '\r ' | while read FQDN
# do
#    nc -z -w 3 "$FQDN" 443 2>/dev/null && echo "$FQDN"
# done
#
#
# QUE HACE
#   Lee los FQDN de fqdn.txt, uno por linea, conecta al puerto 443 de
#   cada uno, recoge su cadena de certificados y la valida contra el
#   almacen de CA de confianza del sistema, igual que un navegador.
#   Devuelve una linea simple por dominio con el resultado.
#
# RESULTADOS
#   verificado       cadena valida hasta una CA publica de confianza
#   autocertificado  certificado autofirmado, se firma a si mismo
#   no verificado    CA privada no instalada, caducado o nombre que
#                    no coincide con el certificado
#   sin conexion     no responde en el 443 o no habla TLS
#
# USO
#   ./verifica_fqdn.sh
#   Lee fqdn.txt del directorio actual, un dominio por linea. Las
#   lineas vacias y las que empiezan por # se saltan. Tambien vale
#   pasar otro fichero: ./verifica_fqdn.sh lista.txt
#
# EJEMPLO fqdn.txt
#   hackingyseguridad.com
#   pop3.movistar.es
#
# EJEMPLO DE SALIDA
#   hackingyseguridad.com => verificado
#   ejemplo.local => autocertificado

LISTA="$1"
test "$LISTA" = "" && LISTA="fqdn.txt"

CADENA="/tmp/cadena$$.pem"
HOJA="/tmp/hoja$$.pem"
INTER="/tmp/inter$$.pem"

while read FQDN
do
    case "$FQDN" in
        ""|\#*) continue ;;
    esac
    FQDN=`echo "$FQDN" | tr -d '\r' | sed 's/ //g'`

    echo | openssl s_client -connect "$FQDN:443" -servername "$FQDN" -showcerts 2>/dev/null | sed -n '/-----BEGIN CERTIFICATE-----/,/-----END CERTIFICATE-----/p' > "$CADENA"

    if test ! -s "$CADENA"
    then
        echo "$FQDN => sin conexion"
        continue
    fi

    awk 'BEGIN{c=0} /BEGIN CERT/{c++} c==1 {print} /END CERT/ && c==1 {exit}' "$CADENA" > "$HOJA"
    awk 'BEGIN{c=0} /BEGIN CERT/{c++} c>1 {print}' "$CADENA" > "$INTER"
    test -s "$INTER" || cp "$HOJA" "$INTER"

    openssl verify -untrusted "$INTER" -verify_hostname "$FQDN" "$HOJA" >/dev/null 2>&1
    if test "$?" = "0"
    then
        echo "$FQDN => verificado"
    else
        SUBJECT=`openssl x509 -in "$HOJA" -noout -subject 2>/dev/null | sed 's/^subject=//'`
        ISSUER=`openssl x509 -in "$HOJA" -noout -issuer 2>/dev/null | sed 's/^issuer=//'`
        if test "$SUBJECT" = "$ISSUER"
        then
            echo "$FQDN => autocertificado"
        else
            echo "$FQDN => no verificado"
        fi
    fi
done < "$LISTA"

rm -f "$CADENA" "$HOJA" "$INTER"
