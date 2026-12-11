(in-package :pruebas-exportacion)

;; localizar() sobre las 8 corridas reales más recientes de Saúl: sin "no cuadra", los aportes
;; cuadran con evaluar() y toda fila de un incumplimiento es del horario.
(comprobar-exportacion "
import json
from pathlib import Path
import modelo
import exportar_xlsx as ex

rutas = sorted(Path('corridas').glob('*.json'))
assert len(rutas) == 8, rutas
for ruta in rutas:
    corrida = json.loads(ruta.read_text(encoding='utf-8'))
    horario = modelo.crear_horario(corrida['posiciones'])
    assert modelo.evaluar(horario) == corrida['valores'], ruta.name
    ids_horario = {id(fila) for fila in horario}
    for nombre, (peso, valor, estado, incumplimientos) in ex.localizar(horario).items():
        assert estado != 'no cuadra', (ruta.name, nombre)
        aportado = sum(aporte for _, aporte, _ in incumplimientos)
        if estado == 'exacta':
            assert aportado == valor, (ruta.name, nombre, aportado, valor)
        elif estado == 'aportes solapados':
            assert aportado > valor, (ruta.name, nombre, aportado, valor)
        else:
            assert incumplimientos == [], (ruta.name, nombre, estado)
        for filas, aporte, _ in incumplimientos:
            assert aporte > 0, (ruta.name, nombre)
            assert all(id(fila) in ids_horario for fila in filas), (ruta.name, nombre)
print('ok, 8 corridas de saul')
")
