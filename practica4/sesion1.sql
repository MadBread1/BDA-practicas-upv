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










-- EJERCICIO 4

-- Cread el procedimiento que dé de alta un jugador en un equipo garantizando las
-- restricciones:
-- RG3 Un participante puede ser staff y jugador solo si es del mismo equipo.
-- RG4 Todo jugador es un participante de sexo masculino cuyo país de nacimiento
-- coincide con el país de su equipo.
-- La cabecera del procedimiento debe ser:
-- alta_jugador(p_id, p_nombre, p_fecha_nac, p_codeq, p_dorsal,
-- p_altura, p_codpos)
-- El procedimiento debe seguir estos pasos, para asegurarse de que inserta solo
-- información correcta:

CREATE OR REPLACE PROCEDURE alta_jugador(p_id IN PARTICIPANTE.id%TYPE, 
                                         p_nombre IN PARTICIPANTE.nombre%TYPE, 
                                         p_fecha_nac IN PARTICIPANTE.fecha_nac%TYPE, 
                                         p_codeq IN EQUIPO.codeq%TYPE, 
                                         p_dorsal IN JUGADOR.dorsal%TYPE, 
                                         p_altura IN JUGADOR.altura%TYPE, 
                                         p_codpos IN JUGADOR.codpos%TYPE)

IS
  v_pais     PAIS.codpais%TYPE;
  v_cont     NUMBER;
  v_sexo     PARTICIPANTE.sexo%TYPE;
  v_pais_nac PARTICIPANTE.pais_nac%TYPE;
BEGIN
  -- 1. pais del equipo (bloque interno para controlar que el equipo exista)
  BEGIN
    SELECT codpais INTO v_pais
    FROM   EQUIPO
    WHERE  codeq = p_codeq;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20120, 'No existe el equipo ' || p_codeq);
  END;

  -- 2. ya es jugador de algun equipo
  SELECT COUNT(*) INTO v_cont
  FROM   JUGADOR
  WHERE  id = p_id;

  IF v_cont > 0 THEN
    RAISE_APPLICATION_ERROR(-20122, 'El participante ' || p_id || ' ya es jugador de un equipo');
  END IF;

  -- 3. RG3: es staff de otro equipo
  SELECT COUNT(*) INTO v_cont
  FROM   STAFF
  WHERE  id = p_id
  AND    codeq <> p_codeq;

  IF v_cont > 0 THEN
    RAISE_APPLICATION_ERROR(-20123, 'El participante ' || p_id || ' es staff de otro equipo, no puede ser jugador de ' || p_codeq);
  END IF;

  -- 4. dorsal ocupado en el equipo
  SELECT COUNT(*) INTO v_cont
  FROM   JUGADOR
  WHERE  codeq = p_codeq
  AND    dorsal = p_dorsal;

  IF v_cont > 0 THEN
    RAISE_APPLICATION_ERROR(-20124, 'El dorsal ' || p_dorsal || ' ya lo usa otro jugador de ' || p_codeq || ' y no puede repetirse');
  END IF;

  -- 5. datos del jugador
  IF p_dorsal IS NULL THEN
    RAISE_APPLICATION_ERROR(-20125, 'El dorsal es obligatorio');
  END IF;

  IF p_dorsal >= 100 THEN
    RAISE_APPLICATION_ERROR(-20125, 'El dorsal debe ser menor que 100');
  END IF;

  IF p_altura >= 3 THEN
    RAISE_APPLICATION_ERROR(-20126, 'La altura debe ser menor de 3 metros');
  END IF;

  IF p_altura <= 0 THEN
    RAISE_APPLICATION_ERROR(-20126, 'La altura debe ser mayor que 0');
  END IF;

  IF p_codpos IS NULL THEN
    RAISE_APPLICATION_ERROR(-20127, 'La posicion es obligatoria');
  END IF;

  SELECT COUNT(*) INTO v_cont
  FROM   POSICION
  WHERE  codpos = p_codpos;

  IF v_cont = 0 THEN
    RAISE_APPLICATION_ERROR(-20127, 'La posicion ' || p_codpos || ' no existe');
  END IF;

  -- 6. RG4: si el participante existe se comprueba, si no se inserta
  BEGIN
    SELECT sexo, pais_nac INTO v_sexo, v_pais_nac
    FROM   PARTICIPANTE
    WHERE  id = p_id;

    IF v_sexo <> 'masculino' OR v_pais_nac IS NULL OR v_pais_nac <> v_pais THEN
      RAISE_APPLICATION_ERROR(-20121, 'El participante ' || p_id || ' debe ser masculino y nacido en el pais del equipo (' || v_pais || ')');
    END IF;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      INSERT INTO PARTICIPANTE (id, nombre, fecha_nac, pais_nac, sexo)
      VALUES (p_id, p_nombre, p_fecha_nac, v_pais, 'masculino');
  END;

  -- 7. si no ha saltado ningun error, se inserta el jugador
  INSERT INTO JUGADOR (id, dorsal, codeq, altura, codpos)
  VALUES (p_id, p_dorsal, p_codeq, p_altura, p_codpos);

  -- sin COMMIT, igual que en el ejercicio 3
