#!/bin/sh
#
# ============================================================
#  tlsx2.sh - Auditoria de certificados y TLS con tlsx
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
#   sh tlsx2.sh
#   o bien:
#   chmod +x tlsx2.sh
#   ./tlsx2.sh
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
#   starttls.txt      certificados de los puertos STARTTLS
#   versiones.txt     versiones TLS que admite cada servidor
#   cifrados.txt      cifrados debiles o inseguros admitidos
#   caducan.txt       certificados caducados o que caducan
#                     en menos de 30 dias
#
# QUE REVISAR EN LOS RESULTADOS
#   SSLv3, TLS 1.0, TLS 1.1, RC4, 3DES, NULL, EXPORT y
#   cifrados sin secreto perfecto hacia delante (PFS)
#
# PUERTOS CON TLS DIRECTO (se revisan con tlsx)
#   443    HTTPS
#   465    SMTPS
#   563    NNTPS
#   636    LDAPS
#   853    DNS sobre TLS
#   989    FTPS datos
#   990    FTPS control
#   992    Telnet sobre TLS
#   993    IMAPS
#   995    POP3S
#   2083   cPanel
#   2087   WHM
#   2096   Webmail cPanel
#   3269   LDAPS Catalogo Global (Active Directory)
#   4443   HTTPS alternativo
#   5061   SIP sobre TLS
#   5223   XMPP con TLS directo, notificaciones
#   5671   AMQPS
#   5986   WinRM sobre HTTPS
#   6443   API de Kubernetes
#   6697   IRC sobre TLS
#   7443   HTTPS alternativo
#   8000   normalmente HTTP, a veces HTTPS
#   8080   normalmente HTTP, a veces HTTPS
#   8443   HTTPS alternativo
#   8883   MQTT sobre TLS
#   8888   normalmente HTTP, a veces HTTPS
#   9443   HTTPS alternativo, administracion
#   10443  HTTPS alternativo
#
# PUERTOS STARTTLS (se revisan con openssl)
#   Empiezan en texto claro y pasan a TLS con una orden,
#   por eso no se prueban con un handshake TLS directo.
#   110    POP3
#   143    IMAP
#   587    SMTP envio autenticado
#   Requiere openssl en el PATH.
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

# Puertos con TLS directo, separados por comas y sin espacios
PUERTOS=443,465,563,636,853,989,990,992,993,995,2083,2087,2096,3269,4443,5061,5223,5671,5986,6443,6697,7443,8000,8080,8443,8883,8888,9443,10443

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
tlsx -l fqdn.txt -p $PUERTOS -ex -ss -mm -re -un -o certificados.txt

# ------------------------------------------------------------
# 2) Version TLS y cifrado negociado
#    -tv      muestra la version TLS
#    -cipher  muestra el cifrado
# ------------------------------------------------------------
echo "[2] Version TLS y cifrado..."
tlsx -l fqdn.txt -p $PUERTOS -tv -cipher -o tls.txt

# Limita cada conexion de openssl a 10 segundos.
# Si el sistema no tiene la orden timeout, se ejecuta sin limite.
TO=""
timeout 1 true >/dev/null 2>&1 && TO="timeout 10"

# ------------------------------------------------------------
# 3) Puertos STARTTLS
#    Muestra titular, emisor y fecha de caducidad.
#    No marca los problemas: hay que revisar el fichero.
#    Un puerto cerrado queda solo con su cabecera.
# ------------------------------------------------------------
echo "[3] Puertos STARTTLS..."
: > starttls.txt
for H in `cat fqdn.txt`
do
  echo "== $H:110 pop3" >> starttls.txt
  echo QUIT | $TO openssl s_client -connect $H:110 -starttls pop3 -servername $H 2>/dev/null | openssl x509 -noout -subject -issuer -enddate >> starttls.txt 2>/dev/null

  echo "== $H:143 imap" >> starttls.txt
  echo QUIT | $TO openssl s_client -connect $H:143 -starttls imap -servername $H 2>/dev/null | openssl x509 -noout -subject -issuer -enddate >> starttls.txt 2>/dev/null

  echo "== $H:587 smtp" >> starttls.txt
  echo QUIT | $TO openssl s_client -connect $H:587 -starttls smtp -servername $H 2>/dev/null | openssl x509 -noout -subject -issuer -enddate >> starttls.txt 2>/dev/null
done

# ------------------------------------------------------------
# 4) Versiones TLS admitidas
#    -ve  prueba y lista todas las versiones que acepta
# ------------------------------------------------------------
echo "[4] Versiones TLS admitidas..."
tlsx -l fqdn.txt -p $PUERTOS -ve -o versiones.txt

# ------------------------------------------------------------
# 5) Cifrados debiles o inseguros
#    -ce  prueba los cifrados que acepta el servidor
#    -ct  filtra por tipo: weak, insecure
#    Es el paso mas lento.
# ------------------------------------------------------------
echo "[5] Cifrados debiles o inseguros..."
tlsx -l fqdn.txt -p $PUERTOS -ce -ct weak,insecure -o cifrados.txt

# ------------------------------------------------------------
# 6) Certificados caducados o a punto de caducar
#    -checkend 2592000  segundos que hay en 30 dias
#    Formato puerto o puerto:protocolo_starttls
#    Los puertos que no responden se ignoran.
# ------------------------------------------------------------
echo "[6] Caducidad en los proximos 30 dias..."
: > caducan.txt
for H in `cat fqdn.txt`
do
  for P in 443 465 636 993 995 8443 110:pop3 143:imap 587:smtp
  do
    PORT=`echo $P | cut -d: -f1`
    PROTO=`echo $P | cut -s -d: -f2`
    OPT=""
    test -n "$PROTO" && OPT="-starttls $PROTO"

    CERT=`echo QUIT | $TO openssl s_client -connect $H:$PORT $OPT -servername $H 2>/dev/null | openssl x509 2>/dev/null`

    test -n "$CERT" && {
      echo "$CERT" | openssl x509 -noout -checkend 2592000 >/dev/null ||
      echo "$H:$PORT `echo "$CERT" | openssl x509 -noout -enddate`" >> caducan.txt
    }
  done
done

echo "Fin. Resultados en certificados.txt, tls.txt, starttls.txt,"
echo "versiones.txt, cifrados.txt y caducan.txt"
