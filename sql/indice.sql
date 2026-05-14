NSERT INTO CLIENTS (company_name, tax_id, country, address, email, credit_limit, is_active, created_at)
VALUES ('AgroExport S.A.C.', '20601234567', 'Perú', 'Av. Industrial 456, Ica', 'ventas@agroexport.pe', 25000.00, 1, GETDATE());

-- 1.2 UPDATE (Actualizar límite de crédito y dirección)
UPDATE CLIENTS 
SET credit_limit = 30000.00, address = 'Panamericana Sur Km 300, Ica', updated_at = GETDATE()
WHERE tax_id = '20601234567';

-- 1.3 DELETE (Eliminación lógica - Recomendado en sistemas comerciales)
UPDATE CLIENTS 
SET is_active = 0, deleted_at = GETDATE()
WHERE tax_id = '20601234567';

-- INNER JOIN: Listar clientes que tienen un usuario creado en el sistema
SELECT C.company_name, U.username, U.last_login
FROM CLIENTS C
INNER JOIN USERS U ON C.client_id = U.client_id;

-- LEFT JOIN: Listar todos los clientes y sus pedidos 
SELECT C.company_name, O.order_code, O.order_date, O.status
FROM CLIENTS C
LEFT JOIN ORDERS O ON C.client_id = O.client_id;

-- FULL JOIN: Ver relación entre solicitudes de registro y clientes finales
SELECT R.company_name AS Solicitud, C.company_name AS Cliente_Real
FROM CLIENT_REQUESTS R
FULL JOIN CLIENTS C ON R.tax_id = C.tax_id;

-- INER JOIN--
--producto y categoria--
SELECT
    p.name AS product,
    c.name AS category
FROM PRODUCTS p
INNER JOIN CATEGORIES c
ON p.category_id = c.category_id;



-- =========================================
-- JOIN ENTRE PRODUCTOS E INVENTARIO


SELECT 
    p.product_id,
    p.name AS producto,
    p.variety AS variedad,
    p.caliber AS calibre,
    p.unit_measure AS unidad_medida,

    c.name AS categoria,

    i.total_stock_kg,
    i.reserved_stock_kg,
    i.available_stock_kg

FROM PRODUCTS p

INNER JOIN CATEGORIES c
    ON p.category_id = c.category_id

INNER JOIN CURRENT_INVENTORY i
    ON p.product_id = i.product_id;

-- =========================================================
-- 3. MÓDULO CRUD DE PROVEEDORES 
-- =========================================================

-- 2.1 CREATE (Insertar un nuevo proveedor)
INSERT INTO PROVIDERS (company_name, tax_id, product_type, is_active, created_at)
VALUES ('AgroExport S.A.C.', '20601234567', 'Frutas', 1, GETDATE());

-- 2.2 UPDATE (Actualizar tipo de producto)
UPDATE PROVIDERS 
SET product_type = 'Frutas Premium', updated_at = GETDATE()
WHERE tax_id = '20601234567';

-- 2.3 DELETE (Eliminación lógica)
UPDATE PROVIDERS SET is_active = 0, deleted_at = GETDATE() WHERE tax_id = '20601234567';

-- INNER JOIN: Proveedores y lotes
SELECT P.company_name, B.batch_code, B.available_quantity_kg
FROM PROVIDERS P
INNER JOIN BATCHES B ON P.provider_id = B.provider_id;

-- LEFT JOIN: Todos los proveedores y productos
SELECT P.company_name, PD.name AS Producto
FROM PROVIDERS P
LEFT JOIN BATCHES B ON P.provider_id = B.provider_id
LEFT JOIN PRODUCTS PD ON B.product_id = PD.product_id;

-- FULL JOIN: Proveedores e Inventario (¡Ya no dará error!)
SELECT P.company_name AS Proveedor, I.total_stock_kg AS Stock_Total
FROM PROVIDERS P
FULL JOIN CURRENT_INVENTORY I ON P.provider_id = I.inventory_id;

-- Verificación final
SELECT * FROM PROVIDERS;
GO

INSERT INTO PURCHASES (provider_id, order_code, total_amount, status, purchase_date)
VALUES (1, 'OC-001', 1750.00, 'Completado', GETDATE());
GO