END;
/


-- Casos de prueba (los que van bien no se deshacen, el ejercicio 5 los usa)

-- Correcto: se crean el participante y el jugador
EXECUTE alta_jugador('ESP00013', 'Sergio Llull', TO_DATE('15/11/1987','DD/MM/YYYY'), 'ESP', 8, 1.90, 'BAS');

-- ORA-20124 (el dorsal 7 es de ESP00004)
EXECUTE alta_jugador('ESP00014', 'Sergio Llull', TO_DATE('15/11/1987','DD/MM/YYYY'), 'ESP', 7, 1.90, 'BAS');

-- ORA-20121 (ESP00002 es femenino)
EXECUTE alta_jugador('ESP00002', 'Marta Gil', TO_DATE('20/02/1980','DD/MM/YYYY'), 'ESP', 50, 1.90, 'BAS');

-- ORA-20122 (ESP00004 ya es jugador)
EXECUTE alta_jugador('ESP00004', 'Ferran Bassas', TO_DATE('12/02/1992','DD/MM/YYYY'), 'ESP', 50, 1.90, 'BAS');

-- ORA-20123 (USA00099 es staff de ESP)
EXECUTE alta_jugador('USA00099', 'John Smith', TO_DATE('01/01/1990','DD/MM/YYYY'), 'USA', 50, 1.90, 'BAS');

-- Correcto: ESP00001 es staff y jugador del mismo equipo
EXECUTE alta_jugador('ESP00001', 'Entrenador ESP', TO_DATE('01/01/1970','DD/MM/YYYY'), 'ESP', 50, 1.90, 'BAS');

-- ORA-20120 (FRA no existe)
EXECUTE alta_jugador('ESP00015', 'Pau Prueba', TO_DATE('01/01/2000','DD/MM/YYYY'), 'FRA', 60, 1.90, 'BAS');

-- ORA-20125 (el dorsal debe ser menor que 100)
EXECUTE alta_jugador('ESP00015', 'Pau Prueba', TO_DATE('01/01/2000','DD/MM/YYYY'), 'ESP', 100, 1.90, 'BAS');

-- ORA-20125 (el dorsal es obligatorio)
EXECUTE alta_jugador('ESP00015', 'Pau Prueba', TO_DATE('01/01/2000','DD/MM/YYYY'), 'ESP', NULL, 1.90, 'BAS');

-- ORA-20126 (altura de 3 metros o mas)
EXECUTE alta_jugador('ESP00015', 'Pau Prueba', TO_DATE('01/01/2000','DD/MM/YYYY'), 'ESP', 60, 3.10, 'BAS');

-- ORA-20126 (la altura debe ser mayor que 0)
EXECUTE alta_jugador('ESP00015', 'Pau Prueba', TO_DATE('01/01/2000','DD/MM/YYYY'), 'ESP', 60, 0, 'BAS');

-- ORA-20127 (la posicion XXX no existe)
EXECUTE alta_jugador('ESP00015', 'Pau Prueba', TO_DATE('01/01/2000','DD/MM/YYYY'), 'ESP', 60, 1.90, 'XXX');

-- ORA-20127 (la posicion es obligatoria)
EXECUTE alta_jugador('ESP00015', 'Pau Prueba', TO_DATE('01/01/2000','DD/MM/YYYY'), 'ESP', 60, 1.90, NULL);

EXECUTE listar_equipo ('ESP');
COMMIT;


-- 1. Este procedimiento solo garantiza RG3 y RG4 si todo el mundo da de alta a los
-- jugadores a través de él. ¿Qué permisos daríais sobre los elementos de la BD a
-- vuestro compañero/a para obligarle a usarlo?
-- Respuesta: no le daria INSERT (ni UPDATE) sobre JUGADOR ni PARTICIPANTE, solo SELECT si necesita consultar,
-- y le daria EXECUTE sobre el procedimiento. El procedimiento se ejecuta con los permisos de su dueño
-- (nosotros), asi que puede insertar aunque el compañero no tenga permiso directo sobre las tablas.
-- GRANT EXECUTE ON alta_jugador TO usuario_companero;
-- GRANT SELECT ON JUGADOR TO usuario_companero;
-- GRANT SELECT ON PARTICIPANTE TO usuario_companero;


