# **Lab 1 – My First GitHub Action**

Learn how to create, commit, and run your first **GitHub Actions workflow** — directly from the **GitHub web interface**, without any terminal commands.


---

## **Objectives**

* Create a GitHub repository directly from the web
* Understand how workflows are structured in `.github/workflows/`
* Build your first YAML-based workflow from scratch
* Run it manually using `workflow_dispatch`
* Inspect jobs, steps, and logs visually in the **Actions** tab

---

## **Step 1 – Create a New Repository on GitHub**

We’ll start directly from the GitHub website.

1. Go to [https://github.com](https://github.com)
2. Click **“+ New repository”** (top-right corner).
3. Enter the following information:

    * **Repository name:** `gh-first-action`
    * **Description:** `My first GitHub Actions workflow`
    * Visibility: choose **Public**
    * **Check “Initialize this repository with a README”**
4. Click **“Create repository.”**

💡 **Hint:**
Adding the README automatically creates your first commit — which is required before any workflow can run.

---

##  **Step 2 – Open the Actions Tab**

At the top of your new repository, click **Actions**.
This is the place where all automation (CI/CD) is configured and tracked.

You’ll notice:

* GitHub suggests **prebuilt workflow templates** (Node.js, Python, etc.)
* You can also **start from scratch**

Scroll to the bottom and click:

> **“set up a workflow yourself”**

This opens the GitHub online **YAML editor**, where you’ll create your first workflow file.

---

## **Step 3 – Understand Workflow Location and Format**

At the top of the editor, you’ll see the file path:

```
.github/workflows/main.yml
```

→ That’s exactly where GitHub expects to find workflows.
Workflows **must** live inside:

```
.github/
  └── workflows/
       └── your-workflow.yml
```

💡 **YAML (YML)** is just a human-readable format used to define structured configuration (keys, values, and indentation).

---

## **Step 4 – Write Your First Workflow**

Delete all prefilled code in the editor and write this step-by-step.

---

### **(1) Give the workflow a name**

```yaml
name: First Workflow
```

This is how it will appear in the Actions tab.

---

### **(2) Define when it should run**

```yaml
on:
  workflow_dispatch:
```

This means you’ll run it **manually** — by pressing a button later.

---

### **(3) Define the jobs**

```yaml
jobs:
  first-job:
```

You can name jobs however you like (`build`, `test`, `deploy`, etc.).
Each job represents a *unit of work*.

---

### **(4) Set the execution environment**

```yaml
    runs-on: ubuntu-latest
```

This tells GitHub to run the job on a temporary Linux VM (called a **runner**).
Other valid values are `windows-latest` or `macos-latest`.

💡 Inside the Github Action YAML file, certain field names are **reserved** — they must be spelled exactly as GitHub expects:

| **Keyword** | **Meaning**                                 |
| ----------- | ------------------------------------------- |
| `name`      | Human-readable name of the workflow or step |
| `on`        | Event(s) that trigger the workflow          |
| `jobs`      | Top-level container grouping jobs           |
| `runs-on`   | Defines the runner environment for each job |
| `steps`     | Ordered commands or actions inside a job    |

These keywords are mandatory parts of the workflow syntax.
Only the **job identifier** (e.g. `first-job`) is user-defined.

---

### **(5) Add the steps**

```yaml
    steps:
      - name: Print greeting
        run: echo "Hello World!"
      - name: Print goodbye
        run: echo "Done - Bye"
```

Each step:

* runs sequentially
* can be a **command** (`run`) or a **prebuilt action** (`uses:`)

---

**Final Result:**

```yaml
name: First Workflow

on:
  workflow_dispatch:

jobs:
  first-job:
    runs-on: ubuntu-latest
    steps:
      - name: Print greeting
        run: echo "Hello World!"
      - name: Print goodbye
        run: echo "Done - Bye"
```

---

## **Step 5 – Save (Commit) the Workflow**

At the bottom of the editor:

1. In “Commit new file,” type a message:

   ```
   Add first GitHub Actions workflow
   ```
2. Choose **Commit directly to the main branch**
3. Click **Commit new file**

💡 **GitHub Actions workflows are stored as code.**
They live *inside* your repo under `.github/workflows/`, just like any other file.

---

## **Step 6 – Run the Workflow Manually**

Now let’s execute your first automation.

1. Go to the **Actions** tab again.
2. You’ll see your new workflow listed: **“First Workflow.”**
3. Click it, then press the **“Run workflow”** dropdown.
4. Choose **branch = main** → click **“Run workflow.”**

This triggers the workflow immediately.

---

## **Step 7 – Observe Execution**

You’ll see a new **workflow run** entry appear.

Statuses:

* 🟡 = running
* ✅ = success
* 🔴 = failed

Click the run name to view details.

---

## **Step 8 – Inspect the Job Details**

Inside your run:

* One job appears: **first-job**
* Expand it to view its **steps**
* Each step logs the command output

You’ll see:

```
Hello World!
Done - Bye
```

GitHub also adds two automatic steps:
**Set up job** and **Complete job** — those prepare and clean up the runner.

💡 Each workflow runs in an **isolated runner** — a clean VM that’s created and destroyed per run.

---

## **Step 9 – Re-run Anytime**

You can run the same workflow as often as you want.

1. Go back to **Actions**.
2. Click your workflow name in the left sidebar.
3. Press **“Run workflow”** again.

Every run is logged, versioned, and viewable anytime.

---

## **Step 10 – Understand What Happened**

| Component           | Description                                            |
| ------------------- | ------------------------------------------------------ |
| **Workflow**        | YAML file stored under `.github/workflows/`            |
| **Trigger (`on:`)** | Defines when it runs (manual, push, PR, etc.)          |
| **Job**             | A collection of steps executed on one runner           |
| **Runner**          | Temporary machine (`ubuntu-latest`) used for execution |
| **Step**            | Single command or action (executed in sequence)        |

You just automated a process entirely **inside GitHub’s infrastructure**, without touching your terminal.

---

## **Bonus Challenge**

Add a third step to show the current date and time.

1. Go to `.github/workflows/first-workflow.yml`

2. Click the pencil icon (**Edit this file**)

3. Add:

   ```yaml
   - name: Show current date
     run: date
   ```

4. Commit and rerun the workflow — check the log output.

---

<details>
<summary>💡 Hint – Running Multiple Commands in One Step</summary>

Thus far, you learned how to run simple shell commands like:

```yaml
run: echo "Something"
```

If you need to run **multiple shell commands** (or prefer **multi-line syntax** for readability),
add a **pipe symbol (`|`)** after the `run:` key.

Example:

```yaml
- name: Print multiple messages
  run: |
    echo "First output"
    echo "Second output"
```

This executes both commands **within the same step**, one after another.

</details>

---

## **Summary**

| Concept              | Description                          |
| -------------------- | ------------------------------------ |
| `.github/workflows/` | Where workflows live                 |
| `on:`                | Defines when the workflow runs       |
| `jobs:`              | Defines one or more units of work    |
| `runs-on:`           | Specifies the execution environment  |
| `steps:`             | The actual shell commands or actions |
| `workflow_dispatch:` | Enables manual “Run workflow” button |

---

## **Key Takeaways**

* Workflows are **code-based automation** stored directly in your repository.
* You can define them easily in the web UI — no Git CLI needed.
* Each workflow has **jobs**, each job has **steps**.
* `workflow_dispatch` is perfect for manual triggering and learning.
* GitHub automatically provides **runners** (Linux, macOS, Windows).
* You can inspect **detailed logs** for each run and step.
