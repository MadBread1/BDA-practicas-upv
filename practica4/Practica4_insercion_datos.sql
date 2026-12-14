-- =====================================================================
--  Bases de Datos - Grado en Inteligencia Artificial
--  Práctica 4: Programación en el servidor con PL/SQL
--  Datos de partida (los de la Práctica 2 más los que usa el boletín)
--  Esquema: campeonato de baloncesto masculino
--
--  Requisito previo: haber ejecutado Practica2_creacion_esquema.sql
--  (tablas vacías y claves ajenas DEFERRABLE INITIALLY IMMEDIATE).
--
--  ESTRATEGIA PARA RESPETAR TODAS LAS RESTRICCIONES
--  ------------------------------------------------
--  a) Restricciones de tabla (CP, UNI, VNN, CHECK, CAj): se insertan
--     primero las filas referenciadas y después las que las referencian
--     (PAIS -> EQUIPO/PARTICIPANTE -> STAFF/JUGADOR -> CUADRO).
--
--  b) Restricciones generales: Oracle no las comprueba, pero la BD no
--     debe quedar nunca en un estado CONFIRMADO que las viole. Como un
--     equipo no puede existir sin entrenador/a ni sin 9 jugadores, y un
--     jugador no puede existir sin su equipo, el equipo, su staff y sus
--     jugadores se insertan en UNA MISMA TRANSACCIÓN y solo se hace
--     COMMIT cuando el equipo está completo. Los estados intermedios no
--     son visibles para otros usuarios.
--
--  c) Dentro de cada transacción de equipo se difieren las claves
--     ajenas (SET CONSTRAINTS ALL DEFERRED): se comprueban al hacer
--     COMMIT. Si alguna fallase, Oracle deshace la transacción completa
--     y el equipo no queda a medias.
--
--  Transacciones del script:
--    T1. Catálogos independientes: PAIS, POSICION, SEDE, FASE.
--    T2. Equipo ESP completo (equipo + participantes + staff + jugadores).
--        Incluye USA00099, fisioterapeuta de ESP nacido en Estados Unidos,
--        que se usa en el caso de prueba de RG3 del ejercicio 4 (sesión 1).
--    T3. Equipo USA completo.
--    T4. Partido del cuadro (requiere que existan ambos equipos).
--
--  NOTA: el equipo 'FRA' NO existe a propósito. El boletín lo usa como
--  equipo inexistente en los casos de prueba de error.
--
--  Comprobaciones de las restricciones generales en ningún momento:
--    - Todos los jugadores son de sexo 'masculino' y su pais_nac coincide
--      con el codpais de su equipo (ESP -> ESP, USA -> USA).
--    - Staff y jugadores son conjuntos disjuntos (nadie es ambas cosas).
--    - Cada equipo tiene un ENT y 9 jugadores.
--    - Dorsales únicos dentro de cada equipo; rankings distintos (4 y 2).
-- =====================================================================

-- Formato de fechas explícito con TO_DATE para no depender de la
-- configuración NLS de la sesión.


-- =====================================================================
--  T1. CATÁLOGOS: PAÍSES, POSICIONES, SEDE Y FASE
--  No dependen de ninguna otra tabla ni afectan a restricciones
--  generales (un país puede existir sin equipo).
-- =====================================================================

-- PAIS
INSERT INTO PAIS (codpais, nombre) VALUES ('ESP', 'España');
INSERT INTO PAIS (codpais, nombre) VALUES ('USA', 'Estados Unidos');

-- POSICION
INSERT INTO POSICION (codpos, descripcion) VALUES ('ENT', 'Entrenador/a');
INSERT INTO POSICION (codpos, descripcion) VALUES ('AEN', 'Segundo entrenador/a (ayudante)');
INSERT INTO POSICION (codpos, descripcion) VALUES ('FIS', 'Fisioterapeuta');
INSERT INTO POSICION (codpos, descripcion) VALUES ('BAS', 'Base');
INSERT INTO POSICION (codpos, descripcion) VALUES ('ESC', 'Escolta');
INSERT INTO POSICION (codpos, descripcion) VALUES ('ALE', 'Alero');
INSERT INTO POSICION (codpos, descripcion) VALUES ('APV', 'Ala-pívot');
INSERT INTO POSICION (codpos, descripcion) VALUES ('PIV', 'Pívot');

-- SEDE
INSERT INTO SEDE (codse, nombre, ciudad, capacidad)
   VALUES ('PAB', 'Pabellón Fuente de San Luis', 'Valencia', 9500);

-- FASE
INSERT INTO FASE (codfase, descripcion) VALUES (1, 'Fase de grupos');

