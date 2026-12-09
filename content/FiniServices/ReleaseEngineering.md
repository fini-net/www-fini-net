+++
title = 'Release Engineering'
date = 2026-12-09T03:35:00+00:00
draft = false
description = 'Build release pipelines that are fast, secure, and boring — proven from air-gapped networks to 100,000 servers.'
cover.hidden = true
#tags = []
+++

## Release Engineering Consulting

Releases shouldn't be scary. When shipping code feels like defusing a
bomb, teams batch changes, ship less often, and lose sleep the night
before. A good release pipeline inverts that: small, frequent,
verifiable releases that are so routine nobody dreads them. Getting
there takes engineering — and we've built it in some of the least
forgiving environments imaginable.

## Proven in the Field

### Air-Gapped Releases at Bastille

At [Bastille](https://bastille.net), we built the release process for
air-gapped networks — environments that can't reach the internet, so
your pipeline has to bring every dependency along. Pipenv-based Python
deployments with Buildkite verification that every module was present
before anything shipped, and a packaging format with manifests,
component verification, and signature verification — complete
"kitchen-sink packages" delivered whole.

The process was proven onsite for Joint Special Operations Command at
Fort Bragg and for the US Customs Service at Miami International
Airport. When your release process has to survive customers like that,
"it worked on my laptop" never enters the conversation.

### Supply Chain Security at Tubi

At [Tubi](https://tubitv.com), we hardened our GitHub Actions pipelines
with a battery of security tooling — StepSecurity, Checkov, Gitleaks,
Actionlint, Zizmor, and OSV scanner. Your CI system runs with your
credentials; when it's compromised, everything it touches is
compromised with it. Lessons from this work, first proven on our open
source projects, influenced the direction Fox InfoSec took for its
security tooling policies and best practices.

### Release Coordination at Yahoo

At [Yahoo!](https://www.yahoo.com), we served as Release To Production
Coordinator (RTPC) — the process gate that ensured approved updates
from thousands of developers reached tens of thousands of servers
safely, in a fleet of 100,000 RHEL boxes run at an 8000:1
server-to-admin ratio. Coordinating change at that scale teaches you
which process is load-bearing and which is just ceremony — and how to
keep the first without drowning in the second.

## What We Offer

- **Release Pipeline Design & Automation:** Build CI/CD that makes
  releases routine — from Jenkins and Buildkite to GitHub Actions,
  Argo, FluxCD, and Spacelift. Automate the boring parts, gate the
  risky parts.
- **Air-Gapped & Constrained Deployments:** Release processes for
  networks that can't call home — packages that carry every dependency,
  verified component by component, and signed before they ship.
- **Supply Chain Security:** Harden your CI against the threats that
  flow through it: leaked secrets, vulnerable dependencies, tampered
  actions. Treat your pipeline like production, because attackers do.
- **Packaging:** Debian packages, RPMs, ISOs, and container images
  built with fpm and friends — reproducible artifacts instead of
  snowflake builds.
- **Fast Feedback Loops:** Catch the little stuff before it burns
  pipeline time — pre-commit hooks and lint discipline so typos fail
  in seconds, not after a twenty-minute build.
- **Release Coordination & Change Management:** Gating and approvals
  that scale from a handful of services to thousands of developers
  without becoming the bottleneck.

## Technologies We Work With

- **CI/CD:** GitHub Actions, Jenkins, Buildkite, GitLab CI, TeamCity,
  Argo, FluxCD, Spacelift
- **Packaging:** fpm, Debian packages, RPMs, ISOs, container images
- **Pipeline security:** StepSecurity, Checkov, Gitleaks, Actionlint,
  Zizmor, OSV Scanner
- **Infrastructure as code:** Terraform, Chef, Puppet, Ansible,
  kustomize

## How can you start?

Please fill out the {{< fini-newclient-form >}} to begin the process.
