# Lab 02 – Least Privilege for Pipelines

In the previous lab, you learned that a pipeline is an **identity**.
In this lab, you will learn how to **control and reduce the power** of that identity.

The goal is simple:

> Give the pipeline **only what it needs**, nothing more.

This is called the **Principle of Least Privilege**, and it is one of the most important security concepts in DevSecOps.

---

## Goal

By the end of this lab, you will understand:

* what permissions the `GITHUB_TOKEN` has by default
* how to remove permissions from a pipeline
* why pipelines break when permissions are removed
* how to fix pipelines using least privilege
* how **job-level permissions reduce blast radius**

---

## Step 1 – Start From the Previous Repository

Use the same repository from **Security Lab 01**:

```
pipeline-identity-lab
```

Open:

```
.github/workflows/main.yml
```

---

## Step 2 – Add Global Zero Permissions (Pipeline Level)

At the top of the workflow file, add:

```yaml
permissions: {}
```

Now replace your workflow with this **multi-job pipeline**:

```yaml
name: Pipeline Identity Demo

on:
  push:
    branches:
      - main

permissions: {}

jobs:

  checkout-job:
    runs-on: ubuntu-latest

    steps:
      - name: Checkout repository
        uses: actions/checkout@v4

      - name: Confirm job runs
        run: echo "Checkout job completed"


  identity-check:
    runs-on: ubuntu-latest
    needs: checkout-job

    steps:
      - name: Show GitHub context
        run: |
          echo "Actor: $GITHUB_ACTOR"
          echo "Repository: $GITHUB_REPOSITORY"
          echo "Workflow: $GITHUB_WORKFLOW"
```

Commit the change directly to `main`.

---

### Why We Use a Multi-Job Pipeline

The workflow is now split into **two separate jobs**. Each job runs independently and receives its own `GITHUB_TOKEN`, which means permissions are applied at the **job level**, not shared across the entire workflow. This structure makes permission boundaries visible and allows us to apply **least privilege per job**, instead of granting every stage the same level of access.

---

## Step 3 – Observe the Failure

The pipeline runs automatically.

The **checkout-job fails**.

Typical errors include:

```
Error: The GITHUB_TOKEN does not have permission to access the repository
```

or:

```
Error: fatal could not read from repository
```

The identity-check job does **not run** because it depends on the first job.

This failure is expected.

---

## Step 4 – Inspect Token Permissions

Open the failed run → open **Set up job**.

Under:

```
GITHUB_TOKEN Permissions
```

You will see:

```
Metadata: read
```

This is important:

### What `permissions: {}` actually means

`permissions: {}` removes **all repository permissions**, but GitHub still grants:

```
Metadata: read
```

This allows the workflow identity to understand basic context such as:

* repository name
* workflow name
* actor
* commit reference

The pipeline identity still exists — but it **can no longer read repository contents**.

So:

* The identity exists
* The token exists
* But the identity **has no keys to the source code**

This is the secure baseline.

---

## Step 5 – Fix the Pipeline Using Least Privilege

We now give access **only to the job that needs it** — the checkout job.

Update the workflow to:

```yaml
name: Pipeline Identity Demo

on:
  push:
    branches:
      - main

permissions: {}

jobs:

  checkout-job:
    runs-on: ubuntu-latest

    permissions:
      contents: read

    steps:
      - name: Checkout repository
        uses: actions/checkout@v4

      - name: Confirm job runs
        run: echo "Checkout job completed"


  identity-check:
    runs-on: ubuntu-latest
    needs: checkout-job

    steps:
      - name: Show GitHub context
        run: |
          echo "Actor: $GITHUB_ACTOR"
          echo "Repository: $GITHUB_REPOSITORY"
          echo "Workflow: $GITHUB_WORKFLOW"
```

Commit the change.

Now both jobs succeed.

---

## Step 6 – Understand the Permission Model

### Pipeline-level permissions

```yaml
permissions: {}
```

This applies to **every job by default**.

It means:

* repository read/write permissions are removed
* **only metadata read remains**

So the pipeline identity still exists, but it:

* cannot read source code
* cannot push code
* cannot modify workflows
* cannot access packages
* cannot manage issues

This is how you create a **secure default posture**.

---

### Job-level permissions

Inside a job:

```yaml
permissions:
  contents: read
```

This applies **only to that job**.

It means:

* this job may read repository contents
* other jobs do not inherit this permission

So only **checkout-job** receives the minimum capability it needs.

If another job is compromised, it **does not** automatically gain source-code access.

This limits blast radius.

---

## Step 7 – Why This Model Is Secure

Least privilege means:

* pipelines fail by default
* permissions are granted **only when necessary**
* permissions are as **small and specific as possible**
* each job has **only what it needs**

Your pipeline identity now behaves like a properly secured service identity — not a super-user.

---

## Key Security Takeaways

| Concept                            | Meaning                                           |
| ---------------------------------- | ------------------------------------------------- |
| Pipeline identity                  | Has a token and permissions                       |
| `permissions: {}`                  | Removes repository access but keeps metadata read |
| Checkout requires `contents: read` | So the job must request it                        |
| Job-level permissions              | Apply least privilege to individual jobs          |
| Multi-job pipelines                | Reduce blast radius and isolate risk              |
| Secure pipelines                   | Fail until access is explicitly granted           |
