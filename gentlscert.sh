#!/bin/bash

# (c) hacking y seguridad .com 2026
#
# autocertificado.sh - Certificado TLS autofirmado en un solo comando
#
#   Genera de una vez la clave privada RSA de 4096 bits y un certificado
#   TLS autofirmado con ella, valido 365 dias, con SAN para tu dominio
#   y para www. Sin preguntas: los datos del titular van en el -subj.
#
#   Para levantar HTTPS en segundos en un servidor o laboratorio: Apache,
#   nginx, un servicio interno, pruebas de TLS. Al ser autofirmado, el
#   navegador avisara de que no confia en el, aunque la conexion vaya
#   cifrada igual. Para quitar el aviso en tus equipos, o instalas este
#   certificado como de confianza en cada uno, o usas MyRootCA.sh, que
#   crea una CA propia y firma con ella.
#
#   clave.key          clave privada RSA 4096, sin contrasena (600)
#   certificado.crt    certificado autofirmado, 365 dias, con SAN
#
#   ./autocertificado.sh
#   El dominio va en la variable DOMINIO de abajo; cambiala y el CN y
#   el SAN se generan solos a partir de ella.
#
#   La clave va sin contrasena (-nodes) para que el servidor arranque
#   solo; por eso queda con permisos 600 y no debe salir de este equipo
#   ni subirse a GitHub.

DOMINIO=hackingyseguridad.com

openssl req -new -newkey rsa:4096 -x509 -sha256 -days 365 -nodes -out certificado.crt -keyout clave.key -subj "/C=ES/ST=Madrid/L=Aldea del Fresno/O=HackingySeguridad/CN=$DOMINIO" -addext "subjectAltName=DNS:$DOMINIO,DNS:www.$DOMINIO"
chmod 600 clave.key
