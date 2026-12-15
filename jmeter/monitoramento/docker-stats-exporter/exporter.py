"""Exporter Prometheus minimo para CPU e memoria por conteiner (mesmo calculo do `docker stats`).

Criado porque os exporters publicos testados (prometheusnet/docker_exporter, kerams/docker-exporter)
exigem versoes antigas da API do Docker, recusadas pelo Docker Engine 29.
Usa so a biblioteca padrao do Python e o socket /var/run/docker.sock.
"""
import http.client, json, os, socket, threading, time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

API = os.environ.get("DOCKER_API", "v1.47")
FILTRO = os.environ.get("NOME_CONTEM", "")          # ex.: "medagenda" para limitar aos conteineres do sistema
INTERVALO = float(os.environ.get("INTERVALO", "3"))
cache = {"txt": "", "ts": 0.0}

class UnixConn(http.client.HTTPConnection):
    def __init__(self):
        super().__init__("localhost", timeout=20)
    def connect(self):
        self.sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        self.sock.settimeout(20)
        self.sock.connect("/var/run/docker.sock")

def get(path):
    c = UnixConn(); c.request("GET", f"/{API}{path}"); r = c.getresponse(); body = r.read(); c.close()
    if r.status != 200:
        raise RuntimeError(f"{path}: HTTP {r.status} {body[:200]!r}")
    return json.loads(body)

def coletar_um(cid, nome, saida):
    s = get(f"/containers/{cid}/stats?stream=false")
    cpu, pre = s.get("cpu_stats", {}), s.get("precpu_stats", {})
    d_cpu = cpu.get("cpu_usage", {}).get("total_usage", 0) - pre.get("cpu_usage", {}).get("total_usage", 0)
    d_sis = cpu.get("system_cpu_usage", 0) - pre.get("system_cpu_usage", 0)
    ncpu = cpu.get("online_cpus") or len(cpu.get("cpu_usage", {}).get("percpu_usage") or []) or 1
    pct = (d_cpu / d_sis) * ncpu * 100.0 if d_sis > 0 and d_cpu >= 0 else 0.0
    mem = s.get("memory_stats", {})
    uso = mem.get("usage", 0) - mem.get("stats", {}).get("inactive_file", 0)
    saida.append((nome, pct, uso, mem.get("limit", 0)))

def laco():
    while True:
        t0 = time.time(); linhas = []
        try:
            cont = [(c["Id"], c["Names"][0].lstrip("/")) for c in get("/containers/json")]
            cont = [c for c in cont if FILTRO in c[1]]
            res = []
            ths = [threading.Thread(target=coletar_um, args=(i, n, res)) for i, n in cont]
            [t.start() for t in ths]; [t.join() for t in ths]
            linhas += ["# HELP dockerstats_cpu_percent CPU do conteiner como no docker stats (100 = 1 nucleo)", "# TYPE dockerstats_cpu_percent gauge"]
            linhas += [f'dockerstats_cpu_percent{{name="{n}"}} {p:.3f}' for n, p, _, _ in res]
            linhas += ["# TYPE dockerstats_memory_usage_bytes gauge"] + [f'dockerstats_memory_usage_bytes{{name="{n}"}} {u}' for n, _, u, _ in res]
            linhas += ["# TYPE dockerstats_memory_limit_bytes gauge"] + [f'dockerstats_memory_limit_bytes{{name="{n}"}} {l}' for n, _, _, l in res]
            linhas += ["# TYPE dockerstats_containers gauge", f"dockerstats_containers {len(res)}", "dockerstats_up 1"]
        except Exception as e:
            linhas = ["dockerstats_up 0", f"# erro: {e}"]
        cache["txt"] = "\n".join(linhas) + "\n"; cache["ts"] = time.time()
        time.sleep(max(0.0, INTERVALO - (time.time() - t0)))

class H(BaseHTTPRequestHandler):
    def do_GET(self):
        b = cache["txt"].encode()
        self.send_response(200); self.send_header("Content-Type", "text/plain; version=0.0.4"); self.end_headers(); self.wfile.write(b)
    def log_message(self, *a): pass

threading.Thread(target=laco, daemon=True).start()
ThreadingHTTPServer(("0.0.0.0", 9417), H).serve_forever()
