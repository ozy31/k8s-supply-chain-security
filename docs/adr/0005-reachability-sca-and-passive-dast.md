# 5. Reachability-based SCA and passive DAST on pull requests

## Status

Accepted

## Context

The image gate (trivy, ADR 0003) blocks CRITICAL CVEs in anything in the
image. That is the right last line, but a poor first one for application
dependencies: it matches package versions, so it fails on vulnerable
functions the service never calls, and it only runs at release time.

For DAST, a full active ZAP scan sends attack payloads and takes tens of
minutes. Running it on every PR would make developers wait, and pointing
it at shared environments is risky.

## Decision

- **SCA on every push uses govulncheck**, which fails only when our call
  graph reaches a vulnerable symbol. dependency-review covers what a PR
  newly adds (severity and licence). The image scan at release still
  catches everything else.
- **DAST on PRs is the passive ZAP baseline** against the app container on
  a throwaway Docker network. It spiders and inspects responses, it does
  not attack. Findings that should never happen (missing security headers,
  version leaks) fail; the rest are warnings.
- An active ZAP scan belongs in a staging environment on a schedule, not
  in PR CI. This repo has no staging, so it is not included.

## Consequences

- Fewer false blocks: an unreachable CVE shows up in code scanning, not as
  a failed build.
- govulncheck only understands Go. A service in another language needs its
  own reachability tool, or falls back to version matching.
- The passive scan misses injection-type bugs that only an active scan or
  SAST would find; CodeQL's data-flow queries cover part of that gap.
