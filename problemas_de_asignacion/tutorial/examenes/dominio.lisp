;; =====================================================================
;; DOMINIO: CALENDARIO DE EXAMENES FINALES
;; =====================================================================

;; =====================================================================
;; MIXINS
;; =====================================================================

(def-mixin tiene-nombre ()
  (nombre))


;; =====================================================================
;; ENTIDADES
;; =====================================================================

(def-entidad dia (tiene-nombre))
(def-entidad aula (tiene-nombre) (capacidad))
(def-entidad grupo (tiene-nombre) (estudiantes))
(def-entidad profesor (tiene-nombre))
(def-entidad examen (tiene-nombre) (grupo profesor))


;; =====================================================================
;; ENTIDAD COMBINACION: CONVOCATORIA
;; Una convocatoria = un examen + que dia y en que aula se hace
;; =====================================================================

(def-comb convocatoria (examen dia aula))


;; =====================================================================
;; CONSULTAS Y RESTRICCIONES
;; =====================================================================

;; -- Restricciones duras --------------------------------------------

;; Un grupo no puede tener dos examenes el mismo dia.
(def-consulta examenes-del-grupo-el-mismo-dia ()
  :pares (c1 c2) convocatoria
  :comprueba
  (op-y (op-igual    (grupo (examen c1)) (grupo (examen c2)))
        (op-igual    (dia c1) (dia c2))
        (op-distinto (examen c1) (examen c2)))
  :operacion (suma 1))

(def-nppq restriccion-un-examen-por-grupo-y-dia
  (op-mayor (examenes-del-grupo-el-mismo-dia) 0))

;; Un aula no puede tener dos examenes el mismo dia.
(def-consulta aulas-ocupadas-dos-veces ()
  :pares (c1 c2) convocatoria
  :comprueba
  (op-y (op-igual    (aula c1) (aula c2))
        (op-igual    (dia c1) (dia c2))
        (op-distinto (examen c1) (examen c2)))
  :operacion (suma 1))

(def-nppq restriccion-un-examen-por-aula-y-dia
  (op-mayor (aulas-ocupadas-dos-veces) 0))

;; El grupo tiene que caber en el aula.
(def-consulta grupos-que-no-caben ()
  :itera-sobre (c convocatoria)
  :comprueba
  (op-mayor (estudiantes (grupo (examen c))) (capacidad (aula c)))
  :operacion (suma 1))

(def-nppq restriccion-el-grupo-cabe
  (op-mayor (grupos-que-no-caben) 0))


;; -- Restriccion blanda ---------------------------------------------

;; Examenes de un profesor en un dia concreto.
(def-consulta examenes-del-profesor-en-el-dia (p d)
  :itera-sobre (c convocatoria)
  :comprueba
  (op-y (op-igual (profesor (examen c)) p)
        (op-igual (dia c) d))
  :operacion (suma 1))

;; Seria bueno que ningun profesor tenga mas de un examen el mismo dia.
(def-sbqp restriccion-un-examen-por-profesor-y-dia
  (op-menor-igual (examenes-del-profesor-en-el-dia p d) 1)
  :para (p profesor) (d dia))


;; =====================================================================
;; DATOS CONCRETOS
;; =====================================================================

;; -- Dias --
(def-dia lunes     "Lunes")
(def-dia miercoles "Miercoles")
(def-dia viernes   "Viernes")

;; -- Aulas (nombre capacidad) --
(def-aula aula-1 "Aula 1"         30)
(def-aula aula-2 "Aula 2"         30)
(def-aula salon  "Salon de actos" 60)

;; -- Grupos (nombre estudiantes) --
(def-grupo c11 "C11" 25)
(def-grupo c12 "C12" 28)
(def-grupo c21 "C21" 45)

;; -- Profesores --
(def-profesor rosa  "Rosa Perez")
(def-profesor julio "Julio Diaz")
(def-profesor marta "Marta Gil")
(def-profesor pedro "Pedro Ruiz")

;; -- Examenes (nombre grupo profesor) --
(def-examen ex-algebra-c11       "Algebra C11"         c11 rosa)
(def-examen ex-analisis-c11      "Analisis C11"        c11 julio)
(def-examen ex-programacion-c11  "Programacion C11"    c11 marta)
(def-examen ex-algebra-c12       "Algebra C12"         c12 rosa)
(def-examen ex-analisis-c12      "Analisis C12"        c12 julio)
(def-examen ex-programacion-c12  "Programacion C12"    c12 pedro)
(def-examen ex-lineal-c21        "Algebra lineal C21"  c21 rosa)
(def-examen ex-probabilidad-c21  "Probabilidades C21"  c21 rosa)
(def-examen ex-datos-c21         "Bases de datos C21"  c21 pedro)


;; =====================================================================
;; PROBLEMA
;; =====================================================================

(def-problema problema-examenes
  :combinacion convocatoria
  :identidad examen
  :variables (dia aula)
  :restricciones (restriccion-un-examen-por-grupo-y-dia
                  restriccion-un-examen-por-aula-y-dia
                  restriccion-el-grupo-cabe
                  restriccion-un-examen-por-profesor-y-dia))
