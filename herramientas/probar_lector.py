#!/usr/bin/env python3
"""Pone a prueba el lector de PDF ya compilado con documentos hechos para tumbarlo.

  python3 -I herramientas/probar_lector.py ruta/bloodmarq-pdf

Cada caso se hace aquí mismo, en una carpeta que se borra al acabar. Sale con 1 si algo falla. Lo que las pruebas de Blood no pueden ver —lo que ocupa el
programa de verdad, con PDFKit dentro y encerrado— se mira aquí.
"""
import ctypes, os, select, struct, subprocess, sys, tempfile, threading, time, zlib

ABRE, DIBUJA, LETRAS, ENLACES, CAPITULOS, BUSCA, FOTOS, TITULO, PORTADA = range(1, 10)
POR_MEMORIA = 86
MB = 1 << 20
proc = ctypes.CDLL('/usr/lib/libproc.dylib')


def pico(pid):
    b = (ctypes.c_uint64 * 60)()
    return b[9] if proc.proc_pid_rusage(pid, 2, b) == 0 else 0


class Lector:
    def __init__(s, programa, ruta, modo=None):
        s.p = subprocess.Popen([programa] + ([modo] if modo else []), stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, env={'MallocSpaceEfficient': '1', 'PATH': '/usr/bin:/bin'})
        s.pico, s.vive = 0, True
        s.mira = threading.Thread(target=s.medir, daemon=True); s.mira.start()
        r = ruta.encode(); s.p.stdin.write(struct.pack('<I', len(r)) + r); s.p.stdin.flush()

    def medir(s):
        while s.vive: s.pico = max(s.pico, pico(s.p.pid)); time.sleep(0.001)

    def leer(s, n, hasta):
        b = bytearray()
        while len(b) < n:
            if not select.select([s.p.stdout], [], [], max(0, hasta - time.time()))[0]: raise TimeoutError
            x = os.read(s.p.stdout.fileno(), min(MB, n - len(b)))
            if not x: raise EOFError
            b += x
        return bytes(b)

    def pide(s, que, hoja=0, lado=0, giro=0, papel=0, tinta=0, detras=b'', plazo=25):
        """La respuesta, o nada si se ha caído o no contesta."""
        try:
            s.p.stdin.write(struct.pack('<8I', que, hoja, lado, giro, papel, tinta, 7, len(detras)) + detras); s.p.stdin.flush()
            hasta = time.time() + plazo
            d = struct.unpack('<7I', s.leer(28, hasta)); return d, s.leer(d[6], hasta)
        except (OSError, EOFError, TimeoutError): return None

    def fin(s):
        s.vive = False; s.mira.join()
        try: s.p.stdin.close()
        except OSError: pass
        try: return s.p.wait(3)
        except subprocess.TimeoutExpired: s.p.kill(); s.p.wait(); return 'colgado'


def pdf(objetos, cola='/Root 1 0 R'):
    out, sitio = bytearray(b'%PDF-1.7\n'), {}
    for n, b in objetos: sitio[n] = len(out); out += b'%d 0 obj' % n + (b if isinstance(b, bytes) else b.encode('latin1')) + b'\nendobj\n'
    x, m = len(out), max(sitio) + 1
    out += b'xref\n0 %d\n0000000000 65535 f \n' % m
    for i in range(1, m): out += b'%010d 00000 n \n' % sitio[i] if i in sitio else b'0000000000 65535 f \n'
    return bytes(out) + ('trailer<<%s/Size %d>>\nstartxref\n%d\n%%%%EOF\n' % (cola, m, x)).encode()


def flujo(d, b): return ('<<%s/Length %d>>stream\n' % (d, len(b))).encode() + b + b'\nendstream'


def una(contenido=b'', hoja='', recursos='/Font<</F 9 0 R>>', mas=(), filtro='', cola='/Root 1 0 R'):
    return pdf([(1, '<</Type/Catalog/Pages 2 0 R>>'), (2, '<</Type/Pages/Count 1/Kids[3 0 R]>>'), (3, '<</Type/Page/Parent 2 0 R/MediaBox[0 0 595 842]/Resources<<%s>>/Contents 4 0 R%s>>' % (recursos, hoja)), (4, flujo(filtro, contenido)), (9, '<</Type/Font/Subtype/Type1/BaseFont/Helvetica/Encoding/WinAnsiEncoding>>')] + list(mas), cola)


