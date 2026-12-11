-- =====================================================================
-- KINETIKA - 30 CONSULTAS DE PRACTICA
-- Base: kinetika con los catalogos y los CSV ya cargados (hito 3).
-- Fecha de corte: 2026-11-30. Noviembre = >= '2026-11-01' AND < '2026-12-01'.
-- Dinero, promedios y porcentajes con ROUND(..., 2).
-- C01 a C10: nivel facil  (calentamiento).
-- C11 a C20: nivel medio  (práctica).
-- C21 a C30: nivel alto   (reto para ti).
-- Cada consulta trae las columnas pedidas, en orden, y cuantas filas debe devolver.
-- =====================================================================

-- ---------------------------------------------------------------------
-- NIVEL FACIL
-- ---------------------------------------------------------------------

-- C01. Catalogo de planes.
-- Muestra todos los planes con su duracion en dias y su precio, del mas
-- barato al mas caro.
-- Columnas: plan, dias, precio
-- Resultado esperado: 6 filas.
-- Escribe tu consulta aqui:
SELECT
    p.name AS plan,
    p.duration_days AS dias,
    p.price AS precio
FROM commerce.plans p
ORDER BY p.price;

-- C02. Sedes activas.
-- Lista las sedes que estan ACTIVAS con su fecha de apertura y su capacidad
-- maxima, de la mas antigua a la mas nueva.
-- Columnas: sede, apertura, capacidad
-- Resultado esperado: 4 filas.
-- Escribe tu consulta aqui:
SELECT
    b.name AS sede,
    b.opened_on AS apertura,
    b.max_capacity AS capacidad
FROM org.branches b
WHERE b.status = 'ACTIVA'
ORDER BY b.opened_on;

-- C03. Entrenadores.
-- Lista los empleados con rol ENTRENADOR, su correo y su fecha de contratacion,
-- del mas antiguo al mas reciente.
-- Columnas: entrenador, correo, contratado
-- Resultado esperado: 8 filas.
-- Escribe tu consulta aqui:
SELECT
    e.full_name AS entrenador,
    e.email AS correo,
    e.hired_on AS contratado
FROM org.employees e
WHERE e.role = 'ENTRENADOR'
ORDER BY e.hired_on;

-- C04. Socios sin correo.
-- Recepcion necesita actualizar los datos de los socios que no tienen correo
-- registrado. Muestra su documento, nombre y apellido.
-- Columnas: documento, nombre, apellido
-- Resultado esperado: 6 filas.
-- Escribe tu consulta aqui:


-- C05. Equipos de cardio costosos.
-- Equipos de categoria CARDIO cuyo costo de compra supera los 7.000.000,
-- del mas costoso al menos costoso.
-- Columnas: serial, equipo, costo_compra
-- Resultado esperado: 5 filas.
-- Escribe tu consulta aqui:


-- C06. Socios por estado.
-- Cuantos socios hay en cada estado (ACTIVO, CONGELADO, RETIRADO).
-- Columnas: estado, socios
-- Resultado esperado: 3 filas.
-- Escribe tu consulta aqui:


-- C07. Los 5 pagos mas altos de noviembre.
-- Fecha, monto y metodo de los 5 pagos de mayor valor hechos en noviembre.
-- Si dos pagos tienen el mismo monto, primero el mas antiguo.
-- Columnas: fecha, monto, metodo
-- Resultado esperado: 5 filas.
-- Escribe tu consulta aqui:


-- C08. Socios cuyo apellido empieza por M.
-- Muestra el nombre completo (nombre y apellido en una sola columna) y la
-- fecha de ingreso de los socios cuyo apellido empieza por M, sin importar
-- mayusculas o minusculas. Ordena por apellido y nombre.
-- Columnas: nombre_completo, ingreso
-- Resultado esperado: 17 filas.
-- Escribe tu consulta aqui:


-- C09. Clases programadas.
-- Lista las sesiones con estado PROGRAMADA con su hora de inicio, el nombre
-- del tipo de clase y su cupo, en orden cronologico.
-- Columnas: inicio, clase, cupo
-- Resultado esperado: 17 filas.
-- Escribe tu consulta aqui:


-- C10. Personal por sede.
-- Lista los empleados ACTIVOS con su rol y el nombre de su sede.
-- Ordena por sede y luego por nombre del empleado.
-- Columnas: empleado, rol, sede
-- Resultado esperado: 15 filas.
-- Escribe tu consulta aqui:


-- ---------------------------------------------------------------------
-- NIVEL MEDIO
-- ---------------------------------------------------------------------

