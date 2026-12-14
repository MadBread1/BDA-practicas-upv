-- SELECT table_name FROM user_tables;

SET SERVEROUTPUT ON;




-- EJERCICIO 1
CREATE OR REPLACE PROCEDURE listar_equipo (p_codeq IN EQUIPO.codeq%TYPE)
IS
  v_pais PAIS.nombre%TYPE;
BEGIN
  -- SELECT ... INTO debe devolver exactamente una fila
  SELECT p.nombre INTO v_pais
  FROM   EQUIPO e JOIN PAIS p ON p.codpais = e.codpais
  WHERE  e.codeq = p_codeq;

  DBMS_OUTPUT.PUT_LINE('Equipo ' || p_codeq || ' (' || v_pais || ')');

  FOR r IN (SELECT j.dorsal, pa.nombre, j.codpos, j.altura
            FROM   JUGADOR j
                   JOIN PARTICIPANTE pa ON pa.id = j.id
            WHERE  j.codeq = p_codeq
            ORDER  BY j.dorsal)
  LOOP
    DBMS_OUTPUT.PUT_LINE(LPAD(r.dorsal, 3) || ' ' || RPAD(r.nombre,
25)|| r.codpos || ' ' || TO_CHAR(r.altura, '0.00'));
  END LOOP;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20100, 'No existe el equipo ' || p_codeq);
END;
/

EXECUTE listar_equipo ('ESP');
EXECUTE listar_equipo ('USA');
EXECUTE listar_equipo ('FRA');


-- ¿Qué ocurre con 'FRA' y qué parte del código lo gestiona?
Select * from equipo ;
-- El equipo FRA no existe, asi que el SELECT ... INTO no devuelve ninguna fila y salta la excepcion NO_DATA_FOUND.
-- La gestiona el bloque EXCEPTION (WHEN NO_DATA_FOUND), que lanza RAISE_APPLICATION_ERROR(-20100, 'No existe el equipo FRA').
-- No se borra nada, el procedimiento solo consulta.



-- Modificadlo para que, tras los jugadores, muestre el staff técnico con la
-- descripción de su posición. Pista: descripcion es CHAR(100); usad RTRIM para
-- quitar los espacios finales.

CREATE OR REPLACE PROCEDURE listar_equipo (p_codeq IN EQUIPO.codeq%TYPE)
IS
  v_pais PAIS.nombre%TYPE;
BEGIN
  -- SELECT ... INTO debe devolver exactamente una fila
  SELECT p.nombre INTO v_pais
  FROM   EQUIPO e JOIN PAIS p ON p.codpais = e.codpais
  WHERE  e.codeq = p_codeq;

  DBMS_OUTPUT.PUT_LINE('Equipo ' || p_codeq || ' (' || v_pais || ')');

  FOR r IN (SELECT j.dorsal, pa.nombre, j.codpos, j.altura
            FROM   JUGADOR j
                   JOIN PARTICIPANTE pa ON pa.id = j.id
            WHERE  j.codeq = p_codeq
            ORDER  BY j.dorsal)
  LOOP
    DBMS_OUTPUT.PUT_LINE(LPAD(r.dorsal, 3) || ' ' || RPAD(r.nombre, 25)|| r.codpos || ' ' || TO_CHAR(r.altura, '0.00'));
  END LOOP;

  DBMS_OUTPUT.PUT_LINE('Staff:');

  FOR st IN (SELECT pa.nombre, RTRIM(pos.descripcion) AS descripcion
             FROM   STAFF s
                    JOIN PARTICIPANTE pa ON pa.id = s.id
                    JOIN POSICION pos ON pos.codpos = s.codpos
             WHERE  s.codeq = p_codeq
             ORDER  BY pa.nombre)
  LOOP
    DBMS_OUTPUT.PUT_LINE(RPAD(st.nombre, 28) || st.descripcion);
  END LOOP;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20100, 'No existe el equipo ' || p_codeq);
END;
/

EXECUTE listar_equipo ('ESP');
EXECUTE listar_equipo ('USA');

select * from equipo ;







-- EJERCICIO 2

-- Cread la función num_jugadores(p_codeq) que devuelva el número de
-- jugadores de un equipo (0 si no tiene ninguno o el equipo no existe).

CREATE OR REPLACE FUNCTION num_jugadores(p_codeq IN EQUIPO.codeq%TYPE)
RETURN NUMBER 
IS
    v_total NUMBER;
BEGIN
    SELECT COUNT(*)
    INTO v_total
    FROM JUGADOR
    WHERE codeq = p_codeq;
    RETURN v_total;
END;
/

-- Cread la función edad(p_fecha_nac DATE) que devuelva la edad en años
-- cumplidos a día de hoy. Pista: TRUNC(MONTHS_BETWEEN(SYSDATE, p_fecha_nac) / 12).

CREATE OR REPLACE FUNCTION edad(p_fecha_nac IN DATE)
RETURN NUMBER 
IS
BEGIN
    IF p_fecha_nac IS NULL THEN
        RETURN NULL;
    END IF; 

    RETURN TRUNC(MONTHS_BETWEEN(SYSDATE, p_fecha_nac) / 12);      
END;
/


