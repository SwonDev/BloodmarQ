#!/bin/bash
set -euo pipefail

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
BLOOD="$ROOT/.tools/blood/bin/blood"
export TMPDIR="$(mktemp -d)"
trap 'rm -rf "$TMPDIR"' EXIT
DATOS="$TMPDIR/datos"; mkdir -p "$DATOS"
# El servidor espera la biblioteca que estrenó la app; aquí se la deja en blanco y él la estrena solo.
touch "$DATOS/biblioteca.sqlite"
export BLOODMARQ_DATOS="$DATOS"
BIN="$TMPDIR/bloodmarq-mcp"

(cd "$ROOT" && "$BLOOD" build bloodmarq.mcp.main -o "$BIN")
# El servidor dice la versión de la app con la que viaja.
VERSION=$(sed -n 's/.*version: "\(.*\)".*/\1/p' "$ROOT/apps/bloodmarq/package.blood")

python3 - "$BIN" "$VERSION" <<'PY'
import json
import os
import sqlite3
import subprocess
import sys

binario = sys.argv[1]
proceso = subprocess.Popen(
    [binario],
    stdin=subprocess.PIPE,
    stdout=subprocess.PIPE,
    stderr=subprocess.PIPE,
    text=True,
)


def enviar(mensaje):
    proceso.stdin.write(json.dumps(mensaje, ensure_ascii=False) + "\n")
    proceso.stdin.flush()


def responder():
    linea = proceso.stdout.readline()
    if not linea:
        raise AssertionError("El servidor cerró stdout antes de responder")
    return json.loads(linea)


def llamada(id_req, nombre, argumentos=None):
    params = {"name": nombre}
    if argumentos is not None:
        params["arguments"] = argumentos
    enviar({"jsonrpc": "2.0", "id": id_req, "method": "tools/call", "params": params})
    respuesta = responder()
    if "error" in respuesta:
        raise AssertionError(respuesta["error"])
    return respuesta["result"]


def texto_resultado(respuesta):
    if "content" not in respuesta:
        raise AssertionError(respuesta)
    return json.loads(respuesta["content"][0]["text"])


enviar({
    "jsonrpc": "2.0",
    "id": 1,
    "method": "initialize",
    "params": {
        "protocolVersion": "2025-11-25",
        "capabilities": {},
        "clientInfo": {"name": "recorrido", "version": "1"},
    },
})
inicial = responder()
assert inicial["result"]["protocolVersion"] == "2025-11-25"
assert inicial["result"]["serverInfo"]["name"] == "bloodmarq.mcp"
assert inicial["result"]["serverInfo"]["version"] == sys.argv[2], inicial["result"]["serverInfo"]
enviar({"jsonrpc": "2.0", "method": "notifications/initialized"})

enviar({"jsonrpc": "2.0", "id": 2, "method": "tools/list", "params": {}})
lista = responder()
herramientas = lista["result"]["tools"]
nombres = {herramienta["name"] for herramienta in herramientas}
esperados = {
    "search_bookmarks", "get_bookmark", "read_bookmark", "create_bookmark", "update_bookmark",
    "move_bookmarks", "add_to_collection", "remove_from_collection", "tag_bookmarks", "favorite_bookmarks", "trash_bookmarks",
    "restore_bookmarks", "list_collections", "create_collection", "rename_collection",
    "move_collection", "merge_collections", "delete_collection", "list_tags",
    "rename_tag", "merge_tags", "delete_tag", "list_highlights", "add_highlight",
    "delete_highlight", "library_summary",
}
assert nombres == esperados, nombres ^ esperados
assert len(herramientas) == 26
por_nombre = {herramienta["name"]: herramienta for herramienta in herramientas}
assert por_nombre["search_bookmarks"]["annotations"]["readOnlyHint"] is True
assert por_nombre["delete_collection"]["annotations"]["destructiveHint"] is True
assert por_nombre["delete_collection"]["annotations"]["idempotentHint"] is True
assert por_nombre["add_highlight"]["annotations"]["idempotentHint"] is False
assert all(h["outputSchema"]["type"] == "object" for h in herramientas)
assert por_nombre["move_collection"]["inputSchema"]["required"] == ["id", "parent_id"]

