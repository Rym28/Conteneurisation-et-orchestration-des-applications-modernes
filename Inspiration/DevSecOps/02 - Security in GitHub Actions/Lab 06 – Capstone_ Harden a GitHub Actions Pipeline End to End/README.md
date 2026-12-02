# Lab 06 – Capstone Task: Break and Secure a Real CI Pipeline

In this lab you will work with the **same React app from Lab 02 for the part 01 - GitHub Actions Basics**, but now as part of a **realistic AND insecure CI pipeline**.

Your job is to:

* identify security problems
* reason about risk
* fix the pipeline safely

This is exactly what real DevSecOps engineers do.

You are expected to **think first, fix second**.

---

## Step 1 – Use Your Existing React Project

Use the SAME repository you created earlier:

```
gt-action-react-demo
```

This project already contains:

* React app
* tests
* working workflow

So nothing new to install.

---

## Step 2 – Add A Secret (Simulating A Deployment Token)

Go to:

```
Settings → Secrets and variables → Actions
```

Create a secret:

* Name: `DEPLOY_TOKEN`
* Value: anything fake, for example
  `my-demo-production-token-123`

This simulates a production credential.

---

## Step 3 – Create An Intentionally Insecure Pipeline
1. remove all recent workflows files in `.github/workflows`
2. Create:

```
.github/workflows/insecure.yml
```

1. Paste this:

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
      - name: Checkout code
        uses: actions/checkout@v4

      - name: Setup Node.js
        uses: actions/setup-node@v4
        with:
          node-version: 20

      - name: Install dependencies
        run: npm ci

      - name: Run tests
        run: npm test

      - name: Deploy app
        run: |
          echo "Deploying app with token:"
          echo "$DEPLOY_TOKEN"
```

Commit and push.
```bash
git add .
git commit -m "Add intentionally insecure CI pipeline"
git push
```
---

## Step 4 – Observe The Pipeline

Let GitHub Actions run.

You will see:

* code checks out
* dependencies install
* tests run
* the “deployment token” prints (masked)

This looks normal.

But it is very unsafe.

---

## Step 5 – Your Mission

### Do NOT fix anything yet.

Instead, ask yourself:

1. Where are secrets exposed?
2. When do secrets exist?
3. Who controls PR code?
4. What happens if a PR is malicious?
5. Which jobs really need secrets?
6. What if an action is compromised?
7. Where is blast radius too large?
8. What should never run together?
9. What permissions should exist?
10. Where should identity be minimized?

Write down your thoughts.

This is the **analysis mindset**.

---

## Step 6 – Expected Work Output

By the end of this lab you should:

* identify at least **6 security problems**
* propose **specific mitigations**
* sketch a safer pipeline structure

There are multiple valid approaches.

When you are done, continue to:

