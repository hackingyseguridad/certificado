#!/bin/bash
# (c) hacking y seguridad com 2026
#
# MyRootCA.sh - Autoridad certificadora propia y certificado de servidor
#
#   Crea una autoridad certificadora (CA) raiz propia, llamada MyRootCA,
#   y con ella firma un certificado de servidor para tu dominio, con SAN
#   para el dominio y para www. Todo queda instalado en el sistema y la
#   CA registrada como de confianza, para que curl, wget y el resto de
#   herramientas la reconozcan sin pasar --cacert en cada comando.
#
#   Para montar HTTPS en tus propios servidores y laboratorio sin pagar
#   ni depender de una CA publica: web interna, Apache, pruebas de TLS,
#   interceptacion controlada de tu propio trafico, etc. Los equipos que
#   tengan instalada MyRootCA.pem como raiz de confianza veran el
#   certificado como valido, sin avisos de seguridad.
#
#   Ojo: una CA propia solo es de confianza en los equipos donde tu la
#   instales. Para una web publica de cara a internet sigue haciendo
#   falta un certificado de una CA publica, por ejemplo Let's Encrypt.
#
#   /etc/ssl/private/MyRootCA.key          clave privada de la CA (600)
#   /etc/ssl/certs/MyRootCA.pem            certificado raiz, 10 anos
#   /etc/ssl/certs/MyRootCA.crt            el mismo en formato DER,
#                                          para importar en Windows
#   /usr/local/share/ca-certificates/      copia registrada en el sistema
#   /etc/ssl/private/<dominio>.key         clave privada del servidor (600)
#   /etc/ssl/certs/<dominio>.pem           certificado del servidor,
#                                          firmado por MyRootCA, 825 dias
#
#   Como root: ./MyRootCA.sh
#   El dominio va en la variable DOMINIO de abajo; cambiala y todo lo
#   demas (nombres de fichero, CN y SAN) se genera solo a partir de ella.
#
#   La clave de la CA es la llave de todo: quien la tenga puede firmar
#   certificados validos para cualquier dominio en los equipos que
#   confien en MyRootCA. Guardala con permisos 600, no la subas a
#   GitHub ni la copies a otros equipos; lo que se reparte es solo
#   MyRootCA.pem / MyRootCA.crt, nunca la clave.

DOMINIO=hackingyseguridad.com

apt-get install -y openssl

# CA raiz, 10 anos
openssl genrsa -out /etc/ssl/private/MyRootCA.key 3072
chmod 600 /etc/ssl/private/MyRootCA.key
openssl req -x509 -new -nodes -key /etc/ssl/private/MyRootCA.key -sha256 -days 3652 -out /etc/ssl/certs/MyRootCA.pem -subj "/C=ES/ST=Madrid/L=Aldea del Fresno/O=HackingySeguridad/CN=MyRootCA"
openssl x509 -outform der -in /etc/ssl/certs/MyRootCA.pem -out /etc/ssl/certs/MyRootCA.crt
cp /etc/ssl/certs/MyRootCA.pem /usr/local/share/ca-certificates/MyRootCA.crt
update-ca-certificates

# Certificado de servidor con SAN, firmado por la CA
openssl genrsa -out /etc/ssl/private/$DOMINIO.key 3072
chmod 600 /etc/ssl/private/$DOMINIO.key
openssl req -new -key /etc/ssl/private/$DOMINIO.key -out /tmp/$DOMINIO.csr -subj "/C=ES/ST=Madrid/L=Aldea del Fresno/O=HackingySeguridad/CN=$DOMINIO"
echo "subjectAltName=DNS:$DOMINIO,DNS:www.$DOMINIO" > /tmp/$DOMINIO.ext
openssl x509 -req -in /tmp/$DOMINIO.csr -CA /etc/ssl/certs/MyRootCA.pem -CAkey /etc/ssl/private/MyRootCA.key -CAcreateserial -out /etc/ssl/certs/$DOMINIO.pem -days 825 -sha256 -extfile /tmp/$DOMINIO.ext
rm -f /tmp/$DOMINIO.csr /tmp/$DOMINIO.ext

# Apache:
# ServerName hackingyseguridad.com
# DocumentRoot /var/www/html/
# SSLEngine on
# SSLCertificateFile /etc/ssl/certs/hackingyseguridad.com.pem
# SSLCertificateKeyFile /etc/ssl/private/hackingyseguridad.com.key
