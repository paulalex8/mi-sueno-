# -*- coding: utf-8 -*-
"""La camara del iPhone en el celular digital.

Mi espacio (la app del iPhone) abre su pantalla de camara y deja en su carpeta una clave nueva; por el emparejamiento la
lee esta PC y nadie mas. Con esa clave viaja todo cifrado (ChaCha20-Poly1305), directo del iPhone a esta PC por tu red.

Cada mensaje: 4 bytes de largo + (12 de orden + contenido cifrado). "J"+jpeg es un cuadro, "E"+json es como esta la camara.
"""
import asyncio
import base64
import contextlib
import hashlib
import hmac
import json
import time

MARCA = b"MIESPCM1"


class Cerrada(Exception):
    """El iPhone cerro la camara (o se perdio la conexion)."""


class Red:
    """La conexion de siempre."""

    def __init__(self, r, w):
        self.r, self.w = r, w

    @classmethod
    async def abre(cls, ip, puerto, espera=3):
        r, w = await asyncio.wait_for(asyncio.open_connection(ip, puerto), espera)
        with contextlib.suppress(Exception):
            import socket
            w.get_extra_info("socket").setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
        return cls(r, w)

    async def lee(self, n):
        return await self.r.readexactly(n)

    async def manda(self, d):
        self.w.write(d)
        await self.w.drain()

    def cierra(self):
        with contextlib.suppress(Exception):
            self.w.close()


class Tunel:
    """Por dentro del tunel del cable, para cuando no hay Wi-Fi en comun."""

    def __init__(self, s):
        self.s, self.b = s, bytearray()

    async def lee(self, n):
        while len(self.b) < n:
            x = await self.s.recv(65536)
            if not x:
                raise ConnectionError("se cerro")
            self.b += x
        x = bytes(self.b[:n])
        del self.b[:n]
        return x

    async def manda(self, d):
        d = memoryview(bytes(d))
        while d:
            n = await self.s.send(d)
            d = d[n if n else len(d):]

    def cierra(self):
        with contextlib.suppress(Exception):
            self.s.close()


class Camara:
    def __init__(self, red, clave):
        self.red, self.clave = red, clave if isinstance(clave, bytes) else base64.b64decode(clave)
        self.ida = self.vuelta = 0
        self.turno = asyncio.Lock()
        self.cuadros, self.bytes, self.desde = 0, 0, time.monotonic()

    async def saluda(self, espera=5):
        from cryptography.hazmat.primitives.ciphers.aead import ChaCha20Poly1305
        h = await asyncio.wait_for(self.red.lee(24), espera)
        if h[:8] != MARCA:
            raise Cerrada("eso no es la camara")
        k = lambda x: ChaCha20Poly1305(hmac.new(self.clave, h[8:] + x, hashlib.sha256).digest())
        self.entra, self.sale = k(b"s"), k(b"c")
        await self.manda({"a": "hola"})
        return self

    @staticmethod
    def orden(n):
        return n.to_bytes(12, "big")

    async def manda(self, d):
        async with self.turno:
            o = self.orden(self.ida)
            self.ida += 1
            x = o + self.sale.encrypt(o, json.dumps(d).encode(), None)
            await self.red.manda(len(x).to_bytes(4, "big") + x)

    async def siguiente(self, espera=8):
        """(tipo, contenido). Contesta sola que ya recibio cada cuadro: con eso el iPhone sabe si va muy rapido."""
        async def uno():
            n = int.from_bytes(await self.red.lee(4), "big")
            if not 28 < n < 8_000_000:
                raise Cerrada("mensaje raro")
            return await self.red.lee(n)
        try:
            x = await asyncio.wait_for(uno(), espera)
            o = self.orden(self.vuelta)
            if x[:12] != o:
                raise Cerrada("mensaje fuera de orden")
            self.vuelta += 1
            m = self.entra.decrypt(o, x[12:], None)
        except Cerrada:
            raise
        except Exception as e:
            raise Cerrada(repr(e)) from e
        if m[:1] == b"J":
            self.cuadros += 1
            self.bytes += len(m)
        return m[:1], m[1:]

    async def ya_vi(self):
        await self.manda({"a": "ok"})

    def cierra(self):
        self.red.cierra()
