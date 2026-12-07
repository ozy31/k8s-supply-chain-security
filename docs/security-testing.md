# Security testing: what runs where

Image signing and admission (the rest of this repo) prove *which* artifact
runs. This page covers the checks that decide whether the code inside it
is safe to ship. Each one runs where it is cheapest to fix what it finds.

| Stage | Check | Type | Tool | Blocks on |
| --- | --- | --- | --- | --- |
| Developer machine | Secrets, private keys | Secret scanning | gitleaks, detect-private-key (pre-commit) | any finding |
| Pull request | Source code patterns | **SAST** | semgrep: `.semgrep/` rules + `p/golang` | ERROR severity |
| Pull request (app/) and weekly | Data flow, input to sink | **SAST** (deep) | CodeQL `security-extended` | reported to code scanning |
| Pull request | New dependencies | **SCA** | dependency-review | high/critical advisory, AGPL/GPL-3.0/SSPL |
| Every push | Known-vulnerable Go code we call | **SCA** | govulncheck | reachable vulnerability |
| Every push | Git history | Secret scanning | gitleaks (full history) | any finding |
| Pull request (app/) and nightly | Running service from outside | **DAST** | ZAP baseline (passive) | rules marked FAIL in `.zap/rules.tsv` |
| Release | Built image | Container scan | trivy, SBOM (syft) | CRITICAL |
| Admission | What may run | Policy | Kyverno | unsigned, unattested, stale scan, CRITICAL |
| Weekly | Released images | Rescan | trivy | CRITICAL |

## SAST, SCA and DAST in one line each

- **SAST** reads our source without running it: injection, missing
  timeouts, unsafe exec.
- **SCA** checks the code we did not write: dependencies and the standard
  library against vulnerability databases, plus licences.
- **DAST** attacks (here: inspects) the running service over HTTP, the way
  a client sees it: headers, error pages, leaked versions.

They overlap on purpose. A missing `nosniff` header is invisible to SAST
and SCA, and a vulnerable dependency on a code path no request reaches is
invisible to DAST.

## Not blocking developers

- Only high-confidence, fixable findings block: ERROR-level SAST, reachable
  vulnerabilities, high/critical new dependencies, secrets. Everything else
  is reported to code scanning or as a PR comment.
- dependency-review and govulncheck only fail on what the change adds or
  actually calls, so old debt does not block unrelated work.
- The PR checks finish in a few minutes; the slow ones (CodeQL on
  unchanged code, nightly DAST) run on a schedule.
- Accepted risk is written down: `security/exceptions.json` with an owner,
  a reason and an expiry at most 90 days ahead. `make exceptions` fails once
  it expires.

## Run locally

```bash
make sast          # semgrep rule tests + scan
make sca           # govulncheck
make secrets       # gitleaks over history
make dast          # build, run and ZAP-scan the app (needs Docker)
make exceptions    # nothing accepted has expired
```
