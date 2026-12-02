# Lab 03 – Secrets and Environment Variables (Exposure and Risk)

In this lab, you will learn how **secrets are injected into GitHub Actions pipelines** and why **using secrets incorrectly is one of the most common security failures**.

You already know that pipelines are identities.
Now you will see **what happens when we give those identities secrets**.

---

## **Goal**

By the end of this lab, you will understand:

- the difference between environment variables and secrets
- how GitHub injects secrets into workflows
- how secrets are masked in logs
- how secrets can still be exfiltrated
- why secrets must be scoped and isolated

---

## **Step 1 – Use the Same Repository**

Continue using the same repository:

```
pipeline-identity-lab
```

Open the workflow file:

```
.github/workflows/main.yml
````

---

## **Step 2 – Add a Fake Secret to GitHub**

1. Go to **Repository Settings**
2. Click **Secrets and variables**
3. Click **Actions**
4. Click **New repository secret**

Add:

- Name: `DEMO_SECRET`
- Value: `super-secret-value-123`

Click **Save**.

---

## **Step 3 – Inject the Secret Into the Workflow**

Modify your workflow to include the secret as an environment variable.

```yaml
name: Pipeline Identity Demo

on:
  push:
    branches:
      - main

permissions: {}

jobs:
  secret-check:
    runs-on: ubuntu-latest
    permissions:
      contents: read

    env:
      DEMO_SECRET: ${{ secrets.DEMO_SECRET }}

    steps:
      - name: Show secret availability
        run: |
          if [ -z "$DEMO_SECRET" ]; then
            echo "Secret is not available"
          else
            echo "Secret is available"
          fi
````

Commit the file to `main`.

---

## **Step 4 – Observe the Workflow**

1. Go to **Actions**
2. Open the logs of the latest workflow **Pipeline Identity Demo**

You should see:

```
Secret is available
```

The secret was injected successfully.

---

> **💡 What just happened?** <br><br>
> GitHub took a stored secret and injected it into the runtime environment.
The secret is now available to:
> * shell commands
> * scripts
> * tools
> * dependencies<br><br>
> Anything running inside the job can access it.


---

## **Step 5 – Attempt to Leak the Secret**

Now we intentionally try to print the secret.

Add a new step:

```yaml
name: Pipeline Identity Demo

on:
  push:
    branches:
      - main

permissions: {}

jobs:
  secret-check:
    runs-on: ubuntu-latest
    permissions:
      contents: read

    env:
      DEMO_SECRET: ${{ secrets.DEMO_SECRET }}

    steps:
      - name: Show secret availability
        run: |
          if [ -z "$DEMO_SECRET" ]; then
            echo "Secret is not available"
          else
            echo "Secret is available"
          fi
      - name: Attempt to print secret
        run: |
          echo "Secret value is:"
          echo "$DEMO_SECRET"
```

Commit and run the workflow again.

---

## **Step 6 – Observe the Logs**

Instead of seeing the real value, you will see:

```
***
```

GitHub masked the secret.

---

>💡 **Does this mean the secret is safe?**<br>
> No
> GitHub masking only protects **logs**.
> It does not protect:
> * network requests
> * file writes
> * encoding tricks
> * exfiltration via curl or base64

Masking prevents accidents.<br>
It does not stop attackers.

---

## **Step 7 – Demonstrate a Real Exfiltration Risk**

Add this step:

```yaml
name: Pipeline Identity Demo

on:
  push:
    branches:
      - main

permissions: {}

jobs:
  secret-check:
    runs-on: ubuntu-latest
    permissions:
      contents: read

    env:
      DEMO_SECRET: ${{ secrets.DEMO_SECRET }}

    steps:
      - name: Show secret availability
        run: |
          if [ -z "$DEMO_SECRET" ]; then
            echo "Secret is not available"
          else
            echo "Secret is available"
          fi
      - name: Attempt to print secret
        run: |
          echo "Secret value is:"
          echo "$DEMO_SECRET"
          
      - name: Encode secret
        run: |
          echo "$DEMO_SECRET" | base64
```

Run the workflow again.

You may now see encoded output.
Masking can be bypassed indirectly.

---

<details>
<summary>💡 Why this is dangerous</summary>

Attackers do not need to print secrets directly.
They can:

* encode them
* split them
* send them to remote servers
* hide them in artifacts

Once a secret is available to a job,
it is considered **compromised** if that job is compromised.

</details>

---

## **Step 8 – Understand Secret Scope**

Secrets can be scoped at different levels:

| Scope              | Risk                            |
| ------------------ | ------------------------------- |
| Repository secret  | Available to all workflows      |
| Environment secret | Available only to specific jobs |
| Job env            | Visible to all steps in the job |
| Step env           | Visible to one step only        |

Smaller scope equals smaller blast radius.

---

## **Step 9 – Remove the Secret From Logs Safely**

Update your workflow to avoid printing secrets at all.

Replace leaking steps with validation only:

```yaml
name: Pipeline Identity Demo

on:
  workflow_dispatch:

permissions: {}

jobs:
  identity-check:
    runs-on: ubuntu-latest
    permissions:
      contents: read

    env:
      DEMO_SECRET: ${{ secrets.DEMO_SECRET }}

    steps:
      - name: Show secret availability
        run: |
          if [ -z "$DEMO_SECRET" ]; then
            echo "Secret is not available"
          else
            echo "Secret is available"
          fi
      - name: Validate secret presence
        run: |
          test -n "$DEMO_SECRET" && echo "Secret injected correctly"
```

This confirms presence without exposure.

---

## **What You Should Never Do**

Never:

* echo secrets
* log secrets
* write secrets to files
* pass secrets to untrusted actions
* expose secrets to forked pull requests

These are the most common CI security failures.

---

## **Key Security Takeaways**

| Concept      | Meaning               |
| ------------ | --------------------- |
| Secrets      | Sensitive credentials |
| Env vars     | Delivery mechanism    |
| Masking      | Log protection only   |
| Exfiltration | Still possible        |
| Scope        | Limits blast radius   |