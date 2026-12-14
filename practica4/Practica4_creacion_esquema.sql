-- =====================================================================
--  Bases de Datos - Grado en Inteligencia Artificial
--  Práctica 2. Sesión 1: Creación de tablas
--  Esquema: campeonato de baloncesto masculino
--
--  Estructura del script (apartado 2.1 del enunciado):
--    1. CREATE TABLE de todas las tablas, solo con clave primaria y
--       restricciones de columna (NOT NULL, UNIQUE, CHECK), sin
--       ninguna clave ajena.
--    2. ALTER TABLE ... ADD CONSTRAINT ... FOREIGN KEY para todas las
--       claves ajenas, una vez creadas todas las tablas. Todas se
--       declaran DEFERRABLE INITIALLY IMMEDIATE: se comprueban al final
--       de cada sentencia, pero dentro de una transacción pueden
--       diferirse hasta el COMMIT con
--         SET CONSTRAINT <nombre> DEFERRED;   o
--         SET CONSTRAINTS ALL DEFERRED;
--    3. GRANT de consulta y manipulación al compañero/a de prácticas.
--
--  Notas sobre Oracle (UD3.3.2):
--    - Oracle solo admite ON DELETE CASCADE y ON DELETE SET NULL. El
--      borrado RESTRICTIVO es el comportamiento por defecto (no se
--      escribe cláusula ON DELETE).
--    - Oracle NO admite la cláusula ON UPDATE. Las directrices
--      "Actualización CASCADA" del esquema no pueden declararse; se
--      indican como comentario en cada clave ajena. Para conseguirlas
--      habría que recurrir a disparadores (UD3.3.3).
-- =====================================================================


-- ---------------------------------------------------------------------
--  0. (Opcional) Borrado previo de las tablas para poder relanzar el
--     script. CASCADE CONSTRAINTS elimina también las claves ajenas
--     que las referencian. Descomentar si se necesita.
-- ---------------------------------------------------------------------
 DROP TABLE cuadro       CASCADE CONSTRAINTS;
 DROP TABLE fase         CASCADE CONSTRAINTS;
 DROP TABLE sede         CASCADE CONSTRAINTS;
 DROP TABLE jugador      CASCADE CONSTRAINTS;
 DROP TABLE staff        CASCADE CONSTRAINTS;
 DROP TABLE posicion     CASCADE CONSTRAINTS;
 DROP TABLE participante CASCADE CONSTRAINTS;
 DROP TABLE equipo       CASCADE CONSTRAINTS;
 DROP TABLE pais         CASCADE CONSTRAINTS;


-- =====================================================================
--  1. CREACIÓN DE TABLAS (sin claves ajenas)
-- =====================================================================

-- PAIS (codpais, nombre)
--   CP: {codpais}   VNN: {nombre}   UNI: {nombre}
CREATE TABLE PAIS (
   codpais   CHAR(3)      CONSTRAINT PK_pais PRIMARY KEY,
   nombre    VARCHAR2(30) CONSTRAINT NN_pais_nombre NOT NULL
                          CONSTRAINT UN_pais_nombre UNIQUE
);

-- EQUIPO (codeq, codpais, ranking, grupo)
--   CP: {codeq}   VNN: {codpais}   UNI: {codpais}   UNI: {ranking}
--   COM: ranking < 200
CREATE TABLE EQUIPO (
   codeq     CHAR(3)      CONSTRAINT PK_equipo PRIMARY KEY,
   codpais   CHAR(3)      CONSTRAINT NN_equipo_codpais NOT NULL
                          CONSTRAINT UN_equipo_codpais UNIQUE,
   ranking   INTEGER      CONSTRAINT UN_equipo_ranking UNIQUE
                          CONSTRAINT CK_equipo_ranking CHECK (ranking < 200),
   grupo     CHAR(1)
);

-- PARTICIPANTE (id, nombre, fecha_nac, pais_nac, sexo)
--   CP: {id}   COM: sexo IN {masculino, femenino}
--   (Tabla dada como ejemplo en el enunciado.)
CREATE TABLE PARTICIPANTE (
   id        VARCHAR2(9)  CONSTRAINT PK_participante PRIMARY KEY,
   nombre    VARCHAR2(30),
   fecha_nac DATE,
   pais_nac  CHAR(3),
   sexo      CHAR(9)      CONSTRAINT CK_participante_sexo
                          CHECK (sexo IN ('masculino','femenino'))
);

-- POSICION (codpos, desc)
--   CP: {codpos}   VNN: {desc}
--   OJO: DESC es palabra reservada en Oracle (ORDER BY ... DESC), por
--   lo que no puede usarse sin comillas como nombre de columna. Se ha
--   renombrado a "descripcion".
CREATE TABLE POSICION (
   codpos      CHAR(3)    CONSTRAINT PK_posicion PRIMARY KEY,
   descripcion CHAR(100)  CONSTRAINT NN_posicion_desc NOT NULL
);

