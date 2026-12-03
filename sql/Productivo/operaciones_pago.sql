CREATE TABLE IF NOT EXISTS operaciones_pago (
    id INT NOT NULL AUTO_INCREMENT,
    folio VARCHAR(40) NOT NULL,
    cliente_id INT NOT NULL,
    usuario_id INT NOT NULL,
    monto_recibido DECIMAL(10, 2) NOT NULL,
    fecha_pago TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
    estado ENUM('vigente', 'cancelada') NOT NULL DEFAULT 'vigente',
    fecha_cancelacion DATETIME DEFAULT NULL,
    cancelado_por_usuario_id INT DEFAULT NULL,
    motivo_cancelacion VARCHAR(255) DEFAULT NULL,
    PRIMARY KEY (id),
    UNIQUE KEY uk_operaciones_pago_folio (folio),
    KEY idx_operaciones_pago_cliente_fecha (cliente_id, fecha_pago),
    KEY idx_operaciones_pago_usuario_fecha (usuario_id, fecha_pago),
    CONSTRAINT fk_operaciones_pago_cliente
        FOREIGN KEY (cliente_id) REFERENCES clientes (id),
    CONSTRAINT fk_operaciones_pago_usuario
        FOREIGN KEY (usuario_id) REFERENCES usuarios (id),
    CONSTRAINT fk_operaciones_pago_cancelador
        FOREIGN KEY (cancelado_por_usuario_id) REFERENCES usuarios (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

ALTER TABLE operaciones_pago
    MODIFY COLUMN folio VARCHAR(40) NOT NULL;

UPDATE operaciones_pago
SET folio = CONCAT('OP-', id)
WHERE folio REGEXP '^OP-0+[0-9]+$';

SET @columna_operacion_pago_existe = (
    SELECT COUNT(*)
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'pagos'
      AND COLUMN_NAME = 'operacion_pago_id'
);
SET @sql_agregar_columna_operacion_pago = IF(
    @columna_operacion_pago_existe = 0,
    'ALTER TABLE pagos ADD COLUMN operacion_pago_id INT DEFAULT NULL AFTER usuario_id',
    'SELECT 1'
);
PREPARE stmt_agregar_columna_operacion_pago FROM @sql_agregar_columna_operacion_pago;
EXECUTE stmt_agregar_columna_operacion_pago;
DEALLOCATE PREPARE stmt_agregar_columna_operacion_pago;

SET @indice_operacion_pago_existe = (
    SELECT COUNT(*)
    FROM INFORMATION_SCHEMA.STATISTICS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'pagos'
      AND INDEX_NAME = 'idx_pagos_operacion_pago'
);
SET @sql_agregar_indice_operacion_pago = IF(
    @indice_operacion_pago_existe = 0,
    'ALTER TABLE pagos ADD INDEX idx_pagos_operacion_pago (operacion_pago_id)',
    'SELECT 1'
);
PREPARE stmt_agregar_indice_operacion_pago FROM @sql_agregar_indice_operacion_pago;
EXECUTE stmt_agregar_indice_operacion_pago;
DEALLOCATE PREPARE stmt_agregar_indice_operacion_pago;

SET @fk_operacion_pago_existe = (
    SELECT COUNT(*)
    FROM INFORMATION_SCHEMA.TABLE_CONSTRAINTS
    WHERE CONSTRAINT_SCHEMA = DATABASE()
      AND TABLE_NAME = 'pagos'
      AND CONSTRAINT_NAME = 'fk_pagos_operacion_pago'
      AND CONSTRAINT_TYPE = 'FOREIGN KEY'
);
SET @sql_agregar_fk_operacion_pago = IF(
    @fk_operacion_pago_existe = 0,
    'ALTER TABLE pagos ADD CONSTRAINT fk_pagos_operacion_pago FOREIGN KEY (operacion_pago_id) REFERENCES operaciones_pago (id) ON DELETE RESTRICT',
    'SELECT 1'
);
PREPARE stmt_agregar_fk_operacion_pago FROM @sql_agregar_fk_operacion_pago;
EXECUTE stmt_agregar_fk_operacion_pago;
DEALLOCATE PREPARE stmt_agregar_fk_operacion_pago;