-- C11. Nomina por sede.
-- Gerencia quiere ver, por cada sede (incluidas las que no tienen personal),
-- cuantos empleados ACTIVOS tiene, cuantos son entrenadores, cuantos son
-- recepcionistas y cuanto suma su nomina mensual. Ordena de mayor a menor nomina.
-- Columnas: sede, total_empleados, entrenadores, recepcionistas, nomina_mensual
-- Resultado esperado: 5 filas (Provenza con 0).
-- Escribe tu consulta aqui:


-- C12. Costo de mantenimiento por sede.
-- Para cada sede que tenga equipos: cuantas ordenes de mantenimiento ha tenido,
-- cuantas siguen abiertas (sin fecha de cierre) y cuanto ha costado en total.
-- Ordena de mayor a menor costo.
-- Columnas: sede, ordenes, ordenes_abiertas, costo_total
-- Resultado esperado: 4 filas.
-- Escribe tu consulta aqui:


-- C13. Socios por anio de ingreso y estado.
-- Cuantos socios ingresaron cada anio y en que estado estan hoy.
-- Ordena por anio y estado.
-- Columnas: anio, estado, socios
-- Resultado esperado: 8 filas.
-- Escribe tu consulta aqui:


-- C14. Ventas por plan.
-- Para cada plan del catalogo (incluidos los que nunca se han vendido):
-- cuantas membresias se han vendido, su precio de lista, el precio promedio
-- que realmente se pago y cuantas se vendieron con descuento (pagado < lista).
-- Ordena por membresias de mayor a menor.
-- Columnas: plan, membresias, precio_lista, precio_promedio_pagado, con_descuento
-- Resultado esperado: 6 filas.
-- Escribe tu consulta aqui:


-- C15. Los 5 mejores vendedores de 2026.
-- Toma las membresias que empezaron en 2026 y muestra los 5 empleados que mas
-- dinero vendieron (precio pagado), con su rol y su sede.
-- Columnas: vendedor, rol, sede, membresias, total_vendido
-- Resultado esperado: 5 filas.
-- Escribe tu consulta aqui:


-- C16. Asistencia por tipo de clase.
-- Para cada tipo de clase (incluidos los que no tienen sesiones): cuantas
-- sesiones REALIZADAS tuvo, cuantas asistencias (reservas ASISTIO) sumo y el
-- promedio de asistentes por sesion. Ordena por asistencias de mayor a menor.
-- Columnas: clase, sesiones_realizadas, asistencias, promedio_por_sesion
-- Resultado esperado: 7 filas.
-- Escribe tu consulta aqui:


-- C17. Los socios que mas vinieron en noviembre.
-- Socios con 8 o mas ingresos en noviembre (en cualquier sede), con su sede
-- principal. Ordena por ingresos de mayor a menor.
-- Columnas: socio, sede_principal, ingresos
-- Resultado esperado: 10 filas.
-- Escribe tu consulta aqui:


-- C18. Renovaciones de diciembre.
-- Recepcion va a llamar a los socios cuya membresia VIGENTE vence en diciembre
-- de 2026. Si no tienen telefono, muestra 'SIN TELEFONO'. Incluye cuantos dias
-- faltan para el vencimiento contados desde la fecha de corte.
-- Ordena por fecha de vencimiento.
-- Columnas: socio, telefono, plan, vence, dias_para_vencer
-- Resultado esperado: 32 filas.
-- Escribe tu consulta aqui:


-- C19. Tiempo de permanencia por sede.
-- Por sede: cuantos ingresos hay, cuantos no registraron la salida y cuantos
-- minutos dura en promedio una visita (solo las que tienen salida).
-- Ordena por ingresos de mayor a menor.
-- Columnas: sede, ingresos, sin_salida, minutos_promedio
-- Resultado esperado: 4 filas.
-- Escribe tu consulta aqui:


-- C20. Inasistencia por entrenador.
-- Para las sesiones REALIZADAS de noviembre, por entrenador: cuantas sesiones
-- dicto, cuantas reservas no canceladas tuvo, cuantas fueron NO_ASISTIO y el
-- porcentaje de inasistencia. Ordena por porcentaje de mayor a menor.
-- Columnas: entrenador, sesiones, reservas, inasistencias, pct_inasistencia
-- Resultado esperado: 6 filas.
-- Escribe tu consulta aqui:


-- ---------------------------------------------------------------------
-- NIVEL ALTO (RETO)
-- ---------------------------------------------------------------------

