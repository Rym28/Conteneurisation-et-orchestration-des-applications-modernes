# **Lab 0 – Git Basics & Configuration**

Learn how to configure Git, initialize repositories, understand the three Git areas, and make your first commits — the foundation for all version control work.

---

## Objectives

* Verify your Git installation
* Understand configuration scope (**global vs local**)
* Initialize and explore a repository
* Understand the **working directory**, **staging area**, and **repository**
* Learn the key commands: `add`, `commit`, `status`, `log`, and `help`

---

## Step 1 – Verify Git Installation

Check whether Git is installed:

```bash
git --version
```

Expected output:

```
git version 2.x.x
```

If you get an error, install Git from [https://git-scm.com/downloads](https://git-scm.com/downloads).

---

## Step 2 – Initialize a Repository

### Initialize a repo
Create a new project folder and initialize it as a Git repository. This prepares your directory to start tracking changes using Git.

```bash
mkdir git-basics
cd git-basics
git init
```

→ Output:

```
Initialized empty Git repository in /path/to/git-basics/.git/
```

>  `.git` is a hidden folder that stores **commits, branches, and metadata**.
>
> To see it:
>
> * Linux/macOS: `ls -a`
> * Windows PowerShell: `dir -Force`
> * Windows CMD: `dir /a`

---

## Step 3 – Using Git Help

Get familiar with git built-in documentation using help command:

```bash
git help
```

To get help for a specific command:

```bash
git help commit
git help status
```

> 💡 Tip: You can also use short forms like
> `git commit --help` or `git commit -h`.

---



## Step 4 – Configure Git Identity

Git uses your name and email for commit history.

You can configure it **globally** (for all projects) or **locally** (for one project).

> ⚠️ **Important:** You must set these before making any commits.
> If you run `git init` first and forgot to set your identity, you can still do it later — Git will warn you the first time you try to commit.

---

### Option 1: Global Configuration (recommended first)

```bash
git config --global user.name "Jane Doe"
git config --global user.email "jane.doe@example.com"
```

Then verify:

```bash
git config --list
```

→ Example output:

```
user.name=Jane Doe
user.email=jane.doe@example.com
```

This will apply to all repositories created **after** this configuration.

---

### Option 2: Local Configuration (per project)

If you skipped the global setup, or if you’re using a different identity for a specific repository:

```bash
git config user.name "Project User"
git config user.email "project@example.com"
```

---

## Step 5 – Inspect Configuration Files

You can inspect your Git configuration files to verify that your username and email were saved correctly.

**Global file:**

```bash
cat ~/.gitconfig
```

**Windows PowerShell:**

```powershell
cat $env:USERPROFILE\.gitconfig
```

You’ll see:

```
[user]
    name = Jane Doe
    email = jane.doe@example.com
```


## Step 6 – Add and Track Files

Let’s create a file and check its status.

→ Be sure that you are working in the git-basics directory.

```bash
echo "Welcome to Git" > README.md
git status
```

→ Output:

```
Untracked files:
  (use "git add <file>..." to include in what will be committed)
  README.md
```
Untracked files are files that are not added to the git

---

### Stage it (add to staging area)

Now that the file exists, you need to stage it — this tells Git to include it in the next commit.

```bash
git add README.md
git status
```

You’ll see:

```
Changes to be committed:
  new file:   README.md
```

---

## Step 7 – Commit the File

Commit your first snapshot:

```bash
git commit -m "Initial commit with README"
```

→ Output:

```
[master (root-commit) a1b2c3d] Initial commit with README
 1 file changed, 1 insertion(+)
 create mode 100644 README.md
```

Check the commit history to confirm that your changes were recorded successfully.

```bash
git log --oneline
```

→ Output:

```
a1b2c3d Initial commit with README
```

---

## Step 8 – Modify and Recommit

Make a small update to your file to see how Git detects and records modifications in new commits.

```bash
echo "This is version 2" >> README.md
git status
```

Git shows:

```
modified: README.md
```

Then:

```bash
git add README.md
git commit -m "Updated README to version 2"
```

---

## Step 9 – Explore Repository History

Once you have made several commits, you can inspect your project’s history to see what has been recorded so far.

```bash
git log --oneline
```

Example:

```
* a1b2c3d Updated README
* e4f5g6h Initial commit
```

> `--graph` option shows branch merges visually once your project grows.

---

## Step 10 – Check or Create Your SSH Certificate

Before configuring authentication, first check whether an SSH key pair already exists on your system — this determines whether you need to generate a new one.

### 1. Check if an SSH key already exists

**Linux/macOS**

```bash
ls -al ~/.ssh
```

**Windows PowerShell**

```powershell
dir $env:USERPROFILE\.ssh
```

Look for files such as:

```
id_ed25519      → private key
id_ed25519.pub  → public key
```

If these exist, skip to **Step 4** (add key to GitHub).

If not, continue below.

---

### 2. Generate a new SSH key pair

Run:

```bash
ssh-keygen -t ed25519 -C "your_email@example.com"
```

If `ed25519` isn’t supported:

```bash
ssh-keygen -t rsa -b 4096 -C "your_email@example.com"
```

Press **Enter** to accept the default file location (`~/.ssh/id_ed25519`).

When prompted for a passphrase:

* Press Enter for no passphrase (simpler)
* Or type one for added security

---

### 3. Start SSH Agent and Add the Key

After generating your SSH key pair (`id_ed25519` and `id_ed25519.pub`), you must **load your private key into the SSH agent** so it can handle authentication for you.

The **SSH agent** is a background process that keeps your private key **in memory** while your session is active.
It prevents you from having to re-enter your passphrase or password every time you run a Git command.

If you skip this step, Git may not find your key automatically, or it may prompt for your passphrase on every connection.

---

**Git bash:**

```bash
eval "$(ssh-agent -s)"      # Start the SSH agent
ssh-add ~/.ssh/id_ed25519   # Load your private key into the agent
```

---

💡 **Note**

* `ssh-keygen` only *creates* the key files — it does not load them.
* `ssh-agent` *runs in the background* to manage them securely.
* `ssh-add` *registers your private key* with the agent.
* Once loaded, your Git operations can authenticate without prompting you again.
* On some systems (like macOS), the agent may start automatically, but on Linux and Windows you often need to run these commands manually.

---

### 4. Copy Your Public Key


Copy the full line — it starts with `ssh-ed25519` or `ssh-rsa`.

```bash
cat ~/.ssh/id_ed25519.pub
```

---

### 5. Add the SSH Key to Your GitHub Account
Once your SSH key is generated, you must register the public key on your GitHub account so that GitHub can recognize and trust your machine when you push or pull code.

1. Go to **GitHub → Profile → Settings → SSH and GPG keys**
![github1.png](images/github1.png)
2. Click **New SSH key**![github2.png](images/github2.png)

3. Paste the key content
4. Name it (e.g., *Laptop SSH Key*)
5. Save

---

### 6. Test Your SSH Connection
After adding your SSH key to GitHub, you should test the connection to ensure GitHub recognizes your key and that authentication works correctly.

```bash
ssh -T git@github.com
```

![img_6.png](images/img_6.png)

Expected message:

```
Hi your-username! You've successfully authenticated, but GitHub does not provide shell access.
```

---

## Step 11 – Push to Remote Repository

Now that authentication is configured and verified, you can link your local repository to the remote on GitHub and push your commits securely using SSH.
```bash
git remote add origin git@github.com:your-username/git-basics.git
git branch --show-current
git push -u origin master
```

If your remote repository was initialized with files (for example, a default README.md), you must synchronize your local branch first before pushing, to avoid conflicts.

```bash
git pull --rebase origin master
git push -u origin master
```
We will explain these commands in more detail in later labs when exploring rebase and remote synchronization concepts.

---


## Key Concepts

| Concept            | Command                   | Description            |
| ------------------ | ------------------------- | ---------------------- |
| Configure identity | `git config user.name`    | Set your name/email    |
| Initialize repo    | `git init`                | Create `.git` folder   |
| Stage changes      | `git add`                 | Move files to staging  |
| Commit             | `git commit -m`           | Save a snapshot        |
| View state         | `git status`              | Show tracked/untracked |
| View history       | `git log --oneline`       | List commits           |
| Connect remote     | `git remote add origin`   | Link to GitHub         |
| Push               | `git push -u origin main` | Send commits remotely  |
| Get help           | `git help <command>`      | View docs              |
