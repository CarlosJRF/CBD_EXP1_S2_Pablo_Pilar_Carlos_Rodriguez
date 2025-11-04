/* ****************************
 * CASO 1: ANÁLISIS DE FACTURAS
 * ****************************/
SELECT
    NUMFACTURA AS "N° Factura",
    
    -- Formato de fecha "DD de Mes YYYY" (ej: 08 de Marzo 2024)
    TO_CHAR(FECHA, 'DD "de" ') || 
    INITCAP(TO_CHAR(FECHA, 'Month', 'NLS_DATE_LANGUAGE=SPANISH')) || 
    TO_CHAR(FECHA, ' YYYY') AS "Fecha Emisión",

    -- Formato RUT: AÑO (de la factura) + espacio + RUT (rellenado con 0 a 10 dígitos)
    TO_CHAR(FECHA, 'YYYY') || ' ' || LPAD(RUTCLIENTE, 10, '0') AS "RUT Cliente",

    -- Formatos monetarios: Redondeados, con signo $ y separador de miles
    TO_CHAR(ROUND(NETO, 0), '$999G999G999', 'NLS_NUMERIC_CHARACTERS=.,') AS "Monto Neto",
    TO_CHAR(ROUND(IVA, 0), '$999G999G999', 'NLS_NUMERIC_CHARACTERS=.,') AS "Monto Iva",
    TO_CHAR(ROUND(TOTAL, 0), '$999G999G999', 'NLS_NUMERIC_CHARACTERS=.,') AS "Total Factura",
    
    -- Lógica para "Categoría Monto" según el TOTAL 
    CASE 
        WHEN TOTAL <= 50000 THEN 'Bajo'
        WHEN TOTAL > 50000 AND TOTAL <= 100000 THEN 'Medio'
        WHEN TOTAL > 100000 THEN 'Alto'
    END AS "Categoría Monto",

    -- Lógica para "Forma de pago" según el CODIGO_FPAGO 
    CASE CODPAGO
        WHEN 1 THEN 'EFECTIVO'
        WHEN 2 THEN 'TARJETA DEBITO'
        WHEN 3 THEN 'TARJETA CREDITO'
        ELSE 'CHEQUE'
    END AS "Forma de pago"
FROM 
    FACTURA
WHERE
    -- Filtro dinámico: SOLO facturas del año anterior al actual 
    EXTRACT(YEAR FROM FECHA) = EXTRACT(YEAR FROM SYSDATE) - 1
ORDER BY
    -- Ordenamiento: Fecha (desc) y luego Monto Neto (desc) 
    FECHA DESC,
    NETO DESC;
    
/* ********************************
 * CASO 2: CLASIFICACIÓN DE CLIENTES
 * ********************************/
SELECT 
    
    LPAD(RUTCLIENTE, 13, '*') AS "RUT",
    
    -- Formato: "Nombre Apellido" con mayúscula inicial
    INITCAP(NOMBRE) AS "Cliente",
    
    -- Regla: Manejar nulos en FONO
    NVL(TO_CHAR(TELEFONO), 'Sin teléfono') AS "TELÉFONO",
    
    -- Regla: Manejar nulos en COMUNA (COD_COMUNA es numérico)
    NVL(TO_CHAR(CODCOMUNA), 'Sin comuna') AS "COMUNA",
    
    -- Campo directo
    ESTADO AS "ESTADO",
    
    
    CASE 
        -- Bueno: < 50%. Muestra (CREDITO - SALDO)
        WHEN (SALDO / CREDITO) < 0.50 THEN 
            'Bueno ( ' || TO_CHAR(ROUND(CREDITO - SALDO, 0), '$999G999G999', 'NLS_NUMERIC_CHARACTERS=.,') || ')'
        
        -- Regular: entre 50% y 80%. Muestra (SALDO)
        WHEN (SALDO / CREDITO) BETWEEN 0.50 AND 0.80 THEN 
            'Regular ( ' || TO_CHAR(ROUND(SALDO, 0), '$999G999G999', 'NLS_NUMERIC_CHARACTERS=.,') || ')'
        
        -- Crítico: > 80%
        WHEN (SALDO / CREDITO) > 0.80 THEN 
            'Crítico'
    END AS "Estado Crédito",
    
    NVL(
        UPPER(SUBSTR(MAIL, INSTR(MAIL, '@') + 1)), 
        'Correo no registrado'
    ) AS "Dominio Correo"
FROM 
    CLIENTE
WHERE
    ESTADO = 'A' 
    AND CREDITO > 0
ORDER BY
    NOMBRE ASC;
    
/* ****************************
 * CASO 3: STOCK DE PRODUCTOS
 * ****************************
 */
SELECT
    CODPRODUCTO AS "ID",
    DESCRIPCION AS "Descripción de Producto",
    
    -- Regla: Mostrar valor USD, con coma decimal y 'Sin registro' para nulos
    NVL(
        REPLACE(TO_CHAR(VALORCOMPRADOLAR), '.', ',') || ' USD', 
        'Sin registro'
    ) AS "Compra en USD",
    
    -- Regla: Convertir a CLP usando la variable, redondear y formatear
    NVL(
        TO_CHAR(ROUND(VALORCOMPRADOLAR * &TIPOCAMBIO_DOLAR, 0), '$999G999G999', 'NLS_NUMERIC_CHARACTERS=.,'), 
        'Sin registro'
    ) AS "USD convertido",
    
    -- Campo directo
    TOTALSTOCK AS "Stock",
    
    -- Regla: Alertas de stock de 4 niveles usando variables
    CASE
        WHEN TOTALSTOCK IS NULL THEN 'Sin datos'
        WHEN TOTALSTOCK < &&UMBRAL_BAJO THEN '¡ALERTA stock muy bajo!'
        WHEN TOTALSTOCK BETWEEN &&UMBRAL_BAJO AND &&UMBRAL_ALTO THEN '¡Reabastecer pronto!'
        WHEN TOTALSTOCK > &&UMBRAL_ALTO THEN 'OK'
    END AS "Alerta Stock",
    
    -- Regla: Descuento del 10% si el stock es > 80
    CASE
        WHEN TOTALSTOCK > 80 THEN 
            TO_CHAR(ROUND(VUNITARIO * 0.90, 0), '$999G999G999', 'NLS_NUMERIC_CHARACTERS=.,')
        ELSE 
            'N/A'
    END AS "Precio Oferta"
FROM
    PRODUCTO
WHERE
    -- Regla: Filtrar por 'zapato' y procedencia 'i'
    LOWER(DESCRIPCION) LIKE '%zapato%' 
    AND PROCEDENCIA = 'i'
ORDER BY
    -- Regla: Ordenar por ID descendente
    CODPRODUCTO DESC;