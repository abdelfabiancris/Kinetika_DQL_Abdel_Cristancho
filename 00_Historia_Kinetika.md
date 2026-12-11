# Kinetika · La historia detrás de la base de datos

> Antes de mirar el diagrama entidad-relación, lee esta historia. Cada tabla del diagrama existe porque alguien en Kinetika tenía un problema concreto. Si entiendes el problema, el diagrama deja de ser un dibujo de cajas y flechas y se vuelve obvio.

Escenario empresarial **ficticio**. Los nombres de personas y empresas no identifican entidades reales.

---

## 1. Cómo empezó todo

En febrero de 2019, Ricardo Gómez abrió **Kinetika Cabecera**, un gimnasio en la Carrera 35 de Bucaramanga. Empezó con una sala funcional, una sala de spinning, dos entrenadores y una recepcionista, Valeria Ortiz, que anotaba a los socios en un cuaderno y después en una hoja de cálculo.

El negocio funcionó. En agosto de 2020 abrió **Cañaveral**, en Floridablanca; en 2021, **Chapinero**, en Bogotá, y en 2022, **El Poblado**, en Medellín. En septiembre de 2026 compró un local en Provenza (Bucaramanga) que todavía está en remodelación.

Cada sede creció a su manera: unas usaban la hoja de cálculo, otras un programa de recepción que guardaba los datos en MySQL y exportaba archivos CSV. A finales de 2026, Kinetika tenía 4 sedes funcionando, 16 empleados, unos 80 socios en el sistema y una sensación que se repetía en cada reunión: **"no sabemos cuántos socios tenemos realmente ni cuánta plata nos deben"**.

## 2. Los problemas que nadie podía responder

La gerencia hizo una ronda de conversaciones con el personal. Estas fueron las quejas más repetidas.

### Ricardo Gómez, administrador general

> "Le pregunto al sistema cuántos socios activos tenemos y me da un número; le pregunto a cada sede y la suma da otro. Hay gente repetida, gente que se retiró y sigue apareciendo, y gente que pagó un plan anual en dos cuotas y no sé si ya pagó la segunda. Tampoco sé qué sede vende más ni qué plan se vende más."

### Valeria Ortiz, recepcionista de Cabecera

> "Cuando alguien llega a inscribirse, yo veo los planes en una cartelera: Mensual Básico, Mensual Plus, Trimestral Plus, Semestral Total y Anual Total. Lo que el socio compra no es 'el plan' en abstracto: es ese plan **desde una fecha hasta otra**, al precio de ese día. Si después el plan sube de precio, lo que él pagó no debería cambiar. Y muchos socios vienen recomendados por otro socio; la gerencia quiere premiar a quien más refiere, pero eso no queda anotado en ningún lado."

### Laura Méndez, entrenadora

> "Yo dicto spinning y funcional. Las clases tienen cupo: la sala de spinning de Cabecera tiene 25 bicicletas. Pasa que reservan 30 personas, o que reserva alguien que tiene el plan básico, que no incluye clases. Y la gerencia me pide la lista de quién asistió y quién reservó y no vino, para saber qué clases llenar más. Además, cada socio que entreno tiene su rutina y su objetivo: unos quieren bajar de peso, otros ganar masa muscular."

### Óscar Delgado, técnico de mantenimiento

> "Tenemos caminadoras, bicicletas, racks, multifuerzas… Cada equipo tiene su serial y su sede. Cuando uno se daña, abro una orden, la atiendo y la cierro. Hoy eso va en un grupo de WhatsApp y nadie sabe cuánto nos cuesta mantener cada máquina ni cuántas órdenes siguen abiertas."

### Claudia Restrepo, administradora de El Poblado

> "Tenemos básculas inteligentes que miden peso, grasa corporal y masa muscular, y entregan los datos en JSON. Cada modelo manda campos distintos: la báscula vieja no mide grasa, la nueva además manda frecuencia cardíaca. Y el facturador electrónico nos devuelve cada factura en XML. Hoy todo eso queda en archivos sueltos."

## 3. Lo que decidió la gerencia

Kinetika va a tener **una sola base de datos en PostgreSQL** con estas metas:

1. Un solo registro por socio, limpio, sin duplicados, con su sede principal y con quién lo refirió.
2. Saber qué plan compró cada socio, en qué fechas, cuánto pagó y si le falta pagar algo.
3. Programar clases con cupo, controlar las reservas y saber quién asistió.
4. Registrar cada ingreso de un socio a una sede.
5. Llevar el inventario de equipos y su mantenimiento.
6. Guardar las mediciones de las básculas y las facturas electrónicas **tal como llegan** (JSON y XML), sin perder información.
7. Dar permisos por área: la recepción no debe ver salarios; los entrenadores no deben ver pagos.

La séptima meta explica algo que verás en el diagrama: la información está separada en **áreas** (esquemas), porque cada área tiene personas distintas con permisos distintos.

## 4. Del problema a la tabla

Ahora sí, el diagrama. Léelo como la respuesta a cada queja.

### 4.1 Área de organización (`org`): dónde y con quién trabaja Kinetika

| Tabla | Qué representa | Por qué existe |
|---|---|---|
| `cities` | Las ciudades donde Kinetika tiene o tendrá sedes | Varias sedes comparten ciudad (Cabecera y Provenza están en Bucaramanga). Si la ciudad se escribiera a mano en cada sede, aparecerían "Bucaramanga", "B/manga" y "Bucaramaga". |
| `branches` | Las sedes | Todo pasa en una sede: los socios pertenecen a una, los empleados trabajan en una, los equipos y los salones están en una. |
| `employees` | El personal (entrenadores, recepcionistas, administradores y técnicos) | Un empleado vende membresías, dicta clases, diseña rutinas o atiende mantenimientos. El salario está aquí y por eso esta tabla se protege con permisos. |
| `rooms` | Los salones de cada sede | El cupo de una clase depende del salón. Dos sedes pueden tener una "Sala Spinning", pero una misma sede no puede tener dos con el mismo nombre. |
| `equipment` | Cada máquina, con su serial | La queja de Óscar: saber qué equipo es, en qué sede está y en qué estado (operativo, en mantenimiento, dado de baja). |
| `maintenance_orders` | Cada orden de mantenimiento | Un equipo puede tener muchas órdenes en su vida. Una orden sin fecha de cierre está **abierta**. |

**Cómo leer las relaciones:**

- Una ciudad tiene **cero o muchas** sedes (Girón todavía no tiene ninguna). Cada sede está en **una** ciudad.
- Una sede tiene muchos empleados, salones y equipos. La sede Provenza, en remodelación, todavía no tiene salones ni socios: por eso la relación admite **cero**.
- Una orden de mantenimiento une **un equipo** con **un empleado técnico** que la atiende.

### 4.2 Área comercial (`commerce`): lo que se vende y lo que se cobra

| Tabla | Qué representa | Por qué existe |
|---|---|---|
| `plans` | El catálogo de planes de la cartelera | Define duración, precio, si incluye clases, cuántas clases por semana permite y si sirve en todas las sedes. |
| `members` | Los socios | Uno por persona (el documento no se repite). Tiene una sede principal y, si vino recomendado, el socio que lo refirió. |
| `memberships` | **La compra de un plan por un socio, entre dos fechas** | Es la respuesta a Valeria: el socio no "tiene" un plan, **compra** un plan desde `start_date` hasta `end_date` y paga `price_paid`. Si mañana sube el precio del plan, lo pagado no cambia. |
| `payments` | Cada pago de una membresía | Los planes semestrales y anuales se pueden pagar en dos cuotas: una membresía tiene **cero, uno o varios** pagos (una membresía cancelada puede no tener ninguno). Así se sabe cuánto falta por pagar. |
| `invoices` | La factura de cada membresía | Como máximo **una** factura por membresía, y su total debe cuadrar: `subtotal + IVA = total`. |

**Las dos relaciones que más cuesta entender:**

1. **Socio ↔ plan es "muchos a muchos" en el tiempo.** Un socio compra varios planes a lo largo de los años (un mensual, luego un trimestral…) y un plan lo compran muchos socios. `memberships` es la tabla que resuelve esa relación y, además, guarda lo que solo existe en la compra: fechas, precio pagado, estado y quién la vendió.
2. **Socio → socio (referidos).** `members.referred_by_id` apunta a la misma tabla `members`. Es una **autorrelación**: si Ana recomendó a Carlos y Carlos recomendó a Diana, la fila de Diana apunta a Carlos y la de Carlos apunta a Ana. Con ella se arma la cadena de referidos de la gerencia.

### 4.3 Área de entrenamiento (`training`): lo que pasa en el gimnasio

| Tabla | Qué representa | Por qué existe |
|---|---|---|
| `class_types` | El catálogo de clases: Spinning, Yoga, Funcional, Pilates, Rumba, Boxeo Fitness, Estiramiento | Define la intensidad y la duración de cada tipo de clase. |
| `trainer_specialties` | Qué tipos de clase puede dictar cada entrenador y desde cuándo está certificado | Un entrenador sabe dictar varios tipos de clase y cada tipo lo dictan varios entrenadores: es otra relación muchos a muchos. |
| `class_sessions` | **Una clase concreta en el calendario**: "Spinning, lunes 2 de noviembre, 6:00 a. m., Sala Spinning de Cabecera, con Laura" | No es lo mismo el tipo de clase (Spinning) que cada vez que se dicta. La sesión tiene fecha y hora, salón, entrenador, cupo y estado. Un salón no puede tener dos sesiones a la misma hora. |
| `bookings` | La reserva de un socio en una sesión | La queja de Laura: cuántos reservaron, quién asistió y quién no vino. Un socio no puede reservar dos veces la misma sesión. |
| `check_ins` | Cada vez que un socio entra a una sede (y la hora de salida) | Reservar una clase no es lo mismo que ir al gimnasio: muchos socios entrenan solos, sin clase. Además, los planes multisede permiten entrar a otra sede distinta a la principal. |
| `routines` | La rutina que un entrenador le asigna a un socio, con su objetivo | Objetivos: perder peso, ganar masa, resistencia o movilidad. |

**Tres distinciones clave:**

- **Tipo de clase ≠ sesión.** "Spinning" existe una vez en el catálogo; las sesiones de spinning son muchas (una por cada día y hora).
- **Reserva ≠ ingreso.** La reserva es para una clase; el ingreso es entrar a la sede. Un socio puede ingresar sin reservar y reservar sin asistir.
- **Plan ≠ membresía.** El plan es la oferta; la membresía es la compra.

### 4.4 Las tres tablas que llegan después

El diagrama de la clase 1 tiene 17 tablas. Durante el curso aparecen 3 más, cada una cuando aparece su problema:

| Clase | Tabla | El problema que la hace aparecer |
|---|---|---|
| 3 | `staging.members_raw` | El sistema viejo exporta los socios a CSV con duplicados, correos en mayúsculas, espacios de más y estados escritos de cualquier forma. Ese archivo no puede entrar directo a `members`: primero se carga "tal cual llega" en una tabla de paso (toda en texto) y desde ahí se limpia. Por eso **no tiene llaves foráneas**: guarda datos que todavía no son confiables. |
| 4 | `audit.change_log` | Ricardo quiere saber quién cambió el estado de una membresía y cuándo. La llena automáticamente un trigger. Tampoco tiene llaves foráneas: es una bitácora que puede registrar cambios de cualquier tabla. |
| 5 | `training.body_measurements` | Las básculas de Claudia mandan JSON con campos que varían según el modelo. En lugar de crear una columna por cada medida posible, la medición se guarda en una columna `JSONB`. |

En la clase 5 también se **agregan columnas** a tablas que ya existen: el XML de la factura electrónica (`invoices`), los servicios de cada sede como un arreglo (`branches`: piscina, sauna, parqueadero…), el plan de ejercicios de la rutina en `JSONB` (`routines`) y la foto del empleado en binario (`employees`).

## 5. Por qué los esquemas

Si abres el diagrama con todas las tablas juntas, verás 20 cajas. En PostgreSQL esas cajas viven en **5 esquemas** dentro de una sola base `kinetika`:

| Esquema | Quién lo usa | Contenido |
|---|---|---|
| `org` | Administración | Ciudades, sedes, personal, salones, equipos y mantenimientos |
| `commerce` | Recepción y administración | Planes, socios, membresías, pagos y facturas |
| `training` | Entrenadores | Tipos de clase, especialidades, sesiones, reservas, ingresos, rutinas y mediciones |
| `staging` | Quien carga archivos | La tabla de paso de los CSV |
| `audit` | Gerencia | La bitácora de cambios |

