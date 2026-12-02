# Lab 05 – Third-Party Actions and Supply Chain Risk

In this lab, you will learn why **third-party GitHub Actions are part of your software supply chain** and how **one compromised action can compromise your entire pipeline**.

So far you know:

* pipelines are identities
* identities have permissions
* identities may access secrets

Now you will learn something very important:

> When you use an action, you are executing **someone else’s code inside your pipeline identity**.

That means the action inherits your pipeline’s permissions and access.

---

## Goal

By the end of this lab, you will understand:

* what a third-party action really is
* why actions are a supply chain risk
* the difference between tags and commit SHAs
* how an action can be hijacked
* how to safely pin actions

---

## Step 1 – Ensure Your Repository Is Private

Open your repository:

```
pipeline-identity-lab
```

Go to:

```
Settings → General → Change visibility
```

Change the repository to:

```
Private
```

Confirm the change.


> From this point forward, treat your repository as internal infrastructure. Third-party actions now run inside a private environment that may contain secrets and sensitive workflows. That is exactly why supply chain risk matters.

---

## Step 2 – Add a Third-Party Action

Open your workflow file:

```
.github/workflows/main.yml
```

Edit your job so it looks like this:

```yaml
name: Pipeline Identity Demo

on:
  push:
    branches:
      - main
      
jobs:
  identity-check:
    runs-on: ubuntu-latest
    permissions:
      contents: read

    steps:
      - name: Checkout code
        uses: actions/checkout@v4

      - name: Print message
        run: echo "Hello from pipeline"
```

Commit to the `main` branch.

---

## Step 3 – Understand What `uses:` Means

This line:

```yaml
uses: actions/checkout@v4
```

does three things:

1. Downloads code from the `actions/checkout` repository
2. Runs that code on your runner
3. Runs it **with your pipeline’s identity and permissions**

So if your pipeline can:

* read code
* push code
* access secrets

then the action code can too.

> A GitHub Action is not a plugin. It is executable code.

---

## Step 4 – Understand Tags vs Commit SHAs

Most people use actions like this:

```yaml
uses: actions/checkout@v4
```

Here:

* `v4` is a **tag**
* a tag is a pointer
* tags can be moved
* tags are **not** guaranteed to always point to the same code

If the action repository is compromised, an attacker can **move the tag** to malicious code.

Your pipeline will then automatically run that malicious code.

You did not change anything, but your pipeline behavior changed.

That is supply chain risk.

---

## Step 5 – Learn How To Get The Commit SHA

Now you will pin the action to a **specific commit SHA** instead of a tag.

Follow these steps:

1. Open the repository:
   [https://github.com/actions/checkout](https://github.com/actions/checkout)
2. Click the branch selector where it shows `main`
3. Switch to the **Tags** tab
4. Find and select the **v4** tag
5. Open the **Commits** view
6. Copy the full commit SHA of the commit you want to pin

For this lab, use the following SHA:

```
34e114876b0b11c390a56381ad16ebd13914f8d5
```

This SHA identifies a specific commit permanently.

---

## Step 6 – Pin The Action To The Commit SHA

Replace:

```yaml
uses: actions/checkout@v4
```

with:

```yaml
uses: actions/checkout@34e114876b0b11c390a56381ad16ebd13914f8d5
```

So your job becomes:

```yaml
name: Pipeline Identity Demo

on:
  push:
    branches:
      - main
        
jobs:
  identity-check:
    runs-on: ubuntu-latest
    permissions:
      contents: read

    steps:
      - name: Checkout code
        uses: actions/checkout@34e114876b0b11c390a56381ad16ebd13914f8d5

      - name: Print message
        run: echo "Hello from pipeline"
```

Commit to `main` branch.

The workflow still works exactly the same.

---

## Step 7 – Why Pinning Matters

When you reference:

```yaml
uses: actions/checkout@v4
```

you are saying:

> Always use whatever code is currently behind the v4 tag.

If the tag is updated, your pipeline will silently run new code.

When you reference the SHA:

```yaml
uses: actions/checkout@34e114876b0b11c390a56381ad16ebd13914f8d5
```

you are saying:

> Always use this exact commit. Never anything else.

This means:

* updates do not affect you automatically
* malicious tag movement does not affect you
* you control when code changes
* you can review updates before applying them

You have **frozen the action to a known safe version**.

---

## Step 8 – Compare The Risk Levels

| Reference type | Behavior                              | Risk                |
| -------------- | ------------------------------------- | ------------------- |
| `@main`        | Always runs latest commit             | Extremely dangerous |
| `@v4`          | Runs whatever code the tag points to  | Medium risk         |
| Commit SHA     | Always runs the same immutable commit | Lowest risk         |

Tags equal convenience.
SHAs equal security.

---

## Step 9 – Understand Transitive Trust

An action can:

* call other actions
* install packages
* run scripts
* download binaries

So when you trust an action, you also trust:

* every dependency it calls
* every update it receives
* every maintainer who can push code
* every access token protecting the repo

Your trust flows through the entire dependency tree.

This is called **transitive supply chain risk**.

---

## Step 10 – Secure Action Usage Rules

Follow these rules:

Always:

* pin third-party actions to commit SHAs
* review the action repository
* minimize permissions of your jobs
* avoid passing secrets unless required

Never:

* use `@main`
* assume popularity means safety
* assume GitHub audits marketplace actions

Your pipeline identity is powerful.
Anything it runs inherits that power.

---

## Key Security Takeaways

| Concept         | Meaning                           |
| --------------- | --------------------------------- |
| GitHub Action   | Third-party executable code       |
| Supply chain    | All external code you run         |
| Tags            | Mutable references                |
| Commit SHA      | Immutable reference to one commit |
| Secure practice | Pin actions to SHAs               |