COMMIT;


-- =====================================================================
--  T2. EQUIPO ESPAÑA (ESP) COMPLETO
--  Equipo + participantes + staff (ENT, AEN, 2 x FIS) + 9 jugadores.
-- =====================================================================
SET CONSTRAINTS ALL DEFERRED;

-- EQUIPO
INSERT INTO EQUIPO (codeq, codpais, ranking, grupo) VALUES ('ESP', 'ESP', 4, 'A');

-- PARTICIPANTE (staff técnico)
INSERT INTO PARTICIPANTE (id, nombre, fecha_nac, pais_nac, sexo)
   VALUES ('ESP00001', 'Carlos Ruiz',  TO_DATE('12/05/1975','DD/MM/YYYY'), 'ESP', 'masculino');
INSERT INTO PARTICIPANTE (id, nombre, fecha_nac, pais_nac, sexo)
   VALUES ('ESP00002', 'Marta Gil',    TO_DATE('20/02/1980','DD/MM/YYYY'), 'ESP', 'femenino');
INSERT INTO PARTICIPANTE (id, nombre, fecha_nac, pais_nac, sexo)
   VALUES ('ESP00003', 'Laura Prieto', TO_DATE('03/09/1985','DD/MM/YYYY'), 'ESP', 'femenino');
-- Miembro del staff de ESP nacido en USA (caso de prueba de RG3, Práctica 4)
INSERT INTO PARTICIPANTE (id, nombre, fecha_nac, pais_nac, sexo)
   VALUES ('USA00099', 'John Smith',   TO_DATE('01/01/1990','DD/MM/YYYY'), 'USA', 'masculino');

-- PARTICIPANTE (jugadores: masculino y nacidos en ESP)
INSERT INTO PARTICIPANTE (id, nombre, fecha_nac, pais_nac, sexo)
   VALUES ('ESP00004', 'Ferrán Bassas',      TO_DATE('12/02/1992','DD/MM/YYYY'), 'ESP', 'masculino');
INSERT INTO PARTICIPANTE (id, nombre, fecha_nac, pais_nac, sexo)
   VALUES ('ESP00005', 'Álvaro Cárdenas',    TO_DATE('15/03/2003','DD/MM/YYYY'), 'ESP', 'masculino');
INSERT INTO PARTICIPANTE (id, nombre, fecha_nac, pais_nac, sexo)
   VALUES ('ESP00006', 'Mario Saint-Supéry', TO_DATE('08/01/2000','DD/MM/YYYY'), 'ESP', 'masculino');
INSERT INTO PARTICIPANTE (id, nombre, fecha_nac, pais_nac, sexo)
   VALUES ('ESP00007', 'Darío Brizuela',     TO_DATE('06/06/1997','DD/MM/YYYY'), 'ESP', 'masculino');
INSERT INTO PARTICIPANTE (id, nombre, fecha_nac, pais_nac, sexo)
   VALUES ('ESP00008', 'Jaime Fernández',    TO_DATE('20/01/1990','DD/MM/YYYY'), 'ESP', 'masculino');
INSERT INTO PARTICIPANTE (id, nombre, fecha_nac, pais_nac, sexo)
   VALUES ('ESP00009', 'Francis Alonso',     TO_DATE('18/05/1992','DD/MM/YYYY'), 'ESP', 'masculino');
INSERT INTO PARTICIPANTE (id, nombre, fecha_nac, pais_nac, sexo)
   VALUES ('ESP00010', 'Santi Yusta',        TO_DATE('09/11/1998','DD/MM/YYYY'), 'ESP', 'masculino');
INSERT INTO PARTICIPANTE (id, nombre, fecha_nac, pais_nac, sexo)
   VALUES ('ESP00011', 'Joel Parra',         TO_DATE('03/04/2001','DD/MM/YYYY'), 'ESP', 'masculino');
INSERT INTO PARTICIPANTE (id, nombre, fecha_nac, pais_nac, sexo)
   VALUES ('ESP00012', 'Willy Hernangómez',  TO_DATE('27/12/1994','DD/MM/YYYY'), 'ESP', 'masculino');

-- STAFF
INSERT INTO STAFF (id, codeq, codpos) VALUES ('ESP00001', 'ESP', 'ENT');
INSERT INTO STAFF (id, codeq, codpos) VALUES ('ESP00002', 'ESP', 'AEN');
INSERT INTO STAFF (id, codeq, codpos) VALUES ('ESP00003', 'ESP', 'FIS');
INSERT INTO STAFF (id, codeq, codpos) VALUES ('USA00099', 'ESP', 'FIS');