-- Usad las dos funciones en una consulta que muestre, para cada equipo, su código,
-- su número de jugadores y la edad media de sus jugadores redondeada a un decimal
SELECT e.codeq,
       num_jugadores(e.codeq) AS num_jugadores,
       ROUND(AVG(edad(pa.fecha_nac)), 1) AS edad_media
FROM   EQUIPO e
       LEFT JOIN JUGADOR j ON j.codeq = e.codeq
       LEFT JOIN PARTICIPANTE pa ON pa.id = j.id
GROUP  BY e.codeq
ORDER  BY e.codeq;

-- Pregunta: ¿qué diferencia hay entre un procedimiento con un parámetro OUT y una
-- función? ¿Podríais usar listar_equipo dentro de un SELECT? ¿Por qué?








-- EJERCICIO 3

-- Cread el procedimiento registrar_resultado(p_fase, p_local,
-- p_visitante, p_puntloc, p_puntvis) que anote la puntuación de un partido
-- del cuadro, actualizando la fila correspondiente. Debe rechazar la operación con
-- RAISE_APPLICATION_ERROR en estos casos:
-- Código Caso
-- -20110 Alguna puntuación es nula o negativa.
-- -20111 Empate: en baloncesto no existe el empate.
-- -20112 El partido no existe en el cuadro. Pista: haced el UPDATE y consultad
-- SQL%ROWCOUNT.
-- El procedimiento no debe hacer COMMIT: confirmar o deshacer es decisión de quien
-- lo llama.
-- Realizar los siguientes casos de prueba y comprobar el resultado. Tras cada caso,
-- ejecutad ROLLBACK:
-- Llamada Resultado esperado
-- registrar_resultado(1, 'ESP', 'USA', 85,
-- 80)
-- Correcto
-- registrar_resultado(1, 'ESP', 'USA', 80,
-- 80)
-- ORA-20111
-- registrar_resultado(1, 'ESP', 'USA', -5,
-- 80)
-- ORA-20110
-- registrar_resultado(1, 'USA', 'ESP', 85,
-- 80)
-- ORA-20112 (el local es ESP)


CREATE OR REPLACE PROCEDURE registrar_resultado (p_fase      IN CUADRO.fase%TYPE,
                                                 p_local     IN CUADRO.local%TYPE,
                                                 p_visitante IN CUADRO.visitante%TYPE,
                                                 p_puntloc   IN CUADRO.puntloc%TYPE,
                                                 p_puntvis   IN CUADRO.puntvis%TYPE)
IS
BEGIN
  -- primero se comprueban las puntuaciones, antes de tocar la tabla
  IF p_puntloc IS NULL OR p_puntvis IS NULL OR p_puntloc < 0 OR p_puntvis < 0 THEN
    RAISE_APPLICATION_ERROR(-20110, 'Alguna puntuacion es nula o negativa');
  END IF;

  IF p_puntloc = p_puntvis THEN
    RAISE_APPLICATION_ERROR(-20111, 'En baloncesto no existe el empate');
  END IF;

  UPDATE CUADRO
  SET    puntloc = p_puntloc,
         puntvis = p_puntvis
  WHERE  fase = p_fase
  AND    local = p_local
  AND    visitante = p_visitante;

  IF SQL%ROWCOUNT = 0 THEN
    RAISE_APPLICATION_ERROR(-20112, 'No existe el partido ' || p_local || '-' || p_visitante || ' en la fase ' || p_fase);
  END IF;

END;
/


-- Casos de prueba (ROLLBACK despues de cada uno)
EXECUTE registrar_resultado(1, 'ESP', 'USA', 85, 80);
select * from cuadro;
ROLLBACK;

EXECUTE registrar_resultado(1, 'ESP', 'USA', 80, 80);
ROLLBACK;

EXECUTE registrar_resultado(1, 'ESP', 'USA', -5, 80);
ROLLBACK;

EXECUTE registrar_resultado(1, 'USA', 'ESP', 85, 80);
ROLLBACK;


-- 1. ¿Por qué es mejor que el procedimiento no haga COMMIT? Pensad en un
-- procedimiento que llame a registrar_resultado varias veces.
-- Respuesta: si hiciera COMMIT, cada llamada se confirmaria por separado. Si un procedimiento registra
-- varios resultados y falla uno a mitad, los anteriores ya estarian confirmados y no se podrian deshacer
-- con ROLLBACK, quedando la BD a medias. Sin COMMIT, quien llama decide si confirma todo o deshace todo,
-- asi la operacion completa es una sola transaccion (atomica).

-- 2. Alguna de estas comprobaciones podría haberse declarado como restricción
-- CHECK en CUADRO. ¿Cuáles? ¿Qué ventaja tendría?
-- Respuesta: la de puntuaciones negativas (CHECK (puntloc >= 0 AND puntvis >= 0)) y la del empate
-- (CHECK (puntloc <> puntvis)). La de nulos no, porque los partidos que aun no se han jugado tienen las
-- puntuaciones a NULL. La de que el partido exista tampoco, no es una restriccion sobre una fila.
-- Ventaja: el CHECK lo comprueba Oracle siempre, en cualquier INSERT o UPDATE sobre CUADRO, aunque no se
-- use el procedimiento. Con el procedimiento solo se comprueba si se modifica a traves de el.





