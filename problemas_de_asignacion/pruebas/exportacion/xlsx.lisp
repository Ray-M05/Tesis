(in-package :pruebas-exportacion)

;; El libro de las 8 corridas reales más recientes de Saúl: sus tres hojas, tantas filas en
;; Horario como el horario, y los valores de Resumen son los del JSON. Sin openpyxl se omite.
(comprobar-exportacion "
import json
import subprocess
import sys
from pathlib import Path

try:
    import openpyxl
except ImportError:
    print('omitida: falta openpyxl')
    sys.exit(0)

import modelo
import exportar_xlsx as ex

exportacion = Path('../exportacion')
rutas = sorted(Path('corridas').glob('*.json'))
assert len(rutas) == 8, rutas
for ruta in rutas:
    corrida = json.loads(ruta.read_text(encoding='utf-8'))
    horario = modelo.crear_horario(corrida['posiciones'])
    destino = exportacion / f'{ruta.stem}.xlsx'
    ex.escribir_libro(destino, corrida, horario, ex.localizar(horario))
    libro = openpyxl.load_workbook(destino)
    assert libro.sheetnames == ['Resumen', 'Horario', 'Incumplimientos'], ruta.name
    assert libro['Horario'].max_row - 1 == len(horario), ruta.name
    valores = {fila[0]: fila[3] for fila in libro['Resumen'].iter_rows(min_row=11, values_only=True)}
    assert valores == corrida['valores'], (ruta.name, valores, corrida['valores'])

# Una corrida con un valor retocado se rechaza con código 1.
tocada = json.loads(rutas[0].read_text(encoding='utf-8'))
clave = next(iter(tocada['valores']))
tocada['valores'][clave] += 1
Path('corridas/tocada.json').write_text(json.dumps(tocada), encoding='utf-8')
rechazada = subprocess.run([sys.executable, '-X', 'utf8', 'exportar_xlsx.py', 'corridas/tocada.json'],
                           capture_output=True, text=True, encoding='utf-8')
assert rechazada.returncode == 1, rechazada.stdout
assert 'no corresponde al modelo' in rechazada.stdout, rechazada.stdout
print('ok, 8 libros de saul')
")
