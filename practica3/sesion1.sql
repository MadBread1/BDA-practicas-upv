--- EJERCICIO 3

-- ¿Qué significa el asterisco rojo delante de un atributo?
-- Respuesta: el atributo es NOT NULL.

-- ¿Qué significa la P, la F o la U delante de un atributo?
-- Respuesta: P = clave primaria, F = clave ajena, U = restricción de unicidad.

-- ¿Qué significan las líneas que conectan las tablas? ¿Continua/discontinua? ¿Con una pata o varias patas?
-- Respuesta: cada línea es una clave ajena. Discontinua = la CA admite nulos (mín. 0), continua = la CA es NOT NULL (mín. 1). Varias patas = cardinalidad máxima muchos, una pata = máximo 1 (CA única).




--- EJERCICIO 4

--- A

/*Inicio implícito de transacción*/
INSERT INTO profesor (cod_pro, nombre) VALUES ('JR', 'Juan Ruiz');
INSERT INTO profesor (cod_pro, nombre) VALUES ('JR', 'Javier Pérez');
COMMIT;


select * from profesor;
--- Esta transacción viola la restricción de clave primaria para la tabla Profesor. ¿Qué filas se han insertado?
--- ¿En qué modo se ha comprobado la restricción de clave primaria de la tabla Profesor?
--- Respuesta: La primera fila se ha insertado correctamente, la segunda no se ha insertado debido a la violación de la restricción de CP. La restricción de CP se ha comprobado en modo IMMEDIATE, lo que significa que se verifica en el momento de la inserción de cada fila.




--- B

/*Inicio implícito de transacción*/
SET CONSTRAINT cp_prof DEFERRED;
INSERT INTO profesor (cod_pro, nombre) VALUES ('PG', 'Pepa Gómez');
INSERT INTO profesor (cod_pro, nombre) VALUES ('PG', 'Paca Gutiérrez');
COMMIT;

-- Esta transacción viola la restricción de clave primaria para la tabla Profesor. ¿Qué filas se han insertado?
-- ¿En qué modo se ha comprobado la restricción de clave primaria de la tabla Profesor? Después la
-- ejecución de esta transacción, ¿en qué modo se comprobará la restricción de clave primaria de la tabla
-- Profesor?

-- Respuesta: Ninguna fila se ha insertado debido a la violación de la restricción de CP. La restricción de CP se ha comprobado en modo DEFERRED, lo que significa que se verifica al final de la transacción, en el momento del COMMIT. Después de la ejecución de esta transacción, la restricción de CP de la tabla Profesor volverá a comprobarse en modo IMMEDIATE por defecto.

-- 1 row inserted.
-- Error starting at line : 4 in command -
-- COMMIT
-- Error report -
-- ORA-02091: transaction rolled back
-- ORA-00001: unique constraint (SODNOKL.CP_PROF) violated




--- C

-- Asegúrate de que la tabla Profesor se queda en el mismo estado que estaba antes de comenzar este
-- ejercicio, para ello borra las filas que sea necesario.

DELETE FROM profesor
WHERE cod_pro = 'JR' AND nombre = 'Juan Ruiz';
COMMIT;

select * from profesor;






--- EJERCICIO 5

--- A

UPDATE profesor SET cod_pro='JCR' WHERE cod_pro='JCC';
UPDATE docencia SET cod_pro='JCR' WHERE cod_pro='JCC';
COMMIT;

-- ¿Qué respuesta te da el SGBD? Si lees la ventana de salida del script, verás que indica que se han violado
-- dos restricciones de integridad. En primer lugar, indica que no puede cambiar la clave primaria de
-- profesor porque hay una tupla en docencia que le apunta. En segundo lugar, indica que no puede cambiar
-- el valor en docencia porque no hay una tupla con la clave primaria ‘JCC’. ¿por qué sucede esto si está
-- dentro de una transacción?

-- Respuesta:  porque la restricción de integridad referencial se comprueba en modo IMMEDIATE, se verifica en el momento de la actualización de cada fila. Al intentar actualizar la CP de profesor, se viola la restricción de integridad referencial porque hay una tupla en docencia que hace referencia a esa CP. Al intentar actualizar la tupla en docencia, se viola la restricción de integridad referencial porque no hay una tupla con CP 'JCC' en profesor.


-- Observa el script de creación de las restricciones de integridad de la clave ajena sobre la columna
-- cod_pro en la tabla Docencia:
-- cod_pro CHAR(5) NOT NULL CONSTRAINT ca_doc_prof REFERENCES profesor(cod_pro)
-- DEFERRABLE INITIALLY IMMEDIATE
-- La restricción ca_doc_prof se creó con modo de comprobación inmediato, por lo que en cuanto se
-- ejecuta el update, se comprueba si ca_doc_prof se viola o no, en lugar de esperar al final de la
-- transacción. Ninguna de las dos operaciones se puede realizar porque las dos violan la integridad
-- referencial y daría lo mismo si cambiáramos su orden de ejecución.



--- B
SET CONSTRAINT ca_doc_prof DEFERRED;
UPDATE profesor SET cod_pro='JCR' WHERE cod_pro='JCC';
UPDATE docencia SET cod_pro='JCR' WHERE cod_pro='JCC';
COMMIT;

