(in-package :exportacion)

(defparameter *programa*
  (asdf:system-relative-pathname "problemas_de_asignacion" "src/exportacion/exportar_xlsx.py")
  "La ruta de exportar_xlsx.py dentro del sistema.")

(defun copiar-exportador (carpeta)
  "Copia exportar_xlsx.py a CARPETA, junto a modelo.py."
  (ensure-directories-exist carpeta)
  (uiop:copy-file *programa* (merge-pathnames "exportar_xlsx.py" carpeta)))
