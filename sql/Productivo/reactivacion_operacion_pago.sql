ALTER TABLE operaciones_pago
    ADD COLUMN tipo_operacion ENUM('pago', 'reactivacion') NOT NULL DEFAULT 'pago' AFTER monto_recibido,
    ADD COLUMN bitacora_suspension_id INT DEFAULT NULL AFTER tipo_operacion,
    ADD COLUMN suspension_fecha_fin_anterior DATETIME DEFAULT NULL,
    ADD COLUMN suspension_dias_compensados_anterior INT DEFAULT NULL,
    ADD COLUMN suspension_monto_ajuste_anterior DECIMAL(10, 2) DEFAULT NULL,
    ADD COLUMN suspension_observaciones_anteriores TEXT NULL,
    ADD KEY idx_operaciones_pago_suspension (bitacora_suspension_id),
    ADD CONSTRAINT fk_operaciones_pago_suspension
        FOREIGN KEY (bitacora_suspension_id)
        REFERENCES bitacora_servicio (id)
        ON DELETE RESTRICT;