--- ¿Qué respuesta te da el SGBD? ¿Se ha realizado la modificación?

-- 1 row updated.
-- 2 rows updated.
-- Commit complete.
-- Respuesta: se ha realizado la modificación correctamente. La restricción de integridad referencial se ha comprobado en modo DEFERRED,  se verifica al final de la transacción, en el momento del COMMIT. Por lo tanto, 2 actualizaciones no violan la integridad referencial.





--- EJERCICIO 6

--- E

-- t0 (Sesión 1)
SELECT COUNT(*) FROM profesor;

-- t2 (Sesión 1)
INSERT INTO profesor (cod_pro, nombre) VALUES ('O', 'Aleksey');
-- t3 (Sesión 1)
SELECT COUNT(*) FROM profesor;
-- t4 (Sesión 2)
SELECT COUNT(*) FROM profesor;
-- t5 (Sesión 1)
COMMIT;
-- t6 (Sesión 2)
SELECT COUNT(*) FROM profesor;
-- t7 (Sesión 2)
INSERT INTO profesor (cod_pro, nombre) VALUES ('S', 'Serafim');
-- t8 (Sesión 2)
SELECT COUNT(*) FROM profesor;
-- t9 (Sesión 2)
ROLLBACK;
-- t10 (Sesión 1)
SELECT COUNT(*) FROM profesor;
-- t11 (Sesión 2)
SELECT COUNT(*) FROM profesor;

-- t1 (Sesión 2)
SELECT COUNT(*) FROM profesor;

-- t0: 5, t1: 5, t3: 6, t4: 5, t6: 6, t8: 7, t10: 6, t11: 6

-- ¿Cómo se interpretan los resultados de las sucesivas operaciones de consulta de las dos transacciones?
-- Respuesta: cada transacción ve sus propios cambios, pero no los cambios sin confirmar de la otra. La Sesión 2 solo ve el nuevo profesor después del COMMIT de la Sesión 1.

-- ¿Y el resultado de la consulta posterior a la finalización de la transacción en ambas sesiones?
-- Respuesta: las dos sesiones ven 6 profesores: queda la inserción confirmada (COMMIT) y desaparece la anulada (ROLLBACK).





--- EJERCICIO 7

--- A
SELECT * FROM profesor;
INSERT INTO profesor (cod_pro, nombre) VALUES ('XX', 'Ana');
SELECT * FROM profesor;
COMMIT;

--- B
SELECT * FROM profesor WHERE cod_pro = 'XX';
-- Ana está en la BD

--- C
SELECT * FROM profesor;
DELETE FROM profesor WHERE cod_pro = 'XX' AND nombre = 'Ana';
SELECT * FROM profesor;

--- D
SELECT * FROM profesor WHERE cod_pro = 'XX';
-- Ana sigue en la base de datos: el borrado no estaba confirmado y se ha deshecho.

--- E
-- ¿Con las observaciones realizadas puedes afirmar que el sistema mantiene la propiedad de
-- persistencia de una transacción? ¿Por qué?
-- Respuesta: sí, los cambios confirmados con COMMIT se mantienen aunque falle el cliente, y los no confirmados se deshacen.

DELETE FROM profesor WHERE cod_pro = 'XX';
COMMIT;





--- EJERCICIO 8

-- t0 (Sesión 1)
UPDATE profesor SET telefono = '1111' WHERE cod_pro = 'MCG';
-- t1 (Sesión 2)
UPDATE profesor SET telefono = '2222' WHERE cod_pro = 'MCG';
-- (Sesión 1)
COMMIT;
-- (Sesión 2)
COMMIT;

-- ¿Qué sucede? (t1)
-- Respuesta: T2 se queda esperando porque T1 tiene bloqueada la fila.

-- Confirma la transacción T1. Observa lo que sucede en la transacción T2.
-- Respuesta: T1 libera el bloqueo y el UPDATE de T2 se ejecuta.

-- ¿Qué transacción ha tenido que esperar? ¿Cuándo se liberan los bloqueos?
-- Respuesta: ha esperado T2. Los bloqueos se liberan al hacer COMMIT o ROLLBACK.

UPDATE profesor SET telefono = '3234' WHERE cod_pro = 'MCG';
COMMIT;





--- EJERCICIO 9

-- t0 (Sesión 1)
UPDATE asignatura SET teoria = 5 WHERE cod_asg = 'BDA';
-- t1 (Sesión 2)
UPDATE profesor SET telefono = '5000' WHERE cod_pro = 'LMH';
-- t2 (Sesión 1)
UPDATE profesor SET nombre = 'Laura Mota Herranz' WHERE cod_pro = 'LMH';
-- t3 (Sesión 2)
UPDATE asignatura SET prac = 2 WHERE cod_asg = 'BDA';

-- ORA-00060: deadlock detected while waiting for resource

-- Respuesta: T1 espera a T2 y T2 espera a T1, así que hay un interbloqueo. Oracle lo detecta y aborta la operación de una de las transacciones.

-- (Sesión 2)
ROLLBACK;
-- (Sesión 1)
ROLLBACK;