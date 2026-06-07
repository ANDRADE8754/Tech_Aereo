# Sistema de Reservas de Tickets Aéreos
### Documentación Técnica del Proyecto

---

## Tabla de Contenidos

1. [Descripción General](#1-descripción-general)
2. [Objetivos](#2-objetivos)
3. [Arquitectura del Sistema](#3-arquitectura-del-sistema)
4. [Módulos Funcionales](#4-módulos-funcionales)
   - 4.1 [Registro de Usuario](#41-registro-de-usuario)
   - 4.2 [Inicio de Sesión](#42-inicio-de-sesión)
   - 4.3 [Búsqueda y Reserva de Vuelos](#43-búsqueda-y-reserva-de-vuelos)
   - 4.4 [Gestión de Reservas](#44-gestión-de-reservas)
5. [Arquitectura SOA con WCF](#5-arquitectura-soa-con-wcf)
6. [Modelo de Datos](#6-modelo-de-datos)
7. [Seguridad](#7-seguridad)
8. [Alta Disponibilidad y Balanceo de Carga](#8-alta-disponibilidad-y-balanceo-de-carga)
9. [Flujo de Datos](#9-flujo-de-datos)
10. [Requisitos del Sistema](#10-requisitos-del-sistema)

---

## 1. Descripción General

**AeroTech Reservas** es una aplicación de reservas de tickets aéreos que permite a los usuarios planificar y gestionar vuelos de manera eficiente y segura. El sistema está diseñado bajo una **arquitectura orientada a servicios (SOA)** implementada con **WCF (Windows Communication Foundation)**, garantizando la separación de responsabilidades entre capas y facilitando la escalabilidad horizontal del sistema.

La plataforma atiende dos tipos de actores principales:

| Actor | Descripción |
|---|---|
| **Usuario final** | Registra su cuenta, busca vuelos, realiza reservas y gestiona su historial |
| **Administrador** | Crea y gestiona vuelos disponibles en el sistema |

---

## 2. Objetivos

### Objetivo General
Desarrollar una aplicación web de reservas de tickets aéreos que permita a los usuarios planificar y reservar vuelos, utilizando una arquitectura distribuida basada en SOA con WCF, contemplando alta disponibilidad y balanceo de carga.

### Objetivos Específicos

- Implementar un sistema seguro de registro e inicio de sesión con cifrado de contraseñas mediante SHA-256.
- Desarrollar un motor de búsqueda de vuelos que permita filtrar por origen, destino, fecha, aerolínea y disponibilidad de asientos.
- Diseñar un proceso de reserva que maneje la concurrencia entre múltiples usuarios simultáneos.
- Proveer a los usuarios una vista completa de su historial de reservas con capacidad de cancelación.
- Separar cada proceso de negocio en servicios WCF independientes siguiendo los principios SOA.
- Garantizar la disponibilidad del sistema mediante balanceo de carga y redundancia de servicios.

---

## 3. Arquitectura del Sistema

El sistema sigue una arquitectura de **tres capas** distribuidas a través de servicios independientes:

```
┌─────────────────────────────────────────────┐
│             CAPA DE PRESENTACIÓN            │
│         Aplicación Web / Móvil (Frontend)   │
│  - Interfaz de usuario                      │
│  - Consumo de servicios WCF                 │
└──────────────────┬──────────────────────────┘
                   │  HTTP / REST / SOAP
┌──────────────────▼──────────────────────────┐
│         CAPA DE LÓGICA DE NEGOCIO           │
│              Servicios WCF (SOA)            │
│  ┌────────────┐  ┌────────────┐             │
│  │  Servicio  │  │  Servicio  │             │
│  │  Usuario   │  │   Auth     │             │
│  └────────────┘  └────────────┘             │
│  ┌────────────┐  ┌────────────┐             │
│  │  Servicio  │  │  Servicio  │             │
│  │   Vuelos   │  │  Reservas  │             │
│  └────────────┘  └────────────┘             │
└──────────────────┬──────────────────────────┘
                   │  SQL / ORM
┌──────────────────▼──────────────────────────┐
│            CAPA DE ACCESO A DATOS           │
│           Base de Datos Relacional          │
│  - Tablas: usuarios, vuelos, reservas,      │
│    asientos, tokens                         │
│  - Procedimientos almacenados seguros       │
└─────────────────────────────────────────────┘
```

### Principios SOA Aplicados

| Principio | Implementación |
|---|---|
| **Contrato estandarizado** | Cada servicio WCF expone un contrato definido por interfaces (`[ServiceContract]`) |
| **Bajo acoplamiento** | Los servicios se comunican por mensajes; no comparten estado interno |
| **Abstracción** | Los consumidores solo conocen el contrato, no la implementación |
| **Reusabilidad** | El servicio de autenticación es consumido por todos los demás servicios |
| **Autonomía** | Cada servicio puede desplegarse y escalarse de forma independiente |
| **Sin estado** | Las sesiones se gestionan mediante tokens; los servicios son stateless |
| **Descubrimiento** | Los servicios se registran y se descubren vía endpoints configurables |

---

## 4. Módulos Funcionales

### 4.1 Registro de Usuario

#### Descripción
Permite a nuevos usuarios crear una cuenta en el sistema proporcionando sus datos personales. La contraseña se almacena cifrada y los datos se validan antes de persistirse.

#### Flujo del Proceso

```
Usuario ingresa datos
        │
        ▼
Validación de campos (frontend)
        │
        ▼
Llamada a ServicioUsuario.Registrar()
        │
        ▼
Verificar que usuario/correo no existan (DB)
        │
   ┌────┴────┐
  Ya         Libre
existe        │
   │          ▼
   │    Cifrar contraseña (SHA-256)
   │          │
   │          ▼
   │    Insertar registro en BD
   │          │
   │          ▼
   └──► Retornar resultado al cliente
```

#### Datos Requeridos

| Campo | Tipo | Validación |
|---|---|---|
| `usuario` | Texto | Único, sin espacios, 4–20 caracteres |
| `nombre_completo` | Texto | Obligatorio, solo letras y espacios |
| `correo` | Email | Formato válido, único en el sistema |
| `cedula` | Texto | Obligatorio, formato numérico |
| `contraseña` | Texto | Mínimo 6 caracteres |

#### Seguridad de Contraseña

La contraseña nunca se almacena en texto plano. El proceso de cifrado es el siguiente:

```
Contraseña en texto plano
          │
          ▼
  Algoritmo SHA-256
          │
          ▼
Hash hexadecimal (64 caracteres)
          │
          ▼
  Almacenado en BD como password_hash
```

#### Contrato WCF

```csharp
[ServiceContract]
public interface IServicioUsuario
{
    [OperationContract]
    ResultadoRegistro Registrar(DatosRegistro datos);
}

[DataContract]
public class DatosRegistro
{
    [DataMember] public string Usuario { get; set; }
    [DataMember] public string NombreCompleto { get; set; }
    [DataMember] public string Correo { get; set; }
    [DataMember] public string Cedula { get; set; }
    [DataMember] public string Contraseña { get; set; }
}
```

---

### 4.2 Inicio de Sesión

#### Descripción
Verifica las credenciales del usuario contra la base de datos y genera un token de sesión para autenticar las solicitudes posteriores.

#### Flujo del Proceso

```
Usuario ingresa usuario + contraseña
              │
              ▼
  Llamada a ServicioAuth.Login()
              │
              ▼
  Cifrar contraseña ingresada (SHA-256)
              │
              ▼
  Buscar usuario en BD y comparar hash
              │
       ┌──────┴──────┐
    No coincide    Coincide
       │               │
       ▼               ▼
  Error 401      Generar token único
                       │
                       ▼
               Guardar token en BD
               con fecha de expiración
                       │
                       ▼
               Retornar token al cliente
                       │
                       ▼
               Cliente almacena token
               y lo envía en cada
               solicitud (Bearer)
```

#### Control de Sesión

| Aspecto | Detalle |
|---|---|
| **Tipo de token** | Token aleatorio de 64 caracteres hexadecimales |
| **Duración** | 2 horas desde la generación |
| **Almacenamiento** | Tabla `tokens` en la base de datos |
| **Invalidación** | Al cerrar sesión o al expirar |
| **Transporte** | Cabecera HTTP `Authorization: Bearer {token}` |

#### Contrato WCF

```csharp
[ServiceContract]
public interface IServicioAuth
{
    [OperationContract]
    RespuestaLogin Login(string usuario, string contraseña);

    [OperationContract]
    bool ValidarToken(string token);

    [OperationContract]
    void CerrarSesion(string token);
}
```

---

### 4.3 Búsqueda y Reserva de Vuelos

#### Descripción
Permite al usuario buscar vuelos disponibles aplicando filtros por origen, destino, fecha y aerolínea. Una vez seleccionado el vuelo, puede elegir asientos específicos y completar la reserva.

#### Sub-módulo: Búsqueda de Vuelos

**Filtros disponibles:**

| Filtro | Tipo | Comportamiento |
|---|---|---|
| Origen | Autocompletar | Coincidencia parcial, sin consultas al servidor por letra |
| Destino | Autocompletar | Coincidencia parcial, sin consultas al servidor por letra |
| Aerolínea | Autocompletar | Coincidencia parcial, sin consultas al servidor por letra |
| Fecha | Date Picker | Filtro exacto por fecha seleccionada |

> **Nota:** Los filtros de texto (origen, destino, aerolínea) se aplican del lado del cliente sobre la lista cargada inicialmente, garantizando respuesta inmediata sin latencia de red.

**Resultados mostrados por vuelo:**

- Ruta (origen → destino)
- Aerolínea
- Hora de salida y llegada
- Duración del vuelo
- Precio por asiento
- Cantidad de asientos disponibles (con indicador visual de disponibilidad)

#### Sub-módulo: Selección de Asientos

El sistema presenta un **mapa visual del avión** con distribución 2+2 (columnas A-B | pasillo | C-D):

```
    A      B         C      D
  [Ventana][Pasillo] [Pasillo][Ventana]

Fila 1: [1A] [1B]  |  [1C] [1D]
Fila 2: [2A] [2B]  |  [2C] [2D]
Fila 3: [3A] [3B]  |  [3C] [3D]
  ...
```

**Estados de asiento:**

| Color | Estado |
|---|---|
| Azul (disponible) | El asiento puede seleccionarse |
| Verde (seleccionado) | El usuario lo ha marcado para reservar |
| Rojo (reservado) | Ocupado por otra reserva |

#### Sub-módulo: Proceso de Reserva

El proceso de reserva utiliza **transacciones con bloqueo a nivel de fila** para prevenir condiciones de carrera cuando múltiples usuarios intentan reservar los mismos asientos simultáneamente:

```
Usuario confirma selección de asientos
              │
              ▼
  ServicioReservas.CrearReserva()
              │
              ▼
  BEGIN TRANSACTION
              │
              ▼
  SELECT ... FOR UPDATE (bloqueo de vuelo y asientos)
              │
              ▼
  Validar disponibilidad de asientos
              │
       ┌──────┴──────┐
  No disponibles    Disponibles
       │                  │
       ▼                  ▼
  Notificar         Marcar asientos como RESERVADO
  concurrencia           │
                         ▼
                  Crear registro en tabla reservas
                         │
                         ▼
                  Descontar asientos disponibles
                  (con versioning optimista)
                         │
                         ▼
                  COMMIT TRANSACTION
                         │
                         ▼
                  Generar código de reserva único
                  (RES-{timestamp}-{usuario_id})
```

#### Contrato WCF

```csharp
[ServiceContract]
public interface IServicioVuelos
{
    [OperationContract]
    List<Vuelo> BuscarVuelos(FiltroVuelo filtro);

    [OperationContract]
    List<Asiento> ListarAsientos(int vueloId);
}

[ServiceContract]
public interface IServicioReservas
{
    [OperationContract]
    ResultadoReserva CrearReserva(int vueloId, List<string> asientos);
}
```

---

### 4.4 Gestión de Reservas

#### Descripción
Permite al usuario consultar el historial completo de sus reservas, ver los detalles de cada una y cancelar aquellas que estén activas.

#### Información mostrada por reserva

| Campo | Descripción |
|---|---|
| `codigo_reserva` | Identificador único (ej. `RES-20260610120000-5`) |
| `estado` | `ACTIVA` o `CANCELADA` |
| `origen → destino` | Ruta del vuelo reservado |
| `fecha_vuelo` | Fecha y hora de salida |
| `asientos` | Lista de asientos reservados (ej. `1A, 1B`) |
| `total` | Monto total pagado |

#### Flujo de Cancelación

```
Usuario presiona "Cancelar reserva"
              │
              ▼
  Diálogo de confirmación
              │
       ┌──────┴──────┐
     No              Sí
      │               │
      ▼               ▼
   Cerrar       ServicioReservas.Cancelar(id)
   diálogo            │
                      ▼
               UPDATE reservas SET estado = 'CANCELADA'
                      │
                      ▼
               UPDATE vuelos SET asientos_disponibles += n
                      │
                      ▼
               UPDATE asientos SET estado = 'DISPONIBLE'
                      │
                      ▼
               Refrescar lista de reservas
```

#### Contrato WCF

```csharp
[ServiceContract]
public interface IServicioReservas
{
    [OperationContract]
    List<Reserva> ObtenerMisReservas(string token);

    [OperationContract]
    bool CancelarReserva(int reservaId, string token);
}
```

---

## 5. Arquitectura SOA con WCF

### Servicios Implementados

| Servicio | Responsabilidad | Endpoint |
|---|---|---|
| `ServicioUsuario` | Registro y gestión del perfil de usuario | `/usuarios` |
| `ServicioAuth` | Autenticación y gestión de tokens | `/auth` |
| `ServicioVuelos` | Búsqueda de vuelos y consulta de asientos | `/vuelos` |
| `ServicioReservas` | Creación, consulta y cancelación de reservas | `/reservas` |
| `ServicioAdmin` | Creación y administración de vuelos | `/admin/vuelos` |

### Separación de Capas

```
┌──────────────────────────────────────────────────────┐
│                  CAPA DE PRESENTACIÓN                │
│                                                      │
│  • Interfaz de usuario (Flutter / Web)               │
│  • Lógica de presentación (validaciones de UI)       │
│  • Consumo de servicios a través de HTTP/REST         │
│  • Filtrado local de datos para mejor UX             │
└───────────────────────────┬──────────────────────────┘
                            │
                     Contratos WCF
                    (Interfaces + DTOs)
                            │
┌───────────────────────────▼──────────────────────────┐
│              CAPA DE LÓGICA DE NEGOCIO               │
│                                                      │
│  ServicioUsuario   ServicioAuth                      │
│  • Validar datos   • Generar tokens                  │
│  • Cifrar pwd      • Validar sesión                  │
│  • Registrar       • Expirar sesiones                │
│                                                      │
│  ServicioVuelos    ServicioReservas                  │
│  • Filtrar vuelos  • Control de concurrencia         │
│  • Estado asientos • Generar códigos reserva         │
│  • Disponibilidad  • Cancelar y liberar asientos     │
└───────────────────────────┬──────────────────────────┘
                            │
                      Repositorios
                   (Acceso a datos)
                            │
┌───────────────────────────▼──────────────────────────┐
│              CAPA DE ACCESO A DATOS                  │
│                                                      │
│  • Conexión a base de datos (pool de conexiones)     │
│  • Ejecución de consultas SQL parametrizadas         │
│  • Procedimientos almacenados para operaciones       │
│    críticas (reservas con bloqueo FOR UPDATE)        │
│  • Manejo de transacciones ACID                      │
└──────────────────────────────────────────────────────┘
```

### Comunicación entre Servicios

Los servicios exponen endpoints HTTP con autenticación por token. El flujo de autenticación es transversal:

```
  Cliente                 ServicioAuth          Servicio destino
     │                        │                       │
     │  POST /auth/login       │                       │
     │───────────────────────►│                       │
     │  ◄─── token ───────────│                       │
     │                        │                       │
     │  GET /vuelos  (Authorization: Bearer token)    │
     │───────────────────────────────────────────────►│
     │                        │  ValidarToken(token)  │
     │                        │◄──────────────────────│
     │                        │──── válido ──────────►│
     │                        │                       │
     │  ◄─── respuesta ───────────────────────────────│
```

---

## 6. Modelo de Datos

### Diagrama de Entidades

```
┌──────────────┐        ┌──────────────┐
│   usuarios   │        │    tokens    │
├──────────────┤        ├──────────────┤
│ id (PK)      │◄──┐    │ id (PK)      │
│ usuario      │   └────│ usuario_id   │
│ password_hash│        │ token        │
│ nombre_comp. │        │ fecha_exp.   │
│ correo       │        │ activo       │
│ cedula       │        └──────────────┘
│ estado       │
│ fecha_crea.  │
└──────┬───────┘
       │ 1
       │
       │ N
┌──────▼───────┐        ┌──────────────┐
│   reservas   │        │    vuelos    │
├──────────────┤        ├──────────────┤
│ id (PK)      │        │ id (PK)      │
│ usuario_id   │        │ aerolinea    │
│ vuelo_id     │───────►│ origen       │
│ cod_reserva  │        │ destino      │
│ cant_asientos│        │ fecha        │
│ total        │        │ hora_salida  │
│ estado       │        │ hora_llegada │
│ fecha_reserva│        │ precio       │
└──────┬───────┘        │ asientos_dis.│
       │ 1              │ estado       │
       │                │ version      │
       │ N              └──────┬───────┘
┌──────▼───────┐               │ 1
│asientos_vuelo│               │
├──────────────┤               │ N
│ id (PK)      │◄──────────────┘
│ vuelo_id     │
│ num_asiento  │
│ estado       │
│ reserva_id   │
└──────────────┘
```

### Descripción de Tablas

**`usuarios`** — Almacena los datos de los usuarios registrados.

| Columna | Tipo | Descripción |
|---|---|---|
| `id` | BIGSERIAL | Clave primaria autoincremental |
| `usuario` | VARCHAR(50) | Nombre de usuario único |
| `password_hash` | VARCHAR(64) | SHA-256 de la contraseña |
| `nombre_completo` | VARCHAR(100) | Nombre real del usuario |
| `correo` | VARCHAR(100) | Correo electrónico único |
| `cedula` | VARCHAR(20) | Documento de identidad |
| `estado` | BOOLEAN | Activo / Inactivo |

**`vuelos`** — Catálogo de vuelos disponibles.

| Columna | Tipo | Descripción |
|---|---|---|
| `id` | BIGSERIAL | Clave primaria |
| `aerolinea` | VARCHAR(100) | Nombre de la aerolínea |
| `origen` | VARCHAR(100) | Ciudad de origen |
| `destino` | VARCHAR(100) | Ciudad de destino |
| `fecha` | DATE | Fecha del vuelo |
| `hora_salida` | TIME | Hora de despegue |
| `hora_llegada` | TIME | Hora de aterrizaje |
| `precio` | NUMERIC(10,2) | Precio por asiento |
| `asientos_disponibles` | INTEGER | Asientos libres actuales |
| `version` | INTEGER | Control de concurrencia optimista |

**`reservas`** — Registro de todas las reservas realizadas.

| Columna | Tipo | Descripción |
|---|---|---|
| `id` | BIGSERIAL | Clave primaria |
| `usuario_id` | BIGINT (FK) | Usuario que realizó la reserva |
| `vuelo_id` | BIGINT (FK) | Vuelo reservado |
| `codigo_reserva` | VARCHAR(50) | Código único generado |
| `cantidad_asientos` | INTEGER | Número de asientos reservados |
| `total` | NUMERIC(10,2) | Monto total de la reserva |
| `estado` | VARCHAR(10) | `ACTIVA` o `CANCELADA` |

**`asientos_vuelo`** — Estado individual de cada asiento por vuelo.

| Columna | Tipo | Descripción |
|---|---|---|
| `id` | BIGSERIAL | Clave primaria |
| `vuelo_id` | BIGINT (FK) | Vuelo al que pertenece |
| `numero_asiento` | VARCHAR(5) | Identificador (ej. `1A`, `2C`) |
| `estado` | VARCHAR(15) | `DISPONIBLE` o `RESERVADO` |
| `reserva_id` | BIGINT (FK) | Reserva asociada (si aplica) |

---

## 7. Seguridad

### Cifrado de Contraseñas (SHA-256)

```
┌─────────────────────────────────────────────┐
│           PROCESO DE CIFRADO                │
│                                             │
│  Entrada: "mi_contraseña_123"               │
│                  │                          │
│                  ▼                          │
│         Algoritmo SHA-256                   │
│                  │                          │
│                  ▼                          │
│  Salida:  "a3f5c2d8e1..." (64 hex chars)   │
│                                             │
│  ✓ Función unidireccional (no reversible)   │
│  ✓ Determinista (misma entrada = mismo hash)│
│  ✓ Sensible a cambios mínimos de entrada    │
└─────────────────────────────────────────────┘
```

### Validación de Sesión

Cada servicio que requiere autenticación aplica el siguiente control antes de procesar la solicitud:

1. Extrae el token del encabezado `Authorization: Bearer {token}`
2. Consulta la tabla `tokens` para verificar existencia y estado activo
3. Verifica que `fecha_expiracion > NOW()`
4. Si es válido, procesa la solicitud; si no, retorna HTTP 401

### Prevención de Concurrencia

Para evitar que dos usuarios reserven el mismo asiento simultáneamente, se utilizan procedimientos almacenados con bloqueo explícito:

```sql
-- Dentro de una transacción
SELECT id, asientos_disponibles, version
FROM vuelos
WHERE id = p_vuelo_id
FOR UPDATE;  -- Bloqueo a nivel de fila

-- Verificar asientos individuales
SELECT id FROM asientos_vuelo
WHERE vuelo_id = p_vuelo_id
  AND numero_asiento = ANY(p_asientos)
  AND estado = 'DISPONIBLE'
FOR UPDATE;  -- Bloqueo de cada asiento
```

---

## 8. Alta Disponibilidad y Balanceo de Carga

### Diseño para Alta Disponibilidad

El sistema está diseñado para tolerar fallos en componentes individuales sin interrumpir el servicio:

```
                    ┌─────────────────┐
                    │  Load Balancer  │
                    │  (Nginx / HAProxy)│
                    └────────┬────────┘
                             │
                   ┌─────────┴──────────┐
                   │                    │
          ┌────────▼───────┐  ┌────────▼───────┐
          │  Instancia 1   │  │  Instancia 2   │
          │  Servicios WCF │  │  Servicios WCF │
          └────────┬───────┘  └────────┬───────┘
                   │                    │
                   └─────────┬──────────┘
                             │
                    ┌────────▼────────┐
                    │  Base de Datos  │
                    │   (Primary)     │
                    └────────┬────────┘
                             │ Replicación
                    ┌────────▼────────┐
                    │  Base de Datos  │
                    │   (Replica)     │
                    └─────────────────┘
```

### Estrategias de Escalabilidad

| Estrategia | Descripción |
|---|---|
| **Servicios stateless** | Ningún servicio guarda estado en memoria; el estado está en la BD y tokens, permitiendo agregar instancias sin configuración adicional |
| **Pool de conexiones** | Se reutilizan conexiones a la BD para reducir la latencia de apertura por solicitud |
| **Caché de catálogos** | Las listas de vuelos, ciudades y aerolíneas se cargan una vez en el cliente y se filtran localmente |
| **Balanceo Round-Robin** | El balanceador distribuye solicitudes entre instancias activas en forma circular |
| **Health checks** | El balanceador verifica periódicamente el estado de cada instancia y retira las inactivas |
| **Replicación de BD** | Una réplica de lectura absorbe las consultas de búsqueda, reduciendo carga en el primario |

### Configuración de Endpoints WCF para Balanceo

```xml
<system.serviceModel>
  <services>
    <service name="ServicioVuelos">
      <endpoint address="net.tcp://servidor1:8080/vuelos"
                binding="netTcpBinding"
                contract="IServicioVuelos" />
      <endpoint address="net.tcp://servidor2:8080/vuelos"
                binding="netTcpBinding"
                contract="IServicioVuelos" />
    </service>
  </services>
</system.serviceModel>
```

---

## 9. Flujo de Datos

### Caso de Uso Completo: Reservar un Vuelo

```
  CLIENTE                     API / WCF                   BASE DE DATOS
     │                            │                              │
     │  1. POST /auth/login       │                              │
     │ ─────────────────────────► │                              │
     │                            │  SELECT usuario WHERE...    │
     │                            │ ────────────────────────────►│
     │                            │ ◄──── datos usuario ─────────│
     │                            │                              │
     │                            │  INSERT tokens(token, exp)  │
     │                            │ ────────────────────────────►│
     │  ◄── token ────────────────│                              │
     │                            │                              │
     │  2. GET /api/vuelos        │                              │
     │ ─────────────────────────► │                              │
     │     (Bearer token)         │  SELECT vuelos WHERE...     │
     │                            │ ────────────────────────────►│
     │                            │ ◄──── lista de vuelos ───────│
     │  ◄── lista de vuelos ──────│                              │
     │                            │                              │
     │  [Filtrado local en cliente - sin red]                    │
     │                            │                              │
     │  3. GET /api/vuelos/5/asientos                            │
     │ ─────────────────────────► │                              │
     │                            │  SELECT asientos WHERE...   │
     │                            │ ────────────────────────────►│
     │  ◄── mapa de asientos ─────│ ◄──── asientos ──────────────│
     │                            │                              │
     │  4. POST /api/reservas/asientos                           │
     │     {vuelo_id:5,           │                              │
     │      asientos:["1A","1B"]} │                              │
     │ ─────────────────────────► │                              │
     │                            │  CALL crear_reserva_segura()│
     │                            │ ────────────────────────────►│
     │                            │  (FOR UPDATE en vuelo y     │
     │                            │   asientos seleccionados)   │
     │                            │ ◄──── código de reserva ─────│
     │  ◄── RES-20260610...-5 ────│                              │
```

---

## 10. Requisitos del Sistema

### Requisitos Funcionales

| ID | Módulo | Requisito |
|---|---|---|
| RF-01 | Usuarios | El sistema permite registrar nuevos usuarios con datos personales |
| RF-02 | Usuarios | La contraseña se almacena cifrada con SHA-256 |
| RF-03 | Usuarios | No se permiten usuarios o correos duplicados |
| RF-04 | Auth | El usuario puede iniciar sesión con usuario y contraseña |
| RF-05 | Auth | El sistema genera un token de sesión válido por 2 horas |
| RF-06 | Auth | El sistema invalida la sesión al cerrar |
| RF-07 | Vuelos | El usuario puede buscar vuelos filtrando por origen, destino, fecha y aerolínea |
| RF-08 | Vuelos | Los filtros de texto aplican sin consultas adicionales al servidor |
| RF-09 | Vuelos | Se muestra la disponibilidad de asientos en tiempo real |
| RF-10 | Reservas | El usuario puede seleccionar asientos específicos en un mapa visual |
| RF-11 | Reservas | El sistema previene reservas duplicadas por concurrencia |
| RF-12 | Reservas | Se genera un código único por cada reserva exitosa |
| RF-13 | Reservas | El usuario puede consultar su historial de reservas |
| RF-14 | Reservas | El usuario puede cancelar una reserva activa con confirmación previa |
| RF-15 | Admin | Un administrador puede crear nuevos vuelos con asientos automáticos |

### Requisitos No Funcionales

| ID | Categoría | Requisito |
|---|---|---|
| RNF-01 | Seguridad | Las contraseñas nunca se transmiten ni almacenan en texto plano |
| RNF-02 | Seguridad | Toda solicitud a servicios protegidos requiere token válido |
| RNF-03 | Disponibilidad | El sistema soporta múltiples instancias de servicios detrás de un balanceador |
| RNF-04 | Concurrencia | Las reservas simultáneas se gestionan con bloqueo a nivel de fila |
| RNF-05 | Rendimiento | Los filtros de búsqueda responden en menos de 100ms (client-side) |
| RNF-06 | Escalabilidad | Los servicios son stateless y pueden escalar horizontalmente |
| RNF-07 | Integridad | Los datos de reserva se persisten bajo transacciones ACID |
| RNF-08 | Usabilidad | La interfaz es responsiva y funciona en dispositivos móviles y web |

---

*Documentación generada para el proyecto AeroTech Reservas.*