-- JUGADOR (9 jugadores, dorsales distintos)
INSERT INTO JUGADOR (id, dorsal, codeq, altura, codpos) VALUES ('ESP00004',  7, 'ESP', 1.90, 'BAS');
INSERT INTO JUGADOR (id, dorsal, codeq, altura, codpos) VALUES ('ESP00005', 23, 'ESP', 1.90, 'BAS');
INSERT INTO JUGADOR (id, dorsal, codeq, altura, codpos) VALUES ('ESP00006',  9, 'ESP', 1.93, 'BAS');
INSERT INTO JUGADOR (id, dorsal, codeq, altura, codpos) VALUES ('ESP00007', 32, 'ESP', 1.96, 'ESC');
INSERT INTO JUGADOR (id, dorsal, codeq, altura, codpos) VALUES ('ESP00008',  6, 'ESP', 1.96, 'ESC');
INSERT INTO JUGADOR (id, dorsal, codeq, altura, codpos) VALUES ('ESP00009', 22, 'ESP', 1.98, 'ESC');
INSERT INTO JUGADOR (id, dorsal, codeq, altura, codpos) VALUES ('ESP00010', 10, 'ESP', 2.01, 'ALE');
INSERT INTO JUGADOR (id, dorsal, codeq, altura, codpos) VALUES ('ESP00011', 17, 'ESP', 2.02, 'APV');
INSERT INTO JUGADOR (id, dorsal, codeq, altura, codpos) VALUES ('ESP00012', 14, 'ESP', 2.11, 'PIV');

-- El equipo ya cumple las restricciones generales: se confirma.
COMMIT;


-- =====================================================================
--  T3. EQUIPO ESTADOS UNIDOS (USA) COMPLETO
-- =====================================================================
SET CONSTRAINTS ALL DEFERRED;

-- EQUIPO
INSERT INTO EQUIPO (codeq, codpais, ranking, grupo) VALUES ('USA', 'USA', 2, 'A');

-- PARTICIPANTE (staff técnico)
INSERT INTO PARTICIPANTE (id, nombre, fecha_nac, pais_nac, sexo)
   VALUES ('USA00001', 'Michael Brown',  TO_DATE('14/03/1972','DD/MM/YYYY'), 'USA', 'masculino');
INSERT INTO PARTICIPANTE (id, nombre, fecha_nac, pais_nac, sexo)
   VALUES ('USA00002', 'Jennifer Lee',   TO_DATE('02/11/1978','DD/MM/YYYY'), 'USA', 'femenino');
INSERT INTO PARTICIPANTE (id, nombre, fecha_nac, pais_nac, sexo)
   VALUES ('USA00003', 'Robert Johnson', TO_DATE('19/06/1982','DD/MM/YYYY'), 'USA', 'masculino');

-- PARTICIPANTE (jugadores: masculino y nacidos en USA)
INSERT INTO PARTICIPANTE (id, nombre, fecha_nac, pais_nac, sexo)
   VALUES ('USA00004', 'Tim Frazier',       TO_DATE('29/03/1991','DD/MM/YYYY'), 'USA', 'masculino');
INSERT INTO PARTICIPANTE (id, nombre, fecha_nac, pais_nac, sexo)
   VALUES ('USA00005', 'Jalen Crutcher',    TO_DATE('14/05/2000','DD/MM/YYYY'), 'USA', 'masculino');
INSERT INTO PARTICIPANTE (id, nombre, fecha_nac, pais_nac, sexo)
   VALUES ('USA00006', 'Mark Armstrong',    TO_DATE('02/09/2004','DD/MM/YYYY'), 'USA', 'masculino');
INSERT INTO PARTICIPANTE (id, nombre, fecha_nac, pais_nac, sexo)
   VALUES ('USA00007', 'Buddy Boeheim',     TO_DATE('28/09/1999','DD/MM/YYYY'), 'USA', 'masculino');
INSERT INTO PARTICIPANTE (id, nombre, fecha_nac, pais_nac, sexo)
   VALUES ('USA00008', 'Eli Pemberton',     TO_DATE('10/11/1997','DD/MM/YYYY'), 'USA', 'masculino');
INSERT INTO PARTICIPANTE (id, nombre, fecha_nac, pais_nac, sexo)
   VALUES ('USA00009', 'Haywood Highsmith', TO_DATE('09/11/1997','DD/MM/YYYY'), 'USA', 'masculino');
INSERT INTO PARTICIPANTE (id, nombre, fecha_nac, pais_nac, sexo)
   VALUES ('USA00010', 'Pedro Bradshaw',    TO_DATE('15/06/1996','DD/MM/YYYY'), 'USA', 'masculino');
