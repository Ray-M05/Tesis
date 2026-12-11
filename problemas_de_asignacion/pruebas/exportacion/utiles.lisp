(defpackage :pruebas-exportacion
  (:use :cl :dsl-ast :orquestacion :analisis)
  (:import-from :pruebas-emision #:con-carpeta #:modelo-del-dominio #:ejecutar-python))

(in-package :pruebas-exportacion)

(defun corridas-de-saul ()
  "Las 8 corridas más recientes de salida/saul/python/corridas/, la carpeta real del proyecto."
  (let ((corridas (sort (directory (merge-pathnames "*.json"
                                                     (asdf:system-relative-pathname
                                                      "problemas_de_asignacion" "salida/saul/python/corridas/")))
                        #'> :key #'file-write-date)))
    (assert (>= (length corridas) 8) ()
            "salida/saul/python/corridas/ tiene menos de 8 corridas; genera y ejecuta saul primero")
    (subseq corridas 0 8)))

(defun preparar-saul (carpeta)
  "Escribe modelo.py y exportar_xlsx.py de Saúl en CARPETA/python/, con las 8 corridas reales más
recientes copiadas en corridas/, sin ejecutar ninguna estrategia. Devuelve python/."
  (exportar (modelo-del-dominio "saul") carpeta)
  (let ((python (merge-pathnames "python/" carpeta)))
    (dolist (corrida (corridas-de-saul))
      (let ((destino (merge-pathnames (format nil "corridas/~a" (file-namestring corrida)) python)))
        (ensure-directories-exist destino)
        (uiop:copy-file corrida destino)))
    python))

(defun comprobar-exportacion (guion)
  "Ejecuta GUION, un script de Python, sobre el Saúl que prepara PREPARAR-SAUL."
  (con-carpeta (carpeta)
    (let ((python (preparar-saul carpeta)))
      (with-open-file (flujo (merge-pathnames "prueba.py" python)
                             :direction :output :external-format :utf-8)
        (write-string guion flujo))
      (ejecutar-python python "prueba.py"))))
