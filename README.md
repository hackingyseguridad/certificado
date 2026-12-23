###  Certificado digital, recomendaciones de seguridad

📘 **Guía completa: [LEEME.md](LEEME.md)** — PKI y CA, generación de certificados, scripts, validación, revocación, certificados SSH y post-cuántica, paso a paso.

> **Actualizado a diciembre de 2026.**

> Con PQC, **el certificado X.509 mantiene su estructura**, pero RSA y ECDSA se sustituyen por algoritmos resistentes a la computación cuántica  ML-DSA (FIPS 204) y SLH-DSA (FIPS 205); 
> las claves y firmas son mucho más grandes, lo que afecta al handshake TLS, a las cadenas de certificados y a dispositivos con pocos recursos. Hoy su uso se limita sobre todo a PKI privadas y pruebas, ya que **las CA públicas aún no emiten estos certificados.**


<img alt="Certificados post-cuánticos" src="pqc.png">


| Certificado | Recomendación |
|---------------------|--------------------------|
| Comodín | El certificado debe ser emitido para la literalidad del FQDN nombre completo, evitando utilizar un mismo certificado como comodín para múltiples sitios con `*.dominio` (WildCard). |
| Vigencia | Certificados públicos: máximo 200 días (100 desde el 15-03-2027, 47 en 2029). Automatizar la renovación con ACME. Let's Encrypt: 90 días, 64 desde el 10-02-2027 y 45 desde el 16-02-2028. |
| Entidad certificadora emisora (CA) | Debe ser emitido por una Autoridad de Certificación (CA) de confianza reconocida. Un certificado auto-firmado no ofrece una cadena de confianza verificable por terceros. Esto facilita los ataques de Man-in-the-Middle (MitM), ya que cualquier atacante puede generar su propio certificado auto-firmado y suplantar la identidad del servidor sin que el cliente tenga una forma automatizada de desconfiar. |
| Confianza | Al menos 3 niveles: CA Raíz (Root), CA Intermedia y Certificado Final (Leaf). |
| Validación | (path building y validación de extensiones) debe seguir estrictamente el estándar RFC 5280. |
| Revocación | Implementar listas CRL u OCSP, según ofrezca la CA. Let's Encrypt retiró OCSP en 2025 y solo publica CRL. |
| Protocolo | TLS 1.2 o TLS 1.3, deshabilitando SSLv2, SSLv3, TLS 1.0 y TLS 1.1. Cuando se requiera autenticar al cliente, TLS mutuo (con PKI privada: Let's Encrypt ya no emite `clientAuth`). |
| Curva elíptica ECC | ECDSA P-384 como alternativa eficiente a RSA. **Evitar CA (raíz o intermedia) con ECDSA P-256**: Chrome dejará de confiar en ellas el 15-03-2027. |
| Key Exchange | Usar DHE o ECDHE (Forward Secrecy). No usar PSK (claves pre-compartidas), ni RSA 1024/DH/ECDH estáticos. La clave privada debe estar cifrada (AES-256). Usar claves públicas con fortaleza superior a 112 bits. Para categoría ALTA del ENS o sistemas clasificados, usar una fortaleza superior a 128 bits (RSA ≥ 3072 bits, ECDSA ≥ 256 bits). Longitud mínima de 2048 bits. Se recomienda 4096 bits para máxima seguridad frente a la evolución del cómputo. |
| Key Exchange PQC | Usar intercambio de claves híbrido (clásico + post-cuántico) en TLS 1.3, ej. `X25519MLKEM768` o `SecP256r1MLKEM768`, para mitigar ataques "Harvest Now, Decrypt Later" (capturar hoy, descifrar mañana con un ordenador cuántico). ML-KEM (FIPS 203): ML-KEM-768 como mínimo recomendado; ML-KEM-1024 para categoría ALTA del ENS o sistemas clasificados. |
| Firma PQC | Para firma de certificados y código usar ML-DSA (FIPS 204): ML-DSA-65 (nivel 3) o ML-DSA-87 (nivel 5), o SLH-DSA (FIPS 205) cuando se requiera seguridad basada solo en funciones hash (firmas más grandes y lentas). Durante la transición, considerar certificados híbridos / doble firma (clásico + PQC). |
| Negociación | Soporte obligatorio de la extensión Supported_Groups para negociar algoritmos de intercambio de llaves de forma segura. Los grupos PQC/híbridos se anuncian a través de esta extensión. |
| Política de Rechazo | El cliente y el servidor deben abortar la conexión si el certificado está caducado, revocado o si no se puede verificar su estado. Comprobar la revocación por CRL u OCSP; usar OCSP Stapling si la CA tiene OCSP. |
| Autenticación Web | Certificados X.509v3 (ECDSA P-384 o RSA ≥ 3072). La clave pública va en el certificado que presenta el servidor; la clave privada se queda en el servidor. |
| Autenticación SSH | SSH no usa X.509: OpenSSH tiene su propio formato de certificado (`ssh-keygen -s`). Usar una CA SSH con validez corta y principals concretos. Fijar siempre el tipo de clave con `-t`. Ver [Certificados SSH](LEEME.md#certificados-ssh-openssh). |
| HSTS | HTTP Strict Transport Security. Una cabecera de servidor que obliga al navegador a comunicarse siempre vía HTTPS, desde el inicio, evitando ataques de downgrade y que alguien pueda interceptar el SNI. |

### Criptografía Post-Cuántica (PQC)

Los ordenadores cuánticos suficientemente potentes (algoritmo de Shor) romperían RSA, DH, ECDH y ECDSA. Los algoritmos simétricos y hash se ven afectados en menor medida (algoritmo de Grover): usar AES-256 y SHA-384/SHA-512. La criptografía post-cuántica (PQC) son algoritmos de clave pública que se ejecutan en ordenadores clásicos y resisten ataques cuánticos.

| Algoritmo | Estándar NIST | Tipo | Parámetros |
|-----------|---------------|------|------------|
| ML-KEM (CRYSTALS-Kyber) | FIPS 203 | Encapsulado de clave (KEM), intercambio de claves | ML-KEM-512, ML-KEM-768, ML-KEM-1024 |
| ML-DSA (CRYSTALS-Dilithium) | FIPS 204 | Firma digital | ML-DSA-44, ML-DSA-65, ML-DSA-87 |
| SLH-DSA (SPHINCS+) | FIPS 205 | Firma digital basada en hash (sin estado) | Variantes SHA2/SHAKE, 128/192/256 bits, "s" (pequeña) / "f" (rápida) |
| FN-DSA (Falcon) | FIPS 206 (en desarrollo) | Firma digital, firmas compactas | Falcon-512, Falcon-1024 |
| HQC | Seleccionado por NIST (2025) como KEM de respaldo | Encapsulado de clave basado en códigos | En proceso de estandarización |

Recomendaciones PQC:

- **Modo híbrido** durante la transición: combinar un algoritmo clásico (X25519, P-256) con uno PQC (ML-KEM), de forma que la seguridad sea al menos la del mejor de los dos.
- **Prioridad al intercambio de claves**: el riesgo "Harvest Now, Decrypt Later" afecta a la confidencialidad actual; es lo primero a migrar. Las firmas se migran después.
- **Agilidad criptográfica**: inventario de todos los usos de criptografía de clave pública (CBOM) para poder sustituir algoritmos sin rediseñar los sistemas.
- **Claves simétricas**: AES-256 y hash SHA-384 o superior.
- **No usar** esquemas PQC no estandarizados o descartados por NIST (ej. SIKE, Rainbow) ni implementaciones experimentales en producción.
- **Software con soporte**: OpenSSL 3.5 o superior (ML-KEM, ML-DSA y SLH-DSA nativos), OpenSSH 9.0 o superior (`sntrup761x25519-sha512`), 9.9 o superior (`mlkem768x25519-sha256`, por defecto desde 10.0) y 10.5 o superior (firma híbrida `ssh-mldsa44-ed25519`).

**Certificados SSH (OpenSSH):** distintos de X.509. En el código de desarrollo de OpenSSH (sin versión publicada a diciembre de 2026), `ssh-keygen` pasa a generar ECDSA P-384 en lugar de Ed25519 por defecto, y aparece el híbrido `ssh-mldsa87-p384`. Indicar siempre `-t`. Detalle en [LEEME.md](LEEME.md#certificados-ssh-openssh).

### Comandos PQC con OpenSSL (3.5 o superior)

#### Comprobar versión y algoritmos PQC disponibles

```bash
openssl version
openssl list -kem-algorithms
openssl list -signature-algorithms
openssl list -tls-groups
```

#### Generar clave privada y certificado auto-firmado con ML-DSA-65

```bash
openssl genpkey -algorithm ML-DSA-65 -out MyPQC.key
openssl req -x509 -new -key MyPQC.key -subj "/CN=pqc.ejemplo.local" -days 365 -out MyPQC.pem
```

#### Generar clave con SLH-DSA

```bash
openssl genpkey -algorithm SLH-DSA-SHA2-128s -out MySLH.key
```

#### Generar par de claves ML-KEM-768 y extraer la clave pública

```bash
openssl genpkey -algorithm ML-KEM-768 -out MyKEM.key
openssl pkey -in MyKEM.key -pubout -out MyKEM.pub
```

#### Firmar y verificar un fichero con ML-DSA-65

```bash
openssl pkeyutl -sign -inkey MyPQC.key -in fichero.txt -out fichero.sig
openssl pkey -in MyPQC.key -pubout -out MyPQC.pub
openssl pkeyutl -verify -pubin -inkey MyPQC.pub -in fichero.txt -sigfile fichero.sig
```

#### Servidor TLS 1.3 de pruebas con intercambio híbrido PQC

```bash
openssl s_server -accept 4433 -cert MyPQC.pem -key MyPQC.key -tls1_3 -groups X25519MLKEM768:X25519
```

#### Cliente: comprobar si un servidor negocia intercambio de claves PQC

```bash
openssl s_client -connect www.hackingyseguridad.com:443 -tls1_3 -groups X25519MLKEM768
```

Revisar en la salida la línea `Negotiated TLS1.3 group:` (o `Server Temp Key:`) para confirmar el grupo híbrido negociado. Si el servidor no soporta PQC, negociará un grupo clásico (ej. X25519) o rechazará la conexión.

#### SSH: comprobar algoritmos de intercambio de claves PQC soportados

```bash
ssh -Q kex | grep -Ei "mlkem|sntrup"
nmap --script ssh2-enum-algos -p 22 <IP>
```

### Certificado digital 

Los certificados digitales permiten: verificar, certificar la identidad de una persona o servidor (evitando suplantaciones). El Certificado contiene una serie de datos como: Datos del titular (nombre, organización, etc.). Clave pública (para cifrado y verificación de firmas). Firma digital de la Entidad Certificadora que valida su autenticidad. Fecha de validez (vigencia del certificado). El certificado digital para ello debe ser emitido por una Entidad certificadora de confianza, publica o privada.

### Entidad certificadora (CA) inspección del Certificado:

- Apertura/Importación del Certificado: El usuario abre o importa el fichero del certificado utilizando la herramienta elegida.
- Visualización de los Detalles: La herramienta mostrará la información contenida en el certificado, que típicamente incluye:
- Número de Serie: Un identificador único para ese certificado.
- Emisor: El nombre de la Autoridad de Certificación (CA) que emitió el certificado.
- Sujeto: La entidad (persona, organización, servidor) a la que se emitió el certificado.
- Validez: Las fechas de inicio y fin de validez del certificado (caducidad).
- Algoritmo de Firma: El algoritmo criptográfico utilizado para firmar el certificado.
- Clave Pública: La clave pública asociada al certificado.
- Huella Digital (Thumbprint): Un hash único del certificado, utilizado para su identificación.
- Extensiones: Información adicional como el uso previsto del certificado.
- Ruta de Certificación: La jerarquía de CAs que llevaron a la emisión del certificado.
#### Verificación adicional

- Lista de Certificados Revocados (CRL): Para comprobar si un certificado ha sido revocado antes de su fecha de caducidad, se puede consultar la CRL publicada por la CA emisora. La información sobre dónde encontrar la CRL suele estar incluida en el certificado.
- Protocolo de Estado de Certificados en Línea (OCSP): Una alternativa a la CRL que permite realizar consultas en tiempo real sobre el estado de un certificado a un servidor OCSP de la CA. La información del servidor OCSP también puede estar incluida en el certificado.
- Validación de la Cadena de Confianza: Es importante verificar que la cadena de certificación sea válida, es decir, que el certificado haya sido emitido por una CA en la que se confía (normalmente una CA raíz o una CA intermedia cuya firma está verificada por una CA raíz de confianza).

<img alt="Entidad Certificadora" src="ca.jpg">

### Certificado Raíz:

El certificado raíz es un certificado auto-firmado emitido por una Autoridad de Certificación (CA) para identificarse a sí misma. Es el punto de partida de una cadena de confianza. Los navegadores y sistemas operativos confían implícitamente en los certificados raíz de las CAs reconocidas. Cuando un certificado de usuario o de servidor es emitido por una CA, su validez se verifica rastreando la cadena de certificación hasta el certificado raíz de confianza. El certificado raíz contiene la clave pública de la CA, que se utiliza para verificar las firmas de los certificados que emite.

### Certificado de Cliente:

Un certificado de cliente es un tipo de certificado digital que se utiliza para identificar y autenticar a un cliente (un usuario, una aplicación o un dispositivo) cuando intenta acceder a un servidor o servicio. A diferencia de los certificados de servidor, que autentican el servidor ante el cliente, los certificados de cliente autentican al cliente ante el servidor. Se utilizan a menudo en escenarios donde se requiere una autenticación fuerte y mutua, como el acceso a redes privadas virtuales (VPNs), aplicaciones empresariales o servicios web restringidos. También se utilizan para firmar y cifrar correos electrónicos (certificados S/MIME).

### Extensiones de certificados:

.CER o .CRT: Suelen ser certificados X.509 codificados en formato DER binario o en formato PEM (Base64 ASCII). A menudo contienen solo el certificado público y no la clave privada.
.CRT este fichero es el que contiene la parte pública y que al unirse al KEY, genera el certificado completo.

.PEM: (Privacy-Enhanced Mail) Es un formato de texto que utiliza la codificación Base64 para representar el certificado (y a veces la clave privada). Los archivos PEM están delimitados por líneas como -----BEGIN CERTIFICATE----- y -----END CERTIFICATE-----. Pueden contener un solo certificado, la cadena de certificados o la clave privada. Las extensiones .pem, .crt y .cer se usan a menudo indistintamente para archivos codificados en PEM.

.DER: (Distinguished Encoding Rules) Es una codificación binaria del estándar X.509. Los archivos con extensión .der generalmente contienen un solo certificado.

.P7B o .P7C: Son archivos PKCS#7 (Public-Key Cryptography Standards #7). Pueden contener uno o varios certificados (la cadena de confianza) pero no suelen incluir la clave privada.

.PFX o .P12: Son archivos PKCS#12. Este formato es un contenedor que puede almacenar tanto el certificado público como la clave privada asociada, y potencialmente la cadena de certificados. Suelen estar protegidos con una contraseña. Es un formato común para importar y exportar certificados en sistemas Windows y macOS.

.KEY: Aunque no es exclusivamente para certificados, esta extensión se utiliza comúnmente para almacenar claves privadas en formato PEM o DER. A veces puede contener también el certificado público.
.KEY son los que contienen la parte privada del certificado y que complementan la parte publica del CRT / CERT.

.CSR: (Certificate Signing Request) Solicitud de firma: no es un certificado. Contiene la clave pública y los datos del solicitante, y se envía a la CA para que emita el certificado.


### Scripts

| Script | Para qué sirve | Uso |
|--------|----------------|-----|
| `verifica_certificado.sh` | ¿El certificado es auténtico o simulado? (cualquier puerto TLS) | `bash verifica_certificado.sh host puerto [nombre]` |
| `verifica_ca.sh` | Auditoría de la PKI de un dominio | `sh verifica_ca.sh dominio.com` |
| `crt.sh` | Subdominios en Certificate Transparency (pendiente de revisar) | `sh crt.sh dominio.com` |
| `checkcerts.sh` | Verificación masiva de `fqdn.txt` (`host:puerto`) | `bash checkcerts.sh < /dev/null` |
| `tlsx.sh` | Certificados problemáticos en masa (`fqdn.txt`) | `sh tlsx.sh` |
| `curlssl.sh` | Detalle de una conexión HTTPS (no valida, usa `-k`) | `bash curlssl.sh https://url` |
| `generacert.sh` | CA propia y certificado de servidor, instalados en el sistema | `sudo bash generacert.sh` |
| `gencerts.sh` | CA, servidor y cliente para Java (solo laboratorio) | `bash gencerts.sh` |
| `gentlscert.sh` | Certificado autofirmado rápido | `bash gentlscert.sh` |
| `instalar.sh` | Instala `tlsx` | `bash instalar.sh` |

> ⚠️ `verifica_ca.sh` puede dar un autofirmado como `CERTIFICADO CONFIABLE`: para comprobar autenticidad usar `verifica_certificado.sh`. Limitaciones de cada script en [LEEME.md](LEEME.md#scripts-disponibles). Auditar solo sistemas propios o con autorización.

### Instalación de OpenSSL

```bash
sudo apt-get install openssl
```

### Crear una CA propia a mano

```bash
# Clave privada de la CA, cifrada con AES-256
openssl genrsa -aes256 -out MyRootCA.key 3072

# Certificado raíz autofirmado (PEM)
openssl req -x509 -new -key MyRootCA.key -sha256 -days 3652 -out MyRootCA.pem -subj "/CN=MyRootCA"

# Formato DER (.crt / .der), para importar en Windows
openssl x509 -outform der -in MyRootCA.pem -out MyRootCA.crt

# PKCS#12 (.pfx / .p12): certificado y clave privada
openssl pkcs12 -export -out MyRootCA.pfx -inkey MyRootCA.key -in MyRootCA.pem
```

### Solicitud de firma (CSR) de un servidor

```bash
openssl req -new -newkey rsa:3072 -nodes -keyout server.key -out server.csr \
  -subj "/CN=ejemplo.com" -addext "subjectAltName=DNS:ejemplo.com"
```

### Comprobar un certificado

```bash
openssl x509 -in MyRootCA.pem -noout -text
openssl s_client -connect www.hackingyseguridad.com:443 </dev/null | grep Verification
```

Instalar `MyRootCA.pem` como CA de confianza solo en los equipos propios que lo necesiten. La clave privada `MyRootCA.key` no se comparte ni se sube a Git.

### Referencias

- [LEEME.md](LEEME.md) — guía detallada
- [hackingyseguridad/cifrados](https://github.com/hackingyseguridad/cifrados/)

#
http://www.hackingyseguridad.com/
#
