INSERT INTO org.cities (name, department) VALUES
('Bucaramanga', 'Santander'),
('Floridablanca', 'Santander'),
('Bogotá', 'Cundinamarca'),
('Medellín', 'Antioquia'),
('Girón', 'Santander');

INSERT INTO org.branches (name, address, opened_on, max_capacity, status, city_id) VALUES
('Kinetika Cabecera', 'Carrera 35 # 48-20', '2019-02-01', 180, 'ACTIVA', 1),
('Kinetika Cañaveral', 'Calle 30 # 25-71', '2020-08-15', 150, 'ACTIVA', 2),
('Kinetika Chapinero', 'Carrera 13 # 63-15', '2021-03-10', 200, 'ACTIVA', 3),
('Kinetika El Poblado', 'Carrera 43A # 9-50', '2022-06-01', 160, 'ACTIVA', 4),
('Kinetika Provenza', 'Calle 105 # 22-14', '2026-09-01', 120, 'EN_REMODELACION', 1);

INSERT INTO org.employees (document_number, full_name, email, role, hired_on, monthly_salary, is_active, branch_id) VALUES
('1098765432', 'Laura Méndez', 'laura.mendez@kinetika.example.com', 'ENTRENADOR', '2019-02-01', 2800000, TRUE, 1),
('1095123456', 'Camilo Rueda', 'camilo.rueda@kinetika.example.com', 'ENTRENADOR', '2020-01-15', 2600000, TRUE, 1),
('1102345678', 'Paola Serrano', 'paola.serrano@kinetika.example.com', 'ENTRENADOR', '2020-08-15', 2700000, TRUE, 2),
('80456789', 'Diego Barrera', 'diego.barrera@kinetika.example.com', 'ENTRENADOR', '2021-03-10', 3000000, TRUE, 3),
('52789012', 'Natalia Quintero', 'natalia.quintero@kinetika.example.com', 'ENTRENADOR', '2021-04-01', 2900000, TRUE, 3),
('1037654321', 'Santiago Gil', 'santiago.gil@kinetika.example.com', 'ENTRENADOR', '2022-06-01', 2750000, TRUE, 4),
('1098111222', 'Kevin Ardila', 'kevin.ardila@kinetika.example.com', 'ENTRENADOR', '2026-10-01', 2400000, TRUE, 2),
('63456789', 'Andrea Pinto', 'andrea.pinto@kinetika.example.com', 'ENTRENADOR', '2019-05-20', 2650000, FALSE, 1),
('1098222333', 'Valeria Ortiz', 'valeria.ortiz@kinetika.example.com', 'RECEPCIONISTA', '2019-02-01', 1700000, TRUE, 1),
('1100333444', 'Julián Prada', 'julian.prada@kinetika.example.com', 'RECEPCIONISTA', '2020-08-15', 1650000, TRUE, 2),
('1019444555', 'Mónica Castro', 'monica.castro@kinetika.example.com', 'RECEPCIONISTA', '2021-03-10', 1750000, TRUE, 3),
('1036555666', 'Felipe Zuluaga', 'felipe.zuluaga@kinetika.example.com', 'RECEPCIONISTA', '2022-06-01', 1700000, TRUE, 4),
('91234567', 'Ricardo Gómez', 'ricardo.gomez@kinetika.example.com', 'ADMINISTRADOR', '2019-01-10', 4500000, TRUE, 1),
('43987654', 'Claudia Restrepo', 'claudia.restrepo@kinetika.example.com', 'ADMINISTRADOR', '2022-05-15', 4300000, TRUE, 4),
('1098333444', 'Óscar Delgado', 'oscar.delgado@kinetika.example.com', 'TECNICO', '2019-03-01', 2200000, TRUE, 1),
('1020666777', 'Hernán Bautista', 'hernan.bautista@kinetika.example.com', 'TECNICO', '2021-03-10', 2250000, TRUE, 3);

INSERT INTO org.rooms (name, capacity, branch_id) VALUES
('Sala Spinning', 25, 1),
('Sala Funcional', 20, 1),
('Estudio Yoga', 18, 1),
('Sala Múltiple', 30, 2),
('Sala Spinning', 22, 2),
('Sala Spinning', 30, 3),
('Sala Funcional', 24, 3),
('Estudio Yoga', 20, 3),
('Sala Múltiple', 28, 4);