Un esquema es como una **carpeta dentro de la base de datos**. Las relaciones pueden cruzar de una carpeta a otra (una reserva de `training` apunta a un socio de `commerce`), pero los permisos se dan por carpeta: a la recepción se le abre `commerce` y no `training`. En MySQL esto no existe de la misma forma, porque allá "esquema" y "base de datos" son lo mismo. Lo verás a fondo en `Material_Estudio/02_Esquemas_MySQL_vs_PostgreSQL.md`.

## 6. Las reglas que el diagrama protege (y las que no)

Algunas reglas del negocio quedan protegidas por la estructura misma:

- El documento de un socio y el serial de un equipo no se repiten (`UNIQUE`).
- Una membresía termina después de empezar; un pago, un precio o un cupo son positivos (`CHECK`).
- Los estados solo toman los valores del negocio: una membresía está `VIGENTE`, `VENCIDA`, `CANCELADA` o `CONGELADA`, y nada más (tipos `ENUM`).
- No puede existir una reserva de un socio o de una sesión que no existan (llaves foráneas).

Otras reglas **no se pueden dibujar** en el diagrama y las resolverás con funciones, procedimientos y triggers en la clase 4:

- Que una reserva no supere el cupo de la sesión.
- Que solo reserve clases quien tenga una membresía vigente con un plan que incluya clases, y sin pasarse de su tope semanal.
- Que la suma de los pagos no supere el precio de la membresía.
- Que el entrenador de una sesión esté certificado en ese tipo de clase.

## 7. La fecha de corte

Todos los datos del proyecto son de prueba y están "congelados" al **lunes 30 de noviembre de 2026**. Cuando una pregunta diga "membresías vigentes" o "días que lleva abierta una orden", se cuenta hasta esa fecha, no hasta hoy. Así todos obtienen los mismos resultados, sin importar el día en que ejecuten sus consultas.

## 8. Glosario rápido

| Término | Significa | Tabla |
|---|---|---|
| Sede | Cada gimnasio de la cadena | `branches` |
| Sede principal | La sede donde se inscribió el socio | `members.home_branch_id` |
| Plan | La oferta del catálogo (duración, precio, beneficios) | `plans` |
| Membresía | La compra de un plan por un socio, entre dos fechas | `memberships` |
| Plan multisede | Plan que permite entrar a cualquier sede | `plans.is_multi_branch` |
| Tope semanal | Máximo de clases por semana del plan (`NULL` = ilimitadas) | `plans.max_classes_per_week` |
| Referido | Socio que llegó recomendado por otro socio | `members.referred_by_id` |
| Tipo de clase | La clase del catálogo (Spinning, Yoga…) | `class_types` |
| Sesión | Una clase concreta con fecha, hora, salón y entrenador | `class_sessions` |
| Reserva | El cupo que un socio aparta en una sesión | `bookings` |
| Ingreso | La entrada de un socio a una sede | `check_ins` |
| Orden abierta | Orden de mantenimiento sin fecha de cierre | `maintenance_orders.closed_at` |
| Saldo | Precio de la membresía menos lo pagado | `memberships` y `payments` |

## 9. Antes de abrir el diagrama, responde

Si puedes contestar estas preguntas con tus palabras, ya entiendes el modelo:

1. ¿Por qué no basta con poner una columna `plan_id` en la tabla de socios?
2. ¿Qué diferencia hay entre una sesión de clase y un tipo de clase? Da un ejemplo con fecha y hora.
3. Un socio entra a la sede, pero no reserva ninguna clase. ¿En qué tabla queda registro y en cuál no?
4. ¿Por qué una membresía puede tener varios pagos pero solo una factura?
5. ¿Cómo sabe Kinetika quién refirió a quién, si no hay una tabla "referidos"?
6. ¿Por qué `staging.members_raw` y `audit.change_log` aparecen sin relaciones en el diagrama?
7. ¿Qué regla del negocio no se puede proteger con un `CHECK` y por qué?
8. ¿Por qué Kinetika separa sus tablas en esquemas en lugar de tener todo junto?

Con esto ya puedes abrir `00_Diagrama_ER.md` (o la ingeniería inversa en DBeaver) y seguir con el enunciado del proyecto: `0. Enunciado_Kinetika.md`.
