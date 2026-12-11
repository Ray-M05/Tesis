;; El calendario de examenes con dos estrategias y tres semillas, exportado a Excel:
;; sbcl --script generar.lisp --archivo ejecuciones/examenes.lisp
(:dominio "examenes"
 :destinos (python)
 :estrategias (goloso
               (genetico :generaciones 100))
 :semillas (0 1 2)
 :ejecutar t
 :exportar t)
