# Capstone Solution: Secure A React CI Pipeline End To End

Now we will rebuild the pipeline safely, explaining **every security improvement**.

We start from this pipeline:

```yaml
name: Insecure React Pipeline

on:
  push:
  pull_request:

jobs:
  build-test-deploy:
    runs-on: ubuntu-latest
    env:
      DEPLOY_TOKEN: ${{ secrets.DEPLOY_TOKEN }}

    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-node@v4
      - run: npm ci
      - run: npm test
      - run: echo "$DEPLOY_TOKEN"
```

This pipeline works, but it is dangerous.

---

## Problem 1 – Secrets Are Available To Everything

Right now:

* tests can read secrets
* PRs can request secrets
* every step sees the deployment token

This means ANY compromised step can expose it.

### Fix: Do NOT inject secrets globally

We will scope secrets only to the specific job and stage that needs them.

---

## Problem 2 – Test And Deploy Run In One Job

This means:

* if tests are compromised
* attacker can deploy

There is NO isolation.

### Fix: Separate jobs

One job runs tests.
Another job deploys only after tests pass.

---

## Problem 3 – Default `GITHUB_TOKEN` Permissions Are Too Broad

We want **zero trust by default**.

### Fix: Start with zero permissions

```yaml
permissions: {}
```

Then grant the minimum needed per job.

---

## Problem 4 – Third Party Actions Use Mutable Tags

Both:

```
actions/checkout@v4
actions/setup-node@v4
```

should be pinned to commit SHAs.

Otherwise, updates can silently change behavior.

We will use:

```
actions/checkout@34e114876b0b11c390a56381ad16ebd13914f8d5
```

and suggest students pin setup-node too.

---

## Problem 5 – PR Workflows Should Not Need Secrets Or Deploy

PR code is untrusted.

So:

* tests may run
* deployments should NOT run
* secrets should NOT be exposed

---

## Step 1 – Build The Secure Version

Replace your workflow with:

```yaml
name: Secure React Pipeline

on:
  push:
    branches:
      - main
  pull_request:
    branches:
      - main

permissions: {}

jobs:
  test:
    runs-on: ubuntu-latest
    permissions:
      contents: read

    steps:
      - name: Checkout repo
        uses: actions/checkout@34e114876b0b11c390a56381ad16ebd13914f8d5

      - name: Setup Node
        uses: actions/setup-node@v4
        with:
          node-version: 20

      - name: Install dependencies
        run: npm ci

      - name: Run tests
        run: npm test


  deploy:
    needs: test
    runs-on: ubuntu-latest
    permissions:
      contents: read

    if: github.event_name == 'push'

    env:
      DEPLOY_TOKEN: ${{ secrets.DEPLOY_TOKEN }}

    steps:
      - name: Deploying safely
        run: |
          echo "Deploying app with protected token"
```

---

## What Did We Fix?

### 1. Least privilege identity

```
permissions: {}
```

reduces default token power.

Each job now **only gets contents read**.

---

### 2. Secret scope minimization

Only the `deploy` job receives the token.

Tests never see it.

---

### 3. Job isolation

Test code cannot deploy.

Deploy depends on successful tests.

Blast radius is minimized.

---

### 4. PR trust boundary

This line:

```yaml
if: github.event_name == 'push'
```

prevents deployment during PRs.

So untrusted PR code cannot deploy.

---

### 5. Supply chain risk reduction

Checkout is pinned to a commit SHA.

No silent behavior change.

---

### 6. Safer execution model

The model now looks like:

```
PR
 → tests only
 → no secrets
 → no deploy

Push to main
 → tests
 → deploy with limited permissions
```

This is what real secure CI looks like.

---

## Security Review Checklist

Your pipeline is safer if you can answer YES to all:

* Do PRs avoid secrets?
* Do PRs avoid deployment?
* Do jobs only have the permissions they need?
* Are secrets injected only where required?
* Are test and deploy separated?
* Are actions pinned?
* Are defaults restrictive?
* Do you assume attackers exist?

---

## Final Thoughts

You just:

* secured a real CI pipeline
* reduced identity power
* protected secrets
* applied least privilege
* respected trust boundaries
* strengthened the supply chain
* reduced blast radius

This is **production-grade DevSecOps thinking**.

And you did it on a real project.