-- STAFF (id, codeq, codpos)
--   CP: {id}
CREATE TABLE STAFF (
   id        VARCHAR2(9)  CONSTRAINT PK_staff PRIMARY KEY,
   codeq     CHAR(3),
   codpos    CHAR(3)
);

-- JUGADOR (id, dorsal, codeq, altura, codpos)
--   CP: {id}   UNI: {codeq, dorsal}   VNN: {codeq, dorsal, codpos}
--   COM: dorsal < 100   COM: 0 < altura < 3
--   La unicidad se aplica a la combinación (id, codeq, dorsal), por lo
--   que se declara como restricción de tabla.
CREATE TABLE JUGADOR (
   id        VARCHAR2(9)  CONSTRAINT PK_jugador PRIMARY KEY,
   dorsal    INTEGER      CONSTRAINT NN_jugador_dorsal NOT NULL
                          CONSTRAINT CK_jugador_dorsal CHECK (dorsal < 100),
   codeq     CHAR(3)      CONSTRAINT NN_jugador_codeq NOT NULL,
   altura    NUMBER(3,2)  CONSTRAINT CK_jugador_altura
                          CHECK (altura > 0 AND altura < 3),
   codpos    CHAR(3)      CONSTRAINT NN_jugador_codpos NOT NULL,
   CONSTRAINT UN_jugador_id_eq_dorsal UNIQUE (codeq, dorsal)
);

-- SEDE (codse, nombre, ciudad, capacidad)
--   CP: {codse}
CREATE TABLE SEDE (
   codse     CHAR(3)      CONSTRAINT PK_sede PRIMARY KEY,
   nombre    CHAR(30),
   ciudad    CHAR(30),
   capacidad INTEGER
);

-- FASE (codfase, descripcion)
--   CP: {codfase}   VNN: {descripcion}
CREATE TABLE FASE (
   codfase     INTEGER       CONSTRAINT PK_fase PRIMARY KEY,
   descripcion VARCHAR2(150) CONSTRAINT NN_fase_desc NOT NULL
);

-- CUADRO (fase, local, visitante, puntvis, puntloc, codse, fecha_hora)
--   CP: {fase, local, visitante}
--   UNI: {codse, fecha_hora}       COM: local <> visitante
--   La CP, la unicidad y el CHECK afectan a varias columnas, así que
--   se declaran como restricciones de tabla.
CREATE TABLE CUADRO (
   fase       INTEGER,
   local      CHAR(3),
   visitante  CHAR(3),
   puntvis    INTEGER,
   puntloc    INTEGER,
   codse      CHAR(3),
   fecha_hora DATE,
   CONSTRAINT PK_cuadro PRIMARY KEY (fase, local, visitante),
   CONSTRAINT UN_cuadro_sede_fecha UNIQUE (codse, fecha_hora),
   CONSTRAINT CK_cuadro_loc_vis CHECK (local <> visitante)
);


-- =====================================================================
--  2. CLAVES AJENAS (ALTER TABLE, una vez creadas todas las tablas)
-- =====================================================================

-- EQUIPO.codpais -> PAIS     Borrado RESTRICTIVO (por defecto): no se
--   permite borrar un país si tiene equipos clasificados.
ALTER TABLE EQUIPO
   ADD CONSTRAINT FK_equipo_pais FOREIGN KEY (codpais) REFERENCES PAIS(codpais)
   DEFERRABLE INITIALLY IMMEDIATE;

-- PARTICIPANTE.pais_nac -> PAIS  (sentencia dada en el enunciado)
ALTER TABLE PARTICIPANTE
   ADD CONSTRAINT FK_participante_pais FOREIGN KEY (pais_nac) REFERENCES PAIS(codpais)
   DEFERRABLE INITIALLY IMMEDIATE;

-- STAFF.id -> PARTICIPANTE   Borrado CASCADA, Actualización CASCADA (*)
ALTER TABLE STAFF
   ADD CONSTRAINT FK_staff_participante FOREIGN KEY (id) REFERENCES PARTICIPANTE(id)
   ON DELETE CASCADE
   DEFERRABLE INITIALLY IMMEDIATE;

-- STAFF.codeq -> EQUIPO      Borrado A NULOS, Actualización CASCADA (*)
ALTER TABLE STAFF
   ADD CONSTRAINT FK_staff_equipo FOREIGN KEY (codeq) REFERENCES EQUIPO(codeq)
   ON DELETE SET NULL
   DEFERRABLE INITIALLY IMMEDIATE;