-- C21. Podio de asistencia por sede.
-- Para cada sede, los socios que ocupan los puestos 1, 2 y 3 en ingresos de
-- noviembre A ESA SEDE. Si dos socios empatan, comparten el puesto y el
-- siguiente puesto no se salta.
-- Columnas: sede, puesto, socio, ingresos
-- Resultado esperado: 17 filas.
-- Escribe tu consulta aqui:


-- C22. Socios que no renovaron.
-- Socios ACTIVOS cuya membresia vencio entre el 1 de septiembre y la fecha de
-- corte y que no han comprado ninguna membresia despues de esa. Muestra
-- cuantos dias llevan sin membresia a la fecha de corte.
-- Ordena de mas a menos dias.
-- Columnas: socio, plan_vencido, vencio, dias_sin_membresia
-- Resultado esperado: 6 filas.
-- Escribe tu consulta aqui:


-- C23. Recaudo mes a mes.
-- Recaudo de cada mes de enero a noviembre de 2026 (los meses sin pagos deben
-- aparecer con 0), el recaudo del mes anterior y la variacion porcentual.
-- Columnas: mes (formato AAAA-MM), recaudo, recaudo_mes_anterior, variacion_pct
-- Resultado esperado: 11 filas.
-- Escribe tu consulta aqui:


-- C24. Hora pico de cada sede.
-- Para cada sede, la hora del dia (0 a 23) con mas ingresos en noviembre.
-- Si hay empate, la hora mas temprana. Una sola fila por sede.
-- Columnas: sede, hora_pico, ingresos
-- Resultado esperado: 4 filas.
-- Escribe tu consulta aqui:


-- C25. Huecos entre membresias.
-- Compara cada membresia de un socio con la anterior (por fecha de inicio).
-- Lista los casos en que pasaron mas de 10 dias entre el fin de una y el
-- inicio de la siguiente. Ordena de mayor a menor hueco.
-- Columnas: socio, fin_membresia_anterior, inicio_siguiente, dias_sin_cobertura
-- Resultado esperado: 17 filas.
-- Escribe tu consulta aqui:


-- C26. La red de cada referidor.
-- Para cada socio que haya referido al menos a una persona: cuantos referidos
-- directos tiene, cuantas personas hay en toda su red (referidos de sus
-- referidos, sin limite de niveles) y cuanto han pagado en total las personas
-- de su red. Ordena por red y luego por recaudo, de mayor a menor.
-- Columnas: socio, referidos_directos, red_total, recaudo_red
-- Resultado esperado: 14 filas.
-- Escribe tu consulta aqui:


-- C27. Tope semanal superado.
-- Algunos planes limitan las clases por semana. Busca los socios que en alguna
-- semana de noviembre asistieron (ASISTIO) a mas clases que el tope del plan
-- de la membresia que tenian esa semana.
-- Columnas: socio, plan, tope_semanal, semana (lunes de esa semana), clases
-- Resultado esperado: 1 fila.
-- Escribe tu consulta aqui:


-- C28. Hoja de vida de los equipos.
-- Para cada equipo (incluidos los que nunca han tenido mantenimiento): cuantas
-- ordenes tiene, cuanto ha costado su mantenimiento, que porcentaje es ese costo
-- frente al precio de compra, la fecha de su ultima orden CERRADA y cuantos dias
-- han pasado desde ella hasta la fecha de corte.
-- Ordena por porcentaje de mayor a menor.
-- Columnas: serial, equipo, sede, ordenes, costo_mantenimiento, pct_sobre_compra,
--           ultima_cerrada, dias_desde_ultima
-- Resultado esperado: 14 filas.
-- Escribe tu consulta aqui:


-- C29. Matriz de asistencia.
-- Los 10 socios con mas asistencias (ASISTIO) a clases, con una columna por tipo
-- de clase que cuente sus asistencias, el total y la clase a la que mas fue.
-- Columnas: socio, spinning, yoga, funcional, pilates, rumba, boxeo, total, clase_favorita
-- Resultado esperado: 10 filas.
-- Escribe tu consulta aqui:


-- C30. Socios en riesgo de abandono.
-- Socios ACTIVOS con una membresia VIGENTE que no han ingresado a ninguna sede
-- en las ultimas dos semanas (del 16 al 30 de noviembre). Muestra la fecha de su
-- ultimo ingreso (o vacio si nunca han venido) y cuantos dias llevan sin venir.
-- Primero los que nunca han venido.
-- Columnas: socio, plan, vence, ultimo_ingreso, dias_sin_venir
-- Resultado esperado: 4 filas.
-- Escribe tu consulta aqui: