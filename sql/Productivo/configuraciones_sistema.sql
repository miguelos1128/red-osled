CREATE TABLE IF NOT EXISTS configuraciones_sistema (
    clave VARCHAR(100) NOT NULL,
    valor DECIMAL(5,2) NOT NULL,
    actualizado_por_usuario_id INT NULL,
    actualizado_en DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (clave)
);

INSERT IGNORE INTO configuraciones_sistema
    (clave, valor, actualizado_por_usuario_id)
VALUES ('porcentaje_minimo_reactivacion', 50.00, NULL);
