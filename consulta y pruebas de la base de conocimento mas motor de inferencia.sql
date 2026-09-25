CREATE DATABASE IF NOT EXISTS sistema_experto_telecom;
USE sistema_experto_telecom;

-- --------------------------------------------------------------------
-- TABLA 1: REGISTRO DE MÉTRICAS (Historial de Auditoría de los 3 Puntos)
-- --------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS registro_metricas (
    id INT AUTO_INCREMENT PRIMARY KEY,
    operador VARCHAR(20) NOT NULL,
    monto_recarga DECIMAL(10,2) NOT NULL,
    latencia_ms INT NOT NULL,
    datos_init_kb DECIMAL(10,2) NOT NULL,
    estado_canal VARCHAR(50) NOT NULL,
    datos_recibidos_mb INT NOT NULL,
    dias_vigencia INT NOT NULL,
    analisis_tecnico TEXT NOT NULL,
    diagnostico TEXT NOT NULL,
    recomendacion TEXT NOT NULL,
    fecha_registro TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_operador_estado (operador, estado_canal)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- --------------------------------------------------------------------
-- TABLA 2: OFERTAS DE RECARGA (Base de Conocimientos Comercial Dinámica)
-- --------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS ofertas_recarga (
    id INT AUTO_INCREMENT PRIMARY KEY,
    operador VARCHAR(20) NOT NULL,
    monto_min DECIMAL(10,2) NOT NULL,
    monto_max DECIMAL(10,2) NOT NULL,
    datos_recibidos_mb INT NOT NULL,
    dias_vigencia INT NOT NULL,
    CONSTRAINT chk_montos CHECK (monto_max >= monto_min)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- --------------------------------------------------------------------
-- INSERCIÓN DE DATOS INICIALES (Hechos de la Matriz de Negocio)
-- --------------------------------------------------------------------
TRUNCATE TABLE ofertas_recarga;
INSERT INTO ofertas_recarga (operador, monto_min, monto_max, datos_recibidos_mb, dias_vigencia) VALUES 
('Tigo', 0.00, 20.00, 500, 1),
('Tigo', 21.00, 60.00, 3072, 3),
('Tigo', 61.00, 500.00, 10240, 7),
('Tigo', 501.00, 9999.00, 25600, 15),
('Claro', 0.00, 20.00, 400, 1),
('Claro', 21.00, 60.00, 2500, 4),
('Claro', 61.00, 500.00, 12288, 8),
('Claro', 501.00, 9999.00, 30720, 20);



DELIMITER $$

CREATE PROCEDURE sp_ObtenerHistorialAuditoria(
    IN p_limite INT
)
BEGIN
    SELECT 
        id,
        operador,
        CONCAT('$', FORMAT(monto_recarga, 2)) AS monto,
        CONCAT(latencia_ms, ' ms') AS latencia,
        CONCAT(datos_init_kb, ' KB') AS datos_iniciales,
        estado_canal,
        CASE 
            WHEN datos_recibidos_mb >= 1024 THEN CONCAT(TRUNCATE(datos_recibidos_mb/1024, 1), ' GB')
            ELSE CONCAT(datos_recibidos_mb, ' MB')
        END AS bolsa_datos_restantes,
        CONCAT(dias_vigencia, ' Días') AS vigencia,
        DATE_FORMAT(fecha_registro, '%Y-%m-%d %H:%i:%s') AS fecha_registro
    FROM registro_metricas
    ORDER BY id DESC
    LIMIT p_limite;
END$$

DELIMITER ;


-- Caso de Prueba 1: Canal óptimo para Tigo (Debe dar Excelente y asignar 3 GB / 3 Días)
CALL sp_ProcesarInferenciaYRegistrar('Tigo', 50.00, 45, 30);

-- Caso de Prueba 2: Canal Inestable para Claro por latencia (Debe dar Inestable e instruir Conmutación USSD)
CALL sp_ProcesarInferenciaYRegistrar('Claro', 100.00, 140, 25);

-- Caso de Prueba 3: Estado Crítico global por Payload Excesivo (Debe dar Crítico y Rechazar)
CALL sp_ProcesarInferenciaYRegistrar('Tigo', 10.00, 60, 185.50);

-- Consulta general de control a través del proceso optimizado de lectura
CALL sp_ObtenerHistorialAuditoria(10);