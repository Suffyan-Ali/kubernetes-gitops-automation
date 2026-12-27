"""Read kubectl kustomize output on stdin and verify the root service."""
import sys
import yaml

docs = list(yaml.safe_load_all(sys.stdin))
def target(kind, name):
    matches = [x for x in docs if x and x["kind"] == kind and x["metadata"]["name"] == name]
    if len(matches) != 1:
        raise SystemExit(f"Expected one {kind} named {name}")
    return matches[0]

dep = target("Deployment", "nginx-deployment")
svc = target("Service", "nginx-service")
pod = dep["spec"]["template"]
labels = pod["metadata"]["labels"]
selector = svc["spec"]["selector"]
if not selector or not selector.items() <= labels.items():
    raise SystemExit("Service selector misses Pod labels")
if not all(o["metadata"]["namespace"] == "demo-app" for o in [dep, svc]):
    raise SystemExit("Namespace mismatch")
ports = {p[key] for c in pod["spec"]["containers"] for p in c.get("ports", [])
         for key in ("containerPort", "name") if key in p}
if any(p.get("targetPort", p["port"]) not in ports for p in svc["spec"]["ports"]):
    raise SystemExit("Port mismatch")
print("Root Service matches Pod labels and declared ports")