creada = llamada(3, "create_bookmark", {
    "url": "https://recorrido.example/uno",
    "title": "Uno",
    "tags": ["demo"],
})
assert "isError" not in creada
id_enlace = texto_resultado(creada)["id"]

assert creada["structuredContent"]["id"] == id_enlace

busqueda = llamada(4, "search_bookmarks", {"query": "Uno", "limit": 100})
assert "isError" not in busqueda
assert texto_resultado(busqueda)["total"] == 1

coleccion = llamada(5, "create_collection", {"name": "Recorrido"})
id_coleccion = texto_resultado(coleccion)["id"]
movida = llamada(6, "move_bookmarks", {"ids": [id_enlace], "collection_id": id_coleccion})
assert "isError" not in movida
etiquetada = llamada(7, "tag_bookmarks", {"ids": [id_enlace], "add": ["marcado"], "remove": []})
assert "isError" not in etiquetada

detalle = llamada(8, "get_bookmark", {"id": id_enlace})
enlace = texto_resultado(detalle)["bookmark"]
assert enlace["collection"] == "Recorrido"
assert "marcado" in enlace["tags"]

a_papelera = llamada(9, "trash_bookmarks", {"ids": [id_enlace]})
assert "isError" not in a_papelera
papelera = llamada(10, "search_bookmarks", {"scope": "trash"})
assert texto_resultado(papelera)["total"] == 1
restaurada = llamada(11, "restore_bookmarks", {"ids": [id_enlace]})
assert "isError" not in restaurada
activa = llamada(12, "search_bookmarks", {"scope": "all"})
assert texto_resultado(activa)["total"] == 1

invalida = llamada(13, "create_bookmark", {"url": "ftp://example.com/no"})
assert invalida.get("isError") is True

# Un ping, un JSON roto y una herramienta que no existe se contestan sin que el servidor se cierre.
enviar({"jsonrpc": "2.0", "id": 14, "method": "ping"})
assert responder()["result"] == {}
proceso.stdin.write('{"jsonrpc": "2.0", id: 15, method: "ping"}\n')
proceso.stdin.flush()
assert "error" in responder()
enviar({"jsonrpc": "2.0", "id": 16, "method": "tools/call", "params": {"name": "no_existe"}})
assert "error" in responder()

proceso.stdin.close()
assert proceso.wait(timeout=10) == 0
errores = proceso.stderr.read()
assert errores == "", errores

# Desde 2026-07-28 no hay saludo: se pregunta qué hay y cada petición dice quién es. Así hablan ya Claude Code y Codex.
META = {
    "io.modelcontextprotocol/protocolVersion": "2026-07-28",
    "io.modelcontextprotocol/clientInfo": {"name": "codex-mcp-client", "title": "Codex", "version": "1"},
    "io.modelcontextprotocol/clientCapabilities": {},
}
proceso = subprocess.Popen([binario], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
enviar({"jsonrpc": "2.0", "id": 1, "method": "server/discover", "params": {"_meta": META}})
assert responder()["result"]["supportedVersions"] == ["2026-07-28"]
enviar({"jsonrpc": "2.0", "id": 2, "method": "tools/call", "params": {"name": "create_bookmark", "arguments": {"url": "https://recorrido.example/dos"}, "_meta": META}})
assert "isError" not in responder()["result"]
proceso.stdin.close()
assert proceso.wait(timeout=10) == 0
# Lo que se ha cambiado queda apuntado con su nombre, no con un «MCP» de nadie.
db = sqlite3.connect(os.path.join(os.environ["BLOODMARQ_DATOS"], "biblioteca.sqlite"))
apunte = db.execute("SELECT title FROM history ORDER BY id DESC LIMIT 1").fetchone()[0]
assert apunte.endswith("(Codex)"), apunte
print(f"recorrido: OK; 26 herramientas; datos={os.environ['BLOODMARQ_DATOS']}")
PY