-- STAFF.codpos -> POSICION   Borrado A NULOS, Actualización CASCADA (*)
ALTER TABLE STAFF
   ADD CONSTRAINT FK_staff_posicion FOREIGN KEY (codpos) REFERENCES POSICION(codpos)
   ON DELETE SET NULL
   DEFERRABLE INITIALLY IMMEDIATE;

-- JUGADOR.id -> PARTICIPANTE Borrado CASCADA, Actualización CASCADA (*)
ALTER TABLE JUGADOR
   ADD CONSTRAINT FK_jugador_participante FOREIGN KEY (id) REFERENCES PARTICIPANTE(id)
   ON DELETE CASCADE
   DEFERRABLE INITIALLY IMMEDIATE;

-- JUGADOR.codeq -> EQUIPO    Borrado RESTRICTIVO, Actualización CASCADA (*)
ALTER TABLE JUGADOR
   ADD CONSTRAINT FK_jugador_equipo FOREIGN KEY (codeq) REFERENCES EQUIPO(codeq)
   DEFERRABLE INITIALLY IMMEDIATE;

-- JUGADOR.codpos -> POSICION Borrado RESTRICTIVO, Actualización CASCADA (*)
ALTER TABLE JUGADOR
   ADD CONSTRAINT FK_jugador_posicion FOREIGN KEY (codpos) REFERENCES POSICION(codpos)
   DEFERRABLE INITIALLY IMMEDIATE;

-- CUADRO.fase -> FASE        Borrado CASCADA, Actualización CASCADA (*)
ALTER TABLE CUADRO
   ADD CONSTRAINT FK_cuadro_fase FOREIGN KEY (fase) REFERENCES FASE(codfase)
   ON DELETE CASCADE
   DEFERRABLE INITIALLY IMMEDIATE;

-- CUADRO.codse -> SEDE       Borrado A NULOS, Actualización CASCADA (*)
ALTER TABLE CUADRO
   ADD CONSTRAINT FK_cuadro_sede FOREIGN KEY (codse) REFERENCES SEDE(codse)
   ON DELETE SET NULL
   DEFERRABLE INITIALLY IMMEDIATE;

-- CUADRO.local -> EQUIPO     Borrado RESTRICTIVO, Actualización CASCADA (*)
ALTER TABLE CUADRO
   ADD CONSTRAINT FK_cuadro_local FOREIGN KEY (local) REFERENCES EQUIPO(codeq)
   DEFERRABLE INITIALLY IMMEDIATE;

-- CUADRO.visitante -> EQUIPO Borrado RESTRICTIVO, Actualización CASCADA (*)
ALTER TABLE CUADRO
   ADD CONSTRAINT FK_cuadro_visitante FOREIGN KEY (visitante) REFERENCES EQUIPO(codeq)
   DEFERRABLE INITIALLY IMMEDIATE;

-- (*) Oracle no admite ON UPDATE: la actualización en cascada no se
--     puede declarar en la clave ajena.


-- =====================================================================
--  Restricciones generales NO incluidas
--  No pueden expresarse con CREATE/ALTER TABLE porque afectan a varias
--  filas o tablas; requieren disparadores (UD3.3.3):
--    - Todo equipo tiene al menos un miembro del staff en la posición
--      "Entrenador/a".
--    - Todo equipo tiene al menos 9 jugadores registrados.
--    - Un participante puede ser staff y jugador solo si es del mismo
--      equipo.
--    - Todo jugador es un participante de sexo masculino cuyo país de
--      nacimiento coincide con el país de su equipo.
-- =====================================================================


-- =====================================================================
--  3. CONCESIÓN DE PERMISOS AL COMPAÑERO/A DE PRÁCTICAS
--  Sustituir usuario_companero por el usuario Oracle del compañero/a.
-- =====================================================================
-- GRANT SELECT, INSERT, DELETE, UPDATE ON PAIS         TO usuario_companero;
-- GRANT SELECT, INSERT, DELETE, UPDATE ON EQUIPO       TO usuario_companero;
-- GRANT SELECT, INSERT, DELETE, UPDATE ON PARTICIPANTE TO usuario_companero;
-- GRANT SELECT, INSERT, DELETE, UPDATE ON POSICION     TO usuario_companero;
-- GRANT SELECT, INSERT, DELETE, UPDATE ON STAFF        TO usuario_companero;
-- GRANT SELECT, INSERT, DELETE, UPDATE ON JUGADOR      TO usuario_companero;
-- GRANT SELECT, INSERT, DELETE, UPDATE ON SEDE         TO usuario_companero;
-- GRANT SELECT, INSERT, DELETE, UPDATE ON FASE         TO usuario_companero;
-- GRANT SELECT, INSERT, DELETE, UPDATE ON CUADRO       TO usuario_companero;

COMMIT;
