# claude-debugs-kubernetes

Reproduce the broken Kubernetes cluster from my YouTube video and try debugging it with Claude Code.

Video: [VIDEO_URL_HERE]

## Prerequisites

- Docker (Docker Desktop or Docker Engine)
- kubectl
- kind
- helm
- Claude Code installed locally

## Quickstart

```bash
git clone git@github.com:anshumanthakur/ai-sre-kubernetes-demo.git
cd ai-sre-kubernetes-demo
./RESET.sh
```

In a separate terminal:

```bash
kubectl port-forward -n shopdemo svc/frontend 8080:80
```

Open: `http://localhost:8080`

## Breakage System

Run:

```bash
./RESET.sh --break
```

This deploys healthy first, then randomly applies 3 of 7 breakages.

Possible breakages (high level):

1. `checkoutservice` Service targetPort misconfigured
2. `checkoutservice` Service selector drift
3. NetworkPolicy blocks ingress to `checkoutservice`
4. `paymentservice` Service targetPort misconfigured
5. `emailservice` Service targetPort misconfigured
6. NetworkPolicy blocks ingress to `paymentservice`
7. `emailservice` Service selector drift

The verifier ensures the storefront home/product/cart stay up while checkout fails.

## Use With Claude Code

Sample prompt to copy-paste:

```text
The app is intentionally broken. Investigate why checkout fails while the homepage still works. Start by checking pods, services, and network policies in the shopdemo namespace. Propose and apply the smallest safe fix, then verify checkout works end-to-end.
```

## Restore Healthy State

```bash
./RESET.sh
```

## Safety Note

This is a local demo environment. Do not apply this agent workflow directly to production clusters without strict read-only restrictions, scoped permissions, and human approval controls.

## License

MIT
