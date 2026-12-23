// Lee la lista de Fotos por pedazos, sin copiarla entera: SQLite pide una página y aquí se le consigue.
#ifndef INDICE_H
#define INDICE_H
#include <stdint.h>
#include <sqlite3.h>

/// Trae `n` bytes desde `donde`. cual: 0 = la lista, 1 = sus cambios recientes (-wal). Regresa cuántos trajo, o negativo si falló.
typedef int32_t (*IndiceLee)(void *ctx, int32_t cual, int64_t donde, uint8_t *a, int32_t n);

/// Abre la lista. Solo lectura: nunca escribe en ella.
int indice_abre(sqlite3 **db, IndiceLee lee, void *ctx, int64_t tam, int64_t tam_wal);
#endif
