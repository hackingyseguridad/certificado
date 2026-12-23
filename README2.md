###  Certificado digital, recomendaciones de seguridad

📘 **Guía completa: [LEEME.md](LEEME.md)** — PKI y CA, generación de certificados, scripts, validación, revocación, certificados SSH y post-cuántica, paso a paso.

> **Actualizado a diciembre de 2026.**

Un certificado digital X.509 vincula una identidad (persona, servidor o aplicación) con una clave pública, mediante la firma de una Autoridad de Certificación (CA). La confianza sigue una cadena: **CA Raíz → CA Intermedia → certificado final**. Puede autenticar al servidor, al cliente (TLS mutuo, VPN) o firmar y cifrar correo (S/MIME).

<img alt="Entidad Certificadora" src="ca.jpg">

### Recomendaciones

| Certificado | Recomendación |
|-------------|---------------|
| Nombre | Emitir para el FQDN literal (incluido en el SAN). Evitar comodines `*.dominio` compartidos entre varios sitios. |
| Vigencia | Certificados públicos: máximo 200 días (100 desde el 15-03-2027, 47 en 2029). Automatizar la renovación con ACME. Let's Encrypt: 90 días, 64 desde el 10-02-2027 y 45 desde el 16-02-2028. |
| Entidad certificadora (CA) | CA de confianza reconocida. Un autofirmado no ofrece una cadena verificable por terceros y facilita ataques Man-in-the-Middle (MitM). |
| Cadena | Al menos 3 niveles: Raíz, Intermedia y certificado final. Validación según RFC 5280 (path building y extensiones). |
| Claves y firma | ECDSA P-384 o RSA ≥ 3072 (RSA 2048 solo para legado; 4096 para máximo margen clásico). Firma SHA-384 o superior. Clave privada cifrada con AES-256. |
| Claves de CA | **Evitar CA (raíz o intermedia) con ECDSA P-256**: Chrome dejará de confiar en ellas el 15-03-2027. |
| Protocolo | TLS 1.2 o 1.3; deshabilitar SSLv2, SSLv3, TLS 1.0 y TLS 1.1. TLS mutuo cuando se requiera autenticar al cliente (con PKI privada: Let's Encrypt ya no emite `clientAuth`). |
| Intercambio de claves | DHE o ECDHE (Forward Secrecy). No usar PSK ni RSA/DH/ECDH estáticos. Híbrido post-cuántico en TLS 1.3: `X25519MLKEM768` o `SecP384r1MLKEM1024`. El cliente y el servidor negocian el grupo mediante Supported_Groups. |
| Categoría ALTA del ENS o clasificados | Fortaleza superior a 128 bits (la general, superior a 112). ML-KEM-1024 para el intercambio de claves. |
| Revocación y rechazo | Publicar CRL u OCSP (Let's Encrypt retiró OCSP en 2025 y solo publica CRL); OCSP Stapling si la CA tiene OCSP. Abortar la conexión si el certificado está caducado, revocado o no se puede verificar su estado. |
| HSTS | Cabecera que obliga al navegador a usar siempre HTTPS y evita ataques de downgrade. |
| SSH | No usa X.509 sino certificados OpenSSH: CA SSH, validez corta, principals concretos y tipo de clave fijado con `-t`. Ver [Certificados SSH](LEEME.md#certificados-ssh-openssh). |

### Criptografía Post-Cuántica (PQC)

<img alt="Certificados post-cuánticos" src="pqc.png">

Un ordenador cuántico suficientemente potente rompería RSA, DH, ECDH y ECDSA. El certificado X.509 mantiene su estructura, pero cambian los algoritmos, con claves y firmas mucho más grandes:

- **ML-KEM** (FIPS 203) para intercambio de claves: es lo primero a migrar, por el riesgo "Harvest Now, Decrypt Later".
- **ML-DSA** (FIPS 204) y **SLH-DSA** (FIPS 205) para firma. Las CA públicas aún no emiten estos certificados: usarlos en PKI privadas y pruebas.
- Inventariar la criptografía en uso y no llevar implementaciones experimentales a producción.

Algoritmos, tamaños, calendario y comandos en [LEEME.md, Post-Cuántico](LEEME.md#post-cuántico).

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

### Inicio rápido

```bash
# Comprobar si el certificado de un servidor es auténtico
bash verifica_certificado.sh www.hackingyseguridad.com 443

# Ver el contenido de un certificado
openssl x509 -in certificado.pem -noout -text
```

Para crear una CA propia, certificados y conversiones de formato, ver la [Guía Paso a Paso](LEEME.md#guía-paso-a-paso).

### Referencias

- [LEEME.md](LEEME.md) — guía detallada
- [hackingyseguridad/cifrados](https://github.com/hackingyseguridad/cifrados/)

#
http://www.hackingyseguridad.com/
#
