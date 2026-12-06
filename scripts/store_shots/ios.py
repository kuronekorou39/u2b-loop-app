"""iPhone / iPad の WDA を叩く。座標は point。python ios.py [--ipad] shot NAME | tap X Y | hold X Y [秒] | swipe X1 Y1 X2 Y2 [秒] | launch BUNDLE | kill BUNDLE | type TEXT | src
iPhone は 8110、iPad は 8111 に WDA を forward しておく。"""
import base64, json, sys, time, urllib.request
from pathlib import Path
IPAD = "--ipad" in sys.argv
if IPAD: sys.argv.remove("--ipad")
BASE = "http://127.0.0.1:8111" if IPAD else "http://127.0.0.1:8110"
OUT = Path(__file__).resolve().parents[2] / "スナップショット" / "raw" / ("ipad" if IPAD else "iphone")
def call(method, path, body=None):
    req = urllib.request.Request(BASE + path, method=method,
        data=json.dumps(body).encode() if body is not None else None, headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.load(r)
def sid():
    s = call("GET", "/status").get("sessionId")
    return s or call("POST", "/session", {"capabilities": {}})["sessionId"]
def actions(points, pause_ms):
    acts = [{"type": "pointerMove", "duration": 0, "x": points[0][0], "y": points[0][1]}, {"type": "pointerDown", "button": 0}]
    for x, y in points[1:]:
        acts.append({"type": "pointerMove", "duration": pause_ms, "x": x, "y": y})
    if len(points) == 1:
        acts.append({"type": "pause", "duration": pause_ms})
    acts.append({"type": "pointerUp", "button": 0})
    call("POST", f"/session/{sid()}/actions", {"actions": [{"type": "pointer", "id": "f1", "parameters": {"pointerType": "touch"}, "actions": acts}]})
cmd, *a = sys.argv[1:]
if cmd == "shot":
    OUT.mkdir(exist_ok=True)
    (OUT / f"{a[0]}.png").write_bytes(base64.b64decode(call("GET", "/screenshot")["value"]))
    print(OUT / f"{a[0]}.png")
elif cmd == "tap": actions([(float(a[0]), float(a[1]))], 60)
elif cmd == "hold": actions([(float(a[0]), float(a[1]))], int(float(a[2]) * 1000) if len(a) > 2 else 800)
elif cmd == "swipe": actions([(float(a[0]), float(a[1])), (float(a[2]), float(a[3]))], int(float(a[4]) * 1000) if len(a) > 4 else 300)
elif cmd == "launch": call("POST", f"/session/{sid()}/wda/apps/launch", {"bundleId": a[0]})
elif cmd == "kill": call("POST", f"/session/{sid()}/wda/apps/terminate", {"bundleId": a[0]})
elif cmd == "type": call("POST", f"/session/{sid()}/wda/keys", {"value": list(a[0])})
elif cmd == "url": call("POST", f"/session/{sid()}/url", {"url": a[0]})
elif cmd == "src": print(call("GET", f"/session/{sid()}/source?format=description")["value"][:6000])
if cmd not in ("shot", "src"): time.sleep(1.2)
