#include "Indice.h"
#include <stdlib.h>
#include <string.h>

#define BLOQUE 16384
#define BLOQUES 1024

typedef struct { int64_t n; int32_t tam; uint8_t *d; } Bloque;
typedef struct { IndiceLee lee; void *ctx; int64_t tam[2]; Bloque b[2][BLOQUES]; } Fuente;
typedef struct { sqlite3_file base; Fuente *f; int cual; } Archivo;

static int cierra(sqlite3_file *a) { (void)a; return SQLITE_OK; }

static int lee(sqlite3_file *x, void *p, int n, sqlite3_int64 o) {
    Archivo *a = (Archivo *)x; Fuente *f = a->f; uint8_t *d = p; int64_t tope = f->tam[a->cual];
    while (n > 0) {
        if (o >= tope) { memset(d, 0, (size_t)n); return SQLITE_IOERR_SHORT_READ; }
        int64_t k = o / BLOQUE; Bloque *b = &f->b[a->cual][k % BLOQUES];
        if (b->n != k || !b->d) {
            if (!b->d && !(b->d = malloc(BLOQUE))) return SQLITE_IOERR_NOMEM;
            int64_t falta = tope - k * BLOQUE; int32_t q = falta < BLOQUE ? (int32_t)falta : BLOQUE, ya = 0; b->n = -1;
            while (ya < q) { int32_t r = f->lee(f->ctx, a->cual, k * BLOQUE + ya, b->d + ya, q - ya); if (r <= 0 || r > q - ya) return SQLITE_IOERR_READ; ya += r; }
            b->n = k; b->tam = q;
        }
        int des = (int)(o - k * BLOQUE), hay = b->tam - des; if (hay > n) hay = n;
        if (hay <= 0) return SQLITE_IOERR_READ;
        memcpy(d, b->d + des, (size_t)hay); d += hay; o += hay; n -= hay;
    }
    return SQLITE_OK;
}
static int no_escribe(sqlite3_file *x, const void *p, int n, sqlite3_int64 o) { (void)x; (void)p; (void)n; (void)o; return SQLITE_READONLY; }
static int no_corta(sqlite3_file *x, sqlite3_int64 n) { (void)x; (void)n; return SQLITE_READONLY; }
static int sinc(sqlite3_file *x, int b) { (void)x; (void)b; return SQLITE_OK; }
static int cuanto(sqlite3_file *x, sqlite3_int64 *n) { Archivo *a = (Archivo *)x; *n = a->f->tam[a->cual]; return SQLITE_OK; }
static int candado(sqlite3_file *x, int n) { (void)x; (void)n; return SQLITE_OK; }
static int reservado(sqlite3_file *x, int *r) { (void)x; *r = 0; return SQLITE_OK; }
static int control(sqlite3_file *x, int op, void *p) { (void)x; (void)op; (void)p; return SQLITE_NOTFOUND; }
static int sector(sqlite3_file *x) { (void)x; return 4096; }
static int rasgos(sqlite3_file *x) { (void)x; return 0; }
static const sqlite3_io_methods METODOS = { 1, cierra, lee, no_escribe, no_corta, sinc, cuanto, candado, candado, reservado, control, sector, rasgos, 0, 0, 0, 0, 0, 0 };

static int abre(sqlite3_vfs *v, const char *n, sqlite3_file *x, int fl, int *sal) {
    Archivo *a = (Archivo *)x; a->base.pMethods = 0; Fuente *f = v->pAppData;
    if (fl & SQLITE_OPEN_MAIN_DB) a->cual = 0; else if (fl & SQLITE_OPEN_WAL) a->cual = 1;      // sin cambios recientes, es un archivo vacío
     else return SQLITE_CANTOPEN;
    (void)n; a->f = f; a->base.pMethods = &METODOS; if (sal) *sal = fl; return SQLITE_OK;
}
static int borra(sqlite3_vfs *v, const char *n, int s) { (void)v; (void)n; (void)s; return SQLITE_OK; }
static int existe(sqlite3_vfs *v, const char *n, int fl, int *r) {
    Fuente *f = v->pAppData; size_t l = strlen(n); (void)fl; *r = l > 4 && !strcmp(n + l - 4, "-wal") && f->tam[1] > 0; return SQLITE_OK;
}
static int completo(sqlite3_vfs *v, const char *n, int t, char *s) { (void)v; sqlite3_snprintf(t, s, "%s", n); return SQLITE_OK; }

static Fuente FUENTE;      // una sola a la vez: todo pasa por la misma fila
static sqlite3_vfs VFS;

int indice_abre(sqlite3 **db, IndiceLee f, void *ctx, int64_t tam, int64_t tam_wal) {
    static int puesta = 0;
    for (int c = 0; c < 2; c++) for (int i = 0; i < BLOQUES; i++) { free(FUENTE.b[c][i].d); FUENTE.b[c][i].d = 0; FUENTE.b[c][i].n = -1; }
    FUENTE.lee = f; FUENTE.ctx = ctx; FUENTE.tam[0] = tam; FUENTE.tam[1] = tam_wal; *db = 0;
    if (!puesta) {
        sqlite3_vfs *n = sqlite3_vfs_find(0); if (!n) return SQLITE_ERROR;
        VFS = *n; VFS.iVersion = 1; VFS.pNext = 0; VFS.szOsFile = sizeof(Archivo); VFS.mxPathname = 512; VFS.zName = "miespacio"; VFS.pAppData = &FUENTE;
        VFS.xOpen = abre; VFS.xDelete = borra; VFS.xAccess = existe; VFS.xFullPathname = completo;
        int r = sqlite3_vfs_register(&VFS, 0); if (r) return r;
        puesta = 1;
    }
    int r = sqlite3_open_v2("Photos.sqlite", db, SQLITE_OPEN_READONLY | SQLITE_OPEN_PRIVATECACHE, "miespacio");
    // sin memoria compartida, SQLite solo entiende los cambios recientes si se queda la lista para él; "él" es esta copia de lectura
    if (r == SQLITE_OK) r = sqlite3_exec(*db, "pragma locking_mode=exclusive; pragma temp_store=memory; pragma query_only=1; select count(*) from sqlite_master", 0, 0, 0);
    return r;
}
