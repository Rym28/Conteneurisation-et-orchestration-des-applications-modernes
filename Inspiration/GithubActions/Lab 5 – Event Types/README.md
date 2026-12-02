# **Lab 5 – Controlling Workflow Triggers with Events, Activity Types, and Filters**

In this lab, we’ll build on the same project we’ve been using so far — the one from our previous labs.
We already have a workflow that runs on each push to the `main` branch.
Now, we’ll make it smarter by controlling **when** and **why** it runs, using **events**, **activity types**, and **filters**.

---

## **Objectives**

* Understand how workflow triggers work
* Learn to use **activity types** for more precise control
* Add **branch filters** to limit workflow runs
* Observe how the workflow behaves under different events

---

## **Step 1 – Start from the Existing Workflow**

We’ll continue from the same workflow file we used in **Lab 4**:

```
.github/workflows/deployment.yml
```

It currently runs when we push to the `main` branch.

Let’s open that file and modify the trigger section at the top.

---

## **Step 2 – Add a Pull Request Trigger**

We want our workflow to run when a **pull request** is opened — not just on a push.

Update the top of the file to look like this:

```yaml
name: Deploy Project

on:
  push:
    branches:
      - main

  pull_request:
    types: [opened]
    branches: [main]

  workflow_dispatch:
```

---

### **Explanation**

* `push:` → runs on code pushed to `main`
* `pull_request:` → runs when a PR is **opened**
* `types:` → defines the **activity type** (in this case, only when a PR is *opened*)
* `branches:` → ensures we only react to PRs targeting `main`
* `workflow_dispatch:` → allows us to trigger the workflow manually if needed

---

## **Step 3 – Commit and Push**

Save your changes and commit:

```bash
git add .github/workflows/deployment.yml
git commit -m "Add pull_request trigger to workflow"
git push
```

---

## **Step 4 – Create a New Branch and Open a PR**

We’ll test our new trigger.

```bash
git checkout -b feature-event-demo
echo "new feature" >> feature.txt
git add feature.txt
git commit -m "Add feature demo file"
git push -u origin feature-event-demo
```

Now go to **GitHub → Pull requests → New pull request**
Target the `main` branch.

→ You’ll see the workflow start automatically — because a PR was **opened**.

---

## **Step 5 – Try Closing or Editing the PR**

Now, close the pull request.
→ The workflow does **not** run — because we limited the activity type to `opened`.

If you edit the PR description, you’ll notice the same thing — still no workflow run.

So let’s extend it.

---

## **Step 6 – Add More Activity Types**

We can allow more PR actions to trigger our workflow.
Modify the trigger to include multiple activity types:

```yaml
  pull_request:
    types: [opened, reopened, edited]
    branches: [main]
```

Commit and push:

```bash
git commit -am "Add more activity types to pull request event"
git push
```

Now, if we **edit** or **reopen** the PR, the workflow will run again.

---

## **Step 7 – Observe the Behavior**

| Action                 | Event                   | Triggered? |
| ---------------------- | ----------------------- | ---------- |
| Push to `main`         | `push`                  | ✅ Yes      |
| Push to another branch | `push`                  | ❌ No       |
| Open PR to `main`      | `pull_request (opened)` | ✅ Yes      |
| Edit PR                | `pull_request (edited)` | ✅ Yes      |
| Close PR               | `pull_request (closed)` | ❌ No       |

---

## **Step 8 – Optional: Add an Issues Event**

Let’s go one step further and trigger a job when an **issue** is opened or closed.

And inside your `deploy` job, add a quick log step:

```yaml
- name: Report issue event
  run: echo "An issue was ${{ github.event.action }}"
```

Commit and push again to test.

<details>
<summary>💡 Hints & Details – What Are GitHub Issues?</summary>

**Issues** are GitHub’s built-in system for tracking bugs, feature requests, or tasks.  
They let us organize discussions, assign responsibilities, and mark progress on specific problems.

Each issue includes:
- A **title** and **description**
- A **status**: *open* (active) or *closed* (resolved)
- Optional **labels**, **assignees**, and **comments**

We usually open an issue when:
- We find a bug
- We propose a new feature
- We want to track a change or improvement

**Example:**  
A developer opens an issue titled “Fix login button not working.”  
When the fix is merged, the issue is closed — and our workflow can react to that.

That’s why the **`issues` event** in GitHub Actions is useful:  
we can trigger a workflow whenever an issue is **opened** or **closed**.

```yaml
on:
  issues:
    types: [opened, closed]


Add this at the top of your workflow file:

```yaml
  issues:
    types: [opened, closed]
```
</details>


---

## **Step 9 – Verify the Final Result**

Your complete trigger section should look like this:

```yaml
on:
  push:
    branches:
      - main
  pull_request:
    types: [opened, reopened, edited]
    branches:
      - main
  issues:
    types: [opened, closed]
  workflow_dispatch:
```

Now your workflow runs:

* On pushes to `main`
* When a PR is opened, edited, or reopened
* When an issue is opened or closed
* And manually if needed

---

## **Challenge**

Create a **new workflow** named `events-demo.yml` that:

* Runs when a **pull request** is **closed**
* Prints a message like “PR closed — deployment ready for cleanup!”
* Can also be started manually

💡 *Hint*

```yaml
on:
  pull_request:
    types: [closed]
  workflow_dispatch:
```

---

## **Key Takeaways**

| Concept               | Explanation                                        |
| --------------------- | -------------------------------------------------- |
| **Events**            | Define *when* a workflow runs (push, PR, issues…)  |
| **Activity Types**    | Control *what kind* of event triggers the workflow |
| **Filters**           | Limit triggers to certain branches or paths        |
| **workflow_dispatch** | Enables manual execution                           |
| **Real-world use**    | Prevents unnecessary runs and saves resources      |

