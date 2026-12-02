# **Lab 3 – Multi-Job Workflows in GitHub Actions**

In this lab, you’ll learn how to add **multiple jobs** inside a single workflow — for example, one job to **test** your project and another to **build or deploy** it.

You’ll also see how jobs behave by default (they run **in parallel**) and how to control their order later.

---

## **Objectives**

* Understand the difference between a **job** and a **step**
* Create a workflow with **two jobs** (`test` and `deploy`)
* Reuse common steps between jobs
* Observe how jobs run **in parallel**

---

## **Step 1 – Start From the Previous Workflow**

We’ll continue from the last lab (`test.yml`).

Before making any changes, make sure your local project is **up to date** with the latest commits from GitHub.
Run:

```bash
git pull
```

This ensures you have the latest workflow files and configurations before editing.

Now, open your project folder and locate:

```
.github/workflows/x.yml
```


Rename it for clarity:

```
deployment.yml
```

and open it in your editor.

---

## **Step 2 – Rename the Workflow**

Update the top of the file so it’s easier to recognize in GitHub Actions:

```yaml
name: Deploy Project
```

The trigger remains the same:

```yaml
on:
  push:
    branches:
      - main
  workflow_dispatch:
```

---

## **Step 3 – Keep the Existing Test Job**

Your previous workflow already contained one job called `test`.

Keep it as-is — it installs Node.js, installs dependencies, and runs your tests.

```yaml
jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - name: Checkout repository
        uses: actions/checkout@v4

      - name: Setup Node.js
        uses: actions/setup-node@v4
        with:
          node-version: 20

      - name: Install dependencies
        run: npm ci

      - name: Run tests
        run: npm test
```

---

## **Step 4 – Add a Second Job**

Now, let’s simulate a **deployment job** that depends on building your app.

Add a new job **below** the existing one, aligned at the same indentation level:

```yaml
  deploy:
    runs-on: ubuntu-latest

    steps:
      - name: Checkout repository
        uses: actions/checkout@v4

      - name: Setup Node.js
        uses: actions/setup-node@v4
        with:
          node-version: 20

      - name: Install dependencies
        run: npm ci

      - name: Build project
        run: npm run build

      - name: Deploy
        run: echo "Simulated deployment complete ....."
```

💡 *Indentation is crucial.*
`test:` and `deploy:` are on the **same level** under `jobs:`.
All steps inside each job are indented properly under `steps:`.

---

## **Step 5 – Commit and Push**

Save and commit the updated workflow:

```bash
git add .github/workflows/deployment.yml
git commit -m "Add deploy job to workflow"
git push
```

---

## **Step 6 – Observe in GitHub Actions**

Go to your repository → **Actions** tab.
You’ll see a new run for the workflow named **Deploy Project**.

Click it and note:

* Two job sections: **test** and **deploy**
* Both have their own steps and logs
* Their status indicators appear **side-by-side**, not sequentially

![img.png](images/img.png)
---


>💡 By default, GitHub Actions runs jobs **in parallel** — each on its own runner.
> You can verify this by comparing total duration vs. job durations:
if the total time is **not the sum** of both jobs, they ran simultaneously.
> 
> Each job gets a fresh runner VM and executes independently.

---

## **Optional Cleanup Step**

You can simulate the end of deployment by adding a small “cleanup” message:

```yaml
      - name: Cleanup
        run: echo "Cleaning up runner workspace..."
```

---

## **Step 7 – Review the Final Workflow**

Your complete `.github/workflows/deployment.yml` should now look like this:

```yaml
name: Deploy Project

on:
  push:
    branches:
      - main
  workflow_dispatch:

jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - name: Checkout repository
        uses: actions/checkout@v4
      - name: Setup Node.js
        uses: actions/setup-node@v4
        with:
          node-version: 20
      - name: Install dependencies
        run: npm ci
      - name: Run tests
        run: npm test

  deploy:
    runs-on: ubuntu-latest
    steps:
      - name: Checkout repository
        uses: actions/checkout@v4
      - name: Setup Node.js
        uses: actions/setup-node@v4
        with:
          node-version: 20
      - name: Install dependencies
        run: npm ci
      - name: Build project
        run: npm run build
      - name: Deploy
        run: echo "Simulated deployment complete ..."
```

---

## **Bonus – Run Jobs Sequentially (Optional Preview)**

If you want the deploy job to start **after** the test job finishes successfully,
you can define a dependency using the `needs:` keyword:

```yaml
  deploy:
    needs: test
```

We’ll explore this feature in detail in **Lab 4**.

---

## **Summary**

| Command / Concept | Purpose                                               |
| ----------------- | ----------------------------------------------------- |
| `jobs:`           | Top-level container for jobs                          |
| `runs-on:`        | Defines runner OS per job                             |
| `steps:`          | Lists commands and actions for that job               |
| Multiple jobs     | Allow pipelines with independent or sequential stages |
| Default behavior  | Jobs run in **parallel**                              |

---

## **Key Takeaways**

* A workflow can have **many jobs**, each isolated in its own runner.
* Jobs run **in parallel** by default unless dependencies are defined.
* You can reuse common steps (checkout, setup-node).
* Building and deploying can be **simulated** or extended for real CI/CD.
* Parallel workflows save time and reflect real-world automation pipelines.