INSERT INTO PARTICIPANTE (id, nombre, fecha_nac, pais_nac, sexo)
   VALUES ('USA00011', 'Dillon Jones',      TO_DATE('03/02/2001','DD/MM/YYYY'), 'USA', 'masculino');
INSERT INTO PARTICIPANTE (id, nombre, fecha_nac, pais_nac, sexo)
   VALUES ('USA00012', 'Hunter Dickinson',  TO_DATE('25/11/2001','DD/MM/YYYY'), 'USA', 'masculino');

-- STAFF
INSERT INTO STAFF (id, codeq, codpos) VALUES ('USA00001', 'USA', 'ENT');
INSERT INTO STAFF (id, codeq, codpos) VALUES ('USA00002', 'USA', 'AEN');
INSERT INTO STAFF (id, codeq, codpos) VALUES ('USA00003', 'USA', 'FIS');

-- JUGADOR (9 jugadores, dorsales distintos)
INSERT INTO JUGADOR (id, dorsal, codeq, altura, codpos) VALUES ('USA00004',  1, 'USA', 1.83, 'BAS');
INSERT INTO JUGADOR (id, dorsal, codeq, altura, codpos) VALUES ('USA00005',  3, 'USA', 1.85, 'BAS');
INSERT INTO JUGADOR (id, dorsal, codeq, altura, codpos) VALUES ('USA00006',  2, 'USA', 1.85, 'BAS');
INSERT INTO JUGADOR (id, dorsal, codeq, altura, codpos) VALUES ('USA00007', 35, 'USA', 1.98, 'ESC');
INSERT INTO JUGADOR (id, dorsal, codeq, altura, codpos) VALUES ('USA00008', 24, 'USA', 1.93, 'ESC');
INSERT INTO JUGADOR (id, dorsal, codeq, altura, codpos) VALUES ('USA00009', 11, 'USA', 2.01, 'ALE');
INSERT INTO JUGADOR (id, dorsal, codeq, altura, codpos) VALUES ('USA00010', 21, 'USA', 2.03, 'ALE');
INSERT INTO JUGADOR (id, dorsal, codeq, altura, codpos) VALUES ('USA00011', 10, 'USA', 2.01, 'APV');
INSERT INTO JUGADOR (id, dorsal, codeq, altura, codpos) VALUES ('USA00012',  5, 'USA', 2.16, 'PIV');

COMMIT;


-- =====================================================================
--  T4. PARTIDO DEL CUADRO
--  Requiere FASE, SEDE y los dos equipos. Aún no se ha jugado, así que
--  las puntuaciones son nulas.
-- =====================================================================
INSERT INTO CUADRO (fase, local, visitante, puntloc, puntvis, codse, fecha_hora)
   VALUES (1, 'ESP', 'USA', NULL, NULL, 'PAB',
           TO_DATE('05/12/2026 18:00','DD/MM/YYYY HH24:MI'));

COMMIT;


-- =====================================================================
--  COMPROBACIÓN DE LAS RESTRICCIONES GENERALES
--  Cada consulta devuelve las filas que VIOLAN la restricción:
--  todas deben devolver 0 filas.
-- =====================================================================

-- RG1. Equipos sin ningún miembro del staff en la posición Entrenador/a
SELECT e.codeq
FROM   EQUIPO e
WHERE  NOT EXISTS (SELECT *
                   FROM   STAFF s
                   WHERE  s.codeq = e.codeq AND s.codpos = 'ENT');

-- RG2. Equipos con menos de 9 jugadores
SELECT e.codeq, COUNT(j.id) AS num_jugadores
FROM   EQUIPO e LEFT JOIN JUGADOR j ON j.codeq = e.codeq
GROUP  BY e.codeq
HAVING COUNT(j.id) < 9;

-- RG3. Participantes que son staff y jugador de equipos distintos
SELECT s.id, s.codeq AS equipo_staff, j.codeq AS equipo_jugador
FROM   STAFF s JOIN JUGADOR j ON j.id = s.id
WHERE  s.codeq <> j.codeq;

-- RG4. Jugadores que no son de sexo masculino o cuyo país de
--      nacimiento no coincide con el país de su equipo
SELECT j.id, p.sexo, p.pais_nac, e.codpais
FROM   JUGADOR j
       JOIN PARTICIPANTE p ON p.id = j.id
       JOIN EQUIPO e       ON e.codeq = j.codeq
WHERE  p.sexo <> 'masculino'
   OR  p.pais_nac IS NULL
   OR  p.pais_nac <> e.codpais;
