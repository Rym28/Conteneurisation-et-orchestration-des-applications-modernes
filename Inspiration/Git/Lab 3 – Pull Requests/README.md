# **Lab 3 – Pull Requests (GitHub Collaboration)**

In this lab, you’ll learn how to collaborate using **Pull Requests (PRs)** — the standard workflow for reviewing and merging code in shared GitHub repositories.

We’ll continue working with the **`git-basics`** repository you created earlier in **Lab 0**.

---

## Objectives

* Understand what a Pull Request (PR) is
* Create a new branch for a feature
* Push the branch to GitHub
* Open and manage a Pull Request in GitHub
* Merge and clean up branches safely

---

## Step 1 – Ensure Your Repository Is Linked to GitHub

If you followed **Lab 0**, your local repo is already connected to a remote:

```bash
git remote -v
```

Expected output:

```
origin  git@github.com:your-username/git-basics.git (fetch)
origin  git@github.com:your-username/git-basics.git (push)
```

---

## Step 2 – Create a New Feature Branch

You should never make direct changes to `master` (or `main`) on collaborative projects.

Create a feature branch:

```bash
git checkout -b feature/update-readme
```

Make a small edit:

```bash
echo "This project demonstrates Pull Requests in GitHub." >> README.md
```

Stage and commit:

```bash
git add README.md
git commit -m "Add pull request demonstration line to README"
```

---

## Step 3 – Push the Branch to GitHub

Push your local branch to the remote repository:

```bash
git push origin feature/update-readme
```

You’ll see output like:

```
Enumerating objects: 5, done.
Writing objects: 100% (3/3), done.
remote: Create a pull request for 'feature/update-readme' on GitHub by visiting:
remote: https://github.com/your-username/git-basics/pull/new/feature/update-readme
```

---

## Step 4 – Open a Pull Request on GitHub

1. Go to your repository on **GitHub**.
2. You’ll see a banner suggesting to **Compare & pull request**.
   ![img.png](images/img.png) 
3. Click **Compare & Pull Request**. ![img_1.png](images/img_1.png)
4. Fill in:

   * **Title:** `Add pull request demonstration line to README`
   * **Description:** Explain what was added or fixed and why.
5. Ensure base = `master` (target) and compare = `feature/update-readme` (source).

6. Click **Create Pull Request**.

![img_2.png](images/img_2.png)

---

## Step 5 – Review and Discuss

At this point, the Pull Request is open.
Teammates (or you) can:

* Review the diff between branches
* Leave comments and suggestions
* Approve or request changes

If CI/CD is configured, tests may automatically run here.

---

## Step 6 – Merge the Pull Request

Once the PR is reviewed and approved:

1. Click **Merge Pull Request**.
2. Choose a merge strategy:

   * **Create a merge commit** (default — preserves all commits)
   * **Squash and merge** (combine multiple commits into one)
   * **Rebase and merge** (linear, but more advanced)
3. Confirm merge.
  ![img_5.png](images/img_5.png)

After merging, the `feature/update-readme` branch changes are now part of `master`.

---

## Step 7 – Delete the Feature Branch

To keep your repository tidy, delete merged branches.

Delete remote branch:

```bash
git push origin --delete feature/update-readme
```

Before deleting a local branch, switch to another branch (usually `master`):

```bash
git checkout master
git branch -d feature/update-readme
```

If the branch hasn’t been merged yet but you still want to delete it:

```bash
git branch -D feature/update-readme
```

---

## Step 8 – Update Local `master`

Fetch the latest version of `master` that now includes your merged PR:

```bash
git checkout master
git pull origin master
```

Now your local and remote branches are synchronized.

---

## Step 9 – Visualize the Workflow

```
(feature/update-readme) → Pull Request → (master)
          │                 │
          └─ commits ─> review ─> merge ─> delete branch
```

---

## Step 10 – Team Workflow Example

| Step | Action                  | Command / Interface                |
| ---- | ----------------------- | ---------------------------------- |
| 1    | Create a feature branch | `git checkout -b feature/x`        |
| 2    | Make and commit changes | `git add . && git commit -m "..."` |
| 3    | Push branch             | `git push origin feature/x`        |
| 4    | Open Pull Request       | GitHub web UI                      |
| 5    | Review / Approve        | GitHub web UI                      |
| 6    | Merge PR                | GitHub web UI                      |
| 7    | Pull latest master      | `git pull origin master`           |
| 8    | Clean up branches       | `git branch -d feature/x`          |

---

## Key Takeaways

* Always work in **feature branches** — never commit directly to `master`.
* Use **Pull Requests** to request reviews and ensure quality.
* Choose a merge strategy based on project policy.
* Keep history clean by deleting branches after merges.
* Stay up-to-date by regularly pulling `master` or `main`.