INSERT INTO org.equipment (serial_number, name, category, purchased_on, purchase_cost, status, branch_id) VALUES
('TR-CAB-001', 'Caminadora TechRun 500', 'CARDIO', '2019-01-20', 12500000, 'OPERATIVO', 1),
('TR-CAB-002', 'Caminadora TechRun 500', 'CARDIO', '2019-01-20', 12500000, 'EN_MANTENIMIENTO', 1),
('BK-CAB-001', 'Bicicleta Spin Pro', 'CARDIO', '2019-01-25', 4800000, 'OPERATIVO', 1),
('RK-CAB-001', 'Rack de sentadillas', 'FUERZA', '2019-01-25', 6900000, 'OPERATIVO', 1),
('KB-CAB-001', 'Set de kettlebells', 'FUNCIONAL', '2023-07-10', 2100000, 'OPERATIVO', 1),
('TR-CAN-001', 'Caminadora TechRun 300', 'CARDIO', '2020-08-01', 9800000, 'OPERATIVO', 2),
('PR-CAN-001', 'Prensa de piernas', 'FUERZA', '2020-08-01', 8700000, 'DADO_DE_BAJA', 2),
('EL-CAN-001', 'Elíptica Orbit', 'CARDIO', '2024-02-12', 7400000, 'OPERATIVO', 2),
('BK-CHA-001', 'Bicicleta Spin Pro', 'CARDIO', '2021-02-28', 5100000, 'OPERATIVO', 3),
('RK-CHA-001', 'Rack de sentadillas', 'FUERZA', '2021-02-28', 7200000, 'EN_MANTENIMIENTO', 3),
('RM-CHA-001', 'Remo Aquaflow', 'CARDIO', '2025-05-05', 6300000, 'OPERATIVO', 3),
('TR-POB-001', 'Caminadora TechRun 500', 'CARDIO', '2022-05-20', 13100000, 'OPERATIVO', 4),
('MU-POB-001', 'Multifuerza Titan', 'FUERZA', '2022-05-20', 15400000, 'OPERATIVO', 4),
('TRX-POB-001', 'Kit de suspensión', 'FUNCIONAL', '2024-09-01', 1900000, 'OPERATIVO', 4);

INSERT INTO org.maintenance_orders (description, opened_at, closed_at, cost, equipment_id, technician_id) VALUES
('Cambio de banda', '2026-03-04 08:00', '2026-03-05 17:00', 850000, 1, 15),
('Lubricación general', '2026-05-12 07:30', '2026-05-12 11:00', 120000, 3, 15),
('Ajuste de poleas', '2026-06-20 09:00', '2026-06-21 12:00', 340000, 13, 15),
('Revisión motor', '2026-07-02 10:00', '2026-07-09 16:00', 1450000, 6, 15),
('Diagnóstico estructural', '2026-08-18 08:00', '2026-08-25 18:00', 0, 7, 15),
('Cambio de pedales', '2026-09-14 07:00', '2026-09-14 09:30', 95000, 9, 16),
('Falla en tarjeta de control', '2026-11-20 08:15', NULL, 0, 2, 15),
('Soldadura de soporte', '2026-11-25 14:00', NULL, 0, 10, 16);

INSERT INTO commerce.plans (name, duration_days, price, includes_classes, max_classes_per_week, is_multi_branch) VALUES
('Mensual Básico', 30, 99900, FALSE, NULL, FALSE),
('Mensual Plus', 30, 149900, TRUE, 3, FALSE),
('Trimestral Plus', 90, 399900, TRUE, 3, FALSE),
('Semestral Total', 180, 749900, TRUE, NULL, TRUE),
('Anual Total', 365, 1299900, TRUE, NULL, TRUE),
('Plan Empresarial', 30, 89900, FALSE, NULL, TRUE);

INSERT INTO training.class_types (name, intensity, duration_minutes, description) VALUES
('Spinning', 'ALTA', 45, 'Ciclismo indoor por intervalos'),
('Yoga', 'BAJA', 60, 'Hatha yoga para todos los niveles'),
('Funcional', 'ALTA', 50, 'Circuitos con peso corporal y kettlebells'),
('Pilates', 'MEDIA', 55, 'Pilates de suelo con accesorios'),
('Rumba', 'MEDIA', 60, 'Baile aeróbico con ritmos latinos'),
('Boxeo Fitness', 'ALTA', 50, 'Técnica de golpeo sin contacto'),
('Estiramiento', 'BAJA', 30, NULL);

INSERT INTO training.trainer_specialties (employee_id, class_type_id, certified_on) VALUES
(1, 1, '2018-06-10'), (1, 3, '2019-08-01'),
(2, 2, '2017-11-20'), (2, 4, '2021-02-14'),
(3, 1, '2020-03-03'), (3, 5, '2019-09-09'),
(4, 1, '2016-05-05'), (4, 3, '2018-04-18'), (4, 6, '2022-10-10'),
(5, 2, '2015-07-07'), (5, 4, '2020-01-25'),
(6, 3, '2021-12-12'), (6, 5, '2022-03-30'),
(8, 2, '2018-02-02');

SELECT 'cities' AS tabla, COUNT(*) AS filas FROM org.cities
UNION ALL SELECT 'branches', COUNT(*) FROM org.branches
UNION ALL SELECT 'employees', COUNT(*) FROM org.employees
UNION ALL SELECT 'rooms', COUNT(*) FROM org.rooms
UNION ALL SELECT 'equipment', COUNT(*) FROM org.equipment
UNION ALL SELECT 'maintenance_orders', COUNT(*) FROM org.maintenance_orders
UNION ALL SELECT 'plans', COUNT(*) FROM commerce.plans
UNION ALL SELECT 'class_types', COUNT(*) FROM training.class_types
UNION ALL SELECT 'trainer_specialties', COUNT(*) FROM training.trainer_specialties;