def inflado(mb, trozo=b'\0', antes=b'', despues=b''):
    o = zlib.compressobj(9); r = bytearray(o.compress(antes)); k = (trozo * (MB // len(trozo) + 1))[:MB // len(trozo) * len(trozo)]
    for _ in range(mb): r += o.compress(k)
    return bytes(r + o.compress(despues) + o.flush())


FLATE = '/Filter/FlateDecode'
ESCRITO = b'BT /F 20 Tf 50 700 Td (Hola sangre) Tj ET\n'


def indice_inflado(mb):
    d = inflado(mb); c = b'%PDF-1.7\n1 0 obj<</Type/Catalog/Pages 2 0 R>>endobj\n2 0 obj<</Type/Pages/Count 1/Kids[3 0 R]>>endobj\n3 0 obj<</Type/Page/Parent 2 0 R/MediaBox[0 0 200 200]>>endobj\n'
    return c + b'20 0 obj<</Type/XRef/Size 11999999/W[1 2 1]/Root 1 0 R/Filter/FlateDecode/Length %d>>stream\n' % len(d) + d + b'\nendstream endobj\nstartxref\n%d\n%%%%EOF\n' % len(c)


def objetos_inflados(mb):
    d = inflado(mb, b' ', b'1 0 2 60 3 120 '.ljust(200) + b'<</Type/Catalog/Pages 2 0 R>>'.ljust(60) + b'<</Type/Pages/Count 1/Kids[3 0 R]>>'.ljust(60) + b'<</Type/Page/Parent 2 0 R/MediaBox[0 0 200 200]>>'.ljust(60))
    return b'%%PDF-1.7\n20 0 obj<</Type/ObjStm/N 3/First 200/Filter/FlateDecode/Length %d>>stream\n' % len(d) + d + b'\nendstream endobj\ntrailer<</Root 1 0 R>>\n'


FALLOS = []


def ver(bien, que, dato=''):
    print(('bien  ' if bien else 'FALLA ') + que + (' · ' + str(dato) if dato != '' else ''), flush=True)
    if not bien: FALLOS.append(que)


def main():
    programa = os.path.abspath(sys.argv[1])
    with tempfile.TemporaryDirectory(prefix='bq-lector-') as dir:
        def con(b, modo=None):
            ruta = os.path.join(dir, 'x.pdf')
            with open(ruta, 'wb') as f: f.write(b)
            return Lector(programa, ruta, modo)

        # La memoria tiene tope en los dos, también al abrir. Lo de más es lo que da tiempo a pedir entre dos miradas.
        trazo = una(inflado(1024, b'9 9 l 7 800 l   ', b'0 0 m ', b' S'), filtro=FLATE)
        curvas = una(inflado(180, b'1 1 m 500 800 3 700 400 9 c 5 w '), filtro=FLATE)
        for nombre, b in (('un trazo sin fin', trazo), ('curvas que no acaban', curvas), ('un índice que se infla', indice_inflado(1000)), ('objetos que se inflan', objetos_inflados(1000))):
            for modo, tope in ((None, 256), ('holgado', 448), ('pdfkit', 512)):
                l = con(b, modo); t = time.time()
                if l.pide(ABRE): l.pide(DIBUJA, lado=1600)
                tarda = time.time() - t; fin = l.fin()
                ver(l.pico < (tope + 160) * MB and fin != 'colgado', '%s, con %s' % (nombre, modo or 'Sanguina'), '%d MB, sale con %s, %.1f s' % (l.pico // MB, fin, tarda))

        # Una hoja corriente, en los dos.
        for modo in (None, 'pdfkit'):
            l = con(una(ESCRITO), modo); a = l.pide(ABRE); d = l.pide(DIBUJA, lado=800)
            ver(a and a[0][2] == 1 and d and any(d[1]) and l.fin() == 0, 'una hoja escrita, con %s' % (modo or 'Sanguina'), '%d MB' % (l.pico // MB))

        # De noche, la hoja que dibuja PDFKit lleva el papel del tema y la foto se queda como es.
        nota = '/Annots[<</Type/Annot/Subtype/Text/Rect[300 700 330 730]/Contents(a)>>]'
        foto = [(5, flujo('/Type/XObject/Subtype/Image/Width 64/Height 64/BitsPerComponent 8/ColorSpace/DeviceRGB', bytes((x * 4 if c == 0 else y * 4 if c == 1 else 200) & 255 for y in range(64) for x in range(64) for c in range(3))))]
        b = una(ESCRITO + b'q 200 0 0 200 50 300 cm /X Do Q', hoja=nota, recursos='/Font<</F 9 0 R>>/XObject<</X 5 0 R>>', mas=foto)
        l = con(b); s = l.pide(DIBUJA, lado=842, papel=0x140B0D, tinta=0xF4ECEE); f = l.pide(FOTOS); l.fin()
        ver(s and s[0][4] & 2, 'Sanguina deja la nota a PDFKit')
        mapa = struct.pack('<2I', f[0][2], f[0][3]) + f[1] if f else b''
        l = con(b, 'pdfkit'); d = l.pide(DIBUJA, lado=842, papel=0x140B0D, tinta=0xF4ECEE, detras=mapa); l.fin()
        if d:
            w, h = d[0][2], d[0][3]; en = lambda x, y: tuple(d[1][(y * w + x) * 4:(y * w + x) * 4 + 4])
            letra = [en(x, y) for y in range(124, 142) for x in range(50, 160)]
            ver(en(500, 600)[3] == 0, 'de noche, el papel de PDFKit es el del tema', en(500, 600))
            ver(max(p[0] for p in letra if p[3] > 200) > 200 if any(p[3] > 200 for p in letra) else False, 'y su letra, clara')
            ver(en(150, 442)[3] == 255 and abs(en(150, 442)[2] - 200) < 40, 'y la foto no cambia', en(150, 442))
        else: ver(False, 'de noche, PDFKit dibuja')

        # Lo que pide quien guarda un archivo.
        l = con(una(ESCRITO, mas=[(8, '<</Title(La sangre)>>')], cola='/Root 1 0 R/Info 8 0 R')); t = l.pide(TITULO); p = l.pide(PORTADA, lado=960)
        ver(t and t[1] == b'La sangre' and p and p[0][3] == 960 and l.fin() == 0, 'dice su título y su portada')
    print('%d fallos' % len(FALLOS)); return 1 if FALLOS else 0


if __name__ == '__main__': sys.exit(main())
