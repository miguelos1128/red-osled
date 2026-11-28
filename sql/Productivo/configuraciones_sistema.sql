CREATE TABLE IF NOT EXISTS configuraciones_sistema (
    clave VARCHAR(100) NOT NULL,
    valor VARCHAR(1000) NOT NULL,
    actualizado_por_usuario_id INT NULL,
    actualizado_en DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (clave)
);

ALTER TABLE configuraciones_sistema
    MODIFY valor VARCHAR(1000) NOT NULL;

INSERT IGNORE INTO configuraciones_sistema
    (clave, valor, actualizado_por_usuario_id)
VALUES
    ('porcentaje_minimo_reactivacion', '50.00', NULL),
    ('firma_mensajes', 'RED OSLED', NULL),
    ('mostrar_presentacion_numero_cliente', '1', NULL);
