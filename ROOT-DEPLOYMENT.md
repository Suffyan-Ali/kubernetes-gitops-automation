# Render the root application

Use the root overlay (path .) for the demo-app namespace and nginx-service. The nested directory defines a separate Deployment. Never sync both paths into the same namespace without reviewing names and selectors.

Run `kubectl kustomize . | python3 verify-selectors.py` with PyYAML installed. The test checks the selected labels, declared ports and namespace. It cannot establish that the application listens or is ready. Before deploying, replace the old NGINX image with a reviewed supported tag and digest, migrate commonLabels carefully and check for immutable selector changes. Compare the live EndpointSlice to ready Pod IPs after sync.
