### Certificados digitales - PKI y CA

> **certificados digitales, autoridades certificadoras (CA), infraestructura PKI y generación segura de certificados X.509, preparados para criptografía post-cuántica (PQC).**

> **Estado PQC (diciembre 2026):** los estándares NIST FIPS 203 (ML-KEM), FIPS 204 (ML-DSA) y FIPS 205 (SLH-DSA) están publicados. OpenSSL ≥ 3.5 genera claves y certificados ML-DSA y SLH-DSA; el intercambio de claves híbrido (X25519MLKEM768, SecP384r1MLKEM1024) ya se despliega en TLS 1.3 (RFC 10024) y SSH (OpenSSH ≥ 10.5 añade además la firma híbrida `ssh-mldsa44-ed25519`). Los certificados X.509 con ML-DSA en la Web pública aún no están generalizados (Let's Encrypt los prevé para 02-2027), por lo que hoy se prueban en PKI privadas. Ver la sección [Post-Cuántico](#post-cuántico).

> **Novedades (diciembre 2026):** nuevo script [`verifica_certificado.sh`](#scripts-disponibles) para detectar certificados falsos en cualquier puerto TLS · Chrome anuncia la retirada de confianza a las CA con ECDSA P-256 (15-03-2027) · Let's Encrypt pasa a 64 días (10-02-2027) y ya no ofrece OCSP ni `clientAuth` · OpenSSH tiene en desarrollo cambios en la clave por defecto ([detalle](#certificados-ssh-openssh)).

<img alt="Certificados post-cuánticos" src="pqc.png">

### Tabla de Contenidos

- [Introducción](#introducción)
- [Certificado Digital](#certificado-digital)
- [Tipos de Certificados](#tipos-de-certificados)
- [Infraestructura PKI (Public Key Infrastructure)](#infraestructura-pki)
- [Extensiones y Formatos](#extensiones-y-formatos)
- [Recomendaciones de Seguridad](#recomendaciones-de-seguridad)
- [Guía Paso a Paso](#guía-paso-a-paso)
- [Scripts Disponibles](#scripts-disponibles)
- [Herramientas OpenSSL](#herramientas-openssl)
- [Validación y Verificación](#validación)
- [Cadena de Certificados](#cadena-de-certificados)
- [Revocación de Certificados](#revocación-de-certificados)
- [Post-Cuántico](#post-cuántico)
- [Certificados SSH (OpenSSH)](#certificados-ssh-openssh)
- [Casos de Uso](#casos-de-uso)
- [Solución de problemas](#solucion)
- [Referencias](#referencias)

---

### Introducción:

Los certificados digitales son documentos electrónicos que:

**Verifican identidades** - Aseguran que eres quien dices ser  
**Cifran datos** - Protegen información mediante criptografía  
**Firman digitalmente** - Garantizan integridad y no-rechazo  
**Establecen confianza** - Crear cadenas de confianza verificables  

### Objetivos de Este Repositorio

1. **Entender** la estructura y funcionamiento de certificados X.509
2. **Generar** certificados de forma segura (CA, servidores, clientes)
3. **Implementar** infraestructura PKI confiable
4. **Auditar** certificados existentes
5. **Mantener** y renovar certificados
6. **Prepararse** para criptografía post-cuántica (ML-DSA, SLH-DSA, ML-KEM y certificados híbridos)

---

### Certificado Digital

### Componentes

Un certificado digital es un archivo que contiene:

| Componente | Descripción | Ejemplo |
|-----------|-------------|---------|
| **Número de Serie** | Identificador único del certificado | `01:AB:CD:EF` |
| **Sujeto** | Entidad a quien se emite (Common Name - CN) | `CN=ejemplo.com` |
| **Emisor** | CA que firma el certificado | `CN=CA Raíz` |
| **Validez (Desde)** | Fecha de emisión | `01/01/2024` |
| **Validez (Hasta)** | Fecha de expiración | `01/01/2025` |
| **Clave Pública** | Clave para cifrado/verificación | ECDSA P-384, RSA 3072 o ML-DSA-65 (PQC) |
| **Firma Digital** | Firma de la CA validando el cert | SHA-384 + ECDSA, o ML-DSA-65 (PQC) |
| **Extensiones** | Información adicional (SAN, EKU, etc.) | `subjectAltName` |
| **Huella Digital** | Hash único del certificado | SHA-256 |

### Estructura Jerárquica de PKI

```
                    ┌─────────────────┐
                    │  CA Raíz (Root) │
                    │  (Auto-Firmada) │
                    └────────┬────────┘
                             │
           ┌─────────────────┼─────────────────┐
           │                 │                 │
      ┌────────┐      ┌────────────┐      ┌────────┐
      │ CA Int1│      │ CA Int2    │      │ CA Int3│
      │ (Cert) │      │ (Cert)     │      │ (Cert) │
      └────┬───┘      └────┬───────┘      └────┬───┘
           │               │                    │
      ┌────────┐      ┌─────────┐          ┌────────┐
      │ Server │      │ Client  │          │ Email  │
      │  Cert  │      │  Cert   │          │ Cert   │
      └────────┘      └─────────┘          └────────┘
```

---

### Tipos de certificados

### Certificados de Servidor

Se usan para autenticar servidores web, mail, VPN, etc.

| Tipo | Uso | Validación | Confianza | Costo |
|------|-----|-----------|----------|-------|
| **DV** (Domain Validated) | Pequeños sitios web | Solo dominio | Baja | Gratis-$10 |
| **OV** (Organization Validated) | Empresas medianas | Dominio + Organización | Media | $50-$100 |
| **EV** (Extended Validation) | E-commerce, Banca | Completa verificación | Alta | $100-$300 |
| **Wildcard** | Múltiples subdominios | `*.ejemplo.com` | Según validación | +$20-50 |
| **SAN/UCC** | Múltiples dominios | Varios dominios | Según validación | +$10-30 |

**Características DV (Let's Encrypt)**:
```
Validación automática
Renovación automática por ACME (90 días; 64 desde el 10-02-2027 y 45 desde el 16-02-2028)
Gratis y confiable
Ideal para desarrolladores
No verifica organización
```

###  Certificados de Cliente

Autentican usuarios o aplicaciones en conexiones TLS mutuas.

| Aspecto | Detalle |
|--------|--------|
| **Uso** | Autenticación mutua TLS, VPN, acceso SSH |
| **Validación** | Depende del emisor (puede ser auto-firmado) |
| **Confianza** | Necesita configuración en servidor |
| **Renovación** | Manual o automática según CA |
| **CA pública** | Let's Encrypt ya no emite `clientAuth` (perfil retirado el 08-07-2026): usar una PKI privada |
| **S/MIME** | Firma y cifrado de correos electrónicos |

### Certificados Auto-Firmados

Certificados donde el emisor es el propietario.

| Característica | Valor |
|----------------|-------|
| **Firma de** | Sí mismo (auto-firmado) |
| **Cadena de confianza** | No existe (root = sí mismo) |
| **Validación automática** |  No (navegador advierte) |
| **Seguridad MitM** |  Vulnerable sin validación manual |
| **Uso** | Testing, desarrollo, infraestructura privada |
| **Ventaja** | Gratis, rápido, sin dependencias |
| **Desventaja** | No proporciona confianza a terceros |

**IMPORTANTE**: Nunca usar auto-firmados en producción con exposicion publica.

### Certificados Especiales

| Tipo | Descripción | Casos de Uso |
|------|-------------|------------|
| **Subject Alt Name (SAN)** | Múltiples names en un certificado | www.ejemplo.com, ejemplo.com, api.ejemplo.com |
| **Wildcard (*)** | Cubre todos los subdominios | `*.ejemplo.com` cubre test.ejemplo.com, prod.ejemplo.com |
| **Code Signing** | Firma código/ejecutables | Aplicaciones Windows, macOS |
| **Timestamp** | Marca temporal verificada | Firma documentos electrónicos |
| **OCSP Responder** | Verifica revocación en tiempo real | OCSP Stapling en servidores |
| **Time Stamping Authority** | Prueba de existencia temporal | Sellado de tiempo notarial |

---

### Infraestructura PKI

### Componentes de una PKI Completa

```
┌─────────────────────────────────────────────────────────────┐
│              PUBLIC KEY INFRASTRUCTURE (PKI)                 │
├─────────────────────────────────────────────────────────────┤
│                                                              │
│  ┌──────────────────────────────────────────────────────┐  │
│  │ CA RAÍZ (Root CA)                                    │  │
│  │ - Auto-firmado                                       │  │
│  │ - Máxima confianza                                   │  │
│  │ - Mantener OFFLINE                                   │  │
│  └──────────────────────────────────────────────────────┘  │
│                      ↓                                      │
│  ┌──────────────────────────────────────────────────────┐  │
│  │ CA INTERMEDIA (Intermediate CA)                      │  │
│  │ - Firmada por Root CA                                │  │
│  │ - Emite certificados leaf                            │  │
│  │ - Puede estar ONLINE                                 │  │
│  └──────────────────────────────────────────────────────┘  │
│                      ↓                                      │
│  ┌──────────────────────────────────────────────────────┐  │
│  │ CERTIFICADOS LEAF (Servidor, Cliente, Email)        │  │
│  │ - Emitidos por CA Intermedia                         │  │
│  │ - Firmados con clave privada de CA                   │  │
│  └──────────────────────────────────────────────────────┘  │
│                                                              │
│  ┌──────────────────────────────────────────────────────┐  │
│  │ COMPONENTES DE SOPORTE                               │  │
│  │ - CRL (Certificate Revocation List)                  │  │
│  │ - OCSP (Online Certificate Status Protocol)          │  │
│  │ - Repositorio de certificados                        │  │
│  │ - Timestamping Authority                             │  │
│  └──────────────────────────────────────────────────────┘  │
│                                                              │
└─────────────────────────────────────────────────────────────┘
```

### Niveles de Confianza Recomendados

| Nivel | Descripción | Seguridad | Ejemplo |
|-------|-------------|----------|---------|
| **1 Nivel** | Certificado auto-firmado solo | 🔴 Baja | Testing local |
| **2 Niveles** | Root → Certificado | 🟠 Media | Pequeñas empresas |
| **3 Niveles** | Root → Intermedia → Certificado | 🟢 Alta | Recomendado estándar |
| **4 Niveles** | Root → Sub-Int1 → Sub-Int2 → Certificado | 🟢 Muy Alta | Grandes organizaciones |

**Recomendación Mínima: 3 Niveles**

---

### Extensiones y Formatos

### Formatos de Certificados

| Extensión | Formato | Codificación | Contenido | Soporte |
|-----------|---------|--------------|----------|---------|
| **.pem** | PEM | Base64 ASCII | Cert + opcional clave privada | 🌍 Universal |
| **.crt** | X.509 | PEM o DER | Solo certificado público | 🌍 Universal |
| **.cer** | X.509 | PEM o DER | Solo certificado público | Windows/Unix |
| **.der** | X.509 | Binario | Certificado (no legible en texto) | Sistemas legacy |
| **.pfx** | PKCS#12 | Binario | Cert + clave privada + CA chain | Windows/macOS |
| **.p12** | PKCS#12 | Binario | Igual a .pfx (alias) | macOS/Linux |
| **.p7b** | PKCS#7 | ASCII | Cadena de certificados | Windows |
| **.p7c** | PKCS#7 | ASCII | Igual a .p7b | Windows |
| **.key** | PEM | Base64 ASCII | Clave privada (NO certificado) | 🌍 Universal |
| **.csr** | PKCS#10 | PEM | Solicitud de firma de certificado | 🌍 Universal |
| **.jks** | Java | Binario | Almacén de certificados Java | Java solo |

### Estructura de Archivo PEM

```
-----BEGIN CERTIFICATE-----
MIIFWzCCA0OgAwIBAgIUK7Y4N5R9Sv7Fz8qJ...
(base64 encoded certificate data)
...
V3kLzQkJIhZ7tTvQGZL0QmZoqiM=
-----END CERTIFICATE-----

-----BEGIN PRIVATE KEY-----
MIIEvQIBADANBgkqhkiG9w0BAQEFAASCA...
(base64 encoded private key data)
...
kJOy3S7qhHZ1yI8xFxdR=
-----END PRIVATE KEY-----
```

### Archivo KEY

```
-----BEGIN RSA PRIVATE KEY-----
MIIEpAIBAAKCAQEA1234567890...
(base64 encoded private key)
...
-----END RSA PRIVATE KEY-----
```

> **Nota PQC:** las claves ML-DSA, SLH-DSA y ML-KEM se guardan en formato PKCS#8 (`-----BEGIN PRIVATE KEY-----`); no existe un formato "RSA/EC PRIVATE KEY" para ellas. Sus certificados son mucho más grandes (≈ 5-6 KB con ML-DSA-65, frente a ≈ 1 KB con ECDSA P-384). Se recomienda usar siempre PKCS#8 también en claves clásicas.

### Archivo CSR (Certificate Signing Request)

```
-----BEGIN CERTIFICATE REQUEST-----
MIICkzCCAXsCAQAwRTELMAkGA1UEBhMCQVU...
(base64 encoded CSR data)
...
-----END CERTIFICATE REQUEST-----
```

---

### Recomendaciones de seguridad

### Matriz de algoritmo y tamaño de clave

| Contexto | Clásico (solo transición) | PQC / híbrido (objetivo) | Validez | OCSP | Recomendación |
|----------|---------------------------|--------------------------|---------|------|---------------|
| **HTTPS Público** | ECDSA P-384 o RSA ≥ 3072; sin CA P-256 en la cadena | KEX híbrido X25519MLKEM768; ML-DSA-65 cuando la CA lo ofrezca | ≤ 200 días (100 desde 15-03-2027, 47 en 2029) | Si la CA lo ofrece (Let's Encrypt: solo CRL) | Let's Encrypt con ACME y renovación automática |
| **SSH Servidor** | Ed25519 o ECDSA P-384 (indicar `-t` explícitamente) | `ssh-mldsa44-ed25519` (OpenSSH ≥ 10.5) | CA SSH: ≤ 1 año; certificados de usuario: horas o días | N/A (usar `RevokedKeys`) | Certificados SSH con CA propia; híbrido ML-DSA + Ed25519 cuando haya soporte |
| **Base de Datos (TLS)** | ECDSA P-384 o RSA ≥ 3072 | KEX híbrido; ML-DSA-65 en PKI privada | 1 año | Sí | Si es TLS |
| **VPN/IPsec** | ECDSA P-384 | ML-KEM híbrido (RFC 9370); ML-DSA según equipo | 1-2 años | Sí | Recomendado |
| **Cliente TLS Mutuo** | ECDSA P-384 o RSA ≥ 3072 | ML-DSA-65 en PKI privada | ≤ 1 año | Opcional | Validación servidor necesaria |
| **Firma Código / Firmware** | RSA ≥ 3072 | ML-DSA-87; LMS/XMSS en firmware | 3 años | Sí | Timestamp obligatorio |
| **Correo S/MIME** | RSA ≥ 3072 o ECDSA P-384 | ML-DSA/ML-KEM según cliente de correo | 1-3 años | Opcional | Validación de identidad |

### Tabla de recomendaciones de seguridad (ENS nivel alto)

| Aspecto | Recomendación | Mínimo | Óptimo | Por qué |
|--------|---------------|--------|---------|---------|
| **Vigencia** | Públicos: ≤ 200 días (mar-2026), 100 (2027), 47 (2029) según CA/B Forum | 200 días | 47 días con ACME | Agilidad criptográfica |
| **Nombre** | Literalidad del FQDN | - | CN=ejemplo.com | Evitar wildcard riesgoso |
| **CA Emisora** | Reconocida y confiable | - | Let's Encrypt, Sectigo, DigiCert | Evita MitM |
| **Niveles Confianza** | Mínimo 3 | 2 | 4 | Seguridad en profundidad |
| **Cadena de CA** | Sin claves de CA ECDSA P-256 (intermedias incluidas) | - | CA P-384 o ML-DSA | Chrome dejará de confiar el 15-03-2027 |
| **Algoritmo Firma** | SHA-384/512 (clásico) o ML-DSA / SLH-DSA (PQC) | SHA-256 | ML-DSA-65/87 | SHA-1 deprecado; RSA y ECDSA vulnerables a Shor |
| **Algoritmo Clave** | ECDSA P-384 o RSA ≥ 3072 (transición); ML-DSA cuando haya soporte | RSA 3072 | ML-DSA-65/87 (o doble certificado) | RSA < 3072 sin margen; NIST IR 8547: obsoleto 2030, no permitido 2035 |
| **Key Exchange** | ECDHE + ML-KEM híbrido (PFS) | ECDHE-P384 | X25519MLKEM768 o SecP384r1MLKEM1024 | Evita compromiso histórico (Harvest Now, Decrypt Later) |
| **Validación Cliente** | RFC 5280 path building | - | Strict | Mitiga ataques cadena |
| **Revocación** | CRL u OCSP Stapling, según la CA | CRL | OCSP Stapling si la CA tiene OCSP; vigencia corta | Let's Encrypt retiró OCSP en 2025 |
| **Protocolo TLS** | TLS 1.2+ (solo ECDHE + AEAD) | TLS 1.2 | TLS 1.3 con grupo híbrido | Elimina debilidades |
| **Clave Privada** | Cifrada AES-256 | Sí | AES-256 | Protección en disco |
| **Hardware de Clave** | HSM/TPM si clasif. (HSM con soporte ML-DSA) | Opcional | Sí | Máxima seguridad |
| **Agilidad PQC** | Inventario de certificados y claves + plan de migración | Inventario | Inventario automatizado | Cambiar de algoritmo sin rehacer la PKI |

### NO Hacer

| Configuración | Riesgo | Alternativa |
|---------------|--------|------------|
| **Certificado comodín `*.com`** | 🔴 CRÍTICO | Usar dominios específicos |
| **Validez > 200 días en certificados públicos** | 🔴 CRÍTICO | Renovación automática (ACME) |
| **RSA < 2048 bits** | 🔴 CRÍTICO | RSA ≥ 3072, ECDSA P-384 o ML-DSA |
| **CA raíz o intermedia con ECDSA P-256** | 🔴 CRÍTICO (Chrome, 15-03-2027) | ECDSA P-384 o ML-DSA |
| **Auto-firmado en producción** | 🔴 CRÍTICO | Usar CA confiable |
| **SHA-1 en certificado** | 🔴 CRÍTICO | SHA-384 o superior |
| **DES/3DES para cifrar privada** | 🔴 CRÍTICO | AES-256 |
| **Sin OCSP ni CRL** | 🟠 ALTO | Implementar revocación |
| **TLS 1.0/1.1** | 🟠 ALTO | TLS 1.2 o 1.3 |
| **RSA estático (sin PFS)** | 🟠 ALTO | ECDHE o DHE, con híbrido ML-KEM |
| **Solo RSA/ECDSA en datos de larga vida, sin plan PQC** | 🟠 ALTO | KEX híbrido ya, inventario y plan de migración |
| **RSA 2048 en certificados nuevos** | 🟠 MEDIO | Solo legado; preferir RSA 3072, ECDSA P-384 o ML-DSA |
| **Certificado sin SAN** | 🟠 MEDIO | Añadir SAN |

---

### Guía Paso a Paso

### Crear CA Raíz (Autoridad Certificadora)

> Esta guía crea una PKI **clásica** (RSA 3072). Para ECDSA P-384 sustituir `openssl genrsa -out X.key 3072` por `openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-384 -out X.key`. Para una PKI **post-cuántica** (ML-DSA) ver [Certificados post-cuánticos con OpenSSL](#certificados-post-cuánticos-con-openssl-35).

#### Paso 1: Generar clave privada RSA (3072 bits)

```bash
openssl genrsa -out ca.key 3072
```

**Archivo generado**: `ca.key` (clave privada; OpenSSL 3.x no muestra salida si no hay errores)

#### Paso 2: Crear certificado raíz auto-firmado (válido 10 años)

```bash
openssl req -x509 -new -nodes \
  -key ca.key \
  -sha256 \
  -days 3650 \
  -out ca.crt \
  -subj "/C=ES/ST=Madrid/L=Madrid/O=Hacking y Seguridad/CN=CA Raiz Hacking y Seguridad"
```

**Parámetros**:
- `-x509` - Crear certificado X.509 auto-firmado
- `-new` - Nueva solicitud
- `-sha256` - Usar SHA-256 para firma
- `-days 3650` - Válido 10 años
- `-subj` - Datos directos (sin prompt interactivo)

**Archivo generado**: `ca.crt` (certificado raíz público)

**Verificar certificado**:
```bash
openssl x509 -in ca.crt -text -noout
```

### Crear Certificado Intermedio

#### Paso 1: Generar clave privada

```bash
openssl genrsa -out intermediate.key 3072
```

#### Paso 2: Crear CSR (Certificate Signing Request)

```bash
openssl req -new \
  -key intermediate.key \
  -out intermediate.csr \
  -subj "/C=ES/ST=Madrid/L=Madrid/O=Hacking y Seguridad/CN=CA Intermedia"
```

#### Paso 3: Crear archivo de extensiones

```bash
cat > intermediate.ext << EOF
basicConstraints=CA:TRUE,pathlen:0
keyUsage=critical,keyCertSign,cRLSign
EOF
```

#### Paso 4: Firmar con CA raíz

```bash
openssl x509 -req \
  -in intermediate.csr \
  -CA ca.crt \
  -CAkey ca.key \
  -CAcreateserial \
  -out intermediate.crt \
  -days 3650 \
  -sha256 \
  -extfile intermediate.ext
```

**Archivo generado**: `intermediate.crt` (certificado intermedio)

### Crear Certificado de Servidor

#### Paso 1: Generar clave privada

```bash
openssl genrsa -out server.key 3072
```

#### Paso 2: Crear CSR

```bash
openssl req -new \
  -key server.key \
  -out server.csr \
  -subj "/C=ES/ST=Madrid/L=Madrid/O=Hacking y Seguridad/CN=ejemplo.com"
```

#### Paso 3: Crear archivo de extensiones (SAN)

```bash
cat > server.ext << EOF
subjectAltName=DNS:ejemplo.com,DNS:www.ejemplo.com,DNS:api.ejemplo.com
keyUsage=critical,digitalSignature,keyEncipherment
extendedKeyUsage=serverAuth
EOF
```

#### Paso 4: Firmar con CA intermedia

```bash
openssl x509 -req \
  -in server.csr \
  -CA intermediate.crt \
  -CAkey intermediate.key \
  -CAcreateserial \
  -out server.crt \
  -days 200 \
  -sha256 \
  -extfile server.ext
```

> Validez de 200 días: máximo permitido a los certificados públicos desde mar-2026 (100 días en 2027, 47 en 2029). En una PKI privada puede ser mayor, pero conviene acortarla y automatizar la renovación.

**Archivos generados**:
- `server.key` - Clave privada (GUARDAR SEGURO)
- `server.crt` - Certificado servidor

###  Crear Certificado de Cliente

#### Paso 1: Generar clave privada

```bash
openssl genrsa -out client.key 3072
```

#### Paso 2: Crear CSR

```bash
openssl req -new \
  -key client.key \
  -out client.csr \
  -subj "/C=ES/ST=Madrid/L=Madrid/O=Hacking y Seguridad/CN=usuario@ejemplo.com"
```

#### Paso 3: Crear extensiones

```bash
cat > client.ext << EOF
keyUsage=critical,digitalSignature,keyEncipherment
extendedKeyUsage=clientAuth
EOF
```

#### Paso 4: Firmar con CA intermedia

```bash
openssl x509 -req \
  -in client.csr \
  -CA intermediate.crt \
  -CAkey intermediate.key \
  -CAcreateserial \
  -out client.crt \
  -days 365 \
  -sha256 \
  -extfile client.ext
```

### Crear Cadena de Certificados

Combinar certificados para presentar al cliente:

```bash
# Cadena completa (para servidor)
cat intermediate.crt ca.crt > ca-chain.crt

# O en un solo PEM
cat server.crt intermediate.crt ca.crt > fullchain.pem
```

### Conversiones de Formato

#### PEM → DER (binario)

```bash
openssl x509 -in certificado.pem -outform DER -out certificado.der
```

#### PEM + KEY → PKCS#12 (.pfx)

```bash
openssl pkcs12 -export \
  -out certificado.pfx \
  -inkey server.key \
  -in server.crt \
  -certfile ca-chain.crt \
  -password pass:contraseña123
```

#### PKCS#12 → PEM

```bash
openssl pkcs12 -in certificado.pfx -out certificado.pem -nodes
```

---

### Scripts Disponibles

| Script | Para qué sirve | Uso | Requiere |
|--------|----------------|-----|----------|
| [`verifica_certificado.sh`](#-script-verifica_certificadosh) | ¿El certificado es auténtico o simulado? (cualquier puerto TLS) | `./verifica_certificado.sh host puerto [nombre]` | openssl |
| [`verifica_ca.sh`](#-script-verifica_cash) | Auditar la PKI de un dominio | `sh verifica_ca.sh dominio.com` | openssl, nmap, sublist3r, host |
| [`crt.sh`](#-script-crtsh) | Buscar subdominios en Certificate Transparency | `sh crt.sh dominio.com` | curl, python |
| [`checkcerts.sh`](#-script-checkcertssh) | Verificación masiva de un listado | `bash checkcerts.sh` | openssl, `fqdn.txt` |
| [`tlsx.sh`](#-script-tlsxsh) | Detectar certificados problemáticos en masa | `sh tlsx.sh` | tlsx, `fqdn.txt` |
| [`curlssl.sh`](#-script-curlsslsh) | Ver el detalle de una conexión HTTPS | `bash curlssl.sh https://url` | curl |
| [`generacert.sh`](#-script-generacertsh) | CA propia + certificado de servidor, instalados en el sistema | `sudo bash generacert.sh` | root, Debian/Kali/Ubuntu |
| [`gencerts.sh`](#-script-gencertssh) | CA, servidor y cliente para Java (TLS mutuo) | `bash gencerts.sh` | openssl, keytool |
| [`gentlscert.sh`](#-script-gentlscertsh) | Certificado autofirmado rápido | `bash gentlscert.sh` | openssl ≥ 1.1.1 |
| [`instalar.sh`](#-script-instalarsh) | Instalar `tlsx` | `bash instalar.sh` | wget, unzip, sudo |

> Los scripts que generan certificados usan **RSA** (clásico). Para ML-DSA ver [Certificados post-cuánticos con OpenSSL](#certificados-post-cuánticos-con-openssl-35). Ejecutar las auditorías solo sobre sistemas propios o con autorización.

### 🔧 Script: verifica_certificado.sh

Comprueba si un certificado TLS está **realmente emitido** por la CA que dice. Un autofirmado puede copiar el `subject` y el `issuer` de uno legítimo, pero no la firma de la CA.

```bash
chmod +x verifica_certificado.sh
# Web, por dominio
./verifica_certificado.sh hackingyseguridad.com 443
# Por IP: indicar el nombre que dice ser el certificado (SNI y verificación)
./verifica_certificado.sh 172.67.214.32 443 hackingyseguridad.com
# Correo en puerto no estándar
./verifica_certificado.sh 95.216.43.40 4993 pop3.movistar.es
```

**Muestra:** `subject`, `issuer`, fechas, SAN, resultado de `openssl verify` y veredicto.

| Resultado | Significado |
|-----------|-------------|
| `AUTENTICO` | La cadena llega a una CA de confianza **del sistema** y el nombre coincide |
| `NO AUTENTICO` | Autofirmado, CA privada no instalada, caducado o nombre que no coincide (ver el error de `openssl`) |
| `SIN CONEXION` | No conecta o el servicio no habla TLS (código de salida 2) |

**Limitaciones:**
- No comprueba revocación (CRL/OCSP).
- El código de salida es 0 tanto con `AUTENTICO` como con `NO AUTENTICO`: en automatizaciones hay que leer el texto.
- Indicar siempre el nombre DNS como tercer argumento al conectar por IP (no verifica SAN de tipo IP).
- No negocia STARTTLS (puertos 25, 587, 143, 110).
- Si la CA propia está instalada en el equipo (p. ej. tras `generacert.sh`), sus certificados saldrán como `AUTENTICO`.

### 🔧 Script: verifica_ca.sh

Audita la PKI de un dominio: escanea puertos TLS con `nmap --script=ssl-cert`, busca subdominios con `sublist3r`, resuelve DNS y muestra la cadena del puerto 443, la organización, CA raíz e intermedia, el tipo de PKI y un veredicto.

```bash
sh verifica_ca.sh ejemplo.com
```

> ⚠️ **No usar su veredicto para detectar certificados falsos.** Una de sus tres validaciones usa la propia cadena recibida como CA de confianza, por lo que un **autofirmado puede salir como `CERTIFICADO CONFIABLE`**. Tampoco comprueba que el nombre coincida. Para autenticidad usar `verifica_certificado.sh`. La clasificación Pública/Privada se basa en el nombre de la CA y es orientativa.

### 🔧 Script: crt.sh

Busca nombres de un dominio en los registros de Certificate Transparency (crt.sh).

```bash
sh crt.sh hackingyseguridad.com
```

> ⚠️ Pendiente de revisar: consulta `https://crt.sh/api/v1/domain?q=`, que no es el formato de consulta habitual de crt.sh, y sus dos últimas órdenes usan una variable `RAW` sin definir. Alternativa:
>
> ```bash
> curl -s "https://crt.sh/?q=%25.ejemplo.com&output=json" | \
>   python3 -c 'import json,sys; print("\n".join(sorted({n for c in json.load(sys.stdin) for n in c["name_value"].split()})))'
> ```

### 🔧 Script: checkcerts.sh

Recorre `fqdn.txt` y muestra la línea `Verification` de `openssl s_client` para cada entrada.

```bash
printf 'ejemplo.com:443\nwww.ejemplo.com:443\n' > fqdn.txt
bash checkcerts.sh < /dev/null
```

Cada línea debe ir como `host:puerto`. Se redirige `/dev/null` para que `s_client` no quede esperando entrada. No comprueba que el nombre coincida con el certificado.

### 🔧 Script: tlsx.sh

Ejecuta `tlsx` sobre `fqdn.txt` y marca certificados caducados (`-ex`), autofirmados (`-ss`), con nombre que no coincide (`-mm`), revocados (`-re`) y no confiables (`-un`).

```bash
sh tlsx.sh      # no admite argumentos: lee fqdn.txt
```

### 🔧 Script: curlssl.sh

Muestra con `curl -vvv` la negociación TLS, el certificado y las cabeceras.

```bash
bash curlssl.sh https://ejemplo.com
```

> Usa `-k`, así que **no valida el certificado** (el `--cacert MyRootCA.crt` no tiene efecto). Sirve para inspeccionar, no para verificar.

### 🔧 Script: generacert.sh

Crea la CA raíz `MyRootCA` (RSA 3072, 3652 días), la registra como de confianza en el sistema y firma un certificado de servidor (RSA 3072, SAN `dominio` y `www.dominio`, 825 días). Antes de ejecutarlo, cambiar la variable `DOMINIO`.

```bash
sudo bash generacert.sh
```

| Fichero | Contenido |
|---------|-----------|
| `/etc/ssl/private/MyRootCA.key` | Clave privada de la CA (600) |
| `/etc/ssl/certs/MyRootCA.pem` | Certificado raíz (PEM) |
| `/etc/ssl/certs/MyRootCA.crt` | Certificado raíz (DER, para Windows) |
| `/usr/local/share/ca-certificates/MyRootCA.crt` | Copia registrada en el sistema |
| `/etc/ssl/private/<dominio>.key` | Clave privada del servidor (600) |
| `/etc/ssl/certs/<dominio>.pem` | Certificado del servidor |

> ⚠️ Quien tenga `MyRootCA.key` puede suplantar **cualquier dominio** en los equipos que confíen en ella. No copiarla ni subirla a Git. El certificado de servidor no incluye `extendedKeyUsage=serverAuth`, que los clientes de Apple exigen: añadirlo a las extensiones si se van a usar.

### 🔧 Script: gencerts.sh

Genera en el directorio actual, con claves RSA 4096 y validez de 730 días: CA (`ca.pem`, `ca.key`), servidor (`hacking1.pem`, `.pfx`, `.keystore.jks`), cliente (`client_cdg.*`) y los truststore Java. No crea CA intermedia.

```bash
bash gencerts.sh
```

> ⚠️ Solo laboratorio: la contraseña `Hacking0` va escrita en el script y las claves `.key` quedan sin cifrar. Los certificados firmados **no llevan SAN** (ni las extensiones `server_req`/`v3_req`, al no pasar `-extfile`), así que navegadores y clientes que verifiquen el nombre los rechazarán.

### 🔧 Script: gentlscert.sh

Genera `clave.key` (RSA 4096, sin contraseña, 600) y `certificado.crt` (autofirmado, SHA-256, 365 días, SAN `dominio` y `www.dominio`). Cambiar la variable `DOMINIO`.

```bash
bash gentlscert.sh
```

### 🔧 Script: instalar.sh

Descarga `tlsx` v1.1.9 (Linux amd64) y lo mueve a `/usr/local/bin/`. No instala OpenSSL.

```bash
bash instalar.sh
```

> ⚠️ Aplica `chmod 777 *.sh` en el directorio actual, lo que permite a cualquier usuario local modificar los scripts. Después: `chmod 755 *.sh`.

---

### Herramientas OpenSSL

###  Comandos Esenciales

#### Ver detalles de un certificado

```bash
openssl x509 -in cert.pem -text -noout
```

**Información mostrada**:
- Version, Serial Number
- Issuer (CA que lo emitió)
- Subject (a quién pertenece)
- Public Key info (tipo, tamaño)
- Validity (desde-hasta)
- Signature Algorithm
- Extensions (SAN, EKU, etc.)
- Thumbprint

#### Verificar cadena de certificados

```bash
openssl verify -CAfile ca.pem cert.pem
```

**Salida**:
- `cert.pem: OK` - Cadena válida
- `error 18` - Certificado autofirmado
- `error 20` - No se encuentra el certificado del emisor (falta la intermedia o la raíz)

#### Extraer información de CSR

```bash
openssl req -in cert.csr -text -noout
```

#### Convertir certificado de PEM a DER

```bash
openssl x509 -in cert.crt -outform DER -out cert.der
```

#### Verificar clave privada

```bash
openssl rsa -in private.key -check
```

#### Extraer clave pública de privada

```bash
openssl rsa -in private.key -pubout -out public.key
```

#### Verificar que clave privada coincide con certificado

```bash
# Válido para cualquier algoritmo (RSA, ECDSA, ML-DSA...): comparar la clave pública
openssl x509 -in cert.crt -noout -pubkey | openssl sha256
openssl pkey -in private.key -pubout | openssl sha256

# Solo RSA: comparar módulos (deben ser iguales)
openssl x509 -noout -modulus -in cert.crt | openssl sha256
openssl rsa -noout -modulus -in private.key | openssl sha256
```

#### Conectar a servidor TLS y ver certificado

```bash
openssl s_client -connect ejemplo.com:443 -showcerts
```

**Información proporcionada**:
- Certificado presentado
- Cadena de certificados
- Versión TLS usada
- Cifrado negociado
- Información de sesión

#### Firmar con certificado (ejemplo)

```bash
# Clásico (RSA/ECDSA)
openssl dgst -sha256 -sign private.key datos.txt > firma.sig

# Post-cuántico (ML-DSA, OpenSSL ≥ 3.5): firma directa, sin hash externo
openssl pkeyutl -sign -inkey mldsa.key -rawin -in datos.txt -out firma.sig
```

#### Verificar firma

```bash
# Clásico
openssl dgst -sha256 -verify public.key -signature firma.sig datos.txt

# Post-cuántico (ML-DSA)
openssl pkey -in mldsa.key -pubout -out mldsa.pub
openssl pkeyutl -verify -pubin -inkey mldsa.pub -rawin -in datos.txt -sigfile firma.sig
```

###  Tabla de Comandos OpenSSL Comunes

| Tarea | Comando | Archivo Input | Archivo Output |
|-------|---------|---------------|----------------|
| Generar clave RSA | `openssl genrsa -out key.key 3072` | - | `.key` |
| Generar ECDSA P-384 | `openssl ecparam -name secp384r1 -genkey -noout -out key.ec` | - | `.ec` |
| Generar ML-DSA (PQC) | `openssl genpkey -algorithm ML-DSA-65 -out mldsa.key` | - | `.key` |
| Generar SLH-DSA (PQC) | `openssl genpkey -algorithm SLH-DSA-SHA2-128s -out slh.key` | - | `.key` |
| Generar ML-KEM (PQC) | `openssl genpkey -algorithm ML-KEM-768 -out mlkem.key` | - | `.key` |
| Listar algoritmos PQC | `openssl list -signature-algorithms \| grep -Ei "ml-dsa\|slh-dsa"` | - | Terminal |
| Crear CSR | `openssl req -new -key key.key -out cert.csr` | `.key` | `.csr` |
| Auto-firmar | `openssl req -x509 -key key.key -days 365 -out cert.crt` (también con ML-DSA) | `.key` | `.crt` |
| Ver certificado | `openssl x509 -in cert.crt -text -noout` | `.crt` | Terminal |
| Ver CSR | `openssl req -in cert.csr -text -noout` | `.csr` | Terminal |
| Ver clave privada | `openssl rsa -in key.key -text -noout` | `.key` | Terminal |
| Convertir PEM→DER | `openssl x509 -in cert.pem -outform DER -out cert.der` | `.pem` | `.der` |
| Convertir DER→PEM | `openssl x509 -in cert.der -inform DER -out cert.pem` | `.der` | `.pem` |
| Convertir a PKCS12 | `openssl pkcs12 -export -in cert.crt -inkey key.key -out cert.pfx` | `.crt`, `.key` | `.pfx` |
| Extraer de PKCS12 | `openssl pkcs12 -in cert.pfx -out cert.pem -nodes` | `.pfx` | `.pem` |
| Verify certificado | `openssl verify -CAfile ca.pem cert.pem` | `.pem` | Terminal |
| Ver cadena TLS | `openssl s_client -connect ejemplo.com:443 -showcerts` | - | Terminal |

---

### Validación 

### Validar un certificado

#### 1. Verificar que está dentro de vigencia

```bash
openssl x509 -in cert.pem -noout -dates
```

**Salida**:
```
notBefore=Jan  1 00:00:00 2024 GMT
notAfter=Jan  1 00:00:00 2025 GMT
```

#### 2. Comprobar que la clave privada coincide

```bash
# Cualquier algoritmo (RSA, ECDSA, ML-DSA...): hash de la clave pública
openssl x509 -in cert.crt -noout -pubkey | openssl sha256
openssl pkey -in cert.key -pubout | openssl sha256
# Deben ser idénticos
```

#### 3. Validar cadena de confianza

```bash
openssl verify -CAfile ca-bundle.pem -untrusted intermediate.pem cert.pem
```

#### 4. Verificar extensiones críticas

```bash
openssl x509 -in cert.pem -text -noout | grep -A5 "X509v3 extensions"
```

**Extensiones importantes**:
- `basicConstraints` - Si es CA o Leaf
- `keyUsage` - Uso de clave (digitalSignature, keyEncipherment, etc.)
- `extendedKeyUsage` - Uso específico (serverAuth, clientAuth, etc.)
- `subjectAltName` - Nombres alternativos
- `authorityKeyIdentifier` - ID clave de la CA
- `subjectKeyIdentifier` - ID clave del certificado

### Auditar Certificado (Checklist)

```bash
#!/bin/bash
# Script de auditoría de certificado

CERT="cert.pem"

echo "=== AUDITORÍA DE CERTIFICADO ==="

echo -e "\n1. Sujeto y Emisor:"
openssl x509 -in $CERT -noout -subject -issuer

echo -e "\n2. Validez:"
openssl x509 -in $CERT -noout -dates

echo -e "\n3. Tamaño de clave:"
openssl x509 -in $CERT -noout -text | grep -E "Public-Key|Public Key Algorithm"

echo -e "\n4. Algoritmo de firma:"
openssl x509 -in $CERT -noout -text | grep "Signature Algorithm"

echo -e "\n5. Extensiones SAN:"
openssl x509 -in $CERT -noout -text | grep -A1 "Subject Alternative Name"

echo -e "\n6. Huella digital (SHA-256):"
openssl x509 -in $CERT -noout -fingerprint -sha256

echo -e "\n7. Verificación de cadena:"
openssl verify -CAfile ca.pem $CERT && echo "✅ Cadena válida" || echo "❌ Cadena inválida"

echo -e "\n8. Vigencia (máx. 200 días en certificados públicos):"
NB=$(date -d "$(openssl x509 -in $CERT -noout -startdate | cut -d= -f2)" +%s)
NA=$(date -d "$(openssl x509 -in $CERT -noout -enddate | cut -d= -f2)" +%s)
DIAS=$(( (NA - NB) / 86400 ))
[ $DIAS -le 200 ] && echo "✅ $DIAS días" || echo "🟠 $DIAS días (revisar si es un certificado público)"

echo -e "\n9. Preparación post-cuántica:"
ALG=$(openssl x509 -in $CERT -noout -text | awk -F': ' '/Public Key Algorithm/ {print $2; exit}')
case "$ALG" in
  ML-DSA*|SLH-DSA*) echo "✅ PQC: $ALG" ;;
  rsaEncryption|id-ecPublicKey|ED25519|ED448) echo "🟠 Clásico ($ALG): planificar migración a ML-DSA/SLH-DSA" ;;
  *) echo "❓ $ALG" ;;
esac
if openssl x509 -in $CERT -noout -text | grep -q "CA:TRUE" && \
   openssl x509 -in $CERT -noout -text | grep -qE "NIST CURVE: P-256|prime256v1"; then
  echo "❌ CA con ECDSA P-256: Chrome dejará de confiar el 15-03-2027"
fi
```

---

### Cadena de Certificados

### 🔗 Estructura de una Cadena Válida

```
Certificado Leaf
    ↑
    │ Firmado por
    │
CA Intermedia
    ↑
    │ Firmado por
    │
CA Raíz (Trusted)
```

### Crear cadena completa

```bash
# Orden correcto: Leaf → Intermediate → Root
cat server.crt intermediate.crt ca.crt > chain.pem

# Para Apache (servidor + cadena)
cat server.crt intermediate.crt > bundle.pem
```

###  Validar cadena

```bash
openssl verify -CAfile ca.crt -untrusted intermediate.crt server.crt
```

**Salida correcta**: `server.crt: OK`

### Verificar cadena en servidor web

#### Apache

```apache
SSLCertificateFile /path/to/server.crt
SSLCertificateKeyFile /path/to/server.key
SSLCertificateChainFile /path/to/chain.pem
```

#### Nginx

```nginx
ssl_certificate /path/to/chain.pem;
ssl_certificate_key /path/to/server.key;
```

#### HAProxy

```
bind :443 ssl crt /path/to/server.pem
# En server.pem: server.crt + server.key + intermediate.crt
```

---

### Revocación de Certificados

### Metodos de revocación

| Método | Tipo | Latencia | Complejidad | Uso |
|--------|------|----------|------------|-----|
| **CRL** | File | ~Diaria | Media | Traditional |
| **OCSP** | Query | ~Minutos | Alta | Moderno |
| **OCSP Stapling** | Cached | ~Minutos | Muy Alta | Óptimo |

###  Revocar un certificado

> Las CA públicas reducen el uso de OCSP: Let's Encrypt lo retiró en 2025 y sus certificados solo incluyen el punto de distribución de CRL.

#### Paso 1: Crear base de datos de revocación (CA)

```bash
# Crear directorio de CA
mkdir -p ca/certs ca/crl ca/newcerts
touch ca/index.txt
echo "01" > ca/serial
echo "01" > ca/crlnumber
```

#### Paso 2: Revocar certificado

```bash
openssl ca -revoke cert_to_revoke.pem \
  -keyfile ca.key \
  -cert ca.crt \
  -config openssl.cnf
```

#### Paso 3: Generar CRL (Certificate Revocation List)

```bash
openssl ca -gencrl \
  -keyfile ca.key \
  -cert ca.crt \
  -out ca.crl \
  -config openssl.cnf
```

#### Paso 4: Ver CRL

```bash
openssl crl -in ca.crl -text -noout
```

### Verificar revocación

#### Mediante CRL

```bash
openssl verify -CAfile ca.pem -crl_check cert.pem
```

#### Mediante OCSP

```bash
# Obtener URL OCSP del certificado
openssl x509 -in cert.pem -noout -ocsp_uri

# Consultar estado OCSP
openssl ocsp -issuer ca.pem -cert cert.pem -url http://ocsp.ca.com
```

**Posibles respuestas**:
- `good` - Certificado válido
- `revoked` - Certificado revocado
- `unknown` - Estado desconocido

> **PQC:** las CRL y las respuestas OCSP firmadas con ML-DSA son mucho mayores (firma de 3309 bytes en ML-DSA-65). Preferir OCSP Stapling y CRL particionadas.

---

### Post-Cuántico

### Estado a diciembre de 2026

- **Estándares NIST:** FIPS 203 (ML-KEM), FIPS 204 (ML-DSA) y FIPS 205 (SLH-DSA), publicados en agosto de 2024. FN-DSA (Falcon, FIPS 206) sigue en desarrollo y HQC fue seleccionado en 2025 como respaldo de ML-KEM.
- **Calendario:** NIST IR 8547 (versión final, octubre de 2026): RSA, ECDSA, EdDSA, DH y ECDH quedan obsoletos después de 2030 y no permitidos después de 2035.
- **Intercambio de claves (ya desplegable):** TLS 1.3 con X25519MLKEM768 o SecP384r1MLKEM1024 (RFC 10024); SSH con `mlkem768x25519-sha256` (OpenSSH ≥ 9.9).
- **Firmas:** OpenSSH 10.4 introdujo ML-DSA-44 + Ed25519 como experimental; 10.5 lo estandariza como `ssh-mldsa44-ed25519` (las claves experimentales deben regenerarse) y 10.6p2 lo admite como firma de CA. En la Web pública, Chrome dejará de confiar en CA con ECDSA P-256 el 15-03-2027, y Let's Encrypt prevé ML-DSA y Merkle Tree Certificates para 02-2027. Mientras tanto, los certificados ML-DSA se usan en PKI privadas y laboratorios.
- **Análisis con IA:** Anthropic y OpenAI han confirmado debilidades en parte de la criptografía de Internet (p. ej. HAWK y AES-128 con rondas reducidas); según ambas, los estándares PQC de NIST no están afectados y no hay peligro inmediato.

> **Importante:** el intercambio de claves híbrido protege la confidencialidad frente a "Harvest Now, Decrypt Later", pero **no autentica**. La autenticación depende del certificado, que sigue siendo RSA/ECDSA hasta que las CA emitan certificados ML-DSA.

### Algoritmos post-cuánticos recomendados

| Algoritmo | Tipo | Tamaños | Estado | Recomendación |
|-----------|------|---------|--------|---------------|
| **ML-KEM-768** (Kyber) | KEM | Clave pública 1184 bytes; texto cifrado 1088 bytes | 🟢 NIST FIPS 203 | Media / Alta |
| **ML-KEM-1024** | KEM | Clave pública 1568 bytes | 🟢 NIST FIPS 203 | Muy Alta (CNSA 2.0) |
| **ML-DSA-44** (Dilithium) | Firma | Clave pública 1312 bytes; firma 2420 bytes | 🟢 NIST FIPS 204 | Media |
| **ML-DSA-65** | Firma | Clave pública 1952 bytes; firma 3309 bytes | 🟢 NIST FIPS 204 | Recomendado |
| **ML-DSA-87** | Firma | Clave pública 2592 bytes; firma 4627 bytes | 🟢 NIST FIPS 204 | Muy Alta (CNSA 2.0) |
| **SLH-DSA** (SPHINCS+) | Firma (hash, sin estado) | Clave pública 32-64 bytes; firma 7,8-49 KB | 🟢 NIST FIPS 205 | Alternativa conservadora (CA raíz, firmware) |
| **FN-DSA** (Falcon) | Firma | Falcon-512: clave pública 897 bytes; firma ≈ 666 bytes | 🟠 FIPS 206 (en desarrollo) | Esperar al estándar final |
| **X25519MLKEM768** | KEM híbrido | Clave pública 1216 bytes | 🟢 Desplegado en navegadores y CDN (RFC 10024) | Recomendado (TLS 1.3) |
| **SecP384r1MLKEM1024** | KEM híbrido | P-384 + ML-KEM-1024 | 🟢 RFC 10024 | Máxima seguridad |
| **ssh-mldsa44-ed25519** | Firma híbrida | ML-DSA-44 + Ed25519 | 🟠 OpenSSH ≥ 10.5 (borrador IETF) | Claves de host y de usuario SSH |
| **HQC** | KEM (códigos) | — | 🟠 Seleccionado por NIST (2025), en estandarización | Respaldo de ML-KEM |
| **LMS / XMSS** | Firma con estado | — | 🟢 NIST SP 800-208 | Firmware y arranque seguro |

### Impacto en certificados y PKI

| Aspecto | ECDSA P-384 | ML-DSA-65 | Consecuencia |
|---------|-------------|-----------|--------------|
| Clave pública | 97 bytes | 1952 bytes | Certificados mucho más grandes |
| Firma | ≈ 100 bytes | 3309 bytes | Cada certificado de la cadena suma ≈ 5-6 KB |
| Cadena de 3 niveles | ≈ 3 KB | ≈ 15-17 KB | Puede superar la ventana inicial de TCP y añadir un viaje de ida y vuelta |
| Cómputo | Rápido | Rápido (firma y verificación) | Impacto bajo en CPU |
| Seguridad | Vulnerable a Shor | Resistente a ataques cuánticos conocidos | Objetivo de migración |

Medidas para reducir el impacto: ECH y reanudación de sesión, OCSP Stapling con respuestas pequeñas, menos niveles de intermedias (2-3) y, a medio plazo, Merkle Tree Certificates.

### Certificados post-cuánticos con OpenSSL 3.5

OpenSSL 3.5 o superior incluye ML-KEM, ML-DSA y SLH-DSA en el proveedor por defecto. Usar versiones parcheadas (01-12-2026: 4.1.1, 4.0.4 o 3.5.10 LTS), o el paquete actualizado de la distribución. Las ramas 3.0.x no incluyen estos algoritmos.

```bash
# Comprobar el soporte
openssl version                                   # OpenSSL 3.5.0 o superior
openssl list -signature-algorithms | grep -Ei "ml-dsa|slh-dsa"
openssl list -kem-algorithms | grep -i "ml-kem"
```

#### Paso 1: CA raíz con ML-DSA

```bash
openssl genpkey -algorithm ML-DSA-65 -out ca-pqc.key

openssl req -x509 -new -key ca-pqc.key -days 3650 -out ca-pqc.crt \
  -subj "/C=ES/ST=Madrid/L=Madrid/O=Hacking y Seguridad/CN=CA Raiz PQC" \
  -addext "basicConstraints=critical,CA:TRUE" \
  -addext "keyUsage=critical,keyCertSign,cRLSign"
```

ML-DSA firma el mensaje completo: **no se indica `-sha256`** ni otro resumen. Para seguridad alta o militar (CNSA 2.0) usar `ML-DSA-87`.

#### Paso 2: CA intermedia

```bash
openssl genpkey -algorithm ML-DSA-65 -out intermediate-pqc.key
openssl req -new -key intermediate-pqc.key -out intermediate-pqc.csr \
  -subj "/C=ES/ST=Madrid/L=Madrid/O=Hacking y Seguridad/CN=CA Intermedia PQC"

cat > intermediate-pqc.ext << EOF
basicConstraints=critical,CA:TRUE,pathlen:0
keyUsage=critical,keyCertSign,cRLSign
EOF

openssl x509 -req -in intermediate-pqc.csr \
  -CA ca-pqc.crt -CAkey ca-pqc.key -CAcreateserial \
  -out intermediate-pqc.crt -days 1825 -extfile intermediate-pqc.ext
```

#### Paso 3: Certificado de servidor

```bash
openssl genpkey -algorithm ML-DSA-65 -out server-pqc.key
openssl req -new -key server-pqc.key -out server-pqc.csr \
  -subj "/C=ES/ST=Madrid/L=Madrid/O=Hacking y Seguridad/CN=ejemplo.com"

cat > server-pqc.ext << EOF
subjectAltName=DNS:ejemplo.com,DNS:www.ejemplo.com
keyUsage=critical,digitalSignature
extendedKeyUsage=serverAuth
EOF

openssl x509 -req -in server-pqc.csr \
  -CA intermediate-pqc.crt -CAkey intermediate-pqc.key -CAcreateserial \
  -out server-pqc.crt -days 200 -extfile server-pqc.ext
```

Con ML-DSA el certificado usa solo `digitalSignature`: **no** incluir `keyEncipherment` (una clave de firma no cifra).

#### Paso 4: Verificar

```bash
openssl verify -CAfile ca-pqc.crt -untrusted intermediate-pqc.crt server-pqc.crt
openssl x509 -in server-pqc.crt -noout -text | grep -E "Signature Algorithm|Public Key Algorithm"
```

**Salida esperada**: `server-pqc.crt: OK` y `ML-DSA-65` como algoritmo de firma y de clave pública.

> El soporte de ML-DSA en el handshake TLS y en los navegadores depende de la versión de la biblioteca y del cliente. Probar siempre en laboratorio antes de publicar un servicio, y mantener un certificado clásico (ECDSA P-384) como alternativa.

#### Claves SLH-DSA y ML-KEM

```bash
# SLH-DSA: CA raíz de larga vida o firma de firmware (firmas grandes, clave pública pequeña)
openssl genpkey -algorithm SLH-DSA-SHA2-128s -out slh-ca.key

# ML-KEM: intercambio de claves
openssl genpkey -algorithm ML-KEM-768 -out mlkem.key
```

### Estrategia de migración

| Fase | Plazo | Acciones |
|------|-------|----------|
| **1. Inventario y limpieza** | Ya | Inventariar certificados, claves y CA; eliminar CA con ECDSA P-256; usar ECDSA P-384 o RSA ≥ 3072; acortar validez y automatizar con ACME |
| **2. Híbrido en el intercambio de claves** | Ya | TLS 1.3 con X25519MLKEM768 o SecP384r1MLKEM1024; SSH con `mlkem768x25519-sha256`; IPsec con ML-KEM (RFC 9370) |
| **3. Pruebas de PKI post-cuántica** | 2026-2027 | PKI privada con ML-DSA-65 en laboratorio; claves de host `ssh-mldsa44-ed25519` (OpenSSH ≥ 10.5); HSM con soporte ML-DSA |
| **4. Certificados PQC en producción** | 2027-2030 | Doble certificado (ECDSA P-384 + ML-DSA) o certificados compuestos (borrador IETF) según soporte de navegadores y CA |
| **5. Retirada de RSA/ECDSA** | Antes de 2030-2035 | NIST IR 8547: obsoletos después de 2030 y no permitidos después de 2035; LMS/XMSS en firmware |

```bash
# Fase 1: certificado servidor ECDSA P-384 (en lugar de RSA 2048 o ECDSA P-256)
openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-384 -out server-ec.key
openssl req -new -key server-ec.key -out server-ec.csr \
  -subj "/C=ES/O=Org/CN=ejemplo.com"

# Fase 2: comprobar el intercambio de claves híbrido (OpenSSL ≥ 3.5)
openssl s_client -connect ejemplo.com:443 -tls1_3 -groups X25519MLKEM768 -brief </dev/null

# Fase 3: clave de host SSH híbrida (OpenSSH ≥ 10.5)
ssh-keygen -t mldsa44-ed25519 -N "" -f /etc/ssh/ssh_host_mldsa44_ed25519_key
```

### Archivo postcuanticos.txt

Texto divulgativo de 2024 sobre la amenaza cuántica y los primeros estándares NIST. La información actualizada (algoritmos, tamaños, calendario y comandos) está en esta sección.

---

### Certificados SSH (OpenSSH)

Los certificados de OpenSSH **no son X.509**. Tienen un formato propio, más sencillo (sin cadenas de intermedias, sin OCSP ni CRL), y se firman con `ssh-keygen -s`. Una CA SSH firma la clave pública de un usuario o de un servidor y los demás confían solo en la clave pública de esa CA.

| Aspecto | Certificado X.509 (TLS) | Certificado SSH (OpenSSH) |
|---------|-------------------------|---------------------------|
| Formato | ASN.1 / DER / PEM | Propio de OpenSSH |
| Herramienta | `openssl` | `ssh-keygen` |
| Cadena de confianza | Raíz → intermedia → leaf | Una sola CA, sin intermedias |
| Revocación | CRL / OCSP | Lista `RevokedKeys` (`ssh-keygen -k`) |
| Identidad | Subject / SAN | `-I` (identificador) y `-n` (principals) |

#### Cambio de clave por defecto en ssh-keygen (en desarrollo)

A diciembre de 2026, el árbol de desarrollo de OpenSSH hace que `ssh-keygen` sin parámetros genere **ECDSA NIST P-384** en lugar de Ed25519. **Aún no está en ninguna versión publicada** (la última es 10.6p2). Cuando llegue:

- Las CA y claves creadas sin `-t` serán ECDSA P-384 y sus certificados `ecdsa-sha2-nistp384-cert-v01@openssh.com`.
- Las CA y claves existentes (Ed25519 o RSA) siguen funcionando.
- Revisar `CASignatureAlgorithms`, listas de algoritmos permitidos y automatizaciones que esperen Ed25519.

**Recomendación:** indicar siempre el tipo de clave (`-t ed25519` o `-t ecdsa -b 384`).

#### Híbrido post-cuántico `ssh-mldsa87-p384` (en desarrollo)

Combina ML-DSA-87 con ECDSA P-384 (certificado `ssh-mldsa87-p384-cert`). Se incorporó al código de desarrollo en diciembre de 2026, **no está activado por defecto ni en ninguna versión publicada**: no usar en producción. Comprobar lo disponible con `ssh -V` y `ssh -Q key-cert`. La opción publicada para firma híbrida es `ssh-mldsa44-ed25519` (OpenSSH ≥ 10.5).

#### Paso 1: Crear la CA SSH

```bash
# Tipo explícito: no depender del valor por defecto de ssh-keygen
ssh-keygen -t ed25519 -f ssh_ca -C "CA SSH Hacking y Seguridad"
# Alternativa ECDSA P-384
# ssh-keygen -t ecdsa -b 384 -f ssh_ca -C "CA SSH Hacking y Seguridad"
```

Genera `ssh_ca` (clave privada de la CA, guardar offline o en HSM) y `ssh_ca.pub` (clave pública que distribuyen los servidores).

#### Paso 2: Certificado de usuario

```bash
ssh-keygen -t ed25519 -f usuario_key -C "usuario@ejemplo.com"

ssh-keygen -s ssh_ca \
  -I "usuario@ejemplo.com" \
  -n usuario,admin \
  -V +1d \
  usuario_key.pub
```

- `-I`: identificador que queda en los registros de sshd.
- `-n`: principals (usuarios con los que puede entrar).
- `-V +1d`: validez de un día; para certificados de usuario conviene que sean cortos.
- Genera `usuario_key-cert.pub`.

#### Paso 3: Certificado de servidor (host)

```bash
ssh-keygen -s ssh_ca \
  -I "servidor.ejemplo.com" \
  -h \
  -n servidor.ejemplo.com \
  -V +52w \
  /etc/ssh/ssh_host_ed25519_key.pub
```

#### Paso 4: Configurar servidor y cliente

Servidor (`/etc/ssh/sshd_config`):

```
# Aceptar certificados de usuario firmados por la CA
TrustedUserCAKeys /etc/ssh/ssh_ca.pub
# Presentar el certificado del servidor
HostCertificate /etc/ssh/ssh_host_ed25519_key-cert.pub
# Lista de claves revocadas
RevokedKeys /etc/ssh/revoked_keys
```

Cliente (`~/.ssh/known_hosts`), para confiar en los servidores firmados por la CA:

```
@cert-authority *.ejemplo.com ssh-ed25519 AAAA...(contenido de ssh_ca.pub)
```

#### Paso 5: Inspeccionar y revocar

```bash
# Ver los datos de un certificado (tipo, principals, validez)
ssh-keygen -L -f usuario_key-cert.pub

# Revocar una clave o certificado
ssh-keygen -k -f /etc/ssh/revoked_keys usuario_key.pub
```

#### Buenas prácticas

| Aspecto | Recomendación |
|---------|---------------|
| Tipo de clave | Indicar `-t` siempre; no depender del valor por defecto |
| CA | Clave privada fuera de línea o en HSM; una CA distinta para usuarios y para servidores |
| Validez | Usuarios: horas o días. Servidores: hasta 1 año |
| Principals | Listar usuarios concretos; evitar certificados sin `-n` |
| Revocación | `RevokedKeys` actualizada y distribuida; preferir validez corta |
| Inventario | Registrar el tipo de clave de CA, usuarios y hosts para planificar la migración PQC |

---

### Casos de Uso

###  Caso 1: Sitio Web HTTPS (Let's Encrypt)

**Objetivo**: Proteger sitio web con certificado DV

```bash
# Instalar Certbot
sudo apt-get install certbot python3-certbot-nginx

# Generar certificado (automático) con clave ECDSA P-384
sudo certbot certonly --nginx -d ejemplo.com -d www.ejemplo.com \
  --key-type ecdsa --elliptic-curve secp384r1

# Renovación: programar a diario (certbot renueva cuando toca; no fijar ciclos de 60-90 días)
sudo certbot renew --quiet

# Verificar certificado
openssl x509 -in /etc/letsencrypt/live/ejemplo.com/cert.pem -text -noout
```

**Archivos generados**:
- `cert.pem` - Certificado
- `privkey.pem` - Clave privada
- `chain.pem` - Cadena intermedia
- `fullchain.pem` - Certificado + cadena

**Configuración Nginx**:
```nginx
server {
    listen 443 ssl;
    server_name ejemplo.com;
    
    ssl_certificate /etc/letsencrypt/live/ejemplo.com/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/ejemplo.com/privkey.pem;

    ssl_protocols TLSv1.3 TLSv1.2;
    # Intercambio de claves híbrido post-cuántico (OpenSSL >= 3.5)
    ssl_ecdh_curve X25519MLKEM768:SecP384r1MLKEM1024:secp384r1;
    ssl_prefer_server_ciphers off;
}
```

**Verificar el intercambio híbrido**:
```bash
openssl s_client -connect ejemplo.com:443 -tls1_3 -groups X25519MLKEM768 -brief </dev/null
```
Un fallo no prueba la ausencia de PQC: comprobar SNI, versión de OpenSSL y conectividad.

###  Caso 2: VPN con Certificados Personalizados

**Objetivo**: PKI privada para VPN empresarial

```bash
# 1. Generar CA raíz (instala MyRootCA en /etc/ssl; usar como root)
bash generacert.sh

# 2. Generar certificado servidor VPN
openssl req -new -nodes \
  -keyout vpn-server.key \
  -out vpn-server.csr \
  -subj "/C=ES/O=Empresa/CN=vpn.empresa.local"

# 3. Firmar con CA
openssl x509 -req -in vpn-server.csr \
  -CA /etc/ssl/certs/MyRootCA.pem \
  -CAkey /etc/ssl/private/MyRootCA.key \
  -CAcreateserial \
  -out vpn-server.crt \
  -days 365 -sha256 \
  -extfile <(printf 'subjectAltName=DNS:vpn.empresa.local\nextendedKeyUsage=serverAuth')

# 4. Configurar OpenVPN
cp /etc/ssl/certs/MyRootCA.pem /etc/openvpn/ca.crt
cp vpn-server.crt /etc/openvpn/server.crt
cp vpn-server.key /etc/openvpn/server.key
```

###  Caso 3: TLS Mutuo (Cliente + Servidor)

**Objetivo**: Autenticación bidireccional segura

```bash
# 1. Crear certificado cliente
openssl req -new -nodes \
  -keyout client.key \
  -out client.csr \
  -subj "/C=ES/O=Empresa/CN=usuario@empresa.local"

# 2. Firmar certificado cliente
openssl x509 -req -in client.csr \
  -CA /etc/ssl/certs/MyRootCA.pem \
  -CAkey /etc/ssl/private/MyRootCA.key \
  -CAcreateserial \
  -out client.crt \
  -days 365 -sha256 \
  -extfile <(printf 'extendedKeyUsage=clientAuth')

# 3. Crear PKCS#12 para importar en navegador/app
openssl pkcs12 -export \
  -out client.p12 \
  -inkey client.key \
  -in client.crt \
  -certfile /etc/ssl/certs/MyRootCA.pem

# 4. Configurar servidor (Apache ejemplo)
SSLCertificateFile server.crt
SSLCertificateKeyFile server.key
SSLCACertificateFile /etc/ssl/certs/MyRootCA.pem
SSLVerifyClient require
SSLVerifyDepth 2
```

###  Caso 4: Firma de Correo Electrónico (S/MIME)

```bash
# Crear certificado S/MIME
openssl req -new -x509 \
  -keyout email.key \
  -out email.crt \
  -days 365 \
  -subj "/C=ES/CN=usuario@empresa.com"

# Convertir a PKCS#12 para Outlook/Thunderbird
openssl pkcs12 -export \
  -out email.p12 \
  -inkey email.key \
  -in email.crt

# Firmar correo
openssl smime -sign -in mensaje.txt \
  -signer email.crt \
  -inkey email.key \
  -out mensaje.smime

# Verificar firma
openssl smime -verify -in mensaje.smime \
  -CAfile email.crt   # autofirmado: se confía en el propio certificado
```

###  Caso 5: Certificado Auto-Firmado Local (Desarrollo)

Variante post-cuántica (OpenSSL ≥ 3.5): `openssl req -x509 -newkey ML-DSA-65 -keyout dev.key -out dev.crt -days 365 -nodes -subj "/CN=localhost"`.


```bash
# Generar en UN comando
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-384 \
  -keyout dev.key \
  -out dev.crt \
  -days 365 \
  -nodes \
  -subj "/CN=localhost"

# Crear certificado + clave en un archivo
cat dev.crt dev.key > dev.pem

# Usar en servidor Node.js
const https = require('https');
const fs = require('fs');

const options = {
  key: fs.readFileSync('dev.key'),
  cert: fs.readFileSync('dev.crt')
};

https.createServer(options, (req, res) => {
  res.end('Servidor HTTPS seguro');
}).listen(443);
```

---

### Solucion:

###  Problemas comunes

| Problema | Causa | Solución |
|----------|-------|----------|
| **"certificate verify failed"** | Cadena incompleta | Verificar orden: leaf → intermediate → root |
| **"unable to load certificate"** | Formato incorrecto | Convertir con `openssl x509` |
| **"key values mismatch"** | Clave privada no coincide | Comparar hashes MD5 |
| **"certificate has expired"** | Certificado vencido | Renovar antes de expiración |
| **"common name mismatch"** | CN no coincide con dominio | Regenerar con CN correcto o añadir SAN |
| **"CA is not a CA"** | basicConstraints incorrecto | Regenerar con CA:TRUE |
| **"self signed certificate"** | Navegador no confía | Importar CA raíz en navegador |
| **"ERR_SSL_VERSION_OR_CIPHER_MISMATCH"** | TLS incompatible | Actualizar servidor/cliente |
| **"unknown algorithm ML-DSA-65"** | OpenSSL < 3.5 | Actualizar a OpenSSL ≥ 3.5 (`openssl version`) |
| **Handshake lento o ClientHello rechazado con grupos híbridos** | Middlebox o cliente sin soporte de X25519MLKEM768 | Mantener `secp384r1` como alternativa en `ssl_ecdh_curve` |
| **Cadena de certificados muy grande** | Certificados ML-DSA (≈ 5-6 KB cada uno) | Reducir niveles de la cadena y usar OCSP Stapling |
| **Chrome rechaza la cadena (a partir de 15-03-2027)** | CA con ECDSA P-256 | Emitir con una CA P-384 o ML-DSA |

### 🔧 Diagnóstico

#### Verificar certificado completo

```bash
# Ver TODO (sujeto, validez, algoritmo, extensiones)
openssl x509 -in cert.pem -text -noout

# Ver solo lo importante
openssl x509 -in cert.pem -noout -subject -issuer -dates
```

#### Probar con servidor

```bash
# Ver qué certificado envía el servidor
openssl s_client -connect ejemplo.com:443 -showcerts

# Guardar certificado desde servidor
openssl s_client -connect ejemplo.com:443 \
  -showcerts </dev/null | \
  openssl x509 -out server-cert.pem

# Verificar ese certificado
openssl verify -CAfile ca.pem server-cert.pem
```

#### Depurar CSR

```bash
# Verificar que CSR tiene todo correcto
openssl req -in cert.csr -text -noout

# Verificar que extensiones están presentes
openssl req -in cert.csr -text -noout | grep -A10 "Requested Extensions"
```

---

## Referencias

### Estándares Oficiales

-  [RFC 5280](https://tools.ietf.org/html/rfc5280) - X.509 PKI Certificate and CRL Profile
-  [RFC 6234](https://tools.ietf.org/html/rfc6234) - US Secure Hash Algorithms
-  [RFC 6797](https://www.rfc-editor.org/rfc/rfc6797) - HSTS
-  [RFC 6960](https://tools.ietf.org/html/rfc6960) - OCSP Protocol
-  [X.690](https://www.itu.int/rec/T-REC-X.690/en) - DER Encoding
-  [RFC 10024](https://www.rfc-editor.org/rfc/rfc10024) - Intercambios de claves híbridos PQ/T para TLS 1.3
-  [RFC 9370](https://www.rfc-editor.org/rfc/rfc9370) - Múltiples intercambios de claves en IKEv2

### Post-Cuántico (NIST)

-  [NIST PQC Project](https://csrc.nist.gov/projects/post-quantum-cryptography)
-  [FIPS 203 (ML-KEM)](https://csrc.nist.gov/pubs/fips/203/final), [FIPS 204 (ML-DSA)](https://csrc.nist.gov/pubs/fips/204/final), [FIPS 205 (SLH-DSA)](https://csrc.nist.gov/pubs/fips/205/final)
-  [NIST IR 8547](https://csrc.nist.gov/pubs/ir/8547/final) - Transición a criptografía post-cuántica
-  [OpenSSH - Notas de versión](https://www.openssh.org/releasenotes.html) - ML-KEM (9.9) y `ssh-mldsa44-ed25519` (10.5)
-  [Let's Encrypt - Cambios previstos](https://letsencrypt.org/upcoming-features) - Vigencias, OCSP y `clientAuth`
-  [Anthropic - Discovering cryptographic weaknesses](https://www.anthropic.com/news/discovering-cryptographic-weaknesses)
-  Repositorio relacionado: [hackingyseguridad/cifrados](https://github.com/hackingyseguridad/cifrados/)

###  Guías de Seguridad

-  [Mozilla SSL Configuration Generator](https://ssl-config.mozilla.org/)
-  [OWASP - Cryptographic Failures](https://owasp.org/Top10/A02_2021-Cryptographic_Failures/)
-  [NIST SP 800-175B](https://nvlpubs.nist.gov/nistpubs/SpecialPublications/NIST.SP.800-175B.pdf)
-  [NCSC Guidelines](https://www.ncsc.gov.uk/collection/mobile-device-guidance/using-built-in-platform-features/tls-ssl-and-https)

###  Herramientas

-  [OpenSSL](https://www.openssl.org/) - Estándar de facto
-  [Certbot](https://certbot.eff.org/) - Automatización Let's Encrypt
-  [XCA](http://xca.sourceforge.net/) - GUI para gestión PKI
-  [cfssl](https://github.com/cloudflare/cfssl) - PKI toolkit Cloudflare
-  [STEP CA](https://smallstep.com/certificates/) - PKI moderna

### Lectura Recomendada

-  "Cryptography Engineering" - Ferguson, Schneier, Kohno
-  "Public Key Cryptography - Practice & Protocols" - Buchmann
-  [OpenSSL Cookbook](https://www.feistyduck.com/books/openssl-cookbook/) - Ivan Ristic

---

### Estructura del Repositorio

```
certificado/
├── README.md                 # Resumen y recomendaciones
├── LEEME.md                  # Este fichero (guía detallada)
├── LICENSE                   # GPL-3.0
├── ca.jpg                    # Diagrama de CA
├── pqc.png                   # Infografía de certificados post-cuánticos
├── verifica_certificado.sh   # ¿Certificado auténtico o simulado? (host y puerto)
├── verifica_ca.sh            # Auditoría de la PKI de un dominio
├── crt.sh                    # Subdominios desde Certificate Transparency
├── checkcerts.sh             # Verificación masiva (fqdn.txt)
├── tlsx.sh                   # Análisis masivo con tlsx (fqdn.txt)
├── curlssl.sh                # Detalle de conexión HTTPS con curl
├── generacert.sh             # CA propia + certificado de servidor
├── gencerts.sh               # CA, servidor y cliente (Java)
├── gentlscert.sh             # Certificado autofirmado rápido
├── instalar.sh               # Instalar tlsx
├── apache.txt                # Configuración de ejemplo de Apache
├── recomendaciones.txt       # Guía de recomendaciones
└── postcuanticos.txt         # Introducción post-cuántica (2024)
```

> `apache.txt` es un ejemplo antiguo: usa la clave de la CA como clave del servidor y `SSLCertificateChainFile` (obsoleto desde Apache 2.4.8). En su lugar usar el certificado y la clave del dominio que genera `generacert.sh`.

---

### Quick start

### Generar CA raíz 

```bash
openssl genrsa -out ca.key 3072
openssl req -x509 -new -nodes -key ca.key -sha256 -days 3650 -out ca.crt
```

### Generar CA raíz post-cuántica (OpenSSL ≥ 3.5)

```bash
openssl genpkey -algorithm ML-DSA-65 -out ca-pqc.key
openssl req -x509 -new -key ca-pqc.key -days 3650 -out ca-pqc.crt -subj "/CN=CA Raiz PQC"
```

### Crear certificado servidor

```bash
openssl req -new -newkey rsa:3072 -keyout server.key -out server.csr -nodes \
  -subj "/CN=ejemplo.com" -addext "subjectAltName=DNS:ejemplo.com"
openssl x509 -req -in server.csr -CA ca.crt -CAkey ca.key -CAcreateserial -out server.crt -days 200 -sha256 \
  -extfile <(printf 'subjectAltName=DNS:ejemplo.com\nextendedKeyUsage=serverAuth')
```

### Verificar cadena

```bash
openssl verify -CAfile ca.crt server.crt
```

###  Ver detalles

```bash
openssl x509 -in server.crt -text -noout
```

---

#
http://www.hackingyseguridad.com/
#

---