-- Ahora el INSERT ya no fallará porque el purchase_id 1 ya existe
INSERT INTO PURCHASE_DETAILS (purchase_id, product_id, quantity_kg, unit_price)
VALUES (1, 2, 500.000, 3.50);
GO

-- =============================================
-- 1. PREPARACIÓN DE DATOS MAESTROS (Evita errores de FK)
-- =============================================
IF NOT EXISTS (SELECT 1 FROM CATEGORIES WHERE category_id = 1)
    INSERT INTO CATEGORIES (name, description, is_active) VALUES ('Frutas', 'Frutas frescas', 1);

IF NOT EXISTS (SELECT 1 FROM PROVIDERS WHERE provider_id = 1)
    INSERT INTO PROVIDERS (company_name, tax_id, is_active) VALUES ('Proveedor General', '10999999991', 1);

IF NOT EXISTS (SELECT 1 FROM PRODUCTS WHERE product_id = 2)
    INSERT INTO PRODUCTS (category_id, name, unit_measure, is_active) VALUES (1, 'Producto Base', 'KG', 1);
GO

-- =============================================
-- 2. TRANSACCIONAL: COMPRAS Y DETALLES (Corrigiendo el Error Unique)
-- =============================================
DECLARE @NewOrderCode NVARCHAR(50) = 'OC-' + CAST(ISNULL((SELECT MAX(purchase_id) + 1 FROM PURCHASES), 1) AS NVARCHAR);

-- Insertamos la cabecera con un código único dinámico (ej: OC-1, OC-2...)
INSERT INTO PURCHASES (provider_id, order_code, total_amount, status, purchase_date)
VALUES (1, @NewOrderCode, 1750.00, 'Completado', GETDATE());

-- Capturamos el ID generado
DECLARE @LastPurchaseID INT = SCOPE_IDENTITY();

-- Insertamos el detalle usando el ID real
INSERT INTO PURCHASE_DETAILS (purchase_id, product_id, quantity_kg, unit_price)
VALUES (@LastPurchaseID, 2, 500.000, 3.50);
GO

-- =============================================
-- 3. CRUD: PRODUCTOS
-- =============================================
-- CREATE
INSERT INTO PRODUCTS (category_id, name, variety, caliber, unit_measure, box_weight_kg, is_own_production, is_active, created_at)
VALUES (1, 'Mango', 'Kent', 'Grande', 'KG', 20.00, 1, 1, GETDATE());

DECLARE @CurrentProductID INT = SCOPE_IDENTITY();

-- UPDATE
UPDATE PRODUCTS
SET variety = 'Premium Kent', updated_at = GETDATE()
WHERE product_id = @CurrentProductID;

-- READ
SELECT product_id, name, variety, is_active FROM PRODUCTS WHERE product_id = @CurrentProductID;

-- DELETE (Lógico)
UPDATE PRODUCTS SET is_active = 0, deleted_at = GETDATE() WHERE product_id = @CurrentProductID;
GO

-- =============================================
-- 4. CRUD: DETALLES DE COMPRA
-- =============================================
DECLARE @CurrentDetailID INT = (SELECT MAX(detail_id) FROM PURCHASE_DETAILS);

-- UPDATE
IF @CurrentDetailID IS NOT NULL
BEGIN
    UPDATE PURCHASE_DETAILS 
    SET quantity_kg = 750.000 
    WHERE detail_id = @CurrentDetailID;

    -- READ con JOIN
    SELECT pd.detail_id, p.name AS Producto, pd.quantity_kg, pur.order_code
    FROM PURCHASE_DETAILS pd
    INNER JOIN PRODUCTS p ON pd.product_id = p.product_id
    INNER JOIN PURCHASES pur ON pd.purchase_id = pur.purchase_id
    WHERE pd.detail_id = @CurrentDetailID;

    -- DELETE (Físico - Opcional, según tu requerimiento)
    -- DELETE FROM PURCHASE_DETAILS WHERE detail_id = @CurrentDetailID;
END
GO

-- =========================================================
-- 1. MÓDULO CRUD DE PROVEEDORES (CORREGIDO)
-- =========================================================

