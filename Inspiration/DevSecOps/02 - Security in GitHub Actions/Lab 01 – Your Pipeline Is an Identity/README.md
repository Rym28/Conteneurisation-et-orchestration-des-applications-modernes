# Lab 01 – Your Pipeline Is an Identity

This lab introduces the **single most important security concept** in GitHub Actions:

> A pipeline is not just automation.  
> A pipeline is an **identity** that can authenticate and act inside GitHub.

This version of the lab makes the concept **visible, concrete, and verifiable**, so students can clearly **see** what GitHub gives a pipeline and **where** to inspect it.

---

## What Does “Pipeline Is an Identity” Mean

An identity is anything that can:

- authenticate
- be granted permissions
- perform actions
- be abused if compromised

Examples of identities you already know:

- a human GitHub user
- a service account
- a cloud IAM role

A **GitHub Actions workflow is also an identity**.

When a workflow runs, GitHub automatically authenticates it and gives it a token.
That token represents **who the pipeline is**.

---

## What Exists Before Any Pipeline Runs

Before your workflow starts, GitHub already prepares **three things**:

1. **An execution environment**
   - A temporary runner (virtual machine)
2. **Context variables**
   - Information about the repository, user, branch, event
3. **An identity with credentials**
   - This is the `GITHUB_TOKEN`

### What Is the GITHUB_TOKEN (Defined First)

`GITHUB_TOKEN` is:

- Automatically created by GitHub
- Scoped to the repository
- Short-lived (exists only for the workflow run)
- Injected **before the first step executes**
- Granted **read** permissions by default

The pipeline does **not request** this token.
The pipeline does **not create** this token.
GitHub gives it by default.

This token represents **who the pipeline is**.

Think of it as:

> “This workflow is now logged in as itself.”

---

## Step 1 – Create the Repository

1. Go to [GitHub](https://github.com).
2. Create a new repository named: ```pipeline-identity-lab```.
3. Initialize it with a **README** (This gives GitHub something to attach an identity to).
4. Make it **Private**.


---

## Step 2 – Create the Workflow File

Go to:

```

Actions → Set up a workflow yourself

```

GitHub creates:

```

.github/workflows/main.yml

````

Now we will write the pipeline line by line.

---

## The Pipeline

```yaml
name: Pipeline Identity Demo

on:
  push:
    branches:
      - main

jobs:
  identity-check:
    runs-on: ubuntu-latest

    steps:
      # This step shows basic identity context the workflow receives.
      - name: Show GitHub context
        run: |
          echo "Actor: $GITHUB_ACTOR"
          echo "Repository: $GITHUB_REPOSITORY"
          echo "Workflow: $GITHUB_WORKFLOW"

      # This step confirms the workflow has been issued credentials.
      - name: Show token existence
        run: |
          if [ -z ${{ secrets.GITHUB_TOKEN }} ]; then
            echo "GITHUB_TOKEN is NOT present"
          else
            echo "GITHUB_TOKEN is present"
          fi
````

---

## Step 3 – Commit the Workflow

Commit directly to `main`.

This action alone is enough to allow GitHub to:

* register the workflow
* associate an identity with it
* prepare a token for execution
* executes our workflow

---

## Step 4 – Observe the Output
1. Go to our workflow in Actions
2. Expand the step of `Show GitHub context`
You will see output similar to:

```
Actor: your-username
Repository: your-username/pipeline-identity-lab
Workflow: Pipeline Identity Demo
GITHUB_TOKEN is present
```

This confirms:

* The pipeline knows who triggered it
* The pipeline knows where it runs
* The pipeline has credentials

---

## Step 5 – Where the GITHUB_TOKEN Permissions Are Visible

GitHub exposes the token’s power explicitly.

1. Open the workflow run
2. Click the job
3. Click the step `Set up job`
4. Look for:

```
GITHUB_TOKEN Permissions
```

You should see:

```
Contents: read
Metadata: read
Packages: read
```

---

## What These Permissions Mean

### Contents: read

The pipeline can:

* read source code
* clone the repository
* inspect files

The pipeline cannot:

* push commits
* modify code
* change workflows

---

### Metadata: read

The pipeline can:

* read repository information
* know branches and commits
* understand workflow context

The pipeline cannot modify metadata.

---

### Packages: read

The pipeline can:

* download container images from GitHub Packages
* pull package artifacts (npm, Maven, NuGet, etc.)
* read package metadata

The pipeline cannot:
* publish new packages
* overwrite existing packages
* delete or modify packages

---

## Why This Still Matters

Even with **read-only** access:

* source code can be stolen
* proprietary logic can be analyzed
* secrets in history can be extracted
* attack planning becomes possible

Security does not start at write access.
Security starts at **identity and visibility**.

---

## Key Takeaways

| Concept         | Meaning                              |
| --------------- | ------------------------------------ |
| Pipeline        | An authenticated identity            |
| GITHUB_TOKEN    | Credential injected before execution |
| Permissions     | Defined by GitHub, not the YAML      |
| Default access  | Read-only but still sensitive        |
| Security lesson | Identity comes before secrets        |

