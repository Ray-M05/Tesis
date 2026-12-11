"""Exporta corridas de corridas/ a un libro de Excel por corrida, con las filas que incumplen marcadas.
Se ejecuta con: python exportar_xlsx.py [corridas/<corrida>.json ...]
Sin rutas, exporta las de corridas/ que aún no tienen libro.
"""
import argparse
import dataclasses
import json
import sys
from functools import reduce
from pathlib import Path

import modelo

ROJO = 'FFC7CE'
AMARILLO = 'FFEB9C'


def _grupos(nombre, horario):
    """Agrupa HORARIO por las casillas de la restricción NOMBRE, o devuelve None si no se puede localizar."""
    if nombre in modelo.DE_UNA_FILA:
        return [(None, [fila]) for fila in horario]
    ocupaciones = modelo.OCUPACIONES.get(nombre)
    if ocupaciones is None:
        return None
    tabla = {}
    for fila in horario:
        for casilla in ocupaciones(fila):
            tabla.setdefault(casilla, []).append(fila)
    return list(tabla.items()) or None


def localizar(horario):
    """Devuelve, por restricción, (peso, valor, estado, incumplimientos), con incumplimientos como (filas, aporte, casilla)."""
    valores = modelo.evaluar(horario)
    resultado = {}
    for nombre, peso, funcion in modelo.RESTRICCIONES:
        valor = valores[nombre]
        if nombre in modelo.CONSTANTES:
            resultado[nombre] = (peso, valor, 'constante', [])
            continue
        if funcion([]) > 0:
            resultado[nombre] = (peso, valor, 'cuenta ausencias', [])
            continue
        grupos = _grupos(nombre, horario)
        if grupos is None:
            resultado[nombre] = (peso, valor, 'sin casillas', [])
            continue
        incumplimientos = [(filas, aporte, casilla) for casilla, filas in grupos
            for aporte in [funcion(filas)] if aporte > 0]
        aportado = sum(aporte for _, aporte, _ in incumplimientos)
        if aportado < valor:
            resultado[nombre] = (peso, valor, 'no cuadra', [])
        elif aportado > valor:
            resultado[nombre] = (peso, valor, 'aportes solapados', incumplimientos)
        else:
            resultado[nombre] = (peso, valor, 'exacta', incumplimientos)
    return resultado


def _rutas(obj, prefijo=()):
    """Las rutas de campos de OBJ que no se pueden abrir más: baja mientras su texto no sea el del primer campo.
    Una envoltura transparente (su texto es el de su único campo, y ese campo es otra entidad) sigue por él."""
    if not dataclasses.is_dataclass(obj):
        return [prefijo]
    campos = dataclasses.fields(obj)
    primero = getattr(obj, campos[0].name)
    if str(obj) == str(primero):
        if dataclasses.is_dataclass(primero):
            return _rutas(primero, prefijo + (campos[0].name,))
        return [prefijo]
    return [ruta for campo in campos for ruta in _rutas(getattr(obj, campo.name), prefijo + (campo.name,))]


def _valor(fila, ruta):
    valor = reduce(getattr, ruta, fila)
    return str(valor) if dataclasses.is_dataclass(valor) else valor


def columnas(horario):
    """Las columnas de la hoja Horario: (título, ruta de campos, si es una decisión)."""
    if not horario:
        return []
    rutas = _rutas(horario[0])
    titulos = [ruta[-1] for ruta in rutas]
    repetidos = {titulo for titulo in titulos if titulos.count(titulo) > 1}
    decisiones = {valor for dominio in modelo.DOMINIOS_DE_DECISION for valor in dominio}
    return [('.'.join(ruta) if ruta[-1] in repetidos else ruta[-1], ruta,
             reduce(getattr, ruta, horario[0]) in decisiones) for ruta in rutas]