-- IMPORTANTE: He añadido los guiones '--' para que no de error
-- INSERTAR PROVEEDOR
INSERT INTO PROVIDERS (company_name, tax_id, product_type, is_active, created_at)
VALUES ('AgroExport SAC', '20547896541', 'Frutas', 1, GETDATE());

-- Capturamos el ID dinámicamente para que el UPDATE y DELETE funcionen siempre
DECLARE @LastProvID INT = SCOPE_IDENTITY();

-- 2. LISTAR PROVEEDORES
SELECT * FROM PROVIDERS WHERE provider_id = @LastProvID;

-- 3. ACTUALIZAR PROVEEDOR (EDITAR)
UPDATE PROVIDERS
SET product_type = 'Frutas Premium',
    updated_at = GETDATE()
WHERE provider_id = @LastProvID;

-- 4. ELIMINADO LOGICO
UPDATE PROVIDERS
SET is_active = 0,
    deleted_at = GETDATE()
WHERE provider_id = @LastProvID;


-- =========================================
-- 2. CONSULTAS CON JOINS (REPORTES)
-- =========================================

-- INNER JOIN (Proveedores con Lotes)
SELECT
    P.company_name AS Provider,
    B.batch_code,
    B.harvest_date,
    B.available_quantity_kg
FROM PROVIDERS P
INNER JOIN BATCHES B
    ON P.provider_id = B.provider_id;

-- LEFT JOIN (Todos los proveedores y sus lotes)
SELECT
    P.company_name,
    ISNULL(B.batch_code, 'Sin Lotes') AS Lote
FROM PROVIDERS P
LEFT JOIN BATCHES B
    ON P.provider_id = B.provider_id;


-- =============================================
-- 3. VERIFICACIÓN FINAL DE TUS TABLAS
-- =============================================
SELECT * FROM CLIENTS;
SELECT * FROM USERS;
SELECT * FROM PROVIDERS;


DECLARE @i INT = 1;
WHILE @i <= 1000 BEGIN
    INSERT INTO CLIENTS (company_name, tax_id, country, is_active)
    VALUES ('Cliente de Prueba ' + CAST(@i AS VARCHAR), 'RUC'+CAST(@i AS VARCHAR), 'Perú', 1);
    SET @i = @i + 1;
END;

SELECT * FROM dbo.CLIENTS WHERE company_name = 'Cliente de Prueba 950';

CREATE INDEX idx_clients_name ON dbo.CLIENTS(company_name);

-- TRABAJO DE AUDITORÍA: REGISTRO DE CLIENTE + BITÁCORA
BEGIN TRANSACTION; -- Aquí le decimos a Azure: "Todo lo que sigue es un solo bloque"

BEGIN TRY
    -- 1. Insertamos el nuevo cliente en la tabla MAESTRA
    INSERT INTO dbo.CLIENTS (company_name, tax_id, country, address, email, credit_limit)
    VALUES ('Distribuidora Internacional SAC', '20889977661', 'Perú', 'Av. Las Gardenias 123', 'contacto@distinter.pe', 25000);

    -- Guardamos el ID que Azure acaba de generar para este cliente
    DECLARE @ID_CLIENTE INT = SCOPE_IDENTITY();

    -- 2. Insertamos el rastro en la tabla TRANSACCIONAL (AUDIT_LOG)
    INSERT INTO dbo.AUDIT_LOG (user_id, action, table_name, record_id, details)
    VALUES (1, 'INSERT', 'CLIENTS', @ID_CLIENTE, 'Registro de nuevo cliente mayorista realizado por Diego Centeno');

    -- Si llegamos aquí sin errores, guardamos los dos cambios permanentemente
    COMMIT TRANSACTION;
    PRINT 'ÉXITO: Cliente y Auditoría registrados correctamente.';

END TRY
BEGIN CATCH
    -- Si algo falló (ejemplo: RUC duplicado), Azure deshace todo automáticamente
    ROLLBACK TRANSACTION;
    PRINT 'ERROR: Se detectó un problema. No se guardó nada para mantener la limpieza de los datos.';
END CATCH

-- Mira el último cliente registrado
SELECT TOP 1 * FROM dbo.CLIENTS ORDER BY client_id DESC;

-- Mira el rastro en la auditoría
SELECT TOP 1 * FROM dbo.AUDIT_LOG ORDER BY log_id DESC;