def escribir_libro(ruta, corrida, horario, localizacion):
    """Escribe en RUTA el libro de CORRIDA: Resumen, Horario e Incumplimientos."""
    from openpyxl import Workbook
    from openpyxl.styles import Font, PatternFill

    rojo = PatternFill('solid', fgColor=ROJO)
    amarillo = PatternFill('solid', fgColor=AMARILLO)
    negrita = Font(bold=True)

    libro = Workbook()
    resumen = libro.active
    resumen.title = 'Resumen'
    argumentos = corrida.get('argumentos', {})
    for fila in [('estrategia', corrida.get('estrategia', '')),
                 ('semilla', argumentos.get('semilla', '')),
                 ('argumentos', str(argumentos)),
                 ('costo', corrida.get('costo', '')),
                 ('duras', corrida.get('duras', '')),
                 ('blandas', corrida.get('blandas', '')),
                 ('segundos', corrida.get('segundos', '')),
                 ('motivo_de_parada', corrida.get('motivo_de_parada', ''))]:
        resumen.append(fila)
    resumen.append([])
    resumen.append(['restriccion', 'dura_o_blanda', 'peso', 'valor', 'valor_ponderado', 'estado'])
    for nombre, peso, _ in modelo.RESTRICCIONES:
        _, valor, estado, _ = localizacion[nombre]
        resumen.append([nombre, 'dura' if peso is None else 'blanda', peso, valor,
                        valor if peso is None else peso * valor, estado])
        if valor > 0:
            resumen.cell(resumen.max_row, 4).fill = rojo if peso is None else amarillo

    definiciones = columnas(horario)
    hoja = libro.create_sheet('Horario')
    incumple = {}
    for nombre, (peso, _, _, incumplimientos) in localizacion.items():
        for filas, _, _ in incumplimientos:
            for fila in filas:
                incumple.setdefault(id(fila), []).append((nombre, peso))

    hoja.append(['numero'] + [titulo for titulo, _, _ in definiciones] + ['incumple'])
    for i, (_, _, decision) in enumerate(definiciones, 2):
        if decision:
            hoja.cell(1, i).font = negrita
    for numero, fila in enumerate(horario, 1):
        marcas = incumple.get(id(fila), [])
        hoja.append([numero] + [_valor(fila, ruta) for _, ruta, _ in definiciones]
            + [', '.join(nombre for nombre, _ in marcas)])
        if marcas:
            color = rojo if any(peso is None for _, peso in marcas) else amarillo
            for columna in range(1, len(definiciones) + 3):
                hoja.cell(hoja.max_row, columna).fill = color
    hoja.freeze_panes = 'A2'
    hoja.auto_filter.ref = hoja.dimensions

    incumplimientos_hoja = libro.create_sheet('Incumplimientos')
    incumplimientos_hoja.append(['restriccion', 'dura_o_blanda', 'aporte', 'casilla', 'filas'])
    numeros = {id(fila): numero for numero, fila in enumerate(horario, 1)}
    for nombre, (peso, _, _, incumplimientos) in localizacion.items():
        for filas, aporte, casilla in incumplimientos:
            incumplimientos_hoja.append([nombre, 'dura' if peso is None else 'blanda', aporte,
                ', '.join(str(parte) for parte in casilla) if casilla else '',
                ', '.join(str(numeros[id(fila)]) for fila in filas)])
            incumplimientos_hoja.cell(incumplimientos_hoja.max_row, 3).fill = rojo if peso is None else amarillo

    ruta.parent.mkdir(parents=True, exist_ok=True)
    libro.save(ruta)


def _pendientes():
    carpeta = Path(__file__).resolve().parent / 'corridas'
    exportacion = Path(__file__).resolve().parent.parent / 'exportacion'
    return [ruta for ruta in sorted(carpeta.glob('*.json')) if not (exportacion / f'{ruta.stem}.xlsx').exists()]


def leer_argumentos():
    lector = argparse.ArgumentParser(description="Exporta corridas a un libro de Excel con las filas que incumplen marcadas.")
    lector.add_argument('corridas', nargs='*', type=Path,
        help="Rutas de corridas/*.json. Por defecto, las que aún no tienen libro.")
    return lector.parse_args()


def principal():
    args = leer_argumentos()
    exportacion = Path(__file__).resolve().parent.parent / 'exportacion'
    bien = True
    for ruta in (args.corridas or _pendientes()):
        corrida = json.loads(ruta.read_text(encoding='utf-8'))
        horario = modelo.crear_horario(corrida['posiciones'])
        if modelo.evaluar(horario) != corrida['valores']:
            print(f'{ruta.name}: no corresponde al modelo actual')
            bien = False
            continue
        destino = exportacion / f'{ruta.stem}.xlsx'
        try:
            escribir_libro(destino, corrida, horario, localizar(horario))
        except ImportError:
            print("falta openpyxl: instálala con 'pip install openpyxl'")
            sys.exit(1)
        print(destino)
    sys.exit(0 if bien else 1)


if __name__ == '__main__':
    principal()
